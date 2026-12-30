# Working on Grave Bets: rules for AI agents

Read this before you change anything. If something Marven says in the chat conflicts with this file, the chat wins.

## Read first

1. [README.md](README.md): what the game is and what is built.
2. [Game design](<docs/App Spec/GRAVE_BETS_GAME_DESIGN.md>) and [story and tone](<docs/App Spec/STORY.md>): what it should become.
3. [Architecture](<docs/App Spec/ARCHITECTURE_AND_REFACTOR.md>), Part 1: how the Godot code fits together.
4. [godot/README.md](godot/README.md): running it, changing art, running the checks.

Parts of these are older than the code. When a document and the code disagree about what is **built**, trust the code and say so.

## Do

**Before you start**
- Do exactly what was asked. If a request changes the look or the rules of the game, agree on it first, then build.
- Run `git status`. Uncommitted work may belong to someone else or to another agent working at the same time. Leave it alone.
- Check that you are on the right branch and up to date with `origin/main`.

**Code**
- Put all new work in `godot/`.
- Put numbers and content in `data.gd`, and the rules of a run in `run_state.gd`, which holds no nodes so tests can run it.
- Use `run.rng("label")` for anything random that affects play. Plain `randf()` is for looks and sound only.
- When the saved data changes, raise `VERSION` in `save.gd`, upgrade old saves, and test it.
- Reuse what is there and make the smallest change that works.
- Give every attack a warning that is easy to see on every floor's colours.

**Art**
- Keep it grim and rotten: decay, dried blood, bone, murky light.
- Use only the colours in `Data.PAL`, one pixel size, a 1 px dark outline, and light from the upper left.
- Base human-like characters on Luciano: about 40 px tall, short and solid, face in shadow with two glowing eyes,
  mostly dark with one bright colour. Bosses are about 100 px tall.
- Keep monsters monstrous. Not everything should look like a person.
- Draw real hands with fingers and a thumb. Keep each limb one shape from shoulder to hand, with the shoulder tucked under the clothes.
- Draw every animation frame fresh from a jointed skeleton. Give deaths in-between frames.
- Show still pictures first, then animate what is approved, then put it in the game.

**Before you say it is done**
- Run both checks below, then look at the result. Checks have passed while enemies floated above their shadows.
- Report what failed, what you skipped, and what you did not look at.

## Don't

**Git**
- Don't commit or push unless asked. Being asked once does not cover the next time.
- Don't add AI credit anywhere: no `Co-Authored-By`, no "Generated with", no session links.
- Don't force-push, or throw away changes you did not make.
- Don't commit `output/`, `.godot/`, `__pycache__/`, or anything with a password, key or email address in it.

**Code**
- Don't add features to the browser version (`index.html`, `src/`). It is there for reference. Ask before deleting it.
- Don't suggest moving back to the browser, or to another engine.
- Don't let drawing or menu code decide hits, wagers, payouts or random results.
- Don't put the same number in two places.
- Don't add libraries, add-ons or new layers of code for something that might be needed later.

**Art**
- Don't put unapproved art in the game, or overwrite approved art without asking.
- Don't run `make_sprites.py`, `export_house.py` or `figures/export.py` without checking first: they **overwrite hand edits**.
- Don't cut a picture into parts and slide them around. Limbs come off.
- Don't draw fists as balls, let elbows flip between frames, or cover a face with an arm, weapon or hair.
- Don't make it cute, or so detailed that it stops matching the rooms.

**Marven's computer**
- Don't open lots of game windows. Use `--headless`, or one window at a time for screenshots.
- Don't close Godot or Pixelorama windows you did not open.
- Don't send project details or personal information to outside services.

## Checks

Run these from the repository root:

```powershell
godot --headless --path godot --import                  # after adding or redrawing files
godot --headless --path godot --script tests/rules.gd
godot --headless --path godot --script tests/play.gd --fixed-fps 60 -- seed=a god who=luciano
```

- `who=` picks the hero: `luciano`, `valerie`, `buster`, `silas` or `roxanne`. If you change combat, run all five.
- The bot gives up after 12 minutes of game time and reports `STALLED`. The three close-range heroes can hit that limit
  on a full run. If it was still winning, try another seed or add `from=6` to start near the boss.
- `SCRIPT ERROR` and `FAIL` are real problems. "Resources still in use at exit" is not.
- The tests use their own save files, so they never touch the player's.

## How to write to Marven

Short, plain words. Say what changed, what to look at, and what still needs a decision. When there is a choice, recommend one.

## Commit messages

One short line in the style already used: `feat:`, `fix:`, `docs:`, `refactor:`, `test:` or `chore:`, then what changed for the player
or reader. Keep unrelated changes in separate commits.
