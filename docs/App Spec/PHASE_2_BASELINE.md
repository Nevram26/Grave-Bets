# Phase 2 Deterministic RNG Baseline

Phase 2 establishes deterministic gameplay randomness on `feat/phase-2-foundation`.

## RNG contract

`src/rng.js` provides a seedable, serializable RNG service:

- `createRng(seed)` supplies `nextFloat`, `int`, `chance`, `pick`, `shuffle`, `weighted`, `snapshot`, and `restore`.
- `createRunRng(seed)` owns persistent named streams through `fork(label)`.
- Streams in a run are independent, so cosmetic work cannot advance gameplay outcomes.
- `createRunSeed()` creates a seed for a new run when no debug seed is supplied.

Gameplay uses these named streams:

| Stream | Systems |
| --- | --- |
| `map` | map generation and floor transitions |
| `room` | combat-room enemies, placements, and obstacles |
| `enemy` | enemy and boss random mechanics |
| `loot` | relic offers, chest re-spins, kill rewards, and starting relics |
| `shop` | shop relic ordering |
| `character` | character attack and ability outcomes |
| `combat` | Roxanne blackjack gain |

`src/render.js` retains `Math.random()` only for cosmetic rendering effects. It is intentionally outside the gameplay RNG service.

## Run initialization and debugging

The character-select screen contains a **Debug run seed** input. Leave it blank to create a new seed, or enter a value to reproduce a run. The same control also honors a `?seed=<value>` query parameter. The active seed is visible in the HUD and is restored after continuing a saved run.

## Persistence

`RunSave` is schema version 2 and stores a run RNG snapshot. Loading it reconstructs the stream states so the next gameplay random result matches the pre-save sequence. `MetaSave` remains schema version 1 because this change does not alter meta progression data. Version 0 and version 1 run snapshots remain loadable and receive the default legacy RNG state.

## Automated coverage

`tests/rng.test.js` verifies equal and unequal seeds, snapshots, named-stream isolation, seeded maps, and the absence of direct gameplay `Math.random()` calls. `tests/save-schema.test.js` verifies RNG continuation after save and restore.

## Manual smoke check

1. Start two runs using the same debug seed and character.
2. Confirm the map and first combat-room layout match.
3. Save during the run, then continue it and confirm the next generated reward or combat outcome matches an uninterrupted run.
4. Start a run with another seed and confirm the map differs.
