using System;
using System.Drawing;

// Draws flower_garden.png as pixel art. The layout follows the reference picture
// (flower_garden_reference.png): a stone crossroad coming in from the left edge, a path down
// to the bottom edge, a fountain
// in a ring of flower beds, a gazebo and a pond on the right, big round beds at the bottom,
// all closed in by hedge walls. Drawing helpers are in ../../pixel_art/PixelArt.cs.
// Positions are in CELLS (1 cell = 3 picture pixels).
//
// Run from PowerShell (in this folder):
//   Add-Type -Path ..\..\pixel_art\PixelArt.cs, GardenBuild.cs -ReferencedAssemblies System.Drawing
//   [GardenBuild]::Run("..\flower_garden.png")
// It returns the SOLIDS / LOOKS lists: paste them into scripts/levels/flower_garden.gd.
public class GardenBuild : PixelArt
{
    // The fountain square (a circle of stones) and the crescent beds around it.
    // (The falling water is not drawn here: the game animates it, see flower_garden.gd.)
    const int FX = 265, FY = 52, PLAZA_R = 40, RING_R = 58;
    const int GAP = 19;  // Half-width of the path up to the top exit (no bed there)

    public static string Run(string dst)
    {
        Init(560, 254, 5);

        Grass();
        Path(InPath);

        // Hedge walls. Gaps: left (cells y 78..112) from the flower field, top (x 245..285) to the
        // wooden house, bottom (x 225..305) for later.
        Hedge("Hedge, top-left", 0, 0, 245, 18, false, true, false, true);
        Hedge("Hedge, top-right", 285, 0, CW, 18, false, true, true, false);
        Hedge("Hedge, left (top)", 0, 0, 20, 78, false, true, false, true);
        Hedge("Hedge, left (bottom)", 0, 112, 20, CH, true, false, false, true);
        Hedge("Hedge, right", CW - 20, 0, CW, CH, false, false, true, false);
        Hedge("Hedge, bottom-left", 0, 236, 225, CH, true, false, false, true);
        Hedge("Hedge, bottom-right", 305, 236, CW, CH, true, false, true, false);

        // Crescent beds around the fountain.
        BedShape("Bed, left of the fountain", FX - RING_R - 1, 18, FX - GAP + 1, 80, InLeftRing, FX, FY,
            new[] { "rose_red", "rose_pink", "tulip_orange", "lily_white" });
        BedShape("Bed, right of the fountain", FX + GAP - 1, 18, FX + RING_R + 2, 80, InRightRing, FX, FY,
            new[] { "lily_white", "tulip_yellow", "hydrangea_blue", "rose_pink" });
        Fountain(FX, FY);

        // Top-left corner: tree, bench and a strip of flowers along the hedge.
        Tree("Tree, top-left", 52, 60, 24);
        Bench("Bench, top-left", 108, 24);
        Look("bench_1", 106, 22, 140, 42);
        Bed("Bed, along the top hedge (left)", 174, 38, 22, 11, new[] { "hydrangea_blue", "rose_red", "lily_white" });
        // Top-right: flowers, gazebo, tree, pond.
        Bed("Bed, along the top hedge (right)", 358, 40, 26, 12, new[] { "rose_pink", "lily_yellow", "hydrangea_blue" });
        Gazebo(400, 8);
        Tree("Tree, top-right", 506, 62, 24);
        Pond(495, 118, 24, 11);

        // Big beds at the bottom, each with a ring of stones inside.
        Bed("Bed, big left", 125, 180, 70, 44, new[] { "lily_white", "hydrangea_blue", "rose_pink", "tulip_red", "lily_yellow", "hydrangea_purple" });
        Bed(null, 125, 180, 24, 14, new[] { "rose_red" });
        Bed("Bed, big right", 405, 180, 70, 44, new[] { "tulip_orange", "rose_red", "lily_white", "tulip_yellow", "rose_pink", "hydrangea_blue" });
        Bed(null, 405, 180, 24, 14, new[] { "hydrangea_blue", "lily_white" });

        Tree("Tree, left", 34, 178, 18);
        Bench("Bench, right", 486, 148);
        Look("bench_2", 484, 146, 518, 166);
        Sign(318, 118);
        Bush("Bush, bottom-left", 38, 220, 11);
        Bush("Bush, bottom-right", 522, 220, 11);

        Lamp(150, 79); Lamp(380, 79);
        Lamp(225, 150); Lamp(303, 150);
        Lamp(225, 225); Lamp(303, 225);

        Save(dst);
        return Layout();
    }

    static bool InPath(int x, int y)
    {
        double dx = x + 0.5 - FX, dy = y + 0.5 - FY;
        if (dx * dx + dy * dy <= PLAZA_R * PLAZA_R) return true;              // Fountain square
        if (x >= FX - GAP + 1 && x < FX + GAP - 1 && y < FY) return true;      // Up to the top gap
        if (InRoundRect(x, y, -20, 80, 452, 110, 12)) return true;            // Crossroad, out through the left gap
        if (y < 100) return false;
        double cx = 265 + 3 * Math.Sin(y / 17.0);                              // Down to the bottom gap
        double hw = 33 + 2 * Math.Sin(y / 13.0);
        return Math.Abs(x + 0.5 - cx) <= hw;
    }

    static bool InRing(int x, int y)
    {
        double dx = x + 0.5 - FX, dy = y + 0.5 - FY, d = Math.Sqrt(dx * dx + dy * dy);
        return d >= PLAZA_R + 1 && d <= RING_R && y >= 18 && y < 79 && Math.Abs(dx) >= GAP;
    }
    static bool InLeftRing(int x, int y) { return x < FX && InRing(x, y); }
    static bool InRightRing(int x, int y) { return x >= FX && InRing(x, y); }

    // ================= Fountain =================

    static void Fountain(int cx, int cy)
    {
        SolidMask("Fountain", cx - 15, cy - 13, cx + 16, cy + 10,
            (x, y) => Ellipse(x, y, cx, cy, 14.5, 8.5) || (Math.Abs(x + 0.5 - cx) <= 6 && y >= cy - 12 && y < cy));
        Look("fountain", cx - 17, cy - 14, cx + 18, cy + 12);

        GroundShadow(cx + 2, cy + 7, 15, 3, 0.7);
        // Basin: stone rim, water inside with rings of ripples.
        for (int y = cy - 10; y <= cy + 10; y++)
            for (int x = cx - 16; x <= cx + 16; x++)
            {
                double nx = (x + 0.5 - cx) / 14.5, ny = (y + 0.5 - cy) / 8.5, d = Math.Sqrt(nx * nx + ny * ny);
                if (d > 1) continue;
                Color c;
                if (d > 0.93) c = RIM[0];
                else if (d > 0.76) c = y < cy ? RIM[3] : (x / 3 % 2 == 0 ? RIM[2] : RIM[1]);
                else
                {
                    double ring = Math.Sin(d * 22 - 1.0);
                    c = WATER[ny < -0.3 ? 2 : 3];
                    if (ring > 0.85) c = WATER[4];
                    if (ny < -0.45 && d > 0.6) c = WATER[1];  // Shade of the rim
                }
                Set(x, y, c);
            }
        // Basin front face (the stone side you see below the rim).
        for (int x = cx - 13; x <= cx + 13; x++)
        {
            double nx = (x + 0.5 - cx) / 14.5;
            int yb = cy + (int)Math.Round(8.5 * Math.Sqrt(Math.Max(0, 1 - nx * nx)));
            for (int k = 0; k < 3; k++) Set(x, yb + k, k == 2 ? RIM[0] : (x % 4 == 0 ? RIM[0] : RIM[1]));
        }
        // Pedestal and upper bowl.
        for (int y = cy - 9; y <= cy; y++)
            for (int x = cx - 2; x <= cx + 1; x++)
                Set(x, y, x == cx - 2 ? RIM[3] : x == cx + 1 ? RIM[0] : RIM[2]);
        for (int y = cy - 12; y <= cy - 8; y++)
            for (int x = cx - 7; x <= cx + 7; x++)
            {
                double nx = (x + 0.5 - cx) / 7.0, ny = (y + 0.5 - (cy - 10)) / 2.5, d = Math.Sqrt(nx * nx + ny * ny);
                if (d > 1) continue;
                Set(x, y, d > 0.8 ? (y < cy - 10 ? RIM[3] : RIM[0]) : WATER[4]);
            }
        // Spout nozzle in the middle of the bowl. The jet, the falling water, the ripples and
        // the sparkles are animated by the game on top of this.
        Set(cx - 1, cy - 11, RIM[2]); Set(cx, cy - 11, RIM[1]);
        Set(cx - 1, cy - 12, RIM[3]); Set(cx, cy - 12, RIM[2]);
    }

    // ================= Gazebo =================

    // (x0, y0) = top-left of the 66 x 77 cell box. The roof tip is in the middle at the top.
    static void Gazebo(int x0, int y0)
    {
        SolidRect("Gazebo", x0, y0, x0 + 66, y0 + 74);
        Look("gazebo", x0 + 4, y0 + 66, x0 + 62, y0 + 80);
        int cx = x0 + 33, eave = y0 + 32, floorY = y0 + 62;

        GroundShadow(cx + 3, floorY + 13, 34, 5, 0.65);
        // Dark inside, with the back railing and back posts showing.
        for (int y = eave; y < floorY; y++)
            for (int x = x0 + 6; x < x0 + 61; x++)
                Set(x, y, Lerp(H("#2a1d1d"), H("#3d2a22"), (y - eave) / (double)(floorY - eave)));
        foreach (int bx in new[] { x0 + 16, x0 + 49 })
            for (int y = eave; y < floorY; y++) { Set(bx, y, LOG[1]); Set(bx + 1, y, LOG[0]); }
        for (int x = x0 + 6; x < x0 + 61; x++) { Set(x, floorY - 12, LOG[1]); Set(x, floorY - 6, LOG[1]); }

        // Floor: wide planks, with a front face.
        for (int y = floorY; y < floorY + 12; y++)
            for (int x = x0 + 2; x < x0 + 64; x++)
            {
                int j = y - floorY;
                bool cut = (j < 3 && (x < x0 + 2 + (3 - j) * 2 || x >= x0 + 64 - (3 - j) * 2));
                if (cut) continue;
                Color c = j >= 9 ? (j == 11 ? LOG[0] : LOG[1]) : (j % 3 == 0 ? LOG[2] : LOG[4]);
                if (j < 9 && (x - x0 + j / 3 * 4) % 11 == 0) c = LOG[2];
                if (x == x0 + 2 || x == x0 + 63) c = LOG[0];
                Set(x, y, c);
            }
        // Steps down to the path.
        for (int s = 0; s < 2; s++)
            for (int y = floorY + 12 + s * 3; y < floorY + 15 + s * 3; y++)
                for (int x = cx - 10 - s * 2; x < cx + 11 + s * 2; x++)
                {
                    int j = y - floorY - 12 - s * 3;
                    Set(x, y, x == cx - 10 - s * 2 || x == cx + 10 + s * 2 ? LOG[0] : j == 0 ? LOG[5] : j == 2 ? LOG[0] : LOG[3]);
                }
        // Front railing with balusters, open in the middle.
        for (int x = x0 + 4; x < x0 + 62; x++)
        {
            if (x > cx - 9 && x < cx + 9) continue;
            Set(x, floorY - 9, LOG[5]); Set(x, floorY - 8, LOG[1]);
            if ((x - x0) % 3 == 0) for (int y = floorY - 7; y < floorY; y++) Set(x, y, LOG[3]);
        }
        // Front posts, with little brackets under the eave.
        foreach (int px in new[] { x0 + 4, cx - 11, cx + 9, x0 + 59 })
        {
            for (int y = eave; y < floorY + 1; y++)
            {
                Set(px, y, LOG[0]); Set(px + 1, y, LOG[5]); Set(px + 2, y, LOG[3]); Set(px + 3, y, LOG[0]);
            }
            for (int k = 0; k < 4; k++) { Set(px - k, eave + 3 - k, LOG[4]); Set(px + 3 + k, eave + 3 - k, LOG[4]); }
        }
        // Roof: a pointed shingle roof with ridges running down from the tip.
        int tip = y0 + 4;
        Shingles(tip, eave + 2,
            y => (int)Math.Round(cx - 2 - (y - tip) / (double)(eave + 1 - tip) * 33),
            y => (int)Math.Round(cx + 2 + (y - tip) / (double)(eave + 1 - tip) * 33));
        foreach (double side in new[] { -0.45, 0.45 })
            for (int y = tip; y < eave + 1; y++)
            {
                double t = (y - tip) / (double)(eave + 1 - tip);
                int x = (int)Math.Round(cx + side * t * 33);
                Set(x, y, ROOF[0]); Set(x + (side < 0 ? 1 : -1), y, ROOF[5]);
            }
        for (int y = tip; y < eave + 1; y++) Set(cx, y, ROOF[5]);
        for (int y = y0; y < tip; y++) { Set(cx - 1, y, LOG[0]); Set(cx, y, LOG[4]); }
        Set(cx - 1, y0 - 1, LOG[5]); Set(cx, y0 - 1, LOG[4]);
        for (int x = x0 + 4; x < x0 + 62; x++) { Mul(x, eave + 2, 0.5); Mul(x, eave + 3, 0.7); }
    }

    // ================= Pond =================

    static void Pond(int cx, int cy, int rx, int ry)
    {
        SolidMask("Pond", cx - rx - 1, cy - ry - 1, cx + rx + 2, cy + ry + 2, (x, y) => Ellipse(x, y, cx, cy, rx, ry), 6);
        Look("pond", cx - rx - 3, cy - ry - 3, cx + rx + 4, cy + ry + 4);
        for (int y = cy - ry - 1; y <= cy + ry + 1; y++)
            for (int x = cx - rx - 1; x <= cx + rx + 1; x++)
            {
                double nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry, d = Math.Sqrt(nx * nx + ny * ny);
                if (d > 1) continue;
                Color c;
                if (d > 0.92) c = RIM[0];
                else if (d > 0.78) c = ny < 0 ? RIM[3] : ((x + y) / 3 % 2 == 0 ? RIM[2] : RIM[1]);
                else
                {
                    c = ny < -0.35 ? WATER[1] : WATER[2];
                    if (Math.Sin(x * 0.7 + y * 2.1) > 0.93) c = WATER[4];
                }
                Set(x, y, c);
            }
        // Lily pads, one with a pink flower.
        int[][] pads = { new[] { cx - 10, cy + 1 }, new[] { cx + 6, cy - 2 }, new[] { cx + 12, cy + 4 }, new[] { cx - 2, cy + 5 } };
        foreach (var p in pads)
            for (int j = -2; j <= 2; j++)
                for (int i = -3; i <= 3; i++)
                {
                    double d = Math.Sqrt(i * i / 9.0 + j * j / 4.0);
                    if (d > 1 || (i == 1 && j == -1) || (i == 2 && j == -1)) continue;  // Notch
                    Set(p[0] + i, p[1] + j, j < 0 ? H("#7fb04a") : j == 2 ? H("#2f5a2e") : H("#4f8a3a"));
                }
        Set(cx + 6, cy - 3, H("#f6b4c8")); Set(cx + 7, cy - 3, H("#e07a9c")); Set(cx + 6, cy - 4, H("#fbe0ea"));
        // Reeds at the right end.
        for (int k = 0; k < 6; k++)
        {
            int x = cx + rx - 6 + k, top = cy - 9 + rng.Next(4);
            for (int y = top; y < cy - 2; y++) Set(x, y, k % 2 == 0 ? H("#4f8236") : H("#3d6e37"));
            if (k % 2 == 1) { Set(x, top - 1, H("#6a4a2a")); Set(x, top - 2, H("#6a4a2a")); }
        }
    }

    // ================= Sign =================

    // (x, y) = top-left of the board (18 x 9 cells); the post goes down from its middle.
    static void Sign(int x, int y)
    {
        SolidRect("Sign", x + 6, y + 8, x + 12, y + 16);
        Look("sign", x - 2, y - 2, x + 20, y + 20);
        GroundShadow(x + 10, y + 16, 5, 1.5, 0.65);
        for (int j = 9; j < 16; j++) { Set(x + 8, j + y, LOG[0]); Set(x + 9, j + y, LOG[4]); Set(x + 10, j + y, LOG[2]); Set(x + 11, j + y, LOG[0]); }
        for (int j = 0; j < 9; j++)
            for (int i = 0; i < 18; i++)
            {
                Color c = i == 0 || j == 0 || i == 17 || j == 8 ? LOG[0] : j == 1 ? LOG[5] : LOG[4];
                Set(x + i, y + j, c);
            }
        // "FLOWER / GARDEN" as tiny dark marks.
        int[] l1 = { 1, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1 }, l2 = { 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 0, 1, 1 };
        for (int i = 0; i < 13; i++) { if (l1[i] == 1) Set(x + 3 + i, y + 3, LOG[0]); if (l2[i] == 1) Set(x + 3 + i, y + 5, LOG[0]); }
    }
}
