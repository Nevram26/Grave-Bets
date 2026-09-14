function normalizeSeed(seed) {
  if (typeof seed === 'number' && Number.isFinite(seed)) return String(seed >>> 0);
  if (typeof seed === 'string' && seed.length > 0) return seed;
  throw new TypeError('rng seed must be a non-empty string or finite number');
}

function hashSeed(seed) {
  let hash = 2166136261;
  for (let index = 0; index < seed.length; index += 1) {
    hash ^= seed.charCodeAt(index);
    hash = Math.imul(hash, 16777619);
  }
  return hash >>> 0;
}

function assertUnitInterval(value) {
  if (!Number.isFinite(value) || value < 0 || value >= 1) {
    throw new RangeError('rng values must be from 0 up to, but not including, 1');
  }
}

export function createRng(seed) {
  let activeSeed = normalizeSeed(seed);
  let state = hashSeed(activeSeed);

  return {
    get seed() { return activeSeed; },
    nextFloat() {
      state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
      return state / 0x100000000;
    },
    int(min, max) {
      if (!Number.isInteger(min) || !Number.isInteger(max) || min > max) {
        throw new RangeError('rng integer bounds must be ordered integers');
      }
      return min + Math.floor(this.nextFloat() * (max - min + 1));
    },
    chance(probability) {
      if (!Number.isFinite(probability) || probability < 0 || probability > 1) {
        throw new RangeError('rng probability must be between 0 and 1');
      }
      return this.nextFloat() < probability;
    },
    pick(items) {
      if (!Array.isArray(items) || items.length === 0) {
        throw new RangeError('rng pick requires a non-empty array');
      }
      return items[this.int(0, items.length - 1)];
    },
    shuffle(items) {
      if (!Array.isArray(items)) throw new TypeError('rng shuffle requires an array');
      const shuffled = [...items];
      for (let index = shuffled.length - 1; index > 0; index -= 1) {
        const swapIndex = this.int(0, index);
        [shuffled[index], shuffled[swapIndex]] = [shuffled[swapIndex], shuffled[index]];
      }
      return shuffled;
    },
    weighted(entries) {
      if (!Array.isArray(entries) || entries.length === 0) {
        throw new RangeError('rng weighted requires non-empty entries');
      }
      const totalWeight = entries.reduce((total, entry) => total + entry.weight, 0);
      if (!Number.isFinite(totalWeight) || totalWeight <= 0
          || entries.some((entry) => !entry || !Number.isFinite(entry.weight) || entry.weight < 0)) {
        throw new RangeError('rng weighted entries require non-negative finite weights');
      }
      let roll = this.nextFloat() * totalWeight;
      for (const entry of entries) {
        roll -= entry.weight;
        if (roll < 0) return entry.item;
      }
      return entries.at(-1).item;
    },
    snapshot() {
      return { seed: activeSeed, state };
    },
    restore(snapshot) {
      if (!snapshot || !Number.isInteger(snapshot.state)
          || snapshot.state < 0 || snapshot.state > 0xffffffff) {
        throw new TypeError('invalid rng snapshot');
      }
      activeSeed = normalizeSeed(snapshot.seed);
      state = snapshot.state >>> 0;
      return this;
    },
  };
}

export function createRunRng(seed) {
  const normalizedSeed = normalizeSeed(seed);
  const streams = new Map();

  function fork(label) {
    if (typeof label !== 'string' || label.length === 0) {
      throw new TypeError('rng stream labels must be non-empty strings');
    }
    if (!streams.has(label)) streams.set(label, createRng(`${normalizedSeed}:${label}`));
    return streams.get(label);
  }

  return {
    seed: normalizedSeed,
    fork,
    snapshot() {
      return {
        seed: normalizedSeed,
        streams: Object.fromEntries([...streams].map(([label, rng]) => [label, rng.snapshot()])),
      };
    },
    restore(snapshot) {
      if (!snapshot || normalizeSeed(snapshot.seed) !== normalizedSeed
          || !snapshot.streams || typeof snapshot.streams !== 'object' || Array.isArray(snapshot.streams)) {
        throw new TypeError('invalid run rng snapshot');
      }
      streams.clear();
      for (const [label, streamSnapshot] of Object.entries(snapshot.streams)) {
        fork(label).restore(streamSnapshot);
      }
      return this;
    },
  };
}

let generatedSeedCounter = 0;

export function createRunSeed() {
  generatedSeedCounter += 1;
  return `${Date.now().toString(36)}-${generatedSeedCounter.toString(36)}`;
}

export function restoreRunRng(snapshot) {
  const rng = createRunRng(snapshot.seed);
  return rng.restore(snapshot);
}

export function randomFloat(rng) {
  if (typeof rng === 'function') {
    const value = rng();
    assertUnitInterval(value);
    return value;
  }
  if (!rng || typeof rng.nextFloat !== 'function') {
    throw new TypeError('rng must be a function or provide nextFloat()');
  }
  const value = rng.nextFloat();
  assertUnitInterval(value);
  return value;
}
