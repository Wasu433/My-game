using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

// Makes an eyes-closed copy of the front sprite: finds the two red irises in the face band,
// paints over each eye with skin sampled from below it, then draws a closed-lid arc.
public static class CloseEyes
{
    static bool Red(Color c) { return c.A > 200 && c.R > 120 && c.R > c.G * 2 && c.R > c.B * 1.7; }

    public static string Run(string src, string dst, double bandTop, double bandBottom, int pad)
    {
        Bitmap b = new Bitmap(src);
        int w = b.Width, h = b.Height;
        int y0 = (int)(h * bandTop), y1 = (int)(h * bandBottom);
        // Two clusters split at the figure's horizontal center.
        int cx = w / 2;
        Rectangle[] eye = new Rectangle[2];
        int[] minX = { w, w }, maxX = { -1, -1 }, minY = { h, h }, maxY = { -1, -1 };
        for (int y = y0; y < y1; y++) for (int x = 0; x < w; x++)
        {
            if (!Red(b.GetPixel(x, y))) continue;
            int i = x < cx ? 0 : 1;
            minX[i] = Math.Min(minX[i], x); maxX[i] = Math.Max(maxX[i], x);
            minY[i] = Math.Min(minY[i], y); maxY[i] = Math.Max(maxY[i], y);
        }
        string log = "";
        // Both eyes get the size of the bigger one, centered on each iris.
        int ew = Math.Max(maxX[0] - minX[0], maxX[1] - minX[1]) + 1 + pad * 2;
        int eh = Math.Max(maxY[0] - minY[0], maxY[1] - minY[1]) + 2 + pad * 2;
        using (var g = Graphics.FromImage(b))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            for (int i = 0; i < 2; i++)
            {
                if (maxX[i] < 0) { log += "eye " + i + " not found; "; continue; }
                int ecx = (minX[i] + maxX[i]) / 2, ecy = (minY[i] + maxY[i]) / 2;
                var r = new Rectangle(ecx - ew / 2, ecy - eh / 2, ew, eh);
                log += "eye " + i + " " + r + "; ";
                // Skin from just below the eye, center column.
                Color skin = b.GetPixel((r.Left + r.Right) / 2, Math.Min(h - 1, r.Bottom + 2));
                using (var br = new SolidBrush(skin)) g.FillEllipse(br, r.X - 1, r.Y, r.Width + 2, r.Height + 1);
                // Closed lid: a downward-curving arc across the lower part of the eye.
                using (var pen = new Pen(Color.FromArgb(255, 40, 24, 30), Math.Max(2f, r.Height / 7f)))
                {
                    pen.StartCap = LineCap.Round; pen.EndCap = LineCap.Round;
                    float ly = r.Y + r.Height * 0.55f;
                    g.DrawArc(pen, r.X + 1, ly - r.Height * 0.25f, r.Width - 2, r.Height * 0.45f, 10, 160);
                }
            }
        }
        b.Save(dst, ImageFormat.Png);
        b.Dispose();
        return log;
    }
}
