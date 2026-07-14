import test from 'node:test';
import assert from 'node:assert/strict';
import { applyDamage, resolveBlackjack } from '../src/combat-rules.js';

test('nonlethal damage preserves remaining HP', () => {
  assert.deepEqual(applyDamage(20, 7), { hp: 13, killed: false });
});

test('lethal damage clamps HP at zero', () => {
  assert.deepEqual(applyDamage(5, 9), { hp: 0, killed: true });
});

test('blackjack below 21 remains pending', () => {
  assert.deepEqual(resolveBlackjack(20), { total: 20, outcome: 'pending' });
});

test('blackjack at exactly 21 succeeds and resets', () => {
  assert.deepEqual(resolveBlackjack(21), { total: 0, outcome: 'blackjack' });
});

test('blackjack above 21 busts and resets', () => {
  assert.deepEqual(resolveBlackjack(22), { total: 0, outcome: 'bust' });
});
