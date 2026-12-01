using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Linq;

// Splits the bedroom concept image into game layers. World -> image: ix = OX + wx * S, iy = OY + wy * S.
public static class RoomBuild
{
    public static double S = 6.74, OX = 119, OY = 420;
    static int IX(double wx) { return (int)Math.Round(OX + wx * S); }
    static int IY(double wy) { return (int)Math.Round(OY + wy * S); }

    static void SaveJpg(Bitmap b, string path)
    {
        var enc = ImageCodecInfo.GetImageEncoders().First(e => e.MimeType == "image/jpeg");
        var ps = new EncoderParameters(1);
        ps.Param[0] = new EncoderParameter(Encoder.Quality, 95L);
        b.Save(path, enc, ps);
    }

    public static string Run(string src, string outDir)
    {
        var log = "";
        var img = new Bitmap(src);
        var bg = new Bitmap(img.Width, img.Height, PixelFormat.Format24bppRgb);
        using (var g = Graphics.FromImage(bg)) g.DrawImage(img, 0, 0, img.Width, img.Height);
        int W = bg.Width, H = bg.Height;

        // 1) Painting: world Rect2(220, -54, 65, 43) -> own texture.
        var pr = Rectangle.FromLTRB(IX(220), IY(-54), IX(285), IY(-11));
        bg.Clone(pr, PixelFormat.Format24bppRgb).Save(outDir + "\\bedroom_painting.png", ImageFormat.Png);
        log += "painting px " + pr + "\n";

        // 2) Patch the wall behind it. Stripe period = 16 world px. Source columns: clean wall
        //    between the mirror and the window (world x 124..150), same rows.
        double P = 16 * S;
        int srcL = IX(127);
        var patch = Rectangle.FromLTRB(IX(218), IY(-57), Math.Min(W - 1, IX(288)), IY(-7));
        for (int x = patch.Left; x < patch.Right; x++)
        {
            double k = Math.Ceiling((x - srcL - P) / P);
            int sx = (int)Math.Round(x - k * P);
            while (sx >= srcL + P) sx -= (int)Math.Round(P);
            while (sx < srcL) sx += (int)Math.Round(P);
            for (int y = patch.Top; y < patch.Bottom; y++) bg.SetPixel(x, y, bg.GetPixel(sx, y));
        }
        log += "patched " + patch + "\n";

        // 3) Light beam (pink, mixed over the floor). Trapezoid in world: top 148..218 at y0, bottom 122..244 at y70.
        //    Estimate mix alpha from pixels just inside vs just outside the left edge.
        // Fit lit = k * unlit + b per channel (least squares) from pixel pairs straddling
        // both slanted edges on the same rows (same plank, so same base color).
        double[] K = new double[3], B = new double[3];
        for (int c = 0; c < 3; c++)
        {
            double sx = 0, sy = 0, sxx = 0, sxy = 0; int n = 0;
            for (double wy = 4; wy < 66; wy += 0.5)
            {
                int y = IY(wy);
                double le = 148 + (122 - 148) * wy / 70.0, re = 218 + (244 - 218) * wy / 70.0;
                foreach (var e in new[] { new { x = IX(le), dir = 1 }, new { x = IX(re), dir = -1 } })
                    for (int d = 8; d < 30; d += 2)
                    {
                        Color ci = bg.GetPixel(e.x + d * e.dir, y), co = bg.GetPixel(e.x - d * e.dir, y);
                        double vi = c == 0 ? ci.R : c == 1 ? ci.G : ci.B, vo = c == 0 ? co.R : c == 1 ? co.G : co.B;
                        sx += vo; sy += vi; sxx += vo * vo; sxy += vo * vi; n++;
                    }
            }
            K[c] = (n * sxy - sx * sy) / (n * sxx - sx * sx);
            B[c] = (sy - K[c] * sx) / n;
            log += "ch" + c + " lit = " + K[c].ToString("0.000") + " * unlit + " + B[c].ToString("0.0") + "\n";
        }

        // Crop the beam's bounding box, un-mix inside the trapezoid -> "window open" floor.
        var br = Rectangle.FromLTRB(IX(118), IY(0), IX(248), IY(72));
        var dark = bg.Clone(br, PixelFormat.Format24bppRgb);
        for (int y = 0; y < br.Height; y++)
        {
            double wy = (br.Top + y - OY) / S;
            double l = 148 + (122 - 148) * wy / 70.0, r = 218 + (244 - 218) * wy / 70.0;
            for (int x = 0; x < br.Width; x++)
            {
                double wx = (br.Left + x - OX) / S;
                // Distance (world px) inside each edge; the nearest edge decides.
                double dl = wx - l, dr = r - wx, db = 70 - wy;
                double d = Math.Min(dl, Math.Min(dr, db));
                if (d < -1.5 || wy < 0) continue;
                Color p = dark.GetPixel(x, y);
                double cov = 1;
                if (d < 1.5)
                {
                    // Near an edge: compare with unlit floor 2.5 world px outside it.
                    int qx = br.Left + x, qy = br.Top + y;
                    if (d == dl) qx = IX(l - 2.5); else if (d == dr) qx = IX(r + 2.5); else qy = IY(72.5);
                    Color q = bg.GetPixel(qx, qy);
                    double lq = (q.R + q.G + q.B) / 3.0;
                    double litQ = ((K[0] * q.R + B[0]) + (K[1] * q.G + B[1]) + (K[2] * q.B + B[2])) / 3.0;
                    double lp = (p.R + p.G + p.B) / 3.0;
                    cov = Math.Max(0, Math.Min(1, (lp - lq) / Math.Max(1, litQ - lq)));
                }
                Func<double, int, int> un = (v, c) =>
                {
                    double fixedV = (v - B[c]) / K[c];
                    return (int)Math.Max(0, Math.Min(255, Math.Round(v + (fixedV - v) * cov)));
                };
                dark.SetPixel(x, y, Color.FromArgb(un(p.R, 0), un(p.G, 1), un(p.B, 2)));
            }
        }
        dark.Save(outDir + "\\bedroom_floor_window_open.png", ImageFormat.Png);
        log += "beam crop " + br + "\n";

        SaveJpg(bg, outDir + "\\bedroom_bg.jpg");
        log += "bg " + W + "x" + H + "  world origin at image (" + OX + "," + OY + "), world rect = (" +
            ((-OX) / S).ToString("0.00") + ", " + ((-OY) / S).ToString("0.00") + ", " + (W / S).ToString("0.00") + ", " + (H / S).ToString("0.00") + ")\n";
        img.Dispose();
        return log;
    }
}
