# Grave Bets (Godot 4.8)

Open this folder in Godot (`project.godot`) and press F5.

| Action | Input |
|---|---|
| Move / aim | WASD / mouse |
| Revolver / Derringer | Left / right click |
| Dash, reload | Space, R |
| Russian Roulette, or use what you stand next to | E |
| Inspect a mid-fight wager | F |
| Map, pause | Tab, Esc |

## Where things are

| File | What it holds |
|---|---|
| `data.gd` | All content and balance numbers: enemies, attacks, wagers, relics, rooms, shop |
| `run_state.gd` | Rules of a run: seeded RNG, map, ammo, wagers, Luck, streak, score |
| `save.gd` | The save file and one-time settlement |
| `game.gd` | Rooms, waves, shop, chest, pickups |
| `player.gd`, `enemy.gd`, `bullets.gd` | Combat |
| `ui.gd` | HUD, map, menus |

## Sprites

Each character and enemy has a sheet in `art/sprites/`: a 6 x 6 grid of square frames, facing right.
One animation per row: idle (4 frames), walk (6), windup (3), attack (3), hurt (1), death (4). Frames are 24 px, or
48 px for the boss. The windup row is stretched over the attack's warning time, and enemies spawn by playing their
death row backwards. Row lengths and speeds are in `Data.ANIMS`.
Paint over a PNG in any pixel editor and the game picks it up. `valerie`, `buster`, `silas` and `roxanne` are
drawn but not playable yet.

`python tools/make_sprites.py bat` redraws a sheet from code and **overwrites hand edits** to it.

## Mood

- `shaders/grim.gdshader`: full-screen grade under the HUD. Drains colour except blood and warnings; darkens and pulses at low health.
- `shaders/fog.gdshader`: drifting grave mist. `shaders/rot.gdshader`: corpses rot away.

Tune them live in the Inspector: `Mood/Grim` and `Fog` in `main.tscn`. `drain`, `vignette`, `grain` and `density` do most of the work.
`Data.FIGURE` sets how far characters stand out from the dark.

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
make it leave at the first cage, or `from=18` to start near the boss. After adding files, run
`godot --headless --path godot --import` once.
