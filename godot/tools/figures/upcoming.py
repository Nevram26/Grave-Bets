"""What each player's corner of the HUD can show: art/heroes/next.png, 24 x 32 cells. Called by export.py."""
from PIL import Image
from kit import *
import sys
from art import P, INK

COL = lambda k: tuple(INK) + (255,) if k == "##" else tuple(P[k[0]][int(k[1])]) + (255,)
BIG = [  # 11 wide, drawn by hand
    ("R3", "R4", ".....x.....|....xxx....|...xxxxx...|..xxxxxxx..|.xxxxxxxxx.|xxxxxxxxxxx|.xxxxxxxxx.|..xxxxxxx..|...xxxxx...|....xxx....|.....x....."),
    ("I0", "I3", ".....x.....|....xxx....|...xxxxx...|..xxxxxxx..|.xxxxxxxxx.|xxxxxxxxxxx|xxxxxxxxxxx|.xxx.x.xxx.|.....x.....|....xxx....|...xxxxx..."),
    ("R3", "R4", "..xx...xx..|.xxxx.xxxx.|xxxxxxxxxxx|xxxxxxxxxxx|xxxxxxxxxxx|.xxxxxxxxx.|..xxxxxxx..|...xxxxx...|....xxx....|.....x....."),
    ("I0", "I3", "....xxx....|...xxxxx...|...xxxxx...|....xxx....|.xxx.x.xxx.|xxxxxxxxxxx|xxxxxxxxxxx|.xxx.x.xxx.|.....x.....|....xxx....|...xxxxx..."),
    ("V4", "B4", "x....x....x|xx..xxx..xx|xxxxxxxxxxx|xxxxxxxxxxx|.xxxxxxxxx.|...........|..xx...xx..|..xx...xx..|...........|..x.....x..|...xxxxx..."),
]
REEL = [
    ("R3", "R4", ".......xx.|.....xx.x.|....x...x.|...x....x.|..x.....x.|.xxx...xxx|xxxxx.xxxxx|xxxxx.xxxxx|.xxx...xxx"),
    ("N2", "N3", "..xxxxxxx..|.xxxxxxxxx.|xxxxxxxxxxx|.xxxxxxxxx.|..xxxxxxx..|...xxxxx...|....xxx....|.....x....."),
    ("R3", "F2", "xxxxxxxxxx|xxxxxxxxxx|x......xxx|......xxx.|.....xxx..|....xxx...|...xxx....|...xxx....|...xxx...."),
    ("I0", "I4", "...xxxxx...|..xxxxxxx..|.xx..x..xx.|.xx..x..xx.|.xxxxxxxxx.|..xxx.xxx..|...xxxxx...|...x.x.x..."),
]
PIPS = {1: [(1, 1)], 2: [(0, 0), (2, 2)], 3: [(0, 0), (1, 1), (2, 2)], 4: [(0, 0), (2, 0), (0, 2), (2, 2)], 5: [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2)], 6: [(0, 0), (2, 0), (0, 1), (2, 1), (0, 2), (2, 2)]}


def box(im, x, y, w, h, fill, lit, dark):
    """A rounded piece with one lit and one dark edge."""
    for j in range(h):
        for i in range(w):
            edge = i in (0, w - 1) or j in (0, h - 1)
            if edge and i in (0, w - 1) and j in (0, h - 1): continue
            im.putpixel((x + i, y + j), COL("##" if edge else lit if j == 1 or i == 1 else dark if j == h - 2 or i == w - 2 else fill))


def stamp(im, art, y):
    base, lit, rows = art; rows = rows.split("|"); x = 12 - max(map(len, rows)) // 2
    for j, r in enumerate(rows):
        for i, k in enumerate(r):
            if k == "x": im.putpixel((x + i, y + j), COL(lit if j < 2 or (j > 0 and i < len(rows[j - 1]) and rows[j - 1][i] != "x" and i < 5) else base))


def cells():
    out = []
    for n in range(6):  # 0-3 suits, 4 Joker, 5 a blank card for Roxanne's numbers
        im = Image.new("RGBA", (24, 32)); box(im, 1, 1, 22, 30, *(("V1", "V3", "V0") if n == 4 else ("B4", "B4", "B3")))
        if n < 5: stamp(im, BIG[n], 10)
        out.append(im)
    for n in range(4):  # 6-9 the reels
        im = Image.new("RGBA", (24, 32)); box(im, 1, 4, 22, 24, "B3", "B2", "B4"); stamp(im, REEL[n], 11); out.append(im)
    for n in range(1, 7):  # 10-15 the dice
        im = Image.new("RGBA", (24, 32)); box(im, 3, 7, 18, 18, "B3", "B4", "B1")
        for i, j in PIPS[n]:
            for a in range(2):
                for b in range(2): im.putpixel((7 + i * 4 + a, 11 + j * 4 + b), COL("R1"))
        out.append(im)
    return out
