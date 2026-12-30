# GRAVE BETS!
## Story and Tone

**Status:** Source of truth for lore, names and tone. Rules live in [GRAVE_BETS_GAME_DESIGN.md](GRAVE_BETS_GAME_DESIGN.md); if the two disagree about a mechanic, that one wins.

In the game so far: the House's lines on game over, cash-out, the shop, wagers and the Lounge, and Jenkins's three lines. The text lives in `LINES` and `ENEMIES` in `godot/data.gd`. Everything else here is still to come.

---

# 1. The Premise

**The House is where you go when you die owing.**

It looks like a casino because that is what gamblers walk into willingly. Everyone at the tables died in debt, and the House bought what they owed. Win enough, they say, and you can leave. Lose, and you work the floor until the debt is paid.

It is never paid.

## The House's three rules

1. **Every debt is real.** Money, blood, a promise: if you owed it, it is in the ledger.
2. **The House never lies about the odds.** It doesn't need to. You will take the bet anyway.
3. **Someone must sit in the chair.** The House needs an owner. It has never cared who.

Rule 2 is also a design rule: every wager shows its stake, condition, payout and failure before you accept. If the game ever hides the odds, the story breaks too.

---

# 2. What the Mechanics Mean

| In the game | In the story |
|---|---|
| Chips | House money. Worthless outside, which is why you can't take them with you. |
| Soul Chips | Pieces of people who lost. You spend them anyway. |
| Accepting a wager | Signing your name. |
| Streak | The House is paying attention to you. |
| Luck | How much the House wants you to stay in your seat. |
| Curse | A note beside your name in the ledger. |
| Cash-out cage | The clerk buys you a little more time. Never freedom. |
| Dying | You wake up in the Lounge. Your name is still in the book. |
| Going deeper | Up, not down. The owner's chair is at the top. |
| The Executive Lounge | The waiting room. The drinks are free and nobody finishes one. |

---

# 3. Tone

**Bleak, with a dry sense of humour.** The House is polite. The staff are tired. Terrible things are said in the voice of someone reading out the specials.

- The joke comes from manners, paperwork and shift patterns, never from the suffering itself.
- Characters are damaged, not wacky. Nobody winks at the player.
- Violence is ugly and quick. Rot, bone, dried blood and bad stitching; not lingering gore.
- Allow a little tenderness. It is the only thing the House can't price.

| Yes | No |
|---|---|
| "Mind the step. The last gentleman didn't." | "Ooh, spooky! Let's roll some bones!" |
| "You're bleeding on the felt. That's extra." | "Prepare to DIE, gambler!" |
| "Sixty years. I get a break at the end." | A paragraph explaining who Jenkins is. |

---

# 4. The Players

Each of them owes something different, and each weapon is what killed them or what they did. Their debts are what make them play, so each gets a different reason to cash out or keep going.

## "Lucky" Luciano Cross, the Gunslinger (roulette)

**Owes:** a brother.

Luciano never gambled. He rigged. Wheels, decks, one mayoral election. When the House offered him a table he couldn't fix, he staked the only thing he had that wasn't stolen: the life of his younger brother, Nico. He was certain he had seen the trick. There was no trick.

He put the revolver to his own head that night. He is still not sure whether that was grief or an attempt to cheat.

- **The gun:** six chambers, cut from the roulette wheel he lost on. He can see what is loaded. He can't choose it.
- **Russian Roulette:** the only bet he has never rigged.
- **Wants:** to win Nico back.
- **What he doesn't know:** Nico isn't a prize. He signed the ledger willingly, to pay off Luciano's debt. Luciano was free. He walked back in.

## Lady Valerie "Val" Fontaine, the Tactician (cards)

**Owes:** four names.

Val ran the best card-counting crew on the coast: five people, one bank, no secrets. When the House caught them it made her a fair offer. Four names, and she could go. She gave them before the ice in her glass had melted.

She lived to eighty-one. She died rich, in clean sheets, and woke up at a table with four empty chairs.

- **The cards:** edges honed on wire. She throws them the way she dealt: without looking at who gets hurt.
- **The Joker:** every fifth card. Four names, and then her own.
- **Wants:** to buy the four of them out, and for none of them to find out who is paying.
- **What she doesn't know:** they have always known. Two of them are waiting on the second floor.

## "Buster" Malone, the Brawler (slots)

**Owes:** eleven people he never met.

Buster was paid to go down in the seventh. He took the money, and then, in the seventh, he heard the crowd and couldn't do it. It was the best round of his life.

The men who had bet on him to fall burned his gym that night. There were eleven people inside. He was at the bar, celebrating.

- **Jackpot:** he put his fist through a slot machine and it closed on him. It pays out when he hits things. He has stopped trying to take it off.
- **Three sevens:** round seven. It is the best result on the reel, and he hates it.
- **Wants:** to be hit until it feels fair.
- **What he doesn't know:** the gym's debt was settled long ago. Nobody is punishing him. He could have left.

## Silas "The Sinker" Vance, the Berserker (dice)

**Owes:** nothing. He was the stake.

Silas is Midas Vance's son. When Midas sat down to play for the House, he ran out of money before he ran out of nerve, and he put his son on the table. Silas was told it was a boat trip. They chained him to a pair of iron dice and rolled him over the side.

They came up snake eyes. He watched them all the way down.

- **The flail:** the same chain, the same dice.
- **Low rolls make him stronger:** the worst roll there is has already happened to him.
- **Wants:** his father, within arm's reach.
- **What he doesn't know:** who dealt the hand.

## Madam Roxanne "The Dealer" Vance, the Tank (blackjack)

**Owes:** one honest deal.

Roxanne is Midas's wife and Silas's mother, and she was the dealer at that table. She saw the cards before anyone. She could have dealt her husband a losing hand. She thought the stake was the family business, so she dealt him twenty-one.

Nobody told her what was in the pot until it had been collected.

- **The shield:** the tabletop from that night, with the count still running along its edge.
- **Twenty-one:** the number she builds towards, and the number she can't forgive.
- **Wants:** to stand in front of Silas this time.
- **What she hasn't said:** Silas doesn't know it was her hand that dealt it. She will tell him. Not today.

---

# 5. The House

| Floor | Name | Boss | What it is |
|---|---|---|---|
| 1 | The Slots | Pitboss Jenkins | Where the small debts go. Loud, cheap, full. **(In the game)** |
| 2 | The Parlour | The Card-Shark Sisters | Velvet, smoke, and people who were somebody. |
| 3 | The Vaults | The Centurion | What the House is owed, stacked to the ceiling. Not all of it is money. |
| 4 | The VIP Suite | Madam Aurelia | For guests who can afford to forget why they came. |
| 5 | The Penthouse | Midas Vance | White, silent and very clean. |

Every floor is rotten, and each one rots differently. Colours and materials are in section 18.1 of the design spec.

- **The Slots** are worn out. Iron, oil and purple bulbs that should have been changed years ago. Nobody has the shift for it.
- **The Parlour** is faded glamour. The velvet is stained and half the sign is dead, but the half that works is still pink.
- **The Vaults** are greed. Everything is polished. The bones are filed with the gold, because both were owed.
- **The VIP Suite** is actual rot. There is mould under the wallpaper, and the mirrors are covered at Madam Aurelia's request.
- **The Penthouse** is too clean. The gold statues used to be people. Midas has them dusted.

## Staff on the first floor

- **Card Bats:** hands that were folded too early.
- **Ghost Dealers:** cheats, sentenced to deal fairly forever.
- **Dice Spiders:** a loaded die, still trying to land the way it was told.
- **Bouncers:** men who hurt people for money, now doing it for nothing.

## Pitboss Jenkins

He skimmed from the till to pay for his daughter's medicine. The House didn't fire him. It let him work it off: one shift, ending when the last customer goes home.

That was sixty years ago. He pulls the lever because it is also the time clock. At half health he goes into overtime.

He isn't angry with you. He would just like to close up.

## The Card-Shark Sisters

Two of the four names Val gave. They share one life between them now, so they take turns: one holds the blade while the other holds the gun. If Val is the one who walks in, they already have a seat ready.

## The Centurion

A guard who locked the doors during a fire, because nobody had paid yet. The House admired that. He is the vault door now: brass, bone, and the keys fused into his hand. The walls move when he breathes.

## Madam Aurelia

Every guest in the VIP Suite has a candle, for the years they have left. She burned through hers in a week. Then she started on everyone else's.

She doesn't keep them, the way the Centurion would. She uses them up and wants another. The wax never comes off, so she is mostly other people now. When she is hurt, one flame flinches. That one is hers, and there isn't much of it left.

## Midas Vance, the Grand Dealer

He wanted to own the place that always wins, so he staked his wife's trust and his son's life on a single hand, and won. Nobody had told him rule three.

He can't leave the chair. Everything he touches turns to gold, and gold doesn't answer when you speak to it. He keeps the Penthouse spotless in case they visit.

---

# 6. The Ending

When Midas falls, the chair is empty and the ledger is open on the desk. The player gets one last wager, with both outcomes shown honestly.

**Burn the ledger.** Every debt is void. Everyone goes, including you, and there is nothing on the other side of the door that anyone can promise. The House stands empty. *(Standard victory.)*

**Take the chair.** You could free the one person you came for. You just have to stay. The lights come up, the doors open, and someone new sits down at the first table. *(New Game+: harder enemies, better payouts, your House.)*

Each character gets their own short version of both. This replaces the old "Chrono-Matrix" ending: same choice, no science fiction.

---

# 7. How It Gets Told

No cutscenes and no lore dumps. The large narrative system stays out of the MVP (see section 21 of the design spec). In order of value for effort:

1. **Words already on screen.** Game over, cash-out, shop and wager text, written in the House's voice.
2. **One-liners.** Bosses say one line on arrival, one at half health, one on death.
3. **Descriptions.** A single line of story under each relic and character.
4. **The Lounge.** One new line after each run, depending on how it ended.
5. **Character endings.** Two short screens each, when the final boss exists.

## Sample lines

| Where | Line |
|---|---|
| Game over | "The House thanks you for your continued custom." |
| Cash out | "Smart. They all come back, but smart." |
| Refusing a wager | "Of course. It'll be here." |
| Losing All In | "Such a lovely streak, too." |
| Shopkeeper | "No refunds. No returns. That goes for you as well." |
| Jenkins, arriving | "We're closing. We're always closing." |
| Jenkins, half health | "That's overtime, then." |
| Jenkins, dying | "Is it... five already?" |
| Luciano, out of ammo | "Story of my life." |

---

# 8. Still Open

- Do the characters ever meet, or does each run belong to one of them alone?
- What happens to Nico if Luciano takes the chair?
- Who are the other two names on Val's list, and where are they?
