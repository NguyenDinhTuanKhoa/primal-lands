Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

public static class PrimalPixelFontBuilder {
    const int UPM = 1000;
    const int PX = 100;
    const int ASCENT = 1150;
    const int DESCENT = -300;
    const int LINEGAP = 100;

    class GlyphDef {
        public int Codepoint;
        public int Advance; // in grid pixels
        public List<int[]> Pixels = new List<int[]>(); // [x, y] where y=0 is baseline, y increases upward
    }

    static List<int[]> ParseBitmap(string[] rows, int yBottom) {
        var pts = new List<int[]>();
        int h = rows.Length;
        for (int i = 0; i < h; i++) {
            int y = yBottom + (h - 1 - i);
            string row = rows[i];
            for (int x = 0; x < row.Length; x++) {
                if (row[x] == '#') pts.Add(new int[] { x, y });
            }
        }
        return pts;
    }

    static int GlyphWidth(List<int[]> pts) {
        int mx = 0;
        foreach (var p in pts) if (p[0] + 1 > mx) mx = p[0] + 1;
        return mx;
    }

    static Dictionary<int, GlyphDef> BuildGlyphSet() {
        var map = new Dictionary<int, GlyphDef>();

        Action<int, string[], int, int> add = (cp, rows, yBot, advOverride) => {
            var g = new GlyphDef();
            g.Codepoint = cp;
            g.Pixels = ParseBitmap(rows, yBot);
            int w = GlyphWidth(g.Pixels);
            g.Advance = advOverride > 0 ? advOverride : (w + 1);
            map[cp] = g;
        };

        // Space
        map[0x20] = new GlyphDef { Codepoint = 0x20, Advance = 4 };

        // Digits (7px tall, y=0..6; 0 has inner slash/dot to distinguish from O)
        add('0', new[] { ".###.", "#..##", "#.#.#", "#.#.#", "##..#", "#...#", ".###." }, 0, 6);
        add('1', new[] { "..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###." }, 0, 5);
        add('2', new[] { ".###.", "#...#", "....#", "..##.", ".#...", "#....", "#####" }, 0, 6);
        add('3', new[] { ".###.", "#...#", "....#", "..##.", "....#", "#...#", ".###." }, 0, 6);
        add('4', new[] { "...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#." }, 0, 6);
        add('5', new[] { "#####", "#....", "####.", "....#", "....#", "#...#", ".###." }, 0, 6);
        add('6', new[] { ".###.", "#....", "####.", "#...#", "#...#", "#...#", ".###." }, 0, 6);
        add('7', new[] { "#####", "....#", "...#.", "..#..", "..#..", "..#..", "..#.." }, 0, 6);
        add('8', new[] { ".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###." }, 0, 6);
        add('9', new[] { ".###.", "#...#", "#...#", ".####", "....#", "...#.", ".##.." }, 0, 6);

        // Uppercase A-Z (7px tall, y=0..6)
        add('A', new[] { ".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" }, 0, 6);
        add('B', new[] { "####.", "#...#", "#...#", "####.", "#...#", "#...#", "####." }, 0, 6);
        add('C', new[] { ".###.", "#...#", "#....", "#....", "#....", "#...#", ".###." }, 0, 6);
        add('D', new[] { "####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####." }, 0, 6);
        add('E', new[] { "#####", "#....", "#....", "####.", "#....", "#....", "#####" }, 0, 6);
        add('F', new[] { "#####", "#....", "#....", "####.", "#....", "#....", "#...." }, 0, 6);
        add('G', new[] { ".###.", "#...#", "#....", "#..##", "#...#", "#...#", ".###." }, 0, 6);
        add('H', new[] { "#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" }, 0, 6);
        add('I', new[] { "###", ".#.", ".#.", ".#.", ".#.", ".#.", "###" }, 0, 4);
        add('J', new[] { "..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.." }, 0, 6);
        add('K', new[] { "#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#" }, 0, 6);
        add('L', new[] { "#....", "#....", "#....", "#....", "#....", "#....", "#####" }, 0, 6);
        add('M', new[] { "#.....#", "##...##", "#.#.#.#", "#..#..#", "#.....#", "#.....#", "#.....#" }, 0, 8);
        add('N', new[] { "#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#" }, 0, 6);
        add('O', new[] { ".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###." }, 0, 6);
        add('P', new[] { "####.", "#...#", "#...#", "####.", "#....", "#....", "#...." }, 0, 6);
        add('Q', new[] { ".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#" }, 0, 6);
        add('R', new[] { "####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#" }, 0, 6);
        add('S', new[] { ".####", "#....", "#....", ".###.", "....#", "....#", "####." }, 0, 6);
        add('T', new[] { "#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.." }, 0, 6);
        add('U', new[] { "#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###." }, 0, 6);
        add('V', new[] { "#...#", "#...#", "#...#", "#...#", ".#.#.", ".#.#.", "..#.." }, 0, 6);
        add('W', new[] { "#.....#", "#.....#", "#.....#", "#..#..#", "#.#.#.#", "##...##", "#.....#" }, 0, 8);
        add('X', new[] { "#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#" }, 0, 6);
        add('Y', new[] { "#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.." }, 0, 6);
        add('Z', new[] { "#####", "....#", "...#.", "..#..", ".#...", "#....", "#####" }, 0, 6);

        // Lowercase a-z (x-height 5px y=0..4; ascenders y=0..6; descenders y=-2..4)
        add('a', new[] { ".###.", "....#", ".####", "#...#", ".####" }, 0, 6);
        add('b', new[] { "#....", "#....", "####.", "#...#", "#...#", "#...#", "####." }, 0, 6);
        add('c', new[] { ".###.", "#...#", "#....", "#...#", ".###." }, 0, 6);
        add('d', new[] { "....#", "....#", ".####", "#...#", "#...#", "#...#", ".####" }, 0, 6);
        add('e', new[] { ".###.", "#...#", "#####", "#....", ".####" }, 0, 6);
        add('f', new[] { "..##.", ".#...", "####.", ".#...", ".#...", ".#...", ".#..." }, 0, 5);
        add('g', new[] { ".####", "#...#", "#...#", "#...#", ".####", "....#", ".###." }, -2, 6);
        add('h', new[] { "#....", "#....", "####.", "#...#", "#...#", "#...#", "#...#" }, 0, 6);
        add('i', new[] { ".#.", "...", "##.", ".#.", ".#.", ".#.", "###" }, 0, 4);
        add('j', new[] { "..#.", "....", ".##.", "..#.", "..#.", "..#.", "..#.", "#.#.", ".#.." }, -2, 5);
        add('k', new[] { "#....", "#....", "#..#.", "#.#..", "##...", "#.#..", "#..#." }, 0, 5);
        add('l', new[] { "##.", ".#.", ".#.", ".#.", ".#.", ".#.", "###" }, 0, 4);
        add('m', new[] { "##.##..", "#.#.#..", "#.#.#..", "#.#.#..", "#...#.." }, 0, 6);
        // Make m and w crisp 7px wide
        add('m', new[] { "##.##..", "#.#.#..", "#.#.#..", "#.#.#..", "#...#.." }, 0, 6);
        add('m', new[] { "#.#.#.", "##.##.", "#.#.#.", "#.#.#.", "#...#." }, 0, 7);
        add('n', new[] { "####.", "#...#", "#...#", "#...#", "#...#" }, 0, 6);
        add('o', new[] { ".###.", "#...#", "#...#", "#...#", ".###." }, 0, 6);
        add('p', new[] { "####.", "#...#", "#...#", "#...#", "####.", "#....", "#...." }, -2, 6);
        add('q', new[] { ".####", "#...#", "#...#", "#...#", ".####", "....#", "....#" }, -2, 6);
        add('r', new[] { "#.##.", "##...", "#....", "#....", "#...." }, 0, 5);
        add('s', new[] { ".####", "#....", ".###.", "....#", "####." }, 0, 6);
        add('t', new[] { ".#...", ".#...", "####.", ".#...", ".#...", ".#...", "..##." }, 0, 5);
        add('u', new[] { "#...#", "#...#", "#...#", "#...#", ".####" }, 0, 6);
        add('v', new[] { "#...#", "#...#", "#...#", ".#.#.", "..#.." }, 0, 6);
        add('w', new[] { "#...#.", "#.#.#.", "#.#.#.", "#.#.#.", ".#.#.." }, 0, 7);
        add('x', new[] { "#...#", ".#.#.", "..#..", ".#.#.", "#...#" }, 0, 6);
        add('y', new[] { "#...#", "#...#", "#...#", "#...#", ".####", "....#", ".###." }, -2, 6);
        add('z', new[] { "#####", "...#.", "..#..", ".#...", "#####" }, 0, 6);

        // ASCII Punctuation & Symbols
        add('!', new[] { "#", "#", "#", "#", "#", ".", "#" }, 0, 3);
        add('"', new[] { "#.#", "#.#", "..." }, 5, 4);
        add('#', new[] { ".#.#.", "#####", ".#.#.", ".#.#.", "#####", ".#.#." }, 0, 6);
        add('$', new[] { "..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.." }, 0, 6);
        add('%', new[] { "##..#", "##.#.", "..#..", ".#.##", "#..##" }, 1, 6);
        add('&', new[] { ".##..", "#..#.", ".##..", "#.#.#", "#..#.", ".##.#" }, 0, 6);
        add('\'', new[] { "#", "#" }, 5, 3);
        add('(', new[] { "..#", ".#.", "#..", "#..", "#..", ".#.", "..#" }, 0, 4);
        add(')', new[] { "#..", ".#.", "..#", "..#", "..#", ".#.", "#.." }, 0, 4);
        add('*', new[] { ".#.#.", "..#..", "#####", "..#..", ".#.#." }, 1, 6);
        add('+', new[] { "..#..", "..#..", "#####", "..#..", "..#.." }, 1, 6);
        add(',', new[] { ".#", ".#", "#." }, -1, 3);
        add('-', new[] { "####" }, 3, 5);
        add('.', new[] { "#" }, 0, 3);
        add('/', new[] { "...#", "..#.", "..#.", ".#..", ".#..", "#..." }, 0, 5);
        add(':', new[] { "#", ".", ".", "#", "." }, 0, 3);
        add(';', new[] { ".#", "..", "..", ".#", ".#", "#." }, -1, 3);
        add('<', new[] { "...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#" }, 0, 5);
        add('=', new[] { "####", "....", "####" }, 2, 5);
        add('>', new[] { "#...", ".#..", "..#.", "...#", "..#.", ".#..", "#..." }, 0, 5);
        add('?', new[] { ".###.", "#...#", "...#.", "..#..", "..#..", ".....", "..#.." }, 0, 6);
        add('@', new[] { ".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###." }, 0, 6);
        add('[', new[] { "###", "#..", "#..", "#..", "#..", "#..", "###" }, 0, 4);
        add('\\', new[] { "#...", ".#..", ".#..", "..#.", "..#.", "...#" }, 0, 5);
        add(']', new[] { "###", "..#", "..#", "..#", "..#", "..#", "###" }, 0, 4);
        add('^', new[] { "..#..", ".#.#.", "#...#" }, 4, 6);
        add('_', new[] { "#####" }, -1, 6);
        add(0x60, new[] { "#.", ".#" }, 5, 3);
        add('{', new[] { "..#", ".#.", ".#.", "#..", ".#.", ".#.", "..#" }, 0, 4);
        add('|', new[] { "#", "#", "#", "#", "#", "#", "#" }, 0, 3);
        add('}', new[] { "#..", ".#.", ".#.", "..#", ".#.", ".#.", "#.." }, 0, 4);
        add('~', new[] { ".##.#", "#.##." }, 3, 6);

        // Extended Punctuation & UI Symbols
        add(0x00B0, new[] { ".#.", "#.#", ".#." }, 4, 4);                      // °
        add(0x00B7, new[] { "##", "##" }, 2, 4);                               // · middle dot
        add(0x00D7, new[] { "#...#", ".#.#.", "..#..", ".#.#.", "#...#" }, 1, 6); // ×
        add(0x2013, new[] { "#####" }, 3, 6);                                  // – en-dash
        add(0x2014, new[] { "#######" }, 3, 8);                                // — em-dash
        add(0x2018, new[] { ".#", "#." }, 5, 3);                               // ‘
        add(0x2019, new[] { "#.", ".#" }, 5, 3);                               // ’
        add(0x201C, new[] { ".#.#", "#.#." }, 5, 5);                           // “
        add(0x201D, new[] { "#.#.", ".#.#" }, 5, 5);                           // ”
        add(0x2022, new[] { ".##.", "####", "####", ".##." }, 1, 5);           // •
        add(0x2026, new[] { "#.#.#" }, 0, 6);                                  // …
        add(0x2190, new[] { "..#..", ".#...", "#####", ".#...", "..#.." }, 1, 6); // ←
        add(0x2192, new[] { "..#..", "...#.", "#####", "...#.", "..#.." }, 1, 6); // →
        add(0x25B8, new[] { "#...", "##..", "###.", "####", "###.", "##..", "#..." }, 0, 5); // ▸
        add(0x25BE, new[] { "#####", ".###.", "..#.." }, 2, 6);                // ▾
        add(0x2605, new[] { "..#..", "#####", ".###.", "#.#.#" }, 1, 6);       // ★
        add(0x2665, new[] { ".#.#.", "#####", "#####", ".###.", "..#.." }, 1, 6); // ♥

        // Vietnamese Đ / đ
        add(0x0110, new[] { ".####.", ".#...#", ".#...#", "####.#", ".#...#", ".#...#", ".####." }, 0, 7); // Đ
        add(0x0111, new[] { "....#.", "...###", ".####.", "#...#.", "#...#.", "#...#.", ".####." }, 0, 7); // đ

        // Helper to build Vietnamese accented vowels with guaranteed non-overlapping diacritics
        // shape: 0=plain, 1=circumflex(^), 2=breve(u), 3=horn(ơ/ư)
        // tone:  0=none, 1=grave(\), 2=acute(/), 3=hook(?), 4=tilde(~), 5=dot(.)
        Action<int, int, int, int> addVi = (cp, baseCp, shape, tone) => {
            var baseG = map[baseCp];
            var g = new GlyphDef();
            g.Codepoint = cp;
            int adv = baseG.Advance;
            bool isUpper = (baseCp >= 'A' && baseCp <= 'Z');
            int baseTop = isUpper ? 6 : 4; // highest occupied pixel row of base letter

            foreach (var p in baseG.Pixels) {
                // For lowercase i with accent above, remove the dot at y=6
                if (baseCp == 'i' && tone > 0 && tone != 5 && p[1] == 6) continue;
                g.Pixels.Add(new int[] { p[0], p[1] });
            }

            // Horn for Ơ, Ư, ơ, ư (attached cleanly to top-right)
            if (shape == 3) {
                int hx = isUpper ? 5 : 5;
                int hy = isUpper ? 6 : 4;
                g.Pixels.Add(new int[] { hx, hy });
                g.Pixels.Add(new int[] { hx, hy + 1 });
                g.Pixels.Add(new int[] { hx - 1, hy + 1 });
                if (adv < 7) adv = 7;
            }

            // Center x of base glyph
            int cx = (baseCp == 'i' || baseCp == 'I') ? 1 : 2;

            // Circumflex (^) or Breve (˘) placed 1px above baseTop
            int markBaseY = baseTop + 2; // leaves 1 full empty pixel row (baseTop + 1)!
            if (shape == 1) {
                // Circumflex ^ (3x2)
                g.Pixels.Add(new int[] { cx - 1, markBaseY });
                g.Pixels.Add(new int[] { cx, markBaseY + 1 });
                g.Pixels.Add(new int[] { cx + 1, markBaseY });
            } else if (shape == 2) {
                // Breve ˘ (3x2)
                g.Pixels.Add(new int[] { cx - 1, markBaseY + 1 });
                g.Pixels.Add(new int[] { cx, markBaseY });
                g.Pixels.Add(new int[] { cx + 1, markBaseY + 1 });
            }

            // Tone mark placement:
            // - On plain / horn vowels: centered at y = baseTop + 2 (1px gap above base)
            // - On circumflex / breve vowels:
            //   - grave/acute placed neatly to the left/right & slightly higher with 1px gap
            //   - hook/tilde placed 1px above circumflex/breve
            // - Dot below (nặng): y = -2 (1px gap below baseline y=0)
            if (tone == 5) {
                g.Pixels.Add(new int[] { cx, -2 });
            } else if (tone > 0) {
                bool stacked = (shape == 1 || shape == 2);
                int ty = stacked ? (markBaseY + 2) : markBaseY;
                if (tone == 1) {
                    // Huyền (\)
                    int tx = stacked ? (cx - 2) : cx;
                    if (tx < 0) tx = 0;
                    if (stacked) ty = markBaseY + 1;
                    g.Pixels.Add(new int[] { tx, ty + 1 });
                    g.Pixels.Add(new int[] { tx + 1, ty });
                } else if (tone == 2) {
                    // Sắc (/)
                    int tx = stacked ? (cx + 1) : cx;
                    if (stacked) ty = markBaseY + 1;
                    g.Pixels.Add(new int[] { tx, ty });
                    g.Pixels.Add(new int[] { tx + 1, ty + 1 });
                    if (tx + 2 > adv) adv = tx + 2;
                } else if (tone == 3) {
                    // Hỏi (?)
                    int tx = stacked ? (cx + 1) : cx;
                    int hy = stacked ? (markBaseY + 1) : markBaseY;
                    g.Pixels.Add(new int[] { tx, hy + 2 });
                    g.Pixels.Add(new int[] { tx + 1, hy + 2 });
                    g.Pixels.Add(new int[] { tx + 1, hy + 1 });
                    g.Pixels.Add(new int[] { tx, hy });
                    if (tx + 2 > adv) adv = tx + 2;
                } else if (tone == 4) {
                    // Ngã (~)
                    int tx = cx - 1;
                    if (tx < 0) tx = 0;
                    int ny = stacked ? (markBaseY + 2) : markBaseY;
                    g.Pixels.Add(new int[] { tx, ny });
                    g.Pixels.Add(new int[] { tx + 1, ny + 1 });
                    g.Pixels.Add(new int[] { tx + 2, ny });
                    g.Pixels.Add(new int[] { tx + 3, ny + 1 });
                    if (tx + 4 > adv) adv = tx + 4;
                }
            }

            g.Advance = adv;
            map[cp] = g;
        };

        // Full Vietnamese vowel table (all 134 precomposed uppercase & lowercase characters)
        // A / a plain
        addVi(0x00C0, 'A', 0, 1); addVi(0x00C1, 'A', 0, 2); addVi(0x1EA2, 'A', 0, 3); addVi(0x00C3, 'A', 0, 4); addVi(0x1EA0, 'A', 0, 5);
        addVi(0x00E0, 'a', 0, 1); addVi(0x00E1, 'a', 0, 2); addVi(0x1EA3, 'a', 0, 3); addVi(0x00E3, 'a', 0, 4); addVi(0x1EA1, 'a', 0, 5);
        // Ă / ă
        addVi(0x0102, 'A', 2, 0); addVi(0x1EB0, 'A', 2, 1); addVi(0x1EAE, 'A', 2, 2); addVi(0x1EB2, 'A', 2, 3); addVi(0x1EB4, 'A', 2, 4); addVi(0x1EB6, 'A', 2, 5);
        addVi(0x0103, 'a', 2, 0); addVi(0x1EB1, 'a', 2, 1); addVi(0x1EAF, 'a', 2, 2); addVi(0x1EB3, 'a', 2, 3); addVi(0x1EB5, 'a', 2, 4); addVi(0x1EB7, 'a', 2, 5);
        // Â / â
        addVi(0x00C2, 'A', 1, 0); addVi(0x1EA6, 'A', 1, 1); addVi(0x1EA4, 'A', 1, 2); addVi(0x1EA8, 'A', 1, 3); addVi(0x1EAA, 'A', 1, 4); addVi(0x1EAC, 'A', 1, 5);
        addVi(0x00E2, 'a', 1, 0); addVi(0x1EA7, 'a', 1, 1); addVi(0x1EA5, 'a', 1, 2); addVi(0x1EA9, 'a', 1, 3); addVi(0x1EAB, 'a', 1, 4); addVi(0x1EAD, 'a', 1, 5);
        // E / e plain
        addVi(0x00C8, 'E', 0, 1); addVi(0x00C9, 'E', 0, 2); addVi(0x1EBA, 'E', 0, 3); addVi(0x1EBC, 'E', 0, 4); addVi(0x1EB8, 'E', 0, 5);
        addVi(0x00E8, 'e', 0, 1); addVi(0x00E9, 'e', 0, 2); addVi(0x1EBB, 'e', 0, 3); addVi(0x1EBD, 'e', 0, 4); addVi(0x1EB9, 'e', 0, 5);
        // Ê / ê
        addVi(0x00CA, 'E', 1, 0); addVi(0x1EC0, 'E', 1, 1); addVi(0x1EBE, 'E', 1, 2); addVi(0x1EC2, 'E', 1, 3); addVi(0x1EC4, 'E', 1, 4); addVi(0x1EC6, 'E', 1, 5);
        addVi(0x00EA, 'e', 1, 0); addVi(0x1EC1, 'e', 1, 1); addVi(0x1EBF, 'e', 1, 2); addVi(0x1EC3, 'e', 1, 3); addVi(0x1EC5, 'e', 1, 4); addVi(0x1EC7, 'e', 1, 5);
        // I / i
        addVi(0x00CC, 'I', 0, 1); addVi(0x00CD, 'I', 0, 2); addVi(0x1EC8, 'I', 0, 3); addVi(0x0128, 'I', 0, 4); addVi(0x1ECA, 'I', 0, 5);
        addVi(0x00EC, 'i', 0, 1); addVi(0x00ED, 'i', 0, 2); addVi(0x1EC9, 'i', 0, 3); addVi(0x0129, 'i', 0, 4); addVi(0x1ECB, 'i', 0, 5);
        // O / o plain
        addVi(0x00D2, 'O', 0, 1); addVi(0x00D3, 'O', 0, 2); addVi(0x1ECE, 'O', 0, 3); addVi(0x00D5, 'O', 0, 4); addVi(0x1ECC, 'O', 0, 5);
        addVi(0x00F2, 'o', 0, 1); addVi(0x00F3, 'o', 0, 2); addVi(0x1ECF, 'o', 0, 3); addVi(0x00F5, 'o', 0, 4); addVi(0x1ECD, 'o', 0, 5);
        // Ô / ô
        addVi(0x00D4, 'O', 1, 0); addVi(0x1ED2, 'O', 1, 1); addVi(0x1ED0, 'O', 1, 2); addVi(0x1ED4, 'O', 1, 3); addVi(0x1ED6, 'O', 1, 4); addVi(0x1ED8, 'O', 1, 5);
        addVi(0x00F4, 'o', 1, 0); addVi(0x1ED3, 'o', 1, 1); addVi(0x1ED1, 'o', 1, 2); addVi(0x1ED5, 'o', 1, 3); addVi(0x1ED7, 'o', 1, 4); addVi(0x1ED9, 'o', 1, 5);
        // Ơ / ơ
        addVi(0x01A0, 'O', 3, 0); addVi(0x1EDC, 'O', 3, 1); addVi(0x1EDA, 'O', 3, 2); addVi(0x1EDE, 'O', 3, 3); addVi(0x1EE0, 'O', 3, 4); addVi(0x1EE2, 'O', 3, 5);
        addVi(0x01A1, 'o', 3, 0); addVi(0x1EDD, 'o', 3, 1); addVi(0x1EDB, 'o', 3, 2); addVi(0x1EDF, 'o', 3, 3); addVi(0x1EE1, 'o', 3, 4); addVi(0x1EE3, 'o', 3, 5);
        // U / u plain
        addVi(0x00D9, 'U', 0, 1); addVi(0x00DA, 'U', 0, 2); addVi(0x1EE6, 'U', 0, 3); addVi(0x0168, 'U', 0, 4); addVi(0x1EE4, 'U', 0, 5);
        addVi(0x00F9, 'u', 0, 1); addVi(0x00FA, 'u', 0, 2); addVi(0x1EE7, 'u', 0, 3); addVi(0x0169, 'u', 0, 4); addVi(0x1EE5, 'u', 0, 5);
        // Ư / ư
        addVi(0x01AF, 'U', 3, 0); addVi(0x1EEA, 'U', 3, 1); addVi(0x1EE8, 'U', 3, 2); addVi(0x1EEC, 'U', 3, 3); addVi(0x1EEE, 'U', 3, 4); addVi(0x1EF0, 'U', 3, 5);
        addVi(0x01B0, 'u', 3, 0); addVi(0x1EEB, 'u', 3, 1); addVi(0x1EE9, 'u', 3, 2); addVi(0x1EED, 'u', 3, 3); addVi(0x1EEF, 'u', 3, 4); addVi(0x1EF1, 'u', 3, 5);
        // Y / y
        addVi(0x1EF2, 'Y', 0, 1); addVi(0x00DD, 'Y', 0, 2); addVi(0x1EF6, 'Y', 0, 3); addVi(0x1EF8, 'Y', 0, 4); addVi(0x1EF4, 'Y', 0, 5);
        addVi(0x1EF3, 'y', 0, 1); addVi(0x00FD, 'y', 0, 2); addVi(0x1EF7, 'y', 0, 3); addVi(0x1EF9, 'y', 0, 4); addVi(0x1EF5, 'y', 0, 5);

        return map;
    }

    static void WriteU16(BinaryWriter w, ushort v) {
        w.Write((byte)(v >> 8)); w.Write((byte)(v & 0xFF));
    }
    static void WriteI16(BinaryWriter w, short v) { WriteU16(w, (ushort)v); }
    static void WriteU32(BinaryWriter w, uint v) {
        w.Write((byte)((v >> 24) & 0xFF));
        w.Write((byte)((v >> 16) & 0xFF));
        w.Write((byte)((v >> 8) & 0xFF));
        w.Write((byte)(v & 0xFF));
    }

    static byte[] EncodeGlyph(GlyphDef g, out short xMin, out short yMin, out short xMax, out short yMax, out int maxPts, out int maxContours) {
        xMin = 0; yMin = 0; xMax = 0; yMax = 0; maxPts = 0; maxContours = 0;
        if (g.Pixels.Count == 0) return new byte[0];

        // Deduplicate & group pixels by row to merge horizontal runs into clean rectangles
        var byRow = new SortedDictionary<int, SortedSet<int>>();
        foreach (var p in g.Pixels) {
            if (!byRow.ContainsKey(p[1])) byRow[p[1]] = new SortedSet<int>();
            byRow[p[1]].Add(p[0]);
        }

        var rects = new List<int[]>();
        foreach (var kv in byRow) {
            int r = kv.Key;
            int runStart = int.MinValue, runEnd = int.MinValue;
            foreach (int c in kv.Value) {
                if (runStart == int.MinValue) {
                    runStart = runEnd = c;
                } else if (c == runEnd + 1) {
                    runEnd = c;
                } else {
                    rects.Add(new int[] { runStart * PX, r * PX, (runEnd + 1) * PX, (r + 1) * PX });
                    runStart = runEnd = c;
                }
            }
            if (runStart != int.MinValue) {
                rects.Add(new int[] { runStart * PX, r * PX, (runEnd + 1) * PX, (r + 1) * PX });
            }
        }

        xMin = short.MaxValue; yMin = short.MaxValue;
        xMax = short.MinValue; yMax = short.MinValue;
        foreach (var rc in rects) {
            if (rc[0] < xMin) xMin = (short)rc[0];
            if (rc[1] < yMin) yMin = (short)rc[1];
            if (rc[2] > xMax) xMax = (short)rc[2];
            if (rc[3] > yMax) yMax = (short)rc[3];
        }

        maxContours = rects.Count;
        maxPts = rects.Count * 4;

        using (var ms = new MemoryStream())
        using (var bw = new BinaryWriter(ms)) {
            WriteI16(bw, (short)rects.Count);
            WriteI16(bw, xMin);
            WriteI16(bw, yMin);
            WriteI16(bw, xMax);
            WriteI16(bw, yMax);

            // endPtsOfContours
            for (int i = 0; i < rects.Count; i++) WriteU16(bw, (ushort)(i * 4 + 3));
            // instructionLength = 0
            WriteU16(bw, 0);

            // Flags: all on-curve (0x01), 16-bit deltas
            for (int i = 0; i < maxPts; i++) bw.Write((byte)0x01);

            // Clockwise rectangle in y-up coords: (x0,y0) -> (x0,y1) -> (x1,y1) -> (x1,y0)
            var xs = new List<int>(maxPts);
            var ys = new List<int>(maxPts);
            foreach (var rc in rects) {
                xs.Add(rc[0]); ys.Add(rc[1]);
                xs.Add(rc[0]); ys.Add(rc[3]);
                xs.Add(rc[2]); ys.Add(rc[3]);
                xs.Add(rc[2]); ys.Add(rc[1]);
            }

            int prevX = 0;
            for (int i = 0; i < maxPts; i++) {
                WriteI16(bw, (short)(xs[i] - prevX));
                prevX = xs[i];
            }
            int prevY = 0;
            for (int i = 0; i < maxPts; i++) {
                WriteI16(bw, (short)(ys[i] - prevY));
                prevY = ys[i];
            }

            // Pad glyph record to 4-byte boundary for clean loca alignment
            while (ms.Length % 4 != 0) bw.Write((byte)0);
            return ms.ToArray();
        }
    }

    static uint Checksum(byte[] data) {
        uint sum = 0;
        int len = (data.Length + 3) / 4;
        for (int i = 0; i < len; i++) {
            uint b0 = (i * 4 + 0 < data.Length) ? data[i * 4 + 0] : 0u;
            uint b1 = (i * 4 + 1 < data.Length) ? data[i * 4 + 1] : 0u;
            uint b2 = (i * 4 + 2 < data.Length) ? data[i * 4 + 2] : 0u;
            uint b3 = (i * 4 + 3 < data.Length) ? data[i * 4 + 3] : 0u;
            sum = unchecked(sum + ((b0 << 24) | (b1 << 16) | (b2 << 8) | b3));
        }
        return sum;
    }

    public static string Build(string outPath) {
        var gmap = BuildGlyphSet();
        var sortedCps = new List<int>(gmap.Keys);
        sortedCps.Sort();

        // Glyph 0 = .notdef
        var notdef = new GlyphDef {
            Codepoint = 0,
            Advance = 6,
            Pixels = ParseBitmap(new[] { "#####", "#...#", "#...#", "#...#", "#...#", "#...#", "#####" }, 0)
        };

        var glyphs = new List<GlyphDef> { notdef };
        var cpToGid = new Dictionary<int, int>();
        foreach (int cp in sortedCps) {
            cpToGid[cp] = glyphs.Count;
            glyphs.Add(gmap[cp]);
        }

        int numGlyphs = glyphs.Count;
        var glyfMs = new MemoryStream();
        var locaOffsets = new uint[numGlyphs + 1];
        var advWidths = new ushort[numGlyphs];
        var lsbs = new short[numGlyphs];

        short gXMin = short.MaxValue, gYMin = short.MaxValue, gXMax = short.MinValue, gYMax = short.MinValue;
        int gMaxPts = 0, gMaxContours = 0;
        ushort maxAdv = 0;

        for (int i = 0; i < numGlyphs; i++) {
            locaOffsets[i] = (uint)glyfMs.Length;
            short x0, y0, x1, y1; int mp, mc;
            byte[] gd = EncodeGlyph(glyphs[i], out x0, out y0, out x1, out y1, out mp, out mc);
            glyfMs.Write(gd, 0, gd.Length);
            ushort aw = (ushort)(glyphs[i].Advance * PX);
            advWidths[i] = aw;
            lsbs[i] = x0;
            if (aw > maxAdv) maxAdv = aw;
            if (gd.Length > 0) {
                if (x0 < gXMin) gXMin = x0;
                if (y0 < gYMin) gYMin = y0;
                if (x1 > gXMax) gXMax = x1;
                if (y1 > gYMax) gYMax = y1;
                if (mp > gMaxPts) gMaxPts = mp;
                if (mc > gMaxContours) gMaxContours = mc;
            }
        }
        locaOffsets[numGlyphs] = (uint)glyfMs.Length;
        byte[] glyfTable = glyfMs.ToArray();

        // loca (format 1: 32-bit offsets)
        byte[] locaTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            foreach (uint off in locaOffsets) WriteU32(bw, off);
            locaTable = ms.ToArray();
        }

        // hmtx
        byte[] hmtxTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            for (int i = 0; i < numGlyphs; i++) {
                WriteU16(bw, advWidths[i]);
                WriteI16(bw, lsbs[i]);
            }
            hmtxTable = ms.ToArray();
        }

        // cmap (Format 4, single-codepoint or contiguous segments + 0xFFFF sentinel)
        var segStart = new List<ushort>();
        var segEnd = new List<ushort>();
        var segDelta = new List<short>();
        int si = 0;
        while (si < sortedCps.Count) {
            int s = sortedCps[si];
            int e = s;
            int baseGid = cpToGid[s];
            while (si + 1 < sortedCps.Count && sortedCps[si + 1] == e + 1 && cpToGid[sortedCps[si + 1]] == baseGid + (e + 1 - s)) {
                si++;
                e = sortedCps[si];
            }
            segStart.Add((ushort)s);
            segEnd.Add((ushort)e);
            segDelta.Add((short)((baseGid - s) & 0xFFFF));
            si++;
        }
        segStart.Add(0xFFFF); segEnd.Add(0xFFFF); segDelta.Add(1);

        int segCount = segStart.Count;
        int searchRange = 2 * (int)Math.Pow(2, Math.Floor(Math.Log(segCount, 2)));
        int entrySelector = (int)Math.Floor(Math.Log(segCount, 2));
        int rangeShift = 2 * segCount - searchRange;

        byte[] cmapTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            // Header + 2 subtable records (Windows Unicode BMP 3/1 and Unicode 0/3 pointing to same subtable)
            WriteU16(bw, 0); WriteU16(bw, 2);
            WriteU16(bw, 0); WriteU16(bw, 3); WriteU32(bw, 20);
            WriteU16(bw, 3); WriteU16(bw, 1); WriteU32(bw, 20);
            // Format 4 subtable
            ushort subLen = (ushort)(16 + segCount * 8);
            WriteU16(bw, 4); WriteU16(bw, subLen); WriteU16(bw, 0);
            WriteU16(bw, (ushort)(segCount * 2));
            WriteU16(bw, (ushort)searchRange);
            WriteU16(bw, (ushort)entrySelector);
            WriteU16(bw, (ushort)rangeShift);
            foreach (var v in segEnd) WriteU16(bw, v);
            WriteU16(bw, 0); // reservedPad
            foreach (var v in segStart) WriteU16(bw, v);
            foreach (var v in segDelta) WriteI16(bw, v);
            for (int i = 0; i < segCount; i++) WriteU16(bw, 0); // idRangeOffset = 0
            cmapTable = ms.ToArray();
        }

        // head
        byte[] headTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            WriteU32(bw, 0x00010000); // version
            WriteU32(bw, 0x00010000); // fontRevision
            WriteU32(bw, 0);          // checkSumAdjustment (patched at end)
            WriteU32(bw, 0x5F0F3CF5); // magicNumber
            WriteU16(bw, 0x000B);     // flags
            WriteU16(bw, (ushort)UPM);
            WriteU32(bw, 0); WriteU32(bw, 0); // created
            WriteU32(bw, 0); WriteU32(bw, 0); // modified
            WriteI16(bw, gXMin); WriteI16(bw, gYMin); WriteI16(bw, gXMax); WriteI16(bw, gYMax);
            WriteU16(bw, 0);          // macStyle
            WriteU16(bw, 8);          // lowestRecPPEM
            WriteI16(bw, 2);          // fontDirectionHint
            WriteI16(bw, 1);          // indexToLocFormat (32-bit)
            WriteI16(bw, 0);          // glyphDataFormat
            headTable = ms.ToArray();
        }

        // hhea
        byte[] hheaTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            WriteU32(bw, 0x00010000);
            WriteI16(bw, (short)ASCENT);
            WriteI16(bw, (short)DESCENT);
            WriteI16(bw, (short)LINEGAP);
            WriteU16(bw, maxAdv);
            WriteI16(bw, gXMin); WriteI16(bw, 0); WriteI16(bw, gXMax);
            WriteI16(bw, 1); WriteI16(bw, 0); WriteI16(bw, 0);
            WriteI16(bw, 0); WriteI16(bw, 0); WriteI16(bw, 0); WriteI16(bw, 0);
            WriteI16(bw, 0);
            WriteU16(bw, (ushort)numGlyphs);
            hheaTable = ms.ToArray();
        }

        // maxp (v1.0)
        byte[] maxpTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            WriteU32(bw, 0x00010000);
            WriteU16(bw, (ushort)numGlyphs);
            WriteU16(bw, (ushort)gMaxPts);
            WriteU16(bw, (ushort)gMaxContours);
            WriteU16(bw, 0); WriteU16(bw, 0); WriteU16(bw, 2);
            WriteU16(bw, 0); WriteU16(bw, 0); WriteU16(bw, 0); WriteU16(bw, 0);
            WriteU16(bw, 0); WriteU16(bw, 0); WriteU16(bw, 0);
            maxpTable = ms.ToArray();
        }

        // OS/2 (v4)
        byte[] os2Table;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            WriteU16(bw, 4);           // version
            WriteI16(bw, 600);         // xAvgCharWidth
            WriteU16(bw, 400);         // usWeightClass (Regular)
            WriteU16(bw, 5);           // usWidthClass (Medium)
            WriteU16(bw, 0);           // fsType
            WriteI16(bw, 600); WriteI16(bw, 600); WriteI16(bw, 0); WriteI16(bw, 100);
            WriteI16(bw, 600); WriteI16(bw, 600); WriteI16(bw, 0); WriteI16(bw, 400);
            WriteI16(bw, 100); WriteI16(bw, 300); WriteI16(bw, 0);
            bw.Write(new byte[10]);    // panose
            WriteU32(bw, 0x00000007); WriteU32(bw, 0x20000000); WriteU32(bw, 0); WriteU32(bw, 0);
            bw.Write(Encoding.ASCII.GetBytes("PRML"));
            WriteU16(bw, 0x0040);      // fsSelection (REGULAR)
            WriteU16(bw, 0x0020); WriteU16(bw, 0x2665);
            WriteI16(bw, (short)ASCENT);
            WriteI16(bw, (short)DESCENT);
            WriteI16(bw, (short)LINEGAP);
            WriteU16(bw, (ushort)ASCENT);
            WriteU16(bw, (ushort)(-DESCENT));
            WriteU32(bw, 0x00000101); WriteU32(bw, 0);
            WriteI16(bw, 500); WriteI16(bw, 700);
            WriteU16(bw, 0); WriteU16(bw, 0x0020); WriteU16(bw, 1);
            os2Table = ms.ToArray();
        }

        // name
        byte[] nameTable;
        var names = new Dictionary<ushort, string> {
            { 1, "Primal Pixel" },
            { 2, "Regular" },
            { 4, "Primal Pixel Regular" },
            { 5, "Version 1.0" },
            { 6, "PrimalPixel-Regular" },
        };
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            var strMs = new MemoryStream();
            WriteU16(bw, 0);
            WriteU16(bw, (ushort)names.Count);
            WriteU16(bw, (ushort)(6 + names.Count * 12));
            foreach (var kv in names) {
                byte[] sb = Encoding.BigEndianUnicode.GetBytes(kv.Value);
                WriteU16(bw, 3); WriteU16(bw, 1); WriteU16(bw, 0x0409);
                WriteU16(bw, kv.Key);
                WriteU16(bw, (ushort)sb.Length);
                WriteU16(bw, (ushort)strMs.Length);
                strMs.Write(sb, 0, sb.Length);
            }
            byte[] strData = strMs.ToArray();
            bw.Write(strData);
            nameTable = ms.ToArray();
        }

        // post (format 3.0)
        byte[] postTable;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            WriteU32(bw, 0x00030000);
            WriteU32(bw, 0);
            WriteI16(bw, -100); WriteI16(bw, 100);
            WriteU32(bw, 0); WriteU32(bw, 0); WriteU32(bw, 0); WriteU32(bw, 0); WriteU32(bw, 0);
            postTable = ms.ToArray();
        }

        // Assemble sfnt tables in alphabetical order
        var tables = new SortedDictionary<string, byte[]>(StringComparer.Ordinal) {
            { "OS/2", os2Table },
            { "cmap", cmapTable },
            { "glyf", glyfTable },
            { "head", headTable },
            { "hhea", hheaTable },
            { "hmtx", hmtxTable },
            { "loca", locaTable },
            { "maxp", maxpTable },
            { "name", nameTable },
            { "post", postTable },
        };

        int nTables = tables.Count;
        int sr = 16 * (int)Math.Pow(2, Math.Floor(Math.Log(nTables, 2)));
        int es = (int)Math.Floor(Math.Log(nTables, 2));
        int rs = nTables * 16 - sr;

        uint offset = (uint)(12 + nTables * 16);
        var offsets = new Dictionary<string, uint>();
        foreach (var kv in tables) {
            offsets[kv.Key] = offset;
            offset += (uint)((kv.Value.Length + 3) & ~3);
        }

        byte[] fontBytes;
        using (var ms = new MemoryStream()) using (var bw = new BinaryWriter(ms)) {
            WriteU32(bw, 0x00010000);
            WriteU16(bw, (ushort)nTables);
            WriteU16(bw, (ushort)sr);
            WriteU16(bw, (ushort)es);
            WriteU16(bw, (ushort)rs);
            foreach (var kv in tables) {
                bw.Write(Encoding.ASCII.GetBytes(kv.Key));
                WriteU32(bw, Checksum(kv.Value));
                WriteU32(bw, offsets[kv.Key]);
                WriteU32(bw, (uint)kv.Value.Length);
            }
            foreach (var kv in tables) {
                bw.Write(kv.Value);
                while (ms.Length % 4 != 0) bw.Write((byte)0);
            }
            fontBytes = ms.ToArray();
        }

        // Patch head.checkSumAdjustment
        uint totalSum = Checksum(fontBytes);
        uint adj = unchecked(0xB1B0AFBAu - totalSum);
        uint headAdjOff = offsets["head"] + 8;
        fontBytes[headAdjOff + 0] = (byte)((adj >> 24) & 0xFF);
        fontBytes[headAdjOff + 1] = (byte)((adj >> 16) & 0xFF);
        fontBytes[headAdjOff + 2] = (byte)((adj >> 8) & 0xFF);
        fontBytes[headAdjOff + 3] = (byte)(adj & 0xFF);

        Directory.CreateDirectory(Path.GetDirectoryName(outPath));
        File.WriteAllBytes(outPath, fontBytes);
        return string.Format("Built {0} ({1} bytes, {2} glyphs)", outPath, fontBytes.Length, numGlyphs);
    }
}
'@

Write-Host ([PrimalPixelFontBuilder]::Build("D:\primal-lands\src\assets\fonts\primal_pixel.ttf"))
