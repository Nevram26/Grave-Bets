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
