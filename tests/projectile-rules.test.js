import assert from 'node:assert/strict';
import test from 'node:test';

import { canProjectileHitTarget, recordProjectileHit } from '../src/projectile-rules.js';

test('a piercing projectile hits an enemy only once', () => {
  const projectile = { hitEnemyIds: [] };
  assert.equal(canProjectileHitTarget(projectile, 'enemy-2'), true);

  const afterHit = recordProjectileHit(projectile, 'enemy-2');

  assert.deepEqual(afterHit.hitEnemyIds, ['enemy-2']);
  assert.equal(canProjectileHitTarget(afterHit, 'enemy-2'), false);
});

test('a piercing projectile can still hit a different enemy', () => {
  const projectile = { hitEnemyIds: ['enemy-2'] };
  assert.equal(canProjectileHitTarget(projectile, 'enemy-3'), true);
});
