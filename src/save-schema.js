import { createInitialState } from './state.js';
import { normalizeCharacterUnlockIds } from './progression-rules.js';
import { restoreRunRng } from './rng.js';

export const META_SAVE_SCHEMA_VERSION = 1;
export const RUN_SAVE_SCHEMA_VERSION = 2;
export const SAVE_SCHEMA_VERSION = META_SAVE_SCHEMA_VERSION;

function clone(value) {
  return structuredClone(value);
}

function isRecord(value) {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function numberOr(value, fallback) {
  return Number.isFinite(value) ? value : fallback;
}

function integerOr(value, fallback) {
  return Number.isInteger(value) && value >= 0 ? value : fallback;
}

function entitySnapshot(entity) {
  if (!entity) return null;
  return {
    ...clone(entity),
    statusEffects: clone(entity.statusEffects || []),
  };
}

export function createMetaDefaults() {
  const defaults = createInitialState().meta;
  return {
    schemaVersion: META_SAVE_SCHEMA_VERSION,
    soulChips: defaults.soulChips,
    unlockedCharacters: [...defaults.unlockedCharacters],
    upgrades: { ...defaults.upgrades },
  };
}

export function normalizeMeta(raw) {
  if (!isRecord(raw)) throw new TypeError('meta save must be an object');
  const version = Number.isInteger(raw.schemaVersion) ? raw.schemaVersion : 0;
  if (version > META_SAVE_SCHEMA_VERSION) {
    throw new RangeError(`unsupported meta schema version ${version}`);
  }
  const defaults = createMetaDefaults();
  const upgrades = isRecord(raw.upgrades) ? raw.upgrades : {};
  return {
    schemaVersion: META_SAVE_SCHEMA_VERSION,
    soulChips: Math.max(0, numberOr(raw.soulChips, defaults.soulChips)),
    unlockedCharacters: Array.isArray(raw.unlockedCharacters)
      ? normalizeCharacterUnlockIds(raw.unlockedCharacters.filter((id) => typeof id === 'string'))
      : [...defaults.unlockedCharacters],
    upgrades: {
      startingGold: Math.max(0, numberOr(upgrades.startingGold, defaults.upgrades.startingGold)),
      extraHp: Math.max(0, numberOr(upgrades.extraHp, defaults.upgrades.extraHp)),
      canRespinChest: integerOr(
        upgrades.canRespinChest,
        defaults.upgrades.canRespinChest,
      ),
      startWithRelic: typeof upgrades.startWithRelic === 'boolean'
        ? upgrades.startWithRelic
        : defaults.upgrades.startWithRelic,
    },
  };
}

export function createRunSnapshot(state, now = Date.now()) {
  return {
    schemaVersion: RUN_SAVE_SCHEMA_VERSION,
    player: {
      x: state.player.x,
      y: state.player.y,
      hp: state.player.hp,
      maxHp: state.player.maxHp,
      gold: state.player.gold,
      armor: state.player.armor,
      armorTimer: state.player.armorTimer,
      characterId: state.player.characterId,
      suit: state.player.suit,
      emoji: state.player.emoji,
      radius: state.player.radius,
      speed: state.player.speed,
      stats: clone(state.player.stats),
      relics: clone(state.player.relics),
      quirkState: clone(state.player.quirkState),
      activeCooldown: state.player.activeCooldown,
      shotCount: state.player.shotCount,
      statusEffects: clone(state.player.statusEffects),
      invulnerable: state.player.invulnerable,
      dashCooldown: state.player.dashCooldown,
      dashTimer: state.player.dashTimer,
      dashVx: state.player.dashVx,
      dashVy: state.player.dashVy,
      dashGhosts: [],
    },
    boss: entitySnapshot(state.boss),
    enemies: state.enemies.map(entitySnapshot),
    enemyProjectiles: clone(state.enemyProjectiles),
    projectiles: clone(state.projectiles),
    visualEffects: clone(state.visualEffects),
    obstacles: clone(state.obstacles),
    elevator: clone(state.elevator),
    bossState: clone(state.bossState),
    chest: clone(state.chest),
    shopRelics: clone(state.shopRelics),
    shopkeeper: clone(state.shopkeeper),
    rooms: clone(state.rooms),
    corridors: clone(state.corridors),
    mapData: clone(state.mapData),
    rng: state.rng.snapshot(),
    currentFloor: state.currentFloor,
    nextEnemyId: state.nextEnemyId,
    currentNodeIndex: state.currentNodeIndex,
    currentNodeType: state.currentNodeType,
    roomType: state.roomType,
    isRoomCleared: state.isRoomCleared,
    runSoulChips: state.runSoulChips,
    runFreeRespins: state.runFreeRespins,
    totalEncounters: state.totalEncounters,
    timestamp: now,
  };
}

function normalizeEntity(entity) {
  if (!isRecord(entity)) return null;
  return {
    ...clone(entity),
    statusEffects: Array.isArray(entity.statusEffects)
      ? clone(entity.statusEffects)
      : [],
  };
}

function normalizeChest(chest) {
  if (!isRecord(chest)) return null;
  const offeredRelic = isRecord(chest.offeredRelic)
    ? clone(chest.offeredRelic)
    : null;
  const seenRelicIds = Array.isArray(chest.seenRelicIds)
    ? chest.seenRelicIds.filter((id) => typeof id === 'string')
    : offeredRelic?.id
      ? [offeredRelic.id]
      : [];
  return {
    ...clone(chest),
    offeredRelic,
    seenRelicIds,
    paidRespinCount: integerOr(chest.paidRespinCount, 0),
  };
}

export function normalizeRunSnapshot(raw) {
  if (!isRecord(raw)) throw new TypeError('run snapshot must be an object');
  const version = Number.isInteger(raw.schemaVersion) ? raw.schemaVersion : 0;
  if (version > RUN_SAVE_SCHEMA_VERSION) {
    throw new RangeError(`unsupported run schema version ${version}`);
  }
  if (!isRecord(raw.player)
      || !Array.isArray(raw.enemies)
      || !Array.isArray(raw.rooms)
      || !isRecord(raw.mapData)
      || !Array.isArray(raw.mapData.nodes)
      || !Array.isArray(raw.mapData.rows)) {
    throw new TypeError('run snapshot is missing required gameplay state');
  }

  const defaults = createInitialState();
  const base = createRunSnapshot(defaults, 0);
  const playerStats = isRecord(raw.player.stats) ? raw.player.stats : {};
  const bossState = isRecord(raw.bossState) ? raw.bossState : {};
  const currentFloor = integerOr(raw.currentFloor, base.currentFloor);
  const rng = Object.hasOwn(raw, 'rng')
    ? restoreRunRng(raw.rng).snapshot()
    : base.rng;
  let nextEnemyId = integerOr(raw.nextEnemyId, base.nextEnemyId);
  const enemies = raw.enemies.map(normalizeEntity).filter(Boolean).map((enemy) => {
    if (typeof enemy.id === 'string' && enemy.id.length > 0) return enemy;
    const id = `enemy-${nextEnemyId}`;
    nextEnemyId += 1;
    return { ...enemy, id };
  });
  let elevator = Object.hasOwn(raw, 'elevator') ? clone(raw.elevator) : null;
  if (version === 0
      && elevator === null
      && raw.boss === null
      && raw.isRoomCleared === true
      && raw.currentNodeType === 'Boss'
      && currentFloor < 4) {
    elevator = { x: 1500, y: 1500, emoji: '\u{1F6B7}', used: false };
  }

  return {
    ...base,
    schemaVersion: RUN_SAVE_SCHEMA_VERSION,
    player: {
      ...base.player,
      ...clone(raw.player),
      stats: { ...base.player.stats, ...clone(playerStats) },
      relics: Array.isArray(raw.player.relics) ? clone(raw.player.relics) : [],
      quirkState: isRecord(raw.player.quirkState)
        ? clone(raw.player.quirkState)
        : {},
      statusEffects: Array.isArray(raw.player.statusEffects)
        ? clone(raw.player.statusEffects)
        : [],
      dashGhosts: [],
    },
    boss: normalizeEntity(raw.boss),
    enemies,
    enemyProjectiles: Array.isArray(raw.enemyProjectiles)
      ? clone(raw.enemyProjectiles)
      : [],
    projectiles: Array.isArray(raw.projectiles) ? clone(raw.projectiles) : [],
    visualEffects: Array.isArray(raw.visualEffects)
      ? clone(raw.visualEffects)
      : [],
    obstacles: Array.isArray(raw.obstacles) ? clone(raw.obstacles) : [],
    elevator,
    bossState: {
      ...clone(base.bossState),
      ...clone(bossState),
      lockdownWalls: Array.isArray(bossState.lockdownWalls)
        ? clone(bossState.lockdownWalls)
        : [],
      clones: Array.isArray(bossState.clones) ? clone(bossState.clones) : [],
    },
    chest: normalizeChest(raw.chest),
    shopRelics: Array.isArray(raw.shopRelics) ? clone(raw.shopRelics) : [],
    shopkeeper: isRecord(raw.shopkeeper) ? clone(raw.shopkeeper) : null,
    rooms: raw.rooms.map((room) => ({
      ...clone(room),
      features: Array.isArray(room.features) ? clone(room.features) : [],
    })),
    corridors: Array.isArray(raw.corridors) ? clone(raw.corridors) : [],
    mapData: {
      nodes: clone(raw.mapData.nodes),
      rows: clone(raw.mapData.rows),
      visited: isRecord(raw.mapData.visited) ? clone(raw.mapData.visited) : {},
      reachable: Array.isArray(raw.mapData.reachable)
        ? clone(raw.mapData.reachable)
        : [],
    },
    rng,
    currentFloor,
    nextEnemyId,
    currentNodeIndex: Number.isInteger(raw.currentNodeIndex)
      ? raw.currentNodeIndex
      : base.currentNodeIndex,
    currentNodeType: typeof raw.currentNodeType === 'string'
      ? raw.currentNodeType
      : base.currentNodeType,
    roomType: typeof raw.roomType === 'string' ? raw.roomType : base.roomType,
    isRoomCleared: raw.isRoomCleared === true,
    runSoulChips: Math.max(0, numberOr(raw.runSoulChips, 0)),
    runFreeRespins: integerOr(raw.runFreeRespins, 0),
    totalEncounters: integerOr(raw.totalEncounters, 0),
    timestamp: numberOr(raw.timestamp, 0),
  };
}

export function restoreRunSnapshot(state, snapshot) {
  const snap = normalizeRunSnapshot(snapshot);
  Object.assign(state.player, clone(snap.player));
  state.boss = clone(snap.boss);
  state.enemies = clone(snap.enemies);
  state.enemyProjectiles = clone(snap.enemyProjectiles);
  state.projectiles = clone(snap.projectiles);
  state.visualEffects = clone(snap.visualEffects);
  state.obstacles = clone(snap.obstacles);
  state.elevator = clone(snap.elevator);
  state.bossState = clone(snap.bossState);
  state.chest = clone(snap.chest);
  state.shopRelics = clone(snap.shopRelics);
  state.shopkeeper = clone(snap.shopkeeper);
  state.rooms = clone(snap.rooms);
  state.corridors = clone(snap.corridors);
  state.mapData = clone(snap.mapData);
  state.rng = restoreRunRng(snap.rng);
  state.currentFloor = snap.currentFloor;
  state.nextEnemyId = snap.nextEnemyId;
  state.currentNodeIndex = snap.currentNodeIndex;
  state.currentNodeType = snap.currentNodeType;
  state.roomType = snap.roomType;
  state.isRoomCleared = snap.isRoomCleared;
  state.runSoulChips = snap.runSoulChips;
  state.runFreeRespins = snap.runFreeRespins;
  state.totalEncounters = snap.totalEncounters;
  state.deferredMap = false;
  state.gameState = 'playing';
}
