import { getSuitMultiplier, applyStatus } from './suits.js';
import { updateUI, addLog } from './hud.js';
import { settleRun } from './storage.js';
import { describeRunPayout } from './progression-rules.js';
import {
  applyDamage,
  calculateKillGold,
  calculateProjectileDamage,
  resolveBlackjack,
} from './combat-rules.js';

export function procRoxanneBlackjack(state, logBust = true) {
  const p = state.player;
  const qs = p.quirkState;
  const gainMultiplier = qs.roxanneDoubleDown > 0 ? 2 : 1;
  const gain = state.rng.fork('combat').int(1, 10) * gainMultiplier;
  const result = resolveBlackjack((qs.blackjack || 0) + gain);
  qs.blackjack = result.total;

  if (result.outcome === 'blackjack') {
    for (const enemy of [...state.enemies]) {
      if (Math.hypot(enemy.x - p.x, enemy.y - p.y) >= 200) continue;
      enemy.hp -= 3;
      state.visualEffects.push({
        x: enemy.x,
        y: enemy.y,
        radius: 10,
        alpha: 0.9,
      });
      if (enemy.hp <= 0) {
        const gold = calculateKillGold(state.rng.fork('loot').int(5, 15), state.player.relics);
        state.player.gold += gold;
        const index = state.enemies.indexOf(enemy);
        if (index !== -1) state.enemies.splice(index, 1);
      }
    }
    updateUI();
  } else if (result.outcome === 'bust') {
    qs.bustTimer = 180;
    if (logBust) addLog('BLACKJACK BUST! Silenced for 3s.', 'lose');
  }
}

export function meleeKill(target, state, dmg, msg) {
  if (target === state.boss) {
    const result = applyDamage(target.hp, dmg);
    target.hp = result.hp;
    if (result.killed) {
      defeatBoss(state);
    } else {
      addLog(`\uD83D\uDCA5 ${msg} Boss HP: ${target.hp}/${target.maxHp}`, 'info');
    }
    return;
  }
  if (target.isBossPart) {
    state.boss.hp -= dmg;
    addLog(`\u{1F5E1}\uFE0F Sister HP: ${state.boss.hp}/${state.boss.maxHp}`, 'info');
    if (state.boss.hp <= 0) {
      state.enemies = state.enemies.filter(e => e.hp > 0 && !e.isBossPart);
      defeatBoss(state);
    }
    return;
  }
  target.hp -= dmg;
  if (target.hp <= 0) {
    const gold = calculateKillGold(state.rng.fork('loot').int(5, 15), state.player.relics);
    state.player.gold += gold;
    const idx = state.enemies.indexOf(target);
    if (idx !== -1) state.enemies.splice(idx, 1);
    addLog(`\uD83D\uDCA5 ${msg} Enemy destroyed!`, 'win');
  } else {
    addLog(`\uD83D\uDCA5 ${msg} Enemy HP: ${target.hp}`, 'info');
  }
}

export function defeatBoss(state) {
  const boss = state.boss;
  if (!boss) return;
  const goldReward = calculateKillGold(state.rng.fork('loot').int(50, 100), state.player.relics);
  state.player.gold += goldReward;
  addLog('\u{1F451} BOSS DEFEATED!', 'win');
  state.visualEffects.push({ x: boss.x, y: boss.y, radius: 20, alpha: 0.9 });
  state.boss = null;

  if (state.currentFloor < 4) {
    state.elevator = { x: 1500, y: 1500, emoji: '\u{1F6B7}', used: false };
    state.isRoomCleared = true;
    state.runSoulChips += 5;
    addLog(`\u{1FADB} +5 Soul Chips! (${state.runSoulChips} this run)`, 'win');
    addLog('\u{1F6B7} An elevator to the next floor has arrived! Press [E] to ascend.', 'win');
  } else {
    const { cashChips, payout } = describeRunPayout(state);
    state.gameState = 'victory';
    const display = document.getElementById('victory-cash-out-display');
    if (cashChips > 0 || payout > 0) {
      display.textContent = `Cashed out ${state.player.gold} Gold for ${cashChips} Chips! Total this run: ${payout} \u{1FADB}`;
    } else {
      display.textContent = `\u{1FADB} ${payout} Soul Chips this run`;
    }
    const settlement = settleRun(state, payout);
    if (!settlement.ok) {
      addLog('Victory recorded, but the payout could not be settled safely.', 'lose');
    }
    document.getElementById('victory-screen').style.display = 'flex';
  }
}

export function processProjectileHit(enemy, state, damage = 1, projectile) {
  const p = state.player;

  const suit = projectile?.suit || p.suit;
  const mult = getSuitMultiplier(suit, enemy.suit);
  damage = calculateProjectileDamage(damage, p.relics, mult);

  if (mult !== 1.0) {
    const msg = mult > 1 ? 'ADVANTAGE!' : 'DISADVANTAGE!';
  }

  if (p.characterId === 'valerie') {
    p.shotCount = (p.shotCount || 0) + 1;
    if (p.shotCount % 5 === 0) {
      damage += 2;
    }
  }

  if (projectile?.applyStatus) {
    applyStatus(enemy, projectile.applyStatus, 180);
  }

  if (enemy.isBossPart) {
    state.boss.hp -= damage;
    if (state.boss.hp <= 0) {
      state.enemies = state.enemies.filter(e => e.hp > 0 && !e.isBossPart);
      defeatBoss(state);
      return { killed: false, message: `\u{1F5E1}\uFE0F Sisters defeated!`, multiplier: mult };
    }
    return { killed: false, message: `\u{1F5E1}\uFE0F Sister HP: ${state.boss.hp}/${state.boss.maxHp}`, multiplier: mult };
  }

  enemy.hp -= damage;

  if (enemy.hp <= 0) {
    const gold = calculateKillGold(state.rng.fork('loot').int(5, 15), p.relics);
    p.gold += gold;

    const idx = state.enemies.indexOf(enemy);
    if (idx !== -1) state.enemies.splice(idx, 1);

    return {
      killed: true,
      message: `\uD83D\uDCA5 Enemy destroyed! +${gold} Gold!`,
      multiplier: mult,
    };
  }

  return {
    killed: false,
    message: `\uD83D\uDCA5 Hit! Enemy HP: ${enemy.hp}`,
    multiplier: mult,
  };
}
