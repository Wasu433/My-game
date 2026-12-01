using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

// Cuts a "sticker" portrait (a bust with a thick white outline) out of a flattened
// fake-transparency checkerboard, and saves it as a square PNG for the dialogue box.
//   1) the white outline (pure white, min channel >= wallMin) is a wall; background =
//      everything reachable from the image border without crossing it
//   2) keep only the blob containing the center (drops the hearts / flowers / sparkles)
//   3) peel the white outline off: near-white pixels within `peel` px of the background,
//      plus white pockets of outline showing through gaps in the hair
//   4) soften the edge, crop, fit into an `outSize` square (centered, bottom-aligned)
//
// Run from PowerShell (Windows PowerShell 5.1 has System.Drawing):
//   Add-Type -Path PortraitCutout.cs -ReferencedAssemblies System.Drawing
//   [PortraitCutout]::Run("Lily.jpg", "..\heroine.png", 512, 245, 90)
public static class PortraitCutout
{
    static int[] dx = { 1, -1, 0, 0 }, dy = { 0, 0, 1, -1 };

    // Size range (in source pixels) of the white pockets between hair strands that get removed.
    const int pocketMin = 1000, pocketMax = 60000;

    public static void Run(string src, string dst, int outSize, int wallMin, int peel)
    {
        Bitmap b = new Bitmap(src);
        int w = b.Width, h = b.Height;
        int[] px = Read(b);
        b.Dispose();

        Func<int, int> minCh = c => Math.Min(Math.Min((c >> 16) & 255, (c >> 8) & 255), c & 255);
        Func<int, int> maxCh = c => Math.Max(Math.Max((c >> 16) & 255, (c >> 8) & 255), c & 255);

        // 1) Background: flood from the border through anything that isn't pure white.
        var bg = new bool[w * h];
        var q = new Queue<int>();
        Action<int> seed = i => { if (!bg[i] && minCh(px[i]) < wallMin) { bg[i] = true; q.Enqueue(i); } };
        for (int x = 0; x < w; x++) { seed(x); seed((h - 1) * w + x); }
        for (int y = 0; y < h; y++) { seed(y * w); seed(y * w + w - 1); }
        Flood(q, w, h, (i) => !bg[i] && minCh(px[i]) < wallMin, (i) => bg[i] = true);

        // 2) The sticker: everything not background that's connected to the center.
        var keep = new bool[w * h];
        int c0 = (h / 2) * w + w / 2;
        keep[c0] = true; q.Enqueue(c0);
        Flood(q, w, h, (i) => !keep[i] && !bg[i], (i) => keep[i] = true);

        // 3) Peel the outline: walk in from the cut edge through near-white, gray-ish pixels.
        var dist = new int[w * h];
        for (int i = 0; i < w * h; i++)
        {
            dist[i] = -1;
            if (!keep[i]) { dist[i] = 0; q.Enqueue(i); }
        }
        while (q.Count > 0)
        {
            int i = q.Dequeue();
            if (dist[i] >= peel) continue;
            int x = i % w, y = i / w;
            for (int k = 0; k < 4; k++)
            {
                int nx = x + dx[k], ny = y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                int n = ny * w + nx;
                if (dist[n] != -1) continue;
                int c = px[n];
                if (minCh(c) < 225 || maxCh(c) - minCh(c) > 30) continue;
                dist[n] = dist[i] + 1; keep[n] = false; q.Enqueue(n);
            }
        }

        // 3b) White outline showing through gaps between hair strands: pure-white pockets that
        //     are mostly walled in by dark pixels (hair). Small ones (eye highlights) are left alone.
        var seen = new bool[w * h];
        var comp = new List<int>();
        for (int start = 0; start < w * h; start++)
        {
            if (seen[start] || !keep[start] || !IsWhite(px[start], wallMin)) continue;
            comp.Clear();
            seen[start] = true; q.Enqueue(start);
            int border = 0, darkBorder = 0;
            while (q.Count > 0)
            {
                int i = q.Dequeue();
                comp.Add(i);
                int x = i % w, y = i / w;
                for (int k = 0; k < 4; k++)
                {
                    int nx = x + dx[k], ny = y + dy[k];
                    if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                    int n = ny * w + nx;
                    // Grow through the soft light-gray fringe around the white too.
                    if (keep[n] && IsWhite(px[n], 120))
                    {
                        if (!seen[n]) { seen[n] = true; q.Enqueue(n); }
                        continue;
                    }
                    border++;
                    // Hair, not lineart: still dark 10px further out in the same direction.
                    int fx = nx + dx[k] * 10, fy = ny + dy[k] * 10;
                    bool far = fx < 0 || fy < 0 || fx >= w || fy >= h || !keep[fy * w + fx] || Lum(px[fy * w + fx]) < 110;
                    if (!keep[n] || (Lum(px[n]) < 110 && far)) darkBorder++;
                }
            }
            // Pockets in the hair are ~75% walled by hair; eye highlights and shirt parts are under 20%.
            if (comp.Count >= pocketMin && comp.Count <= pocketMax && darkBorder * 100 >= border * 65)
                foreach (int i in comp) keep[i] = false;
        }

        // 4) Soft edge: light pixels on the cut edge fade out, and a 1px ring is half transparent.
        int minX = w, minY = h, maxX = 0, maxY = 0;
        var outPx = new int[w * h];
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++)
        {
            int i = y * w + x;
            if (!keep[i]) continue;
            int c = px[i];
            int a = 255;
            bool edge = false;
            for (int k = 0; k < 4; k++)
            {
                int nx = x + dx[k], ny = y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h || !keep[ny * w + nx]) edge = true;
            }
            if (edge)
            {
                int lum = (((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)) / 3;
                a = lum > 140 ? Math.Max(0, 255 - (lum - 140) * 2) : 200;
            }
            outPx[i] = (a << 24) | (c & 0xFFFFFF);
            if (x < minX) minX = x; if (x > maxX) maxX = x;
            if (y < minY) minY = y; if (y > maxY) maxY = y;
        }
        var cut = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        Write(cut, outPx);

        // Fit into the square: keep the aspect, center it, sit it on the bottom edge.
        int cw = maxX - minX + 1, ch = maxY - minY + 1;
        double s = (double)outSize / Math.Max(cw, ch);
        int dw = (int)Math.Round(cw * s), dh = (int)Math.Round(ch * s);
        var canvas = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(canvas))
        {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            g.CompositingMode = CompositingMode.SourceCopy;
            using (var ia = new ImageAttributes())
            {
                ia.SetWrapMode(WrapMode.TileFlipXY);
                g.DrawImage(cut, new Rectangle((outSize - dw) / 2, outSize - dh, dw, dh),
                    minX, minY, cw, ch, GraphicsUnit.Pixel, ia);
            }
        }
        canvas.Save(dst, ImageFormat.Png);
        Console.WriteLine(dst + "  bust " + cw + "x" + ch + " -> " + dw + "x" + dh);
    }

    static int Lum(int c) { return (((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)) / 3; }

    static bool IsWhite(int c, int min)
    {
        int r = (c >> 16) & 255, g = (c >> 8) & 255, b = c & 255;
        return Math.Min(r, Math.Min(g, b)) >= min && Math.Max(r, Math.Max(g, b)) - Math.Min(r, Math.Min(g, b)) <= 30;
    }

    static void Flood(Queue<int> q, int w, int h, Func<int, bool> canEnter, Action<int> mark)
    {
        while (q.Count > 0)
        {
            int i = q.Dequeue();
            int x = i % w, y = i / w;
            for (int k = 0; k < 4; k++)
            {
                int nx = x + dx[k], ny = y + dy[k];
                if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
                int n = ny * w + nx;
                if (!canEnter(n)) continue;
                mark(n); q.Enqueue(n);
            }
        }
    }

    static int[] Read(Bitmap b)
    {
        var rect = new Rectangle(0, 0, b.Width, b.Height);
        var data = b.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        var px = new int[b.Width * b.Height];
        for (int y = 0; y < b.Height; y++)
            Marshal.Copy(IntPtr.Add(data.Scan0, y * data.Stride), px, y * b.Width, b.Width);
        b.UnlockBits(data);
        return px;
    }

    static void Write(Bitmap b, int[] px)
    {
        var rect = new Rectangle(0, 0, b.Width, b.Height);
        var data = b.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        for (int y = 0; y < b.Height; y++)
            Marshal.Copy(px, y * b.Width, IntPtr.Add(data.Scan0, y * data.Stride), b.Width);
        b.UnlockBits(data);
    }
}
