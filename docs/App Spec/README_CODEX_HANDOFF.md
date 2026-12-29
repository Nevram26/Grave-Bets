# Grave Bets — Codex Handoff Index

Use these documents in this order:

1. `GRAVE_BETS_GAME_DESIGN.md` — authoritative game rules and scope.
2. `ARCHITECTURE_AND_REFACTOR.md` — how to evolve the existing Canvas codebase safely.
3. `CONTENT_SCHEMA.md` — data contracts for characters, weapons, wagers, relics, rooms, etc.
4. `MVP_IMPLEMENTATION_PLAN.md` — staged implementation order.
5. `TESTING_AND_ACCEPTANCE.md` — objective completion gates.

## Conflict Rule

If an older `README.md`, `DESIGN.md`, or historical plan describes:
- grid movement;
- turn/step combat;
- contact-triggered D6 combat;
- suits as an elemental damage cycle;

and it conflicts with these documents, **these documents win**.

## Current Direction

Grave Bets is a:
- built in Godot 4.8 (`godot/`), decided 2026-12-29;
- real-time;
- top-down;
- deliberate;
- bullet-hell-ish;
- gambling-risk roguelite;
- played on PC.

The HTML/CSS/JavaScript Canvas version is a reference prototype only.

## MVP Rule

Do not expand to all characters/floors before the one-character MVP proves that:

> voluntarily making combat harder because the wager is tempting is genuinely fun.
