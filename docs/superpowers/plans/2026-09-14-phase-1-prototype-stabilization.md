# Phase 1 Prototype Stabilization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Status:** Implemented and verified; browser smoke remains a documented manual gate.

**Goal:** Establish a trustworthy baseline of the existing browser game before Phase 2 RNG work or gameplay redesign.

**Architecture:** Keep the current Canvas and 60 Hz fixed-step runtime. Add narrow rule boundaries only where they make existing progression, input, payout, and relic behavior testable. Preserve the current save format unless a proven Phase 1 defect requires a compatible correction.

**Tech Stack:** Vanilla ES modules, Canvas, `localStorage`, Node's built-in `node:test`.

**Spec:** `docs/App Spec/MVP_IMPLEMENTATION_PLAN.md` Phase 1, read with the other documents listed in `docs/App Spec/README_CODEX_HANDOFF.md`.

## Global constraints

- App Spec documents govern conflicts with old `README.md` and `DESIGN.md`; real-time browser play remains authoritative.
- Keep `npm run verify` green; add characterization tests before rule changes.
- Do not begin Phase 2 seeded RNG, Phase 3 save redesign, Phaser, TypeScript migration, or content expansion in this phase.
- Do not change the 20-row branching-map concept or the existing fixed-step loop merely to make smoke testing shorter.

## Baseline audit (2026-09-14)

The original 31-test baseline passed before this implementation. Final verification checked 28 JavaScript modules and passed 45 tests; evidence is recorded in `docs/App Spec/PHASE_1_BASELINE.md`. The configured Playwright integration cannot launch because its Chrome executable is missing, so browser smoke acceptance remains open. `docs/App Spec/CODEBASE_HANDOFF.md` now supplies the referenced handoff.

| Priority | Finding | Evidence / consequence |
| --- | --- | --- |
| Blocker | Map travel is allowed before room clear | `src/input.js:300` opens map at any time; `src/ui.js:163` checks reachability but not `isRoomCleared`; `src/rooms.js:24` erases current enemies on travel. Combat and boss rows can be bypassed. |
| High | Val unlock stores the wrong ID | `src/characters.js` defines `valerie`; `src/main.js:363` stores `val`; `src/ui-main.js:19` checks actual character ID. Spending 50 Soul Chips leaves her locked. |
| High | Pause-quit loses earned run Soul Chips | `src/main.js:426-427` settles only Gold conversion; death/victory add `state.runSoulChips` first. |
| High | Paused input can mutate combat | `src/input.js:280` handles E and `src/input.js:350` handles canvas attacks without checking `gameState`/`isPaused`. The main simulation guard at `src/main.js:248` does not cover event handlers. |
| Medium | Relic descriptions diverge from actual paths | Hollow Points skips direct boss-hit path (`src/main.js:141`); Blood Money skips melee/AOE kill paths (`src/combat.js:37`, `src/combat.js:6`); `healing_pact` has a handler but no definition (`src/rooms.js:20`, `src/relics.js`). |
| Medium | Val piercing can hit one target repeatedly | `src/main.js:112-134` decrements pierces on collision, without recording enemy IDs already hit by the projectile. Character is currently inaccessible via normal unlock. |
| Risk | Save settlement is rollback-aware but not durably idempotent | `src/storage.js:151-183` writes meta then clears checkpoints; a browser interruption between those steps could leave a replayable checkpoint. This is a risk to characterize, not a reproduced exploit. |

## Task 1: Record the baseline and reproduce the blockers

**Files:** Create `docs/App Spec/PHASE_1_BASELINE.md`; add focused `tests/map-flow.test.js`, `tests/input-gating.test.js`, `tests/progression.test.js` only where DOM-independent boundaries can be exercised. Inspect `src/ui.js`, `src/input.js`, `src/main.js`, `src/rooms.js`.

- [x] Record the automated/runtime/local-server environment and browser limitation in `docs/App Spec/PHASE_1_BASELINE.md`.
- [x] Add focused coverage for travel gating, input gating, canonical unlock IDs, payout calculation, relic rewards, and projectile targets.
- [x] Capture red evidence before adding the pure rule boundaries; verify the legacy saved-Val migration with a red/green regression cycle.
- [x] Record deferred behavior in `docs/App Spec/PHASE_1_BASELINE.md`.

**Gate:** Reproducible failing cases exist for the confirmed blockers, and the baseline document distinguishes confirmed defects from untested risks.

## Task 2: Close progression and pause-input holes

**Files:** Modify `src/ui.js`, `src/input.js` and, only if needed for testability, a small new rule module; update the focused tests from Task 1.

- [x] Require room clear plus reachability before travel; map inspection remains available.
- [x] Reject gameplay actions outside an active, unpaused run.
- [x] Test allowed and blocked travel/action states.
- [x] Run final `npm run verify`: 28 modules checked and 45 tests passed.

**Gate:** No input path can erase an active encounter or damage enemies while paused; map navigation still works after a legitimate clear.

## Task 3: Correct unlock and payout contracts

**Files:** Modify `src/main.js`, `src/ui-main.js`, `src/save-schema.js` only if needed to recognize already-stored `val`; add/update `tests/progression.test.js`, `tests/save-schema.test.js`, `tests/storage.test.js`.

- [x] Use canonical `valerie` throughout the lounge and normalize stored `val` values without charging again.
- [x] Use one payout calculation for pause-quit, death, and victory.
- [x] Retain existing storage rollback coverage and document the interruption-window risk as deferred.
- [x] Run final `npm run verify`: 28 modules checked and 45 tests passed.

**Gate:** Val becomes selectable after one purchase, preexisting purchases are preserved, and all three run endings account for earned Chips consistently without duplicate payout in tested paths.

## Task 4: Characterize and correct retained relic behavior

**Files:** Inspect/modify `src/relics.js`, `src/rooms.js`, `src/combat.js`, `src/main.js`, and `src/input.js`; add `tests/relic-contracts.test.js` and a focused Val-piercing test if that behavior is retained.

- [x] Build the eight-relic behavior table and remove the stale `healing_pact` handler.
- [x] Add focused calculation and projectile-target tests.
- [x] Route retained Hollow Points and Blood Money effects through shared calculations; keep broader relic redesign for Phase 6.
- [x] Run final `npm run verify`: 28 modules checked and 45 tests passed.

**Gate:** Every retained relic has a verified behavior path and description; missing handlers/definitions are documented or rejected in development.

## Task 5: Complete Phase 1 evidence and handoff

**Files:** Update `docs/App Spec/PHASE_1_BASELINE.md`; create or restore `CODEBASE_HANDOFF.md` at an agreed path and fix its reference in `MVP_IMPLEMENTATION_PLAN.md` if needed. No gameplay feature additions.

- [x] Record the gameplay/cosmetic randomness inventory without replacing direct calls.
- [x] Record direct-state ownership and later refactor boundaries.
- [ ] Run the local-server browser smoke checklist; browser automation is blocked by its missing Chrome binary.
- [x] Record Phase 1-deferred bugs and systems.
- [x] Run final `npm run verify` and publish fresh evidence: 28 modules checked and 45 tests passed.

**Gate:** A basic run path has no known progression blocker, Phase 1 audit artifacts exist, current save behavior is understood, and no new design subsystem has begun.

## Phase 1 randomness inventory (initial)

Gameplay direct `Math.random()` appears in `src/map.js` (node types/connections), `src/rooms.js` (spawns/obstacles/shop shuffle), `src/enemies.js` (attacks/spawns/status), `src/combat.js` (rewards/blackjack), `src/input.js` (shots/character mechanics), and `src/main.js` (starting relic). `src/chest-rules.js` defaults to `Math.random` but accepts injected RNG. `src/render.js` uses cosmetic randomness. This is an inventory, not Phase 2 implementation.
