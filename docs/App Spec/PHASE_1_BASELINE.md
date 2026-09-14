# Phase 1 Prototype Stabilization Baseline

**Status:** Automated Phase 1 verification passed; browser smoke coverage remains manual work.

## Verification environment

- Runtime: Node.js 22.17.1.
- Automated command: `npm run verify` — 28 JavaScript modules syntax-checked and 45 tests passed on 2026-09-14.
- Local browser command: `python -m http.server 8000` from the repository root.
- Browser automation limitation: the configured Playwright integration cannot launch because its Chrome executable is absent. No browser binaries were installed as part of Phase 1.

## Fixed Phase 1 contracts

| Contract | Boundary | Coverage |
| --- | --- | --- |
| Active rooms cannot be abandoned | `canTravelToNode()` requires both a reachable node and `isRoomCleared`. | `tests/phase1-rules.test.js` |
| Paused, dead, and non-playing runs cannot mutate combat | `canUseGameplayAction()` gates attack, dash, active, and interact input. | `tests/phase1-rules.test.js` |
| Val purchase unlocks a selectable card | Canonical ID is `valerie`; legacy saved `val` IDs migrate on meta load. | `tests/phase1-rules.test.js`, `tests/save-schema.test.js` |
| Run endings preserve earned Soul Chips | One payout rule adds run Soul Chips and Gold conversion for quit, death, and victory. | `tests/phase1-rules.test.js` |
| Retained reward relics match their stated scope | Blood Money applies to projectile, melee, area, and boss kill rewards; Hollow Points applies to boss and ordinary projectile damage. | `tests/phase1-rules.test.js` |
| Piercing projectiles do not repeatedly hit one spawned enemy | Projectiles retain hit enemy IDs; generated enemies receive stable IDs for the room. | `tests/projectile-rules.test.js` |

`healing_pact` was a stale effect handler with no relic definition and was removed. Every remaining relic is listed below.

## Relic behavior inventory

| Relic | Current behavior path | Notes |
| --- | --- | --- |
| Lucky Coin | `rooms.js` pickup effect | Adds 2 LCK. |
| Hollow Points | `combat-rules.js`, projectile hit paths | Adds 1 projectile damage before suit multiplier. |
| Split Hand | `input.js` ranged fire | Creates a second projectile. |
| Bullet Time | `input.js` ranged fire | Raises projectile speed. |
| Kevlar Vest | `rooms.js` pickup effect | Adds 1 ARM. |
| Blood Money | `combat.js` kill rewards | Multiplies all current kill Gold rewards by 1.5, rounded down. |
| Glass Cannon | `rooms.js` pickup effect | Adds 2 PWR and removes 1 maximum HP. |
| Seven Up | `input.js` roulette fire | Raises Luciano's Green-round chance. |

This inventory documents prototype behavior. Phase 6 will redesign relics as data-driven, suit-tagged gameplay effects.

## Gameplay randomness inventory

| Module | Gameplay purpose |
| --- | --- |
| `map.js` | Node types and branching connections. |
| `rooms.js` | Enemy selection/spawns, obstacle layouts, shop inventory. |
| `enemies.js` | Enemy status rolls, targeting, projectile patterns, cooldown variance. |
| `combat.js` | Kill rewards, boss reward, Roxanne blackjack. |
| `input.js` | Roulette rounds, status spread, slot outcomes, Silas dice. |
| `main.js` | Starting relic. |
| `chest-rules.js` | Defaults to `Math.random`, but accepts an injected RNG in tests. |
| `render.js` | Cosmetic flicker and particles only; must stay separate from gameplay RNG. |

Phase 2 owns seeded streams, state serialization, and removal of gameplay-critical direct `Math.random()` calls.

## Direct state mutation audit

| Module | Current ownership | Follow-up boundary |
| --- | --- | --- |
| `main.js` | Loop lifecycle, movement, run end, boss projectile hit integration. | Combat/economy events in Phases 4, 7, 9, and 11. |
| `rooms.js` | Room reset/generation, chest/shop interactions, transitions. | Data-driven room and inventory operations. |
| `input.js` | Raw input, attacks, actives, dash. | Semantic action mapping and weapon systems. |
| `ui.js` | Map selection and manual save. | UI dispatches named navigation/save intents. |
| `ui-main.js` | Lounge and character-card presentation. | Unlock definitions and meta progression operations. |

The Phase 1 rule modules deliberately cover immediate cross-module invariants without attempting the larger refactor.

## Deferred risks and non-MVP defects

- `settleRun()` rolls back on known storage failures, but a browser interruption between meta write and checkpoint clearing has no durable transaction ID.
- R resets the prototype page; it is not the future reload action.
- The prototype has no magazine/reserve-ammo, mana, wager, Luck 0–100, streak, Cash-Out, or semantic-input system yet.
- Cyclic suit damage multipliers remain prototype behavior until Phase 6 replaces them with independent damage types and suit tags.
- Buster, Silas, and Roxanne lack normal lounge unlock paths. Only Luciano and purchasable Val are normally selectable.
- The emoji renderer and multi-floor content are prototype presentation/content, not MVP acceptance.

## Manual smoke checklist

Run from a local HTTP server and record outcomes before beginning Phase 2:

1. Open the Executive Lounge and select Luciano; purchase and then select Val.
2. Start a room; confirm Tab shows the map but cannot enter a reachable node until the room clears.
3. Clear Normal, Elite, Treasure, and Shop nodes; use chest take/re-spin/walk and shop purchase paths.
4. Save a run, close the browser, reopen, continue, and confirm player/room/map state.
5. Reach a boss, clear it, take an elevator, die once, and win once; confirm each settlement exactly once.
6. While paused or viewing the map, try click, E, and Space; confirm combat state does not change.
