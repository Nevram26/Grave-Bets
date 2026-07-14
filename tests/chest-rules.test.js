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
