using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Text;

// Shared pixel-art drawing for the map generators (HouseBuild.cs, GardenBuild.cs).
// A map is a grid of CW x CH cells; each cell becomes CELL x CELL picture pixels when saved.
// Colors come from the flower garden reference picture.
//
// Every solid thing is also written down (Solid*), and every inspectable spot (Look), so the
// generator can print the SOLIDS / LOOKS lists for the level script, in picture pixels.
//
// Use: a generator is a class that extends PixelArt. Load both files together:
//   Add-Type -Path ..\..\pixel_art\PixelArt.cs, HouseBuild.cs -ReferencedAssemblies System.Drawing
public class PixelArt
{
    public const int CELL = 3;
    protected static int CW, CH;
    protected static Color[,] g;
    protected static Random rng;
    protected static StringBuilder solids, looks;

    // --- Palettes ---
    protected static Color[] GRASS = { H("#4a7a3c"), H("#5f8f44"), H("#6c9b47"), H("#7aa449"), H("#9cb853") };
    protected static Color[] HEDGE = { H("#3f6345"), H("#527F4B"), H("#6D9C4F"), H("#89B254"), H("#A3C35E") };
    protected static Color HEDGE_LINE = H("#1e3a1e");
    protected static Color[] LEAF = { H("#0d2a24"), H("#1f532e"), H("#2f6a38"), H("#467449"), H("#709c3b"), H("#98bd4a") };
    protected static Color[] STONE = { H("#26252f"), H("#3a3a42"), H("#46464a"), H("#525150"), H("#64625e") };
    protected static Color[] RIM = { H("#3e3934"), H("#7d7468"), H("#908373"), H("#aa9c7f") };
    protected static Color[] SOIL = { H("#4a3826"), H("#5b4630"), H("#6a5238") };
    protected static Color[] LOG = { H("#3d281d"), H("#6e4a32"), H("#7c5238"), H("#8d6142"), H("#a57a50"), H("#c09466") };
    protected static Color[] ROOF = { H("#2a1d1d"), H("#4f3229"), H("#5f3d2c"), H("#6d4630"), H("#7c5238"), H("#9a6c48") };
    protected static Color[] BENCH = { H("#3a2a24"), H("#533c34"), H("#825e44"), H("#916948"), H("#ad8252") };
    protected static Color[] METAL = { H("#1e1a26"), H("#2c2632"), H("#3f3840"), H("#5a5258") };
    protected static Color[] WATER = { H("#245a72"), H("#2f6f8a"), H("#3f8fa8"), H("#5fb3c8"), H("#9fdbe4"), H("#e0f8f8") };
    protected static Color WARM = H("#f6e7a6"), WARM_HI = H("#fff8d8");

    protected static void Init(int cw, int ch, int seed)
    {
        CW = cw; CH = ch;
        g = new Color[cw, ch];
        rng = new Random(seed);
        solids = new StringBuilder();
        looks = new StringBuilder();
    }

    // The SOLIDS and LOOKS lists, ready to paste into the level script.
    protected static string Layout()
    {
        return "const SOLIDS := [\n" + solids + "]\n\nconst LOOKS := {\n" + looks + "}\n";
    }

    // ================= Solids and looks (cells in, picture pixels out) =================

    protected static void SolidRect(string name, int x0, int y0, int x1, int y1)
    {
        solids.AppendFormat("\tRect2({0}, {1}, {2}, {3}),  # {4}\n", x0 * CELL, y0 * CELL, (x1 - x0) * CELL, (y1 - y0) * CELL, name);
    }

    // A round or curved footprint, cut into a few rects (strips of `strip` cells, merged downward).
    protected static void SolidMask(string name, int x0, int y0, int x1, int y1, Func<int, int, bool> inside, int strip = 4)
    {
        var rects = new List<int[]>();  // x, y, w, h (cells)
        for (int sy = y0; sy < y1; sy += strip)
        {
            int ey = Math.Min(y1, sy + strip);
            int x = x0;
            while (x < x1)
            {
                if (!ColumnHit(x, sy, ey, inside)) { x++; continue; }
                int start = x;
                while (x < x1 && ColumnHit(x, sy, ey, inside)) x++;
                int[] last = null;
                foreach (var r in rects) if (r[0] == start && r[2] == x - start && r[1] + r[3] == sy) last = r;
                if (last != null) last[3] += ey - sy;
                else rects.Add(new[] { start, sy, x - start, ey - sy });
            }
        }
        for (int i = 0; i < rects.Count; i++)
            SolidRect(i == 0 ? name : name + " (" + (i + 1) + ")", rects[i][0], rects[i][1], rects[i][0] + rects[i][2], rects[i][1] + rects[i][3]);
    }

    // Everything where `solid` is true, as few rects as it can (greedy: widest first, then down).
    protected static void SolidGreedy(string name, Func<int, int, bool> solid)
    {
        var used = new bool[CW, CH];
        int n = 0;
        for (int y = 0; y < CH; y++)
            for (int x = 0; x < CW; x++)
            {
                if (used[x, y] || !solid(x, y)) continue;
                int x1 = x;
                while (x1 < CW && !used[x1, y] && solid(x1, y)) x1++;
                int y1 = y + 1;
                while (y1 < CH)
                {
                    bool ok = true;
                    for (int i = x; i < x1; i++) if (used[i, y1] || !solid(i, y1)) { ok = false; break; }
                    if (!ok) break;
                    y1++;
                }
                for (int j = y; j < y1; j++) for (int i = x; i < x1; i++) used[i, j] = true;
                n++;
                SolidRect(n == 1 ? name : name + " (" + n + ")", x, y, x1, y1);
            }
    }

    static bool ColumnHit(int x, int y0, int y1, Func<int, int, bool> inside)
    {
        for (int y = y0; y < y1; y++) if (inside(x, y)) return true;
        return false;
    }

    protected static void Look(string id, int x0, int y0, int x1, int y1)
    {
        looks.AppendFormat("\t\"{0}\": Rect2({1}, {2}, {3}, {4}),\n", id, x0 * CELL, y0 * CELL, (x1 - x0) * CELL, (y1 - y0) * CELL);
    }

    // ================= Ground =================

    protected static void Grass()
    {
        for (int y = 0; y < CH; y++)
            for (int x = 0; x < CW; x++)
            {
                double n = 0.7 * VNoise(x / 22.0, y / 22.0, 1) + 0.3 * VNoise(x / 6.0, y / 6.0, 2);
                int i = n < 0.3 ? 1 : n < 0.72 ? 2 : 3;
                if (Hash(x, y, 3) < 0.04) i = Math.Max(1, i - 1);
                g[x, y] = GRASS[i];
            }
        // Little tufts and the odd tiny flower.
        for (int k = 0; k < CW * CH / 40; k++)
        {
            int x = rng.Next(CW), y = rng.Next(1, CH);
            Set(x, y, GRASS[0]);
            Set(x - 1, y - 1, GRASS[1]);
            Set(x + 1, y - 1, GRASS[1]);
            if (rng.Next(3) == 0) Set(x, y - 1, GRASS[4]);
        }
        for (int k = 0; k < CW * CH / 700; k++)
            Set(rng.Next(CW), rng.Next(CH), rng.Next(2) == 0 ? H("#f2f0e0") : H("#f2d45a"));
    }

    // Cobblestones wherever inPath is true, with darker grass along the edge.
    protected static void Path(Func<int, int, bool> inPath)
    {
        Func<int, int, bool> safe = (x, y) => In(x, y) && inPath(x, y);
        for (int y = 0; y < CH; y++)
            for (int x = 0; x < CW; x++)
                if (inPath(x, y)) g[x, y] = Hash(x, y, 9) < 0.5 ? STONE[0] : STONE[1];
        int sy = -2;
        while (sy < CH)
        {
            int rh = 4 + rng.Next(2);
            int sx = -rng.Next(5);
            while (sx < CW)
            {
                int sw = 4 + rng.Next(4);
                Color baseC = STONE[2 + rng.Next(3)];
                for (int j = 0; j < rh - 1; j++)
                    for (int i = 0; i < sw - 1; i++)
                    {
                        bool corner = (i == 0 || i == sw - 2) && (j == 0 || j == rh - 2);
                        int x = sx + i, y = sy + j;
                        if (corner || !safe(x, y)) continue;
                        Color c = baseC;
                        if (j == 0) c = Scale(c, 1.14);
                        else if (j == rh - 2) c = Scale(c, 0.84);
                        if (Hash(x, y, 4) < 0.12) c = Scale(c, 0.92);
                        g[x, y] = c;
                    }
                sx += sw;
            }
            sy += rh;
        }
        var edge = new bool[CW, CH];
        for (int y = 0; y < CH; y++)
            for (int x = 0; x < CW; x++)
                if (!inPath(x, y) && (safe(x - 1, y) || safe(x + 1, y) || safe(x, y - 1) || safe(x, y + 1)))
                    edge[x, y] = true;
        for (int y = 0; y < CH; y++) for (int x = 0; x < CW; x++) if (edge[x, y]) g[x, y] = GRASS[0];
    }

    // ================= Hedges, trees, bushes =================

    // A hedge wall in the box (x0, y0)-(x1, y1). oT/oB/oL/oR: that side faces the open ground.
    protected static void Hedge(string name, int x0, int y0, int x1, int y1, bool oT, bool oB, bool oL, bool oR)
    {
        if (name != null) SolidRect(name, x0, y0, x1, y1);
        int w = x1 - x0, h = y1 - y0;
        var cells = new int[w, h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) cells[x, y] = 1;
        int row = 0;
        for (int gy = -3; gy < h + 3; gy += 4, row++)
            for (int gx = -3 + (row % 2) * 3 + rng.Next(2); gx < w + 3; gx += 5 + rng.Next(2))
            {
                double cx = gx + rng.NextDouble() - 0.5, cy = gy + rng.NextDouble() * 1.5 - 0.75;
                double r = 2.9 + rng.NextDouble();
                for (int y = (int)(cy - r - 1); y <= (int)(cy + r + 2); y++)
                    for (int x = (int)(cx - r - 1); x <= (int)(cx + r + 1); x++)
                    {
                        if (x < 0 || y < 0 || x >= w || y >= h) continue;
                        double dx = x - cx, dy = y - cy, d = Math.Sqrt(dx * dx + dy * dy);
                        if (d <= r)
                        {
                            double light = -dy / r - dx / r * 0.4;
                            int c = light > 0.75 ? 4 : light > 0.3 ? 3 : light > -0.35 ? 2 : 1;
                            if (c == 4 && d < r - 1.3) c = 3;
                            cells[x, y] = c;
                        }
                        else if (d <= r + 1.2 && dy > 0.5) cells[x, y] = 0;
                    }
            }
        var top = new int[w]; var bot = new int[w]; var lft = new int[h]; var rgt = new int[h];
        for (int x = 0; x < w; x++) { top[x] = oT ? (x / 2 % 3 == 0 ? 0 : 1) + (int)(Hash(x / 2 + x0, 1, 5) * 2) : 0; bot[x] = oB ? (int)(Hash(x / 2 + x0, 2, 5) * 3) : 0; }
        for (int y = 0; y < h; y++) { lft[y] = oL ? (int)(Hash(y / 2 + y0, 3, 5) * 3) : 0; rgt[y] = oR ? (int)(Hash(y / 2 + y0, 4, 5) * 3) : 0; }
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (y < top[x] || y >= h - bot[x] || x < lft[y] || x >= w - rgt[y]) continue;
                int d = 99;
                if (oB) d = Math.Min(d, h - bot[x] - 1 - y);
                if (oT) d = Math.Min(d, y - top[x]);
                if (oL) d = Math.Min(d, x - lft[y]);
                if (oR) d = Math.Min(d, w - rgt[y] - 1 - x);
                Color c = HEDGE[cells[x, y]];
                if (d == 0) c = HEDGE_LINE;
                else if (oT && y - top[x] < 3) c = HEDGE[Math.Min(4, cells[x, y] + 1)];
                else if (oB && h - bot[x] - 1 - y < 5) c = Scale(c, 0.7 + 0.06 * (h - bot[x] - 1 - y));
                else if ((oL && x - lft[y] < 4) || (oR && w - rgt[y] - 1 - x < 4)) c = Scale(c, 0.85);
                Set(x0 + x, y0 + y, c);
            }
        if (oB) for (int x = 0; x < w; x++) for (int k = 0; k < 3; k++) Mul(x0 + x, y0 + h - bot[x] + k, 0.62 + 0.1 * k);
        if (oR) for (int y = 0; y < h; y++) for (int k = 0; k < 2; k++) Mul(x0 + w - rgt[y] + k, y0 + y, 0.75 + 0.1 * k);
        if (oL) for (int y = 0; y < h; y++) for (int k = 0; k < 2; k++) Mul(x0 + lft[y] - 1 - k, y0 + y, 0.8 + 0.1 * k);
    }

    // A round leafy mass of overlapping clumps, lit from the top-left, with a dark outline.
    protected static void Foliage(double cx, double cy, double rx, double ry, double rMin, double rMax, double step)
    {
        int bx0 = (int)(cx - rx - rMax - 2), by0 = (int)(cy - ry - rMax - 2);
        int bw = (int)(rx * 2 + rMax * 2 + 5), bh = (int)(ry * 2 + rMax * 2 + 6);
        var mask = new bool[bw, bh];
        int row = 0;
        for (double gy = cy - ry; gy <= cy + ry + 0.01; gy += step * 0.75, row++)
            for (double gx = cx - rx + (row % 2) * step * 0.5; gx <= cx + rx + 0.01; gx += step)
            {
                double jx = gx + rng.NextDouble() * 2 - 1, jy = gy + rng.NextDouble() * 2 - 1;
                double nx = (jx - cx) / rx, ny = (jy - cy) / ry;
                if (nx * nx + ny * ny > 1.0) continue;
                double r = rMin + rng.NextDouble() * (rMax - rMin);
                double bias = -ny * 0.55 - nx * 0.3;
                for (int y = (int)(jy - r - 1); y <= (int)(jy + r + 2); y++)
                    for (int x = (int)(jx - r - 1); x <= (int)(jx + r + 1); x++)
                    {
                        int mx = x - bx0, my = y - by0;
                        if (mx < 0 || my < 0 || mx >= bw || my >= bh || !In(x, y)) continue;
                        double dx = x - jx, dy = y - jy, d = Math.Sqrt(dx * dx + dy * dy);
                        if (d <= r)
                        {
                            double t = (-dy / r - dx / r * 0.4) * 0.7 + bias;
                            int c = t > 0.85 ? 5 : t > 0.3 ? 4 : t > -0.2 ? 3 : t > -0.65 ? 2 : 1;
                            if (c == 5 && d < r - 1.3) c = 4;
                            g[x, y] = LEAF[c];
                            mask[mx, my] = true;
                        }
                        else if (d <= r + 1.2 && dy > 0.5)
                        {
                            g[x, y] = LEAF[1];
                            mask[mx, my] = true;
                        }
                    }
            }
        var outline = new bool[bw, bh];
        for (int y = 0; y < bh; y++)
            for (int x = 0; x < bw; x++)
                if (mask[x, y] && (x == 0 || y == 0 || x == bw - 1 || y == bh - 1 || !mask[x - 1, y] || !mask[x + 1, y] || !mask[x, y - 1] || !mask[x, y + 1]))
                    outline[x, y] = true;
        for (int y = 0; y < bh; y++) for (int x = 0; x < bw; x++) if (outline[x, y]) Set(bx0 + x, by0 + y, LEAF[0]);
    }

    protected static void GroundShadow(double cx, double cy, double rx, double ry, double k)
    {
        for (int y = (int)(cy - ry); y <= (int)(cy + ry); y++)
            for (int x = (int)(cx - rx); x <= (int)(cx + rx); x++)
            {
                double nx = (x - cx) / rx, ny = (y - cy) / ry;
                if (nx * nx + ny * ny <= 1) Mul(x, y, k);
            }
    }

    // (bx, by) = foot of the trunk. The canopy and trunk are solid.
    protected static void Tree(string name, int bx, int by, int r)
    {
        GroundShadow(bx + 4, by, r * 0.85, r * 0.25, 0.68);
        int top = by - (int)(r * 0.9);
        for (int y = top; y <= by; y++)
        {
            int hw = y > by - 3 ? 4 : y > by - 8 ? 3 : 2;
            for (int x = bx - hw; x <= bx + hw; x++)
            {
                Color c = x == bx - hw || x == bx + hw ? H("#2a1e1a")
                    : x < bx - hw / 2 ? H("#77533b") : x > bx + hw / 2 ? H("#54372d") : H("#674837");
                if (Hash(x, y, 6) < 0.12 && x != bx - hw && x != bx + hw) c = H("#4a3026");
                Set(x, y, c);
            }
        }
        double cy = top - r * 0.5, ry = r * 0.8;
        Foliage(bx, cy, r, ry, 3.5, 6.0, 5.0);
        if (name != null)
            SolidMask(name, bx - r - 2, (int)(cy - ry) - 2, bx + r + 3, by + 2,
                (x, y) => Ellipse(x, y, bx, cy, r, ry) || (Math.Abs(x - bx) <= 4 && y >= top && y <= by + 1), 6);
    }

    protected static void Bush(string name, int cx, int cy, int r)
    {
        GroundShadow(cx + 2, cy + r * 0.7, r * 1.05, r * 0.3, 0.7);
        Foliage(cx, cy, r, r * 0.85, 2.5, 4.0, 4.0);
        if (name != null) SolidMask(name, cx - r - 1, (int)(cy - r * 0.85) - 1, cx + r + 2, (int)(cy + r * 0.85) + 2, (x, y) => Ellipse(x, y, cx, cy, r, r * 0.85), 6);
    }

    // ================= Flower beds =================

    // Elliptic bed with a stone rim. name = null: not solid (e.g. a ring inside a bigger bed).
    protected static void Bed(string name, double cx, double cy, double rx, double ry, string[] kinds)
    {
        BedShape(name, (int)(cx - rx - 1), (int)(cy - ry - 1), (int)(cx + rx + 2), (int)(cy + ry + 2),
            (x, y) => Ellipse(x, y, cx, cy, rx, ry), cx, cy, kinds);
    }

    // A bed of any shape (inside = which cells are in it). Flowers are grouped by kind in
    // slices around (ccx, ccy), like the beds in the garden reference.
    protected static void BedShape(string name, int bx0, int by0, int bx1, int by1, Func<int, int, bool> inside, double ccx, double ccy, string[] kinds)
    {
        int w = bx1 - bx0, h = by1 - by0;
        var ed = new int[w, h];  // Distance to the edge, in cells (0 = outside)
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                if (!inside(bx0 + x, by0 + y)) continue;
                int d = 6;
                for (int dy = -5; dy <= 5; dy++)
                    for (int dx = -5; dx <= 5; dx++)
                    {
                        int q = (int)Math.Ceiling(Math.Sqrt(dx * dx + dy * dy));
                        if (q >= d) continue;
                        int ox = bx0 + x + dx, oy = by0 + y + dy;
                        if (ox < bx0 || oy < by0 || ox >= bx1 || oy >= by1 || !inside(ox, oy)) d = q;
                    }
                ed[x, y] = d;
            }
        for (int y = 0; y < h; y++)
            for (int x = 0; x < w; x++)
            {
                int d = ed[x, y], px = bx0 + x, py = by0 + y;
                if (d == 0) continue;
                if (d == 1) { Set(px, py, RIM[0]); continue; }
                if (d <= 3)
                {
                    double ang = Math.Atan2(py + 0.5 - ccy, px + 0.5 - ccx);
                    double rad = Math.Sqrt((px - ccx) * (px - ccx) + (py - ccy) * (py - ccy));
                    int block = (int)Math.Floor((ang + Math.PI) * Math.Max(rad, 4) / 3.5);
                    Color c = block % 2 == 0 ? RIM[2] : RIM[1];
                    if (d == 2 && py < ccy) c = RIM[3];
                    if (d == 3 && py > ccy) c = Scale(c, 0.85);
                    Set(px, py, c);
                    continue;
                }
                Set(px, py, SOIL[(int)(Hash(px, py, 7) * 3)]);
            }
        // Leaves, then flowers.
        var spots = new List<int[]>();
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) if (ed[x, y] >= 4) spots.Add(new[] { bx0 + x, by0 + y });
        if (spots.Count == 0) return;
        for (int k = 0; k < spots.Count / 6; k++)
        {
            var s = spots[rng.Next(spots.Count)];
            Leaf(s[0] + rng.NextDouble(), s[1] + rng.NextDouble(), 1.3 + rng.NextDouble());
        }
        int frow = 0;
        for (double fy = by0; fy < by1; fy += 5.5, frow++)
            for (double fx = bx0 + (frow % 2) * 3.5; fx < bx1; fx += 7.0)
            {
                if (rng.NextDouble() < 0.12) continue;
                int px = (int)(fx + rng.NextDouble() * 2 - 1), py = (int)(fy + rng.NextDouble() * 2 - 1);
                int lx = px - bx0, ly = py - by0;
                if (lx < 0 || ly < 0 || lx >= w || ly >= h || ed[lx, ly] < 5) continue;
                double ang = Math.Atan2(py - ccy, px - ccx);
                int s = (int)((ang + Math.PI) / (Math.PI * 2) * kinds.Length) % kinds.Length;
                Flower(kinds[s], px, py);
            }
        if (name != null) SolidMask(name, bx0, by0, bx1, by1, inside, 6);
    }

    protected static void Leaf(double cx, double cy, double r)
    {
        Color[] pal = { H("#24452a"), H("#2f5a2e"), H("#3d6e37"), H("#4f8236") };
        for (int y = (int)(cy - r - 1); y <= (int)(cy + r + 1); y++)
            for (int x = (int)(cx - r - 1); x <= (int)(cx + r + 1); x++)
            {
                double dx = x - cx, dy = y - cy, d = Math.Sqrt(dx * dx + dy * dy);
                if (d > r) continue;
                double t = -dy / r - dx / r * 0.4;
                Set(x, y, pal[t > 0.5 ? 3 : t > -0.1 ? 2 : t > -0.6 ? 1 : 0]);
            }
    }

    protected static void Flower(string kind, int x, int y)
    {
        switch (kind)
        {
            case "rose_red": Rose(x, y, H("#7e1424"), H("#b8213a"), H("#e04a5e")); break;
            case "rose_pink": Rose(x, y, H("#a8506e"), H("#e07a9c"), H("#f6b4c8")); break;
            case "tulip_red": Tulip(x, y, H("#8e1626"), H("#cf2c3e"), H("#f06a72")); break;
            case "tulip_yellow": Tulip(x, y, H("#b8861e"), H("#efc23a"), H("#fbe48a")); break;
            case "tulip_orange": Tulip(x, y, H("#a8501e"), H("#e8803a"), H("#f8b070")); break;
            case "hydrangea_blue": Hydrangea(x, y, H("#2f4f9e"), H("#4f7fd8"), H("#9cc0f6")); break;
            case "hydrangea_purple": Hydrangea(x, y, H("#4a2f8a"), H("#7a52c8"), H("#b09ae8")); break;
            case "lily_white": Lily(x, y, H("#b8bfb0"), H("#f4f4ec"), H("#f0b43a")); break;
            case "lily_yellow": Lily(x, y, H("#b89a2a"), H("#f6dc5a"), H("#e8803a")); break;
        }
    }

    static void Rose(int x, int y, Color dark, Color mid, Color light)
    {
        for (int j = -2; j <= 2; j++)
            for (int i = -2; i <= 2; i++)
            {
                if (Math.Abs(i) == 2 && Math.Abs(j) == 2) continue;
                Color c = mid;
                if (j == 2 || (i == 2 && j > -1)) c = dark;
                else if (j == -2 || (i == -2 && j < 1)) c = light;
                if ((i == 0 && j == 0) || (i == 1 && j == -1) || (i == -1 && j == 1)) c = dark;
                Set(x + i, y + j, c);
            }
    }

    static void Tulip(int x, int y, Color dark, Color mid, Color light)
    {
        Set(x, y + 3, H("#3d6e37")); Set(x, y + 4, H("#2f5a2e")); Set(x - 1, y + 3, H("#4f8236"));
        for (int j = -1; j <= 2; j++)
            for (int i = -1; i <= 1; i++)
            {
                if (j == -1 && i == 0) continue;
                Set(x + i, y + j, i == -1 ? light : i == 1 || j == 2 ? dark : mid);
            }
    }

    static void Hydrangea(int x, int y, Color dark, Color mid, Color light)
    {
        for (int j = -3; j <= 3; j++)
            for (int i = -3; i <= 3; i++)
            {
                double d = Math.Sqrt(i * i + j * j);
                if (d > 2.7) continue;
                Color c = (i + j) % 2 == 0 ? light : mid;
                if (j >= 2 || d > 2.2 && j > 0) c = (i + j) % 2 == 0 ? mid : dark;
                if (d > 2.2 && j <= 0 && (i + j) % 2 != 0) c = dark;
                Set(x + i, y + j, c);
            }
    }

    static void Lily(int x, int y, Color dark, Color mid, Color center)
    {
        int[][] arms = { new[] { 0, -2 }, new[] { 0, -1 }, new[] { -2, 0 }, new[] { -1, 0 }, new[] { 1, 0 }, new[] { 2, 0 }, new[] { 0, 1 }, new[] { 0, 2 },
            new[] { -1, -1 }, new[] { 1, 1 }, new[] { 1, -1 }, new[] { -1, 1 } };
        foreach (var a in arms) Set(x + a[0], y + a[1], a[0] != 0 && a[1] != 0 ? dark : mid);
        Set(x, y, center);
    }

    // ================= Things =================

    // x = left column of the post, by = ground. Not solid.
    protected static void Lamp(int x, int by)
    {
        GroundShadow(x + 2, by, 4, 1.5, 0.7);
        for (int i = -1; i <= 2; i++) { Set(x + i, by, METAL[0]); Set(x + i, by - 1, METAL[1]); }
        for (int y = by - 24; y < by - 1; y++) { Set(x, y, METAL[3]); Set(x + 1, y, METAL[1]); }
        int t = by - 33;
        Set(x, t, METAL[1]); Set(x + 1, t, METAL[1]);
        for (int i = -1; i <= 2; i++) Set(x + i, t + 1, METAL[1]);
        for (int i = -2; i <= 3; i++) { Set(x + i, t + 2, METAL[2]); Set(x + i, t + 8, METAL[1]); }
        for (int y = t + 3; y <= t + 7; y++)
        {
            Set(x - 2, y, METAL[0]); Set(x + 3, y, METAL[0]);
            for (int i = -1; i <= 2; i++) Set(x + i, y, i == -1 && y < t + 6 ? WARM_HI : WARM);
        }
        Glow(x + 0.5, t + 5, 8);
    }

    protected static void Glow(double cx, double cy, double r)
    {
        for (int y = (int)(cy - r); y <= (int)(cy + r); y++)
            for (int x = (int)(cx - r); x <= (int)(cx + r); x++)
            {
                double d = Math.Sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                if (d > r || !In(x, y)) continue;
                if (g[x, y] == WARM || g[x, y] == WARM_HI) continue;
                g[x, y] = Lerp(g[x, y], WARM, 0.22 * (1 - d / r));
            }
    }

    // A bench facing the viewer; (x0, y0) = top-left of the backrest. 30 x 13 cells, solid.
    protected static void Bench(string name, int x0, int y0)
    {
        if (name != null) SolidRect(name, x0, y0, x0 + 30, y0 + 13);
        GroundShadow(x0 + 16, y0 + 13, 16, 2, 0.68);
        for (int y = y0; y <= y0 + 12; y++) { Set(x0 + 2, y, BENCH[1]); Set(x0 + 27, y, BENCH[1]); }
        for (int x = x0; x < x0 + 30; x++)
        {
            Set(x, y0, BENCH[0]); Set(x, y0 + 1, BENCH[4]); Set(x, y0 + 2, BENCH[3]); Set(x, y0 + 3, BENCH[1]);
            Set(x, y0 + 4, BENCH[0]); Set(x, y0 + 5, BENCH[3]); Set(x, y0 + 6, BENCH[2]);
            Set(x, y0 + 7, BENCH[0]);
            Set(x, y0 + 8, BENCH[4]); Set(x, y0 + 9, BENCH[3]); Set(x, y0 + 10, BENCH[2]); Set(x, y0 + 11, BENCH[0]);
        }
        foreach (int lx in new[] { x0 + 2, x0 + 26 })
            for (int y = y0 + 11; y <= y0 + 13; y++) { Set(lx, y, BENCH[1]); Set(lx + 1, y, BENCH[0]); }
        Set(x0, y0, BENCH[0]); Set(x0 + 29, y0, BENCH[0]);
    }

    // Shingle rows for a roof between xl(y) and xr(y), rows of 4 cells, edges trimmed.
    protected static void Shingles(int y0, int y1, Func<int, int> xl, Func<int, int> xr)
    {
        for (int y = y0; y < y1; y++)
        {
            double t = (y - y0) / (double)Math.Max(1, y1 - y0 - 1);
            int a = xl(y), b = xr(y), r = (y - y0) % 4, row = (y - y0) / 4;
            for (int x = a; x < b; x++)
            {
                Color c;
                int sx = (x + 600 + (row % 2) * 3) % 6, shingle = (x + 600 + (row % 2) * 3) / 6;
                if (x == a || x == b - 1 || y == y1 - 1) c = ROOF[0];
                else if (x == a + 1 || x == b - 2 || y == y1 - 2) c = ROOF[5];
                else if (r == 3) c = ROOF[1];
                else if (sx == 0) c = ROOF[2];
                else
                {
                    c = Hash(shingle, row, 12) < 0.35 ? ROOF[3] : ROOF[4];
                    if (r == 0) c = Scale(c, 1.12);
                    c = Scale(c, 1.06 - t * 0.12);
                }
                Set(x, y, c);
            }
        }
    }

    // ================= Helpers =================

    protected static Color H(string h) { return ColorTranslator.FromHtml(h); }
    protected static bool In(int x, int y) { return x >= 0 && y >= 0 && x < CW && y < CH; }
    protected static void Set(int x, int y, Color c) { if (In(x, y)) g[x, y] = c; }
    protected static void Mul(int x, int y, double k) { if (In(x, y)) g[x, y] = Scale(g[x, y], k); }
    protected static Color Scale(Color c, double k) { return Color.FromArgb(Cl(c.R * k), Cl(c.G * k), Cl(c.B * k)); }
    protected static Color Lerp(Color a, Color b, double t) { return Color.FromArgb(Cl(a.R + (b.R - a.R) * t), Cl(a.G + (b.G - a.G) * t), Cl(a.B + (b.B - a.B) * t)); }
    protected static int Cl(double v) { return (int)Math.Max(0, Math.Min(255, Math.Round(v))); }

    protected static bool Ellipse(int x, int y, double cx, double cy, double rx, double ry)
    {
        double nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry;
        return nx * nx + ny * ny <= 1;
    }

    protected static bool InRoundRect(int x, int y, int x0, int y0, int x1, int y1, int r)
    {
        if (x < x0 || x >= x1 || y < y0 || y >= y1) return false;
        int cx = x < x0 + r ? x0 + r : x >= x1 - r ? x1 - r - 1 : x;
        int cy = y < y0 + r ? y0 + r : y >= y1 - r ? y1 - r - 1 : y;
        return (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r;
    }

    protected static double Hash(int x, int y, int s)
    {
        unchecked
        {
            uint h = (uint)(x * 374761393 + y * 668265263 + s * 982451653);
            h = (h ^ (h >> 13)) * 1274126177u;
            h ^= h >> 16;
            return h / (double)uint.MaxValue;
        }
    }

    protected static double VNoise(double x, double y, int s)
    {
        int xi = (int)Math.Floor(x), yi = (int)Math.Floor(y);
        double fx = x - xi, fy = y - yi;
        fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy);
        double a = Hash(xi, yi, s), b = Hash(xi + 1, yi, s), c = Hash(xi, yi + 1, s), d = Hash(xi + 1, yi + 1, s);
        return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
    }

    protected static void Save(string dst)
    {
        int W = CW * CELL, Hh = CH * CELL;
        var bmp = new Bitmap(W, Hh, PixelFormat.Format24bppRgb);
        var data = bmp.LockBits(new Rectangle(0, 0, W, Hh), ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        var bytes = new byte[data.Stride * Hh];
        for (int y = 0; y < Hh; y++)
            for (int x = 0; x < W; x++)
            {
                var c = g[x / CELL, y / CELL];
                int o = y * data.Stride + x * 3;
                bytes[o] = c.B; bytes[o + 1] = c.G; bytes[o + 2] = c.R;
            }
        Marshal.Copy(bytes, 0, data.Scan0, bytes.Length);
        bmp.UnlockBits(data);
        bmp.Save(dst, ImageFormat.Png);
    }
}
