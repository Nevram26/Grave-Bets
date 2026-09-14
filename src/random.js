import { createRng, randomFloat } from './rng.js';

const fallbackRng = createRng('random-utility');

export function randomIndex(length, rng = fallbackRng) {
  if (!Number.isInteger(length) || length <= 0) {
    throw new RangeError('length must be a positive integer');
  }
  const value = randomFloat(rng);
  return Math.floor(value * length);
}

export function pickRandom(items, rng = fallbackRng) {
  if (!Array.isArray(items) || items.length === 0) {
    throw new RangeError('items must be a non-empty array');
  }
  return items[randomIndex(items.length, rng)];
}
