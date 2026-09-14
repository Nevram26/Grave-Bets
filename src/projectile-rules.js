export function canProjectileHitTarget(projectile, enemyId) {
  return !enemyId || !(projectile.hitEnemyIds || []).includes(enemyId);
}

export function recordProjectileHit(projectile, enemyId) {
  if (!enemyId || (projectile.hitEnemyIds || []).includes(enemyId)) return projectile;
  return {
    ...projectile,
    hitEnemyIds: [...(projectile.hitEnemyIds || []), enemyId],
  };
}
