import test from 'node:test';
import assert from 'node:assert/strict';
import { createInitialState } from '../src/state.js';
import * as storageAdapter from '../src/storage.js';

class MemoryStorage {
  #items = new Map();

  constructor(entries = {}) {
    for (const [key, value] of Object.entries(entries)) {
      this.#items.set(String(key), String(value));
    }
    this.failGetKeyOnce = null;
    this.failSetKey = null;
    this.failRemoveKeyOnce = null;
    this.setCounts = new Map();
  }

  get length() {
    return this.#items.size;
  }

  key(index) {
    return [...this.#items.keys()][index] ?? null;
  }

  getItem(key) {
    const normalizedKey = String(key);
    if (normalizedKey === this.failGetKeyOnce) {
      this.failGetKeyOnce = null;
      throw new Error(`get failed for ${normalizedKey}`);
    }
    const value = this.#items.get(normalizedKey);
    return value === undefined ? null : value;
  }

  setItem(key, value) {
    const normalizedKey = String(key);
    this.setCounts.set(normalizedKey, (this.setCounts.get(normalizedKey) || 0) + 1);
    if (normalizedKey === this.failSetKey) throw new Error(`set failed for ${normalizedKey}`);
    this.#items.set(normalizedKey, String(value));
  }

  removeItem(key) {
    const normalizedKey = String(key);
    if (normalizedKey === this.failRemoveKeyOnce) {
      this.failRemoveKeyOnce = null;
      throw new Error(`remove failed for ${normalizedKey}`);
    }
    this.#items.delete(normalizedKey);
  }

  clear() {
    this.#items.clear();
  }
}

function withStorage(storage, callback) {
  const previous = globalThis.localStorage;
  globalThis.localStorage = storage;
  try {
    return callback();
  } finally {
    if (previous === undefined) delete globalThis.localStorage;
    else globalThis.localStorage = previous;
  }
}

function captureWarnings(callback) {
  const previous = console.warn;
  const warnings = [];
  console.warn = (...args) => warnings.push(args);
  try {
    return { value: callback(), warnings };
  } finally {
    console.warn = previous;
  }
}

const META_KEY = 'graveBetsSave';
const RUN_KEYS = ['graveBetsRun0', 'graveBetsRun1', 'graveBetsRun2'];

function storedMeta(chips) {
  return JSON.stringify({
    schemaVersion: 1,
    soulChips: chips,
    unlockedCharacters: ['luciano'],
    upgrades: {
      startingGold: 0,
      extraHp: 0,
      canRespinChest: 0,
      startWithRelic: false,
    },
  });
}

test('settlement persists one payout and clears every run slot', () => {
  const storage = new MemoryStorage({
    [META_KEY]: storedMeta(10),
    [RUN_KEYS[0]]: '{"slot":0}',
    [RUN_KEYS[1]]: '{"slot":1}',
    [RUN_KEYS[2]]: '{"slot":2}',
  });
  const state = createInitialState();
  state.meta.soulChips = 10;

  const result = withStorage(storage, () => storageAdapter.settleRun(state, 7));

  assert.equal(result.ok, true);
  assert.equal(state.meta.soulChips, 17);
  assert.equal(JSON.parse(storage.getItem(META_KEY)).soulChips, 17);
  assert.equal(storage.setCounts.get(META_KEY), 1);
  for (const key of RUN_KEYS) assert.equal(storage.getItem(key), null);
});

test('settlement restores in-memory meta and retains checkpoints when meta save fails', () => {
  const slots = {
    [RUN_KEYS[0]]: '{"slot":0}',
    [RUN_KEYS[1]]: '{"slot":1}',
    [RUN_KEYS[2]]: '{"slot":2}',
  };
  const storage = new MemoryStorage({ [META_KEY]: storedMeta(10), ...slots });
  storage.failSetKey = META_KEY;
  const state = createInitialState();
  state.meta.soulChips = 10;

  const { value: result, warnings } = captureWarnings(() => (
    withStorage(storage, () => storageAdapter.settleRun(state, 7))
  ));

  assert.equal(result.ok, false);
  assert.equal(warnings.length, 1);
  assert.equal(state.meta.soulChips, 10);
  assert.equal(storage.getItem(META_KEY), storedMeta(10));
  for (const key of RUN_KEYS) assert.equal(storage.getItem(key), slots[key]);
});

test('settlement rolls meta back and restores all checkpoints when clearing fails', () => {
  const slots = {
    [RUN_KEYS[0]]: '{"slot":0}',
    [RUN_KEYS[1]]: '{"slot":1}',
    [RUN_KEYS[2]]: '{"slot":2}',
  };
  const storage = new MemoryStorage({ [META_KEY]: storedMeta(10), ...slots });
  storage.failRemoveKeyOnce = RUN_KEYS[1];
  const state = createInitialState();
  state.meta.soulChips = 10;

  const { value: result, warnings } = captureWarnings(() => (
    withStorage(storage, () => storageAdapter.settleRun(state, 7))
  ));

  assert.equal(result.ok, false);
  assert.equal(warnings.length, 2);
  assert.equal(state.meta.soulChips, 10);
  assert.equal(storage.getItem(META_KEY), storedMeta(10));
  for (const key of RUN_KEYS) assert.equal(storage.getItem(key), slots[key]);
});

test('future meta schema is preserved and write blocking ends after a compatible load', () => {
  const futureRaw = '{"schemaVersion":9,"soulChips":777,"future":{"exact":true}}';
  const storage = new MemoryStorage({ [META_KEY]: futureRaw });
  const state = createInitialState();

  const { warnings } = captureWarnings(() => withStorage(storage, () => {
    const futureLoad = storageAdapter.loadData(state);
    assert.equal(futureLoad.ok, false);
    assert.equal(state.meta.soulChips, 0);

    state.meta.soulChips = 42;
    const blockedSave = storageAdapter.saveData(state);
    assert.equal(blockedSave.ok, false);
    assert.equal(storage.getItem(META_KEY), futureRaw);
    assert.equal(storage.setCounts.get(META_KEY), undefined);

    storage.setItem(META_KEY, storedMeta(5));
    storage.setCounts.clear();
    const compatibleLoad = storageAdapter.loadData(state);
    assert.equal(compatibleLoad.ok, true);
    state.meta.soulChips = 6;
    const compatibleSave = storageAdapter.saveData(state);
    assert.equal(compatibleSave.ok, true);
    assert.equal(JSON.parse(storage.getItem(META_KEY)).soulChips, 6);
    assert.equal(storage.setCounts.get(META_KEY), 1);
  }));
  assert.equal(warnings.length, 2);
});

test('failed reload preserves an existing future-schema write block', () => {
  const futureRaw = '{"schemaVersion":9,"soulChips":777,"future":{"exact":true}}';
  const storage = new MemoryStorage({ [META_KEY]: futureRaw });
  const state = createInitialState();

  const { warnings } = captureWarnings(() => withStorage(storage, () => {
    const futureLoad = storageAdapter.loadData(state);
    assert.equal(futureLoad.ok, false);

    storage.failGetKeyOnce = META_KEY;
    const failedReload = storageAdapter.loadData(state);
    assert.equal(failedReload.ok, false);

    storage.setCounts.clear();
    state.meta.soulChips = 42;
    const blockedSave = storageAdapter.saveData(state);
    assert.equal(blockedSave.ok, false);
    assert.equal(storage.setCounts.get(META_KEY), undefined);
    assert.equal(storage.getItem(META_KEY), futureRaw);
  }));
  assert.equal(warnings.length, 3);
});
