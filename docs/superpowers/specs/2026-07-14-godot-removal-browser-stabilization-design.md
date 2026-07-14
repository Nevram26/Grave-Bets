# Godot Removal and Browser Stabilization Design

**Date:** 2026-07-14  
**Status:** Approved for implementation planning  
**Target:** Grave Bets browser game

## Summary

Remove the abandoned Godot port and retain the current vanilla HTML5 Canvas game as the only implementation. Then stabilize the browser game with minimal Node-based testing, deterministic gameplay seams, corrected combat and save behavior, frame-rate-independent simulation, and a focused redesign of the Sunk-Cost Chest mechanic.

The current real-time action roguelite is authoritative. The older grid/D6 direction in `README.md` and `DESIGN.md` does not constrain this work.

## Goals

1. Remove every file introduced solely for the Godot port without rewriting Git history.
2. Preserve the current browser game's structure, controls, progression, and visual presentation.
3. Fix confirmed combat, timing, and save/resume defects.
4. Add dependency-free automated tests using Node's built-in test runner.
5. Make Sunk-Cost Chests a deliberate escalating wager instead of an automatic one-step replacement.
6. Preserve and migrate existing browser meta-progression and active-run saves.

## Non-Goals

- Migrating to a JavaScript framework or game engine.
- Replacing the mutable game state architecture wholesale.
- Broad character, enemy, boss, map, progression, or economy rebalancing.
- Reworking the outdated gameplay direction in `README.md` or `DESIGN.md`.
- Adding visual assets or redesigning the interface.
- Rewriting repository history to erase the old Godot commits.

## Repository Cleanup

Delete the complete disconnected Godot implementation:

- `.godot/`
- `project.godot`
- `autoloads/`
- `resources/`
- `scenes/`
- `scripts/`
- `theme/`
- `icon.svg`
- `icon.svg.import`

Git history shows that these paths were introduced by the Godot migration and have no file overlap with the browser implementation. The removal will be an ordinary deletion commit. Browser files under `src/`, plus `index.html`, `styles.css`, `README.md`, and `DESIGN.md`, remain intact unless a later implementation task requires a narrowly scoped change described below.

## Architecture

The browser game remains a set of ES modules with `index.html` as its entry point. This phase adds narrow testable boundaries rather than reorganizing the whole application.

### Tooling

Add a minimal `package.json` with no runtime dependencies. It will declare ES-module mode and scripts for:

- Running `node:test` tests.
- Checking JavaScript syntax with `node --check`.
- Running both as a single verification command.

### Gameplay Randomness

Add a small RNG utility that defaults to `Math.random` but accepts an injected random function in tested gameplay rules. Chest selection and extracted combat calculations use this seam. Decorative render effects may continue calling `Math.random` directly because they do not affect gameplay outcomes.

### Combat Rules

Extract only the pure calculations required to test boss damage and Roxanne's blackjack result. Existing combat orchestration remains responsible for state mutation, logs, visual effects, rewards, and victory transitions.

The boundary must make these outcomes testable without constructing DOM elements:

- Applying nonlethal and lethal damage to a boss.
- Resolving blackjack below 21, exactly at 21, and above 21.

### Chest Rules

Add a pure chest-rule module responsible for candidate selection, re-spin affordability, escalating costs, seen-offer tracking, acceptance, and walking away. `rooms.js` remains the integration layer that updates game state, invokes relic effects, logs results, and shows or hides the chest panel.

### Persistence

Keep `localStorage` as the storage adapter. Move snapshot normalization, validation, migration, and serialization into pure functions so they can be tested independently of the browser.

### Simulation Timing

Retain the existing tick-based gameplay functions and place them behind a fixed-step loop:

- Simulation step: `1000 / 60` milliseconds.
- Clamp a rendered frame's elapsed time to 250 milliseconds.
- Run at most eight simulation steps per rendered frame.
- Discard excess accumulated time after the cap to prevent a catch-up spiral.
- Render once per animation frame after processing available simulation steps.

This preserves existing cooldown and movement tuning near 60 Hz while preventing 120/144 Hz displays from accelerating the game.

## Sunk-Cost Chest Behavior

Each chest tracks:

- Its current offered relic.
- Relic IDs already offered by that chest.
- The number of paid re-spins used on that chest.
- Whether the chest has been resolved.

Run-level free re-spins remain stored in `state.runFreeRespins`.

### Opening

Opening an unresolved chest selects one relic from the full relic pool. The initial offer is free and is recorded as seen. Already owned relics remain eligible so existing stacking behavior is preserved.

### Re-Spinning

A re-spin replaces the current offer but never grants or applies it.

1. Select only from relic IDs not previously offered by the same chest.
2. Consume a run-level free re-spin first when available.
3. Free re-spins do not increase the paid re-spin tier.
4. Otherwise charge `10 * 2^paidRespinCount` Gold.
5. Increment `paidRespinCount` only after a successful paid re-spin.
6. Disable re-spinning when the player cannot pay or every relic has been seen.

The displayed cost must always match the amount the next paid re-spin will deduct.

### Resolution

The player has two terminal choices:

- **Take:** add the offered relic, apply its effect once, mark the chest resolved, and close the panel.
- **Walk Away:** grant nothing, mark the chest resolved, and close the panel.

A resolved chest cannot be reopened or charged again.

## Correctness Fixes

### Melee Boss Damage

`meleeKill` currently treats targeting the boss as immediate defeat. It must instead subtract the computed melee damage, report remaining HP, and call the victory transition only when HP reaches zero or below. Boss-part handling for the Card-Shark Sisters remains separate.

### Roxanne Blackjack

The resolver must use mutually exclusive results:

- Total below 21: retain the running total.
- Total exactly 21: trigger the success effect and reset the total.
- Total above 21: trigger the bust/silence effect and reset the total.

The above-21 branch must not be swallowed by a preceding greater-than-or-equal comparison.

## Save Schema and Migration

Keep the existing local-storage keys so installed browser saves remain discoverable.

Both meta saves and run snapshots gain `schemaVersion: 1`. A record with no version is treated as version 0.

### Version 1 Run Snapshot

The snapshot continues storing current player, enemy, projectile, room, map, floor, node, and reward state. It additionally stores all state needed for an accurate resume:

- `obstacles`
- `elevator`
- `bossState`
- Full chest state, including seen offers and paid re-spin count
- `runFreeRespins`
- `totalEncounters`
- Existing run Soul Chips and room-clear state

Transient animation-only data may be reset when loading if it does not affect gameplay outcomes.

### Migration Rules

Version-0 records are copied into a version-1 normalized structure. Missing values receive defaults from a fresh state factory rather than from the current mutable singleton. Existing fields and progress take precedence over defaults.

Migration must tolerate absent arrays, nested objects, and optional boss/chest data. The upgraded record is written the next time the game saves; loading alone does not need to mutate storage.

For a version-0 unresolved chest with an existing offer, migration initializes `seenRelicIds` with that offer's ID and initializes `paidRespinCount` to zero. For a cleared, non-final boss node with no stored boss or elevator, migration reconstructs the standard center-room elevator. Version-0 fields that were never stored and cannot be reconstructed safely use conservative defaults; migration must not invent obstacles, spent free re-spins, or transient boss hazards.

### Failure Handling

Storage operations return explicit success or failure results.

- A malformed active-run slot is treated as unavailable and does not prevent the lounge from loading.
- Invalid run data does not erase valid meta-progression.
- Invalid meta data falls back to clean meta defaults.
- Parse, validation, quota, and write failures are logged for diagnostics.
- User-triggered save failures produce an in-game message instead of silently reporting success.

## Testing Strategy

Tests use `node:test` and `node:assert/strict`. They import pure modules directly and use deterministic RNG sequences where randomness affects an assertion.

### Combat Tests

- Nonlethal melee boss damage reduces HP and does not trigger victory.
- Lethal melee boss damage reaches the victory path exactly once.
- Blackjack below 21 retains its value.
- Blackjack at 21 returns success and resets.
- Blackjack above 21 returns bust and resets.

### Chest Tests

- Opening produces and records an initial offer.
- Re-spinning never grants a relic.
- A chest never repeats a previously seen offer.
- Free re-spins are consumed before Gold and do not raise the paid tier.
- Paid costs progress through 10, 20, 40, and 80 Gold.
- Insufficient Gold blocks a paid re-spin without changing state.
- Exhausting the relic pool disables re-spinning.
- Taking applies one relic and resolves the chest.
- Walking away grants nothing and resolves the chest.

### Persistence Tests

- A version-1 snapshot round-trips all resumable fields.
- A representative unversioned meta save migrates without losing progress.
- A representative unversioned active run migrates with safe defaults for new fields.
- Missing optional boss and chest data remains valid.
- Malformed JSON and structurally invalid data fail safely.

### Timing Tests

- Equivalent elapsed time at 60 Hz and 120 Hz produces the same simulation-step count.
- Delayed frames are clamped.
- Catch-up work never exceeds eight simulation steps in one rendered frame.
- Excess accumulated time is discarded after the cap.

## Manual Verification

Run the browser game and verify:

1. The Executive Lounge loads and existing meta-progression appears.
2. Character selection starts a run.
3. Movement, dash, ranged attacks, melee attacks, status effects, and cooldowns behave normally.
4. Pause, save, quit, and continue restore the same room and gameplay state.
5. Chest re-spins replace offers, display the correct next cost, and do not auto-grant relics.
6. Taking and walking away both resolve a chest correctly.
7. Melee attacks reduce boss HP instead of instantly winning.
8. Death and victory return to the lounge with correct Soul Chips.
9. Gameplay speed is materially consistent on 60 Hz and high-refresh displays.

## Acceptance Criteria

- No Godot project, source, resource, import, UID, editor-cache, or icon artifact remains tracked or present in the current tree; historical commits remain unchanged.
- No browser source file is removed as part of the Godot cleanup.
- All JavaScript modules pass syntax checks.
- All automated tests pass.
- Existing unversioned meta and active-run saves migrate without crashing and preserve every field they originally recorded.
- A resumed version-1 run restores obstacles, elevator, boss mechanics, chest wager state, and free re-spins.
- Melee boss damage and Roxanne blackjack follow the rules in this document.
- Game simulation speed no longer scales with display refresh rate.
- Sunk-Cost Chest costs escalate correctly and relics apply only when accepted.

## Analysis Inputs and Tool Limitations

Repository analysis used the available code-review graph as the requested Graphify-compatible fallback before text search. It identified the Godot and JavaScript implementations as disconnected communities and highlighted combat, input, enemy, save, and map-flow code as untested hotspots.

Context7 and Ponytail were not exposed in this side-conversation session, and no matching install candidate was available. No output from either tool is assumed in this design.
