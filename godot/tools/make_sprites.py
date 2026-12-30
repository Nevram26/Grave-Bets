"""Draws the character and enemy sprite sheets in art/sprites/.

    python tools/make_sprites.py bat spider      redraw only these
    python tools/make_sprites.py --all           redraw every sheet the game still uses

Redrawing overwrites hand edits, so name only the sheets you want.
Each sheet is a 6 x 6 grid of square frames, facing right, one animation per row:
idle (4 frames), walk (6), windup (3), attack (3), hurt (1), death (4).
The exception is revolver: one 16 x 10 picture of Luciano's gun arm, pointing right.
"""
import math
import sys
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "art" / "sprites"
INK = (12, 7, 12)
PAL = {  # grave colours: aged bone, corpse skin, dried blood, tarnished brass
    "k": "17121d", "K": "332d3d", "w": "cfc3a5", "W": "8f846e", "r": "93202c", "R": "5a1621",
    "g": "34604a", "G": "1f3f30", "y": "bd8d32", "Y": "765320", "s": "b39a87", "S": "786056",
    "b": "3c4c6c", "B": "28344f", "p": "6a4880", "P": "43304f", "n": "5e4433", "N": "3d2b22",
    "o": "9a4b26", "c": "8fd0b8", "C": "4f8a7c", "z": "76845d", "Z": "4b573d", "e": "e2d8bb",
    "m": "7f8694", "M": "4c525f", "d": "b4222e", "D": "701823", "h": "a6abad",
    "x": "7c0e18", "q": "0b070d", "f": "ff5a2e",  # wet blood, empty socket, ember
}
RGB = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) for k, v in PAL.items()}


class Canvas:
    def __init__(self, size):
        self.n, self.px, self.glow, self.dx, self.dy = size, {}, {}, 0, 0

    def r(self, x0, y0, x1, y1, c):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                self.p(x, y, c)

    def p(self, x, y, c):
        col = RGB[c]
        if c not in "fqx":  # grime sticks to the body, so it doesn't crawl as the body bobs
            wear = (((x * 73856093) ^ (y * 19349663)) * 2654435761 >> 13) % 100
            col = tuple(int(v * (0.68 if wear < 8 else 0.85 if wear < 20 else 1.0)) for v in col)
        self.px[(x + self.dx, y + self.dy)] = col

    def tear(self, *points):
        for x, y in points:
            self.px.pop((x + self.dx, y + self.dy), None)

    def fx(self, c, *points):
        """Sparks, smoke and dust: drawn on top with no outline or shading."""
        for x, y in points:
            self.glow[(x, y)] = RGB[c]

    def art(self, x, y, rows):
        """Pixel rows; '.' is empty."""
        for j, row in enumerate(rows):
            for i, c in enumerate(row):
                if c != ".":
                    self.p(x + i, y + j, c)

    def line(self, x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n + 1):
            self.p(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)

    def image(self, dead=False, hurt=False, turn=0, gone=0):
        px = {k: v for k, v in self.px.items()}
        shaded = {}
        for (x, y), c in px.items():  # light from the upper left
            f = 1.0
            if (x + 1, y) not in px or (x, y + 1) not in px:
                f = 0.6
            elif (x - 1, y) not in px or (x, y - 1) not in px:
                f = 1.3
            if hurt:
                c = tuple((v + t) // 2 for v, t in zip(c, (150, 20, 28)))
            if dead:
                g = sum(c) // 3
                c = tuple((v + g) // 2 for v in c)
            shaded[(x, y)] = tuple(min(255, int(v * f)) for v in c)
        for (x, y) in px:
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                shaded.setdefault(q, INK)
        im = Image.new("RGBA", (self.n, self.n))
        for (x, y), c in shaded.items():
            if 0 <= x < self.n and 0 <= y < self.n:
                im.putpixel((x, y), (*c, 255))
        if turn:  # tip over, then rest on the ground line
            im = im.rotate(-turn)
            low = im.getbbox()[3]
            im = im.transform(im.size, Image.AFFINE, (1, 0, 0, 0, 1, low - (self.n - 2)))
        for (x, y), c in self.glow.items():
            if 0 <= x < self.n and 0 <= y < self.n:
                im.putpixel((x, y), (*c, 255))
        for x in range(self.n):  # crumble away: gone is 0 to 4 quarters
            for y in range(self.n):
                if (x * 7 + y * 5 + x * y) % 4 < gone:
                    im.putpixel((x, y), (0, 0, 0, 0))
        return im


ANIMS = {"idle": 4, "walk": 6, "windup": 3, "attack": 3, "hurt": 1, "death": 4}


class Pose:
    def __init__(self, anim, i):
        self.i = i
        self.walk = anim == "walk"
        self.bob = {"idle": [0, 0, 1, 1], "walk": [1, 0, 0, 1, 0, 0]}.get(anim, [0] * 4)[i]
        self.step = [1, 1, 0, -1, -1, 0][i] if self.walk else 0  # which foot is forward
        self.wind = i if anim == "windup" else -1                # 0, 1, 2 while winding up
        self.hit = i if anim == "attack" else -1                 # 0, 1, 2 while striking
        self.up = self.wind > 0
        self.out = self.hit in (0, 1)
        self.hurt = anim == "hurt"
        self.dead = anim == "death"


def legs(c, p, x0, x1, top, col, shoe):
    """Two legs whose feet land on row 21."""
    for x, s in ((x0, p.step), (x1, -p.step)):
        lift = 1 if s < 0 else 0
        c.r(x, top, x + 1, 20 - lift, col)
        c.r(x, 21 - lift, x + 2, 21 - lift, shoe)


def cards(c, x, y):
    """Two cards held in a fan, bottom left at x, y."""
    c.r(x + 2, y - 6, x + 4, y - 2, "w"); c.p(x + 3, y - 5, "d")
    c.r(x - 1, y - 5, x + 1, y - 5, "k"); c.r(x + 2, y - 4, x + 2, y - 1, "k"); c.r(x - 1, y - 4, x + 1, y, "w"); c.r(x, y - 3, x, y - 2, "k")


def face(c, p, x, y, eye="k"):
    if p.dead or p.hurt:
        c.p(x, y, "k"); c.p(x + 3, y, "k"); c.p(x, y + 1, "S"); c.p(x + 3, y + 1, "S")
    else:
        for e in (x, x + 3):                                  # sunken sockets, bags under them
            c.r(e, y, e, y + 1, "q"); c.p(e, y + 2, "S")
            if eye != "k": c.p(e, y + 1, eye)


# --- Playable roster ---

def luciano(c, p):
    """Gunslinger: a long ragged coat, a blood-red scarf, and only embers under the brim."""
    s = p.step
    for x, d in ((9, s), (13, -s)):                           # long stride, back foot lifts
        lift = 1 if d < 0 else 0
        c.r(x + d, 17, x + d + 1, 20 - lift, "k"); c.r(x + d, 21 - lift, x + d + 2, 21 - lift, "N")
    c.dy = p.bob
    sway = (p.i // 2) % 2 if p.walk else (p.i // 2 if not p.dead else 0)
    for k in range(6 if p.walk else 4):                       # scarf streaming behind
        y = 9 + (k + sway) // 2 if p.walk else 9 + k
        c.p(7 - k if p.walk else 7 - k // 2, y, "r"); c.p(7 - k if p.walk else 7 - k // 2, y + 1, "R")
    c.r(8, 9, 15, 12, "K"); c.r(9, 13, 14, 15, "K")   # shoulders, waist
    c.r(8, 16, 15, 17, "K"); c.r(7, 18, 16, 18, "K")                                   # coat flares and hangs in rags
    for k, x in enumerate(range(7, 17)):
        if x not in (11, 12): c.r(x, 19, x, 19 + (k * 3 + p.i // 2) % 3 // 2, "k")
    c.r(11, 11, 13, 15, "G"); c.p(12, 12, "y"); c.p(12, 14, "y"); c.r(11, 16, 12, 19, "q")   # vest, open coat
    c.r(10, 11, 10, 18, "R"); c.r(14, 11, 14, 17, "R")        # red lining
    c.p(13, 13, "x"); c.p(13, 14, "x")
    a = -2 if p.up else 0
    c.r(7, 10 + a, 7, 14 + a, "k"); c.p(7, 15 + a, "S")
    if p.out: c.r(16, 11, 19, 12, "k"); c.r(20, 11, 20, 12, "S")
    else: c.r(16, 10 + a, 16, 14 + a, "k"); c.p(16, 15 + a, "S")
    c.r(10, 5, 15, 8, "n"); c.r(9, 5, 9, 8, "k")              # gaunt face, turned to the right
    c.r(10, 5, 15, 6, "q")                                    # eyes swallowed by shadow
    if not (p.hurt or p.dead): c.p(12, 6, "f"); c.p(15, 6, "f")
    c.p(11, 7, "q"); c.r(8, 8, 15, 9, "r"); c.r(8, 9, 15, 9, "R")   # hollow cheek, scarf over the mouth
    c.r(9, 1, 14, 3, "K"); c.p(9, 1, "k"); c.p(12, 1, "k"); c.r(9, 3, 14, 3, "r")   # dented crown
    c.r(6, 4, 18, 4, "K"); c.p(5, 3, "K"); c.r(16, 5, 18, 5, "k")   # brim pulled low in front


def revolver():
    """Luciano's gun arm. The barrel runs along the middle, so flipping it keeps the aim line."""
    c = Canvas(16)
    c.r(1, 4, 2, 6, "k"); c.r(3, 5, 4, 7, "s")                # sleeve, fist
    c.p(4, 8, "n"); c.p(5, 7, "n"); c.p(4, 3, "M")            # butt, hammer
    c.r(5, 3, 8, 6, "M"); c.p(6, 4, "q"); c.p(6, 6, "q")      # fluted cylinder
    c.r(9, 4, 13, 5, "M"); c.p(13, 3, "M")                    # barrel, sight
    return c.image().crop((0, 0, 16, 10))


def valerie(c, p):
    """Card sharp: silver bob, black-violet gown with a spade, fan of cards."""
    c.dy = p.bob
    c.r(9, 12, 14, 15, "P"); c.r(8, 16, 15, 18, "P"); c.r(7, 19, 16, 21 - p.bob, "P")
    s = p.step
    c.r(10 + s, 17, 11 + s, 21 - p.bob, "p"); c.p(8, 21 - p.bob, "p"); c.p(15, 21 - p.bob, "p")
    c.art(10, 12, [".kk.", "kkkk", ".kk."])                # spade on the bodice
    c.r(9, 11, 14, 11, "s")
    c.r(7, 4, 16, 10, "h"); c.r(7, 11, 8, 12, "W"); c.r(15, 11, 16, 12, "W")
    c.r(9, 6, 15, 10, "s"); c.r(9, 5, 14, 6, "h"); face(c, p, 10, 8, "c"); c.p(10, 10, "x"); c.p(13, 10, "x"); c.p(12, 11, "x")
    c.r(8, 3, 15, 3, "h"); c.art(14, 2, [".r.", "rrr", ".g."])
    c.r(7, 13, 8, 16, "s")
    x, y = (18, 9) if p.up else ((19, 13) if p.out else (17, 13))
    c.r(15, 13, x - 1, 14, "s")
    cards(c, x, y)


def buster(c, p):
    """Brawler: huge shoulders, orange crew cut, slot-machine gauntlet showing 7-7-7."""
    legs(c, p, 8, 14, 18, "B", "N")
    c.dy = p.bob
    c.r(6, 11, 17, 17, "w"); c.r(8, 11, 9, 17, "r"); c.r(14, 11, 15, 17, "r")
    c.r(7, 18, 16, 18, "N"); c.p(11, 18, "y"); c.p(12, 18, "y")
    c.r(3, 12, 5, 16, "s"); c.r(3, 17, 5, 18, "S")
    c.r(8, 4, 15, 10, "s"); c.r(8, 2, 15, 4, "o"); c.r(9, 1, 13, 1, "o")
    face(c, p, 10, 6); c.r(9, 5, 11, 5, "N"); c.r(13, 5, 14, 5, "N")
    c.r(9, 9, 14, 10, "S"); c.r(10, 9, 13, 9, "q"); c.p(11, 9, "e"); c.r(12, 10, 12, 12, "x"); c.p(13, 15, "x"); c.p(10, 14, "x")
    x, y = (15, 6) if p.up else ((17, 12) if p.out else (16, 13))
    c.r(x - 1, y, x, y + 3, "s")
    c.r(x, y, x + 6, y + 5, "y"); c.r(x + 1, y + 1, x + 5, y + 3, "w")
    for i in (1, 3, 5): c.p(x + i, y + 1, "r"); c.p(x + i, y + 2, "r")
    c.r(x + 1, y + 4, x + 5, y + 4, "Y"); c.p(x + 6, y - 1, "r")


def silas(c, p):
    """Berserker: ragged navy coat, wild white hair, bandaged eye, flail of two dice."""
    legs(c, p, 9, 13, 18, "M", "k")
    c.dy = p.bob
    c.r(8, 12, 15, 18, "B"); c.r(11, 12, 12, 17, "s"); c.p(11, 15, "S")
    for x in (7, 9, 12, 15): c.p(x, 19, "B")
    c.r(6, 13, 7, 17, "B"); c.r(6, 17, 7, 17, "s")
    c.r(8, 5, 15, 11, "s"); c.r(7, 3, 16, 5, "h")
    for x, y in ((7, 2), (10, 1), (13, 2), (16, 1), (6, 5), (6, 7), (17, 6)): c.p(x, y, "h"); c.p(x, y + 1, "h")
    c.r(8, 7, 15, 7, "w"); c.r(13, 8, 14, 8, "w"); c.p(10, 8, "k"); c.p(10, 9, "k")
    c.r(10, 10, 14, 10, "q"); c.p(11, 10, "w"); c.p(13, 10, "w"); c.p(13, 7, "x"); c.p(14, 8, "x")
    hx, hy = (17, 9) if p.up else (17, 14)
    c.r(16, min(13, hy), hx, hy, "B"); c.p(hx, hy, "s")
    ends = [(18, 1), (13, -1)] if p.up else ([(20, 11), (20, 16)] if p.out else [(18, 18), (21, 16)])
    for x, y in ends:
        c.line(hx, hy, x, y, "m")
        c.r(x - 1, y, x + 2, y + 3, "e"); c.p(x, y + 1, "d"); c.p(x + 1, y + 2, "d")


def roxanne(c, p):
    """Dealer tank: red bun, green visor, waistcoat, greatshield with a heart."""
    legs(c, p, 8, 13, 18, "k", "R")
    c.dy = p.bob
    c.r(7, 12, 16, 18, "k"); c.r(10, 12, 13, 15, "w"); c.art(10, 12, ["r..r", ".rr."])
    c.r(5, 12, 6, 16, "w"); c.r(5, 17, 6, 17, "S")
    c.r(6, 5, 16, 13, "d"); c.r(7, 4, 15, 4, "d"); c.r(6, 14, 7, 14, "R"); c.r(15, 14, 16, 14, "R")
    c.r(9, 1, 12, 3, "d"); c.p(8, 3, "y"); c.p(13, 3, "y")   # bun and pins
    c.r(9, 7, 14, 11, "s"); face(c, p, 10, 8, "c"); c.r(9, 12, 14, 13, "k"); c.r(11, 12, 12, 12, "S"); c.r(11, 11, 12, 11, "x")
    c.r(7, 6, 17, 6, "g"); c.p(8, 11, "y"); c.p(15, 11, "y")  # visor, earrings
    x, y = (13, 8) if p.up else ((17, 9) if p.out else (15, 10))
    c.r(x, y, x + 6, y + 8, "Y"); c.r(x + 1, y + 1, x + 5, y + 8, "R"); c.r(x + 1, y + 9, x + 5, y + 9, "Y")
    c.art(x + 1, y + 2, ["w.w.w", "wwwww", "wwwww", ".www.", "..w.."]); c.p(x + 2, y + 2, "w"); c.p(x + 4, y + 2, "w"); c.p(x + 3, y + 2, "R")


# --- Enemies ---

def bat(c, p):
    """Card Bat: its wings are playing cards. Folds them overhead, then dives."""
    if p.wind >= 0: lift, c.dy = [-5, -7, -8][p.wind], p.wind + 1
    elif p.hit >= 0: lift, c.dy = [5, 3, -1][p.hit], [1, 0, 0][p.hit]
    elif p.dead: lift, c.dy = -3, 0
    else:
        lift = [-5, -2, 2, 4, 2, -2][p.i] if p.walk else [-4, -1, 3, 0][p.i]
        c.dy = 1 if lift < -1 else (-1 if lift > 1 else 0)
    for side in (-1, 1):
        for i, (off, w) in enumerate(((3, 4), (7, 4))):
            if p.wind > 0 and i: off = 6                      # tuck the outer cards in
            top = 8 + lift * (i + 1) // 2
            x0 = 12 + off if side > 0 else 11 - off - w + 1
            c.r(x0, top, x0 + w - 1, top + 6, "w")
            pip = "d" if (i + (side > 0)) % 2 else "k"
            c.p(x0 + 1, top + 1, pip); c.r(x0 + 1, top + 3, x0 + 2, top + 4, pip)
            c.p(x0 + 2, top + 5, "x")
            c.tear((x0 + i, top + 6), (x0 + 3 - i, top + 6), (x0 + 3 * i, top), (x0 + 2, top + 6))   # rotten edges
    c.r(9, 8, 14, 15, "P"); c.r(10, 16, 13, 16, "P"); c.r(9, 5, 10, 8, "P"); c.r(13, 5, 14, 8, "P")
    c.p(9, 6, "r"); c.p(14, 6, "r")
    c.r(10, 8, 13, 13, "w"); c.r(9, 9, 14, 11, "w")            # bare skull
    c.r(9, 9, 10, 11, "q"); c.r(13, 9, 14, 11, "q")
    if not (p.hurt or p.dead) and (p.walk or p.i != 3 or p.hit >= 0): c.p(10, 10, "f"); c.p(13, 10, "f")
    bite = 1 if p.up or p.out else 0
    c.r(10, 13, 13, 14 + bite, "q")
    for x in (10, 13): c.r(x, 13, x, 14 + bite, "e")
    c.p(11, 15 + bite, "x"); c.p(12, 13, "e")
    if p.out:
        for k, y in enumerate((3, 6, 18, 21)): c.fx("x", *[(x, y) for x in range(1 + k % 2, 5 + k % 2 - p.hit)])


def dealer(c, p):
    """Ghost Dealer: draws a hand one card at a time, then sweeps it across the table."""
    c.dy = [0, -1, -1, 0, 1, 1][p.i] if p.walk else ([0, -1, -1, 0][p.i] if p.wind < 0 and p.hit < 0 else [0, -1, -2, 0][p.i])
    if p.hit >= 0: c.dy, c.dx = 0, [-1, 1, 0][p.hit]
    lean = 1 if p.walk else 0
    c.r(8, 3, 15, 17, "h"); c.r(10, 2, 14, 2, "h"); c.r(7, 9, 16, 17, "h")
    for x in range(7, 17):                                    # shredded shroud, trailing when it moves
        c.r(x - lean, 17, x - lean, 18 + [3, 0, 2, 4, 1, 3, 0, 2, 4, 1][(x + p.i // 2) % 10], "M" if x % 3 else "h")
    for x in (8, 11, 14): c.r(x, 14, x, 17, "M")              # folds
    c.r(9, 5, 15, 12, "q")                                    # nothing in the hood but bone
    c.r(10, 7, 14, 10, "w"); c.r(11, 11, 13, 11, "w")
    c.r(10, 8, 11, 9, "q"); c.r(13, 8, 14, 9, "q"); c.p(12, 10, "q")
    angry = p.wind >= 0 or p.hit >= 0
    if not (p.hurt or p.dead): c.p(11, 9, "f" if angry else "c"); c.p(14, 9, "f" if angry else "c")
    jaw = 13 if p.up or p.out or p.hurt or p.dead else 12
    c.r(11, 12, 13, jaw, "q"); c.p(12, 12, "w")
    c.r(8, 5, 16, 5, "g"); c.r(10, 6, 17, 6, "G")            # the house visor, still on
    c.r(11, 15, 13, 15, "r"); c.p(12, 16, "x"); c.p(12, 17, "x"); c.p(10, 16, "x")
    c.r(4, 13, 6, 13, "w"); c.p(3, 14, "w"); c.p(4, 15, "w"); c.p(6, 12, "R")
    if p.hit >= 0:
        x, y = [(17, 6), (20, 11), (18, 16)][p.hit]
        c.line(16, 12, x, y, "w"); c.p(16, 13, "M")
        if p.out: c.fx("e", *[[(20, 3), (21, 5), (22, 7)], [(21, 6), (22, 8), (22, 14), (21, 16)]][p.hit])
        return
    x, y = (18, 12) if p.wind < 1 else (18, [0, 10, 8][p.wind])
    c.line(16, 12, x, y, "w"); c.p(16, 13, "M")
    if p.wind == 0: c.r(x - 1, y - 4, x + 1, y, "w"); c.r(x, y - 3, x, y - 2, "k")
    else: cards(c, x, y)
    if p.wind == 2: c.r(x - 4, y - 4, x - 2, y, "w"); c.p(x - 3, y - 2, "d")


PIPS = {1: [(12, 10)], 2: [(9, 7), (14, 13)], 3: [(9, 7), (12, 10), (14, 13)], 4: [(9, 7), (14, 7), (9, 13), (14, 13)],
        5: [(9, 7), (14, 7), (12, 10), (9, 13), (14, 13)], 6: [(9, 7), (14, 7), (9, 10), (14, 10), (9, 13), (14, 13)]}


def spider(c, p):
    """Dice Spider: the die on its back rolls while it winds up and always lands on six."""
    c.dy = p.bob
    if p.wind >= 0: c.dy = p.wind + 1
    elif p.hit >= 0: c.dy = [-4, -2, 1][p.hit]
    body, c.dy = c.dy, 0
    for side in (-1, 1):
        for i, y in enumerate((9, 12, 15)):
            swing = round(1.6 * math.sin(p.i * math.tau / 6 + (i + (side > 0)) * math.pi)) if p.walk else 0
            kx, ky = 12 + side * (8 + (i == 1)), y - 4 + body // 2 - max(swing, 0)
            fx, fy = 12 + side * (9 + (i == 1)) + swing, min(y + 5, 21) - max(swing, 0)
            if p.out: kx, fx, fy = kx - side, fx - side * 2, min(fy + 2, 21)   # legs push off
            if p.dead: kx, ky, fx, fy = 12 + side * 8, y - 2, 12 + side * 6, y + 3   # curled up
            c.line(12 + side * 4, y + body, kx, ky, "D"); c.line(kx, ky, fx, fy, "D")
    c.dy = body
    c.r(7, 6, 17, 16, "w"); c.r(7, 5, 16, 5, "w"); c.r(8, 17, 16, 17, "W")
    c.line(16, 5, 14, 8, "q"); c.line(14, 8, 16, 11, "q"); c.p(7, 12, "q"); c.p(8, 11, "q"); c.tear((17, 6), (7, 5), (17, 16))  # cracked
    face_up = 1 if p.dead else ([3, 5, 6][p.wind] if p.wind >= 0 else 6)
    awake = not (p.hurt or p.dead or p.wind in (0, 1))
    for x, y in PIPS[face_up]:
        c.r(x, y, x + 1, y + 1, "q")                          # every pip is an eye socket
        if awake and not (p.i == 3 and not p.walk): c.p(x + 1, y + 1, "f")
        if (x + y) % 3 == 0: c.p(x, y + 2, "x"); c.p(x, y + 3, "x")   # weeping
    c.r(9, 16, 15, 17 + (p.up or p.out), "q")
    for x in (9, 11, 13, 15): c.p(x, 16, "e")
    c.p(10, 18, "x")
    if p.hit >= 0:
        k = p.hit * 2
        c.fx("y", (4 - k, 5 - k), (20 + k, 5 - k), (4 - k, 18 + k // 2), (20 + k, 18 + k // 2), (12, 1))


def bouncer(c, p):
    """Bouncer: heaves both fists overhead, then cracks the floor."""
    legs(c, p, 7, 14, 18, "k", "K")
    c.dy = p.bob + (1 if p.wind == 0 else 0) + ([2, 2, 1][p.hit] if p.hit >= 0 else 0)
    if p.walk: c.dx = [1, 0, 0, -1, 0, 0][p.i]                 # swagger
    c.r(4, 10, 19, 17, "K"); c.r(6, 18, 17, 18, "K"); c.r(10, 10, 13, 14, "w")
    c.r(11, 10, 12, 16, "r"); c.p(9, 11, "k"); c.p(14, 11, "k")
    c.r(8, 2, 15, 9, "z"); c.r(8, 1, 14, 2, "Z"); c.r(9, 9, 14, 9, "Z")
    c.r(8, 4, 15, 5, "k"); c.p(9, 4, "m")
    c.r(13, 4, 14, 5, "q"); c.p(8, 6, "Z"); c.p(15, 6, "Z")   # one lens gone, something lit behind it
    if not (p.hurt or p.dead): c.p(14, 5, "f")
    c.r(9, 7, 14, 8 + (p.up or p.out), "q")                   # lips rotted off
    for x in (9, 11, 13): c.p(x, 7, "e"); c.p(x + 1, 8 + (p.up or p.out), "e")
    c.r(12, 1, 12, 3, "q"); c.p(11, 2, "q"); c.p(13, 2, "q")   # stitches
    c.r(13, 11, 13, 13, "x"); c.p(10, 13, "x"); c.p(10, 14, "x"); c.p(6, 13, "x"); c.p(17, 15, "x")
    c.p(7, 5, "e"); c.p(7, 6, "e")                          # earpiece
    c.dy, c.dx = (0 if p.hit >= 0 else c.dy), 0
    sway = p.step
    for x, s in ((2, sway), (19, -sway)):
        if p.wind == 0: c.r(x, 9, x + 2, 12, "K"); c.r(x - 1, 6, x + 3, 9, "z"); c.r(x - 1, 6, x + 3, 6, "y")
        elif p.up:
            t = 2 - p.wind
            c.r(x, 5 + t, x + 2, 11, "K"); c.r(x - 1, 1 + t, x + 3, 4 + t, "z"); c.r(x - 1, 1 + t, x + 3, 1 + t, "y")
        elif p.hit >= 0: c.r(x, 11, x + 2, 16, "K"); c.r(x - 1, 17, x + 3, 20, "z"); c.r(x - 1, 20, x + 3, 20, "y"); c.r(x, 19, x + 2, 19, "x")
        else: c.r(x, 10, x + 2, 15 + s, "K"); c.r(x, 16 + s, x + 2, 18 + s, "z"); c.r(x, 18 + s, x + 2, 18 + s, "y"); c.p(x + 1, 17 + s, "x"); c.p(x + 1, 19 + s, "x")
    if p.wind == 2: c.fx("y", (2, -1), (21, -1), (0, 0), (23, 0))
    if p.hit >= 0:                                          # dust kicked up by the slam
        k = p.hit
        c.fx("W", (5 + k, 21 - k), (18 - k, 21 - k), (0, 19 - 2 * k), (23, 19 - 2 * k), (7 + k, 22), (16 - k, 22))
        c.fx("k", *[(x, 22) for x in range(9 - 2 * k, 15 + 2 * k)])


SKULL = ["qq.q", "qq.q", "..q.", "....", "q.q."]
CROSS = ["k..k", "k..k", ".kk.", "k..k", "k..k"]


def boss(c, p):
    """Pitboss Jenkins: pulls his own lever, spins, and always lands on three skulls."""
    for x, s in ((14, p.step), (28, -p.step)):
        lift = 2 if s < 0 else 0
        c.r(x, 36, x + 5, 42 - lift, "k"); c.r(x - 1, 43 - lift, x + 7, 45 - lift, "N")
    c.dy = p.bob + ([1, 2, 2][p.wind] if p.wind >= 0 else 0)
    if p.walk: c.dx = [1, 1, 0, -1, -1, 0][p.i]                # lumbers side to side
    c.r(9, 18, 38, 36, "w"); c.r(7, 20, 40, 27, "w"); c.r(9, 34, 38, 37, "W")
    c.r(12, 18, 14, 37, "R"); c.r(33, 18, 35, 37, "R")       # braces
    c.r(15, 22, 32, 35, "e" if p.hit == 0 else "y"); c.r(16, 23, 31, 34, "Y"); c.r(17, 25, 30, 31, "k")
    for i, x in enumerate((17, 22, 27)):                      # reels
        c.r(x, 25, x + 3, 31, "y" if p.hit in (0, 2) else "e")
        if p.wind > 0 and i >= p.wind - 1:                    # spinning, stopping left to right
            for y in range(25 + (p.wind + i) % 2, 32, 2): c.r(x, y, x + 3, y, "m")
        else:
            c.art(x, 26, CROSS if p.dead else SKULL)
    c.r(19, 33, 28, 33, "k"); c.r(21, 33, 26, 33, "y")
    c.art(20, 17, ["r......r", "rrr..rrr", "rrrrrrrr", "rrr..rrr", "r......r"])
    for x, y, n in ((18, 18, 3), (24, 19, 2), (29, 18, 4), (11, 26, 6), (37, 23, 5), (10, 33, 3), (30, 36, 1)): c.r(x, y, x, y + n, "x")
    c.r(36, 21, 38, 22, "x"); c.r(10, 24, 11, 25, "x"); c.line(8, 22, 11, 20, "q"); c.p(9, 20, "q"); c.p(10, 22, "q")   # soaked and stitched
    c.dy += 1 if p.i == 2 and not p.walk and p.wind < 0 and p.hit < 0 else 0
    c.r(14, 5, 33, 17, "d"); c.r(16, 3, 31, 4, "d"); c.r(15, 15, 32, 17, "D")
    for x, d in ((13, -1), (34, 1)):                          # horns
        c.r(x + d, 3, x + d + 1, 7, "w"); c.r(x + 2 * d, 1, x + 2 * d + 1, 3, "W")
    c.r(17, 3, 30, 4, "k"); c.r(20, 2, 27, 2, "k")            # slicked hair
    c.r(17, 7, 21, 10, "q"); c.r(26, 7, 30, 10, "q")          # caved-in sockets
    if not (p.hurt or p.dead):
        big = p.wind >= 0 or p.hit >= 0
        c.r(19, 9, 20, 9 + big, "f"); c.r(27, 9, 28, 9 + big, "f")
    c.line(15, 5, 21, 7, "D"); c.line(32, 5, 26, 7, "D"); c.r(23, 9, 24, 11, "D"); c.p(23, 11, "q"); c.p(24, 11, "q")
    c.line(30, 4, 32, 11, "q"); c.p(30, 8, "q"); c.p(33, 8, "q")   # split skull
    roar = 3 if p.out else (2 if p.up or p.hurt else 0)
    c.r(16, 12, 31, 15 + roar, "q")                           # a mouth too wide for the face
    for k, x in enumerate(range(16, 32, 2)):
        c.r(x, 12, x, 13 + k % 2, "e"); c.p(x + 1, 15 + roar, "e"); c.p(x + 1, 14 + roar, "W")
    c.r(19, 16 + roar, 19, 18 + roar, "x"); c.r(27, 16 + roar, 27, 17 + roar, "x")
    if not p.out: c.r(30, 14, 34, 14, "n"); c.p(35, 14, "o")  # cigar
    c.dy, c.dx = p.bob, 0
    if p.wind >= 0:
        y = [18, 10, 6][p.wind]
        c.r(3, y + 6, 7, 26, "w"); c.r(1, y, 8, y + 6, "d")
    elif p.out:
        c.r(1, 24, 6, 30, "w"); c.r(0, 31, 7, 37, "d")
    else:
        s = p.step
        c.r(3, 20, 7, 28 + s, "w"); c.r(2, 29 + s, 8, 34 + s, "d")
    ly = [17, 24, 29][p.wind] if p.wind >= 0 else ([22, 16, 13][p.hit] if p.hit >= 0 else 13)
    c.r(40, 20, 43, 28, "w"); c.line(42, 30, 43, ly, "m"); c.r(39, 29, 45, 34, "d")
    c.r(41, ly - 3, 44, ly, "r")                              # the lever he keeps pulling
    if p.hit >= 0:                                          # jackpot
        k = p.hit * 3
        for x, y in ((20 - k, 37 + k // 2), (27 + k, 37 + k // 2), (23, 39 + k // 2), (14 - k, 33 - k // 3), (33 + k, 33 - k // 3)):
            c.fx("y", (x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)); c.fx("Y", (x + 1, y + 1))
    elif p.dead:
        for x, y in ((8, 45), (15, 44), (22, 45), (30, 44), (38, 45))[:p.i + 2]: c.fx("y", (x, y), (x + 1, y)); c.fx("Y", (x, y + 1), (x + 1, y + 1))
    elif p.wind < 0 and not p.walk:                           # cigar smoke
        c.fx("W", (36, 12 - p.i), (37 + p.i % 2, 10 - p.i)); c.fx("M", (36 + p.i % 2, 8 - p.i))


SHEETS = {f.__name__: (f, 48 if f is boss else 24) for f in
          (luciano, valerie, buster, silas, roxanne, bat, dealer, spider, bouncer, boss)}


# Death: how far each frame tips over, then crumbles. The ghost just fades from the hem of the world.
TURNS = {"spider": (30, 100, 180, 180), "dealer": (0, 0, 0, 0)}
CRUMBLE = {"dealer": (0, 1, 2, 3)}


def sheet(name):
    fn, n = SHEETS[name]
    out = Image.new("RGBA", (n * 6, n * len(ANIMS)))
    for row, (anim, count) in enumerate(ANIMS.items()):
        for i in range(count):
            c, p = Canvas(n), Pose(anim, i)
            fn(c, p)
            turn = TURNS.get(name, (15, 50, 90, 90))[i] if p.dead else 0
            gone = CRUMBLE.get(name, (0, 0, 0, 1))[i] if p.dead else 0
            out.paste(c.image(p.dead, p.hurt, turn, gone), (i * n, row * n))
    return out


if __name__ == "__main__":
    names = ["bat", "spider", "boss"] if "--all" in sys.argv else sys.argv[1:]  # the others have been redrawn: see tools/figures
    if not names or any(n not in SHEETS and n != "revolver" for n in names):
        sys.exit(__doc__ + "\nSheets: " + ", ".join(SHEETS) + ", revolver")
    OUT.mkdir(parents=True, exist_ok=True)
    for n in names:
        (revolver() if n == "revolver" else sheet(n)).save(OUT / f"{n}.png")
    print("drew", ", ".join(names))
