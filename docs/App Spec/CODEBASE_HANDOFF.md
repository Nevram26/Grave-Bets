# Grave Bets! Codebase Handoff

**Snapshot:** Phase 1 stabilization.

The current implementation is a vanilla HTML/CSS/JavaScript Canvas prototype with a fixed-step simulation. `index.html` loads `src/main.js`, which orchestrates state, input, rooms, enemies, rendering, persistence, and overlays.

The App Spec documents in this directory are authoritative. Older root-level `README.md` and `DESIGN.md` describe historical grid/D6 and suit-counter directions and do not define current MVP requirements.

## Main areas

| Area | Files |
| --- | --- |
| Entry and loop | `index.html`, `src/main.js`, `src/fixed-step.js` |
| Mutable state and saves | `src/state.js`, `src/save-schema.js`, `src/storage.js` |
| Combat | `src/input.js`, `src/combat.js`, `src/combat-rules.js`, `src/enemies.js`, `src/projectiles.js`, `src/suits.js` |
| Progression and room flow | `src/map.js`, `src/rooms.js`, `src/chest-rules.js`, `src/characters.js`, `src/relics.js`, `src/data.js` |
| Presentation | `src/render.js`, `src/hud.js`, `src/ui.js`, `src/ui-main.js`, `styles.css` |
| Phase 1 rule boundaries | `src/map-rules.js`, `src/input-rules.js`, `src/progression-rules.js`, `src/projectile-rules.js` |

## Phase 1 result

The prototype now blocks map travel before the room clear, blocks combat input outside an active unpaused run, normalizes Val’s old unlock ID, unifies run payout calculation, aligns retained relic effects with their descriptions, and prevents one piercing projectile from repeatedly hitting a single spawned enemy.

Read [PHASE_1_BASELINE.md](PHASE_1_BASELINE.md) for the pre-Phase-2 randomness inventory, direct-state audit, test boundaries, deferred risks, and manual smoke checklist. Read [PHASE_2_BASELINE.md](PHASE_2_BASELINE.md) for the deterministic RNG service, stream ownership, debug seed controls, persistence contract, and manual reproduction check. Do not introduce new gambling or content systems without preserving those RNG boundaries.
