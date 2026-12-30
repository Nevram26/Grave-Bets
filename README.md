# Grave Bets!

Grave Bets! is a real-time top-down action roguelite set in the House: the casino where you go when you die owing. The player reads enemy patterns, aims with the mouse, dashes through danger, clears rooms, and chooses whether tempting wagers are worth the cost.

**The game is now made in Godot 4.8 and lives in [`godot/`](godot/README.md).** The original browser prototype (`index.html`, `src/`) is kept for reference until the Godot version fully replaces it; new work goes into Godot.

## What you can play today

| Area | In the game | Still to come |
|---|---|---|
| Characters | Luciano, Valerie, Buster, Silas and Roxanne, each with their own weapon | Unlocks |
| Enemies | Card Bat, Ghost Dealer, Dice Spider, Bouncer | The Regular (replaces the Dice Spider), Chip Stack, One-Armed Bandit, and staff for the other floors |
| Bosses | Pitboss Jenkins | The Card-Shark Sisters, the Centurion, Madam Aurelia, Midas Vance |
| Floors | The Slots. The other four reuse its rooms with their own colours, furniture and lamps | Rooms of their own |
| Risk | The pot, seven twists, three wagers, seven relics, drinks, armor markers, the Fountain of Misfortune | More variety |
| Between runs | Soul Chips, three upgrades, high scores, seeds, continue | |

## How a run works

1. Pick a character and a stage on the route map.
2. Clear connected rooms. Every fight you win feeds **the pot**.
3. Take the pot, or let it ride: it doubles, but the next fight gets a twist.
4. Fall with a pot on the table and you lose it, but get up again. Fall without one and the run ends.
5. Cash out at a cage, or go deeper. Chips last for the run. Soul Chips are kept.

The rule behind all of it: the player sees the stake, the condition and the payout **before** accepting a risk.

## Run it

Open `godot/project.godot` in Godot 4.8 and press F5. Controls, art and checks are in [godot/README.md](godot/README.md).

## Folders

| Folder | What it holds |
|---|---|
| `godot/` | The game |
| `docs/App Spec/` | Design, story and architecture |
| `index.html`, `src/`, `tests/`, `tools/` | The old browser prototype, for reference |

## Source of truth

Read the documents in [docs/App Spec](<docs/App Spec/README_CODEX_HANDOFF.md>) in this order:

1. [Game design](<docs/App Spec/GRAVE_BETS_GAME_DESIGN.md>)
2. [Story and tone](<docs/App Spec/STORY.md>)
3. [Architecture](<docs/App Spec/ARCHITECTURE_AND_REFACTOR.md>), Part 1
4. [Running and changing the game](godot/README.md)

AI agents: read [COLLAB.md](COLLAB.md) before changing anything.

The other documents there were written for the browser prototype and are kept as background.

If older material conflicts with these documents, the App Spec wins. In particular, the project is not grid-based or turn-based; D6 contact combat and cyclic suit-versus-suit damage are old ideas that were dropped.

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

## Browser prototype checks

There are no runtime package dependencies or build step.

```powershell
npm run verify
```

This checks JavaScript syntax and runs the Node test suite.

## The question the game has to answer

> Is it fun to voluntarily make combat harder because the wager is tempting?

Finish and polish the first floor before building more floors. Controller support, poker-hand builds and online features come later.
