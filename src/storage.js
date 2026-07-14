import {
  SAVE_SCHEMA_VERSION,
  createMetaDefaults,
  createRunSnapshot,
  normalizeMeta,
  normalizeRunSnapshot,
  restoreRunSnapshot,
} from './save-schema.js';

const META_KEY = 'graveBetsSave';
const RUN_PREFIX = 'graveBetsRun';
const metaWriteBlockedStates = new WeakSet();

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
  if (metaWriteBlockedStates.has(state)) {
    return failure(
      'Refusing to overwrite meta data from a newer schema:',
      new RangeError('meta writes are blocked for this state'),
    );
  }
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
    const parsed = raw ? JSON.parse(raw) : null;
    if (parsed
        && typeof parsed === 'object'
        && !Array.isArray(parsed)
        && Number.isInteger(parsed.schemaVersion)
        && parsed.schemaVersion > SAVE_SCHEMA_VERSION) {
      const error = new RangeError(`unsupported meta schema version ${parsed.schemaVersion}`);
      state.meta = createMetaDefaults();
      metaWriteBlockedStates.add(state);
      return failure('Failed to load meta data:', error);
    }
    const meta = raw ? normalizeMeta(parsed) : createMetaDefaults();
    metaWriteBlockedStates.delete(state);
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

function readRunRecords() {
  const records = [];
  for (let slot = 0; slot < 3; slot++) {
    records.push(localStorage.getItem(snapshotKey(slot)));
  }
  return records;
}

function restoreRunRecords(records) {
  const errors = [];
  for (let slot = 0; slot < records.length; slot++) {
    try {
      const raw = records[slot];
      if (raw === null) localStorage.removeItem(snapshotKey(slot));
      else localStorage.setItem(snapshotKey(slot), raw);
    } catch (error) {
      errors.push(error);
    }
  }
  return errors.length === 0
    ? success(null)
    : failure('Failed to restore run checkpoints after settlement failure:', errors);
}

export function settleRun(state, payout) {
  let previousMeta;
  let runRecords;
  try {
    previousMeta = normalizeMeta(state.meta);
    if (!Number.isFinite(payout) || payout < 0) {
      throw new RangeError('run payout must be a non-negative number');
    }
    runRecords = readRunRecords();
  } catch (error) {
    return failure('Failed to prepare run settlement:', error);
  }

  state.meta = {
    ...previousMeta,
    soulChips: previousMeta.soulChips + payout,
  };
  const saveResult = saveData(state);
  if (!saveResult.ok) {
    state.meta = previousMeta;
    return { ...saveResult, stage: 'meta-save' };
  }

  const clearResult = clearAllRuns();
  if (clearResult.ok) return success(state.meta);

  state.meta = previousMeta;
  const rollbackResult = saveData(state);
  const restoreResult = restoreRunRecords(runRecords);
  const errors = [clearResult.error];
  if (!rollbackResult.ok) errors.push(rollbackResult.error);
  if (!restoreResult.ok) errors.push(restoreResult.error);
  return failure('Failed to clear run checkpoints; settlement was rolled back:', errors);
}
