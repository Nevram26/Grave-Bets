class_name Data
## All tunable content. Characters and enemies use a sheet by name (art/sprites/<name>.png);
## rooms use a row of art/floors.png; other art uses a tile (art/dungeon.png) or icon name (art/icons/<name>.png).

const COLS := 30
const ROWS := 18
const MAP_COLS := 4
const MAP_ROWS := 20
const CAGE_EVERY := 5  # a cash-out cage after every N map rows

## One look per floor, deepest last; after the last they loop, a little worse each time. See section 18.1 of the design spec.
## Tiles are the matching row of art/floors.png. `flicker` is how far lamps gutter, `wall_glow` lights the wall features.
## Optional: `props` is how far cover is lifted out of the dark (1.5), `worn` the share of worn floor tiles (0.05).
const FLOORS := [
	{"name": "The Slots", "ambient": Color(1.05, 1.03, 1.06), "lamp": Color("9d78f0"), "energy": 0.7, "flicker": 0.55, "wall_glow": Color("7c3aed"),
		"lantern": Color(0.75, 0.75, 0.75), "fog": Color("6a6480"), "density": 0.2, "drain": 0.2, "vignette": 0.75, "shadow": Color("4f4d56"), "light": Color("f8f4ff")},
	{"name": "The Parlour", "ambient": Color(1.1, 1.0, 1.1), "lamp": Color("a87ae0"), "energy": 0.6, "flicker": 0.15, "wall_glow": Color("ff1493"),
		"props": 1.15, "lantern": Color(0.8, 0.7, 0.85), "fog": Color("6c5c94"), "density": 0.26, "drain": 0.0, "vignette": 0.85, "shadow": Color("56465c"), "light": Color("fbeaff")},
	{"name": "The Vaults", "ambient": Color(1.25, 1.18, 1.02), "lamp": Color("e09a30"), "energy": 0.8, "flicker": 0.3, "wall_glow": Color("b8860b"),
		"lantern": Color(0.8, 0.72, 0.55), "fog": Color("6b5a34"), "density": 0.06, "drain": 0.1, "vignette": 0.9, "shadow": Color("564c36"), "light": Color("ffeec4")},
	{"name": "The VIP Suite", "ambient": Color(1.0, 1.06, 0.92), "lamp": Color("93b85a"), "energy": 0.65, "flicker": 0.4, "wall_glow": Color("4a6741"),
		"lantern": Color(0.62, 0.78, 0.6), "fog": Color("71865a"), "density": 0.55, "drain": 0.2, "vignette": 0.8, "shadow": Color("46543c"), "light": Color("eef6d0")},
	{"name": "The Penthouse", "ambient": Color(1.0, 1.0, 1.0), "lamp": Color("00bfff"), "energy": 0.12, "flicker": 0.0, "wall_glow": Color("00ffff"),
		"worn": 0.0, "props": 1.0, "lantern": Color(0.15, 0.15, 0.15), "fog": Color("dfe8ee"), "density": 0.0, "drain": 0.1, "vignette": 0.35, "shadow": Color("5c6064"), "light": Color("fbfdff")},
]

const PLAYER := {
	"sprite": "luciano", "hp": 90, "luck": 10, "chips": 60, "speed": 95.0,
	"dash_dist": 58.0, "dash_time": 0.15, "dash_iframes": 0.2, "dash_cd": 0.7,
	"hurt_iframes": 0.7, "active_cd": 12.0,
}
const REVOLVER := {"mag": 6, "reserve": 36, "max_reserve": 72, "damage": 18, "cd": 0.22, "reload": 0.9, "speed": 330.0}
const DERRINGER := {"mag": 2, "damage": 10, "cd": 0.3, "reload": 1.2, "speed": 280.0}  # infinite reserve: no soft-lock

## Roulette chambers. "hot" and "skull" only appear after Russian Roulette (E).
const CHAMBERS := {
	"red": {"mult": 1.5, "color": Color("ff5a4f")},
	"black": {"mult": 1.0, "color": Color("8f8fb0")},  # pierces
	"green": {"mult": 4.0, "color": Color("4dff9a")},  # jackpot: also pays chips
	"hot": {"mult": 2.0, "color": Color("ffb02e")},
	"skull": {"mult": 0.0, "color": Color("ffffff")},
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
	"bouncer": {"name": "Bouncer", "sprite": "bouncer", "hp": 95, "speed": 40.0, "keep": 20.0, "chips": 8, "attacks": ["bouncer_slam"]},
	"boss": {"name": "Pitboss Jenkins", "sprite": "boss", "hp": 1000, "speed": 36.0, "keep": 80.0, "chips": 120, "boss": true,
		"attacks": ["boss_fan", "boss_ring", "boss_slam"], "phase2": ["boss_fan", "boss_ring", "boss_slam", "boss_spiral"],
		"lines": {"enter": "We're closing. We're always closing.", "half": "That's overtime, then.", "dead": "Is it... five already?"}},
}
const POOL := ["bat", "bat", "dealer", "spider", "bouncer"]

## Room type -> enemies per wave, clear reward, chance of a bonus relic, map weight.
const ROOMS := {
	"Normal": {"waves": [3, 3], "chips": 15, "relic": 0.0, "weight": 0.5, "icon": "skull"},
	"Elite": {"waves": [3, 3], "chips": 40, "relic": 0.35, "weight": 0.15, "icon": "mask"},
	"Treasure": {"waves": [], "chips": 0, "relic": 0.0, "weight": 0.1, "icon": "chest"},
	"Shop": {"waves": [], "chips": 0, "relic": 0.0, "weight": 0.1, "icon": "pouch"},
	"Danger": {"waves": [4, 5], "chips": 60, "relic": 0.6, "weight": 0.15, "icon": "pumpkin"},
	"Boss": {"waves": [1], "chips": 150, "relic": 1.0, "weight": 0.0, "icon": "eyeball"},
}

## cond: hits (fail when hit more than `limit` times) | dash (fail on dash)
##       time (fail when `secs` run out) | elite (kill the elite within `secs`)
const WAGERS := [
	{"id": "not_a_scratch", "title": "Not a Scratch", "cat": "room", "tier": "medium", "cond": "hits", "limit": 0, "min": 15, "pct": 0.2, "mult": 3.0, "text": "Clear the room without being hit."},
	{"id": "beat_the_clock", "title": "Beat the Clock", "cat": "room", "tier": "low", "cond": "time", "secs": 40.0, "min": 10, "pct": 0.12, "mult": 2.2, "text": "Clear the room within 40 seconds."},
	{"id": "cement_shoes", "title": "Cement Shoes", "cat": "room", "tier": "low", "cond": "dash", "min": 10, "pct": 0.15, "mult": 2.4, "text": "Clear the room without dashing."},
	{"id": "all_in", "title": "All In", "cat": "room", "tier": "all_in", "cond": "hits", "limit": 1, "min": 40, "pct": 1.0, "mult": 2.5, "streak": 5, "text": "Clear the room and be hit no more than once."},
	{"id": "graveyard_shift", "title": "Graveyard Shift", "cat": "danger", "tier": "high", "cond": "hits", "limit": 2, "min": 20, "pct": 0.3, "mult": 3.0, "curse": 1, "text": "Clear the Danger Room and be hit no more than twice."},
	{"id": "last_orders", "title": "Last Orders", "cat": "danger", "tier": "high", "cond": "time", "secs": 55.0, "min": 20, "pct": 0.3, "mult": 3.0, "curse": 1, "text": "Clear the Danger Room within 55 seconds."},
	{"id": "bounty", "title": "Bounty", "cat": "elite", "tier": "medium", "cond": "elite", "secs": 12.0, "min": 10, "pct": 0.15, "mult": 2.5, "text": "Finish the wounded elite within 12 seconds."},
	{"id": "double_down", "title": "Double Down", "cat": "boss", "tier": "high", "cond": "hits", "limit": 2, "min": 20, "pct": 0.3, "mult": 3.5, "text": "Beat Jenkins and be hit no more than twice from here."},
]

## Most a single wager can stake, times the floor number. Stops payouts compounding forever.
const TABLE_LIMIT := 80
const ALL_IN_LIMIT := 250

const RELICS := {
	"blood_dividend": {"name": "Blood Dividend", "icon": "blood", "suits": "♥♦", "text": "Accepting a wager costs 8 HP. Wager payouts are 1.5x."},
	"dead_mans_hand": {"name": "Dead Man's Hand", "icon": "skull", "suits": "♥♠", "text": "At 35% HP or less: +25 Luck and +40% damage. Any lost wager wipes your streak."},
	"insurance": {"name": "Insurance", "icon": "portrait", "suits": "♦", "text": "Lost wagers refund half their stake."},
	"split_hand": {"name": "Split Hand", "icon": "shells", "suits": "♣", "text": "Every third revolver shot fires two extra bullets."},
	"close_shave": {"name": "Close Shave", "icon": "watch", "suits": "♠♣", "text": "Dashing through a bullet loads one round from reserve."},
	"marked_chamber": {"name": "Marked Chamber", "icon": "eyeball", "suits": "♠", "text": "The last round of every full reload is green."},
	"house_money": {"name": "House Money", "icon": "coins", "suits": "♦♣", "text": "Kills pay double Chips while a wager is active."},
}

const SHOP := {"ammo": 20, "heal": 25, "relic": 60, "reroll": 15}
const DROPS := {"ammo_chance": 0.4, "ammo": 5, "heart_chance": 0.07, "heart": 10, "clear_ammo": 6}
const POINTS := {"kills": 50, "rooms": 100, "elites": 250, "bosses": 2000, "wagers_won": 200, "best_streak": 100}

const UPGRADES := {
	"hp": {"name": "Thicker Skin", "text": "+10 max HP", "max": 3, "cost": 25},
	"chips": {"name": "Seed Money", "text": "+20 starting Chips", "max": 3, "cost": 20},
	"reload": {"name": "Quick Hands", "text": "6% faster reload", "max": 3, "cost": 30},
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
	var t := AtlasTexture.new()
	t.atlas = sheet
	t.region = Rect2(x * 16, y * 16, 16, 16)
	return t


## Every character sheet is a 6 x 6 grid of square frames, facing right: name -> [row, frames, loop fps].
const SHEET := 6
const ANIMS := {"idle": [0, 4, 5.0], "walk": [1, 6, 11.0], "windup": [2, 3, 0.0], "attack": [3, 3, 10.0], "hurt": [4, 1, 0.0], "death": [5, 4, 0.0]}


const FIGURE := Color(1.65, 1.6, 1.55)  # figures are lifted out of the dark so the grim grade never hides a threat


static func dress(s: Sprite2D, sheet: String) -> void:
	s.texture = load("res://art/sprites/%s.png" % sheet)
	s.hframes = SHEET
	s.vframes = SHEET
	s.self_modulate = FIGURE


## Frame of a one-shot animation, where t runs from 0 to 1.
static func frame(anim: String, t: float) -> int:
	var a: Array = ANIMS[anim]
	return a[0] * SHEET + clampi(int(t * a[1]), 0, a[1] - 1)


## Frame of a repeating animation, for a clock in seconds.
static func loop(anim: String, clock: float) -> int:
	var a: Array = ANIMS[anim]
	return a[0] * SHEET + int(clock * a[2]) % int(a[1])


static var _icons := {}


## Cached: a texture drawn from _draw() must outlive the frame.
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://art/icons/%s.png" % id)
	return _icons[id]
