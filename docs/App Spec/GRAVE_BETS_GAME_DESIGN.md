# GRAVE BETS!
## Authoritative Game Design Specification

**Status:** Source of truth for gameplay. Story and tone live in [STORY.md](STORY.md).
**Target:** PC, with controller support planned after MVP
**Built in:** Godot 4.8, in [`godot/`](../../godot/README.md)
**Genre:** Real-time top-down action roguelite / bullet-hell / gambling-risk game
**Tone:** Grim pixel art, bleak with dry humour, dark casino fantasy
**Core fantasy:** You died owing, and the House bought the debt. Win your way out of a cursed casino by fighting well, reading danger, and voluntarily risking run resources for greater power and payout.

> **Primary design rule:** The player should usually know the risk, choose the risk, and own the consequence.

This document replaces the old root `DESIGN.md` (grid movement, D6 combat, Gold, Juice), which has been removed.

## What is built today

The first floor is playable from start to finish. Exact numbers live in `godot/data.gd`; the ones in this document explain intent.

| Area | In the game | Still missing |
|---|---|---|
| Characters | Luciano | Val, Buster, Silas, Roxanne (sprites drawn, not playable) |
| Enemies | Card Bat, Ghost Dealer, Dice Spider, Bouncer | Enemies for floors 2 to 5 |
| Bosses | Pitboss Jenkins | The other four |
| Floors | The Slots; deeper floors reuse it at higher difficulty | A look for each floor (section 18.1); all of them share one for now |
| Rooms | Normal, Elite, Treasure, Shop, Danger, Boss | Sanctuary, rare events |
| Wagers | 8, covering pre-room, Danger Room and mid-combat | More variety |
| Relics | 7 | 5 to 10 is the MVP target |
| Meta | 3 capped upgrades, high scores, seeds, continue | Character unlocks |
| Combat | Revolver, Derringer, dash | Melee, mana, status effects, weapon variants |
| Story | House lines on game over, cash-out, shop and wagers; Jenkins speaks | Character lore, relic flavour, endings |

---

# 1. Product Definition

**Grave Bets!** is a real-time top-down action roguelite in which the player clears hostile rooms, navigates a long branching floor map, fights bullet-hell-style enemies and bosses, builds a character-specific loadout, and repeatedly accepts or declines wagers that can multiply rewards, improve stats, alter encounters, or damage the run.

The intended emotional rhythm is:

**read → commit → fight → win → gain confidence → wager bigger → suffer or profit → adapt → continue or cash out**

The game succeeds when the player thinks:

> “I knew that was risky, but the payout was worth trying.”

It fails when the player thinks:

> “The game randomly screwed me and there was nothing I could have done.”

---

# 2. Design Pillars

## 2.1 Deliberate Real-Time Combat

Movement is continuous and free-form, but should not feel floaty or consequence-free.

Every movement decision should matter because:
- enemy bullets occupy space;
- attacks are telegraphed;
- dash timing matters;
- ammo, mana, reloads, health, and room geometry create pressure;
- greedy positioning should be punishable.

The goal is not maximum movement speed. The goal is **readable pressure**.

## 2.2 Gambling Is Voluntary Pressure

The game may offer unfair-looking rewards, but the player should usually choose whether to accept them.

Wagers can occur:
- before a room;
- as an entry requirement for optional Danger Rooms;
- during combat after a clear gameplay trigger;
- through character-specific gambling mechanics;
- through relics, shops, healing, loot, and cash-out decisions.

The story backs this up: the House never lies about the odds, because it doesn't need to.

Forced wagers should be rare and reserved for bosses, curses, or explicitly signposted special content.

## 2.3 Hard, Not Unreadable

Grave Bets should be difficult.

Difficulty should come from:
- fast pattern recognition;
- positioning;
- resource pressure;
- escalating room complexity;
- boss mechanics;
- voluntarily accepted risk.

Enemy attacks should generally telegraph through animation, sound, shape, danger line, cone, circle, projectile tell, or some combination.

Late-game enemies may shorten telegraphs or layer patterns, but should not routinely deal unavoidable damage.

## 2.4 Character Identity Comes From Combat + Gambling

Each character has:
- a distinct health pool;
- a primary weapon family;
- one compatible secondary-weapon pool;
- a unique active ability;
- a unique gambling mechanic/passive;
- a thematic relationship to casino mechanics.

The five existing prototype identities remain part of the game:
- Luciano — roulette
- Val — cards
- Buster — slots
- Silas — dice
- Roxanne — blackjack

Their exact implementations may be redesigned.

## 2.5 Every Run Has an Exit Temptation

The player should eventually face a meaningful choice:

**Cash out now and secure value, or continue deeper for a larger multiplier and greater danger.**

A successful run is not necessarily a run taken to the final boss.

---

# 3. Platform and Controls

## 3.1 MVP Platform

- PC desktop, built in Godot. A web export may follow.
- Keyboard + mouse only for MVP.
- No mobile release target.
- Controller support is post-MVP, but input architecture should not make it difficult to add later.

## 3.2 Baseline Controls

Suggested defaults:

| Action | Input |
|---|---|
| Move | WASD |
| Aim | Mouse cursor |
| Primary attack | Left Mouse |
| Secondary attack | Right Mouse or dedicated secondary key |
| Dash | Space |
| Character active / contextual interaction | E |
| Wager inspect/accept prompt | F, or context-sensitive prompt |
| Reload | R |
| Map | Tab |
| Pause | Escape |

Exact bindings should remain configurable.

## 3.3 Facing

The player character faces the mouse cursor regardless of movement direction.

Moving backward while aiming forward is valid.

---

# 4. Combat

## 4.1 Combat Format

Combat is:
- real-time;
- top-down;
- room-based;
- projectile-heavy;
- increasingly bullet-hell-like;
- based on readable telegraphs.

Normal combat rooms lock when combat starts and reopen when the room is cleared.

## 4.2 Movement Feel

Movement should be:
- responsive but deliberate;
- not grid-based;
- not slippery;
- easy to stop precisely;
- compatible with dense projectile patterns.

The player should be able to make small positioning corrections without feeling that the character has excessive momentum.

## 4.3 Dash

Dash is a universal baseline defensive action.

Baseline properties:
- short displacement;
- brief invulnerability window;
- recovery/cooldown;
- clear animation and sound.

Character passives, relics, upgrades, or weapons may modify:
- dash length;
- i-frame duration;
- cooldown;
- number of charges;
- attack interaction;
- projectile interaction;
- wager interaction.

## 4.4 Melee Combat

Melee characters use real attack chains.

The architecture should support:
- primary attack;
- chained attack;
- finisher;
- dash attack;
- attack → dash → follow-up;
- dash → attack;
- future alternate branches.

MVP characters do not need complex fighting-game combo trees, but the combat state machine must not assume that dash always destroys combo state.

## 4.5 Ranged Physical Combat

Physical ranged weapons use:
- magazine size;
- current magazine ammo;
- reserve ammo;
- reload duration;
- projectile behavior;
- weapon variants.

Reserve ammo is finite unless a specific weapon explicitly says otherwise.

Ammo sources:
- enemy drops;
- room rewards;
- shops;
- relic effects;
- character mechanics.

## 4.6 Magic Combat

Magic weapons do not use physical ammunition.

Magic uses **combat-generated mana**.

Mana should primarily be generated through active participation such as:
- dealing damage;
- killing enemies;
- successful perfect dodge mechanics if implemented;
- successful character-specific gambling events;
- relic effects.

Passive out-of-combat mana regeneration should not be the main loop.

A mage should not be encouraged to run in circles waiting for mana.

## 4.7 Secondary Weapons

Each character can use compatible secondary weapons.

Secondary pools are class/fighting-style restricted.

Examples of compatibility tags:
- MELEE
- PHYSICAL_RANGED
- MAGIC_RANGED
- HEAVY
- AGILE
- OCCULT

Some physical secondary weapons may have effectively infinite reserve ammo while still requiring magazine reloads.

Magic secondaries may instead use mana or another character-compatible combat resource.

## 4.8 Weapon Variants

Characters do not abandon their identity by picking up unrelated primary weapon classes.

Instead, each character finds variants of their weapon family.

A variant may alter:
- damage;
- attack rate;
- magazine size;
- reload;
- projectile count;
- spread;
- pierce;
- status;
- combo behavior;
- mana generation;
- wager interaction;
- dash interaction.

---

# 5. Health and Survival

Each character has a different base health pool.

Health is not required to use a heart-container presentation. A readable numeric or segmented presentation is acceptable as long as the player can quickly understand danger.

Healing sources may include:
- enemy/room drops;
- shops;
- sanctuary/healing rooms;
- character abilities;
- relics;
- wagers;
- cash-out or floor transition benefits where appropriate.

Healing itself may become a wager.

Example:

**Guaranteed:** Heal 20 HP
**Wager:** 60% chance to heal 50 HP, 40% chance to heal 0 and gain a Curse

Exact numbers are balance data, not hard-coded design law.

---

# 6. Dungeon and Map Structure

## 6.1 Preserve the Existing Long Branching Map Concept

The game should retain and polish the current long branching map model rather than replace it with a short node chain.

Floor maps may contain:
- Normal rooms;
- Elite rooms;
- Treasure rooms;
- Shops;
- Danger Rooms;
- Healing/Sanctuary rooms;
- rare events;
- Boss;
- Elevator/floor transition.

### Floors

| Floor | Name | Theme | How it rots | Boss |
|---|---|---|---|---|
| 1 | The Slots | Industrial | Worn out | Pitboss Jenkins |
| 2 | The Parlour | Neon | Faded glamour | The Card-Shark Sisters |
| 3 | The Vaults | Polished gold | Greed | The Centurion |
| 4 | The VIP Suite | Decaying green | Actual rot | Madam Aurelia |
| 5 | The Penthouse | Stark white | Too clean | Midas Vance |

The look of each floor is in section 18.1. Boss mechanics are in section 14.8.

Rooms and lighting change per floor first. Each floor should later get its own enemies as well; until then they all share the first floor's. The old prototype's drones, turrets and robots don't fit the story and are not coming back.

After floor 5 the run loops back to The Slots, harder and visibly more decayed each time, until the real ending exists (STORY.md, section 6).

New enemies, bosses and finished content for floors 2 to 5 are post-MVP.

### Treasure rooms

The chest offers one relic, free. The player may take it or bet it, double or nothing, with the final odds shown; losing also costs half the streak. This replaced paid re-spins, which punished the player without giving them a decision.

## 6.2 Room Locking

Combat rooms lock on engagement.

Doors reopen when:
- all required enemies are defeated;
- the room-specific objective is completed;
- or a special wager explicitly changes the clear condition.

## 6.3 Danger Rooms

Danger Rooms are optional branches.

They:
- require accepting a wager/challenge before entry;
- offer clearly stronger-than-normal rewards;
- are never required for ordinary progression;
- must preview their wager terms before commitment.

Once accepted, the wager may not be canceled unless the wager definition explicitly allows it.

---

# 7. Wager System

The wager system is the central identity of the game.

A wager must be represented as structured game data, not one-off UI logic.

Every wager should communicate:

- **STAKE** — what is risked
- **CONDITION / ODDS** — what determines success
- **PAYOUT** — what is gained
- **FAILURE** — what happens on loss
- **TIME LIMIT** — if applicable
- **MODIFIERS** — luck, relics, character effects, room effects

## 7.1 Wager Categories

### A. Pre-Room Wagers

Offered before combat begins.

Examples:
- clear without taking damage;
- clear under a time limit;
- kill a marked enemy first;
- do not dash;
- use only the secondary weapon;
- finish above a health threshold.

### B. Danger Room Entry Wagers

Mandatory to enter the optional room.

Example:

**Stake:** 40 Chips
**Condition:** Clear the room without using a heal
**Win:** 120 Chips + rare relic chance
**Lose:** Lose stake + Curse

### C. Triggered Mid-Combat Wagers

These are **not random popups**.

They are created by observable gameplay triggers.

Possible triggers:
- elite enemy spawns;
- enemy enters second phase;
- player reaches a streak threshold;
- marked enemy appears;
- player falls below a health threshold;
- boss exposes a special vulnerability;
- character passive creates an offer;
- room event explicitly schedules an offer.

The game should surface a prompt such as:

**WAGER AVAILABLE — press F**

The player chooses whether to inspect it.

## 7.2 Wager Pause Behavior

When the player opens a wager:
- combat pauses;
- the wager panel appears;
- a decision timer may count down;
- accepting or declining returns to combat;
- if time expires, the offer is treated as declined unless the wager says otherwise.

Do not force a full-screen wager popup in the middle of combat without player input except for special scripted encounters.

## 7.3 Declining

Most wagers can be declined with no direct punishment.

Declining may mean:
- losing access to a Danger Room;
- missing a multiplier;
- missing a special reward.

Declining does not normally count as a failed wager.

## 7.4 Stake Severity

Higher stakes should produce both:
- larger upside;
- more severe downside.

The system should support stake tiers such as:

- Low
- Medium
- High Roller
- All In

These are content concepts, not fixed numerical formulas.

## 7.5 Failure

Failure consequences may include:
- losing the stake;
- losing streak;
- streak reduction;
- damage;
- Curse;
- temporary debuff;
- enemy buff;
- lower reward;
- loss of a relic;
- worse next-room modifier.

Failure should be explicitly previewed.

---

# 8. Streak System

A streak represents sustained successful gambling momentum.

A streak can:
- increase payout multipliers;
- improve temporary combat stats;
- improve Luck;
- unlock special wager offers;
- unlock jackpot events;
- affect character passives;
- alter shop or room offers.

The exact penalty for losing depends on stake severity.

Example design direction:

| Stake | Failure Effect |
|---|---|
| Low | small streak loss |
| Medium | meaningful streak reduction |
| High Roller | streak heavily reduced or reset |
| All In | reset plus explicit severe penalty |

**Today:** Low costs 1, Medium halves the streak, High Roller and All In wipe it. A streak of 3 pays 1.25x and a streak of 5 pays 1.5x. The curve is `streak_after_loss()` in `godot/run_state.gd`, and it is the main dial for how greedy players get.

Do not make this table a hard-coded global rule. Wager data should be able to override it.

Streak rewards may include temporary and run-long stat gains.

Permanent account progression should not be granted merely for maintaining a streak; it should flow through run settlement/meta systems.

---

# 9. Luck

Luck is a visible, readable stat on a **0–100 scale**.

Luck does not mean “percentage chance to win.”

Instead, systems use Luck as an input to final odds.

The wager UI should expose the final result clearly.

Example:

- Base odds: 55%
- Luck contribution: +6%
- Relic contribution: +4%
- Curse penalty: -3%
- **Final odds: 62%**

Luck may influence:
- explicit wager odds;
- loot quality;
- rare room weighting;
- jackpot events;
- selected character mechanics.

Each Curse costs 5 Luck.

Luck must not remove player agency or make every risky option mathematically automatic.

---

# 10. Currency and Economy

## 10.1 Chips

**Chips** are the run-only economy.

Chips replace the need for a separate Gold currency.

Used for:
- shops;
- ammo;
- healing;
- relics;
- rerolls;
- wagers;
- events;
- some character/relic mechanics.

Chips are lost/reset when the run ends except for any explicit cash-out conversion.

## 10.2 Soul Chips

**Soul Chips** are persistent meta currency.

Used in the Executive Lounge for:
- character unlocks;
- weapon-family unlocks/variants;
- relic pools;
- wager types;
- room/event pools;
- small capped stat upgrades;
- starting options;
- future difficulty or challenge systems.

## 10.3 Economy Principle

No Chip should have an obviously correct use.

The player should regularly face:

- buy ammo;
- buy healing;
- buy relic;
- reroll;
- save for a wager;
- risk current Chips;
- keep enough to survive a shop;
- cash out.

---

# 11. Cash-Out System

Cashing out is a central run-level gamble.

At valid cash-out points, the player may:
- leave the run;
- bank a favorable portion of earned value;
- record the run score;
- convert the settlement into Soul Chips;
- preserve meta unlock progress.

Continuing may increase:
- floor multiplier;
- score multiplier;
- Soul Chip conversion;
- rarity;
- wager payout;
- enemy difficulty.

Death still records score and can award a smaller consolation settlement, but should be materially worse than a successful voluntary cash-out.

Example structure:

**Cash out now:** safe conversion
**Continue:** higher potential multiplier, no guarantee

Exact conversion values are balance data.

**Today:** a cash-out cage appears every 5 map rows and after the boss. Cashing out turns 10% of your Chips into Soul Chips, and each cage passed adds 25% to that. Dying pays a quarter of the base rate, with no cage bonus.

---

# 12. Score System

Runs produce a score even if no online leaderboard exists.

Track at minimum:
- enemies killed;
- rooms cleared;
- elites defeated;
- bosses defeated;
- Chips earned;
- Chips lost;
- wagers accepted;
- wagers won;
- wagers lost;
- largest wager;
- longest streak;
- damage taken;
- floor reached;
- cash-out depth/multiplier;
- final score.

MVP target:
- local high scores;
- run summary;
- no online service requirement.

---

# 13. Card Suit System

The old cyclic suit weakness chart is removed.

Suits are no longer elemental counters.

The long-term design combines:
1. actual damage types;
2. suit-based build identities;
3. future poker-hand/set synergies.

## 13.1 Damage Types

Damage type answers:

> What kind of damage is this?

Initial supported vocabulary may include:
- Physical
- Magic
- Curse
- Fire
- Bleed
- Shock

Not all must be fully represented in MVP content.

## 13.2 Suit Identity

Suit answers:

> What kind of build or effect family does this belong to?

### Hearts — Life / Sacrifice
- healing;
- max HP;
- life steal;
- health sacrifice;
- survival wagers;
- comeback mechanics.

### Diamonds — Wealth / Greed
- Chips;
- payouts;
- shops;
- loot;
- rerolls;
- high-stake economy effects.

### Clubs — Force / Aggression
- physical combat;
- melee;
- ammo;
- combo effects;
- attack speed;
- direct aggression.

### Spades — Death / Occult
- critical effects;
- curses;
- magic;
- execution;
- debuffs;
- dangerous power.

Relics, wagers, abilities, and room effects may have more than one suit tag.

Examples:

**Blood Dividend — Hearts + Diamonds**
Sacrifice HP to multiply the next successful wager payout.

**Dead Man's Hand — Hearts + Spades**
Gain Luck and critical chance while at low health, but increase wager failure severity.

## 13.3 Future Poker-Hand Layer

Post-MVP, ranks and suit combinations may create:
- pair;
- two pair;
- three of a kind;
- straight;
- flush;
- full house;
- four of a kind;
- straight flush.

This is explicitly **not MVP scope**.

The MVP should only establish the data/tag architecture so this can be added later.

---

# 14. Characters

The five prototype characters remain.

The MVP only needs one fully polished playable character.

## 14.1 Shared Character Contract

Each character definition must include:
- ID;
- display name;
- base HP;
- base movement;
- base Luck;
- primary weapon family;
- compatible secondary tags;
- dash baseline/modifier;
- active ability;
- gambling passive/mechanic;
- starting Chips/ammo/mana if applicable;
- unlock condition;
- visual asset references.

Each character's history, debt and motive is in [STORY.md](STORY.md). Only Luciano is built. The other four are starting points, to be redesigned in play as long as the casino identity survives.

## 14.2 Luciano: Roulette (built)

- **Role:** physical ranged, ammo pressure.
- **Weapon:** a six-shot revolver loaded at random. Red hits harder, black pierces, green is a jackpot that also pays Chips. The next chambers are always visible.
- **Secondary:** a weak two-shot Derringer that never runs out, so the player is never stuck.
- **Active, Russian Roulette:** five rounds at double damage and one that shoots you. Reload to walk away and forfeit the rest.

## 14.3 Val: Cards

- **Role:** ranged, precise, controls space. The best next character, since she can reuse the shooting that already works.
- **Weapon:** thrown cards that pierce several enemies.
- **Passive, Counting Cards:** every fifth card is a Joker with a stronger, wilder effect.
- **Active, Ante Up:** drags enemies together and traps them in a ring of cards.

## 14.4 Buster: Slots

- **Role:** close-range bruiser, high volatility. Needs melee combat.
- **Weapon:** a slot-machine gauntlet. Hits spin the reels: cherries, diamonds, sevens or a bust that hurts him.
- **Passive, Comped Meals:** some results become temporary shielding; a bust clears his debuffs.
- **Active, Max Bet:** a few seconds of faster attacks and better reels.

## 14.5 Silas: Dice

- **Role:** heavy, slow, high variance. Needs melee combat.
- **Weapon:** a chain flail with two iron dice.
- **Passive, Gambler's Fallacy:** low rolls stack damage onto the next good hit.
- **Active, Loaded Dice:** forces snake eyes. It hurts him and sends him charging.

## 14.6 Roxanne: Blackjack

- **Role:** defensive, controlled greed. Needs melee combat.
- **Weapon:** a greatshield that counts from 1 to 21 as it absorbs hits.
- **Passive, Insurance Policy:** her last-chance save. The old version protected allies, which a solo game doesn't have, so it needs a new design.
- **Active, Double Down:** doubles what the shield absorbs. Exactly 21 releases a stunning blast; going over busts and leaves her exposed.

## 14.7 Unlocks

Starting prices, in Soul Chips: Val 50, Buster 100, Silas 150, Roxanne 250. Not built, and to be rebalanced against real payouts.

## 14.8 Bosses

Every boss has at least two phases, clear warnings, and one mechanic that is its whole identity.

| Boss | Identity | Status |
|---|---|---|
| Pitboss Jenkins | Bullet patterns and slams. Overtime at half health, when he offers a wager | Built |
| The Card-Shark Sisters | One life, two bodies: blade and gun, swapping roles after a warning | Planned |
| The Centurion | Moving walls that split the room, and a slow charged beam | Planned |
| Madam Aurelia | Identical copies; the real one flinches when hurt | Planned |
| Midas Vance | Three phases: a count you must not take past 21, red and black floor tiles, then everything at once | Planned |

Beating Midas leads to the final choice in STORY.md: burn the ledger, or take the chair and start New Game+.

---

# 15. Relics

The existing relic set may be redesigned.

Relics should prefer behavior changes over flat stat increases.

Good relic:
> After winning three wagers, the next failed wager refunds half its stake.

Less interesting default:
> +10% damage.

Flat stats are allowed when they support a larger identity, but should not dominate the relic pool.

Relics should be data-driven and may include:
- suit tags;
- rarity;
- triggers;
- conditions;
- modifiers;
- stack behavior;
- save-safe state;
- description generated from authoritative values where practical.

Before expanding the relic pool, old relic behavior should not be treated as canon.

---

# 16. Meta Progression

Permanent progression should combine:
- horizontal unlocks;
- small capped stat progression.

## 16.1 Horizontal Progression

Primary progression:
- characters;
- weapon variants;
- relic pools;
- wager types;
- room types;
- events;
- starting options;
- future challenge modifiers.

## 16.2 Capped Stat Progression

Small account upgrades are allowed.

Examples:
- max HP tier;
- reload speed tier;
- dash recovery tier;
- starting Chips tier.

Rules:
- capped;
- modest;
- must not trivialize early floors;
- not the main progression fantasy.

---

# 17. Executive Lounge

The Executive Lounge remains the meta hub.

Functions may include:
- character selection;
- character unlocks;
- permanent upgrade purchases;
- unlocked-content viewing;
- run history/high scores;
- starting modifiers;
- future challenge selection.

The current unlock flow may be replaced.

All five characters should eventually have explicit normal unlock paths.

MVP only requires the necessary unlock path(s) for included playable content.

---

# 18. Pixel Art Direction

Visual target:
- pixel art;
- dark fantasy casino;
- readable silhouettes;
- murky light, with colour saved for blood, fire and danger;
- grim and rotten rather than cute: sunken eyes, bone, dried blood, bad stitching;
- ugly, but never realistic or lingering gore.

Rules that keep it playable:
- attack warnings are the easiest thing on screen to see, on every floor, and carry a dark outline so they hold up against any floor colour;
- bullets carry a dark outline too, so pale ones don't vanish on a pale floor;
- characters and enemies stand out from the floor, however dark the room is;
- low-health and hit effects pulse slowly and never strobe.

The mood shaders and the sprite layout are described in [`godot/README.md`](../../godot/README.md).

Visual motifs:
- graves;
- candles;
- bone piles;
- haunted gaming tables;
- cards;
- dice;
- chips;
- tarnished gold trim;
- blood;
- occult signs;
- ghostly dealers;
- cursed machines.

## 18.1 Floor Themes

**Every floor is rotten, and each one rots differently.** The grim mood is shared. The colours, materials, light and fog are not.

| Floor | What you see | Light and fog | Base | Border | Accent |
|---|---|---|---|---|---|
| 1. The Slots | Dark iron plates, rivets, pipes, dead slot machines, oil stains | Sickly violet bulbs that flicker | `#1a1a2e` | `#8b5cf6` | `#7c3aed` |
| 2. The Parlour | Stained velvet, card tables, broken signs | A dark, smoky room with buzzing pink tubes | `#0a0a2e` | `#ff1493` | `#a855f7` |
| 3. The Vaults | Black stone, brass bars, stacked coins, bones among the gold | Low amber glints, almost no fog | `#0d0d00` | `#ffd700` | `#b8860b` |
| 4. The VIP Suite | Mouldy wallpaper, dead plants, covered mirrors, masks | Murky green, the thickest fog | `#0a1208` | `#4a6741` | `#5c4033` |
| 5. The Penthouse | Bare white marble, gold statues that used to be people | Cold and bright, no fog and no grime | `#f0f0f0` | `#00ffff` | `#00bfff` |

The colours are the starting palette, to be adjusted by eye in the game.

Rules for each floor:
- **The Slots:** the iron stays dark. Purple belongs to the lights, not to everything.
- **The Parlour:** neon stays on the walls, never on the floor, because its pink is too close to the red of an attack warning.
- **The Vaults:** decorative gold must not look like a coin you can pick up.
- **The VIP Suite:** fog never hides an enemy, a bullet or a warning.
- **The Penthouse:** white walls over a cool mid-grey floor, so pale bullets and effects stay visible. After four filthy floors, the spotless one should feel the most wrong.

## 18.2 Sprite Pipeline

The renderer must support replaceable sprite sheets.

Required animation categories should be data-driven where practical:
- idle;
- move;
- attack;
- combo;
- dash;
- hurt;
- death;
- reload;
- cast;
- active ability.

Bosses may use larger sheets.

Exact sprite/tile resolution should be chosen during art-pipeline implementation and kept consistent.

---

# 19. Audio Direction

High-priority audio cues:
- attack windups;
- enemy telegraphs;
- dash;
- hit confirmation;
- reload;
- empty magazine;
- mana gain;
- Chip payout;
- wager offer;
- wager accepted;
- wager won;
- wager lost;
- streak milestone;
- jackpot;
- boss phase.

Audio must help communicate danger, not merely decorate it.

---

# 20. MVP Content

MVP is a polished proof of the new design, not a requirement to preserve every currently implemented system.

Required:

### Character
- 1 fully polished playable character;
- recommended: Luciano;
- unique health pool;
- primary weapon family;
- compatible secondary;
- dash;
- active ability;
- gambling passive.

### Combat
- deliberate WASD movement;
- mouse facing/aim;
- melee/ranged architecture;
- ammo/reload or mana as appropriate;
- dash + i-frames;
- dash-compatible combo framework;
- bullet-hell enemy patterns;
- telegraphs.

### Enemies
- 3–5 normal enemy types;
- 1 boss.

### Dungeon
- 1 polished biome/floor content set;
- existing long branching-map concept;
- Normal;
- Elite;
- Treasure;
- Shop;
- Danger Room;
- Boss.

### Gambling
- Chips;
- visible Luck;
- room wagers;
- triggered mid-combat wagers;
- character gambling mechanic;
- streak;
- cash-out decision.

### Progression
- 5–10 redesigned relics;
- shop;
- ammo/healing purchases;
- Soul Chip settlement;
- Executive Lounge basics;
- local high score.

### Technical
- deterministic seeded gameplay RNG;
- versioned save system;
- automated tests;
- manual playtesting;
- real pixel-sprite pipeline.

---

# 21. Explicitly Not MVP

- mobile;
- controller implementation;
- online leaderboards;
- multiplayer;
- all five characters fully polished;
- all five floors polished;
- poker-hand build-combination system;
- large narrative system;
- huge relic pool;
- extensive meta tree;
- large weapon roster;
- complex deckbuilding;
- procedural story generation.

Existing prototype content outside MVP may remain functional if it does not block the refactor, but it does not define MVP acceptance.

---

## 21.1 Parked ideas

Kept from the old design because they fit. None is planned.

- **Fountain of Misfortune:** a run of bad luck builds up a hidden counter you can trade for Luck.
- **Slot Machine Shakedown:** give up 15% of max HP to smash a machine for a sure Luck gain.
- **Line of Credit:** buy with Chips you don't have; while in debt you take more damage. A strong fit for the story.
- **The toll:** pay the pitboss to skip the boss, or fight.
- **Back Alley:** short text events.

---

# 22. MVP Success Criteria

The MVP is ready for expansion when:

1. Combat feels deliberate and readable.
2. The player can clearly identify why they were hit.
3. Room wagers change how the player approaches combat.
4. Danger Rooms feel tempting rather than mandatory.
5. Triggered mid-combat wagers are exciting without constantly interrupting play.
6. The player regularly has competing uses for Chips.
7. Streak creates greed.
8. Cash-out creates a genuine continue/leave decision.
9. The playable character feels mechanically tied to a casino concept.
10. Seeded runs can be reproduced for debugging.
11. Save/resume is reliable.
12. The player wants to take a bad-looking bet because the upside is exciting.

If these are not true, add polish and iteration before adding more content.
