"""Draws art/floors.png, the room tiles for all five floors.

    python tools/make_floors.py        overwrites hand edits

One row of 16 px tiles per floor, in the order of Data.FLOORS. Columns:
0-1 floor, 2-3 worn floor, 4 wall top, 5 wall face, 6 wall feature,
7 door shut, 8 door open, 9-12 cover, 13 lamp.
Attack warnings are red-pink, so no floor tile (0-3) may be.
"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "art" / "floors.png"
COLS = 14


class Tile:
    def __init__(self, base=None):
        self.im = Image.new("RGBA", (16, 16), rgb(base) if base else (0, 0, 0, 0))

    def r(self, x0, y0, x1, y1, c):
        for x in range(max(x0, 0), min(x1, 15) + 1):
            for y in range(max(y0, 0), min(y1, 15) + 1):
                self.im.putpixel((x, y), rgb(c))
        return self

    def p(self, c, *pts):
        for x, y in pts:
            self.r(x, y, x, y, c)
        return self

    def art(self, x, y, rows, key):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != ".":
                    self.p(key[ch], (x + i, y + j))
        return self

    def speck(self, c, n, seed):
        """n scattered pixels, the same every time."""
        for i in range(n):
            h = ((i + 1) * 2654435761 ^ seed * 40503) >> 7
            self.p(c, (h % 16, (h >> 9) % 16))
        return self

    def outline(self, c="0b080e"):
        src = self.im.copy()
        for x in range(16):
            for y in range(16):
                if src.getpixel((x, y))[3] == 0 and any(
                        0 <= a < 16 and 0 <= b < 16 and src.getpixel((a, b))[3] for a, b in ((x+1, y), (x-1, y), (x, y+1), (x, y-1))):
                    self.im.putpixel((x, y), rgb(c))
        return self


def rgb(h):
    return (*(int(h[i:i + 2], 16) for i in (0, 2, 4)), 255)


def door(frame, frame_hi, leaf, leaf_hi, knob):
    """Shut, then open: the same frame, so only the leaves change."""
    out = []
    for shut in (True, False):
        t = Tile(frame).r(0, 0, 15, 0, frame_hi).r(1, 1, 1, 15, frame_hi).r(14, 1, 14, 15, frame_hi)
        t.r(3, 2, 12, 15, "07050a")
        if shut:
            t.r(3, 3, 7, 15, leaf).r(8, 3, 12, 15, leaf).r(3, 3, 12, 3, leaf_hi).r(4, 5, 6, 9, leaf_hi).r(9, 5, 11, 9, leaf_hi)
            t.r(5, 6, 6, 9, leaf).r(10, 6, 11, 9, leaf).r(8, 3, 8, 15, "07050a").p(knob, (7, 11), (9, 11))
        else:
            t.r(3, 14, 12, 15, frame_hi).r(5, 12, 10, 13, frame)
        out.append(t)
    return out


def slots():
    """Industrial: dark iron, rivets, oil, dead machines. Purple only where something is lit."""
    D, M, H, K, L = "2c2c30", "3a3a3e", "4f4f54", "17171a", "a06bff"
    def plate():
        return Tile(M).r(0, 0, 15, 0, H).r(0, 0, 0, 15, H).r(0, 15, 15, 15, K).r(15, 0, 15, 15, K).p(K, (2, 2), (13, 2), (2, 13), (13, 13)).p(H, (2, 1), (13, 1), (2, 12), (13, 12))
    a = plate().speck(D, 14, 3)
    b = Tile(M).r(0, 0, 15, 0, H).r(0, 15, 15, 15, K).r(0, 7, 15, 7, K).r(0, 8, 15, 8, H).speck(D, 16, 9)
    oil = plate().r(4, 6, 11, 10, K).r(6, 5, 9, 11, K).r(12, 8, 12, 9, K).p("4a3f63", (6, 7), (7, 7), (8, 6))
    rust = Tile(K).r(0, 0, 15, 0, H)                              # a grate
    for x in (1, 4, 7, 10, 13): rust.r(x, 2, x + 1, 13, M).r(x, 2, x, 13, H)
    rust.p("5b3a2a", (4, 5), (5, 6), (10, 11), (11, 11), (10, 12))
    top = Tile("1b1a24").r(0, 0, 15, 0, "2b2a38").r(0, 8, 15, 8, "121119").p("2b2a38", (3, 4), (12, 4), (3, 12), (12, 12))
    wall = Tile("3a3a49").r(0, 0, 15, 1, "565669").r(0, 3, 15, 5, "5b3a2a").r(0, 3, 15, 3, "86583c").r(0, 6, 15, 6, K).r(7, 7, 7, 15, K).r(8, 7, 8, 15, H).r(0, 14, 15, 15, K).p(K, (3, 9), (12, 9), (3, 12), (12, 12)).r(4, 2, 5, 6, "6e4a36")
    sign = Tile("3a3a49").r(0, 0, 15, 1, "565669").r(0, 14, 15, 15, K).r(2, 3, 13, 12, K).r(3, 4, 12, 11, "241c36")
    sign.art(3, 5, ["LLL....LLL", "..L......L", ".L......L.", ".L......L.", ".L......L."], {"L": L}).art(7, 5, ["ddd", "..d", ".d.", ".d.", ".d."], {"d": "4b3a6e"})
    machine = Tile().r(3, 1, 12, 14, "4a4a5b").r(3, 1, 12, 2, "6d5a94").r(4, 4, 11, 8, K).r(4, 4, 5, 8, "8a8678").r(7, 4, 8, 8, "8a8678").r(10, 4, 11, 8, "8a8678").p("7a2430", (5, 6), (8, 5), (10, 7)).r(4, 10, 11, 10, H).r(5, 12, 10, 13, K).r(3, 1, 3, 14, "63637a").r(14, 4, 14, 8, "63637a").p("7a2430", (14, 3)).outline()
    broken = Tile().r(3, 3, 12, 14, "40404f").r(3, 3, 3, 14, "5b5b6f").r(5, 2, 8, 2, "5b5b6f").r(4, 5, 11, 9, K).p("6d6d80", (5, 5), (6, 6), (6, 7), (9, 5), (9, 6), (10, 7)).p("a87d38", (5, 9), (8, 9)).r(4, 11, 11, 11, "5b5b6f").r(5, 13, 10, 13, K).outline()
    drum = Tile().r(4, 2, 11, 14, "4b3f3a").r(5, 1, 10, 1, "6e5a4c").r(4, 2, 5, 14, "6e5a4c").r(4, 5, 11, 5, K).r(4, 10, 11, 10, K).p("7d4a2c", (7, 7), (8, 7), (8, 8), (9, 12)).outline()
    boiler = Tile().r(2, 5, 13, 13, "40404f").r(3, 4, 12, 4, "63637a").r(2, 5, 2, 13, "63637a").r(5, 7, 10, 11, K).r(6, 8, 9, 10, "33284d").p(L, (7, 9)).r(9, 1, 11, 4, "5b3a2a").r(3, 14, 4, 14, K).r(11, 14, 12, 14, K).outline()
    lamp = Tile().r(6, 13, 9, 14, "4a4a5b").r(7, 6, 8, 12, "4a4a5b").r(6, 1, 9, 5, "c9a8ff").r(7, 2, 8, 4, "f1e6ff").r(6, 5, 9, 5, "4a4a5b").outline()
    return [a, b, oil, rust, top, wall, sign, *door("3a3a49", "565669", "4b3f3a", "6e5a4c", "a87d38"), machine, broken, drum, boiler, lamp]


def parlour():
    """Neon: stained violet carpet, velvet and cards. Pink stays on the walls."""
    D, M, H, K, N, G = "281b36", "332442", "46325a", "120b1a", "ff3fa6", "8a6a3a"
    a = Tile(M).speck(D, 12, 4).art(4, 4, ["...h...", "..h.h..", ".h.d.h.", "h.ddd.h", ".h.d.h.", "..h.h..", "...h..."], {"h": H, "d": D})
    b = Tile(M).speck(D, 16, 6).p(H, (0, 0), (15, 15), (0, 15), (15, 0), (8, 8), (7, 7))
    stain = Tile(M).speck(D, 12, 4).r(4, 5, 12, 11, D).r(6, 3, 10, 12, D).r(7, 6, 10, 9, "1c1226").p(H, (3, 4), (13, 12))
    card = Tile(M).speck(D, 12, 7).r(4, 5, 8, 11, "8f8a9c").r(4, 11, 8, 11, "5d596e").p(K, (6, 7), (5, 8), (6, 8), (7, 8), (6, 9)).r(10, 3, 12, 4, "5d596e")
    top = Tile("150f22").r(0, 0, 15, 0, "2a1c3d").r(0, 9, 15, 9, "0c0815")
    def velvet():
        t = Tile("3a1f45")
        for x in (0, 4, 8, 12): t.r(x, 2, x, 13, "532c61").r(x + 3, 2, x + 3, 13, "271430")
        return t.r(0, 0, 15, 1, G).r(0, 0, 15, 0, "b48c4c").r(0, 13, 15, 15, "1a1022").r(0, 13, 15, 13, G)
    wall = velvet().p("271430", (5, 9), (6, 10), (6, 11), (13, 5), (13, 6))
    sign = velvet().r(1, 2, 14, 12, K).art(2, 3, ["..N......v..", ".N.N....vvv.", "N...N..vvvvv", "N...N..vvvvv", ".N.N.....v..", "..N.....vvv."], {"N": N, "v": "5a2f6b"}).r(2, 10, 9, 10, N).r(11, 10, 13, 10, "5a2f6b")
    table = Tile().r(1, 4, 14, 10, "5a3a2c").r(2, 3, 13, 3, "7d5440").r(2, 5, 13, 9, "1f5346").r(3, 5, 12, 5, "2c6e5c").r(4, 6, 6, 8, "a7a2b4").r(9, 7, 10, 8, "b48c4c").r(3, 11, 4, 14, "3f281f").r(11, 11, 12, 14, "3f281f").outline()
    sofa = Tile().r(2, 3, 13, 8, "5b2d6b").r(3, 2, 12, 2, "7d4491").r(1, 6, 3, 13, "7d4491").r(12, 6, 14, 13, "7d4491").r(4, 9, 11, 12, "6d387f").r(4, 13, 11, 13, "3a1f45").p("2a1533", (6, 10), (7, 10), (7, 11), (6, 5), (9, 5)).r(2, 14, 3, 14, G).r(12, 14, 13, 14, G).outline()
    stool = Tile().r(4, 3, 11, 6, "7d4491").r(5, 2, 10, 2, "9c5fb0").r(7, 7, 8, 12, "8a6a3a").r(5, 13, 10, 14, "5e4727").outline()
    jukebox = Tile().r(3, 3, 12, 14, "4a2f25").r(4, 1, 11, 2, "4a2f25").r(4, 3, 11, 7, K).r(5, 4, 6, 6, "a855f7").r(9, 4, 10, 6, "3b2059").r(3, 3, 3, 14, "7d5440").r(4, 9, 11, 9, G).r(5, 11, 10, 13, "271430").p(G, (6, 12), (9, 12)).outline()
    lamp = Tile().r(6, 14, 9, 14, G).r(7, 6, 8, 13, "5e4727").r(4, 3, 11, 5, "b08cf5").r(5, 1, 10, 2, "d9c4ff").r(4, 5, 11, 5, "6f4bb0").outline()
    return [a, b, stain, card, top, wall, sign, *door("5e4727", "b48c4c", "3a1f45", "5b2d6b", "b48c4c"), table, sofa, stool, jukebox, lamp]


def vaults():
    """Polished gold: black stone and brass. Its gold is bars, never round, so it can't pass for a coin."""
    D, M, H, K, G, B, S = "17150f", "211e16", "322d20", "0a0905", "c99a2e", "7d5c17", "f0cf6a"
    def slab():
        return Tile(M).r(0, 0, 15, 0, H).r(0, 0, 0, 15, H).r(0, 15, 15, 15, K).r(15, 0, 15, 15, K)
    a = slab().speck(D, 10, 2).p("3f3827", (4, 3), (5, 2), (11, 12), (12, 11))
    b = slab().speck(D, 14, 8).r(0, 0, 15, 0, "4a3a15").r(0, 0, 0, 15, "4a3a15")
    bone = slab().r(4, 9, 11, 10, "9b9178").r(3, 8, 4, 9, "9b9178").r(3, 11, 4, 11, "9b9178").r(11, 8, 12, 8, "9b9178").r(11, 11, 12, 11, "9b9178").r(5, 11, 10, 11, K).r(9, 3, 11, 5, "7f765f").p(K, (9, 4), (11, 4))
    crack = slab().p(K, (3, 1), (4, 2), (4, 3), (5, 4), (6, 5), (6, 6), (7, 7), (8, 7), (9, 8), (9, 9), (10, 10), (5, 7), (4, 8)).p(B, (7, 8), (10, 11), (5, 5))
    top = Tile("14120c").r(0, 0, 15, 0, B).r(0, 8, 15, 8, K).p("3a2c0e", (4, 4), (12, 12))
    wall = Tile("2a251a")
    for x in (2, 7, 12): wall.r(x, 2, x + 1, 13, G).r(x + 1, 2, x + 1, 13, B).p(S, (x, 4))
    wall.r(0, 0, 15, 1, B).r(0, 0, 15, 0, G).r(0, 13, 15, 15, K).r(0, 13, 15, 13, B).r(0, 7, 15, 7, B)
    vault = Tile("2a251a").r(0, 0, 15, 1, B).r(0, 0, 15, 0, G).r(0, 14, 15, 15, K).r(3, 3, 12, 12, B).r(4, 2, 11, 13, B).r(4, 4, 11, 11, "453517").r(7, 4, 8, 11, G).r(4, 7, 11, 8, G).r(7, 7, 8, 8, S).p(S, (4, 3), (3, 4))
    def bar(t, x, y):
        t.r(x, y, x + 5, y + 2, B).r(x, y, x + 5, y, G).p(S, (x + 1, y))
    bars = Tile()
    for x, y in ((1, 12), (8, 12), (1, 9), (8, 9), (4, 6), (5, 3)): bar(bars, x, y)
    bars.outline()
    safe = Tile().r(2, 2, 13, 13, "3d3a33").r(2, 2, 13, 2, "5d584d").r(2, 2, 2, 13, "5d584d").r(4, 4, 11, 11, "2b2923").r(6, 6, 9, 9, B).r(7, 7, 8, 8, G).p(G, (11, 5), (11, 10)).r(3, 14, 4, 14, K).r(11, 14, 12, 14, K).outline()
    pillar = Tile().r(3, 1, 12, 3, G).r(3, 3, 12, 3, B).r(5, 4, 10, 12, "35301f").r(5, 4, 6, 12, "544a30").r(3, 13, 12, 14, B).r(3, 13, 12, 13, G).outline()
    skulls = Tile().r(2, 9, 13, 14, "5a4213").r(2, 9, 13, 9, G).r(2, 9, 2, 14, B).r(6, 11, 9, 12, B)
    for x, y in ((3, 5), (9, 5), (6, 2)): skulls.r(x, y, x + 3, y + 2, "b0a588").r(x + 1, y + 3, x + 2, y + 3, "857c65").p(K, (x, y + 1), (x + 3, y + 1))
    skulls.outline()
    lamp = Tile().r(6, 14, 9, 14, B).r(7, 8, 8, 13, G).r(4, 6, 11, 7, B).r(4, 6, 11, 6, G).r(6, 2, 9, 5, "e8912a").r(7, 3, 8, 5, "ffe9a0").p("e8912a", (7, 1)).outline()
    return [a, b, bone, crack, top, wall, vault, *door(B, G, "453517", "6b5120", S), bars, safe, pillar, skulls, lamp]


def suite():
    """Decaying green: mould through the wallpaper, dead plants, sheets over the mirrors."""
    D, M, H, K, G, W = "20261a", "2d3323", "3b432c", "0d110a", "566b3c", "5c4033"
    def boards():
        t = Tile("3a3022").speck("322a1e", 14, 5)
        for y in (3, 7, 11, 15): t.r(0, y, 15, y, "221c14")
        return t.r(5, 0, 5, 2, "221c14").r(11, 4, 11, 6, "221c14").r(3, 8, 3, 10, "221c14").r(13, 12, 13, 14, "221c14")
    a = boards()
    b = boards().speck(G, 7, 12).speck(M, 12, 3)
    mould = boards().r(3, 5, 10, 10, M).r(5, 3, 12, 8, M).r(5, 5, 9, 8, "46582f").p(G, (4, 6), (7, 4), (10, 6), (8, 9)).p("7d9455", (6, 6), (8, 7))
    hole = boards().r(4, 8, 11, 10, K).r(6, 7, 10, 11, K).p("221c14", (4, 7), (11, 11)).p(G, (3, 9), (12, 9), (5, 11), (6, 6))
    top = Tile("171c12").r(0, 0, 15, 0, "2b3420").r(0, 9, 15, 9, K).speck("222a19", 8, 5)
    def paper():
        t = Tile("46553a")
        for x in (1, 5, 9, 13): t.r(x, 2, x, 11, "55664a")
        return t.r(0, 0, 15, 1, W).r(0, 0, 15, 0, "7a5745").r(0, 12, 15, 15, "33241c").r(0, 12, 15, 12, W).speck("36422c", 10, 11)
    wall = paper().r(10, 2, 13, 6, "2b3420").r(11, 7, 12, 9, "2b3420").p("76875f", (9, 3), (10, 7)).r(3, 9, 5, 11, "2b3420")
    mirror = paper().r(3, 2, 12, 13, "6b5a2c").r(4, 3, 11, 12, "8d8b74")                       # a sheet hung over the glass
    for x in (5, 8, 10): mirror.r(x, 4, x, 12, "6d6c59")
    mirror.r(4, 3, 11, 3, "a5a38a").p("46582f", (6, 11), (7, 12), (9, 10), (9, 12)).r(4, 13, 5, 13, "8d8b74")
    plant = Tile().r(5, 10, 10, 14, W).r(4, 9, 11, 9, "7a5745").r(7, 4, 7, 8, "5d5130").p("6d6338", (6, 5), (5, 4), (4, 4), (3, 5), (3, 6), (8, 6), (9, 5), (10, 5), (11, 6), (11, 7), (8, 3), (9, 2), (6, 2), (5, 1)).outline()
    chaise = Tile().r(1, 7, 14, 11, "46583a").r(1, 3, 4, 8, "5b7049").r(1, 7, 14, 7, "5b7049").r(1, 12, 14, 12, W).p("26301c", (7, 9), (8, 9), (8, 10), (12, 8)).p("8d9b63", (10, 10)).r(2, 13, 2, 14, W).r(13, 13, 13, 14, W).outline()
    masks = Tile().r(2, 9, 13, 11, W).r(2, 9, 13, 9, "7a5745").r(3, 12, 4, 14, "3f2c22").r(11, 12, 12, 14, "3f2c22")
    for x, y in ((2, 3), (9, 4)): masks.r(x, y, x + 4, y + 3, "b5af93").r(x + 1, y + 4, x + 3, y + 4, "8a8570").p(K, (x + 1, y + 1), (x + 3, y + 1), (x + 2, y + 3))
    masks.outline()
    covered = Tile().r(4, 1, 11, 4, "8d8b74").r(3, 4, 12, 13, "7b7963").r(4, 1, 5, 13, "a5a38a").r(8, 4, 8, 13, "5f5d4b").r(11, 5, 11, 13, "5f5d4b").p("46582f", (6, 12), (7, 13), (9, 12), (10, 11), (10, 13)).r(3, 14, 12, 14, "5f5d4b").outline()
    lamp = Tile().r(5, 14, 10, 14, "6b5a2c").r(7, 9, 8, 13, "6b5a2c").r(6, 5, 9, 8, "b0ac8c").p("8a8570", (9, 7), (9, 8), (6, 9)).r(7, 2, 8, 4, "bfe07a").p("f0ffd0", (7, 3), (8, 4)).outline()
    return [a, b, mould, hole, top, wall, mirror, *door("33241c", W, "3c4a30", "55664a", "8d7a3c"), plant, chaise, masks, covered, lamp]


def penthouse():
    """Stark white: marble and gold people. White walls, but a mid-grey floor, so pale shots still show."""
    D, M, H, W, C, G, B, S = "787e84", "868c92", "979da2", "e6ecf0", "39d5ea", "d0a030", "8a6414", "f7dc80"
    def marble():
        return Tile(M).r(0, 0, 15, 0, H).r(0, 0, 0, 15, H).r(0, 15, 15, 15, D).r(15, 0, 15, 15, D)
    a = marble().p(H, (3, 11), (4, 10), (5, 10), (6, 9), (7, 8))
    b = marble().p(D, (9, 3), (10, 4), (11, 4), (12, 5), (12, 6), (13, 7)).p(H, (8, 2))
    crack = marble().p("414b55", (2, 3), (3, 4), (4, 4), (5, 5), (6, 6), (6, 7), (7, 8), (8, 9), (9, 9), (10, 10), (8, 6), (9, 5)).p(H, (3, 5), (7, 9))
    gilt = marble().p("414b55", (12, 1), (11, 2), (11, 3), (10, 4), (9, 5), (9, 6), (8, 7), (7, 8)).p(G, (10, 5), (9, 7), (8, 8))
    top = Tile("cdd6dc").r(0, 0, 15, 0, "f4f8fa").r(0, 15, 15, 15, "aab5bd").r(15, 0, 15, 15, "aab5bd")
    wall = Tile(W).r(0, 0, 15, 0, "ffffff").r(0, 1, 15, 1, "b9c5cd").r(0, 2, 15, 2, C).r(3, 5, 12, 11, "d6dfe5").r(3, 5, 12, 5, "b9c5cd").r(3, 5, 3, 11, "b9c5cd").r(4, 11, 12, 11, "ffffff").r(0, 13, 15, 13, "ffffff").r(0, 14, 15, 15, "8d9aa4")
    window = Tile(W).r(0, 0, 15, 0, "ffffff").r(0, 1, 15, 1, "b9c5cd").r(0, 14, 15, 15, "8d9aa4").r(2, 3, 13, 12, "8d9aa4").r(3, 4, 12, 11, "0c2a38").r(3, 4, 12, 6, "124a5c").r(7, 4, 8, 11, "8d9aa4").p(C, (4, 9), (6, 10), (10, 8), (11, 10), (5, 7))
    def person(rows):
        t = Tile().art(4, 0, rows, {"g": G, "b": B, "s": S})
        return t.r(3, 13, 12, 14, "aab5bd").r(3, 13, 12, 13, "f4f8fa").outline("2a2418")
    reach = person([".......g", "..sg...g", "..sg..gb", "..gb.gb.", ".sggggb.", "sgggb...", "sgggb...", "gsggb...", "g.ggb...", ".sggb...", ".sgbb...", ".sg.gb..", ".sg.gb.."])
    cower = person(["........", "........", "........", "...sg...", "..sggb..", ".gsggbg.", ".gggbbg.", "..gggb..", ".sggggb.", ".sgggbb.", "sgggggb.", "sgggggbb", "gg.gg.bb"])
    column = Tile().r(3, 1, 12, 2, "f4f8fa").r(3, 3, 12, 3, "aab5bd").r(5, 4, 10, 12, W).r(8, 4, 8, 12, "c3ced6").r(10, 4, 10, 12, "aab5bd").r(3, 13, 12, 14, "cdd6dc").r(3, 13, 12, 13, "f4f8fa").outline("3a444d")
    case = Tile().r(3, 1, 12, 8, "a9cfd9").r(4, 2, 11, 7, "c9e4ea").r(6, 4, 9, 6, G).p(S, (6, 4), (7, 4)).p("ffffff", (4, 2), (5, 2), (4, 3)).r(2, 9, 13, 14, W).r(2, 9, 13, 9, "ffffff").r(11, 10, 13, 14, "b9c5cd").outline("3a444d")
    lamp = Tile().r(6, 14, 9, 14, "aab5bd").r(7, 2, 8, 13, "f4f8fa").r(6, 1, 9, 9, C).r(7, 2, 8, 8, "eaffff").outline("3a444d")
    return [a, b, crack, gilt, top, wall, window, *door("aab5bd", "ffffff", "cdd6dc", "ffffff", G), reach, cower, column, case, lamp]


if __name__ == "__main__":
    rows = [slots(), parlour(), vaults(), suite(), penthouse()]
    assert all(len(r) == COLS for r in rows)
    im = Image.new("RGBA", (COLS * 16, len(rows) * 16))
    for y, row in enumerate(rows):
        for x, t in enumerate(row):
            im.paste(t.im, (x * 16, y * 16))
    im.save(OUT)
    print("drew", OUT.name)
