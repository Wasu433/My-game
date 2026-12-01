using System;
using System.Drawing;
using System.Text;

// Draws the inside of the wooden house as pixel art, one picture per floor:
//   house_floor_1.png: entrance hall, living room (dining table, sofa, TV, stairs up), kitchen, bathroom
//   house_floor_2.png: upstairs corridor (3 closed doors, stairs down)
//   house_bedroom_1.png, house_bathroom_2.png, house_bedroom_2.png: the upstairs rooms, each on its own map
// Drawing helpers are in ../../pixel_art/PixelArt.cs. Positions are in CELLS
// (1 cell = 3 picture pixels = 1.5 game pixels).
//
// Collisions are worked out from the drawing: floors are walkable; walls, the void outside
// and furniture are solid. The SOLIDS / LOOKS it prints go into
// scripts/levels/house_floor_1.gd and house_floor_2.gd.
//
// Run from PowerShell (in this folder):
//   Add-Type -Path ..\..\pixel_art\PixelArt.cs, InteriorBuild.cs -ReferencedAssemblies System.Drawing
//   [InteriorBuild]::Run("..")
public class InteriorBuild : PixelArt
{
    static bool[,] walk;

    static Color VOID = H("#0b0a0f");
    static Color[] PLANK = { H("#4a2f20"), H("#6e4a32"), H("#7c5238"), H("#86593a"), H("#9a6c48") };
    static Color[] TILE_B = { H("#7d838c"), H("#c4cad1"), H("#d4dae0") };
    static Color[] TILE_K = { H("#6e5a48"), H("#d8c8a8"), H("#c2ad88") };
    static Color[] WALLP = { H("#3e3448"), H("#6c5e78"), H("#7a6a86"), H("#8a7a96") };
    static Color[] CAP = { H("#1e1822"), H("#3a3040"), H("#4a3e52") };
    static Color[] TRIM = { H("#3d281d"), H("#5a3a26"), H("#7c5238") };
    static Color[] WOOD = { H("#3d281d"), H("#6e4a32"), H("#8d6142"), H("#a57a50"), H("#c09466") };
    static Color[] FAB = { H("#2e1418"), H("#5e2c32"), H("#7a3a40"), H("#94505a") };
    static Color[] WHITE = { H("#6a6e76"), H("#b8bcc4"), H("#dce0e6"), H("#f4f6f8") };
    static Color[] GOLD = { H("#6a4a1a"), H("#a8822e"), H("#d8b04a") };
    static Color GLASS_TOP = H("#d4ecf2"), GLASS_BOT = H("#8fb8c8");

    public static string Run(string outDir)
    {
        var sb = new StringBuilder();
        sb.Append("=== FLOOR 1 ===\n").Append(Floor1(outDir + "\\house_floor_1.png"));
        sb.Append("\n=== CORRIDOR ===\n").Append(Corridor(outDir + "\\house_floor_2.png"));
        sb.Append("\n=== BIG BEDROOM ===\n").Append(BigBedroom(outDir + "\\house_bedroom_1.png"));
        sb.Append("\n=== BATHROOM ===\n").Append(Bathroom(outDir + "\\house_bathroom_2.png"));
        sb.Append("\n=== SMALL BEDROOM ===\n").Append(SmallBedroom(outDir + "\\house_bedroom_2.png"));
        return sb.ToString();
    }

    // ================= Floor 1 =================

    static string Floor1(string dst)
    {
        Begin(400, 304, 61);

        // Floors
        TileFloor(24, 64, 118, 190, TILE_K);    // Kitchen
        WoodFloor(124, 64, 376, 190);            // Living room
        WoodFloor(214, 214, 262, 292);           // Entrance hall
        TileFloor(130, 214, 208, 292, TILE_B);   // Bathroom

        // Walls
        WallFace(18, 124, 36, 64);               // Kitchen back wall
        WallFace(124, 382, 36, 64);              // Living room back wall
        Cap(18, 36, 24, 194);                    // Kitchen, left
        Cap(118, 36, 124, 194);                  // Between kitchen and living room
        Cap(376, 36, 382, 194);                  // Living room, right
        Cap(18, 190, 382, 194);                  // Bottom of kitchen and living room
        WallFace(124, 268, 190, 214);            // Back wall of the bathroom and hall
        Cap(124, 190, 130, 298);                 // Bathroom, left
        Cap(208, 190, 214, 298);                 // Between bathroom and hall
        Cap(262, 190, 268, 298);                 // Hall, right
        Cap(124, 292, 268, 298);                 // Bottom

        // Doorways
        PassageDown(220, 256, 190, 214);         // Hall <-> living room
        PassageSide(118, 124, 116, 160, true);   // Kitchen <-> living room
        PassageSide(208, 214, 244, 274, false);  // Hall <-> bathroom
        FrontDoor(228, 248, 292, 304);

        // --- Living room ---
        Window(146, 44, 172, 60);
        Window(290, 44, 316, 60);
        EmptyFrame(184, 46, 196, 58);
        EmptyFrame(264, 46, 276, 58);
        Rug(196, 92, 268, 156, H("#5a3440"), H("#8a5a50"), H("#c8a070"));
        TV(212, 252, 60, 72, 216, 248, 42, 62);
        Solid(212, 60, 252, 72);
        Look("tv", 210, 56, 254, 76);
        Table(218, 104, 246, 118);
        Solid(218, 104, 246, 118);
        SofaBack(204, 136, 260, 152);
        Solid(204, 136, 260, 152);
        Look("sofa", 200, 132, 264, 156);
        FloorLamp(270, 150);
        Solid(268, 146, 274, 151);
        Chair(146, 82, true); Chair(170, 82, true);
        Table(140, 92, 186, 124);
        Plate(148, 100); Plate(172, 100); Plate(148, 112); Plate(172, 112);
        Vase(161, 103);
        Chair(146, 124, false); Chair(170, 124, false);
        Solid(138, 82, 188, 134);
        Look("dining", 136, 80, 190, 138);
        Plant(133, 80);
        Solid(127, 70, 139, 80);
        Look("plant_1", 125, 64, 141, 84);
        Plant(366, 186);
        Solid(360, 176, 372, 186);
        Look("plant_2", 358, 170, 374, 190);
        Look("frame_1", 182, 54, 198, 68);
        Look("frame_2", 262, 54, 278, 68);
        Look("window_1", 144, 54, 174, 68);
        Look("window_2", 288, 54, 318, 68);
        // Stairs up, along the right wall, with a rail on the left.
        Stairwell(336, 372, 36, 64);
        Stairs(336, 64, 372, 140, true);
        Rail(332, 64, 140);
        Solid(332, 64, 336, 140);

        // --- Kitchen ---
        UpperCabinet(46, 42, 68, 56);
        Window(72, 42, 90, 58);
        UpperCabinet(94, 42, 116, 56);
        Counter(42, 64, 118, 80);
        Stove(48, 65);
        Sink(96, 65);
        Solid(42, 64, 118, 80);
        Look("stove", 46, 62, 66, 84);
        Look("sink", 92, 62, 116, 84);
        Fridge(26, 40, 42, 80);
        Solid(24, 64, 42, 80);
        Look("fridge", 24, 60, 44, 84);
        Chair(56, 112, true); Chair(74, 112, true);
        Table(50, 122, 90, 146);
        Plate(58, 130); Plate(78, 130);
        Chair(56, 146, false); Chair(74, 146, false);
        Solid(48, 112, 92, 156);
        Bin(28, 176);
        Solid(26, 176, 36, 188);

        // --- Bathroom ---
        Tub(134, 210, 176, 240);
        Solid(134, 214, 176, 240);
        Look("tub", 132, 210, 178, 244);
        Toilet(186, 206, 202, 232);
        Solid(186, 214, 202, 232);
        Look("toilet", 184, 210, 204, 236);
        BasinCabinet(130, 254, 146, 276);
        Solid(130, 254, 146, 276);
        Look("basin", 128, 250, 150, 280);
        Rug(150, 246, 174, 258, H("#6a8a9a"), H("#8aa8b8"), H("#c8dce4"));
        Towel(180, 196);

        // --- Hall ---
        Rug(226, 278, 250, 290, H("#5a4632"), H("#7a6046"), H("#a08060"));
        ShoeCabinet(252, 222, 262, 252);
        Solid(252, 222, 262, 252);
        Look("shoes", 248, 218, 264, 256);

        return Finish(dst);
    }

    // ================= Upstairs: corridor =================

    // Just the corridor: three closed doors in its back wall (walking into one goes to that
    // room's own map) and the stairs down at the right end.
    static string Corridor(string dst)
    {
        Begin(400, 116, 62);
        WoodFloor(24, 40, 376, 102);
        WallFace(18, 382, 12, 40);
        Cap(18, 12, 24, 108);
        Cap(376, 12, 382, 108);
        Cap(18, 102, 382, 108);

        ClosedDoor(74, 96, 12, 40);    // Big bedroom
        ClosedDoor(182, 204, 12, 40);  // Bathroom
        ClosedDoor(274, 296, 12, 40);  // Small bedroom
        EmptyFrame(40, 20, 52, 32);
        EmptyFrame(134, 20, 146, 32);
        EmptyFrame(230, 20, 242, 32);
        Look("frame_4", 38, 30, 54, 46);
        Look("frame_5", 132, 30, 148, 46);
        Look("frame_6", 228, 30, 244, 46);
        Rug(40, 64, 330, 80, H("#5a3440"), H("#8a5a50"), H("#c8a070"));
        Plant(30, 58);
        Solid(25, 49, 37, 58);
        Look("plant_3", 24, 44, 40, 62);

        Stairs(342, 42, 376, 102, false);
        Rail(338, 56, 102);
        Solid(338, 56, 342, 102);
        return Finish(dst);
    }

    // A closed wooden door standing in a back wall (x0..x1), from the cap down to the floor.
    static void ClosedDoor(int x0, int x1, int yTop, int yFloor)
    {
        int top = yTop + 6;
        for (int y = top - 2; y < yFloor; y++)
        {
            Set(x0 - 2, y, TRIM[0]); Set(x0 - 1, y, TRIM[2]);
            Set(x1, y, TRIM[2]); Set(x1 + 1, y, TRIM[0]);
        }
        for (int x = x0 - 2; x < x1 + 2; x++) { Set(x, top - 2, TRIM[0]); Set(x, top - 1, TRIM[2]); }
        for (int y = top; y < yFloor; y++)
            for (int x = x0; x < x1; x++)
            {
                int i = x - x0, j = y - top, w = x1 - x0, h = yFloor - top;
                bool inset = (i == 3 || i == w - 4) && j >= 3 && j < h - 3 || (j == 3 || j == h - 4) && i >= 3 && i < w - 3;
                Color c = inset ? WOOD[1] : i < 2 ? WOOD[3] : WOOD[2];
                if (i == 0 || i == w - 1) c = WOOD[0];
                Set(x, y, c);
            }
        Set(x1 - 4, (top + yFloor) / 2, GOLD[2]);
        Set(x1 - 4, (top + yFloor) / 2 + 1, GOLD[0]);
    }

    // ================= Upstairs: rooms =================

    // A room on its own map: floor (fx0, fy0)-(fx1, fy1), walls around it, and the way out
    // through a gap in the bottom wall (doorX0..doorX1), fading into the dark corridor.
    static void RoomShell(int cw, int ch, int fx0, int fy0, int fx1, int fy1, int doorX0, int doorX1, bool tile, int seed)
    {
        Begin(cw, ch, seed);
        if (tile) TileFloor(fx0, fy0, fx1, fy1, TILE_B);
        else WoodFloor(fx0, fy0, fx1, fy1);
        WallFace(fx0 - 6, fx1 + 6, fy0 - 28, fy0);
        Cap(fx0 - 6, fy0 - 28, fx0, fy1 + 6);
        Cap(fx1, fy0 - 28, fx1 + 6, fy1 + 6);
        Cap(fx0 - 6, fy1, fx1 + 6, fy1 + 6);
        WoodFloor(doorX0, fy1, doorX1, ch);
        for (int y = fy1; y < ch; y++)
            for (int x = doorX0; x < doorX1; x++) Mul(x, y, 1.0 - 0.85 * (y - fy1) / (double)(ch - fy1));
        for (int y = fy1; y < fy1 + 6; y++) { Set(doorX0 - 1, y, TRIM[2]); Set(doorX1, y, TRIM[2]); }
    }

    static string BigBedroom(string dst)
    {
        RoomShell(200, 170, 24, 40, 176, 148, 88, 112, false, 63);
        Window(56, 18, 80, 34);
        Look("window_3", 54, 30, 82, 46);
        EmptyFrame(92, 20, 104, 32);
        Look("frame_3", 90, 30, 106, 46);
        Rug(44, 100, 104, 136, H("#3e4a6a"), H("#5a6a8a"), H("#b8c0d8"));
        Bed(30, 32, 70, 92, H("#6d9bd8"), H("#4a72b0"));
        Solid(30, 40, 70, 92);
        Look("bigbed", 28, 40, 72, 96);
        Nightstand(72, 40);
        Solid(72, 40, 84, 52);
        Look("nightstand", 70, 38, 86, 56);
        Wardrobe(128, 14, 162, 56);
        Solid(128, 40, 162, 56);
        Look("wardrobe", 126, 38, 164, 60);
        Desk(124, 104, 170, 120);
        Chair(140, 120, false);
        Solid(124, 104, 170, 130);
        Look("desk", 122, 100, 172, 132);
        return Finish(dst);
    }

    static string Bathroom(string dst)
    {
        RoomShell(160, 170, 24, 40, 136, 148, 68, 92, true, 64);
        Towel(84, 18);
        Tub(28, 36, 72, 64);
        Solid(28, 40, 72, 64);
        Look("tub", 26, 38, 74, 68);
        Toilet(112, 32, 128, 58);
        Solid(112, 40, 128, 58);
        Look("toilet", 110, 38, 130, 62);
        BasinCabinet(118, 96, 136, 116);
        Solid(118, 96, 136, 116);
        Look("basin", 114, 94, 136, 118);
        Rug(40, 90, 66, 104, H("#6a8a9a"), H("#8aa8b8"), H("#c8dce4"));
        return Finish(dst);
    }

    static string SmallBedroom(string dst)
    {
        RoomShell(200, 170, 24, 40, 176, 148, 88, 112, false, 65);
        Window(36, 18, 54, 34);
        Look("window_4", 34, 30, 56, 46);
        Bookshelf(62, 14, 88, 48);
        Solid(62, 40, 88, 48);
        Look("bookshelf", 60, 38, 90, 52);
        EmptyFrame(104, 20, 116, 32);
        Look("frame_7", 102, 30, 118, 46);
        Rug(60, 104, 130, 136, H("#4a5a3a"), H("#6a7a52"), H("#c8c8a0"));
        Bed(140, 32, 170, 84, H("#c8a0b0"), H("#a07888"));
        Solid(140, 40, 170, 84);
        Look("smallbed", 138, 40, 172, 88);
        Easel(96, 66, 116, 100);
        Solid(96, 82, 116, 100);
        Look("easel", 94, 66, 118, 104);
        return Finish(dst);
    }

    // ================= Map helpers =================

    static void Begin(int cw, int ch, int seed)
    {
        Init(cw, ch, seed);
        walk = new bool[cw, ch];
        for (int y = 0; y < ch; y++) for (int x = 0; x < cw; x++) g[x, y] = VOID;
    }

    static string Finish(string dst)
    {
        SolidGreedy("Wall / furniture", (x, y) => !walk[x, y]);
        Save(dst);
        return Layout();
    }

    static void Walk(int x0, int y0, int x1, int y1, bool v)
    {
        for (int y = y0; y < y1; y++) for (int x = x0; x < x1; x++) if (In(x, y)) walk[x, y] = v;
    }

    // Marks a furniture footprint as solid.
    static void Solid(int x0, int y0, int x1, int y1) { Walk(x0, y0, x1, y1, false); }

    static void Fill(int x0, int y0, int x1, int y1, Color c)
    {
        for (int y = y0; y < y1; y++) for (int x = x0; x < x1; x++) Set(x, y, c);
    }

    static void Outline(int x0, int y0, int x1, int y1, Color c)
    {
        for (int x = x0; x < x1; x++) { Set(x, y0, c); Set(x, y1 - 1, c); }
        for (int y = y0; y < y1; y++) { Set(x0, y, c); Set(x1 - 1, y, c); }
    }

    // ================= Floors and walls =================

    static void WoodFloor(int x0, int y0, int x1, int y1)
    {
        Walk(x0, y0, x1, y1, true);
        for (int y = y0; y < y1; y++)
        {
            int row = (y - y0) / 4, r = (y - y0) % 4, len = 16 + (row % 3) * 4, off = (int)(Hash(row, 0, 31) * 20);
            for (int x = x0; x < x1; x++)
            {
                bool seam = (x - x0 + off) % len == 0;
                Color c = r == 3 ? PLANK[0] : seam ? PLANK[1] : row % 2 == 0 ? PLANK[3] : PLANK[2];
                if (r == 0 && !seam) c = Scale(c, 1.08);
                if ((r == 1 || r == 2) && Hash(x, y, 32) < 0.08) c = Scale(c, 0.9);
                Set(x, y, c);
            }
        }
    }

    static void TileFloor(int x0, int y0, int x1, int y1, Color[] t)
    {
        Walk(x0, y0, x1, y1, true);
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                int i = x - x0, j = y - y0;
                Color c = i % 6 == 0 || j % 6 == 0 ? t[0] : (i / 6 + j / 6) % 2 == 0 ? t[1] : t[2];
                if (i % 6 == 1 && j % 6 == 1) c = Scale(c, 1.06);
                Set(x, y, c);
            }
    }

    // A back wall seen from the room in front of it: a dark top (4 rows), wallpaper,
    // a baseboard, and a shadow on the floor below. Solid.
    static void WallFace(int x0, int x1, int yTop, int yFloor)
    {
        Walk(x0, yTop, x1, yFloor, false);
        for (int y = yTop; y < yFloor; y++)
            for (int x = x0; x < x1; x++)
            {
                int j = y - yTop;
                Color c;
                if (j < 4) c = j == 0 || j == 3 ? CAP[0] : j == 1 ? CAP[2] : CAP[1];
                else if (y >= yFloor - 3) c = y == yFloor - 3 ? TRIM[2] : y == yFloor - 1 ? TRIM[0] : TRIM[1];
                else
                {
                    c = (x - x0) % 8 < 2 ? WALLP[2] : WALLP[1];
                    if ((x - x0) % 8 == 5 && j % 6 == 3) c = WALLP[3];
                    if (j < 7) c = Scale(c, 0.75 + 0.035 * (j - 4));
                }
                Set(x, y, c);
            }
        for (int x = x0; x < x1; x++) { Mul(x, yFloor, 0.7); Mul(x, yFloor + 1, 0.82); Mul(x, yFloor + 2, 0.92); }
    }

    // A wall seen from above (side walls and the bottom edge). Solid.
    static void Cap(int x0, int y0, int x1, int y1)
    {
        Walk(x0, y0, x1, y1, false);
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
                Set(x, y, x == x0 || x == x1 - 1 || y == y0 || y == y1 - 1 ? CAP[0] : y == y0 + 1 ? CAP[2] : CAP[1]);
    }

    // An open doorway through a back wall (x0..x1), from the room above (yTop) to the room below (yFloor).
    static void PassageDown(int x0, int x1, int yTop, int yFloor)
    {
        WoodFloor(x0, yTop, x1, yFloor);
        for (int y = yTop; y < yFloor; y++)
            for (int x = x0; x < x1; x++) Mul(x, y, 0.72 + 0.2 * (y - yTop) / (double)(yFloor - yTop));
        for (int y = yTop; y < yFloor; y++)
        {
            Set(x0 - 2, y, TRIM[0]); Set(x0 - 1, y, TRIM[2]);
            Set(x1, y, TRIM[2]); Set(x1 + 1, y, TRIM[0]);
        }
    }

    // An open doorway through a side wall (x0..x1 wide), between y0 and y1.
    static void PassageSide(int x0, int x1, int y0, int y1, bool tile)
    {
        WoodFloor(x0, y0, x1, y1);
        for (int x = x0 - 1; x <= x1; x++) { Set(x, y0 - 1, TRIM[2]); Set(x, y1, TRIM[0]); }
    }

    // The front door at the bottom of the hall: open, with daylight outside.
    static void FrontDoor(int x0, int x1, int y0, int y1)
    {
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
                Set(x, y, Lerp(H("#e8dcb0"), H("#a8c880"), (y - y0) / (double)(y1 - y0)));
        for (int y = y0; y < y1; y++) { Set(x0 - 1, y, TRIM[2]); Set(x1, y, TRIM[2]); }
        Walk(x0, y0, x1, y1, true);
    }

    // The dark opening above the stairs (where they go up through the ceiling).
    static void Stairwell(int x0, int x1, int yTop, int yFloor)
    {
        for (int y = yTop; y < yFloor; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c = Lerp(H("#0e0a10"), H("#2a1e1a"), (y - yTop) / (double)(yFloor - yTop));
                if ((y - yTop) % 6 == 5) c = Scale(c, 1.4);
                Set(x, y, c);
            }
    }

    // ================= Wall things =================

    static void Window(int x0, int y0, int x1, int y1)
    {
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c = Lerp(GLASS_TOP, GLASS_BOT, (y - y0) / (double)(y1 - y0));
                if ((x - y + 64) % 9 == 0 && x - x0 < (x1 - x0) / 2) c = Scale(c, 1.08);
                Set(x, y, c);
            }
        int mx = (x0 + x1) / 2, my = (y0 + y1) / 2;
        for (int x = x0; x < x1; x++) Set(x, my, WOOD[3]);
        for (int y = y0; y < y1; y++) Set(mx, y, WOOD[3]);
        Outline(x0 - 1, y0 - 1, x1 + 1, y1 + 1, WOOD[3]);
        Outline(x0 - 2, y0 - 2, x1 + 2, y1 + 2, WOOD[0]);
        for (int x = x0 - 2; x < x1 + 2; x++) { Set(x, y1 + 1, WOOD[4]); Set(x, y1 + 2, WOOD[0]); }  // Sill
        // Curtains on both sides.
        Color[] cur = { H("#6a3440"), H("#9a5a66"), H("#b8707c") };
        for (int y = y0 - 3; y < y1 + 2; y++)
            for (int k = 0; k < 3; k++)
            {
                Set(x0 - 5 + k, y, cur[(k + y / 3) % 3]);
                Set(x1 + 2 + k, y, cur[(2 - k + y / 3) % 3]);
            }
        for (int x = x0 - 6; x < x1 + 6; x++) Set(x, y0 - 4, METAL[2]);  // Rod
    }

    // An empty picture frame (like the ones in her bedroom).
    static void EmptyFrame(int x0, int y0, int x1, int y1)
    {
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                bool border = x < x0 + 2 || x >= x1 - 2 || y < y0 + 2 || y >= y1 - 2;
                Set(x, y, border ? (y < y0 + 1 || x < x0 + 1 ? GOLD[2] : GOLD[1]) : WALLP[0]);
            }
        Outline(x0, y0, x1, y1, GOLD[0]);
    }

    static void UpperCabinet(int x0, int y0, int x1, int y1)
    {
        Fill(x0, y0, x1, y1, WOOD[2]);
        Outline(x0, y0, x1, y1, WOOD[0]);
        int mid = (x0 + x1) / 2;
        for (int y = y0 + 1; y < y1 - 1; y++) Set(mid, y, WOOD[0]);
        for (int x = x0 + 1; x < x1 - 1; x++) Set(x, y0 + 1, WOOD[3]);
        Set(mid - 2, y1 - 4, WHITE[2]); Set(mid + 2, y1 - 4, WHITE[2]);
        for (int x = x0; x < x1; x++) Mul(x, y1, 0.75);
    }

    static void Towel(int x, int y)
    {
        for (int i = -1; i < 7; i++) Set(x + i, y, METAL[2]);
        Fill(x, y + 1, x + 6, y + 12, H("#c86a6a"));
        for (int j = 1; j < 12; j++) Set(x + 5, y + j, H("#9a4a4a"));
        for (int i = 0; i < 6; i++) { Set(i + x, y + 9, H("#f0e0e0")); }
    }

    // ================= Furniture =================

    static void Rug(int x0, int y0, int x1, int y1, Color dark, Color mid, Color light)
    {
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                int dx = Math.Min(x - x0, x1 - 1 - x), dy = Math.Min(y - y0, y1 - 1 - y), d = Math.Min(dx, dy);
                Color c;
                if (d == 0) c = dark;
                else if (d < 3) c = (x + y) % 4 < 2 ? light : mid;
                else if (d == 3) c = dark;
                else
                {
                    int cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
                    int dd = Math.Abs(x - cx) + Math.Abs(y - cy) * 2;
                    c = dd % 10 < 2 ? light : mid;
                }
                Set(x, y, c);
            }
    }

    // A wooden table: top surface with a darker front edge.
    static void Table(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) Mul(x, y1, 0.65);
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c = y >= y1 - 3 ? WOOD[1] : (y - y0) % 5 == 4 ? WOOD[2] : WOOD[3];
                if (y == y0) c = WOOD[4];
                if (x == x0 || x == x1 - 1 || y == y1 - 1) c = WOOD[0];
                Set(x, y, c);
            }
    }

    static void Plate(int x, int y)
    {
        Fill(x, y, x + 6, y + 4, WHITE[3]);
        Set(x, y, WOOD[3]); Set(x + 5, y, WOOD[3]); Set(x, y + 3, WOOD[3]); Set(x + 5, y + 3, WOOD[3]);
        Fill(x + 2, y + 1, x + 4, y + 3, WHITE[1]);
    }

    static void Vase(int x, int y)
    {
        Fill(x, y + 2, x + 4, y + 7, H("#5a7ab8"));
        Set(x, y + 2, H("#8aa8e0"));
        Set(x + 1, y, H("#e04a5e")); Set(x + 2, y - 1, H("#f6dc5a")); Set(x + 3, y, H("#f6b4c8"));
        Set(x + 2, y + 1, H("#3d6e37")); Set(x + 1, y + 1, H("#3d6e37"));
    }

    // 10 x 10 chair. backTop = the backrest is on the far (top) side.
    static void Chair(int x0, int y0, bool backTop)
    {
        int seatY = backTop ? y0 + 3 : y0;
        for (int y = seatY; y < seatY + 6; y++)
            for (int x = x0; x < x0 + 10; x++)
                Set(x, y, x == x0 || x == x0 + 9 || y == seatY + 5 ? WOOD[0] : y == seatY ? WOOD[4] : WOOD[3]);
        int by = backTop ? y0 : y0 + 6;
        for (int y = by; y < by + 3 + (backTop ? 0 : 1); y++)
            for (int x = x0; x < x0 + 10; x++)
                Set(x, y, y == by ? WOOD[3] : WOOD[1]);
        if (!backTop) for (int y = y0 + 6; y < y0 + 10; y++) { Set(x0, y, WOOD[0]); Set(x0 + 9, y, WOOD[0]); }
    }

    // A sofa seen from behind (it faces the TV).
    static void SofaBack(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) { Mul(x, y1, 0.6); Mul(x, y1 + 1, 0.8); }
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                bool arm = x < x0 + 6 || x >= x1 - 6;
                Color c;
                if (arm) c = y < y0 + 2 ? FAB[3] : y < y0 + 4 ? FAB[2] : FAB[1];
                else if (y < y0 + 3) continue;  // You see over the backrest a little
                else c = y < y0 + 5 ? FAB[3] : y < y0 + 7 ? FAB[2] : FAB[1];
                if (!arm && (x - x0) % 14 == 6 && y > y0 + 6) c = FAB[0];  // Seams between the cushions
                Set(x, y, c);
            }
        for (int x = x0 + 6; x < x1 - 6; x++) { Set(x, y0, FAB[2]); Set(x, y0 + 1, FAB[3]); Set(x, y0 + 2, FAB[1]); }  // Seat cushions behind
        Outline(x0, y0, x1, y1, FAB[0]);
        for (int y = y1 - 1; y < y1 + 1; y++) { Set(x0 + 2, y, WOOD[0]); Set(x1 - 3, y, WOOD[0]); }
    }

    // TV cabinet (stand) and a screen standing on it.
    static void TV(int sx0, int sx1, int sy0, int sy1, int tx0, int tx1, int ty0, int ty1)
    {
        for (int x = sx0 + 1; x < sx1 + 1; x++) Mul(x, sy1, 0.65);
        for (int y = sy0; y < sy1; y++)
            for (int x = sx0; x < sx1; x++)
            {
                Color c = y < sy0 + 3 ? (y == sy0 ? WOOD[4] : WOOD[3]) : WOOD[2];
                if (y >= sy0 + 3 && (x - sx0) % 13 == 0) c = WOOD[0];
                if (x == sx0 || x == sx1 - 1 || y == sy1 - 1) c = WOOD[0];
                Set(x, y, c);
            }
        for (int k = 0; k < 3; k++) Set(sx0 + 6 + k * 13, sy0 + 7, GOLD[2]);
        // Screen.
        Fill((tx0 + tx1) / 2 - 3, ty1, (tx0 + tx1) / 2 + 3, sy0 + 1, METAL[1]);
        for (int y = ty0; y < ty1; y++)
            for (int x = tx0; x < tx1; x++)
            {
                Color c;
                if (x < tx0 + 2 || x >= tx1 - 2 || y < ty0 + 2 || y >= ty1 - 2) c = H("#1a1a22");
                else
                {
                    c = Lerp(H("#2c3240"), H("#12141a"), (y - ty0) / (double)(ty1 - ty0));
                    if ((x - y + 80) % 11 == 0 && x - tx0 < (tx1 - tx0) / 2) c = H("#3e4658");
                }
                Set(x, y, c);
            }
        Set(tx1 - 4, ty1 - 2, H("#d83030"));  // Standby light
    }

    static void FloorLamp(int x, int by)
    {
        GroundShadow(x + 1, by, 4, 1.5, 0.7);
        Fill(x - 2, by - 1, x + 3, by + 1, METAL[0]);
        for (int y = by - 26; y < by - 1; y++) { Set(x, y, METAL[2]); }
        for (int j = 0; j < 6; j++)
            for (int i = -3 - j / 2; i <= 3 + j / 2; i++)
                Set(x + i, by - 33 + j, j == 5 ? H("#c8b888") : H("#ece0b8"));
        Glow(x, by - 28, 10);
    }

    static void Plant(int cx, int by)
    {
        GroundShadow(cx + 1, by, 6, 2, 0.7);
        for (int y = by - 8; y < by; y++)
            for (int x = cx - 5; x <= cx + 5; x++)
            {
                int inset = (y - (by - 8)) / 4;
                if (x < cx - 5 + inset || x > cx + 5 - inset) continue;
                Set(x, y, y == by - 8 ? H("#c8784a") : x < cx - 2 ? H("#b0603a") : H("#8a4628"));
            }
        Foliage(cx, by - 15, 6, 6, 2.0, 3.0, 3.0);
    }

    // Stairs. up = they go up toward the top of the map (darker further up);
    // otherwise they go down toward the bottom (darker further down).
    static void Stairs(int x0, int y0, int x1, int y1, bool up)
    {
        Walk(x0, y0, x1, y1, true);
        for (int y = y0; y < y1; y++)
        {
            double t = (y - y0) / (double)(y1 - y0);
            double k = up ? 0.55 + 0.45 * t : 1.0 - 0.6 * t;
            int r = (y - y0) % 6;
            for (int x = x0; x < x1; x++)
            {
                Color c = r == 0 ? PLANK[4] : r < 4 ? PLANK[3] : r == 4 ? PLANK[1] : PLANK[0];
                if (x == x0 || x == x1 - 1) c = TRIM[0];
                Set(x, y, Scale(c, k));
            }
        }
    }

    // A wooden stair rail, 4 cells wide, from y0 to y1 at x0.
    static void Rail(int x0, int y0, int y1)
    {
        for (int y = y0; y < y1; y++)
        {
            Set(x0, y, WOOD[0]); Set(x0 + 1, y, WOOD[4]); Set(x0 + 2, y, WOOD[3]); Set(x0 + 3, y, WOOD[0]);
            if ((y - y0) % 10 == 0) for (int i = -1; i < 5; i++) { Set(x0 + i, y, WOOD[4]); Set(x0 + i, y + 1, WOOD[1]); }
        }
    }

    // ================= Kitchen =================

    static void Counter(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) Mul(x, y1, 0.65);
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c;
                if (y < y0 + 7) c = y == y0 + 6 ? H("#a8a49c") : y == y0 ? H("#eceae4") : H("#d8d4cc");
                else
                {
                    c = (x - x0) % 12 == 0 ? WOOD[0] : WOOD[2];
                    if ((x - x0) % 12 == 9 && y == y0 + 10) c = WHITE[2];
                }
                if (x == x0 || x == x1 - 1 || y == y1 - 1) c = WOOD[0];
                Set(x, y, c);
            }
    }

    static void Stove(int x0, int y0)
    {
        Fill(x0, y0, x0 + 16, y0 + 6, H("#2a2a30"));
        foreach (int bx in new[] { x0 + 3, x0 + 11 })
        {
            Set(bx - 1, y0 + 2, METAL[3]); Set(bx, y0 + 1, METAL[3]); Set(bx + 1, y0 + 2, METAL[3]); Set(bx, y0 + 3, METAL[3]);
        }
    }

    static void Sink(int x0, int y0)
    {
        Fill(x0, y0, x0 + 16, y0 + 6, H("#9aa2aa"));
        Fill(x0 + 2, y0 + 1, x0 + 14, y0 + 5, H("#6a727a"));
        Set(x0 + 8, y0, WHITE[3]); Set(x0 + 8, y0 + 1, WHITE[2]);
    }

    static void Fridge(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) Mul(x, y1, 0.6);
        int split = y0 + (y1 - y0) * 2 / 5;
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c = x == x0 + 1 ? WHITE[3] : x >= x1 - 3 ? WHITE[1] : WHITE[2];
                if (y == split) c = WHITE[0];
                if (x == x0 || x == x1 - 1 || y == y0 || y == y1 - 1) c = WHITE[0];
                Set(x, y, c);
            }
        for (int y = split - 6; y < split - 1; y++) Set(x1 - 4, y, METAL[1]);
        for (int y = split + 2; y < split + 9; y++) Set(x1 - 4, y, METAL[1]);
    }

    static void Bin(int x0, int y0)
    {
        for (int y = y0; y < y0 + 12; y++)
            for (int x = x0; x < x0 + 8; x++)
                Set(x, y, y < y0 + 2 ? METAL[3] : x < x0 + 2 ? METAL[3] : x > x0 + 5 ? METAL[1] : METAL[2]);
    }

    // ================= Bathroom =================

    static void Tub(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) Mul(x, y1, 0.65);
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                int d = Math.Min(Math.Min(x - x0, x1 - 1 - x), Math.Min(y - y0, y1 - 1 - y));
                Color c;
                if (d == 0) c = WHITE[0];
                else if (d < 3) c = y < y0 + 3 ? WHITE[3] : WHITE[2];
                else
                {
                    c = Lerp(H("#a8bcc8"), H("#c8d8e0"), (y - y0) / (double)(y1 - y0));
                    if (d == 3 && y < (y0 + y1) / 2) c = H("#8a9eaa");
                }
                Set(x, y, c);
            }
        int mx = (x0 + x1) / 2;
        Fill(mx - 1, y0 + 1, mx + 2, y0 + 4, METAL[3]);
        Set(mx, y0 + 4, METAL[2]);
    }

    static void Toilet(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) Mul(x, y1, 0.65);
        int tankB = y0 + 9;
        for (int y = y0; y < tankB; y++)
            for (int x = x0; x < x1; x++)
                Set(x, y, x == x0 || x == x1 - 1 || y == y0 || y == tankB - 1 ? WHITE[0] : y == y0 + 1 ? WHITE[3] : WHITE[2]);
        double cx = (x0 + x1) / 2.0, cy = (tankB + y1) / 2.0, rx = (x1 - x0) / 2.0 - 1, ry = (y1 - tankB) / 2.0;
        for (int y = tankB; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                double nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry, d = nx * nx + ny * ny;
                if (d > 1) continue;
                Set(x, y, d > 0.75 ? WHITE[0] : d > 0.4 ? WHITE[3] : H("#a8bcc8"));
            }
    }

    static void BasinCabinet(int x0, int y0, int x1, int y1)
    {
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
                Set(x, y, x == x0 || x == x1 - 1 || y == y0 || y == y1 - 1 ? WOOD[0] : (y - y0) % 7 == 0 ? WOOD[1] : WOOD[3]);
        double cx = (x0 + x1) / 2.0, cy = (y0 + y1) / 2.0, rx = (x1 - x0) / 2.0 - 2, ry = (y1 - y0) / 2.0 - 3;
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                double nx = (x + 0.5 - cx) / rx, ny = (y + 0.5 - cy) / ry, d = nx * nx + ny * ny;
                if (d > 1) continue;
                Set(x, y, d > 0.6 ? WHITE[3] : H("#b8c8d0"));
            }
        Set(x0 + 2, (int)cy, METAL[3]); Set(x0 + 3, (int)cy, METAL[2]);
    }

    // ================= Bedrooms =================

    // A bed seen from above with the headboard at the top (it can stand over the wall face).
    static void Bed(int x0, int y0, int x1, int y1, Color blanket, Color blanketDark)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) { Mul(x, y1, 0.6); Mul(x, y1 + 1, 0.8); }
        for (int y = y0; y < y0 + 7; y++)
            for (int x = x0; x < x1; x++)
                Set(x, y, x == x0 || x == x1 - 1 || y == y0 ? WOOD[0] : y == y0 + 1 ? WOOD[4] : y == y0 + 6 ? WOOD[1] : WOOD[3]);
        Fill(x0 + 1, y0 + 7, x1 - 1, y1 - 1, WHITE[2]);  // Sheet
        int pillows = x1 - x0 > 32 ? 2 : 1, pw = (x1 - x0 - 4) / pillows;
        for (int p = 0; p < pillows; p++)
        {
            int px0 = x0 + 2 + p * pw + 1, px1 = x0 + 2 + (p + 1) * pw - 1;
            for (int y = y0 + 8; y < y0 + 15; y++)
                for (int x = px0; x < px1; x++)
                {
                    bool corner = (x == px0 || x == px1 - 1) && (y == y0 + 8 || y == y0 + 14);
                    if (corner) continue;
                    Set(x, y, y == y0 + 14 || x == px1 - 1 ? WHITE[1] : y == y0 + 8 ? WHITE[3] : WHITE[2]);
                }
        }
        int top = y0 + 17;
        for (int y = top; y < y1 - 1; y++)
            for (int x = x0 + 1; x < x1 - 1; x++)
            {
                Color c = y < top + 3 ? (y == top ? WHITE[3] : WHITE[2]) : x >= x1 - 4 ? blanketDark : blanket;
                if (y == top + 3) c = Lerp(blanket, WHITE[3], 0.4);
                if (y > top + 3 && Hash(x / 3, y / 3, 41) < 0.06) c = blanketDark;
                Set(x, y, c);
            }
        Outline(x0, y0 + 7, x1, y1, WOOD[0]);
        for (int x = x0; x < x1; x++) Set(x, y1 - 1, blanketDark);
        Set(x0, y1 - 1, WOOD[0]); Set(x1 - 1, y1 - 1, WOOD[0]);
    }

    static void Nightstand(int x0, int y0)
    {
        for (int x = x0 + 1; x < x0 + 13; x++) Mul(x, y0 + 12, 0.65);
        for (int y = y0; y < y0 + 12; y++)
            for (int x = x0; x < x0 + 12; x++)
                Set(x, y, x == x0 || x == x0 + 11 || y == y0 + 11 ? WOOD[0] : y < y0 + 3 ? WOOD[3] : y == y0 + 7 ? WOOD[0] : WOOD[2]);
        Set(x0 + 6, y0 + 5, GOLD[2]); Set(x0 + 6, y0 + 9, GOLD[2]);
        // Lamp on top.
        for (int y = y0 - 4; y < y0 + 1; y++) Set(x0 + 6, y, METAL[2]);
        for (int j = 0; j < 5; j++) for (int i = -2 - j / 2; i <= 2 + j / 2; i++) Set(x0 + 6 + i, y0 - 9 + j, j == 4 ? H("#c8b888") : H("#ece0b8"));
        Glow(x0 + 6, y0 - 6, 9);
    }

    static void Wardrobe(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) { Mul(x, y1, 0.6); Mul(x, y1 + 1, 0.8); }
        int mid = (x0 + x1) / 2;
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
            {
                Color c = y < y0 + 3 ? WOOD[3] : WOOD[2];
                bool inset = (x == x0 + 3 || x == mid - 2 || x == mid + 2 || x == x1 - 4) && y > y0 + 5 && y < y1 - 4
                    || (y == y0 + 5 || y == y1 - 4) && x > x0 + 2 && x < x1 - 3 && Math.Abs(x - mid) > 1;
                if (inset) c = WOOD[1];
                if (x == mid) c = WOOD[0];
                if (x == x0 || x == x1 - 1 || y == y0 || y == y1 - 1) c = WOOD[0];
                Set(x, y, c);
            }
        int hy = (y0 + y1) / 2;
        Set(mid - 2, hy, GOLD[2]); Set(mid + 2, hy, GOLD[2]);
    }

    static void Desk(int x0, int y0, int x1, int y1)
    {
        Table(x0, y0, x1, y1);
        // A sketchbook and a cup of pencils.
        Fill(x0 + 6, y0 + 3, x0 + 18, y0 + 11, WHITE[3]);
        Outline(x0 + 6, y0 + 3, x0 + 18, y0 + 11, WHITE[0]);
        for (int y = y0 + 4; y < y0 + 10; y++) Set(x0 + 12, y, WHITE[1]);
        Fill(x1 - 10, y0 + 3, x1 - 6, y0 + 9, H("#5a7ab8"));
        Set(x1 - 10, y0 + 1, H("#e8803a")); Set(x1 - 8, y0 + 2, H("#f6dc5a")); Set(x1 - 7, y0 + 1, H("#e04a5e"));
    }

    // An easel with a blank canvas on it.
    static void Easel(int x0, int y0, int x1, int y1)
    {
        int mx = (x0 + x1) / 2;
        GroundShadow(mx + 1, y1, 9, 2, 0.7);
        for (int y = y0; y < y1; y++)
        {
            double t = (y - y0) / (double)(y1 - y0);
            Set((int)(mx - 1 - t * 7), y, WOOD[1]);
            Set((int)(mx + t * 7), y, WOOD[1]);
            if (y > y0 + 12) Set(mx, y, WOOD[0]);
        }
        int cy0 = y0 + 2, cy1 = y0 + 18;
        for (int y = cy0; y < cy1; y++)
            for (int x = x0 + 1; x < x1 - 1; x++)
                Set(x, y, x == x0 + 1 || x == x1 - 2 || y == cy0 || y == cy1 - 1 ? WHITE[1] : y < cy0 + 3 ? WHITE[3] : WHITE[2]);
        for (int x = x0; x < x1; x++) { Set(x, cy1, WOOD[3]); Set(x, cy1 + 1, WOOD[0]); }  // Tray
    }

    static void Bookshelf(int x0, int y0, int x1, int y1)
    {
        for (int x = x0 + 1; x < x1 + 1; x++) Mul(x, y1, 0.65);
        Color[] spines = { H("#8a2a2a"), H("#2a4a8a"), H("#3a6a3a"), H("#c8a040"), H("#6a3a7a"), H("#d8d0c0"), H("#4a3a2a") };
        Fill(x0, y0, x1, y1, WOOD[1]);
        for (int sy = y0 + 2; sy + 8 < y1; sy += 9)
        {
            int x = x0 + 2;
            while (x < x1 - 3)
            {
                int w = 2, h = 5 + rng.Next(3);
                Color c = spines[rng.Next(spines.Length)];
                for (int y = sy + 8 - h; y < sy + 8; y++) for (int i = 0; i < w; i++) Set(x + i, y, i == 0 ? Scale(c, 1.2) : c);
                x += w + (rng.Next(6) == 0 ? 1 : 0);
            }
            for (int xx = x0; xx < x1; xx++) Set(xx, sy + 8, WOOD[3]);
        }
        Outline(x0, y0, x1, y1, WOOD[0]);
    }

    static void ShoeCabinet(int x0, int y0, int x1, int y1)
    {
        for (int y = y0; y < y1; y++)
            for (int x = x0; x < x1; x++)
                Set(x, y, x == x0 || x == x1 - 1 || y == y0 || y == y1 - 1 ? WOOD[0] : (y - y0) % 10 == 0 ? WOOD[1] : WOOD[3]);
        Fill(x0 + 2, y0 + 3, x0 + 5, y0 + 8, H("#3a2a2a"));
        Fill(x0 + 5, y0 + 3, x0 + 8, y0 + 8, H("#3a2a2a"));
        Fill(x0 + 2, y0 + 14, x0 + 5, y0 + 19, H("#c8c0b0"));
        Fill(x0 + 5, y0 + 14, x0 + 8, y0 + 19, H("#c8c0b0"));
    }
}
