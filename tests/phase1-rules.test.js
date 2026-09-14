import assert from 'node:assert/strict';
import test from 'node:test';

import { canTravelToNode } from '../src/map-rules.js';
import { canUseGameplayAction } from '../src/input-rules.js';
import { calculateRunPayout, describeRunPayout, unlockCharacter } from '../src/progression-rules.js';
import { calculateKillGold, calculateProjectileDamage } from '../src/combat-rules.js';

test('blocks travel to a reachable node before the active room is clear', () => {
  assert.equal(canTravelToNode({ isRoomCleared: false, mapData: { reachable: [2] } }, 2), false);
});

test('allows travel to a reachable node after the active room is clear', () => {
  assert.equal(canTravelToNode({ isRoomCleared: true, mapData: { reachable: [2] } }, 2), true);
});

test('blocks gameplay actions while paused, after death, and outside a run', () => {
  assert.equal(canUseGameplayAction({ gameState: 'playing', isPaused: true, player: { hp: 10 } }), false);
  assert.equal(canUseGameplayAction({ gameState: 'playing', isPaused: false, player: { hp: 0 } }), false);
  assert.equal(canUseGameplayAction({ gameState: 'victory', isPaused: false, player: { hp: 10 } }), false);
});

test('allows gameplay actions during an active unpaused run', () => {
  assert.equal(canUseGameplayAction({ gameState: 'playing', isPaused: false, player: { hp: 1 } }), true);
});

test('unlocks Val using her selectable character ID', () => {
  const result = unlockCharacter({ soulChips: 50, unlockedCharacters: ['luciano'] }, 'valerie', 50);
  assert.deepEqual(result, { soulChips: 0, unlockedCharacters: ['luciano', 'valerie'] });
});

test('normalizes the legacy Val unlock ID without duplicating it', () => {
  const result = unlockCharacter({ soulChips: 50, unlockedCharacters: ['luciano', 'val'] }, 'valerie', 50);
  assert.deepEqual(result, { soulChips: 50, unlockedCharacters: ['luciano', 'valerie'] });
});

test('includes cleared-room Soul Chips and converted run Gold in a voluntary quit payout', () => {
  assert.equal(calculateRunPayout({ runSoulChips: 7, player: { gold: 39 } }), 10);
});

test('uses the same payout total for a run-ending display and settlement', () => {
  assert.deepEqual(describeRunPayout({ runSoulChips: 7, player: { gold: 39 } }), {
    cashChips: 3,
    payout: 10,
  });
});

test('applies Blood Money to every kill reward', () => {
  assert.equal(calculateKillGold(10, ['blood_money']), 15);
  assert.equal(calculateKillGold(10, []), 10);
});

test('applies Hollow Points to boss and normal projectile damage through one rule', () => {
  assert.equal(calculateProjectileDamage(2, ['hollow_point']), 3);
  assert.equal(calculateProjectileDamage(2, []), 2);
});
