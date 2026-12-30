class_name Data
## All tunable content. Rooms, HUD and Luciano use art/house (tools/export_house.py); enemies use a sheet by name
## (art/sprites/<name>.png); relics and shop stock use an icon name (art/icons/<name>.png).

## The approved palette. Everything on screen is snapped to it: see shaders/palette.gdshader.
const INK := Color("0b0a14")
const PAL := {
	"I": [Color("12121f"), Color("1a1a2e"), Color("25253d"), Color("34344f"), Color("4a4a68"), Color("686886"), Color("8f8fa8")],
	"V": [Color("2a1a4a"), Color("4a2a86"), Color("6a35c8"), Color("8b5cf6"), Color("c4a8ff")],
	"B": [Color("3b3230"), Color("6e5f52"), Color("a08e74"), Color("cfc0a0"), Color("f0e6cc")],
	"G": [Color("2e2014"), Color("5c421f"), Color("8f6a2c"), Color("c4963f"), Color("ecc976")],
	"R": [Color("240c14"), Color("4a141d"), Color("7c1f28"), Color("b02c30"), Color("e5483c")],
	"F": [Color("b02c30"), Color("e5483c"), Color("ff8a5c"), Color("ffc46a"), Color("fff3c4")],
	"N": [Color("143026"), Color("2a6b4c"), Color("5cc98a"), Color("b5f2c0")],
	"S": [Color("4a3a44"), Color("7a6468"), Color("a89088"), Color("d0b8a4")],
	"T": [Color("1e3a48"), Color("3a7084"), Color("7fc4cc"), Color("d8f4ee")],
}


static func pal(code: String) -> Color:
	return PAL[code[0]][int(code[1])]


const MAP_COLS := 3  # lanes on the route map
const MAP_ROWS := 7  # stages before the boss
const CAGE_EVERY := 2  # the run can be cashed out after every N stages: four times a floor, boss included

## One ledge of the climb each, deepest last; after the last they loop. Only The Slots has approved rooms, so the others
## reuse them with their ledge's colour (`ramp`: wall panels and carpet), their own rows of furniture and lamp colour.
const FLOORS := [
	{"name": "The Slots", "sin": "Sloth: nobody gets up", "ink": "V4", "ramp": "R", "rows": "slots", "lamp": "F2"},
	{"name": "The Parlour", "sin": "Envy: whose hand is better", "ink": "R4", "ramp": "R", "rows": "table", "lamp": "R4"},
	{"name": "The Vaults", "sin": "Greed: owed, stacked, counted", "ink": "G4", "ramp": "G", "rows": "chips", "lamp": "G4"},
	{"name": "The VIP Suite", "sin": "Gluttony: never enough", "ink": "N3", "ramp": "N", "rows": "candle", "lamp": "N2"},
	{"name": "The Penthouse", "sin": "Pride: he cannot leave the chair", "ink": "B4", "ramp": "B", "rows": "pillar", "lamp": "B4"},
]
const RAMPS := "RGNB"  # order of the wall panel rows in art/house/tiles.png

## Height of the part of a piece you bump into, up from its foot. Anything not here is scenery.
const SOLID := {"slots": 14, "pillar": 12, "table": 16, "wheel": 44, "fountain": 24, "chest": 14, "chips": 8}

## Rooms on a 16 px grid, copied from the approved sketches (docs/sketches/src/scenes.py: stage, choice, boss).
## rooms: rect in cells, kind, and for fights where the pot is offered (`at`), how far each circle is to the side (`dx`)
## and where the chips pile up. put: [piece, x, y] in pixels, top left. rows: five places in a row, [x, y, dead one, flip].
const STAGES := {
	"house": {
		"size": Vector2i(84, 47), "start": Vector2(178, 402), "ambient": 0.66,
		"rooms": {
			"gate": {"rect": Rect2i(3, 20, 12, 9), "kind": "safe"},
			"aisles": {"rect": Rect2i(20, 15, 22, 14), "kind": "fight", "at": Vector2(496, 372), "dx": 67, "pot": Vector2(496, 337), "table": true},
			"event": {"rect": Rect2i(26, 3, 11, 7), "kind": "event"},
			"wheel": {"rect": Rect2i(47, 16, 18, 13), "kind": "fight", "guard": true, "at": Vector2(896, 363), "dx": 92, "pot": Vector2(896, 350)},
			"chest": {"rect": Rect2i(50, 35, 12, 8), "kind": "chest"},
			"back": {"rect": Rect2i(22, 35, 18, 8), "kind": "fight", "at": Vector2(496, 590), "dx": 70, "pot": Vector2(482, 652)},
			"cage": {"rect": Rect2i(70, 19, 11, 8), "kind": "cage"},
		},
		"halls": [Rect2i(15, 23, 5, 3), Rect2i(30, 10, 3, 5), Rect2i(42, 21, 5, 3), Rect2i(30, 29, 3, 6), Rect2i(55, 29, 3, 6), Rect2i(40, 38, 10, 3), Rect2i(65, 22, 5, 3)],
		"carpets": [Rect2i(5, 23, 10, 4), Rect2i(23, 20, 16, 5), Rect2i(28, 5, 7, 4), Rect2i(50, 19, 12, 8), Rect2i(52, 37, 8, 4), Rect2i(25, 38, 12, 4), Rect2i(72, 23, 7, 3)],
		"rows": [[352, 260, 3, 0], [528, 260, 1, 1], [352, 404, 0, 0], [528, 404, 4, 1]],
		"wall": [["gate", 76, 264], ["souls", 336, 207], ["souls", 904, 223], ["cage", 1150, 260]],
		"put": [["pillar", 384, 288], ["pillar", 608, 288], ["pillar", 768, 272], ["pillar", 1008, 272], ["pillar", 768, 400], ["pillar", 1008, 400],
			["pillar", 816, 560], ["pillar", 960, 560], ["fountain", 472, 62], ["wheel", 846, 326], ["table", 400, 616], ["table", 512, 616],
			["candle", 64, 432], ["candle", 208, 326], ["candle2", 1248, 384]],
		"sconces": [Vector2i(21, 15), Vector2i(29, 15), Vector2i(34, 15), Vector2i(41, 15), Vector2i(27, 3), Vector2i(35, 3), Vector2i(48, 16), Vector2i(56, 16),
			Vector2i(64, 16), Vector2i(23, 35), Vector2i(28, 35), Vector2i(38, 35), Vector2i(51, 35), Vector2i(60, 35), Vector2i(17, 23), Vector2i(44, 21), Vector2i(67, 22), Vector2i(45, 38)],
		"lights": [[504, 96, 85, "T2", 1.0], [1216, 320, 120, "", 1.0], [144, 320, 90, "", 1.0], [896, 352, 120, "", 0.7], [896, 624, 70, "", 1.0]],
		"chest": Vector2(879, 608), "exit": Vector2(1208, 318),
	},
	"Shop": {
		"size": Vector2i(30, 17), "start": Vector2(240, 215), "ambient": 0.6,
		"rooms": {"shop": {"rect": Rect2i(1, 3, 28, 13), "kind": "safe"}},
		"halls": [], "carpets": [Rect2i(5, 7, 20, 5)], "rows": [],
		"wall": [["gate", 192, -16], ["cage", 330, 4], ["souls", 40, 17]],
		"put": [["pillar", 130, 60], ["pillar", 330, 60], ["candle", 60, 210], ["candle", 400, 210], ["candle2", 170, 218]],
		"sconces": [Vector2i(2, 3), Vector2i(9, 3), Vector2i(19, 3), Vector2i(28, 3)],
		"lights": [[240, 140, 140, "", 1.0], [390, 60, 100, "", 1.0]], "exit": Vector2(240, 62),
	},
	"Treasure": {
		"size": Vector2i(30, 17), "start": Vector2(240, 215), "ambient": 0.6,
		"rooms": {"vault": {"rect": Rect2i(1, 3, 28, 13), "kind": "chest"}},
		"halls": [], "carpets": [Rect2i(5, 7, 20, 5)], "rows": [[34, 205, 2, 0], [330, 205, 0, 1]],
		"wall": [["gate", 192, -16], ["souls", 40, 17], ["souls", 350, 17]],
		"put": [["pillar", 130, 60], ["pillar", 330, 60], ["candle", 190, 122], ["candle", 274, 122]],
		"sconces": [Vector2i(2, 3), Vector2i(9, 3), Vector2i(19, 3), Vector2i(28, 3)],
		"lights": [[240, 140, 130, "", 1.0]], "chest": Vector2(223, 128), "exit": Vector2(240, 62),
	},
	"Boss": {
		"size": Vector2i(30, 17), "start": Vector2(240, 222), "ambient": 0.6,
		"rooms": {"boss": {"rect": Rect2i(1, 3, 28, 13), "kind": "fight"}},
		"halls": [], "carpets": [Rect2i(8, 5, 14, 10)], "rows": [],
		"wall": [["gate", 192, -16], ["souls", 40, 17], ["souls", 350, 17]],
		"put": [["pillar", 40, 60], ["pillar", 416, 60], ["pillar", 40, 150], ["pillar", 416, 150], ["candle", 84, 64], ["candle", 380, 64]],
		"sconces": [], "lights": [[240, 120, 170, "", 1.0], [120, 195, 70, "", 1.0], [50, 80, 75, "", 1.0], [428, 80, 75, "", 1.0], [50, 170, 75, "", 1.0], [428, 170, 75, "", 1.0]],
		"exit": Vector2(240, 62),
	},
}

## The pot. Every fight you win feeds it; between two fights you take it or let it ride.
## `up` is the share of health you get up with after a fall that costs you the pot.
## A Boss or Danger stage starts with Chips already in it.
const POT := {"ride": 2, "blood_ride": 3, "Boss": 60, "Danger": 40, "up": 0.35}

## Rule on the fight you let it ride on. Both texts have to fit beside the circles: about 20 letters.
const TWISTS := {
	"no_dash": {"name": "No dash", "text": "Your feet are stuck."},
	"half_ammo": {"name": "Half ammo", "text": "Three rounds a load."},
	"dark": {"name": "Lights out", "text": "You see a few steps."},
	"crowd": {"name": "Full house", "text": "One extra wave."},
	"fast": {"name": "Loaded dice", "text": "Faster bullets."},
	"bad_round": {"name": "One bad round", "text": "Reload to toss it."},
	"dry": {"name": "Last call", "text": "Only Chips drop."},
}

## Each drink lasts DRINK_ROOMS won fights, and a new one replaces the old.
const DRINK_ROOMS := 3
const DRINKS := {
	"whiskey": {"name": "Whiskey", "text": "+30% damage"},
	"espresso": {"name": "Espresso", "text": "faster feet and dash"},
	"champagne": {"name": "Champagne", "text": "+15 Luck"},
}
const MAX_ARMOR := 2  # markers held at once; each blocks one hit

## The hidden room: trade lost bets for Luck, or toss Chips in. `odds` are out of 100.
const FOUNTAIN := {"cost": 20, "chips": 60, "luck": 5, "max_misfortune": 3, "odds": {"drink": 40, "chips": 25, "armor": 15, "curse": 20}}

const PLAYER := {
	"luck": 10, "chips": 60,  # health and speed are in HEROES
	"dash_dist": 58.0, "dash_time": 0.15, "dash_iframes": 0.2, "dash_cd": 0.7,
	"hurt_iframes": 0.7, "active_cd": 12.0,
}
## Who you can play. hits: the frames a move lands on. next: seconds in before another can start. rate: how fast it plays.
## walk: share of speed kept while it lasts. The rest are read by hero.gd.
const HEROES := {
	"luciano": {"name": "Luciano", "hp": 90, "speed": 95.0, "active_cd": 12.0, "text": "revolver, roulette",
		"keys": "Left click revolver   Right click Derringer   R reload\nE Russian Roulette: five rounds at double, one for you"},
	"valerie": {"name": "Valerie", "hp": 80, "speed": 100.0, "active_cd": 12.0, "text": "piercing cards",
		"keys": "Left click throws a card through everyone in line. Every fifth is a Joker.\nE Ante Up: drags them together and pins them",
		"damage": 20, "joker": 60, "shot": 320.0, "reach": 150.0, "trap": 2.2,
		"moves": {"attack": {"hits": [2], "walk": 0.8}, "joker": {"hits": [5], "rate": 1.5, "walk": 0.6}, "special": {"hits": [4], "rate": 1.7, "next": 0.9}}},
	"buster": {"name": "Buster", "hp": 110, "speed": 98.0, "active_cd": 14.0, "text": "slot machine fist",
		"keys": "Left click: jab, cross, body, haymaker. The haymaker spins the reels: cherries\ncover damage, gems pay, sevens hit hardest, a bust hurts you\nRight click: uppercut, then again to slam   E Max Bet: faster, no busts",
		"damage": 44, "chain": ["jab", "cross", "body", "attack"], "reels": {"cherry": 1.0, "gem": 1.0, "seven": 2.5, "bust": 0.5}, "comp": 8, "comp_max": 24, "gem": 5, "bust": 5, "hot": 5.0,
		"moves": {"heavy": "combo", "jab": {"hits": [2], "next": 0.2, "walk": 0.8}, "cross": {"hits": [3], "next": 0.26, "walk": 0.8}, "body": {"hits": [3], "next": 0.31, "walk": 0.8},
			"attack": {"hits": [6], "rate": 1.6, "next": 0.76}, "combo": {"hits": [3, 9], "rate": 1.4, "next": 0.78, "walk": 0.5}, "slam": {"hits": [5], "rate": 1.2, "next": 0.62}, "special": {"hits": [14], "rate": 2.0, "next": 1.4}}},
	"silas": {"name": "Silas", "hp": 120, "speed": 84.0, "active_cd": 12.0, "text": "two iron dice on a chain",
		"keys": "Left click rolls the dice onto someone. Low rolls build a grudge for the next\ngood one. Hold right click to whirl them\nE Loaded Dice: costs 10 health, then he charges with a full grudge",
		"damage": 80, "spin": 18, "grudge_max": 4, "cost": 10, "charge": 230.0, "charge_damage": 55,
		"moves": {"heavy": "spin", "attack": {"hits": [11], "rate": 1.35, "next": 1.35, "walk": 0.3}, "spin": {"rate": 1.2, "walk": 0.6}, "special": {"hits": [6], "rate": 1.3, "walk": 0.0}}},
	"roxanne": {"name": "Roxanne", "hp": 130, "speed": 86.0, "active_cd": 8.0, "text": "a shield that counts to 21",
		"keys": "Hold right click to block in front: each hit adds your next card to the count.\nLeft click bashes with all of it. 21 clears the table, more breaks the shield\nE Double Down: draw that card now, and the next bash hits twice as hard",
		"damage": 26, "per_count": 4, "blast": 120,
		"moves": {"attack": {"hits": [5], "rate": 1.4, "next": 0.68, "walk": 0.6}, "special": {"hits": [8], "rate": 1.4, "walk": 0.0}, "bust": {"walk": 0.6}}},
}
const REVOLVER := {"mag": 6, "reserve": 36, "max_reserve": 72, "damage": 18, "cd": 0.22, "reload": 0.9, "speed": 330.0}
const DERRINGER := {"mag": 2, "damage": 10, "cd": 0.3, "reload": 1.2, "speed": 280.0}  # infinite reserve: no soft-lock

## Roulette chambers. "hot" and "skull" only appear after Russian Roulette (E).
const CHAMBERS := {
	"red": {"mult": 1.5},
	"black": {"mult": 1.0},  # pierces
	"green": {"mult": 4.0},  # jackpot: also pays chips
	"hot": {"mult": 2.0},
	"skull": {"mult": 0.0},
}
const SKULL_DAMAGE := 15

## Every attack telegraphs for `tele` seconds before it can hurt anyone.
const ATTACKS := {
	"bat_lunge": {"shape": "lunge", "tele": 0.55, "recover": 0.5, "cd": 1.3, "range": 95.0, "dmg": 10, "dist": 90.0, "speed": 300.0},
	"card_fan": {"shape": "fan", "tele": 0.7, "recover": 0.4, "cd": 1.9, "range": 230.0, "dmg": 10, "count": 5, "arc": 60.0, "speed": 95.0},
	"dice_ring": {"shape": "ring", "tele": 0.75, "recover": 0.5, "cd": 2.3, "range": 200.0, "dmg": 10, "count": 10, "speed": 75.0},
	"bouncer_slam": {"shape": "slam", "tele": 0.85, "recover": 0.8, "cd": 1.2, "range": 46.0, "dmg": 18, "radius": 48.0},
	"boss_fan": {"shape": "fan", "tele": 0.7, "recover": 0.3, "cd": 0.8, "range": 999.0, "dmg": 12, "count": 9, "arc": 100.0, "speed": 105.0},
	"boss_ring": {"shape": "ring", "tele": 0.8, "recover": 0.3, "cd": 0.8, "range": 999.0, "dmg": 12, "count": 18, "speed": 80.0},
	"boss_slam": {"shape": "slam", "tele": 0.9, "recover": 0.6, "cd": 0.6, "range": 70.0, "dmg": 22, "radius": 72.0},
	"boss_spiral": {"shape": "spiral", "tele": 0.9, "recover": 0.8, "cd": 1.0, "range": 999.0, "dmg": 12, "count": 44, "time": 2.4, "speed": 85.0},
}
const ENEMIES := {
	"bat": {"name": "Card Bat", "sprite": "bat", "hp": 34, "speed": 58.0, "keep": 50.0, "chips": 4, "attacks": ["bat_lunge"]},
	"dealer": {"name": "Ghost Dealer", "sprite": "dealer", "hp": 46, "speed": 34.0, "keep": 125.0, "chips": 6, "attacks": ["card_fan"]},
	"spider": {"name": "Dice Spider", "sprite": "spider", "hp": 54, "speed": 42.0, "keep": 95.0, "chips": 6, "attacks": ["dice_ring"]},
	"bouncer": {"name": "Bouncer", "sprite": "bouncer", "hp": 95, "speed": 40.0, "keep": 30.0, "radius": 14.0, "chips": 8, "attacks": ["bouncer_slam"]},
	"boss": {"name": "Pitboss Jenkins", "sprite": "boss", "hp": 1000, "speed": 36.0, "keep": 80.0, "chips": 120, "boss": true,
		"attacks": ["boss_fan", "boss_ring", "boss_slam"], "phase2": ["boss_fan", "boss_ring", "boss_slam", "boss_spiral"],
		"lines": {"enter": "We're closing. We're always closing.", "half": "That's overtime, then.", "dead": "Is it... five already?"}},
}
const POOL := ["bat", "bat", "dealer", "spider", "bouncer"]

## Stage type -> enemies per wave in each fight, what a won fight adds to the pot, chance of a bonus relic (once a stage), map weight.
const ROOMS := {
	"Normal": {"waves": [3, 3], "chips": 15, "relic": 0.0, "weight": 0.5, "ink": "B4", "info": ["Connected rooms full of the House staff.", "Every room you clear feeds the pot."]},
	"Elite": {"waves": [3, 3], "chips": 40, "relic": 1.0, "weight": 0.15, "ink": "R4", "info": ["Connected rooms, one dangerous guard.", "Beat it and pick one of two relics."]},
	"Treasure": {"waves": [], "chips": 0, "relic": 0.0, "weight": 0.1, "ink": "G4", "info": ["One quiet room with one chest.", "Take what is inside, or bet it."]},
	"Shop": {"waves": [], "chips": 0, "relic": 0.0, "weight": 0.1, "ink": "T2", "info": ["One quiet room. Rounds, drinks, relics.", "No refunds. That goes for you as well."]},
	"Danger": {"waves": [4, 5], "chips": 60, "relic": 0.6, "weight": 0.15, "ink": "V4", "info": ["The pot starts at 40, with a twist on.", "Bigger pots and worse company."]},
	"Boss": {"waves": [1], "chips": 150, "relic": 1.0, "weight": 0.0, "ink": "R4", "info": ["Pitboss Jenkins is on shift.", "The House starts the pot for you."]},
}
const STAGE_CHEST := 30  # Chips in the chest of a connected stage

## cond: hits (fail when hit more than `limit` times)
##       elite (kill the elite within `secs`)
const WAGERS := [
	{"id": "all_in", "title": "All In", "cat": "room", "tier": "all_in", "cond": "hits", "limit": 1, "min": 40, "pct": 1.0, "mult": 2.5, "streak": 5, "text": "Win the first fight and be hit no more than once."},
	{"id": "bounty", "title": "Bounty", "cat": "elite", "tier": "medium", "cond": "elite", "secs": 12.0, "min": 10, "pct": 0.15, "mult": 2.5, "text": "Finish the wounded elite within 12 seconds."},
	{"id": "double_down", "title": "Double Down", "cat": "boss", "tier": "high", "cond": "hits", "limit": 2, "min": 20, "pct": 0.3, "mult": 3.5, "text": "Beat Jenkins and be hit no more than twice from here."},
]

## Most a single wager can stake, times the floor number. Stops payouts compounding forever.
const TABLE_LIMIT := 80
const ALL_IN_LIMIT := 250

const GUN_ONLY := ["split_hand", "close_shave", "marked_chamber", "half_ammo", "bad_round"]  # relics and twists that only mean something to Luciano
const RELICS := {
	"blood_dividend": {"name": "Blood Dividend", "icon": "blood", "text": "Wagers and rides cost 8 HP. Wagers pay 1.5x and rides triple the pot."},
	"dead_mans_hand": {"name": "Dead Man's Hand", "icon": "skull", "text": "At 35% HP or less: +25 Luck and +40% damage. Any lost bet wipes your streak."},
	"insurance": {"name": "Insurance", "icon": "portrait", "text": "Lost wagers and lost rides refund half."},
	"split_hand": {"name": "Split Hand", "icon": "shells", "text": "Every third revolver shot fires two extra bullets."},
	"close_shave": {"name": "Close Shave", "icon": "watch", "text": "Dashing through a bullet loads one round from reserve."},
	"marked_chamber": {"name": "Marked Chamber", "icon": "eyeball", "text": "The last round of every full reload is green."},
	"house_money": {"name": "House Money", "icon": "coins", "text": "Kills pay double Chips while a wager or a ride is on."},
}

const SHOP := {"ammo": 20, "heal": 25, "armor": 45, "drink": 20, "relic": 60, "reroll": 15}
const DROPS := {"ammo_chance": 0.4, "ammo": 5, "heart_chance": 0.07, "heart": 10, "drink_chance": 0.04, "armor_chance": 0.35, "clear_ammo": 6}  # armor: Elites only
const POINTS := {"kills": 50, "rooms": 100, "elites": 250, "bosses": 2000, "wagers_won": 200, "best_streak": 100}

const UPGRADES := {
	"hp": {"name": "Thicker Skin", "text": "+10 max HP", "max": 3, "cost": 25},
	"chips": {"name": "Seed Money", "text": "+20 starting Chips", "max": 3, "cost": 20},
	"reload": {"name": "Quick Hands", "text": "6% faster reload (Luciano)", "max": 3, "cost": 30},
}


## The House's voice. Polite, tired, never winking: see docs/App Spec/STORY.md, section 3.
const LINES := {
	"first": ["You died owing. The House bought the debt.\nPlease, take a seat."],
	"back_dead": ["Welcome back. We kept your seat warm. Somebody had to.", "Your name is still in the book, sir. It always is.", "You've left some of yourself on the floor. It has been collected."],
	"back_cash": ["Back already? They do say the first exit is the hardest.", "Your winnings have been noted. So has your return.", "A sensible evening. We'll soon see about that."],
	"died": ["The House thanks you for your continued custom.", "Do mind the step. You didn't.", "The debt is unchanged. You, less so."],
	"cashed": ["Smart. They all come back, but smart.", "The clerk counts it twice, and keeps the difference.", "A little more time. Never enough of it."],
	"decline": ["Of course. It'll be here.", "Quite all right. We have all night.", "Very prudent. How dull for you."],
	"all_in_lost": ["Such a lovely streak, too."],
	"shop": ["\"No refunds. No returns. That goes for you as well.\"", "\"The last owner isn't using it.\"", "\"Try not to bleed on the stock.\""],
}


static func line(key: String) -> String:
	return LINES[key].pick_random()  # cosmetic, so it stays out of the seeded streams


static func tile(x: int, y: int, sheet: Texture2D = preload("res://art/dungeon.png")) -> AtlasTexture:
	return cell(sheet, Rect2(x * 16, y * 16, 16, 16))


static func cell(sheet: Texture2D, region: Rect2) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet
	t.region = region
	return t


static var _house := {}


## Cached: a texture drawn from _draw() must outlive the frame.
static func house(id: String) -> Texture2D:
	if not _house.has(id):
		_house[id] = load("res://art/house/%s.png" % id)
	return _house[id]


## Cells of art/house/hud.png.
enum { HEART_EMPTY, HEART_HALF, HEART, CHIP, SOUL, MARKER, BOTTLE, PIP_OFF, PIP, ROUND_OFF, ROUND }


static func piece(i: int) -> AtlasTexture:
	return cell(house("hud"), Rect2(i * 16, 0, 16, 16))


## Every character sheet is a 6 x 6 grid of square frames, facing right: name -> [row, frames, loop fps].
const SHEET := 6
const ANIMS := {"idle": [0, 4, 5.0], "walk": [1, 6, 11.0], "windup": [2, 3, 0.0], "attack": [3, 3, 10.0], "hurt": [4, 1, 0.0], "death": [5, 4, 0.0]}


const Foes := preload("res://art/enemies/frames.gd")  # the redrawn enemies: bigger sheets, their own frame times
const Heroes := preload("res://art/heroes/frames.gd")  # the players who are drawn whole; Luciano has his own layers
const FIGURE := Color(1.65, 1.6, 1.55)  # the older enemy sheets are drawn dark, so they are lifted to match the rooms


static func dress(s: Sprite2D, sheet: String) -> void:
	if Foes.ALL.has(sheet):
		var f: Dictionary = Foes.ALL[sheet]
		s.texture = load("res://art/enemies/%s.png" % sheet)
		s.hframes = Foes.COLS
		s.vframes = f.rows
		s.centered = false
		s.offset = -f.origin
		return
	s.texture = load("res://art/sprites/%s.png" % sheet)
	s.hframes = SHEET
	s.vframes = SHEET
	s.self_modulate = FIGURE


## The entry of a redrawn figure, enemy or player; {} for the older sheets.
static func figure(sheet: String) -> Dictionary:
	return Foes.ALL.get(sheet, Heroes.ALL.get(sheet, {}))


static var _faces := {}


## Cached, as house() is.
static func portrait(who: String) -> Texture2D:
	if not _faces.has(who):
		_faces[who] = load("res://art/luciano/portrait.png" if who == "luciano" else "res://art/heroes/%s_portrait.png" % who)
	return _faces[who]


## Frame of a one-shot animation, where t runs from 0 to 1.
static func frame(anim: String, t: float, sheet := "") -> int:
	if figure(sheet):
		var f: Array = figure(sheet).anims[anim]
		var left := t * seconds(anim, sheet) * 1000.0
		var i := 0
		while i < f[1].size() - 1 and left >= f[1][i]:
			left -= f[1][i]
			i += 1
		return f[0] + i
	var a: Array = ANIMS[anim]
	return a[0] * SHEET + clampi(int(t * a[1]), 0, a[1] - 1)


## Frame of a repeating animation, for a clock in seconds.
static func loop(anim: String, clock: float, sheet := "") -> int:
	if figure(sheet):
		return frame(anim, fposmod(clock / seconds(anim, sheet), 1.0), sheet)
	var a: Array = ANIMS[anim]
	return a[0] * SHEET + int(clock * a[2]) % int(a[1])


## How long one play of an animation lasts, or `other` on the older sheets, which have no times of their own.
static func seconds(anim: String, sheet: String, other := 0.0) -> float:
	if not figure(sheet):
		return other
	return figure(sheet).anims[anim][1].reduce(func(a, b): return a + b) / 1000.0


static var _icons := {}


static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://art/icons/%s.png" % id)
	return _icons[id]
