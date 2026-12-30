"""Exports the approved room and HUD pieces from docs/sketches/src, at native size, as separate transparent PNGs.

    python tools/export_house.py [folder]        default: art/house. Overwrites hand edits.

It only calls the sketch's own drawing functions and never writes into docs/sketches. Monster and boss art is left out
on purpose: it is not approved yet. The piece marked "new" is not in the sketches.
"""
import math, os, random, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else HERE / "art" / "house"
SRC = HERE.parent / "docs" / "sketches" / "src"
sys.dont_write_bytecode = True
sys.path.insert(0, str(SRC))
os.chdir(SRC)  # the sketch code loads fonts and players by relative path

import numpy as np
from PIL import Image, ImageDraw
import room, hud, sprites
from art import INK, P, Sp

OUT.mkdir(parents=True, exist_ok=True)
RAMPS = "RGNB"  # wall panel and carpet colour of a floor: the ledge colours in the climb sketch
CARPETS = [(10, 4), (16, 5), (7, 4), (12, 8), (8, 4), (12, 4), (7, 3), (20, 5), (14, 10)]


def save(name, im):
    im.convert("RGBA").save(OUT / f"{name}.png")


def sheet(name, frames, w, h, cols=None, foot=False):
    """Equal cells, left to right. `foot` stands the frames on the bottom edge."""
    cols = cols or len(frames)
    im = Image.new("RGBA", (w * cols, h * math.ceil(len(frames) / cols)))
    for i, f in enumerate(frames):
        im.paste(f, (i % cols * w, i // cols * h + (h - f.height if foot else 0)))
    save(name, im)


# --- HUD ---

def cartridge(on=True):
    s = Sp(5, 10)
    s.rc(0, 0, 5, 10, INK)
    s.rc(1, 1, 3, 8, "G3" if on else "I2")
    if on:
        s.rc(1, 1, 3, 1, "F3"); s.px("G1", (3, 8))
    return s.out(False)


def pip(on):
    s = Sp(6, 6); s.box(1, 1, 4, 4, "G" if on else "I", b=.25 if on else -.3); return s.out()


def cap(ramp):
    s = Sp(11, 11)
    s.ell(5, 5, 4.4, 4.4, "G", edge=False, b=.12)
    s.ell(5, 5, 2.9, 2.9, ramp, edge=False, b=.12 if ramp != "I" else -.12)
    s.px(INK, (5, 5)); return s.out(False)


def frame(hot):
    im = Image.new("RGBA", (24, 24)); hud.frame(im, 0, 0, 24, 24, hot); return im


sheet("hud", [hud.heart(0), hud.heart(1), hud.heart(2), hud.chip(), hud.soul(), hud.marker(), hud.bottle(),
    pip(False), pip(True), cartridge(False), cartridge()], 16, 16)
sheet("caps", [cap(r) for r in "NRIF"], 11, 11)
save("cylinder", hud.cylinder("......"))
save("sel", hud.sel())
sheet("stage_chips", [hud.stagechip(k, d) for d in (False, True) for k in "NEDTS?"], 37, 37, 6)
sheet("frames", [frame("G2"), frame("G4")], 24, 24)

# --- Things in rooms ---

sheet("slots", [room.slot(bool(i // 2), i % 2) for i in range(4)], 22, 34)
sheet("chips", [room.chips(n, s) for s in range(4) for n in range(1, 11)], 12, 36, 10, foot=True)
for n, f in dict(pillar=room.pillar, candle=room.candle, sconce=room.sconce, table=room.table, wheel=room.wheel,
        fountain=room.fountain, chest=room.chest, cage=room.cage, gate=room.gate).items():
    save(n, f())
save("candle2", room.candle(2))
save("pot_table", room.table(70, 34))
save("souls", room.souls(90, 22, 2))
save("ring_take", room.ring(74, 38, "G4"))
save("ring_ride", room.ring(74, 38, "R4"))
sheet("balls", [room.ball("F"), room.ball("V")], 12, 12)
save("muzzle", room.muzzle())


def slug(c):
    s = Sp(15, 7); s.cap(4, 3, 10, 3, 2, 2, [P[c[0]][int(c[1])]]); s.rc(6, 2, 5, 2, "F4"); return s.out()


sheet("slugs", [slug(c) for c in ("N3", "R4", "I5", "F2", "T2")], 15, 7)


def bars():
    """New: shuts a doorway during a fight. The cage's bars and rails, one tile wide."""
    s = Sp(16, 28)
    s.rc(0, 2, 16, 3, "G2"); s.rc(0, 2, 16, 1, "G4"); s.rc(0, 23, 16, 4, "G1"); s.rc(0, 23, 16, 1, "G4")
    for x in (2, 7, 12):
        s.rc(x - 1, 0, 3, 27, INK); s.rc(x, 0, 2, 27, "G2"); s.rc(x, 0, 1, 27, "G3"); s.px("G4", (x, 1), (x, 6))
    return s.out(False)


save("bars", bars())

# --- Room tiles, taken from rooms the sketch code builds ---

def build(ramp):
    real = P["R"]; P["R"] = P[ramp]
    w = room.World(48, 40); w.rect(1, 3, 46, 34); w.build(); P["R"] = real
    return np.asarray(w.im)


def tile(a, x, y): return Image.fromarray(a[y * 16:y * 16 + 16, x * 16:x * 16 + 16])


def cracked(im): return int((np.asarray(im) == np.array(INK)).all(2).any())


a = build("R")
groups = [([], []) for _ in range(8)]  # floor: dark slab?, left edge?, top edge?
for y in range(4, 37):
    for x in range(1, 47):
        dark = ((x + y // 2 * 3) // 2 * 7 + y // 2 * 13) % 5 == 0
        k = dark * 4 + ((x + y // 2) % 2 == 0) * 2 + (y % 2 == 0)
        t = tile(a, x, y); groups[k][cracked(t)].append(t)
rows = [plain[:5] + cracks[:1] for plain, cracks in groups]
tops = [tile(a, x, 37) for x in range(1, 47)]
tops = list({t.tobytes(): t for t in tops}.values())
rows.append(tops[:5] + [tile(a, 5, 1)])
for r in RAMPS:
    b = build(r); faces = [tile(b, x, 2) for x in range(1, 47)]
    rows.append([t for t in faces if not cracked(t)][:1] * 5 + [t for t in faces if cracked(t)][:1])
shade = np.zeros((16, 16, 4), np.uint8); shade[:5, :, 3] = 115  # contact shadow under a wall face: 0.55 of the floor
rows.append([Image.fromarray(shade, "RGBA")] + [Image.new("RGBA", (16, 16))] * 5)
assert all(len(r) == 6 for r in rows), [len(r) for r in rows]
sheet("tiles", [t.convert("RGBA") for r in rows for t in r], 16, 16, 6)

for r in RAMPS:
    for w, h in CARPETS:
        k = room.World(w, h); k.carpet(0, 0, w, h, r); save(f"carpet_{r}_{w}x{h}", k.im)

# --- Maps ---

def route():
    """The ledge only. Stages, links, names and people are drawn by the game."""
    W, H, I = hud.RW, hud.RH, P["I"]; im = Image.new("RGB", (W, H), I[1]); d = ImageDraw.Draw(im); R = random.Random(8)
    for y in range(0, H, 16):
        for x in range(-16, W, 32):
            X = x + (y // 16 % 2) * 16
            d.rectangle((X, y, X + 31, y + 15), fill=R.choice((I[1], I[1], I[0]))); d.line((X, y, X + 31, y), fill=I[2])
            d.line((X, y, X, y + 15), fill=INK); d.line((X, y + 15, X + 31, y + 15), fill=INK)
    q = room.souls(W, 26, 11); im.paste(q, (0, 0), q); g = room.gate(); im.paste(g, (-22, 58), g)
    return im


def dark():
    """The far end is swallowed by the dark: one strip, drawn over the map."""
    W, H = hud.RW, hud.RH; yy, xx = np.mgrid[0:H, 0:W]
    by = np.tile(np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16., (H // 4 + 1, W // 4 + 1))[:H, :W]
    k = np.floor(np.clip(1 - (xx - 380) / 360, .3, 1) * 7 + by * .8) / 7
    o = np.zeros((H, W, 4), np.uint8); o[..., 3] = np.clip((1 - k) * 255, 0, 255); return Image.fromarray(o, "RGBA")


def climb():
    """The mountain without its words or Luciano; the game adds both."""
    keep = hud.text, hud.luciano
    hud.text = lambda *a, **k: 0; hud.luciano = lambda *a: Image.new("RGBA", (1, 1))
    im = hud.climb(); hud.text, hud.luciano = keep; return im


save("route", route()); save("route_dark", dark()); save("climb", climb())

# --- Luciano, from his approved poses: 6 x 6 cells of 36 px, rows as in Data.ANIMS ---

idle, run, dash = (sprites.luciano(p) for p in ("idle", "run", "dash"))


def shift(im, dy, below=36):
    """Moves the rows above `below` by dy whole pixels; the rest stays planted."""
    o = im.copy(); top = im.crop((0, 0, 36, below)); o.paste((0, 0, 0, 0), (0, 0, 36, below + min(dy, 0)))
    o.paste(top, (0, dy), top); return o


sag = shift(idle, 1, 27)
sheet("luciano", [idle, idle, sag, sag, idle, idle, run, shift(run, -1), idle, run, shift(run, -1), idle,
    dash, dash, dash, dash, dash, dash, idle, idle, idle, idle, idle, idle, sag, sag, sag, sag, sag, sag,
    sag, dash, dash, dash, dash, dash], 36, 36, 6)
s = sprites.revolver(); save("revolver", s.crop((16, 16, 34, 26)))
print(len(list(OUT.glob("*.png"))), "pieces in", OUT)
