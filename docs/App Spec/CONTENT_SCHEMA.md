# GRAVE BETS!
## Content Schema and Data Contracts

**Purpose:** Keep gameplay content authorable as data and prevent Codex from scattering balance constants across simulation, UI, and rendering.

The examples below are conceptual JavaScript shapes from the browser prototype. In Godot the real content is in `godot/data.gd`, which is simpler; use this as a guide to what each kind of content needs.

---

# 1. General Rules

1. Every content definition has a stable `id`.
2. Display text is not the authoritative source of mechanical values.
3. UI reads authoritative computed values.
4. Save files store stable IDs and runtime state, not duplicated content definitions.
5. Definitions should support validation.
6. Tags use controlled vocabularies where practical.

---

# 2. Character Definition

```js
{
  id: "luciano",
  name: "Luciano",
  unlockId: "character_luciano",
  base: {
    maxHp: 90,
    moveSpeed: 1.0,
    luck: 10,
    startingChips: 100
  },
  primaryWeaponFamily: "revolver",
  compatibleSecondaryTags: ["PHYSICAL_RANGED", "AGILE"],
  activeAbilityId: "luciano_active",
  gamblingMechanicId: "roulette",
  dashProfileId: "standard_dash",
  visualId: "luciano",
  audioProfileId: "luciano"
}
```

Numbers above are examples only.

---

# 3. Weapon Family

```js
{
  id: "revolver",
  ownerCharacterIds: ["luciano"],
  damageType: "PHYSICAL",
  tags: ["PHYSICAL_RANGED", "AGILE"],
  baseAttackProfile: "revolver_shot",
  supportsVariants: true
}
```

---

# 4. Weapon Variant

```js
{
  id: "revolver_loaded",
  familyId: "revolver",
  name: "Loaded Revolver",
  rarity: "RARE",
  suitTags: ["DIAMONDS", "SPADES"],

  attack: {
    damage: 18,
    cooldownMs: 260,
    projectileId: "bullet_standard",
    projectilesPerShot: 1,
    spreadDegrees: 0
  },

  ammo: {
    type: "PHYSICAL",
    magazineSize: 6,
    startingReserve: 30,
    maxReserve: 72,
    reloadMs: 900,
    infiniteReserve: false
  },

  modifiers: [
    {
      trigger: "wager:won",
      effectId: "reload_one_round"
    }
  ]
}
```

---

# 5. Secondary Weapon

```js
{
  id: "derringer",
  name: "Derringer",
  tags: ["PHYSICAL_RANGED", "AGILE"],
  compatibleCharacterTags: ["PHYSICAL_RANGED"],
  damageType: "PHYSICAL",

  ammo: {
    magazineSize: 2,
    infiniteReserve: true,
    reloadMs: 1200
  }
}
```

Magic secondary:

```js
{
  id: "grave_bolt",
  tags: ["MAGIC_RANGED", "OCCULT"],
  damageType: "CURSE",
  manaCost: 20
}
```

---

# 6. Mana Profile

```js
{
  id: "aggressive_mage",
  maxMana: 100,
  passiveRegenPerSecond: 0,
  generation: [
    { event: "damage:dealt", amount: 2 },
    { event: "enemy:killed", amount: 8 },
    { event: "dash:perfect", amount: 6 }
  ]
}
```

Actual characters may use custom formulas.

---

# 7. Dash Profile

```js
{
  id: "standard_dash",
  distance: 120,
  durationMs: 150,
  cooldownMs: 700,
  invulnerableFromMs: 0,
  invulnerableToMs: 120,
  charges: 1,
  comboBehavior: "PRESERVE_WINDOW"
}
```

Numbers are tuning data.

---

# 8. Enemy Definition

```js
{
  id: "bone_croupier",
  name: "Bone Croupier",
  maxHp: 80,
  moveProfileId: "ranged_kiter",
  attackIds: ["chip_burst", "aimed_shot"],
  resistances: {
    PHYSICAL: 1.0,
    MAGIC: 1.0,
    CURSE: 0.8
  },
  drops: {
    chipTableId: "normal_enemy_chips",
    ammoTableId: "normal_enemy_ammo"
  },
  visualId: "bone_croupier",
  tags: ["RANGED", "CASINO"]
}
```

---

# 9. Enemy Attack / Telegraph

```js
{
  id: "chip_burst",
  cooldownMs: 1800,

  telegraph: {
    durationMs: 600,
    shape: "CONE",
    soundId: "croupier_windup",
    visualId: "danger_cone"
  },

  execute: {
    patternId: "fan_5",
    projectileId: "enemy_chip_projectile"
  },

  recoveryMs: 300
}
```

---

# 10. Projectile Pattern

```js
{
  id: "fan_5",
  type: "FAN",
  count: 5,
  totalArcDegrees: 60,
  speed: 260
}
```

Future patterns:
- ring;
- spiral;
- aimed burst;
- sweeping arc;
- delayed mine;
- wall;
- alternating lanes.

---

# 11. Relic

```js
{
  id: "blood_dividend",
  name: "Blood Dividend",
  rarity: "RARE",
  suitTags: ["HEARTS", "DIAMONDS"],
  tags: ["WAGER", "SACRIFICE"],

  effects: [
    {
      trigger: "wager:accepted",
      condition: {
        wagerTag: "PAYOUT"
      },
      effectId: "blood_dividend_offer"
    }
  ],

  descriptionKey: "relic.blood_dividend.description",
  stackRule: "UNIQUE"
}
```

Relic runtime state should be stored separately if needed:

```js
{
  relicId: "blood_dividend",
  counters: {
    usesThisFloor: 1
  }
}
```

---

# 12. Suit Tags

Controlled values:

```text
HEARTS
DIAMONDS
CLUBS
SPADES
```

Meaning:

- HEARTS: life, healing, sacrifice, comeback
- DIAMONDS: wealth, payout, shops, greed
- CLUBS: force, physical aggression, ammo, combo
- SPADES: death, curse, magic, crit, execute

Content can have multiple suits.

Suit tags do not inherently modify damage versus another suit.

---

# 13. Damage Types

Initial vocabulary:

```text
PHYSICAL
MAGIC
CURSE
FIRE
BLEED
SHOCK
```

A status and a damage type are not necessarily the same thing.

For example:
- `BLEED` may be a damage-over-time status applied by `PHYSICAL` attacks.
- `FIRE` may be both a direct type and a burn status source.

Keep the model explicit.

---

# 14. Wager Definition

```js
{
  id: "flawless_clear_01",
  title: "Not A Scratch",
  category: "PRE_ROOM",
  tags: ["ROOM_CLEAR", "NO_DAMAGE"],
  suitTags: ["DIAMONDS"],

  stake: {
    type: "CHIPS",
    amount: 25
  },

  condition: {
    type: "CLEAR_ROOM_WITHOUT_DAMAGE"
  },

  payout: [
    {
      type: "CHIPS",
      amount: 75
    },
    {
      type: "STREAK",
      amount: 1
    }
  ],

  failure: [
    {
      type: "LOSE_STAKE"
    }
  ],

  odds: {
    type: "SKILL_CONDITION",
    showProbability: false
  },

  canDecline: true,
  pauseOnInspect: true,
  decisionTimeMs: 5000
}
```

Probability wager:

```js
{
  id: "double_heal",
  category: "EVENT",
  stake: {
    type: "HEALING_OPPORTUNITY",
    amount: 20
  },
  odds: {
    type: "WEIGHTED_RNG",
    baseProbability: 0.60,
    usesLuck: true
  },
  payout: [
    { type: "HEAL", amount: 50 }
  ],
  failure: [
    { type: "HEAL", amount: 0 }
  ]
}
```

---

# 15. Wager Trigger

```js
{
  id: "elite_second_phase_offer",
  event: "enemy:phase_changed",
  filters: {
    enemyTag: "ELITE",
    phase: 2
  },
  wagerPoolId: "elite_phase_wagers",
  maxPerRoom: 1
}
```

No per-frame random popup.

---

# 16. Stake Tier

```js
{
  id: "HIGH_ROLLER",
  payoutMultiplier: 4.0,
  defaultFailureProfileId: "high_roller_failure",
  minStreak: 3
}
```

Stake tier is optional metadata. Individual wagers can override it.

---

# 17. Luck Formula Definition

Prefer one centralized formula.

Example conceptual configuration:

```js
{
  maxLuck: 100,
  luckToProbabilityCurveId: "default_luck_curve",
  minimumFinalProbability: 0.05,
  maximumFinalProbability: 0.95
}
```

Do not assume 1 Luck = 1 percentage point.

---

# 18. Streak Threshold

```js
{
  streak: 3,
  effects: [
    { type: "PAYOUT_MULTIPLIER", value: 1.10 }
  ]
}
```

```js
{
  streak: 5,
  effects: [
    { type: "UNLOCK_WAGER_TAG", value: "HIGH_ROLLER" }
  ]
}
```

---

# 19. Room Definition

```js
{
  id: "floor1_normal_a",
  type: "NORMAL",
  biomeId: "grave_casino_01",
  enemyPoolId: "floor1_normal_enemies",
  obstacleLayoutId: "room_layout_a",
  rewardTableId: "normal_room_reward"
}
```

Danger Room:

```js
{
  id: "floor1_danger_a",
  type: "DANGER",
  entryWagerPoolId: "floor1_danger_entry",
  enemyPoolId: "floor1_danger_enemies",
  rewardTableId: "danger_room_reward"
}
```

---

# 20. Shop Entry

```js
{
  id: "ammo_small",
  type: "AMMO",
  costChips: 20,
  eligibility: {
    requiresPhysicalAmmoUser: true
  },
  payload: {
    percentOfMaxReserve: 0.30
  }
}
```

Shop can sell:
- ammo;
- heal;
- relic;
- reroll;
- weapon variant;
- compatible secondary.

---

# 21. Cash-Out Rule

```js
{
  id: "floor2_cashout",
  floor: 2,
  soulChipRate: 0.10,
  scoreMultiplier: 1.2,
  continueMultiplierPreview: 1.5
}
```

Exact rates are balance data.

---

# 22. Score Event

Use additive scoring from semantic events.

Example:

```js
{
  event: "boss:defeated",
  points: 5000
}
```

Score should be auditable.

Run summary should expose why the score is what it is.

---

# 23. Unlock Definition

```js
{
  id: "character_val",
  type: "CHARACTER",
  targetId: "val",
  requirements: [
    {
      type: "SOUL_CHIPS",
      amount: 500
    }
  ]
}
```

Other unlock types may use:
- boss defeat;
- wager milestone;
- score threshold;
- discovery;
- Soul Chip purchase;
- challenge completion.

All five prototype characters should eventually have normal unlock definitions.

---

# 24. Validation

At startup/development verification, validate:

- duplicate IDs;
- missing referenced IDs;
- invalid suit tags;
- invalid damage types;
- weapon variant with missing family;
- relic effect with missing effect handler;
- wager trigger with missing wager pool;
- room with missing enemy pool;
- unlock target missing;
- undefined visual IDs where production expects them.

Data-validation failures should be loud in development.
