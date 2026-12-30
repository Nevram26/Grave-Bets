"""Draws everyone who has been redrawn: python tools/figures/export.py

Overwrites art/luciano, art/enemies and art/heroes, so change <name>.py here instead. In art/luciano:

body.png  everything behind his gun arm; death is whole here, gun and all
arm.png   the gun arm every 5 degrees, straight up to straight down; second row is the raised gun, nearer than his hat
head.png  scarf, head and hat, over the arm; same cells as body.png
puff.png  muzzle flash, then smoke, centred on the end of the barrel
"""
import math, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
OUT = HERE.parent.parent / "art" / "luciano"
sys.dont_write_bytecode = True
sys.path[:0] = [str(HERE), str(HERE.parents[2] / "docs" / "sketches" / "src")]
from PIL import Image
import luciano as L
import bouncer, dealer, valerie, buster, silas, roxanne, upcoming
from kit import Canvas, Frame, R

COLS, ARM, PUFF, STEP = 10, 56, 28, 5
OUT.mkdir(parents=True, exist_ok=True)
A = L.anims(); del A["aim"]  # the game aims the arm itself
body, head, shoulder, rows, whole = [], [], [], [], []
for name, (ps, ms, loop) in A.items():
    rows.append(f'\t"{name}": [{len(body)}, {len(ps)}, {sum(ms) / 1000}, {str(loop).lower()}],')
    for p in ps:
        p = {**p, "flash": 0, "smoke": 0}
        parts = []; L.draw(p, parts); full = L.draw(p)
        im = Image.new("RGBA", full.size)
        for q in parts: im.alpha_composite(q)
        assert im.tobytes() == full.tobytes(), f"{name}: the layers do not add up to the approved picture"
        x0, y0, x1, y1 = full.getbbox(); assert x0 and y0 and x1 < L.W and y1 < L.H, f"{name} touches the edge"
        dead = name == "death"
        body.append(full if dead else parts[0]); head.append(Image.new("RGBA", full.size) if dead else parts[2]); whole.append(full)
        s = Frame((L.GX + p["hip"][0], L.GY - p["hip"][1]), p["lean"])(5.4, 10.4)
        shoulder.append(f"Vector2({round(s[0]) - L.GX}, {round(s[1]) - L.GY})")

def sheet(name, cells, cols, out=OUT):
    w, h = cells[0].size; im = Image.new("RGBA", (w * cols, h * -(-len(cells) // cols)))
    for i, c in enumerate(cells): im.paste(c, (i % cols * w, i // cols * h))
    im.save(out / f"{name}.png")

sheet("body", body, COLS); sheet("head", head, COLS)
under, over = [], []
for a in range(-90, 91, STEP):
    c = Canvas(ARM, ARM); h = L.gun_arm(c, (ARM / 2, ARM / 2), L.reach(a), a); under.append(c.image())
    c = Canvas(ARM, ARM); L.raised(c, h, a); over.append(c.image())
sheet("arm", under + over, len(under))

m = PUFF / 2; c = Canvas(PUFF, PUFF)
star = [(m + math.cos(i * math.tau / 16) * (5.6 if i % 4 == 0 else 4 if i % 2 == 0 else 2.4), m + math.sin(i * math.tau / 16) * (4.8 if i % 4 == 0 else 3.6 if i % 2 == 0 else 2)) for i in range(16)]
c.group(lambda: (c.poly(star, R("F1"), smooth=False), c.oval((m, m), 2.8, 2.4, R("F3")), c.oval((m, m), 1.5, 1.4, R("F4"))), ink=None)
puffs = [c.image()]
for x, y, r in ((1, 4, 1.9), (2, 7, 1.5), (4, 10, 1)):  # clear of the barrel, or it reads as part of the gun
    c = Canvas(PUFF, PUFF); c.group(lambda: c.oval((m + x, m - y), r, r, R("I45")), ink=None); puffs.append(c.image())
sheet("puff", puffs, 4)
L.draw({**A["idle"][0][0], "hr": L.reach(75), "ga": 75}).crop((20, 14, 68, 58)).save(OUT / "portrait.png")  # gun lowered, for the climb and the route map

(OUT / "frames.gd").write_text(f"""extends Object
## Written by tools/figures/export.py; do not edit.

const COLS := {COLS}
const ROWS := {-(-len(body) // COLS)}
const ORIGIN := Vector2({L.GX}, {L.GY})  # the ground between his feet, inside a cell
const AIMS := {len(under)}  # arm pictures, from straight up to straight down
const ANIMS := {{  # name -> [first frame, frames, seconds, loops]
{chr(10).join(rows)}
}}
const SHOULDER: Array[Vector2] = [{", ".join(shoulder)}]  # from ORIGIN, facing right
""", newline="\n")
print("luciano", len(body), "frames,", len(under), "aims")

# --- Enemies: one sheet each. The attack is cut where it lands: before that is the warning. ---
FOES = OUT.parent / "enemies"
FOES.mkdir(exist_ok=True)
entries = []
for name, m, lands in (("dealer", dealer, 5), ("bouncer", bouncer, 9)):
    A = {("walk" if k == "move" else k): (v[0], list(v[1])) for k, v in m.anims().items()}
    ps, ms = A.pop("attack")
    A["windup"], A["attack"] = (ps[:lands], ms[:lands]), (ps[lands:], ms[lands:])
    A["death"][1][-1] = 80  # the corpse is left lying by game.gd
    if name == "bouncer": A["walk"] = (A["walk"][0], [60] * 12)  # feet keep up with the ground
    cells, lines = [], []
    for k, (ps, ms) in A.items():
        lines.append(f'\t\t"{k}": [{len(cells)}, {ms}],')
        for p in ps:
            if "fly" in p: p = {**p, "fly": 0}  # the real cards are bullets
            im = m.draw(p); x0, y0, x1, y1 = im.getbbox(); assert x0 and y0 and x1 < m.W and y1 < m.H, f"{name} {k} touches the edge"
            cells.append(im)
    sheet(name, cells, COLS, FOES)
    tall = m.GY - m.draw(m.BASE).getbbox()[1]
    entries.append(f'\t"{name}": {{"size": Vector2({m.W}, {m.H}), "origin": Vector2({m.GX}, {m.GY}), "rows": {-(-len(cells) // COLS)}, "tall": {tall}, "anims": {{\n' + "\n".join(lines) + "\n\t}},")
    print(name, len(cells), "frames, tall", tall)
cards = []  # the Dealer's shots: one card, spinning
for i in range(8):
    c = Canvas(16, 16); dealer.card(c, (7.5, 7.5), i * 22.5); cards.append(c.image())
sheet("card", cards, 8, FOES)
(FOES / "frames.gd").write_text(f"""extends Object
## Written by tools/figures/export.py; do not edit.

const COLS := {COLS}
## origin: the ground between the feet, inside a cell. tall: ground to hat. anims: name -> [first frame, milliseconds of each frame]
const ALL := {{
{chr(10).join(entries)}
}}
""", newline="\n")

# --- The other four players: one sheet each, as for the enemies. What they throw is left out, since those are bullets. ---
HEROES = OUT.parent / "heroes"
HEROES.mkdir(exist_ok=True)
entries = []
for name, m in (("valerie", valerie), ("buster", buster), ("silas", silas), ("roxanne", roxanne)):
    cells, lines = [], []
    def add(k, ps, ms):
        lines.append(f'\t\t"{k}": [{len(cells)}, {ms}],')
        for p in ps:
            im = m.draw({**p, **{q: 0 for q in ("fly", "jfly") if q in p}}); x0, y0, x1, y1 = im.getbbox(); assert x0 and y0 and x1 < m.W and y1 < m.H, f"{name} {k} touches the edge"
            cells.append(im)
    for k, (ps, ms, loop) in m.anims().items():
        add(k, ps, list(ms))
        if name == "buster" and k == "attack":  # the reels on his fist show what he really rolled
            for face in ("cherry", "gem", "seven", "bust"): buster.spin(ps, 2, 7, (face,) * 3); add(face, ps, list(ms))
    sheet(name, cells, COLS, HEROES)
    im = m.draw(m.anims()["idle"][0][0]); x0, y0, x1, y1 = im.getbbox()
    im.crop((m.GX - 24, y0 - 1, m.GX + 24, m.GY + 2)).save(HEROES / f"{name}_portrait.png")
    entries.append(f'\t"{name}": {{"size": Vector2({m.W}, {m.H}), "origin": Vector2({m.GX}, {m.GY}), "rows": {-(-len(cells) // COLS)}, "tall": {m.GY - y0}, "anims": {{\n' + "\n".join(lines) + "\n\t}},")
    print(name, len(cells), "frames, tall", m.GY - y0)
cards = []  # Val's: a row per suit, then the Joker, each through half a turn
for suit in range(5):
    for i in range(8):
        c = Canvas(18, 18); valerie.card(c, (8.5, 8.5), i * 22.5, suit=suit); cards.append(c.image())
sheet("card", cards, 8, HEROES)
sheet("next", upcoming.cells(), 16, HEROES)
(HEROES / "frames.gd").write_text(f"""extends Object
## Written by tools/figures/export.py; do not edit.

const COLS := {COLS}
## The same layout as art/enemies/frames.gd.
const ALL := {{
{chr(10).join(entries)}
}}
""", newline="\n")
