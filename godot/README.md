# Grave Bets (Godot 4.8)

Open this folder in Godot (`project.godot`) and press F5.

| Action | Input |
|---|---|
| Move / aim | WASD / mouse |
| Attack / second attack (Luciano: revolver / Derringer) | Left / right click |
| Dash, reload | Space, R |
| Special (Luciano: Russian Roulette), or use what you stand next to | E |
| Inspect a mid-fight wager | F |
| Map, pause | Tab, Esc |

## Where things are

| File | What it holds |
|---|---|
| `data.gd` | All content and balance numbers: enemies, attacks, wagers, relics, rooms, shop |
| `run_state.gd` | Rules of a run: seeded RNG, map, pot, ammo, wagers, Luck, streak, score |
| `save.gd` | The save file and one-time settlement |
| `game.gd` | Stages and rooms, waves, the pot choice, shop, chests, pickups |
| `player.gd`, `enemy.gd`, `bullets.gd` | Combat. `player.gd` moves everyone and holds Luciano's guns |
| `hero.gd` | Weapons of Valerie, Buster, Silas and Roxanne. Their numbers are in `Data.HEROES` |
| `ui.gd` | HUD, climb, route map, menus |

## Sprites

Each character and enemy has a sheet in `art/sprites/`: a 6 x 6 grid of square frames, facing right.
One animation per row: idle (4 frames), walk (6), windup (3), attack (3), hurt (1), death (4). Frames are 24 px, or
48 px for the boss. The windup row is stretched over the attack's warning time, and enemies spawn by playing their
death row backwards. Row lengths and speeds are in `Data.ANIMS`.
Paint over a PNG in any pixel editor and the game picks it up. The players' sheets there are
old and unused: see `art/luciano/` and `art/heroes/`.

`python tools/make_sprites.py bat` redraws a sheet from code and **overwrites hand edits** to it.

## The House: rooms, maps and HUD

Everything is drawn on one 480 x 270 grid and shown at whole multiples of it.

- `art/house/` holds the approved room, map and HUD pieces. `python tools/export_house.py` redraws them from
  `docs/sketches/src` and **overwrites hand edits**. `tools/luciano.pxo` is his old sheet.
- `art/luciano/` is Luciano in play. He is drawn in layers so his gun arm turns with the cursor and stays under the scarf:
  body, arm (one picture every 5 degrees), then head. Poses are in `tools/figures/luciano.py`.
- `art/enemies/` holds the redrawn Ghost Dealer and Bouncer, used instead of their sheets in `art/sprites/`.
- `art/heroes/` holds the other four players, one sheet each, and Valerie's cards.
  `python tools/figures/export.py` redraws all of these and **overwrites hand edits**.
- `Data.STAGES` holds the layouts: rooms, halls, carpets, furniture and lights. `Data.FLOORS` gives each ledge its colour,
  lamp and rows of furniture. `game.gd` builds a stage from the two.
- `shaders/palette.gdshader` snaps the finished picture to `Data.PAL`. `shaders/grim.gdshader` bleeds the edges at low
  health and on a hit. `shaders/rot.gdshader` rots corpses away.

## The pot, and what feeds it

Winning a room feeds the pot. Then stand in a circle: take it, or let it ride (it doubles, and the next room has a twist
from `Data.TWISTS`). Fall with a pot and you lose it, but get up at 35% health. Fall without one and the run ends.
Danger stages start with 40 in the pot and a twist on; bosses start with 60. Numbers are in `Data.POT`.

- **Rides are bets:** a won ride adds to your streak and a lost one halves it. All In appears at streak 5.
  Bounty (Elites) and Double Down (the boss) are the other two wagers.
- **Drinks** last three won fights, one at a time. **Markers** block one hit each; you can hold two.
  Both come from the shop, the fountain and drops (markers only from Elites).
- **The Fountain of Misfortune** sits in the hidden room, once a stage. Trade your lost bets for Luck, or toss in Chips for
  one of the results in `Data.FOUNTAIN`.

## Your call: how much should losing hurt?

`streak_after_loss()` in `run_state.gd` decides how greedy players get. It currently costs 1 at low stakes, half at
medium, and everything at High Roller and All In. A gentler curve keeps people betting; a harsher one makes a long
streak worth protecting. If you change it, update the failure text in `GameUI.wager()` in `ui.gd` to match.

## Checks

```powershell
godot --headless --path godot --script tests/rules.gd
godot --headless --path godot --script tests/play.gd --fixed-fps 60 -- seed=a god
```

The first checks the rules. The second is a bot that plays the real game; drop `god` to let it die, add `cash` to
make it leave at the first cage, or `from=6` to start at the last column before the boss. After adding files, run
`godot --headless --path godot --import` once.
