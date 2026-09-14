export function applyDamage(currentHp, damage) {
  const safeHp = Number.isFinite(currentHp) ? currentHp : 0;
  const safeDamage = Number.isFinite(damage) ? Math.max(0, damage) : 0;
  const hp = Math.max(0, safeHp - safeDamage);
  return { hp, killed: hp === 0 };
}

export function resolveBlackjack(total) {
  if (total === 21) return { total: 0, outcome: 'blackjack' };
  if (total > 21) return { total: 0, outcome: 'bust' };
  return { total, outcome: 'pending' };
}

export function calculateKillGold(baseGold, relicIds = []) {
  return relicIds.includes('blood_money') ? Math.floor(baseGold * 1.5) : baseGold;
}

export function calculateProjectileDamage(baseDamage, relicIds = [], multiplier = 1) {
  const damage = relicIds.includes('hollow_point') ? baseDamage + 1 : baseDamage;
  return Math.ceil(damage * multiplier);
}
