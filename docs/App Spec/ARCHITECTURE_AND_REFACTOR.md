# GRAVE BETS!
## Architecture

**Part 1** describes the Godot 4.8 game in `godot/` as it is built. Follow it.
**Part 2** is the original plan for the browser prototype, kept as background. Where they differ, Part 1 wins.

---

# Part 1: The Godot Game

## 1.1 The big idea

One scene, `main.tscn`, runs the whole game. The rules live apart from the picture:

```text
data.gd        numbers and content, never changes during play
   |
run_state.gd   one run and every rule that changes it     <-->  save.gd   the save file
   |
game.gd        builds stages, runs fights, moves between map, stage and lounge
   |
   +-- player.gd ( + hero.gd )    +-- enemy.gd    +-- bullets.gd    +-- ui.gd
```

## 1.2 Who owns what

| File | Owns | Keep out of it |
|---|---|---|
| `data.gd` (`Data`) | Palette, stage layouts, heroes, enemies, attacks, wagers, twists, relics, shop, dialogue. Also loads and caches art | Anything that changes during a run |
| `run_state.gd` (`RunState`) | Health, Chips, pot, wagers, Luck, streak, map, ammo, score, random streams | Nodes, drawing, input |
| `save.gd` (`Save`) | The save file, upgrades between runs, paying out a finished run | Rules of a fight |
| `game.gd` (`Game`) | Stages, doors, waves, pickups, shop, chest, camera, sound | Numbers that belong in `data.gd` |
| `player.gd` (`Player`) | Moving, dashing, taking hits, Luciano's guns | The other four heroes' weapons |
| `hero.gd` (`Hero`) | Weapons and pictures of Valerie, Buster, Silas and Roxanne | Moving and dashing |
| `enemy.gd` (`Enemy`) | One script for every enemy and the boss | Special cases that could be data |
| `bullets.gd` (`Bullets`) | Every bullet, stepped and drawn by one node | |
| `ui.gd` (`GameUI`) | HUD, climb, route map, menus, messages | Deciding results |

## 1.3 The scene

`Game` holds, from back to front: `Tiles`, `Shade`, `Ground`, `Things` (furniture and enemies), `Player`, `Bullets`, `Camera`,
then three layers on top: `Mood` (`grim.gdshader`), `UI`, and `Palette` (`palette.gdshader`). `Ambient` sets how dark the room is.

Everything is drawn at 480 x 270 and shown at whole multiples of it. The last layer snaps the picture to `Data.PAL`, so a colour
outside the palette will not appear as you drew it.

## 1.4 A run, step by step

1. `Game.new_run()` makes a `RunState` from a seed, a hero and the bought upgrades.
2. `Game.open_map()` saves, then shows the route map. **The map is the only place the game saves**, so quitting inside a stage
   replays that stage.
3. `Game.choose_node()` may offer a wager. `Game.enter()` then builds the stage from `Data.STAGES` and `Data.FLOORS`.
4. Walking into a fight room shuts the doors and starts the waves. Winning feeds the pot and offers take it or let it ride.
5. `Game.die()` takes the pot instead of the run when there is one. Otherwise the run ends.
6. `Save.settle()` pays Soul Chips and removes the run in one write, so a run can never pay out twice.

## 1.5 Combat

- **Enemies** go through move, warn, act, recover. They can only hurt you while acting. `tele` in `Data.ATTACKS` is the length of
  the warning, and an attack's `shape` (lunge, fan, ring, slam, spiral) picks its behaviour.
- **Heroes** play one move at a time. In `Data.HEROES`, `hits` lists the frames a move lands on and `next` is how soon another can start.
- **Physics** runs in `_physics_process`, so fights do not depend on the frame rate.

## 1.6 Randomness

`run.rng("label")` gives a separate seeded stream for each system: `map`, `room`, `enemy`, `loot`, `wager`, `pot`, `shop`, `fountain`
and `character`. The same seed gives the same map, and buying something cannot change the next room. The streams are saved with the run.

Plain `randf()` is only for things that do not affect play, such as camera shake and sound pitch.

## 1.7 Saves

- One file, `user://save.dat`, holds both lasting progress and the current run.
- It is written to a temporary file and then renamed, so a crash cannot leave half a save.
- A damaged save is kept as a `.bad` file. A save from a newer version is never overwritten.
- `VERSION` is 4. To save something new in a run, add it to `RunState.FIELDS`, raise `VERSION`, and upgrade older saves in `Save.load_all()`.

## 1.8 Art

| Folder in `godot/art/` | Made by |
|---|---|
| `house/` | `tools/export_house.py` |
| `luciano/`, `heroes/`, and most of `enemies/` | `tools/figures/export.py`, from a jointed skeleton per character |
| `sprites/` | `tools/make_sprites.py`. The older sheets, still used by the Card Bat, Dice Spider and Jenkins |

All three overwrite hand edits. The first two also need `docs/sketches/src`, which is **not on `main` yet**, so they do not run from
a fresh copy of it. The finished art is on `main`, so the game itself runs fine.

## 1.9 Adding things

| To add | Change |
|---|---|
| An enemy | `Data.ENEMIES`, its attack in `Data.ATTACKS`, its name in `Data.POOL`, and its art. New code only if the attack needs a new `shape` |
| A relic, drink or twist | Its entry in `data.gd`, then its effect where the rule lives, usually `run_state.gd` |
| A hero | `Data.HEROES`, its moves in `hero.gd`, its figure in `tools/figures/` |
| A stage layout | `Data.STAGES` |
| A floor's look | `Data.FLOORS` |

Add a check to `tests/rules.gd` for every new rule.

## 1.10 Known limits

- `game.gd` is the largest file, at over 1,100 lines. Split it only when a change needs it.
- A few hero moves change `run.hp` directly instead of through a `RunState` function. New code should use a function.
- Only the first floor has its own rooms, enemies and boss.
- Keyboard and mouse only.

## 1.11 Checks

`tests/rules.gd` tests the rules without a window. `tests/play.gd` is a bot that plays the real game through real input.
Commands are in [godot/README.md](../../godot/README.md), and rules for AI agents are in [COLLAB.md](../../COLLAB.md).

---

# Part 2: Original Browser Plan (background)

Written before the move to Godot on 2026-12-29. File names, code samples and advice about Canvas are about the old prototype,
which has been removed. Its files are in the Git history up to commit `c86b3be`.
Section numbers below are the originals.

# 1. Architectural Decision

## Keep the Existing Browser/Canvas Runtime

Do **not** migrate the MVP to Phaser.

Do **not** rewrite the game merely to adopt a framework.

The current project already has:
- an entry/game loop;
- fixed-step simulation;
- Canvas rendering;
- room flow;
- map generation;
- combat;
- enemy/boss logic;
- persistence;
- automated Node tests.

Those are valuable.

Refactor systems when they conflict with the new design.

Replace a subsystem only when:
1. it prevents a required MVP feature;
2. its coupling makes safe extension unreasonable;
3. tests demonstrate replacement is safer than incremental modification.

## TypeScript

TypeScript is useful long-term but is **not required as the first MVP task**.

Preferred approach:
- stabilize architecture first;
- reduce shared-state ambiguity;
- establish schemas/contracts;
- optionally migrate module-by-module later.

Do not combine a complete JS→TS migration with the combat/wager redesign unless there is a concrete technical reason.

---

# 2. Current Runtime Assumptions

The codebase handoff identifies these current areas:

- `index.html`, `src/main.js`, `src/fixed-step.js` — entry/loop
- `src/state.js` — shared mutable run state
- `src/input.js`, `src/combat.js`, `src/combat-rules.js`, `src/projectiles.js`, `src/enemies.js`, `src/suits.js` — combat
- `src/map.js`, `src/rooms.js`, `src/chest-rules.js`, `src/data.js`, `src/characters.js`, `src/relics.js` — content/progression
- `src/render.js`, `src/camera.js`, `src/hud.js`, `src/ui.js`, `src/ui-main.js`, `styles.css` — presentation
- `src/storage.js`, `src/save-schema.js` — persistence
- `tests/` and `tools/check-syntax.mjs` — verification

Preserve these boundaries where useful, but do not treat current file ownership as immutable.

---

# 3. Core Refactor Goals

## 3.1 Reduce Direct Shared-State Mutation

The current project allows multiple modules to mutate a single shared state object directly.

Refactor toward explicit operations.

Preferred pattern:

```js
combat.applyDamage(targetId, amount, source)
economy.spendChips(amount, reason)
wagers.acceptWager(wagerId)
inventory.addRelic(relicId)
run.setRoomStatus(roomId, status)
```

instead of arbitrary writes like:

```js
state.player.hp -= 10
state.chips -= 20
state.currentWager = ...
```

Direct mutation does not need to disappear overnight, but new systems should prefer controlled APIs.

## 3.2 Separate Simulation From Presentation

Rendering must consume simulation state.

Rendering must not determine:
- hit success;
- RNG outcomes;
- wager result;
- enemy decisions;
- room completion;
- economy changes;
- save data.

UI button handlers should dispatch intent into game systems.

## 3.3 Make Content Data-Driven

Definitions should be structured data for:
- characters;
- weapons;
- secondary weapons;
- enemies;
- bosses;
- relics;
- wagers;
- rooms;
- shops;
- status effects;
- suits/tags;
- unlocks.

Complex behavior may reference handlers by ID, but values should not be duplicated across UI and simulation.

## 3.4 Deterministic Gameplay RNG

All gameplay randomness must pass through an injected/central RNG service.

No new gameplay `Math.random()` calls.

Existing gameplay `Math.random()` calls should be audited and replaced.

Cosmetic randomness may use a separate non-deterministic stream.

---

# 4. Recommended Module Shape

This is a target shape, not a mandatory one-commit file move.

```text
src/
  main.js

  core/
    game-loop.js
    rng.js
    events.js
    ids.js

  state/
    create-run-state.js
    create-meta-state.js
    selectors.js
    commands.js

  combat/
    combat-system.js
    damage-system.js
    movement-system.js
    dash-system.js
    combo-system.js
    projectile-system.js
    status-system.js
    telegraph-system.js

  weapons/
    weapon-system.js
    ammo-system.js
    mana-system.js
    weapon-definitions.js
    secondary-definitions.js

  characters/
    character-definitions.js
    character-system.js
    luciano.js
    ...

  wagers/
    wager-system.js
    wager-definitions.js
    wager-triggers.js
    wager-odds.js
    streak-system.js
    luck-system.js

  economy/
    chip-system.js
    shop-system.js
    settlement-system.js
    score-system.js

  dungeon/
    map-system.js
    room-system.js
    room-definitions.js
    danger-room-system.js

  relics/
    relic-definitions.js
    relic-system.js

  content/
    enemies.js
    bosses.js
    shops.js

  persistence/
    save-schema.js
    save-system.js
    migrations.js

  presentation/
    render.js
    sprites.js
    animations.js
    camera.js
    particles.js

  ui/
    hud.js
    wager-ui.js
    shop-ui.js
    lounge-ui.js
    run-summary-ui.js

  input/
    keyboard-mouse.js
    input-actions.js
    controller.js   # post-MVP implementation
```

Codex should not reorganize files purely for aesthetics. Move code when the move enables a real boundary.

---

# 5. Fixed-Step Simulation

Retain the current fixed-step approach.

Goals:
- deterministic-feeling movement;
- stable collision and timers;
- repeatable tests;
- independent rendering frame rate.

Gameplay timers should advance through simulation time, not raw UI wall-clock time, unless they are intentionally menu/UI timers.

When a wager pauses combat:
- simulation stops;
- rendering/UI may continue;
- decision countdown may use a dedicated UI timer if the design expects it to continue while simulation is paused.

Define this explicitly in code.

---

# 6. RNG Architecture

## 6.1 Requirements

Create a seedable RNG abstraction.

Minimum API:

```js
rng.nextFloat()
rng.int(min, max)
rng.chance(probability)
rng.pick(array)
rng.shuffle(array)
rng.weighted(entries)
rng.fork(label)
rng.snapshot()
rng.restore(snapshot)
```

The actual API can differ, but it must support:
- seed initialization;
- reproducible outcomes;
- state serialization;
- independent/forked streams or a deterministic equivalent.

## 6.2 Suggested Streams

```text
Run Seed
  ├─ map
  ├─ room
  ├─ enemy
  ├─ loot
  ├─ wager
  ├─ shop
  └─ character
```

Cosmetic particles, idle flicker, screen decoration, etc. should use a separate cosmetic RNG and must not advance gameplay RNG.

## 6.3 Debug Support

Add:
- visible current run seed in debug UI;
- ability to start a run with a chosen seed in debug/development mode;
- seed in bug-report/run-summary diagnostics.

---

# 7. Input Architecture

MVP implementation:
- keyboard;
- mouse.

Post-MVP:
- controller.

Do not scatter raw key checks throughout character code.

Map physical input into semantic actions:

```text
MOVE_X
MOVE_Y
AIM_X
AIM_Y
PRIMARY_ATTACK
SECONDARY_ATTACK
DASH
ACTIVE
RELOAD
INTERACT
WAGER
MAP
PAUSE
```

Character/combat code consumes actions, not key names.

This makes controller support substantially easier later.

---

# 8. Player/Character Model

Avoid one universal stat assumption.

Suggested player state:

```js
player: {
  characterId,
  hp,
  maxHp,
  luck,
  position,
  velocity,
  facing,
  dash: {...},
  primaryWeapon: {...},
  secondaryWeapon: {...},
  mana: {...},
  combo: {...},
  statuses: [],
}
```

Not every character needs to use every field in the same way.

Character definitions should own defaults.

---

# 9. Weapon Architecture

## 9.1 Shared Weapon Contract

A weapon definition should be able to describe:

- family;
- class/tags;
- physical vs magic;
- primary vs secondary compatibility;
- damage;
- fire/attack rate;
- combo sequence;
- projectile or melee profile;
- reload behavior;
- magazine;
- reserve-ammo behavior;
- mana cost;
- mana generation hooks;
- status;
- rarity/variant;
- audiovisual assets.

## 9.2 Physical Ammo

Separate:
- current magazine;
- magazine capacity;
- reserve ammo.

Allow:
- finite reserve;
- infinite reserve + mandatory reload;
- no reload for special weapons.

## 9.3 Magic Mana

Mana belongs to character/weapon behavior.

Use combat events to generate mana.

Do not bind mana regeneration to render frames.

---

# 10. Combat Event System

Introduce or formalize semantic events such as:

```text
damage:dealt
damage:taken
enemy:killed
enemy:phase_changed
weapon:fired
weapon:reloaded
dash:started
dash:perfect
combo:advanced
room:entered
room:cleared
wager:offered
wager:accepted
wager:won
wager:lost
streak:changed
chips:changed
boss:defeated
```

This is particularly important because triggered wagers, relics, score, character passives, and mana generation all need the same combat facts.

Avoid hard-coding wager checks into every enemy.

---

# 11. Telegraph System

Enemy attacks should expose a telegraph phase.

Attack states should conceptually support:

```text
IDLE
WINDUP
TELEGRAPH
EXECUTE
RECOVERY
```

A telegraph definition may include:
- duration;
- animation;
- danger line;
- cone;
- circle;
- target marker;
- sound cue;
- color/effect cue;
- tracking behavior.

Damage should normally occur only during the execution phase.

Tests should be able to validate timing without rendering.

---

# 12. Wager System Architecture

A wager is a stateful simulation object.

Suggested definition:

```js
{
  id,
  type,
  title,
  description,
  trigger,
  stake,
  condition,
  payout,
  failure,
  baseOdds,
  timeLimit,
  tags,
  suitTags,
  canDecline,
  pauseOnInspect,
}
```

Runtime state:

```js
{
  wagerInstanceId,
  definitionId,
  status, // offered, accepted, won, lost, declined, expired
  offeredAt,
  acceptedAt,
  progress,
  resolvedAt,
  computedOdds,
}
```

## 12.1 Wager Triggers

Triggers should subscribe to semantic events.

Example:

```text
trigger:
  event = enemy:phase_changed
  when = phase === 2 && enemy.tags includes ELITE
```

Do not use arbitrary per-frame random checks for mid-combat wager offers.

## 12.2 Wager Conditions

Conditions should be composable where possible:

- no damage taken;
- clear under N seconds;
- kill marked target;
- use no dash;
- use only secondary;
- maintain HP threshold;
- kill N enemies;
- survive N seconds;
- boss phase condition.

## 12.3 Pause

Opening the wager UI pauses simulation.

The wager decision timer should be isolated from simulation time if it must continue during the pause.

---

# 13. Luck and Odds

Create one authoritative odds computation function.

Conceptually:

```text
finalOdds =
  baseOdds
  + luckContribution
  + relicModifiers
  + characterModifiers
  + roomModifiers
  + statusModifiers
  + curseModifiers
```

Clamp final odds to content-defined bounds.

The UI displays the same computed result used by simulation.

Never recompute separately in UI.

---

# 14. Streak

Streak is run state.

Track:
- current streak;
- best streak;
- current payout modifier;
- active threshold effects.

Wager definitions or stake tiers determine failure impact.

Do not hard-code “every loss resets streak” globally.

---

# 15. Suit and Damage-Type Refactor

Remove the existing cyclic suit damage multiplier from combat.

Replace with two concepts:

## Damage Types
Examples:
- physical;
- magic;
- curse;
- fire;
- bleed;
- shock.

## Suit Tags
- hearts;
- diamonds;
- clubs;
- spades.

Suit tags are metadata for:
- relic synergy;
- wager synergy;
- character identity;
- future poker-hand system.

They do not inherently deal bonus damage to another suit.

---

# 16. Economy Refactor

Rename/rework current run Gold into **Chips**.

Persistent **Soul Chips** remain separate.

Centralize run economy operations:
- grant Chips;
- spend Chips;
- reserve wager stake;
- resolve wager stake;
- buy item;
- reroll;
- settle run.

Avoid multiple systems directly decrementing currency.

---

# 17. Save System

The save refactor is a required MVP task.

## 17.1 Separate Save Domains

Recommended:

```text
MetaSave
RunSave
SettingsSave
StatsSave
```

These may live under separate localStorage keys or one versioned root object. Choose whichever makes atomicity and migration safer.

## 17.2 MetaSave

Contains:
- Soul Chips;
- unlocked characters;
- unlocked relic pools;
- unlocked weapon variants;
- meta upgrade tiers;
- lounge state;
- discovery data if desired.

## 17.3 RunSave

Contains enough state to resume deterministically:

- schema version;
- run ID;
- run seed;
- RNG state/stream snapshots;
- floor;
- map graph;
- current node;
- current room state where supported;
- player state;
- weapons/ammo/mana;
- relics;
- Chips;
- Luck;
- streak;
- accepted wagers;
- score;
- room completion;
- boss progression;
- cash-out multiplier.

## 17.4 SettingsSave

Contains:
- keybinds;
- audio;
- display;
- accessibility;
- future controller settings.

## 17.5 StatsSave

Contains:
- high scores;
- run history summary;
- lifetime statistics.

## 17.6 Migration

Every persisted domain has:
- schema version;
- normalization defaults;
- migrations from supported prior versions.

Breaking prototype saves is acceptable if migration is unreasonable, but the code must:
- detect incompatible versions;
- fail safely;
- tell the player;
- never silently duplicate settlement rewards.

---

# 18. Sprite/Animation Pipeline

Replace emoji assumptions with asset references.

Create a sprite loader/registry.

Definitions should reference logical assets, not hard-coded emoji.

Example:

```js
visual: {
  spriteSheet: "luciano",
  animations: {
    idle: "luciano_idle",
    move: "luciano_move",
    attack: "luciano_attack",
    dash: "luciano_dash",
    hurt: "luciano_hurt",
    death: "luciano_death",
    reload: "luciano_reload"
  }
}
```

Renderer requirements:
- frame-based animation;
- facing/rotation handling;
- boss scaling;
- hit flash;
- simple particle/effect hooks;
- fallback placeholder rendering when an asset is missing.

Do not block mechanics on final art.

---

# 19. Testing Architecture

Maintain the existing test suite.

Add deterministic unit/integration coverage for:
- RNG;
- save migrations;
- settlement;
- Chip economy;
- ammo;
- mana;
- combo transitions;
- dash i-frames;
- telegraph timing;
- wager odds;
- wager triggers;
- wager resolution;
- streak changes;
- cash-out;
- score;
- suit-tag behavior.

Add a browser smoke test layer if practical for:
- new run;
- room entry;
- combat clear;
- shop;
- Danger Room;
- save/resume;
- boss clear;
- cash out;
- death settlement.

Manual playtesting remains required.

---

# 20. Refactor Rule for Codex

When editing:

1. preserve working behavior not explicitly replaced;
2. add characterization tests before risky rewrites;
3. make one architectural boundary at a time;
4. keep `npm run verify` green;
5. do not silently reinterpret design;
6. prefer data/config over duplicated conditionals;
7. do not add framework dependencies unless an accepted implementation issue requires them;
8. do not migrate to Phaser as part of MVP;
9. do not turn suits back into elemental counters;
10. do not reintroduce grid/turn-based combat.
