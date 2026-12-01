using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;

// Cuts a "sticker" character out of a flattened fake-transparency checkerboard:
// 1) background = everything reachable from the border without crossing the white outline
// 2) keep only the sticker blob containing the center (drops captions)
// 3) peel the white outline off (near-white pixels within `peel` px of the background)
// 4) crop, scale to `outH` px tall, anchor feet at bottom-center of a `outW`x`outH` canvas
public static class Cutout
{
    static bool NearWhite(Color c, int t) { return c.R > t && c.G > t && c.B > t; }

    public static void Run(string src, string dst, int outW, int outH, int peel)
    {
        Bitmap b = new Bitmap(src);
        int w = b.Width, h = b.Height;
        Color[,] px = new Color[w, h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) px[x, y] = b.GetPixel(x, y);
        b.Dispose();

        // 0 = unknown, 1 = background, 2 = sticker
        int[,] m = new int[w, h];
        var q = new Queue<Point>();
        Action<int, int> seedBg = (x, y) => { if (m[x, y] == 0 && !NearWhite(px[x, y], 200)) { m[x, y] = 1; q.Enqueue(new Point(x, y)); } };
        for (int x = 0; x < w; x++) { seedBg(x, 0); seedBg(x, h - 1); }
        for (int y = 0; y < h; y++) { seedBg(0, y); seedBg(w - 1, y); }
        int[] dx = { 1, -1, 0, 0 }, dy = { 0, 0, 1, -1 };
        while (q.Count > 0)
        {
            var p = q.Dequeue();
            for (int k = 0; k < 4; k++)
            {
                int nx = p.X + dx[k], ny = p.Y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || m[nx, ny] != 0) continue;
                if (NearWhite(px[nx, ny], 200)) continue;
                m[nx, ny] = 1; q.Enqueue(new Point(nx, ny));
            }
        }
        // Sticker blob: flood non-background from the center.
        var keep = new bool[w, h];
        q.Enqueue(new Point(w / 2, h / 2)); keep[w / 2, h / 2] = true;
        while (q.Count > 0)
        {
            var p = q.Dequeue();
            for (int k = 0; k < 4; k++)
            {
                int nx = p.X + dx[k], ny = p.Y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || keep[nx, ny] || m[nx, ny] == 1) continue;
                keep[nx, ny] = true; q.Enqueue(new Point(nx, ny));
            }
        }
        // Peel the outline: BFS from background into near-white sticker pixels, limited depth.
        var dist = new int[w, h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++)
        {
            dist[x, y] = -1;
            if (!keep[x, y]) { dist[x, y] = 0; q.Enqueue(new Point(x, y)); }
        }
        while (q.Count > 0)
        {
            var p = q.Dequeue();
            int d = dist[p.X, p.Y];
            if (d >= peel) continue;
            for (int k = 0; k < 4; k++)
            {
                int nx = p.X + dx[k], ny = p.Y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || dist[nx, ny] != -1) continue;
                if (!NearWhite(px[nx, ny], 185)) continue;
                dist[nx, ny] = d + 1; keep[nx, ny] = false; q.Enqueue(new Point(nx, ny));
            }
        }
        // Soften the fringe: light pixels touching removed area get partial alpha.
        var outBmp = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        int minX = w, minY = h, maxX = 0, maxY = 0;
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++)
        {
            if (!keep[x, y]) continue;
            Color c = px[x, y];
            int a = 255;
            bool edge = false;
            for (int k = 0; k < 4; k++)
            {
                int nx = x + dx[k], ny = y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || !keep[nx, ny]) edge = true;
            }
            if (edge)
            {
                int lum = (c.R + c.G + c.B) / 3;
                if (lum > 140) a = Math.Max(0, 255 - (lum - 140) * 2);
            }
            outBmp.SetPixel(x, y, Color.FromArgb(a, c.R, c.G, c.B));
            if (x < minX) minX = x; if (x > maxX) maxX = x;
            if (y < minY) minY = y; if (y > maxY) maxY = y;
        }
        // Feet center: mean x of opaque pixels in the bottom 8% of the figure.
        int bh = maxY - minY + 1;
        double sx = 0; int n = 0;
        for (int y = maxY - bh * 8 / 100; y <= maxY; y++) for (int x = minX; x <= maxX; x++)
            if (keep[x, y]) { sx += x; n++; }
        double feetX = n > 0 ? sx / n : (minX + maxX) / 2.0;

        double s = (double)outH / bh;
        var canvas = new Bitmap(outW, outH, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(canvas))
        {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.CompositingMode = CompositingMode.SourceCopy;
            var srcRect = new Rectangle(minX, minY, maxX - minX + 1, bh);
            float dx0 = (float)(outW / 2.0 - (feetX - minX) * s);
            var dstRect = new RectangleF(dx0, 0, (float)(srcRect.Width * s), outH);
            using (var ia = new ImageAttributes())
            {
                ia.SetWrapMode(WrapMode.TileFlipXY);
                g.DrawImage(outBmp, Rectangle.Round(dstRect), srcRect.X, srcRect.Y, srcRect.Width, srcRect.Height, GraphicsUnit.Pixel, ia);
            }
        }
        canvas.Save(dst, ImageFormat.Png);
        Console.WriteLine(dst + "  figure " + (maxX - minX + 1) + "x" + bh + " -> scale " + s.ToString("0.000"));
    }
}
