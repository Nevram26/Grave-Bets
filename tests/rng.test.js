import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { createRng, createRunRng } from '../src/rng.js';
import { generateMapData } from '../src/map.js';

test('the same seed produces the same deterministic sequence', () => {
  const left = createRng('lucky-seven');
  const right = createRng('lucky-seven');

  assert.deepEqual(
    Array.from({ length: 8 }, () => left.nextFloat()),
    Array.from({ length: 8 }, () => right.nextFloat()),
  );
});

test('different seeds produce different deterministic sequences', () => {
  const left = createRng('red-table');
  const right = createRng('black-table');

  assert.notDeepEqual(
    Array.from({ length: 4 }, () => left.nextFloat()),
    Array.from({ length: 4 }, () => right.nextFloat()),
  );
});

test('a snapshot restores the exact next gameplay value', () => {
  const rng = createRng('save-continue');
  rng.nextFloat();
  rng.nextFloat();
  const snapshot = rng.snapshot();
  const expected = rng.nextFloat();

  const restored = createRng('unused');
  restored.restore(snapshot);

  assert.equal(restored.nextFloat(), expected);
});

test('named streams isolate cosmetic work from gameplay outcomes', () => {
  const withoutCosmetics = createRunRng('stream-isolation');
  const expected = [
    withoutCosmetics.fork('map').nextFloat(),
    withoutCosmetics.fork('loot').nextFloat(),
  ];

  const withCosmetics = createRunRng('stream-isolation');
  withCosmetics.fork('cosmetic').nextFloat();
  withCosmetics.fork('cosmetic').nextFloat();
  const actual = [
    withCosmetics.fork('map').nextFloat(),
    withCosmetics.fork('loot').nextFloat(),
  ];

  assert.deepEqual(actual, expected);
});

test('a seeded stream reproduces the generated map', () => {
  const first = generateMapData(0, createRunRng('map-seed').fork('map'));
  const second = generateMapData(0, createRunRng('map-seed').fork('map'));

  assert.deepEqual(first, second);
});

test('gameplay modules do not call Math.random directly', () => {
  const gameplayFiles = readdirSync(new URL('../src/', import.meta.url))
    .filter((file) => file.endsWith('.js') && file !== 'render.js');

  for (const file of gameplayFiles) {
    const source = readFileSync(new URL(`../src/${file}`, import.meta.url), 'utf8');
    assert.equal(source.includes('Math.random'), false, `${file} bypasses the gameplay RNG service`);
  }
});
