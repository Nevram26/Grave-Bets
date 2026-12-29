# GRAVE BETS!
## Testing and Acceptance Specification

**Purpose:** Give Codex objective gates for refactors and features while preserving manual playtesting for feel.

---

> **Written for the browser prototype.** The game is now built in Godot 4.8 (`godot/`), so read "browser flow" as "the game". The checks to run are `tests/rules.gd` and `tests/play.gd`, described in `godot/README.md`; `npm run verify` only covers the old prototype.

# 1. Verification Principle

A gameplay feature is not complete because it renders.

A feature is complete when:
1. its rule is testable;
2. automated tests cover important edge cases;
3. the browser flow works;
4. save/resume is considered;
5. the feature survives a manual play session.

Keep the existing `npm run verify` command green throughout development.

---

# 2. Test Layers

## 2.1 Unit Tests

Use for:
- RNG;
- formulas;
- odds;
- damage rules;
- ammo;
- reload;
- mana;
- streak;
- Chip economy;
- score;
- save normalization.

## 2.2 System/Integration Tests

Use for:
- wager offer → accept → resolve;
- save → restore;
- room enter → clear;
- Danger Room lock;
- settlement;
- relic triggers;
- character passive triggers.

## 2.3 Browser Smoke Tests

Automate if practical.

At minimum, keep a written manual smoke checklist until browser automation exists.

## 2.4 Manual Playtests

Required for:
- movement feel;
- telegraph readability;
- bullet density;
- wager interruption;
- difficulty;
- economy temptation;
- cash-out pressure;
- pixel-art readability.

---

# 3. Baseline Regression Checklist

Before major refactors, verify:

- app starts from local HTTP server;
- lounge opens;
- run starts;
- character select works;
- WASD movement works;
- mouse aim works;
- attack works;
- dash works;
- room locks/unlocks;
- map opens;
- shop works;
- chest/treasure works if retained;
- boss can be reached;
- next-floor transition works;
- death settles;
- victory settles;
- save/resume works.

If a baseline feature is intentionally replaced, record that in the implementation task.

---

# 4. Deterministic RNG Acceptance

Automated tests must prove:

1. identical seed produces identical deterministic sequence;
2. different seed changes sequence;
3. snapshot/restore resumes exact next value;
4. map generation is reproducible;
5. wager RNG is reproducible;
6. shop/loot RNG is reproducible;
7. cosmetic RNG calls do not change gameplay outcomes.

Development tooling must expose current run seed.

---

# 5. Save-System Acceptance

Test:

- new save creation;
- valid save load;
- missing optional field normalization;
- migration from supported prior schema;
- incompatible version failure;
- corrupt JSON/data failure;
- duplicate settlement prevention;
- death settlement;
- cash-out settlement;
- victory settlement if still reachable;
- run checkpoint clear after settlement;
- RNG state restoration;
- ammo restoration;
- mana restoration;
- active wager restoration where supported;
- score restoration;
- relic runtime state restoration.

Manual:
- save mid-run;
- close browser;
- reopen;
- continue;
- verify same state.

---

# 6. Movement Acceptance

Manual criteria:

- player starts/stops predictably;
- small corrections are easy;
- movement never snaps to grid;
- diagonal movement is normalized;
- player facing follows cursor;
- backward movement while aiming is valid;
- collision does not visibly jitter under normal play.

Automated where possible:
- normalized diagonal speed;
- fixed-step movement distance;
- collision boundary rules.

---

# 7. Dash Acceptance

Automated:
- cooldown;
- distance;
- duration;
- i-frame window;
- charge count;
- cannot incorrectly remain invulnerable;
- state restores after save if dash state is saved.

Manual:
- feels reliable under projectile pressure;
- hit feedback makes failed dodge understandable.

---

# 8. Combo Acceptance

Automated:
- first attack enters combo;
- follow-up within window advances;
- late input resets;
- finisher executes correct profile;
- dash interaction follows configured behavior;
- attack after dash can trigger supported branch;
- combo does not get stuck.

Manual:
- combo timing feels intentional;
- dash combo does not feel accidental.

---

# 9. Physical Ammo Acceptance

Test:
- firing decrements magazine;
- empty magazine cannot fire;
- reload transfers correct amount;
- reserve cannot go negative;
- finite reserve depletes;
- infinite reserve weapon still reloads;
- ammo pickup respects max reserve;
- shop purchase grants correct amount;
- save/resume preserves values.

Manual:
- low ammo creates pressure without soft-locking the run.

---

# 10. Mana Acceptance

Test:
- damage event generates configured mana;
- kill event generates configured mana;
- mana caps correctly;
- ability spends correct amount;
- insufficient mana prevents cast;
- no unintended passive refill.

Manual:
- player earns mana by engaging;
- optimal mage play does not involve hiding until refill.

---

# 11. Telegraph Acceptance

Every damaging enemy attack should have a testable windup unless explicitly exempt.

Test:
- telegraph duration;
- damage cannot occur before execute state;
- recovery begins after execute;
- cancellation behavior on enemy death/stun;
- phase changes do not leave stale telegraphs.

Manual:
- player can usually explain why damage happened;
- visual indicator matches actual hit area closely;
- audio cue is useful but not required to understand attack.

---

# 12. Bullet-Hell Acceptance

Manual:
- projectile contrast is readable against room art;
- dangerous projectiles are distinguishable from harmless effects;
- patterns have learnable structure;
- room geometry does not routinely create unavoidable hits;
- telegraphs are readable under multiple enemies;
- difficulty comes from execution, not visual noise.

---

# 13. Wager UI Acceptance

Every wager panel must show:
- stake;
- condition/odds;
- payout;
- failure;
- accept;
- decline if allowed;
- decision timer if active.

Test:
- UI receives computed odds from simulation;
- UI cannot show one probability while simulation uses another;
- accepting twice is impossible;
- expired offer cannot later be accepted;
- declining does not spend stake unless definition explicitly says so.

Manual:
- wager can be understood quickly under pressure.

---

# 14. Pre-Room Wager Acceptance

Test:
- offer exists before room start;
- accepted condition begins tracking at correct time;
- room result resolves exactly once;
- room clear and wager resolution ordering is deterministic.

Manual:
- wager changes intended combat behavior.

---

# 15. Danger Room Acceptance

Test:
- node is optional;
- entry is blocked without accepted wager;
- accepted wager unlocks entry;
- reward table is better than Normal baseline;
- save/resume preserves acceptance/room state.

Manual:
- reward is tempting enough to consider;
- player does not feel forced to enter.

---

# 16. Triggered Mid-Combat Wager Acceptance

Test:
- only explicit trigger creates offer;
- no per-frame random generation;
- offer appears at most configured number of times;
- F/context input opens panel;
- simulation pauses on inspect;
- decision timer follows specified clock behavior;
- returning closes panel and resumes simulation.

Manual:
- does not constantly interrupt combat;
- trigger feels connected to what just happened.

---

# 17. Luck Acceptance

Test:
- valid range 0–100;
- formula is centralized;
- final odds clamped;
- modifiers stack in correct order;
- displayed breakdown equals simulation calculation.

Manual:
- player can understand that Luck helps without reading source code.

---

# 18. Streak Acceptance

Test:
- successful wager changes streak correctly;
- declined wager does not count as failure unless configured;
- failure penalty depends on wager/stake data;
- thresholds activate exactly once where appropriate;
- payout multiplier updates correctly;
- best streak tracks correctly;
- save/resume preserves streak.

Manual:
- increasing streak makes player want to keep gambling.

---

# 19. Suit-System Acceptance

Test:
- suit tags validate;
- content may have multiple suits;
- no global suit-vs-suit damage multiplier remains;
- damage type remains independent;
- relic queries by suit work.

Manual:
- suit identity is understandable from UI/iconography.

---

# 20. Relic Acceptance

For every MVP relic:
- description matches behavior;
- trigger path has a test;
- save/resume preserves required state;
- stacking rule is explicit;
- missing handler fails loudly in development.

Manual:
- at least half the MVP relic pool noticeably changes decisions, not just numbers.

---

# 21. Chip Economy Acceptance

Test:
- Chips cannot become negative unless explicit debt system exists;
- shop spend;
- wager stake;
- payout;
- refund;
- reroll;
- ammo purchase;
- heal purchase;
- room reward.

Manual:
- at least two competing uses matter in a normal run.

---

# 22. Cash-Out Acceptance

Test:
- cash-out only at valid location/state;
- conversion uses authoritative formula;
- run ends after settlement;
- settlement is atomic;
- cannot cash out twice;
- high score records;
- run checkpoint clears.

Manual:
- player sometimes hesitates between leaving and continuing.

---

# 23. Death Acceptance

Test:
- death stops active combat;
- accepted wagers resolve/cancel according to rule;
- consolation settlement computed once;
- score preserved;
- active run cleared after settlement;
- meta reward cannot duplicate.

Manual:
- death feels costly but run does not feel completely meaningless.

---

# 24. Score Acceptance

Test each scoring source.

Run summary should reconcile:
- event counts;
- bonuses;
- multipliers;
- final score.

High scores persist.

No online service required.

---

# 25. Pixel-Art Pipeline Acceptance

Technical:
- game entities render from asset IDs;
- animation state maps to clips;
- missing asset has development fallback;
- no critical mechanics depend on emoji;
- replacing sprite sheet does not require combat code changes.

Manual:
- player, enemies, hostile projectiles, pickups, telegraphs, and interactables remain distinguishable at gameplay zoom.

---

# 26. MVP Character Acceptance

For the one polished MVP character:

- distinct health pool;
- primary weapon family;
- at least 2 weapon variants or variant-ready path;
- compatible secondary;
- active ability;
- unique gambling mechanic;
- ammo or mana resource;
- dash;
- Luck/streak interaction where designed;
- save/resume;
- unlock/select flow.

Manual:
- character feels like a casino-themed combat identity, not a generic shooter skin.

---

# 27. MVP Boss Acceptance

Boss must have:
- readable telegraphs;
- at least two meaningful attack patterns;
- at least one phase or escalation;
- interaction with wager system or casino identity;
- deterministic behavior under fixed seed where randomness is used;
- correct room clear;
- correct reward/settlement progression.

Manual:
- difficult but learnable;
- no unavoidable damage under ordinary intended conditions.

---

# 28. MVP Exit Gate

Do not declare MVP ready only because all features exist.

Require:

### Automated
- all verification green;
- deterministic RNG tests green;
- save/settlement tests green;
- wager tests green;
- combat-rule tests green.

### Manual
At least several complete runs covering:
- no-wager conservative play;
- high-wager greedy play;
- Danger Room route;
- mid-combat wager;
- low-ammo recovery;
- death;
- cash out;
- save/resume;
- boss clear.

### Design Questions

The MVP passes only if playtesting supports all of these:

1. Is movement deliberate?
2. Are hits readable?
3. Are wagers understandable quickly?
4. Does the player sometimes decline a wager?
5. Does the player sometimes accept a wager they know is dangerous?
6. Does streak create greed?
7. Are Danger Rooms optional but tempting?
8. Do Chips have competing uses?
9. Does cash-out create hesitation?
10. Does the character's casino mechanic materially change combat?
11. Can a lost sequence be recovered from through skill?
12. Does the game feel hard rather than arbitrary?

If multiple answers are “no,” iterate before expanding content.
