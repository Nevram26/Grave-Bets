import { pickRandom } from './random.js';

export const BASE_RESPIN_COST = 10;

function unseenRelics(chest, relics) {
  const seen = new Set(chest.seenRelicIds || []);
  return relics.filter((relic) => !seen.has(relic.id));
}

export function openChest(chest, relics, rng = Math.random) {
  if (!chest || chest.used) throw new Error('cannot open a resolved chest');
  if (chest.offeredRelic) {
    const seenRelicIds = chest.seenRelicIds?.length
      ? [...chest.seenRelicIds]
      : [chest.offeredRelic.id];
    return {
      ...chest,
      seenRelicIds,
      paidRespinCount: chest.paidRespinCount || 0,
    };
  }
  const offeredRelic = { ...pickRandom(relics, rng) };
  return {
    ...chest,
    offeredRelic,
    seenRelicIds: [offeredRelic.id],
    paidRespinCount: 0,
  };
}

export function getRespinQuote(chest, relics, freeRespins, gold) {
  const paidRespinCount = chest?.paidRespinCount || 0;
  const cost = BASE_RESPIN_COST * (2 ** paidRespinCount);
  if (!chest || chest.used) {
    return { allowed: false, reason: 'resolved', cost, usesFree: false };
  }
  if (unseenRelics(chest, relics).length === 0) {
    return { allowed: false, reason: 'exhausted', cost, usesFree: false };
  }
  if (freeRespins > 0) {
    return { allowed: true, reason: null, cost: 0, usesFree: true };
  }
  if (gold < cost) {
    return {
      allowed: false,
      reason: 'insufficient-gold',
      cost,
      usesFree: false,
    };
  }
  return { allowed: true, reason: null, cost, usesFree: false };
}

export function respinChest({
  chest,
  relics,
  freeRespins,
  gold,
  rng = Math.random,
}) {
  const quote = getRespinQuote(chest, relics, freeRespins, gold);
  if (!quote.allowed) {
    return {
      ok: false,
      reason: quote.reason,
      cost: quote.cost,
      chest,
      freeRespins,
      gold,
      acceptedRelic: null,
    };
  }

  const offeredRelic = { ...pickRandom(unseenRelics(chest, relics), rng) };
  return {
    ok: true,
    reason: null,
    cost: quote.cost,
    chest: {
      ...chest,
      offeredRelic,
      seenRelicIds: [...(chest.seenRelicIds || []), offeredRelic.id],
      paidRespinCount: (chest.paidRespinCount || 0) + (quote.usesFree ? 0 : 1),
    },
    freeRespins: freeRespins - (quote.usesFree ? 1 : 0),
    gold: gold - quote.cost,
    acceptedRelic: null,
  };
}

export function resolveChest(chest, choice) {
  if (!chest || chest.used) {
    return { ok: false, reason: 'resolved', chest, acceptedRelic: null };
  }
  if (choice !== 'take' && choice !== 'walk') {
    throw new RangeError('choice must be take or walk');
  }
  return {
    ok: true,
    reason: null,
    chest: { ...chest, used: true },
    acceptedRelic: choice === 'take' ? chest.offeredRelic : null,
  };
}
