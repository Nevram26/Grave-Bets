const LEGACY_CHARACTER_IDS = {
  val: 'valerie',
};

export function normalizeCharacterUnlockIds(unlockedCharacters) {
  return [...new Set((unlockedCharacters || []).map(
    (id) => LEGACY_CHARACTER_IDS[id] || id,
  ))];
}

export function unlockCharacter(meta, characterId, cost) {
  const unlockedCharacters = normalizeCharacterUnlockIds(meta.unlockedCharacters);
  if (unlockedCharacters.includes(characterId)) {
    return { ...meta, unlockedCharacters };
  }
  if (meta.soulChips < cost) return { ...meta, unlockedCharacters };
  return {
    ...meta,
    soulChips: meta.soulChips - cost,
    unlockedCharacters: [...unlockedCharacters, characterId],
  };
}

export function calculateRunPayout(state) {
  return state.runSoulChips + Math.floor(state.player.gold / 10);
}

export function describeRunPayout(state) {
  return {
    cashChips: Math.floor(state.player.gold / 10),
    payout: calculateRunPayout(state),
  };
}
