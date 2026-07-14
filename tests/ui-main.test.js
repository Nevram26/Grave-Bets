import test from 'node:test';
import assert from 'node:assert/strict';
import { createInitialState } from '../src/state.js';
import { createRunSnapshot } from '../src/save-schema.js';
import { loadRun } from '../src/storage.js';
import * as loungeUi from '../src/ui-main.js';

class MemoryStorage {
  #items = new Map();

  constructor(entries = {}) {
    for (const [key, value] of Object.entries(entries)) {
      this.#items.set(String(key), String(value));
    }
  }

  get length() {
    return this.#items.size;
  }

  key(index) {
    return [...this.#items.keys()][index] ?? null;
  }

  getItem(key) {
    const value = this.#items.get(String(key));
    return value === undefined ? null : value;
  }

  setItem(key, value) {
    this.#items.set(String(key), String(value));
  }

  removeItem(key) {
    this.#items.delete(String(key));
  }

  clear() {
    this.#items.clear();
  }
}

function withBrowserBoundary(storage, callback) {
  const previousStorage = globalThis.localStorage;
  const previousDocument = globalThis.document;
  const screens = new Map([
    'character-select-screen',
    'executive-lounge-screen',
    'game-over-screen',
    'victory-screen',
    'pause-screen',
    'map-screen',
    'chest-panel',
  ].map((id) => [id, { style: { display: id === 'executive-lounge-screen' ? 'flex' : 'block' } }]));
  globalThis.localStorage = storage;
  globalThis.document = {
    getElementById(id) {
      return screens.get(id) ?? null;
    },
  };
  try {
    return callback(screens);
  } finally {
    if (previousStorage === undefined) delete globalThis.localStorage;
    else globalThis.localStorage = previousStorage;
    if (previousDocument === undefined) delete globalThis.document;
    else globalThis.document = previousDocument;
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

test('failed Continue returns failure and leaves the lounge visible', () => {
  const storage = new MemoryStorage({ graveBetsRun0: '{broken json' });
  const state = createInitialState();

  const { warnings } = captureWarnings(() => withBrowserBoundary(storage, (screens) => {
    const result = loungeUi.continueFromLounge(0, (slot) => loadRun(state, slot));

    assert.equal(result.ok, false);
    assert.equal(screens.get('executive-lounge-screen').style.display, 'flex');
  }));
  assert.equal(warnings.length, 1);
});

test('successful Continue hides screens only after the run loads', () => {
  const source = createInitialState();
  source.player.characterId = 'roxanne';
  const storage = new MemoryStorage({
    graveBetsRun0: JSON.stringify(createRunSnapshot(source, 1234)),
  });
  const state = createInitialState();
  let characterAtReturn = null;

  withBrowserBoundary(storage, (screens) => {
    const result = loungeUi.continueFromLounge(0, (slot) => {
      const loadResult = loadRun(state, slot);
      characterAtReturn = state.player.characterId;
      return loadResult;
    });

    assert.equal(result.ok, true);
    assert.equal(characterAtReturn, 'roxanne');
    for (const screen of screens.values()) assert.equal(screen.style.display, 'none');
  });
});
