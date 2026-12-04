using System;
using System.Collections.Generic;
using System.Drawing;
using System.Text;

// Draws the painted corridor (the nightmare after the basement) as one pixel-art picture:
// a narrow hall that winds left and right, top to bottom, with a door at the bottom.
// The walls are drawn here; the paintings on them are drawn live by
// scripts/levels/painted_corridor.gd (so they can fall and break), at the FRAMES it prints.
// Drawing helpers are in ../../pixel_art/PixelArt.cs. Positions are in CELLS
// (1 cell = 3 picture pixels = 1.5 game pixels). The layout is in TILES of 12 cells
// (18 game pixels), which the level also uses for the chaser's path finding.
//
// Run from PowerShell (in this folder):
//   Add-Type -Path ..\..\pixel_art\PixelArt.cs, CorridorBuild.cs -ReferencedAssemblies System.Drawing
//   [CorridorBuild]::Run("<full path of the painted_corridor folder>")
// Then paste what it prints into painted_corridor.gd.
public class CorridorBuild : PixelArt
{
    const int T = 12;      // Cells per tile
    const int FACE = 24;   // Height of a wall face, in cells (2 tiles)
    const int MW = 26, MH = 43;  // Map size in tiles

    // Floor, in tiles: x, y, w, h. Halls are 2 tiles wide.
    static readonly int[][] FLOORS = {
        new[] { 2, 3, 21, 2 },   // H1: start (left), run right
        new[] { 21, 3, 2, 8 },   // down
        new[] { 4, 9, 19, 2 },   // H2: left (the left end is a dead end)
        new[] { 12, 9, 2, 8 },   // down from the middle
        new[] { 2, 15, 22, 2 },  // H3: a T, both ways go down
        new[] { 2, 15, 2, 10 },
        new[] { 22, 15, 2, 10 },
        new[] { 2, 23, 22, 2 },  // H4
        new[] { 12, 23, 2, 10 }, // down from the middle
        new[] { 3, 31, 20, 2 },  // H5: a T again
        new[] { 3, 31, 2, 10 },
        new[] { 21, 31, 2, 10 },
        new[] { 3, 39, 20, 2 },  // H6: the door is in its back wall, in the middle
    };
    // The door, in cells (on the wall face above H6).
    const int DOOR_X0 = 147, DOOR_X1 = 165;

    static bool[,] fl;     // Floor cells
    static bool[,] face;   // Wall-face cells

    static Color[] FL = { H("#140c0e"), H("#22161a"), H("#2c1c20"), H("#342226"), H("#3e2a2c") };
    static Color[] PAPER = { H("#2e1018"), H("#44182a"), H("#521e30"), H("#66283a") };
    static Color[] PANEL = { H("#140a08"), H("#24140e"), H("#321c14"), H("#42261a") };
    static Color[] TOP = { H("#060407"), H("#0e0a0e"), H("#1c141a"), H("#2c2026") };

    public static string Run(string outDir)
    {
        int cw = MW * T, ch = MH * T;
        Init(cw, ch, 91);
        fl = new bool[cw, ch];
        face = new bool[cw, ch];
        foreach (var r in FLOORS)
            for (int y = r[1] * T; y < (r[1] + r[3]) * T; y++)
                for (int x = r[0] * T; x < (r[0] + r[2]) * T; x++) fl[x, y] = true;
        // A wall face above every floor cell whose top neighbour isn't floor.
        for (int x = 0; x < cw; x++)
            for (int y = 1; y < ch; y++)
                if (fl[x, y] && !fl[x, y - 1])
                    for (int k = 1; k <= FACE && y - k >= 0 && !fl[x, y - k]; k++) face[x, y - k] = true;

        for (int y = 0; y < ch; y++)
            for (int x = 0; x < cw; x++)
                g[x, y] = fl[x, y] ? Floor(x, y) : face[x, y] ? Face(x, y) : Top(x, y);
        // Shadow at the foot of every wall face.
        for (int y = 1; y < ch; y++)
            for (int x = 0; x < cw; x++)
                if (fl[x, y] && face[x, y - 1]) { Mul(x, y, 0.55); Mul(x, y + 1, 0.7); Mul(x, y + 2, 0.85); }
        // ...and along the side walls.
        for (int y = 0; y < ch; y++)
            for (int x = 1; x < cw - 1; x++)
                if (fl[x, y] && !fl[x - 1, y] && !face[x - 1, y]) { Mul(x, y, 0.7); Mul(x + 1, y, 0.85); }

        var frames = new StringBuilder();
        BackFrames(frames);
        SideFrames(frames);
        int doorTop = Door();

        SolidGreedy("Wall", (x, y) => !fl[x, y]);
        Save(outDir + "\\painted_corridor.png");

        var sb = new StringBuilder();
        sb.Append("const FLOORS := [\n");
        foreach (var r in FLOORS) sb.AppendFormat("\tRect2i({0}, {1}, {2}, {3}),\n", r[0], r[1], r[2], r[3]);
        sb.Append("]\n\nconst FRAMES := [\n").Append(frames).Append("]\n\n");
        sb.AppendFormat("const DOOR := Rect2({0}, {1}, {2}, {3})\n\n", DOOR_X0 * CELL, doorTop * CELL, (DOOR_X1 - DOOR_X0) * CELL, (39 * T - doorTop) * CELL);
        sb.Append(Layout());
        return sb.ToString();
    }

    // Dark parquet.
    static Color Floor(int x, int y)
    {
        int row = y / 4, r = y % 4, len = 14 + (row % 3) * 4, off = (int)(Hash(row, 0, 92) * 20);
        bool seam = (x + off) % len == 0;
        Color c = r == 3 ? FL[0] : seam ? FL[1] : row % 2 == 0 ? FL[3] : FL[2];
        if (r == 0 && !seam) c = FL[4];
        if (Hash(x, y, 93) < 0.06) c = Scale(c, 0.85);
        if (VNoise(x / 11.0, y / 9.0, 94) > 0.72) c = Lerp(c, H("#2a0a10"), 0.35);  // Dark stains
        return c;
    }

    // A wall face: moulding, dark red damask wallpaper, a wood panel, a skirting board.
    static Color Face(int x, int y)
    {
        int j = 0;
        while (y + j + 1 < CH && face[x, y + j + 1]) j++;
        int fromTop = FACE - 1 - j;  // 0 = top row of the face
        if (fromTop < 3) return fromTop == 0 ? TOP[0] : fromTop == 1 ? PANEL[3] : PANEL[1];
        if (fromTop >= FACE - 2) return fromTop == FACE - 1 ? PANEL[0] : PANEL[2];
        if (fromTop >= FACE - 8)
        {
            bool line = fromTop == FACE - 8 || x % 16 == 0;
            return line ? PANEL[0] : fromTop == FACE - 7 ? PANEL[3] : PANEL[2];
        }
        Color c = x % 8 < 1 ? PAPER[1] : PAPER[2];
        int mx = x % 8, my = (fromTop - 3) % 6;
        if ((mx == 4 && (my == 1 || my == 3)) || (my == 2 && (mx == 3 || mx == 5))) c = PAPER[3];  // Damask
        if (fromTop < 5) c = Scale(c, 0.75);
        if (VNoise(x / 5.0, y / 13.0, 95) > 0.74) c = Lerp(c, PAPER[0], 0.6);  // Damp
        return c;
    }

    // Wall tops (seen from above) and the dark beyond them.
    static Color Top(int x, int y)
    {
        bool edge = false, near = false;
        for (int dy = -2; dy <= 2; dy++)
            for (int dx = -2; dx <= 2; dx++)
            {
                int xx = x + dx, yy = y + dy;
                if (!In(xx, yy) || !(fl[xx, yy] || face[xx, yy])) continue;
                if (Math.Abs(dx) + Math.Abs(dy) <= 1) edge = true;
                else near = true;
            }
        return edge ? TOP[3] : near ? TOP[2] : TOP[0];
    }

    // Frames on the wall faces (the back walls): one every so often along each face.
    static void BackFrames(StringBuilder sb)
    {
        for (int y = 1; y < CH; y++)
        {
            int x = 0;
            while (x < CW)
            {
                if (!(fl[x, y] && face[x, y - 1])) { x++; continue; }
                int start = x;
                while (x < CW && fl[x, y] && face[x, y - 1]) x++;
                int end = x;  // Face run [start, end) above floor row y
                int top = y - FACE;
                int px = start + 5;
                while (true)
                {
                    int w = 13 + rng.Next(7), h = 9 + rng.Next(3);
                    if (px + w > end - 4) break;
                    bool onDoor = top + FACE == 39 * T && px + w > DOOR_X0 - 6 && px < DOOR_X1 + 6;
                    if (!onDoor)
                        sb.AppendFormat("\t{{\"side\": \"back\", \"rect\": Rect2({0}, {1}, {2}, {3})}},\n",
                            px * CELL, (top + 4) * CELL, w * CELL, h * CELL);
                    px += w + 8 + rng.Next(8);
                }
            }
        }
    }

    // Frames on the side walls of the halls that go down (seen edge-on, thin).
    static void SideFrames(StringBuilder sb)
    {
        for (int side = -1; side <= 1; side += 2)
            for (int x = 1; x < CW - 1; x++)
            {
                int y = 0;
                while (y < CH)
                {
                    if (!SideWall(x, y, side)) { y++; continue; }
                    int start = y;
                    while (y < CH && SideWall(x, y, side)) y++;
                    if (y - start < 36) continue;
                    for (int py = start + 10; py + 16 < y - 6; py += 30 + rng.Next(10))
                    {
                        int fx = side < 0 ? x - 4 : x + 1;
                        sb.AppendFormat("\t{{\"side\": \"{0}\", \"rect\": Rect2({1}, {2}, {3}, {4})}},\n",
                            side < 0 ? "left" : "right", fx * CELL, py * CELL, 4 * CELL, 16 * CELL);
                    }
                }
            }
    }

    // Floor cell with a wall top on its left (side -1) or right (side 1).
    static bool SideWall(int x, int y, int side)
    {
        int n = x + side;
        return fl[x, y] && In(n, y) && !fl[n, y] && !face[n, y];
    }

    // A tall dark double door in the face above H6, light seeping under it. Returns its top row.
    static int Door()
    {
        int floorY = 39 * T, top = floorY - FACE + 3;
        for (int y = top - 2; y < floorY; y++)
            for (int x = DOOR_X0 - 2; x < DOOR_X1 + 2; x++)
            {
                int i = x - DOOR_X0, w = DOOR_X1 - DOOR_X0;
                Color c;
                if (x < DOOR_X0 || x >= DOOR_X1 || y < top) c = y < top || x == DOOR_X0 - 2 || x == DOOR_X1 + 1 ? PANEL[0] : PANEL[3];
                else if (i == w / 2 || i == w / 2 - 1) c = TOP[0];  // The gap between the two doors
                else
                {
                    int j = y - top;
                    bool inset = (i % (w / 2) == 2 || i % (w / 2) == w / 2 - 3) && j > 2 && j < floorY - top - 3
                        || (j == 3 || j == floorY - top - 4 || j == (floorY - top) / 2) && i % (w / 2) > 2 && i % (w / 2) < w / 2 - 3;
                    c = inset ? H("#2a1610") : H("#4a2a1c");
                    if (i % (w / 2) == 0) c = H("#5e3a26");
                }
                Set(x, y, c);
            }
        int my = (top + floorY) / 2;
        Set(DOOR_X0 + (DOOR_X1 - DOOR_X0) / 2 - 3, my, H("#d8b04a"));
        Set(DOOR_X0 + (DOOR_X1 - DOOR_X0) / 2 + 2, my, H("#d8b04a"));
        // Light under the door, spilling onto the floor.
        for (int y = floorY; y < floorY + 8; y++)
            for (int x = DOOR_X0 - 6; x < DOOR_X1 + 6; x++)
            {
                double t = (y - floorY) / 8.0, s = Math.Abs(x - (DOOR_X0 + DOOR_X1) / 2.0) / ((DOOR_X1 - DOOR_X0) / 2.0 + 6);
                double k = (1 - t) * (1 - s * s);
                if (k > 0) g[x, y] = Lerp(g[x, y], H("#f4e8c8"), 0.55 * k);
            }
        for (int x = DOOR_X0; x < DOOR_X1; x++) Set(x, floorY - 1, H("#f8f0d8"));
        return top - 2;
    }
}
