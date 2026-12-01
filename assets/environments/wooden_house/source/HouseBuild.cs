using System;
using System.Drawing;

// Draws wooden_house.png: the yard above the flower garden, with a log cabin at the top.
// Drawing helpers (grass, hedges, beds, trees, lamps...) are in ../../pixel_art/PixelArt.cs.
// Positions are in CELLS (1 cell = 3 picture pixels).
//
// Run from PowerShell (in this folder):
//   Add-Type -Path ..\..\pixel_art\PixelArt.cs, HouseBuild.cs -ReferencedAssemblies System.Drawing
//   [HouseBuild]::Run("..\wooden_house.png")
// It returns the SOLIDS / LOOKS lists: paste them into scripts/levels/wooden_house.gd.
public class HouseBuild : PixelArt
{
    public static string Run(string dst)
    {
        Init(480, 320, 11);

        Grass();
        Path(InPath);
        // Hedge walls all around, with the way in at the bottom (cells 205..275).
        Hedge("Hedge, top", 0, 0, CW, 18, false, true, false, false);
        Hedge("Hedge, left", 0, 0, 20, CH, false, false, false, true);
        Hedge("Hedge, right", CW - 20, 0, CW, CH, false, false, true, false);
        Hedge("Hedge, bottom-left", 0, 300, 205, CH, true, false, false, true);
        Hedge("Hedge, bottom-right", 275, 300, CW, CH, true, false, true, false);

        Bed("Bed, small left", 140, 128, 22, 12, new[] { "rose_red", "lily_white", "rose_pink" });
        Bed("Bed, small right", 340, 128, 22, 12, new[] { "hydrangea_blue", "tulip_yellow", "rose_pink" });
        Bed("Bed, big left", 100, 200, 58, 34, new[] { "rose_red", "tulip_red", "lily_white", "hydrangea_blue", "rose_pink", "tulip_yellow" });
        Bed("Bed, big right", 380, 200, 58, 34, new[] { "hydrangea_blue", "tulip_orange", "rose_red", "lily_yellow", "hydrangea_purple", "rose_pink" });

        Tree("Tree, top-left", 62, 98, 30);
        Tree("Tree, top-right", 418, 98, 30);
        House();

        Lamp(196, 172); Lamp(283, 172);
        Lamp(196, 262); Lamp(283, 262);
        Bench("Bench", 296, 262);
        Look("bench", 295, 260, 327, 277);
        Bush("Bush, left", 40, 252, 12);
        Bush("Bush, right", 440, 252, 12);

        Save(dst);
        return Layout();
    }

    static bool InPath(int x, int y)
    {
        if (InRoundRect(x, y, 168, 106, 312, 150, 10)) return true;
        if (y < 140) return false;
        double cx = 240 + 5 * Math.Sin(y / 19.0) + 3 * Math.Sin(y / 7.3);
        double hw = 30 + 2 * Math.Sin(y / 11.0);
        return Math.Abs(x + 0.5 - cx) <= hw;
    }

    // ================= The house =================

    const int X0 = 172, X1 = 308;  // Walls (including the log ends)
    const int WT = 62, WB = 104;   // Wall top / bottom
    const int RT = 12, RB = 65;    // Roof top (ridge) / bottom (eave)

    static void House()
    {
        SolidRect("Cabin roof and chimney", 164, 0, 316, 65);
        SolidRect("Cabin walls (the steps are walkable)", X0, 65, X1, WB);
        Look("door", 230, 100, 250, 112);
        Look("window_1", 188, 96, 210, 108);
        Look("window_2", 270, 96, 292, 108);

        // Shadow on the ground and the stone foundation.
        for (int x = X0 - 2; x < X1 + 4; x++) for (int k = 0; k < 4; k++) Mul(x, WB + 4 + k, 0.6 + 0.09 * k);
        for (int y = WB; y < WB + 4; y++)
            for (int x = X0; x < X1; x++)
            {
                bool seam = (x + (y < WB + 2 ? 0 : 3)) % 6 == 0;
                Color c = seam ? STONE[0] : y == WB ? STONE[4] : (x / 6 + y) % 2 == 0 ? STONE[3] : STONE[2];
                Set(x, y, c);
            }
        Set(X0, WB + 3, STONE[0]); Set(X1 - 1, WB + 3, STONE[0]);

        // Log walls: rows of 4 cells, light on top, dark seam at the bottom.
        for (int y = WT; y < WB; y++)
        {
            int r = (y - WT) % 4, row = (y - WT) / 4;
            for (int x = X0 + 4; x < X1 - 4; x++)
            {
                Color c = r == 0 ? LOG[4] : r == 3 ? LOG[0] : row % 2 == 0 ? LOG[3] : LOG[2];
                if (r == 1 || r == 2)
                {
                    if (Hash(x, y, 8) < 0.1) c = Scale(c, 0.9);
                    if (Hash(x / 3, row, 10) < 0.03) c = LOG[1];  // Knot
                }
                Set(x, y, c);
            }
            // Round log ends at both corners.
            foreach (int ex in new[] { X0, X1 - 4 })
                for (int i = 0; i < 4; i++)
                {
                    double dx = i - 1.5, dy = r - 1.5, d = Math.Sqrt(dx * dx + dy * dy);
                    Set(ex + i, y, d > 1.6 ? LOG[0] : d > 0.8 ? LOG[5] : LOG[3]);
                }
        }

        Window(188, 72);
        Window(270, 72);
        Door();
        WallLamp(224, 80);
        WallLamp(255, 80);
        Steps();
        Roof();
        Chimney();
    }

    static void Door()
    {
        int x0 = 229, x1 = 251, y0 = 73;
        for (int y = y0; y < WB; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c;
                if (x == x0 || x == x1 - 1 || y == y0) c = LOG[0];
                else if (x == x0 + 1 || x == x1 - 2 || y == y0 + 1) c = LOG[5];
                else
                {
                    int px = (x - x0 - 2) % 5;
                    c = px == 4 ? H("#2e1d14") : px == 0 ? H("#6e4a32") : H("#553624");
                    if (y < y0 + 4) c = Scale(c, 0.75);
                }
                Set(x, y, c);
            }
        Set(x1 - 5, 89, H("#f0cc5a")); Set(x1 - 5, 90, H("#8a6a2a")); Set(x1 - 6, 89, H("#b8902e"));
    }

    // 22 x 18 window with a flower box under it. Dark inside.
    static void Window(int x0, int y0)
    {
        int w = 22, h = 18;
        for (int y = y0; y < y0 + h; y++)
            for (int x = x0; x < x0 + w; x++)
            {
                int i = x - x0, j = y - y0;
                Color c;
                if (i == 0 || j == 0 || i == w - 1 || j == h - 1) c = LOG[0];
                else if (i <= 2 || j <= 2 || i >= w - 3 || j >= h - 3 || i == w / 2 || i == w / 2 - 1 || j == h / 2) c = j <= 2 || i <= 2 ? LOG[5] : LOG[4];
                else
                {
                    c = Lerp(H("#3a4660"), H("#1c2030"), (i + j) / (double)(w + h));
                    if ((i - j + 40) % 9 == 0 && i + j < 22) c = H("#5d6d8e");  // Reflection
                }
                Set(x, y, c);
            }
        for (int x = x0 - 1; x <= x0 + w; x++) { Set(x, y0 + h, LOG[5]); Set(x, y0 + h + 1, LOG[0]); }
        for (int y = y0 + h + 2; y <= y0 + h + 5; y++)
            for (int x = x0 + 1; x < x0 + w - 1; x++)
                Set(x, y, y == y0 + h + 5 ? LOG[0] : y == y0 + h + 2 ? LOG[4] : LOG[2]);
        Color[] petals = { H("#e04a5e"), H("#f6b4c8"), H("#f6dc5a"), H("#f4f4ec") };
        for (int x = x0 + 2; x < x0 + w - 2; x += 3)
        {
            Set(x, y0 + h + 1, H("#3d6e37")); Set(x + 1, y0 + h + 1, H("#2f5a2e"));
            Set(x, y0 + h, petals[rng.Next(petals.Length)]);
            Set(x + 1, y0 + h - 1 + rng.Next(2), petals[rng.Next(petals.Length)]);
        }
    }

    static void WallLamp(int x, int y)
    {
        Set(x, y - 1, METAL[1]); Set(x + 1, y - 1, METAL[1]);
        for (int j = 0; j < 4; j++) { Set(x - 1, y + j, METAL[0]); Set(x + 2, y + j, METAL[0]); Set(x, y + j, WARM_HI); Set(x + 1, y + j, WARM); }
        Set(x, y + 4, METAL[1]); Set(x + 1, y + 4, METAL[1]);
        Glow(x + 0.5, y + 2, 7);
    }

    static void Steps()
    {
        for (int s = 0; s < 2; s++)
        {
            int y0 = WB + s * 4, xa = 227 - s * 2, xb = 253 + s * 2;
            for (int y = y0; y < y0 + 4; y++)
                for (int x = xa; x < xb; x++)
                {
                    int j = y - y0;
                    Color c = x == xa || x == xb - 1 ? LOG[0] : j == 0 ? LOG[5] : j == 3 ? LOG[0] : (x - xa) % 7 == 0 ? LOG[2] : LOG[4];
                    Set(x, y, c);
                }
        }
    }

    // Shingled roof seen from the front: from the ridge (narrow) down to the eave (wide).
    static void Roof()
    {
        Shingles(RT, RB,
            y => (int)Math.Round(196 - (y - RT) / (double)(RB - RT - 1) * 32),
            y => (int)Math.Round(284 + (y - RT) / (double)(RB - RT - 1) * 32));
        for (int x = 194; x < 286; x++) { Set(x, RT - 3, ROOF[0]); Set(x, RT - 2, ROOF[5]); Set(x, RT - 1, ROOF[4]); }
        Set(194, RT - 2, ROOF[0]); Set(194, RT - 1, ROOF[0]); Set(285, RT - 2, ROOF[0]); Set(285, RT - 1, ROOF[0]);
        for (int x = X0; x < X1; x++) { Mul(x, RB, 0.55); Mul(x, RB + 1, 0.7); Mul(x, RB + 2, 0.85); }
    }

    static void Chimney()
    {
        int x0 = 268, x1 = 282, y0 = 2, y1 = 30;
        for (int y = y0 + 3; y < y1; y++)
        {
            Mul(x1, y, 0.65); Mul(x1 + 1, y, 0.65); Mul(x1 + 2, y, 0.8);
            for (int x = x0; x < x1; x++)
            {
                int rr = (y - y0) % 3, col = (x - x0 + ((y - y0) / 3 % 2) * 2) % 5;
                Color c = x == x0 || x == x1 - 1 ? RIM[0] : rr == 2 || col == 0 ? H("#4a443e") : Hash(x / 5, y / 3, 13) < 0.5 ? RIM[1] : RIM[2];
                if (rr == 0 && col != 0 && x != x0 && x != x1 - 1) c = Scale(c, 1.1);
                Set(x, y, c);
            }
        }
        for (int x = x0 - 1; x <= x1; x++) { Set(x, y0, RIM[0]); Set(x, y0 + 1, RIM[3]); Set(x, y0 + 2, RIM[0]); }
    }
}
