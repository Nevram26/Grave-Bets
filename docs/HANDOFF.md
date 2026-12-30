# Handoff: Grave Bets, 2026-12-30

Written by the previous Claude session for the next one. Marven continues here.

## Do these first

Marven played the game and sent this, word for word:

> the placement of the weapons are weird and in a certain angle it just not visible its behind the player model. also another thing is i like the grim look but considering that on the docs i think i included themes per world or stage and i think it does not fit it.

Neither has been started.

### 1. The gun

Screenshot: `C:\Users\Ven\Pictures\Screenshots\Screenshot 2026-12-30 184907.png`. The gun floats beside Luciano's shin, not in his hand.

The code is the end of `_animate()` in `godot/player.gd` (about line 160):

```gdscript
gun.position = aim * 8.0 + Vector2(0, 1)
gun.rotation = aim.angle()
gun.flip_v = aim.x < 0.0
gun.z_index = -1 if aim.y < -0.3 else 1
```

What I found:
- **Too low.** It orbits the player's origin, but `Body` is drawn 4 px higher (`player.tscn`) and his hands are higher still.
- **Hidden when aiming up.** `z_index` is -1 whenever `aim.y < -0.3`, and an 8 px reach does not clear his body and hat, so he covers it.
- **Points slightly wrong.** `art/icons/pistol.png` (64x64, drawn at scale 0.17) is itself drawn tilted up by roughly 27 degrees, and nothing corrects for that.
- **Wrong gun.** It is a modern automatic. Luciano carries a six-shot roulette revolver (`docs/App Spec/STORY.md`). It is also a scaled-down icon, so its pixels don't match the 24 px sprites.
- `muzzle()` spawns bullets at `global_position + aim * 7.0`. If the gun moves, bullets should still leave the barrel. Don't let the muzzle end up inside a wall: `bullets.gd` kills bullets that start in a solid tile.
- Recoil is `gun.offset.x -= 14.0` in `_fire_chamber()`, in unscaled texture pixels. Rescale it if the art changes.
- His sheet already has windup and attack rows with a raised or extended arm. The player never uses them.

Check it at every aim angle, not just left and right.

### 2. A look for each floor

Marven likes the grim look, but one grim look for everything does not fit the themes they gave each stage. Those themes are real: they are in the old browser code, `FLOORS` and `THEME_PALETTES` in `src/data.js`, with small effects in `drawThemeEffects()` in `src/render.js`. They never made it into the App Spec.

| Floor | Name | Theme | Background | Border | Accent | Boss |
|---|---|---|---|---|---|---|
| 1 | The Slots | Industrial | `#1a1a2e` | `#8b5cf6` | `#7c3aed` | Pitboss Jenkins |
| 2 | The Parlour (was The Lounge) | Neon | `#0a0a2e` | `#ff1493` | `#a855f7` | The Card-Shark Sisters |
| 3 | The Vaults | Polished Gold | `#0d0d00` | `#ffd700` | `#b8860b` | The Centurion |
| 4 | The VIP Suite | Decaying Green | `#0a1208` | `#4a6741` | `#5c4033` | Madam Aurelia |
| 5 | The Penthouse | Stark White | `#f0f0f0` | `#00ffff` | `#00bfff` | Midas Vance |

How things stand in Godot:
- There are no per-floor looks. Every floor has the same red floor, grey brick, fog and candles. Even floor 1 does not match its Industrial purple.
- `run.depth` is the floor, starting at 0. It keeps rising past 4, because beating Jenkins lets you go on to a harder copy of floor 1.
- The mood comes from `Ambient` (CanvasModulate), `Fog` and `Mood/Grim` in `main.tscn`, candle light in `_candle()` in `game.gd`, and the tiles picked in `build_room()`.
- `shaders/grim.gdshader` is why themes would not show: `drain` removes half of all colour except strong red, and `shadow_tint` pushes everything green-brown. `drain`, `vignette`, `shadow_tint`, `light_tint` and the fog's `tint` and `density` are already uniforms, so a per-floor palette can be data.
- Red attack warnings must stay easy to see on every floor, neon pink and stark white included. Two earlier versions got this wrong: one was too dark, one lit the floor red and hid the warnings.
- The themes belong in the design spec too (section 6.1 has the floor table, section 18 the art direction). GitHub issue #28 covers this work.

Not settled: whether the sprites should change per floor as well, or only the rooms and lighting. Marven said only what is quoted above.

## Where the project is

- Godot 4.8 game in `godot/`; the browser version in `src/` is reference only. Everything is pushed to `main` (last commit `b83f752`) except this file. `.playwright-mcp/` is old browser logs, never committed.
- Playable: Luciano, four enemies, Pitboss Jenkins, wagers, 7 relics, shop, chest, cash-out, saves, House dialogue. The design spec opens with a table of what is built and what is missing.
- Start with `docs/App Spec/README_CODEX_HANDOFF.md` (index), then `GRAVE_BETS_GAME_DESIGN.md`, `STORY.md` and `godot/README.md`.
- 13 GitHub issues are open and up to date.

| File in `godot/` | What it holds |
|---|---|
| `data.gd` | All content and numbers, animation rows, dialogue |
| `game.gd` | Rooms, waves, shop, chest, camera |
| `player.gd`, `enemy.gd`, `bullets.gd` | Combat |
| `run_state.gd`, `save.gd` | Run rules with no nodes; saving |
| `ui.gd` | HUD, menus, map; `toast()` for notices, `say()` for speech |
| `tools/make_sprites.py` | Draws the character sheets. **Overwrites hand edits**, so name only the sheets you want and check they are untouched first |

## Checks

Godot is at `C:\Users\Ven\AppData\Local\Microsoft\WinGet\Packages\GodotEngine*\*console.exe`. Marven may have the Steam copy open; leave it running.

```powershell
godot --headless --path godot --import                       # after adding or redrawing files
godot --headless --path godot --script tests/rules.gd        # 38,763 checks, 0 failed
godot --headless --path godot --script tests/play.gd --fixed-fps 60 -- seed=a god until=9
godot --headless --path godot --script tests/play.gd --fixed-fps 60 -- seed=a god from=10
godot --headless --path godot --script tests/play.gd --fixed-fps 60 -- seed=g god cash
godot --headless --path godot --script tests/play.gd --fixed-fps 60 -- seed=f1
```

- All passed on the last commit. They run side by side in about 20 seconds.
- "Resources still in use at exit" when the bot quits is known noise. `SCRIPT ERROR` and `FAIL` are not.
- For pictures, run the bot without `--headless` and add `shots=<folder>`. **Look at them.** The checks passed while enemies floated above their shadows and while Luciano flashed red on entering rooms.
- My screenshot scripts (low health, dialogue, contact sheet) are in `C:\Users\Ven\AppData\Local\Temp\claude\s\998149886560\scratchpad\handoff_tools`. That is a temp folder and may be cleared.

## What Marven has said

- Tone: grim and rotten, not upbeat; bleak with dry humour. The first sprites were rejected as "very upbeat and happy", and Luciano's first grim version as "derpy".
- Said yes to the House story, lore for each character, The Parlour, The Centurion, and retiring `DESIGN.md`.
- On 2026-12-29, along with the docs work: "push everything to main btw". I pushed each finished piece straight to `main` after that.
- The global `CLAUDE.md` applies: no Claude attribution in commits, PRs or issues.

## Open questions

- Delete the browser version? Asked, never answered (issue #49).
- Next character: I suggested Lady Val, since she can reuse the shooting. No answer yet. Val, Buster, Silas and Roxanne still have the old boxy faces and need a redraw first.
- `streak_after_loss()` in `run_state.gd` was offered to Marven to tune by hand.
- I suspect players end up with more Chips than they can spend by mid-floor. No comment on that yet.
