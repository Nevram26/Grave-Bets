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
