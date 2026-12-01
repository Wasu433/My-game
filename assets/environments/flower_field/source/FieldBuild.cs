using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.Text;

// Draws the flower field's ground as pixel art, one picture per area (area_1.png, area_2.png):
// grass, the winding dirt path, grassy plateaus with cliff faces, the bent pine and bushes.
// The blue flowers are NOT in the picture: the game draws them (they sway and wither).
// Drawing helpers are in ../../pixel_art/PixelArt.cs. 1 cell = 3 picture pixels = 1.5 game pixels.
//
// Run from PowerShell (in this folder):
//   Add-Type -Path ..\..\pixel_art\PixelArt.cs, FieldBuild.cs -ReferencedAssemblies System.Drawing
//   [FieldBuild]::Run("..")
// It returns the AREAS list (game pixels): paste it into scripts/levels/flower_field.gd.
public class FieldBuild : PixelArt
{
    const double U = 1.5;                  // Game pixels per cell
    const double PATH_W = 22, CLIFF_H = 34;  // Same as in flower_field.gd
    static double[] path;
    static double gameH;
    static List<RectangleF> tops;
    static PointF maria;
    static bool hasMaria;

    static Color[] DIRT = { H("#6e4a2a"), H("#7a5230"), H("#8d5f34"), H("#a87443"), H("#c09060") };
    static Color[] CLIFF = { H("#4a2c14"), H("#74461f"), H("#a56d39"), H("#c99058") };
    static Color[] TOP = { H("#3f6f2a"), H("#4f8a30"), H("#5f9a38"), H("#6fa83c"), H("#86bb48") };
    static Color[] PINE = { H("#1f3318"), H("#33502a"), H("#557a33"), H("#88a64a") };
    static Color BARK = H("#4e3220"), BARK_LIGHT = H("#76502f");

    public static string Run(string outDir)
    {
        var sb = new StringBuilder("const AREAS := [\n");
        sb.Append(Area(outDir, 1, 668, 320, new[] { 0.78, 22, 0.006, 0.0 },
            new[] { new RectangleF(690, 50, 260, 95) }, new PointF(825, 115), true, 4, false));
        sb.Append(Area(outDir, 2, 600, 320, new[] { 0.84, 16, 0.008, 3.0 },
            new[] { new RectangleF(260, 50, 190, 80) }, PointF.Empty, false, 4, true));
        return sb.Append("]\n").ToString();
    }

    // n = area number (1, 2...). cw x ch cells. The last area is where Maria stands.
    static string Area(string outDir, int n, int cw, int ch, double[] p, RectangleF[] plateauTops,
        PointF tree, bool hasTree, int bushCount, bool last)
    {
        Init(cw, ch, 30 + n);
        path = p;
        gameH = ch * U;
        double gameW = cw * U;
        tops = new List<RectangleF>(plateauTops);
        hasMaria = last;
        maria = new PointF((float)(gameW - 180), (float)(gameH / 2));

        Grass();
        DirtPath();
        foreach (var t in plateauTops) Plateau(t);
        if (hasTree) Pine(tree);

        // Bushes: kept away from the entrance, the path, the plateaus and Maria.
        var bushes = new List<PointF>();
        double minX = n == 1 ? 520 : 260;
        for (int i = 0; i < bushCount * 6 && bushes.Count < bushCount; i++)
        {
            double x = minX + rng.NextDouble() * (gameW - 160 - minX), y = 30 + rng.NextDouble() * (gameH - 60);
            if (hasMaria && Dist(x, y, maria.X, maria.Y) < 180) continue;
            if (OnPath(x, y, 14) || OnPlateau(x, y, 30)) continue;
            bool near = false;
            foreach (var b in bushes) if (Dist(x, y, b.X, b.Y) < 60) near = true;
            if (near) continue;
            bushes.Add(new PointF((float)Math.Round(x), (float)Math.Round(y)));
        }
        bushes.Sort((a, b) => a.Y.CompareTo(b.Y));
        foreach (var b in bushes) FieldBush(b);

        Edges(n == 1);
        Save(outDir + "\\area_" + n + ".png");

        var line = new StringBuilder();
        line.AppendFormat("\t{{\"size\": Vector2({0}, {1}), \"path\": [{2}, {3}, {4}, {5}],\n", F(gameW), F(gameH), F(p[0]), F(p[1]), F(p[2]), F(p[3]));
        line.Append("\t\t\"plateaus\": [");
        for (int i = 0; i < plateauTops.Length; i++)
        {
            var t = plateauTops[i];
            line.AppendFormat("{0}Rect2({1}, {2}, {3}, {4})", i > 0 ? ", " : "", F(t.X), F(t.Y), F(t.Width), F(t.Height));
        }
        line.Append("],\n\t\t\"bushes\": [");
        for (int i = 0; i < bushes.Count; i++) line.AppendFormat("{0}Vector2({1}, {2})", i > 0 ? ", " : "", F(bushes[i].X), F(bushes[i].Y));
        line.Append("]},\n");
        return line.ToString();
    }

    // ================= Ground =================

    static double PathY(double x)
    {
        return gameH * path[0] + path[1] * Math.Sin(x * path[2] + path[3]) + path[1] * 0.4 * Math.Sin(x * path[2] * 2.3 + path[3] * 1.7);
    }

    static bool OnPath(double x, double y, double margin) { return Math.Abs(y - PathY(x)) < PATH_W / 2 + margin; }

    static bool OnPlateau(double x, double y, double margin)
    {
        foreach (var t in tops)
            if (x > t.X - margin && x < t.Right + margin && y > t.Y - margin && y < t.Bottom + CLIFF_H + margin) return true;
        return false;
    }

    static void DirtPath()
    {
        double half = PATH_W / 2 / U, verge = half + 3;
        for (int x = 0; x < CW; x++)
        {
            double py = PathY((x + 0.5) * U) / U;
            for (int y = (int)(py - verge - 1); y <= (int)(py + verge + 1); y++)
            {
                double d = Math.Abs(y + 0.5 - py);
                if (d < half)
                {
                    Color c = d > half - 1.3 ? DIRT[0] : d < half * 0.45 ? DIRT[3] : DIRT[2];
                    double h = Hash(x, y, 21);
                    if (h < 0.05) c = DIRT[4];
                    else if (h < 0.1) c = DIRT[1];
                    Set(x, y, c);
                }
                else if (d < verge) Set(x, y, GRASS[d < half + 1.5 ? 4 : 3]);
            }
        }
    }

    // A raised grass top (t, game pixels) with a rocky cliff face hanging under it.
    static void Plateau(RectangleF t)
    {
        int x0 = (int)Math.Round(t.X / U), y0 = (int)Math.Round(t.Y / U);
        int x1 = (int)Math.Round(t.Right / U), y1 = (int)Math.Round(t.Bottom / U);
        int ch = (int)Math.Round(CLIFF_H / U);
        for (int x = x0 + 3; x < x1; x++) for (int k = 0; k < 4; k++) Mul(x, y1 + ch - 1 + k, 0.6 + 0.09 * k);
        // Cliff face: vertical streaks, a few ledges, a ragged bottom edge.
        for (int x = x0 + 1; x < x1 - 1; x++)
        {
            int bottom = y1 + ch - (int)(Hash(x / 2, 5, 22) * 4);
            for (int y = y1 - 6; y < bottom; y++)
            {
                double v = Hash(x / 2, 0, 23);
                Color c = v < 0.33 ? CLIFF[1] : v < 0.82 ? CLIFF[2] : CLIFF[3];
                if ((y - y1) % 7 == 6 && Hash(x / 3, (y - y1) / 7, 24) < 0.5) c = CLIFF[1];
                if ((y - y1) / (double)ch > 0.7) c = Scale(c, 0.85);
                if (x == x0 + 1 || x == x1 - 2 || y == bottom - 1) c = CLIFF[0];
                Set(x, y, c);
            }
        }
        // Grass top with rounded corners, a lit top edge and little tufts.
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                if (!InRoundRect(x, y, x0, y0, x1, y1, 8)) continue;
                bool edge = !InRoundRect(x - 1, y, x0, y0, x1, y1, 8) || !InRoundRect(x + 1, y, x0, y0, x1, y1, 8)
                    || !InRoundRect(x, y - 1, x0, y0, x1, y1, 8) || !InRoundRect(x, y + 1, x0, y0, x1, y1, 8);
                Color c = edge ? TOP[0] : y - y0 < 3 ? TOP[4] : VNoise(x / 9.0, y / 9.0, 25) < 0.5 ? TOP[2] : TOP[3];
                if (!edge)
                {
                    double h = Hash(x, y, 26);
                    if (h < 0.05) c = TOP[4];
                    else if (h < 0.09) c = TOP[1];
                }
                Set(x, y, c);
            }
        // Tufts of grass hanging over the cliff edge.
        for (int x = x0 + 4; x < x1 - 4; x += 3)
        {
            Set(x, y1, TOP[3]); Set(x + 1, y1, TOP[2]);
            if (Hash(x, 1, 27) < 0.6) Set(x, y1 + 1, TOP[1]);
        }
    }

    // ================= Pine =================

    static readonly double[,] TRUNK = { { 0, 0 }, { -7, -18 }, { -3, -38 }, { 9, -56 }, { 4, -78 }, { -4, -96 } };
    static readonly double[,] PADS = { { -14, -108 }, { 16, -114 }, { -36, -84 }, { 40, -92 }, { -4, -72 },
        { -52, -58 }, { 56, -66 }, { 28, -50 }, { -60, -36 } };

    // A bent pine with flat clumps of needles, like a bonsai. `foot` = foot of the trunk (game px).
    static void Pine(PointF foot)
    {
        double bx = foot.X / U, by = foot.Y / U;
        GroundShadow(bx + 2, by + 1, 24, 5, 0.7);
        int nt = TRUNK.GetLength(0), np = PADS.GetLength(0);
        for (int i = 0; i < np; i++)
        {
            double px = bx + PADS[i, 0] / U, py = by + PADS[i, 1] / U;
            double fx = bx, fy = by, best = 1e9;
            for (int k = 0; k < nt; k++)
            {
                double tx = bx + TRUNK[k, 0] / U, ty = by + TRUNK[k, 1] / U, d = Dist(tx, ty, px, py);
                if (d < best) { best = d; fx = tx; fy = ty; }
            }
            Line(fx, fy, px, py, 0.9, BARK);
        }
        for (int k = 0; k < nt - 1; k++)
        {
            double ax = bx + TRUNK[k, 0] / U, ay = by + TRUNK[k, 1] / U, cx = bx + TRUNK[k + 1, 0] / U, cy = by + TRUNK[k + 1, 1] / U;
            Line(ax, ay, cx, cy, k == 0 ? 3.4 : 2.8, BARK);
        }
        for (int k = 0; k < nt - 1; k++)
        {
            double ax = bx + TRUNK[k, 0] / U - 0.6, ay = by + TRUNK[k, 1] / U, cx = bx + TRUNK[k + 1, 0] / U - 0.6, cy = by + TRUNK[k + 1, 1] / U;
            Line(ax, ay, cx, cy, 1.2, BARK_LIGHT);
        }
        for (int i = 0; i < np; i++) Pad(bx + PADS[i, 0] / U, by + PADS[i, 1] / U, 12.5, 4.6);
    }

    // A flat clump of pine needles: light on top, dark underneath, bumpy edge, dark outline.
    static void Pad(double cx, double cy, double rx, double ry)
    {
        int x0 = (int)(cx - rx - 2), y0 = (int)(cy - ry - 2), w = (int)(rx * 2 + 5), h = (int)(ry * 2 + 5);
        var mask = new bool[w, h];
        for (int j = 0; j < h; j++)
            for (int i = 0; i < w; i++)
            {
                int x = x0 + i, y = y0 + j;
                double nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry, d = nx * nx + ny * ny;
                if (d > 1 || (ny < -0.6 && Hash(x / 2, y, 28) < 0.35)) continue;
                mask[i, j] = true;
            }
        for (int j = 0; j < h; j++)
            for (int i = 0; i < w; i++)
            {
                if (!mask[i, j]) continue;
                int x = x0 + i, y = y0 + j;
                double ny = (y + 0.5 - cy) / ry;
                bool edge = i == 0 || j == 0 || i == w - 1 || j == h - 1 || !mask[i - 1, j] || !mask[i + 1, j] || !mask[i, j - 1] || !mask[i, j + 1];
                Color c = edge ? PINE[0] : ny < -0.35 ? PINE[3] : ny < 0.35 ? PINE[2] : PINE[1];
                if (!edge && Hash(x, y, 29) < 0.15) c = PINE[Math.Max(1, Array.IndexOf(PINE, c) - 1)];
                Set(x, y, c);
            }
    }

    static void Line(double ax, double ay, double bx, double by, double r, Color c)
    {
        int steps = (int)Math.Ceiling(Dist(ax, ay, bx, by) * 2) + 1;
        for (int s = 0; s <= steps; s++)
        {
            double t = s / (double)steps, px = ax + (bx - ax) * t, py = ay + (by - ay) * t;
            for (int y = (int)(py - r - 1); y <= (int)(py + r + 1); y++)
                for (int x = (int)(px - r - 1); x <= (int)(px + r + 1); x++)
                    if (Dist(x + 0.5, y + 0.5, px, py) <= r) Set(x, y, c);
        }
    }

    // ================= Bushes, edges =================

    // A round shrub dotted with little blue flowers. Solid in the game (radius 11 game px).
    static void FieldBush(PointF b)
    {
        double cx = b.X / U, cy = b.Y / U;
        GroundShadow(cx + 1, cy + 5, 8, 2.2, 0.68);
        Foliage(cx, cy - 1, 7, 6, 2.2, 3.2, 3.5);
        for (int k = 0; k < 5; k++)
        {
            int x = (int)(cx - 5 + rng.Next(11)), y = (int)(cy - 5 + rng.Next(7));
            Set(x, y, H("#8fb3f2")); Set(x, y - 1, H("#c8dcfb"));
        }
    }

    // Darker bands along the top and bottom (and the far left), so the field fades into nothing.
    static void Edges(bool left)
    {
        for (int i = 0; i < 6; i++)
        {
            double k = 0.5 + i * 0.08;
            for (int r = 0; r < 4; r++)
            {
                for (int x = 0; x < CW; x++) { Mul(x, i * 4 + r, k); Mul(x, CH - 1 - (i * 4 + r), k); }
                if (left) for (int y = 0; y < CH; y++) Mul(i * 4 + r, y, k);
            }
        }
    }

    static double Dist(double ax, double ay, double bx, double by) { return Math.Sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by)); }
    static string F(double v) { return v.ToString("0.###", CultureInfo.InvariantCulture); }
}
