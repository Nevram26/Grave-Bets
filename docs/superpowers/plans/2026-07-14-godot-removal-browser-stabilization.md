# Godot Removal and Browser Stabilization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove the abandoned Godot port, stabilize the browser game's combat, saves, and timing, and turn Sunk-Cost Chests into an escalating player-controlled wager.

**Architecture:** Keep the existing vanilla Canvas and ES-module application. Add small pure rule modules for combat, chests, save normalization, and fixed-step timing, then leave DOM rendering and state orchestration in the current modules.

**Tech Stack:** HTML5 Canvas, vanilla JavaScript ES modules, browser `localStorage`, Node.js built-in `node:test` and `node:assert/strict`, npm scripts with no runtime dependencies.

## Global Constraints

- The current real-time browser action roguelite is authoritative; do not restore the older grid/D6 direction from `README.md` or `DESIGN.md`.
- Remove the complete Godot port with a normal deletion commit; do not rewrite Git history.
- Keep `index.html`, `styles.css`, `src/`, `README.md`, and `DESIGN.md` unless a task below explicitly names a narrow modification.
- Use `schemaVersion: 1` for both meta saves and active-run snapshots.
- Keep existing local-storage keys `graveBetsSave` and `graveBetsRun<slot>`.
- Use a fixed simulation step of `1000 / 60` milliseconds, clamp frame elapsed time to 250 milliseconds, and run at most eight simulation steps per rendered frame.
- Sunk-Cost Chest paid re-spins cost `10 * 2^paidRespinCount` Gold.
- Free re-spins are consumed first and do not increase `paidRespinCount`.
- Do not add runtime dependencies or a JavaScript framework.
- Use tests first for every behavior change and commit after every task.

---

## File Structure

### Remove

- `.godot/`: generated Godot editor and shader caches.
- `project.godot`: Godot project entry point.
- `autoloads/`: abandoned GDScript state/data port.
- `resources/`: abandoned Godot character resources.
- `scenes/`: abandoned Godot scene.
- `scripts/`: abandoned GDScript controllers.
- `theme/`: abandoned Godot theme resource.
- `icon.svg` and `icon.svg.import`: Godot-only icon artifacts.

### Create

- `package.json`: dependency-free verification commands.
- `tools/check-syntax.mjs`: cross-platform syntax checker for `src/*.js`.
- `src/combat-rules.js`: pure damage and blackjack outcomes.
- `src/random.js`: injectable gameplay random selection.
- `src/chest-rules.js`: pure chest offer, quote, re-spin, and resolution rules.
- `src/save-schema.js`: save creation, normalization, migration, and restoration.
- `src/fixed-step.js`: fixed-step simulation accumulator.
- `tests/combat-rules.test.js`: combat regression coverage.
- `tests/chest-rules.test.js`: Sunk-Cost Chest coverage.
- `tests/save-schema.test.js`: versioned save and migration coverage.
- `tests/fixed-step.test.js`: refresh-rate and catch-up coverage.

### Modify

- `src/state.js`: export a factory for fresh, independent default state.
- `src/combat.js`: consume pure combat outcomes and report persistence failures.
- `src/rooms.js`: integrate the chest state machine with the current room/UI flow.
- `src/storage.js`: retain `localStorage` as an adapter around versioned pure functions.
- `src/ui.js`: report run-save failure and avoid reloading after a failed save.
- `src/main.js`: wire save results, chest walk-away, and fixed-step timing.
- `index.html`: add the chest Walk Away command.
- `styles.css`: style the Walk Away command consistently with the existing chest controls.

---

### Task 1: Remove the Complete Godot Port

**Files:**
- Delete: `.godot/`
- Delete: `project.godot`
- Delete: `autoloads/`
- Delete: `resources/`
- Delete: `scenes/`
- Delete: `scripts/`
- Delete: `theme/`
- Delete: `icon.svg`
- Delete: `icon.svg.import`

**Interfaces:**
- Consumes: The current Git tree at commit `bf38474` or its descendant.
- Produces: A browser-only current tree; no runtime interface changes.

- [ ] **Step 1: Record the exact tracked Godot paths**

Run:

```powershell
git ls-files -- '.godot/**' 'project.godot' 'autoloads/**' 'resources/**' 'scenes/**' 'scripts/**' 'theme/**' 'icon.svg' 'icon.svg.import'
```

Expected: output contains only the Godot paths approved in the design.

- [ ] **Step 2: Delete the approved paths through Git**

Run:

```powershell
git rm -r -- .godot autoloads resources scenes scripts theme
git rm -- project.godot icon.svg icon.svg.import
```

Expected: Git stages deletion of every listed path and does not stage `src/`, `index.html`, or `styles.css`.

- [ ] **Step 3: Verify the removal boundary**

Run:

```powershell
$remaining = git ls-files -- '.godot/**' 'project.godot' 'autoloads/**' 'resources/**' 'scenes/**' 'scripts/**' 'theme/**' 'icon.svg' 'icon.svg.import'
if ($remaining) { throw "Godot paths remain tracked: $remaining" }
$browserDeletes = git diff --cached --name-only --diff-filter=D -- index.html styles.css src README.md DESIGN.md
if ($browserDeletes) { throw "Browser files were staged for deletion: $browserDeletes" }
"Godot paths removed; browser files preserved"
```

Expected: `Godot paths removed; browser files preserved`.

- [ ] **Step 4: Commit the cleanup**

```powershell
git commit -m "chore: remove abandoned Godot port"
```

Expected: one deletion-only commit with no browser source changes.

---

### Task 2: Add the Dependency-Free Verification Harness

**Files:**
- Create: `package.json`
- Create: `tools/check-syntax.mjs`

**Interfaces:**
- Consumes: Node.js available as `node` and npm available as `npm`.
- Produces: `npm test`, `npm run check`, and `npm run verify`.

- [ ] **Step 1: Create the npm manifest**

Create `package.json`:

```json
{
  "name": "grave-bets",
  "private": true,
  "type": "module",
  "scripts": {
    "test": "node --test",
    "check": "node tools/check-syntax.mjs",
    "verify": "npm run check && npm test"
  }
}
```

- [ ] **Step 2: Create the cross-platform syntax checker**

Create `tools/check-syntax.mjs`:

```javascript
import { readdirSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const srcDir = fileURLToPath(new URL('../src/', import.meta.url));
const files = readdirSync(srcDir, { withFileTypes: true })
  .filter((entry) => entry.isFile() && entry.name.endsWith('.js'))
  .map((entry) => join(srcDir, entry.name))
  .sort();

let failed = false;
for (const file of files) {
  const result = spawnSync(process.execPath, ['--check', file], {
    stdio: 'inherit',
  });
  if (result.status !== 0) failed = true;
}

if (failed) process.exitCode = 1;
else console.log(`Checked ${files.length} JavaScript modules.`);
```

- [ ] **Step 3: Run the baseline verification**

Run:

```powershell
npm run verify
```

Expected: syntax checking succeeds and `node --test` reports zero failing tests.

- [ ] **Step 4: Commit the harness**

```powershell
git add package.json tools/check-syntax.mjs
git commit -m "test: add dependency-free verification harness"
```

---

### Task 3: Fix Boss Damage and Roxanne Blackjack

**Files:**
- Create: `src/combat-rules.js`
- Create: `tests/combat-rules.test.js`
- Modify: `src/combat.js:1-53`

**Interfaces:**
- Consumes: no earlier gameplay interface.
- Produces:
  - `applyDamage(currentHp: number, damage: number): { hp: number, killed: boolean }`
  - `resolveBlackjack(total: number): { total: number, outcome: 'pending' | 'blackjack' | 'bust' }`

- [ ] **Step 1: Write failing combat-rule tests**

Create `tests/combat-rules.test.js`:

```javascript
import test from 'node:test';
import assert from 'node:assert/strict';
import { applyDamage, resolveBlackjack } from '../src/combat-rules.js';

test('nonlethal damage preserves remaining HP', () => {
  assert.deepEqual(applyDamage(20, 7), { hp: 13, killed: false });
});

test('lethal damage clamps HP at zero', () => {
  assert.deepEqual(applyDamage(5, 9), { hp: 0, killed: true });
});

test('blackjack below 21 remains pending', () => {
  assert.deepEqual(resolveBlackjack(20), { total: 20, outcome: 'pending' });
});

test('blackjack at exactly 21 succeeds and resets', () => {
  assert.deepEqual(resolveBlackjack(21), { total: 0, outcome: 'blackjack' });
});

test('blackjack above 21 busts and resets', () => {
  assert.deepEqual(resolveBlackjack(22), { total: 0, outcome: 'bust' });
});
```

- [ ] **Step 2: Run the tests and confirm the missing-module failure**

Run:

```powershell
node --test tests/combat-rules.test.js
```

Expected: FAIL with `ERR_MODULE_NOT_FOUND` for `src/combat-rules.js`.

- [ ] **Step 3: Implement the pure combat rules**

Create `src/combat-rules.js`:

```javascript
export function applyDamage(currentHp, damage) {
  const safeHp = Number.isFinite(currentHp) ? currentHp : 0;
  const safeDamage = Number.isFinite(damage) ? Math.max(0, damage) : 0;
  const hp = Math.max(0, safeHp - safeDamage);
  return { hp, killed: hp === 0 };
}

export function resolveBlackjack(total) {
  if (total === 21) return { total: 0, outcome: 'blackjack' };
  if (total > 21) return { total: 0, outcome: 'bust' };
  return { total, outcome: 'pending' };
}
```

- [ ] **Step 4: Run the pure tests**

Run:

```powershell
node --test tests/combat-rules.test.js
```

Expected: 5 tests pass and 0 fail.

- [ ] **Step 5: Integrate blackjack outcomes**

Add this import to `src/combat.js`:

```javascript
import { applyDamage, resolveBlackjack } from './combat-rules.js';
```

Replace `procRoxanneBlackjack` with:

```javascript
export function procRoxanneBlackjack(state, logBust = true) {
  const p = state.player;
  const qs = p.quirkState;
  const gainMultiplier = qs.roxanneDoubleDown > 0 ? 2 : 1;
  const gain = Math.ceil(Math.random() * 10) * gainMultiplier;
  const result = resolveBlackjack((qs.blackjack || 0) + gain);
  qs.blackjack = result.total;

  if (result.outcome === 'blackjack') {
    for (const enemy of [...state.enemies]) {
      if (Math.hypot(enemy.x - p.x, enemy.y - p.y) >= 200) continue;
      enemy.hp -= 3;
      state.visualEffects.push({
        x: enemy.x,
        y: enemy.y,
        radius: 10,
        alpha: 0.9,
      });
      if (enemy.hp <= 0) {
        state.player.gold += Math.floor(Math.random() * 11) + 5;
        const index = state.enemies.indexOf(enemy);
        if (index !== -1) state.enemies.splice(index, 1);
      }
    }
    updateUI();
  } else if (result.outcome === 'bust') {
    qs.bustTimer = 180;
    if (logBust) addLog('BLACKJACK BUST! Silenced for 3s.', 'lose');
  }
}
```

- [ ] **Step 6: Integrate normal melee boss damage**

Replace the first line inside `meleeKill` that immediately defeats `state.boss` with:

```javascript
  if (target === state.boss) {
    const result = applyDamage(target.hp, dmg);
    target.hp = result.hp;
    if (result.killed) {
      defeatBoss(state);
    } else {
      addLog(`\uD83D\uDCA5 ${msg} Boss HP: ${target.hp}/${target.maxHp}`, 'info');
    }
    return;
  }
```

- [ ] **Step 7: Verify combat rules and syntax**

Run:

```powershell
npm run verify
```

Expected: 5 tests pass, 0 fail, and every `src/*.js` file passes syntax checking.

- [ ] **Step 8: Commit the combat fixes**

```powershell
git add src/combat-rules.js src/combat.js tests/combat-rules.test.js
git commit -m "fix: correct boss damage and blackjack outcomes"
```

---

### Task 4: Implement the Sunk-Cost Chest State Machine and UI

**Files:**
- Create: `src/random.js`
- Create: `src/chest-rules.js`
- Create: `tests/chest-rules.test.js`
- Modify: `src/rooms.js:1-20, 171-227, 255-261`
- Modify: `src/main.js:11, 425-426`
- Modify: `index.html:84-94`
- Modify: `styles.css:241-302`

**Interfaces:**
- Consumes: `state.runFreeRespins`, `state.player.gold`, and `RELICS`.
- Produces:
  - `pickRandom(items: Array, rng?: () => number): unknown`
  - `openChest(chest, relics, rng?): chest`
  - `getRespinQuote(chest, relics, freeRespins, gold): quote`
  - `respinChest({ chest, relics, freeRespins, gold, rng? }): result`
  - `resolveChest(chest, choice: 'take' | 'walk'): result`
  - `walkAwayChest(): void` from `src/rooms.js`

- [ ] **Step 1: Write failing chest-rule tests**

Create `tests/chest-rules.test.js`:

```javascript
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  getRespinQuote,
  openChest,
  resolveChest,
  respinChest,
} from '../src/chest-rules.js';

const relics = [
  { id: 'coin', name: 'Coin' },
  { id: 'cards', name: 'Cards' },
  { id: 'dice', name: 'Dice' },
  { id: 'chip', name: 'Chip' },
  { id: 'crown', name: 'Crown' },
];

test('opening records the initial offer', () => {
  const chest = openChest({ used: false }, relics, () => 0);
  assert.equal(chest.offeredRelic.id, 'coin');
  assert.deepEqual(chest.seenRelicIds, ['coin']);
  assert.equal(chest.paidRespinCount, 0);
});

test('a free respin replaces but does not grant the offer', () => {
  const chest = openChest({ used: false }, relics, () => 0);
  const result = respinChest({
    chest,
    relics,
    freeRespins: 1,
    gold: 100,
    rng: () => 0,
  });
  assert.equal(result.ok, true);
  assert.equal(result.chest.offeredRelic.id, 'cards');
  assert.deepEqual(result.chest.seenRelicIds, ['coin', 'cards']);
  assert.equal(result.freeRespins, 0);
  assert.equal(result.gold, 100);
  assert.equal(result.chest.paidRespinCount, 0);
  assert.equal(result.acceptedRelic, null);
});

test('paid respin costs double after each paid use', () => {
  let chest = openChest({ used: false }, relics, () => 0);
  let gold = 200;
  for (const expectedCost of [10, 20, 40, 80]) {
    const result = respinChest({
      chest,
      relics,
      freeRespins: 0,
      gold,
      rng: () => 0,
    });
    assert.equal(result.cost, expectedCost);
    chest = result.chest;
    gold = result.gold;
  }
  assert.equal(gold, 50);
  assert.equal(chest.paidRespinCount, 4);
});

test('insufficient gold leaves chest and currency unchanged', () => {
  const chest = openChest({ used: false }, relics, () => 0);
  const result = respinChest({
    chest,
    relics,
    freeRespins: 0,
    gold: 9,
    rng: () => 0,
  });
  assert.equal(result.ok, false);
  assert.equal(result.reason, 'insufficient-gold');
  assert.equal(result.gold, 9);
  assert.deepEqual(result.chest, chest);
});

test('exhausted offers disable respinning', () => {
  const chest = {
    used: false,
    offeredRelic: relics[2],
    seenRelicIds: relics.map((relic) => relic.id),
    paidRespinCount: 2,
  };
  assert.deepEqual(getRespinQuote(chest, relics, 0, 100), {
    allowed: false,
    reason: 'exhausted',
    cost: 40,
    usesFree: false,
  });
});

test('taking resolves with one accepted relic', () => {
  const chest = openChest({ used: false }, relics, () => 0);
  const result = resolveChest(chest, 'take');
  assert.equal(result.ok, true);
  assert.equal(result.chest.used, true);
  assert.equal(result.acceptedRelic.id, 'coin');
});

test('walking away resolves without a relic', () => {
  const chest = openChest({ used: false }, relics, () => 0);
  const result = resolveChest(chest, 'walk');
  assert.equal(result.ok, true);
  assert.equal(result.chest.used, true);
  assert.equal(result.acceptedRelic, null);
});
```

- [ ] **Step 2: Run the tests and confirm the missing-module failure**

Run:

```powershell
node --test tests/chest-rules.test.js
```

Expected: FAIL with `ERR_MODULE_NOT_FOUND` for `src/chest-rules.js`.

- [ ] **Step 3: Implement deterministic random selection**

Create `src/random.js`:

```javascript
export function randomIndex(length, rng = Math.random) {
  if (!Number.isInteger(length) || length <= 0) {
    throw new RangeError('length must be a positive integer');
  }
  const value = rng();
  if (!Number.isFinite(value) || value < 0 || value >= 1) {
    throw new RangeError('rng must return a number from 0 up to, but not including, 1');
  }
  return Math.floor(value * length);
}

export function pickRandom(items, rng = Math.random) {
  if (!Array.isArray(items) || items.length === 0) {
    throw new RangeError('items must be a non-empty array');
  }
  return items[randomIndex(items.length, rng)];
}
```

- [ ] **Step 4: Implement the pure chest rules**

Create `src/chest-rules.js`:

```javascript
import { pickRandom } from './random.js';

export const BASE_RESPIN_COST = 10;

function unseenRelics(chest, relics) {
  const seen = new Set(chest.seenRelicIds || []);
  return relics.filter((relic) => !seen.has(relic.id));
}

export function openChest(chest, relics, rng = Math.random) {
  if (!chest || chest.used) throw new Error('cannot open a resolved chest');
  if (chest.offeredRelic) {
    const seenRelicIds = chest.seenRelicIds?.length
      ? [...chest.seenRelicIds]
      : [chest.offeredRelic.id];
    return {
      ...chest,
      seenRelicIds,
      paidRespinCount: chest.paidRespinCount || 0,
    };
  }
  const offeredRelic = { ...pickRandom(relics, rng) };
  return {
    ...chest,
    offeredRelic,
    seenRelicIds: [offeredRelic.id],
    paidRespinCount: 0,
  };
}

export function getRespinQuote(chest, relics, freeRespins, gold) {
  const paidRespinCount = chest?.paidRespinCount || 0;
  const cost = BASE_RESPIN_COST * (2 ** paidRespinCount);
  if (!chest || chest.used) {
    return { allowed: false, reason: 'resolved', cost, usesFree: false };
  }
  if (unseenRelics(chest, relics).length === 0) {
    return { allowed: false, reason: 'exhausted', cost, usesFree: false };
  }
  if (freeRespins > 0) {
    return { allowed: true, reason: null, cost: 0, usesFree: true };
  }
  if (gold < cost) {
    return {
      allowed: false,
      reason: 'insufficient-gold',
      cost,
      usesFree: false,
    };
  }
  return { allowed: true, reason: null, cost, usesFree: false };
}

export function respinChest({
  chest,
  relics,
  freeRespins,
  gold,
  rng = Math.random,
}) {
  const quote = getRespinQuote(chest, relics, freeRespins, gold);
  if (!quote.allowed) {
    return {
      ok: false,
      reason: quote.reason,
      cost: quote.cost,
      chest,
      freeRespins,
      gold,
      acceptedRelic: null,
    };
  }

  const offeredRelic = { ...pickRandom(unseenRelics(chest, relics), rng) };
  return {
    ok: true,
    reason: null,
    cost: quote.cost,
    chest: {
      ...chest,
      offeredRelic,
      seenRelicIds: [...(chest.seenRelicIds || []), offeredRelic.id],
      paidRespinCount: (chest.paidRespinCount || 0) + (quote.usesFree ? 0 : 1),
    },
    freeRespins: freeRespins - (quote.usesFree ? 1 : 0),
    gold: gold - quote.cost,
    acceptedRelic: null,
  };
}

export function resolveChest(chest, choice) {
  if (!chest || chest.used) {
    return { ok: false, reason: 'resolved', chest, acceptedRelic: null };
  }
  if (choice !== 'take' && choice !== 'walk') {
    throw new RangeError('choice must be take or walk');
  }
  return {
    ok: true,
    reason: null,
    chest: { ...chest, used: true },
    acceptedRelic: choice === 'take' ? chest.offeredRelic : null,
  };
}
```

- [ ] **Step 5: Run the chest-rule tests**

Run:

```powershell
node --test tests/chest-rules.test.js
```

Expected: 7 tests pass and 0 fail.

- [ ] **Step 6: Integrate chest rules in `rooms.js`**

Replace the old random relic picker import/use with:

```javascript
import {
  getRespinQuote,
  openChest,
  resolveChest,
  respinChest as rollChest,
} from './chest-rules.js';
```

Replace `showChestPanel`, `takeChestRelic`, and `respinChestRelic`, then add `walkAwayChest`:

```javascript
export function showChestPanel() {
  const panel = document.getElementById('chest-panel');
  const display = document.getElementById('chest-relic-display');
  const respinBtn = document.getElementById('chest-respin-btn');
  const costLabel = document.getElementById('chest-respin-cost');
  const relic = state.chest.offeredRelic;
  display.innerHTML = `
    <span class="relic-emoji">${relic.emoji}</span>
    <span class="relic-name">${relic.name}</span>
    <span class="relic-desc">${relic.desc}</span>
  `;

  const quote = getRespinQuote(
    state.chest,
    RELICS,
    state.runFreeRespins,
    state.player.gold,
  );
  respinBtn.disabled = !quote.allowed;
  if (quote.usesFree) {
    costLabel.textContent = `Free re-spins left: ${state.runFreeRespins}`;
  } else if (quote.reason === 'exhausted') {
    costLabel.textContent = 'Every relic has been offered';
  } else if (quote.reason === 'insufficient-gold') {
    costLabel.textContent = `Need ${quote.cost} Gold to re-spin`;
  } else {
    costLabel.textContent = `Next re-spin: ${quote.cost} Gold`;
  }
  panel.style.display = 'flex';
}

export function takeChestRelic() {
  const result = resolveChest(state.chest, 'take');
  if (!result.ok) return;
  state.chest = result.chest;
  const relic = result.acceptedRelic;
  state.player.relics.push(relic.id);
  applyRelicEffect(relic.id);
  addLog(`Took ${relic.emoji} ${relic.name}!`, 'win');
  document.getElementById('chest-panel').style.display = 'none';
  updateUI();
}

export function respinChestRelic() {
  const result = rollChest({
    chest: state.chest,
    relics: RELICS,
    freeRespins: state.runFreeRespins,
    gold: state.player.gold,
  });
  if (!result.ok) return;
  state.chest = result.chest;
  state.runFreeRespins = result.freeRespins;
  state.player.gold = result.gold;
  addLog(`Re-spun for ${result.cost} Gold.`, 'info');
  showChestPanel();
  updateUI();
}

export function walkAwayChest() {
  const result = resolveChest(state.chest, 'walk');
  if (!result.ok) return;
  state.chest = result.chest;
  addLog('Walked away from the chest.', 'info');
  document.getElementById('chest-panel').style.display = 'none';
  updateUI();
}
```

In `handleInteract`, replace the old initial picker assignment with:

```javascript
    if (!chest.offeredRelic) {
      state.chest = openChest(chest, RELICS);
    }
```

- [ ] **Step 7: Add and wire the Walk Away button**

Add this button after `chest-respin-btn` in `index.html`:

```html
<button id="chest-walk-btn" class="chest-btn walk-btn">Walk Away</button>
```

Add to `styles.css`:

```css
.chest-btn.walk-btn {
  background: #020d11;
  border-color: #6b7280;
  color: #d1d5db;
}

.chest-btn.walk-btn:hover {
  background: #1f2937;
  border-color: #9ca3af;
  color: #fff;
}
```

Update the `src/main.js` room import:

```javascript
import {
  generateRoom,
  applyRelicEffect,
  takeChestRelic,
  respinChestRelic,
  walkAwayChest,
} from './rooms.js';
```

Add the listener beside the existing chest listeners:

```javascript
document.getElementById('chest-walk-btn').addEventListener('click', walkAwayChest);
```

- [ ] **Step 8: Verify the chest slice**

Run:

```powershell
npm run verify
```

Expected: 12 tests pass, 0 fail, and syntax checking succeeds.

Manual check: open a Treasure node, use free and paid re-spins, confirm offers do not repeat, confirm cost doubles, confirm no relic appears in the HUD until Take is clicked, and confirm Walk Away resolves the chest.

- [ ] **Step 9: Commit the chest mechanic**

```powershell
git add src/random.js src/chest-rules.js src/rooms.js src/main.js tests/chest-rules.test.js index.html styles.css
git commit -m "feat: rebuild Sunk-Cost Chest wagering"
```

---

### Task 5: Add Versioned Save Creation, Migration, and Restoration

**Files:**
- Create: `src/save-schema.js`
- Create: `tests/save-schema.test.js`
- Modify: `src/state.js:1,157`
- Modify: `src/storage.js:1-159`
- Modify: `src/ui.js:1-27`
- Modify: `src/main.js:17,182-199,328-334,336-415,436`
- Modify: `src/combat.js:55-84`

**Interfaces:**
- Consumes: fresh state objects from `createInitialState()`.
- Produces:
  - `createMetaDefaults(): MetaSaveV1`
  - `normalizeMeta(raw): MetaSaveV1`
  - `createRunSnapshot(state, now?): RunSnapshotV1`
  - `normalizeRunSnapshot(raw): RunSnapshotV1`
  - `restoreRunSnapshot(state, snapshot): void`
  - Storage adapters returning `{ ok: true, value }` or `{ ok: false, error }`.

- [ ] **Step 1: Export a fresh state factory**

In `src/state.js`, replace the opening line:

```javascript
export const state = {
```

with:

```javascript
export function createInitialState() {
  return {
```

Replace the final `};` with:

```javascript
  };
}

export const state = createInitialState();
```

Do not change the object literal's existing fields or values.

- [ ] **Step 2: Write failing save-schema tests**

Create `tests/save-schema.test.js`:

```javascript
import test from 'node:test';
import assert from 'node:assert/strict';
import { createInitialState } from '../src/state.js';
import {
  createMetaDefaults,
  createRunSnapshot,
  normalizeMeta,
  normalizeRunSnapshot,
  restoreRunSnapshot,
} from '../src/save-schema.js';

test('state factory returns independent nested state', () => {
  const first = createInitialState();
  const second = createInitialState();
  first.player.relics.push('coin');
  assert.deepEqual(second.player.relics, []);
});

test('version 1 snapshot round-trips resumable state', () => {
  const source = createInitialState();
  source.player.characterId = 'roxanne';
  source.obstacles = [{ type: 'crate', x: 10, y: 20, w: 30, h: 30 }];
  source.elevator = { x: 1500, y: 1500, used: false };
  source.bossState.mechanic = 'lockdown';
  source.chest = {
    used: false,
    offeredRelic: { id: 'coin' },
    seenRelicIds: ['coin'],
    paidRespinCount: 2,
  };
  source.runFreeRespins = 1;
  source.totalEncounters = 7;

  const snapshot = createRunSnapshot(source, 1234);
  const restored = createInitialState();
  restoreRunSnapshot(restored, normalizeRunSnapshot(snapshot));

  assert.equal(snapshot.schemaVersion, 1);
  assert.deepEqual(restored.obstacles, source.obstacles);
  assert.deepEqual(restored.elevator, source.elevator);
  assert.equal(restored.bossState.mechanic, 'lockdown');
  assert.deepEqual(restored.chest.seenRelicIds, ['coin']);
  assert.equal(restored.chest.paidRespinCount, 2);
  assert.equal(restored.runFreeRespins, 1);
  assert.equal(restored.totalEncounters, 7);
});

test('unversioned meta save preserves progress', () => {
  const migrated = normalizeMeta({
    soulChips: 125,
    unlockedCharacters: ['luciano', 'valerie'],
    upgrades: { startingGold: 40, extraHp: 10 },
  });
  assert.equal(migrated.schemaVersion, 1);
  assert.equal(migrated.soulChips, 125);
  assert.deepEqual(migrated.unlockedCharacters, ['luciano', 'valerie']);
  assert.equal(migrated.upgrades.startingGold, 40);
  assert.equal(migrated.upgrades.canRespinChest, 0);
});

test('unversioned chest seeds seen offers and paid count', () => {
  const source = createInitialState();
  const legacy = createRunSnapshot(source, 10);
  delete legacy.schemaVersion;
  legacy.chest = { used: false, offeredRelic: { id: 'coin' } };
  const migrated = normalizeRunSnapshot(legacy);
  assert.deepEqual(migrated.chest.seenRelicIds, ['coin']);
  assert.equal(migrated.chest.paidRespinCount, 0);
});

test('unversioned cleared non-final boss reconstructs elevator', () => {
  const legacy = createRunSnapshot(createInitialState(), 10);
  delete legacy.schemaVersion;
  delete legacy.elevator;
  legacy.currentFloor = 2;
  legacy.currentNodeType = 'Boss';
  legacy.isRoomCleared = true;
  legacy.boss = null;
  const migrated = normalizeRunSnapshot(legacy);
  assert.deepEqual(migrated.elevator, {
    x: 1500,
    y: 1500,
    emoji: '\u{1F6B7}',
    used: false,
  });
});

test('malformed records fail validation', () => {
  assert.throws(() => normalizeMeta(null), /meta save/);
  assert.throws(() => normalizeRunSnapshot({ player: {} }), /run snapshot/);
});

test('fresh meta defaults are independent', () => {
  const first = createMetaDefaults();
  const second = createMetaDefaults();
  first.unlockedCharacters.push('valerie');
  assert.deepEqual(second.unlockedCharacters, ['luciano']);
});
```

- [ ] **Step 3: Run the tests and confirm the missing-module failure**

Run:

```powershell
node --test tests/save-schema.test.js
```

Expected: FAIL with `ERR_MODULE_NOT_FOUND` for `src/save-schema.js`.

- [ ] **Step 4: Implement the versioned save schema**

Create `src/save-schema.js`:

```javascript
import { createInitialState } from './state.js';

export const SAVE_SCHEMA_VERSION = 1;

function clone(value) {
  return structuredClone(value);
}

function isRecord(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function numberOr(value, fallback) {
  return Number.isFinite(value) ? value : fallback;
}

function integerOr(value, fallback) {
  return Number.isInteger(value) && value >= 0 ? value : fallback;
}

function entitySnapshot(entity) {
  if (!entity) return null;
  return {
    ...clone(entity),
    statusEffects: clone(entity.statusEffects || []),
  };
}

export function createMetaDefaults() {
  const defaults = createInitialState().meta;
  return {
    schemaVersion: SAVE_SCHEMA_VERSION,
    soulChips: defaults.soulChips,
    unlockedCharacters: [...defaults.unlockedCharacters],
    upgrades: { ...defaults.upgrades },
  };
}

export function normalizeMeta(raw) {
  if (!isRecord(raw)) throw new TypeError('meta save must be an object');
  const version = Number.isInteger(raw.schemaVersion) ? raw.schemaVersion : 0;
  if (version > SAVE_SCHEMA_VERSION) {
    throw new RangeError(`unsupported meta schema version ${version}`);
  }
  const defaults = createMetaDefaults();
  const upgrades = isRecord(raw.upgrades) ? raw.upgrades : {};
  return {
    schemaVersion: SAVE_SCHEMA_VERSION,
    soulChips: Math.max(0, numberOr(raw.soulChips, defaults.soulChips)),
    unlockedCharacters: Array.isArray(raw.unlockedCharacters)
      ? raw.unlockedCharacters.filter((id) => typeof id === 'string')
      : [...defaults.unlockedCharacters],
    upgrades: {
      startingGold: Math.max(0, numberOr(upgrades.startingGold, defaults.upgrades.startingGold)),
      extraHp: Math.max(0, numberOr(upgrades.extraHp, defaults.upgrades.extraHp)),
      canRespinChest: integerOr(
        upgrades.canRespinChest,
        defaults.upgrades.canRespinChest,
      ),
      startWithRelic: typeof upgrades.startWithRelic === 'boolean'
        ? upgrades.startWithRelic
        : defaults.upgrades.startWithRelic,
    },
  };
}

export function createRunSnapshot(state, now = Date.now()) {
  return {
    schemaVersion: SAVE_SCHEMA_VERSION,
    player: {
      x: state.player.x,
      y: state.player.y,
      hp: state.player.hp,
      maxHp: state.player.maxHp,
      gold: state.player.gold,
      armor: state.player.armor,
      armorTimer: state.player.armorTimer,
      characterId: state.player.characterId,
      suit: state.player.suit,
      emoji: state.player.emoji,
      radius: state.player.radius,
      speed: state.player.speed,
      stats: clone(state.player.stats),
      relics: clone(state.player.relics),
      quirkState: clone(state.player.quirkState),
      activeCooldown: state.player.activeCooldown,
      shotCount: state.player.shotCount,
      statusEffects: clone(state.player.statusEffects),
      invulnerable: state.player.invulnerable,
      dashCooldown: state.player.dashCooldown,
      dashTimer: state.player.dashTimer,
      dashGhosts: [],
    },
    boss: entitySnapshot(state.boss),
    enemies: state.enemies.map(entitySnapshot),
    enemyProjectiles: clone(state.enemyProjectiles),
    projectiles: clone(state.projectiles),
    visualEffects: clone(state.visualEffects),
    obstacles: clone(state.obstacles),
    elevator: clone(state.elevator),
    bossState: clone(state.bossState),
    chest: clone(state.chest),
    shopRelics: clone(state.shopRelics),
    shopkeeper: clone(state.shopkeeper),
    rooms: clone(state.rooms),
    corridors: clone(state.corridors),
    mapData: clone(state.mapData),
    currentFloor: state.currentFloor,
    currentNodeIndex: state.currentNodeIndex,
    currentNodeType: state.currentNodeType,
    roomType: state.roomType,
    isRoomCleared: state.isRoomCleared,
    runSoulChips: state.runSoulChips,
    runFreeRespins: state.runFreeRespins,
    totalEncounters: state.totalEncounters,
    timestamp: now,
  };
}

function normalizeEntity(entity) {
  if (!isRecord(entity)) return null;
  return {
    ...clone(entity),
    statusEffects: Array.isArray(entity.statusEffects)
      ? clone(entity.statusEffects)
      : [],
  };
}

function normalizeChest(chest) {
  if (!isRecord(chest)) return null;
  const offeredRelic = isRecord(chest.offeredRelic)
    ? clone(chest.offeredRelic)
    : null;
  const seenRelicIds = Array.isArray(chest.seenRelicIds)
    ? chest.seenRelicIds.filter((id) => typeof id === 'string')
    : offeredRelic?.id
      ? [offeredRelic.id]
      : [];
  return {
    ...clone(chest),
    offeredRelic,
    seenRelicIds,
    paidRespinCount: integerOr(chest.paidRespinCount, 0),
  };
}

export function normalizeRunSnapshot(raw) {
  if (!isRecord(raw)) throw new TypeError('run snapshot must be an object');
  const version = Number.isInteger(raw.schemaVersion) ? raw.schemaVersion : 0;
  if (version > SAVE_SCHEMA_VERSION) {
    throw new RangeError(`unsupported run schema version ${version}`);
  }
  if (!isRecord(raw.player)
      || !Array.isArray(raw.enemies)
      || !Array.isArray(raw.rooms)
      || !isRecord(raw.mapData)
      || !Array.isArray(raw.mapData.nodes)
      || !Array.isArray(raw.mapData.rows)) {
    throw new TypeError('run snapshot is missing required gameplay state');
  }

  const defaults = createInitialState();
  const base = createRunSnapshot(defaults, 0);
  const playerStats = isRecord(raw.player.stats) ? raw.player.stats : {};
  const bossState = isRecord(raw.bossState) ? raw.bossState : {};
  const currentFloor = integerOr(raw.currentFloor, base.currentFloor);
  let elevator = Object.hasOwn(raw, 'elevator') ? clone(raw.elevator) : null;
  if (version === 0
      && elevator === null
      && raw.boss === null
      && raw.isRoomCleared === true
      && raw.currentNodeType === 'Boss'
      && currentFloor < 4) {
    elevator = { x: 1500, y: 1500, emoji: '\u{1F6B7}', used: false };
  }

  return {
    ...base,
    schemaVersion: SAVE_SCHEMA_VERSION,
    player: {
      ...base.player,
      ...clone(raw.player),
      stats: { ...base.player.stats, ...clone(playerStats) },
      relics: Array.isArray(raw.player.relics) ? clone(raw.player.relics) : [],
      quirkState: isRecord(raw.player.quirkState)
        ? clone(raw.player.quirkState)
        : {},
      statusEffects: Array.isArray(raw.player.statusEffects)
        ? clone(raw.player.statusEffects)
        : [],
      dashGhosts: [],
    },
    boss: normalizeEntity(raw.boss),
    enemies: raw.enemies.map(normalizeEntity).filter(Boolean),
    enemyProjectiles: Array.isArray(raw.enemyProjectiles)
      ? clone(raw.enemyProjectiles)
      : [],
    projectiles: Array.isArray(raw.projectiles) ? clone(raw.projectiles) : [],
    visualEffects: Array.isArray(raw.visualEffects)
      ? clone(raw.visualEffects)
      : [],
    obstacles: Array.isArray(raw.obstacles) ? clone(raw.obstacles) : [],
    elevator,
    bossState: {
      ...clone(base.bossState),
      ...clone(bossState),
      lockdownWalls: Array.isArray(bossState.lockdownWalls)
        ? clone(bossState.lockdownWalls)
        : [],
      clones: Array.isArray(bossState.clones) ? clone(bossState.clones) : [],
    },
    chest: normalizeChest(raw.chest),
    shopRelics: Array.isArray(raw.shopRelics) ? clone(raw.shopRelics) : [],
    shopkeeper: isRecord(raw.shopkeeper) ? clone(raw.shopkeeper) : null,
    rooms: raw.rooms.map((room) => ({
      ...clone(room),
      features: Array.isArray(room.features) ? clone(room.features) : [],
    })),
    corridors: Array.isArray(raw.corridors) ? clone(raw.corridors) : [],
    mapData: {
      nodes: clone(raw.mapData.nodes),
      rows: clone(raw.mapData.rows),
      visited: isRecord(raw.mapData.visited) ? clone(raw.mapData.visited) : {},
      reachable: Array.isArray(raw.mapData.reachable)
        ? clone(raw.mapData.reachable)
        : [],
    },
    currentFloor,
    currentNodeIndex: Number.isInteger(raw.currentNodeIndex)
      ? raw.currentNodeIndex
      : base.currentNodeIndex,
    currentNodeType: typeof raw.currentNodeType === 'string'
      ? raw.currentNodeType
      : base.currentNodeType,
    roomType: typeof raw.roomType === 'string' ? raw.roomType : base.roomType,
    isRoomCleared: raw.isRoomCleared === true,
    runSoulChips: Math.max(0, numberOr(raw.runSoulChips, 0)),
    runFreeRespins: integerOr(raw.runFreeRespins, 0),
    totalEncounters: integerOr(raw.totalEncounters, 0),
    timestamp: numberOr(raw.timestamp, 0),
  };
}

export function restoreRunSnapshot(state, snapshot) {
  const snap = normalizeRunSnapshot(snapshot);
  Object.assign(state.player, clone(snap.player));
  state.boss = clone(snap.boss);
  state.enemies = clone(snap.enemies);
  state.enemyProjectiles = clone(snap.enemyProjectiles);
  state.projectiles = clone(snap.projectiles);
  state.visualEffects = clone(snap.visualEffects);
  state.obstacles = clone(snap.obstacles);
  state.elevator = clone(snap.elevator);
  state.bossState = clone(snap.bossState);
  state.chest = clone(snap.chest);
  state.shopRelics = clone(snap.shopRelics);
  state.shopkeeper = clone(snap.shopkeeper);
  state.rooms = clone(snap.rooms);
  state.corridors = clone(snap.corridors);
  state.mapData = clone(snap.mapData);
  state.currentFloor = snap.currentFloor;
  state.currentNodeIndex = snap.currentNodeIndex;
  state.currentNodeType = snap.currentNodeType;
  state.roomType = snap.roomType;
  state.isRoomCleared = snap.isRoomCleared;
  state.runSoulChips = snap.runSoulChips;
  state.runFreeRespins = snap.runFreeRespins;
  state.totalEncounters = snap.totalEncounters;
  state.deferredMap = false;
  state.gameState = 'playing';
}
```

- [ ] **Step 5: Run the schema tests**

Run:

```powershell
node --test tests/save-schema.test.js
```

Expected: 7 tests pass and 0 fail.

- [ ] **Step 6: Replace `storage.js` with the versioned adapter**

Replace `src/storage.js` with:

```javascript
import {
  createMetaDefaults,
  createRunSnapshot,
  normalizeMeta,
  normalizeRunSnapshot,
  restoreRunSnapshot,
} from './save-schema.js';

const META_KEY = 'graveBetsSave';
const RUN_PREFIX = 'graveBetsRun';

function success(value) {
  return { ok: true, value };
}

function failure(message, error) {
  console.warn(message, error);
  return { ok: false, error };
}

function snapshotKey(slot) {
  return `${RUN_PREFIX}${slot}`;
}

export function saveData(state) {
  try {
    const normalized = normalizeMeta(state.meta);
    localStorage.setItem(META_KEY, JSON.stringify(normalized));
    state.meta = normalized;
    return success(normalized);
  } catch (error) {
    return failure('Failed to save meta data:', error);
  }
}

export function loadData(state) {
  try {
    const raw = localStorage.getItem(META_KEY);
    const meta = raw ? normalizeMeta(JSON.parse(raw)) : createMetaDefaults();
    state.meta = meta;
    return success(meta);
  } catch (error) {
    state.meta = createMetaDefaults();
    return failure('Failed to load meta data:', error);
  }
}

export function saveRun(state, slot) {
  try {
    const snapshot = createRunSnapshot(state);
    localStorage.setItem(snapshotKey(slot), JSON.stringify(snapshot));
    return success(snapshot);
  } catch (error) {
    return failure(`Failed to save run slot ${slot}:`, error);
  }
}

export function loadRun(state, slot) {
  try {
    const raw = localStorage.getItem(snapshotKey(slot));
    if (!raw) return failure(`Run slot ${slot} is empty`, new Error('empty slot'));
    const snapshot = normalizeRunSnapshot(JSON.parse(raw));
    restoreRunSnapshot(state, snapshot);
    return success(snapshot);
  } catch (error) {
    return failure(`Failed to load run slot ${slot}:`, error);
  }
}

export function getRunInfo(slot) {
  try {
    const raw = localStorage.getItem(snapshotKey(slot));
    if (!raw) return null;
    const snapshot = normalizeRunSnapshot(JSON.parse(raw));
    return {
      character: snapshot.player.characterId,
      zone: snapshot.roomType || 'Unknown',
      chips: snapshot.runSoulChips || 0,
      timestamp: snapshot.timestamp,
    };
  } catch (error) {
    console.warn(`Invalid run slot ${slot}:`, error);
    return null;
  }
}

export function hasSavedRun(slot) {
  return getRunInfo(slot) !== null;
}

export function clearRun(slot) {
  try {
    localStorage.removeItem(snapshotKey(slot));
    return success(null);
  } catch (error) {
    return failure(`Failed to clear run slot ${slot}:`, error);
  }
}

export function clearAllRuns() {
  const results = [];
  for (let slot = 0; slot < 3; slot++) results.push(clearRun(slot));
  const failed = results.find((result) => !result.ok);
  return failed || success(null);
}
```

- [ ] **Step 7: Handle explicit storage results in UI and orchestration**

In `src/ui.js`, import `addLog`:

```javascript
import { addLog } from './hud.js';
```

Replace the save-slot click callback with:

```javascript
    btn.addEventListener('click', () => {
      const result = saveRun(state, i);
      if (!result.ok) {
        addLog('Save failed. Browser storage may be unavailable.', 'lose');
        btn.textContent = `Slot ${i + 1} - Save failed`;
        return;
      }
      location.reload();
    });
```

In `src/main.js`, add:

```javascript
function reportSaveResult(result) {
  if (!result.ok) {
    addLog('Progress could not be saved. Browser storage may be unavailable.', 'lose');
  }
  return result.ok;
}
```

Replace every `saveData(state);` call in `src/main.js` with:

```javascript
reportSaveResult(saveData(state));
```

Replace `continueSlot` with:

```javascript
const continueSlot = (slot) => {
  const result = loadRun(state, slot);
  if (!result.ok) {
    addLog('That save slot could not be loaded.', 'lose');
    refreshLounge({ onContinueSlot: continueSlot });
    return;
  }
  document.getElementById('executive-lounge-screen').style.display = 'none';
  updateUI();
  loop();
};
```

Capture the initial meta load result:

```javascript
const initialLoad = loadData(state);
if (!initialLoad.ok) {
  console.warn('Using fresh meta progression because the stored save was invalid.');
}
```

In `src/combat.js`, replace its final-victory `saveData(state);` with:

```javascript
    const saveResult = saveData(state);
    if (!saveResult.ok) {
      addLog('Victory recorded, but permanent progress could not be saved.', 'lose');
    }
```

- [ ] **Step 8: Verify persistence behavior**

Run:

```powershell
npm run verify
```

Expected: 19 tests pass, 0 fail, and syntax checking succeeds.

In browser DevTools, seed the old meta key, reload, and confirm the lounge preserves 125 Soul Chips:

```javascript
localStorage.setItem('graveBetsSave', JSON.stringify({
  soulChips: 125,
  unlockedCharacters: ['luciano', 'valerie'],
  upgrades: { startingGold: 40, extraHp: 10 }
}));
location.reload();
```

- [ ] **Step 9: Commit versioned persistence**

```powershell
git add src/state.js src/save-schema.js src/storage.js src/ui.js src/main.js src/combat.js tests/save-schema.test.js
git commit -m "feat: version and migrate browser saves"
```

---

### Task 6: Make Simulation Timing Independent of Display Refresh Rate

**Files:**
- Create: `src/fixed-step.js`
- Create: `tests/fixed-step.test.js`
- Modify: `src/main.js:252-258, 260-261, 325, 328-333`

**Interfaces:**
- Consumes: existing zero-argument `update()` simulation function.
- Produces: `createFixedStepper(update, options?): { advance(timestamp): number, reset(): void }`.

- [ ] **Step 1: Write failing fixed-step tests**

Create `tests/fixed-step.test.js`:

```javascript
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  MAX_STEPS,
  STEP_MS,
  createFixedStepper,
} from '../src/fixed-step.js';

function runFrames(frameCount, frameMs) {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  for (let frame = 1; frame <= frameCount; frame++) {
    stepper.advance(frame * frameMs);
  }
  return updates;
}

test('60 Hz and 120 Hz rendering produce equal simulation work', () => {
  const at60Hz = runFrames(60, 1000 / 60);
  const at120Hz = runFrames(120, 1000 / 120);
  assert.equal(at60Hz, at120Hz);
  assert.ok(at60Hz >= 59 && at60Hz <= 60);
});

test('a delayed frame is capped to the maximum step count', () => {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  const steps = stepper.advance(1000);
  assert.equal(steps, MAX_STEPS);
  assert.equal(updates, MAX_STEPS);
});

test('excess catch-up time is discarded after the cap', () => {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  stepper.advance(1000);
  const nextSteps = stepper.advance(1000 + STEP_MS);
  assert.equal(nextSteps, 1);
  assert.equal(updates, MAX_STEPS + 1);
});

test('reset prevents stale elapsed time from entering a new run', () => {
  let updates = 0;
  const stepper = createFixedStepper(() => { updates += 1; });
  stepper.advance(0);
  stepper.advance(100);
  stepper.reset();
  assert.equal(stepper.advance(5000), 0);
});
```

- [ ] **Step 2: Run the tests and confirm the missing-module failure**

Run:

```powershell
node --test tests/fixed-step.test.js
```

Expected: FAIL with `ERR_MODULE_NOT_FOUND` for `src/fixed-step.js`.

- [ ] **Step 3: Implement the fixed-step accumulator**

Create `src/fixed-step.js`:

```javascript
export const STEP_MS = 1000 / 60;
export const MAX_FRAME_MS = 250;
export const MAX_STEPS = 8;

export function createFixedStepper(update, {
  stepMs = STEP_MS,
  maxFrameMs = MAX_FRAME_MS,
  maxSteps = MAX_STEPS,
} = {}) {
  let lastTimestamp = null;
  let accumulator = 0;
  const epsilon = stepMs * 1e-9;

  function reset() {
    lastTimestamp = null;
    accumulator = 0;
  }

  function advance(timestamp) {
    if (lastTimestamp === null) {
      lastTimestamp = timestamp;
      return 0;
    }

    const elapsed = Math.min(
      maxFrameMs,
      Math.max(0, timestamp - lastTimestamp),
    );
    lastTimestamp = timestamp;
    accumulator += elapsed;

    let steps = 0;
    while (accumulator + epsilon >= stepMs && steps < maxSteps) {
      update();
      accumulator = Math.max(0, accumulator - stepMs);
      steps += 1;
    }

    if (steps === maxSteps && accumulator + epsilon >= stepMs) {
      accumulator = 0;
    }
    return steps;
  }

  return { advance, reset };
}
```

- [ ] **Step 4: Run the fixed-step tests**

Run:

```powershell
node --test tests/fixed-step.test.js
```

Expected: 4 tests pass and 0 fail.

- [ ] **Step 5: Integrate the fixed step in `main.js`**

Add:

```javascript
import { createFixedStepper } from './fixed-step.js';
```

Replace the existing `loopId` and `loop` block with:

```javascript
let loopId = null;
const simulation = createFixedStepper(update);

function loop(timestamp) {
  simulation.advance(timestamp);
  draw();
  loopId = requestAnimationFrame(loop);
}

function startLoop() {
  simulation.reset();
  loopId = requestAnimationFrame(loop);
}
```

In `startGame`, keep the existing cancellation and replace its final `loop();` call with:

```javascript
  startLoop();
```

In `continueSlot`, replace `loop();` with:

```javascript
  startLoop();
```

- [ ] **Step 6: Run all automated verification**

Run:

```powershell
npm run verify
```

Expected: 23 tests pass, 0 fail, and syntax checking succeeds.

- [ ] **Step 7: Commit fixed-step timing**

```powershell
git add src/fixed-step.js src/main.js tests/fixed-step.test.js
git commit -m "fix: decouple simulation from display refresh rate"
```

---

### Task 7: Final Repository and Browser Verification

**Files:**
- Verify: all files changed by Tasks 1 through 6.
- Modify only if verification reveals a defect covered by the approved spec.

**Interfaces:**
- Consumes: all preceding task outputs.
- Produces: a browser-only, tested implementation meeting the design acceptance criteria.

- [ ] **Step 1: Run the full automated suite from a clean command**

Run:

```powershell
npm run verify
```

Expected: syntax checking succeeds; 23 tests pass and 0 fail.

- [ ] **Step 2: Verify no Godot runtime artifacts remain in the current tree**

Run:

```powershell
$remaining = git ls-files -- '.godot/**' 'project.godot' 'autoloads/**' 'resources/**' 'scenes/**' 'scripts/**' 'theme/**' 'icon.svg' 'icon.svg.import'
if ($remaining) { throw "Godot paths remain tracked: $remaining" }
$references = rg -n -i "godot" index.html styles.css src package.json tools tests
if ($LASTEXITCODE -eq 0) { throw "Runtime Godot references remain: $references" }
if ($LASTEXITCODE -gt 1) { throw "Runtime reference scan failed" }
"No Godot runtime artifacts or references remain"
```

Expected: `No Godot runtime artifacts or references remain`.

- [ ] **Step 3: Start a static server**

Run:

```powershell
python -m http.server 8000
```

Expected: the server listens on `http://localhost:8000/`. Keep it running during manual verification.

- [ ] **Step 4: Complete the browser smoke test**

At `http://localhost:8000/` verify in order:

1. Executive Lounge loads and shows existing meta-progression.
2. Character selection starts a run.
3. Movement, dash, ranged attacks, melee attacks, statuses, and cooldowns work.
4. Pause and save to a slot; return to the lounge and continue the slot.
5. The resumed room restores obstacles, elevator or boss state when present, chest state, and remaining free re-spins.
6. A Treasure chest offers Take, Re-spin, and Walk Away.
7. Re-spin changes the offer without granting it; paid costs display 10, 20, 40, and 80 Gold.
8. Offers do not repeat within one chest.
9. Take applies one relic; Walk Away applies none.
10. Melee hits reduce boss HP and only lethal damage wins.
11. Roxanne triggers success at 21 and bust above 21.
12. Death and victory persist correct Soul Chips and return to the lounge.
13. A high-refresh display does not visibly accelerate movement, enemies, or cooldowns.

- [ ] **Step 5: Review the final diff and commit any verification-only correction**

Run:

```powershell
git status --short
git diff --check
git log --oneline -7
```

Expected: no uncommitted files and six implementation commits after the documentation commits. If a spec-covered correction was required during this task, run `npm run verify` again, commit only that correction with a precise `fix:` message, and repeat this step.
