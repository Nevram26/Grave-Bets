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

test('version 2 snapshot round-trips resumable state', () => {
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
  source.player.dashTimer = 6;
  source.player.dashVx = 12;
  source.player.dashVy = -9;
  source.nextEnemyId = 42;

  const snapshot = createRunSnapshot(source, 1234);
  const restored = createInitialState();
  restoreRunSnapshot(restored, normalizeRunSnapshot(snapshot));

  assert.equal(snapshot.schemaVersion, 2);
  assert.deepEqual(restored.obstacles, source.obstacles);
  assert.deepEqual(restored.elevator, source.elevator);
  assert.equal(restored.bossState.mechanic, 'lockdown');
  assert.deepEqual(restored.chest.seenRelicIds, ['coin']);
  assert.equal(restored.chest.paidRespinCount, 2);
  assert.equal(restored.runFreeRespins, 1);
  assert.equal(restored.totalEncounters, 7);
  assert.equal(restored.player.dashTimer, 6);
  assert.equal(restored.player.dashVx, 12);
  assert.equal(restored.player.dashVy, -9);
  assert.equal(restored.nextEnemyId, 42);
});

test('run snapshots restore the deterministic RNG stream state', () => {
  const source = createInitialState();
  const loot = source.rng.fork('loot');
  loot.nextFloat();
  loot.nextFloat();
  const snapshot = createRunSnapshot(source, 1234);
  const expected = loot.nextFloat();

  const restored = createInitialState();
  restoreRunSnapshot(restored, normalizeRunSnapshot(snapshot));

  assert.equal(restored.rng.fork('loot').nextFloat(), expected);
});

test('legacy active dash without velocity normalizes to a zero vector', () => {
  const legacy = createRunSnapshot(createInitialState(), 10);
  legacy.player.dashTimer = 6;
  delete legacy.player.dashVx;
  delete legacy.player.dashVy;

  const normalized = normalizeRunSnapshot(legacy);

  assert.equal(normalized.player.dashTimer, 6);
  assert.equal(normalized.player.dashVx, 0);
  assert.equal(normalized.player.dashVy, 0);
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

test('legacy run enemies gain stable IDs for saved piercing projectiles', () => {
  const legacy = createRunSnapshot(createInitialState(), 10);
  legacy.enemies = [{ x: 10, y: 20, hp: 2, statusEffects: [] }];
  legacy.nextEnemyId = 1;

  const normalized = normalizeRunSnapshot(legacy);

  assert.equal(normalized.enemies[0].id, 'enemy-1');
  assert.equal(normalized.nextEnemyId, 2);
});

test('legacy Val unlock migrates to the selectable character ID', () => {
  const migrated = normalizeMeta({
    soulChips: 0,
    unlockedCharacters: ['luciano', 'val'],
    upgrades: {},
  });

  assert.deepEqual(migrated.unlockedCharacters, ['luciano', 'valerie']);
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
