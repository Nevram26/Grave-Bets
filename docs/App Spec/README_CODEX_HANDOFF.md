# Grave Bets: Documentation Index

Use these documents in this order:

1. `GRAVE_BETS_GAME_DESIGN.md`: game rules, scope, and what is built today.
2. `STORY.md`: the world, the characters, the bosses, the ending and the tone.
3. `../../godot/README.md`: how to run, change and test the game.

Older background, written for the browser prototype:

4. `ARCHITECTURE_AND_REFACTOR.md`: Part 1 is current and describes the Godot code. Part 2 is the old browser plan.
5. `CONTENT_SCHEMA.md`: what each kind of content needs.
6. `MVP_IMPLEMENTATION_PLAN.md`: the original staged plan.
7. `TESTING_AND_ACCEPTANCE.md`: completion gates.
8. `CODEBASE_HANDOFF.md`: a map of the browser code.

## Conflict Rule

If a historical plan describes:
- grid movement;
- turn/step combat;
- contact-triggered D6 combat;
- suits as an elemental damage cycle;

and it conflicts with these documents, **these documents win**.

## Current Direction

Grave Bets is a:
- real-time;
- top-down;
- deliberate;
- bullet-hell-ish;
- grim gambling-risk roguelite;
- played on PC, built in Godot 4.8 (`godot/`).

The HTML/CSS/JavaScript Canvas version is a reference prototype only.

## MVP Rule

Do not expand to all characters/floors before the one-character MVP proves that:

> voluntarily making combat harder because the wager is tempting is genuinely fun.
