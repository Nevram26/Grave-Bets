# Grave Bets!

Grave Bets! is a real-time top-down action roguelite set in a cursed casino-dungeon. The player reads enemy patterns, aims with the mouse, dashes through danger, clears rooms, and chooses whether tempting wagers are worth the cost.

**The game is now made in Godot 4.8 and lives in [`godot/`](godot/README.md).** The original browser prototype (`index.html`, `src/`) is kept for reference until the Godot version fully replaces it; new work goes into Godot.

## Current direction

The authoritative product direction is a deliberate, bullet-hell-ish gambling-risk game:

- Continuous WASD movement and mouse-facing combat.
- Room-based encounters, telegraphed attacks, and a universal dash.
- Optional risk: players should see a wager's stake, condition, payout, and failure before accepting it.
- Chips are the run currency; Soul Chips are persistent Executive Lounge progression.
- A run should eventually ask the player to cash out safely or continue for a larger, riskier reward.
- The MVP is one polished character, one biome, 3–5 enemy types, one boss, a branching map, treasure, shop, Danger Room, wagers, and local scoring.

The current prototype contains more legacy content than the MVP needs. It remains useful as a refactoring base, not as the source of future design requirements.

## Source of truth

Read the documents in [docs/App Spec](<docs/App Spec/README_CODEX_HANDOFF.md>) in this order:

1. [Game design](<docs/App Spec/GRAVE_BETS_GAME_DESIGN.md>)
2. [Architecture and refactor guidance](<docs/App Spec/ARCHITECTURE_AND_REFACTOR.md>)
3. [Content schema](<docs/App Spec/CONTENT_SCHEMA.md>)
4. [MVP implementation plan](<docs/App Spec/MVP_IMPLEMENTATION_PLAN.md>)
5. [Testing and acceptance](<docs/App Spec/TESTING_AND_ACCEPTANCE.md>)
6. [Current codebase handoff](<docs/App Spec/CODEBASE_HANDOFF.md>)

If older material conflicts with these documents, the App Spec wins. In particular, the project is not grid-based or turn-based; D6 contact combat and cyclic suit-versus-suit damage are legacy concepts scheduled for replacement rather than current requirements.

## Run the browser prototype

Use a local HTTP server from the repository root so browser modules and `localStorage` behave normally:

```powershell
python -m http.server 8000
```

Then open `http://localhost:8000`.

The current prototype uses:

- Move: WASD or arrow keys
- Aim and primary attack: mouse and left click
- Dash: Space
- Active ability or contextual interaction: E
- Map: Tab
- Pause: Escape
- Prototype reset: R

These bindings will evolve toward the configurable semantic input model described in the App Spec. Controller support is post-MVP.

## Browser prototype checks

There are no runtime package dependencies or build step.

```powershell
npm run verify
```

This checks JavaScript syntax and runs the Node test suite. Browser playtesting remains required for movement feel, telegraph readability, economy pressure, and wager clarity.

## MVP boundary

Do not expand all five characters or all five floors until the one-character MVP establishes the core question:

> Is it fun to voluntarily make combat harder because the wager is tempting?

Post-MVP work includes controller support, a broader roster, more biomes, poker-hand build synergies, online features, and larger narrative systems.
