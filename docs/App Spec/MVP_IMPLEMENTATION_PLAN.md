# GRAVE BETS!
## MVP Implementation Plan for Codex

**Goal:** Convert the existing playable browser prototype into one polished vertical MVP of the new real-time gambling-action design without unnecessarily rewriting the working game loop.

> **Written for the browser prototype.** The game is now built in Godot 4.8 (`godot/`), so treat the phases as a checklist of goals and ignore instructions about Canvas, Phaser, TypeScript, `src/` files and `npm`. For what is done, see "What is built today" in the design spec; for what is next, see the open GitHub issues.

This plan is intentionally staged. Codex should complete and verify one phase before beginning the next.

---

# 0. Working Rules

Before any feature work:

1. Read:
   - `GRAVE_BETS_GAME_DESIGN.md`
   - `STORY.md`
   - `ARCHITECTURE_AND_REFACTOR.md`
   - `CONTENT_SCHEMA.md`
   - `TESTING_AND_ACCEPTANCE.md`
   - current `CODEBASE_HANDOFF.md`
2. Treat these documents as authoritative over anything older.
3. Keep the current Canvas/fixed-step runtime.
4. Keep `npm run verify` passing.
5. Add tests when changing game rules.
6. Do not build post-MVP systems merely because architecture mentions them.
7. Do not perform a Phaser migration.
8. Do not perform a whole-project TypeScript migration during gameplay work.

---

# Phase 1 — Stabilize the Existing Prototype

## Objective

Get the current real-time game into a trustworthy baseline before changing its identity.

## Tasks

- Reproduce known current bugs.
- Add characterization tests for rules that are about to be refactored.
- Smoke-test:
  - lounge;
  - character selection;
  - run start;
  - combat room;
  - map;
  - chest;
  - shop;
  - boss transition;
  - save/resume;
  - death;
  - victory.
- Audit direct state mutations in:
  - main loop;
  - rooms;
  - input;
  - UI.
- Identify current `Math.random()` gameplay call sites.
- Audit existing relic definitions against actual behavior.
- Audit current character definitions and unlock paths.
- Document bugs that are not in MVP scope.

## Acceptance

- `npm run verify` passes.
- Existing game can complete a basic run path without a known progression blocker.
- Randomness call-site inventory exists.
- Existing save behavior is understood before replacement.
- No design rewrite has begun yet.

---

# Phase 2 — Deterministic RNG Foundation

## Objective

Make gameplay randomness seedable before adding new gambling systems.

## Tasks

- Implement centralized RNG service.
- Add seed initialization.
- Add deterministic stream/fork support or deterministic equivalent.
- Replace gameplay `Math.random()` use in:
  - map generation;
  - rooms;
  - enemies;
  - loot;
  - shops;
  - current character mechanics;
  - wager-related paths.
- Keep cosmetic randomness separate.
- Add RNG state serialization.
- Add debug seed display/input.

## Tests

- same seed + same actions => same relevant generated values;
- save/restore continues RNG sequence;
- cosmetic randomness does not alter gameplay RNG.

## Acceptance

- No gameplay-critical direct `Math.random()` remains.
- Deterministic tests pass.
- Debug seed can reproduce map/content outcomes.

---

# Phase 3 — State and Persistence Refactor

## Objective

Create a save system suitable for the new run model.

## Tasks

- Define versioned:
  - MetaSave;
  - RunSave;
  - SettingsSave;
  - StatsSave.
- Add defaults and validation.
- Add migrations where reasonable.
- Add safe incompatible-save handling.
- Preserve settlement atomicity.
- Persist:
  - run seed;
  - RNG state;
  - map;
  - player;
  - weapons;
  - ammo/mana;
  - Chips;
  - Soul Chips;
  - Luck;
  - streak;
  - relics;
  - score;
  - wager state.
- Replace Gold terminology with Chips in new save schema.
- Preserve Soul Chips as meta currency.

## Acceptance

- Save/resume produces the same deterministic future outcomes.
- Settlement cannot duplicate Soul Chips on repeated load.
- Corrupt/incompatible saves fail safely.
- Tests cover migrations and settlement.

---

# Phase 4 — Combat Foundation Polish

## Objective

Make the existing action loop deliberately responsive and ready for bullet-hell content.

## Tasks

- Refine movement acceleration/deceleration for precise control.
- Guarantee player faces cursor.
- Formalize dash:
  - movement;
  - cooldown;
  - i-frames;
  - state.
- Add/clean combo state machine:
  - normal chain;
  - finisher;
  - dash attack hooks.
- Add semantic combat events.
- Add attack telegraph state machine for enemies.
- Add reusable projectile-pattern primitives.
- Add hit/hurt feedback hooks.

## MVP Content

Implement with one main character first.

## Acceptance

- Movement feels precise in manual play.
- Dash behavior is deterministic and tested.
- Attack telegraphs are readable before damage.
- At least 3 enemy pattern archetypes can be authored without rewriting enemy engine code.

---

# Phase 5 — Weapon, Ammo, Mana, and Secondary Systems

## Objective

Create the player combat-resource model.

## Tasks

### Physical
- magazine;
- reserve ammo;
- reload;
- empty state;
- ammo pickup;
- shop ammo purchase.

### Magic
- mana;
- combat-based mana generation;
- mana spend;
- no meaningful passive “wait to refill” loop.

### Secondary
- character compatibility tags;
- equip/replace;
- infinite-reserve + reload option;
- mana-based secondary option.

### Weapon Variants
- definition-driven changes;
- preserve character weapon family.

## Acceptance

- physical weapon can run dry and recover through pickup/shop;
- reload is interruptible or non-interruptible according to weapon data;
- magic mana is generated from combat;
- incompatible secondaries cannot be equipped;
- weapon variant changes require data changes, not bespoke UI code.

---

# Phase 6 — Suit/Tag and Relic Redesign

## Objective

Remove suit-as-element rules and establish build identity.

## Tasks

- Remove cyclic Clubs/Diamonds/Spades/Hearts damage advantages.
- Add damage type field.
- Add suit tags:
  - Hearts;
  - Diamonds;
  - Clubs;
  - Spades.
- Redesign 5–10 MVP relics.
- Ensure relic effects use event/system hooks.
- Remove or migrate stale/undefined relic behavior.
- Make suit tags available to UI.

## Acceptance

- suits never automatically counter other suits;
- relics can have multiple suit tags;
- at least 5 relics materially change gameplay behavior;
- save/resume preserves relic state.

---

# Phase 7 — Core Wager System

## Objective

Implement the game's defining mechanic.

## Tasks

Build:
- wager definition schema;
- wager runtime state;
- stake handling;
- odds computation;
- Luck modifier;
- accept/decline;
- pause-on-inspect;
- decision timer;
- win/loss resolution;
- payout/failure effects;
- wager history for score.

Implement three MVP pathways:

### 1. Pre-room wager
Example:
- clear without taking damage.

### 2. Danger Room wager
- required for entry;
- optional branch;
- higher reward.

### 3. Triggered mid-combat wager
- event-triggered;
- prompt first;
- inspect with button;
- pauses on inspection;
- not random.

## Acceptance

- player always sees stake/payout/failure before accepting;
- declining normal wager has no hidden punishment;
- stake cannot be duplicated/refunded incorrectly;
- save/resume handles active accepted wagers;
- odds shown in UI match odds used by simulation.

---

# Phase 8 — Luck and Streak

## Objective

Create escalating greed.

## Tasks

### Luck
- visible 0–100;
- authoritative odds calculation;
- HUD;
- wager breakdown.

### Streak
- current streak;
- best streak;
- payout multiplier;
- threshold events;
- stake-dependent failure handling.

Add at least two streak thresholds with real effects.

Example:
- streak 3: payout bonus;
- streak 5: special wager eligibility.

Exact values are tuning data.

## Acceptance

- Luck changes visible final odds;
- streak changes payout/temporary power;
- larger-stake losses can hurt more than small-stake losses;
- streak logic is not hard-coded to one universal reset rule.

---

# Phase 9 — Chip Economy and Shop

## Objective

Create meaningful competing uses for run currency.

## Tasks

- rename/rework Gold → Chips;
- preserve Soul Chips separately;
- shop inventory supports:
  - ammo;
  - healing;
  - relic;
  - reroll;
  - compatible secondary/variant where included.
- implement central spend/grant service.
- ensure wagers reserve/spend stake correctly.

## Acceptance

Manual play should produce real choices between:
- survival;
- buying power;
- saving for wagers;
- risking Chips.

---

# Phase 10 — Danger Rooms and Branching Map Polish

## Objective

Integrate gambling into navigation.

## Tasks

- add Danger Room node type;
- make it optional;
- preview entry wager before commitment;
- lock entry until wager accepted;
- increase reward table relative to Normal;
- preserve existing long branching map structure;
- visually distinguish node type.

## Acceptance

- player can always choose a non-Danger normal progression route when generation rules say a floor is valid;
- Danger Room cannot be entered without accepted wager;
- Danger reward is measurably better.

---

# Phase 11 — Cash-Out, Settlement, Score

## Objective

Create the run-level bet.

## Tasks

- define valid cash-out points;
- display:
  - current Chips;
  - score;
  - Soul Chip conversion;
  - continue multiplier;
  - next-risk preview where appropriate.
- add death consolation settlement;
- add local high-score data;
- add run summary.

Score tracks at minimum:
- kills;
- rooms;
- elites;
- bosses;
- Chips earned/lost;
- wager stats;
- largest wager;
- best streak;
- damage;
- floor;
- cash-out depth.

## Acceptance

- cashing out and dying produce different settlement value;
- continuing exposes an explicit larger possible reward;
- repeat settlement cannot duplicate meta currency;
- high score survives browser restart.

---

# Phase 12 — Luciano MVP Character Pass

## Objective

Turn the default character into a complete expression of the game.

## Tasks

Lock Luciano's:
- health;
- primary revolver family;
- ammo;
- secondary compatibility;
- active;
- dash modifier if any;
- roulette passive;
- Luck interaction;
- wager interaction;
- weapon variants.

Do not blindly preserve prototype roulette behavior if it conflicts with the new loop.

## Acceptance

Luciano should feel meaningfully different from a generic shooter because of roulette/risk mechanics.

---

# Phase 13 — Pixel Art Pipeline

## Objective

Remove emoji as the primary visual language.

## Tasks

- implement sprite registry;
- animation system;
- asset loading;
- placeholder pixel sprite sheets;
- character animation hooks;
- enemy animation hooks;
- telegraph graphics;
- Chip/wager effects;
- fallback placeholder rendering.

Do not require final art quality.

## Acceptance

- no core gameplay entity depends on emoji rendering;
- an artist can replace a sprite sheet without rewriting combat;
- animations are driven by logical states.

---

# Phase 14 — MVP Content Pass

## Required Content

- 1 polished character;
- 3–5 enemies;
- 1 boss;
- 1 biome;
- Normal room;
- Elite room;
- Treasure room;
- Shop;
- Danger Room;
- 5–10 relics;
- several wager definitions;
- compatible secondary system;
- cash-out;
- local score.

Reuse existing prototype enemies/bosses when appropriate, but tune to new systems.

---

# Phase 15 — QA and Balance Gate

## Automated

All required suites green.

## Manual

Perform repeated playthroughs focused on:
- movement;
- aiming;
- dash;
- reload;
- ammo starvation;
- mana generation where applicable;
- telegraphs;
- projectile readability;
- room wager clarity;
- Danger Room temptation;
- mid-combat wager interruption;
- streak greed;
- shop economy;
- cash-out temptation;
- save/resume;
- death settlement.

## Final MVP Gate

Do not expand to all five characters/floors until the answer to this is “yes”:

> Is it fun to voluntarily make combat harder because the wager is tempting?
