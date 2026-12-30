class_name RunState
extends RefCounted
## One run's state and every rule that changes it. No nodes in here, so tests can
## exercise it headless and a checkpoint is just these fields.

const FIELDS := ["id", "seed_text", "hp", "max_hp", "chips", "curses", "streak", "relics", "cylinder", "reserve",
	"russian", "shots", "depth", "map", "node", "path", "cleared", "offers", "armor", "drink", "stats"]

var id := ""
var seed_text := ""
var hp := 0
var max_hp := 0
var chips := 0
var curses := 0
var streak := 0
var relics: Array = []
var cylinder: Array = []  # next chamber to fire is index 0
var reserve := 0
var russian := false
var shots := 0
var depth := 0
var map: Array = []  # [{type, row, next: [indices]}]
var node := -1
var path: Array = []  # nodes visited on this floor, in order
var cleared := true  # this stage is behind you
var offers := {}  # node -> offer, so reopening a node cannot reroll it
var stats := {"kills": 0, "rooms": 0, "elites": 0, "bosses": 0, "chips_earned": 0, "chips_lost": 0, "wagers": 0,
	"wagers_won": 0, "wagers_lost": 0, "largest_wager": 0, "best_streak": 0, "damage_taken": 0}
var armor := 0  # TODO(Marven): drawn on the HUD, but nothing grants it until its rules are agreed
var drink := 0  # rooms the drink has left; same
# The pot is always banked before a checkpoint, so none of this is saved.
var pot := 0
var riding := false  # doubled, but not won yet
var twist := ""  # rule on the fight you let it ride on
var next_twist := ""  # what the table is offering
var active: Array = []  # accepted wagers; always empty at a checkpoint
var _streams := {}


static func create(p_seed: String, upgrades := {}) -> RunState:
	var r := RunState.new()
	r.seed_text = p_seed
	r.id = "%s@%d.%d" % [p_seed, Time.get_unix_time_from_system(), Time.get_ticks_usec()]
	r.max_hp = Data.PLAYER.hp + 10 * int(upgrades.get("hp", 0))
	r.hp = r.max_hp
	r.chips = Data.PLAYER.chips + 20 * int(upgrades.get("chips", 0))
	r.reserve = Data.REVOLVER.reserve
	r.reload()
	r.generate_map()
	return r


# --- RNG: one independent stream per system, so shop rolls never shift the map ---

func rng(label: String) -> RandomNumberGenerator:
	if not _streams.has(label):
		var g := RandomNumberGenerator.new()
		g.seed = ("%s:%s" % [seed_text, label]).hash()
		_streams[label] = g
	return _streams[label]


func pick(label: String, items: Array) -> Variant:
	return items[rng(label).randi_range(0, items.size() - 1)]


# --- Checkpoint ---

func to_dict() -> Dictionary:
	var d := {"rng": {}}
	for f in FIELDS:
		d[f] = get(f)
	for label in _streams:
		d.rng[label] = [_streams[label].seed, _streams[label].state]
	return d.duplicate(true)


## Returns null when the data is not a checkpoint this version can load.
static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	for f in FIELDS:
		if not d.has(f) or typeof(d[f]) != typeof(r.get(f)):
			return null
		var v: Variant = d[f]
		r.set(f, v.duplicate(true) if v is Array or v is Dictionary else v)
	if r.map.is_empty() or r.node >= r.map.size() or not d.get("rng") is Dictionary:
		return null
	for label in d.rng:
		var g := r.rng(label)
		g.seed = d.rng[label][0]
		g.state = d.rng[label][1]
	return r


# --- Map ---

func generate_map() -> void:
	map = []
	node = -1
	path = []
	cleared = true
	offers = {}
	var g := rng("map")
	var types := Data.ROOMS.keys()
	var weights := PackedFloat32Array(types.map(func(t): return Data.ROOMS[t].weight))
	for row in Data.MAP_ROWS:
		for c in Data.MAP_COLS:
			map.append({"type": "Normal" if row == 0 else types[g.rand_weighted(weights)], "row": row, "next": []})
	map.append({"type": "Boss", "row": Data.MAP_ROWS, "next": []})
	for i in map.size() - 1:
		var row: int = map[i].row
		if row == Data.MAP_ROWS - 1:
			map[i].next = [map.size() - 1]
			continue
		map[i].next = [i + Data.MAP_COLS]  # straight ahead, so every node has a parent
		if g.randf() < 0.5:
			var c := i % Data.MAP_COLS + (1 if g.randf() < 0.5 else -1)
			if c >= 0 and c < Data.MAP_COLS:
				map[i].next.append((row + 1) * Data.MAP_COLS + c)
		# Danger Rooms are optional: always leave one other way forward.
		if map[i].next.all(func(n): return map[n].type == "Danger"):
			map[map[i].next[0]].type = "Normal"


## Runs saved before the three-lane map (version 1): same floor, about as far along, with at least as many cages passed where possible.
static func upgrade_v1(d: Dictionary) -> Dictionary:
	var r := RunState.new()
	for f in FIELDS:
		if d.has(f) and typeof(d[f]) == typeof(r.get(f)):
			r.set(f, d[f])
	var row := -1
	if r.node >= 0 and r.node < r.map.size():
		row = r.map[r.node].row
	r.generate_map()
	if row >= 20:
		r.node = r.map.size() - 1
	elif row >= 0:
		r.node = clampi(maxi(roundi((row + 1) * 0.35) - 1, floori((row + 1) / 5.0) * Data.CAGE_EVERY - 1), 0, Data.MAP_ROWS - 1) * Data.MAP_COLS + 1
	if r.node >= 0:
		r.path = [r.node]
	var out := r.to_dict()
	if d.get("rng") is Dictionary:
		out.rng.merge(d.rng)
	return out


func reachable() -> Array:
	if not cleared:
		return []
	return range(Data.MAP_COLS) if node < 0 else map[node].next


func at_cage() -> bool:
	return cleared and node >= 0 and (map[node].type == "Boss" or (map[node].row + 1) % Data.CAGE_EVERY == 0)


func descend() -> void:
	depth += 1
	generate_map()


func difficulty() -> float:
	return 1.0 + 0.4 * depth + (0.03 * map[node].row if node >= 0 else 0.0)


# --- The pot ---

func start_stage(i: int) -> void:
	node = i
	path.append(i)
	cleared = false
	pot = Data.POT.house if map[i].type == "Boss" else 0
	riding = false
	twist = ""


## A won fight: the ride is won, its twist ends, and the room pays into the pot.
func fight_won(feed: int) -> void:
	riding = false
	twist = ""
	pot += feed


## What the cage pays right now. A doubled pot is only worth half until the next fight is won.
func pot_value() -> int:
	return pot / Data.POT.ride if riding else pot


func bank() -> int:
	var paid := pot_value()
	earn(paid)
	pot = 0
	riding = false
	twist = ""
	return paid


func let_it_ride() -> void:
	pot *= Data.POT.ride
	riding = true
	twist = next_twist
	if twist == "half_ammo" and not russian:
		while cylinder.size() > mag():
			cylinder.pop_back()
			add_ammo(1)


## Falling with a pot costs the pot and some health. Falling with nothing on the table ends the run: false.
func get_up() -> bool:
	if pot <= 0:
		return false
	stats.chips_lost += pot_value()
	pot = 0
	riding = false
	twist = ""
	hp = maxi(1, int(max_hp * Data.POT.up))
	return true


# --- Weapon ---

func mag() -> int:
	return Data.REVOLVER.mag / 2 if twist == "half_ammo" else Data.REVOLVER.mag


func reload() -> void:
	if russian:  # walking away from the table forfeits the loaded rounds
		cylinder = []
		russian = false
	var was_empty := cylinder.is_empty()
	var n := maxi(0, mini(mag() - cylinder.size(), reserve))
	reserve -= n
	for i in n:
		cylinder.append(_roll_chamber())
	if was_empty and n == mag() and has("marked_chamber"):
		cylinder[-1] = "green"


func _roll_chamber() -> String:
	var green := 0.05 + 0.10 * luck() / 100.0
	return ["green", "red", "black"][rng("character").rand_weighted([green, (1.0 - green) / 2, (1.0 - green) / 2])]


## Luciano's active: a cylinder of double-damage rounds, one of which is for him.
func spin_russian() -> void:
	reserve = mini(reserve + cylinder.filter(func(c): return c != "skull").size() if not russian else reserve, Data.REVOLVER.max_reserve)
	russian = true
	cylinder = []
	for i in mag():
		cylinder.append("hot")
	cylinder[rng("character").randi_range(0, mag() - 1)] = "skull"


## Pops the next chamber, or "" when empty.
func fire() -> String:
	if cylinder.is_empty():
		return ""
	shots += 1
	var c: String = cylinder.pop_front()
	if cylinder.is_empty():
		russian = false
	return c


func add_ammo(n: int) -> void:
	reserve = mini(reserve + n, Data.REVOLVER.max_reserve)


func damage_mult() -> float:
	return 1.4 if _desperate() else 1.0


# --- Chips, health, relics ---

func has(relic: String) -> bool:
	return relic in relics


func _desperate() -> bool:
	return has("dead_mans_hand") and hp <= max_hp * 0.35


func earn(n: int) -> void:
	chips += n
	stats.chips_earned += n


func spend(n: int) -> bool:
	if n < 0 or n > chips:
		return false
	chips -= n
	return true


func heal(n: int) -> void:
	hp = mini(hp + n, max_hp)


func take_damage(n: int) -> void:
	hp = maxi(hp - n, 0)
	stats.damage_taken += n


## Up to n relics the player does not own yet.
func roll_relics(n: int) -> Array:
	var left := Data.RELICS.keys().filter(func(r): return not has(r))
	var out := []
	while out.size() < n and not left.is_empty():
		var r: String = pick("loot", left)
		left.erase(r)
		out.append(r)
	return out


# --- Luck and odds ---

func luck() -> int:
	return clampi(Data.PLAYER.luck + (25 if _desperate() else 0) - 5 * curses, 0, 100)


## The one place odds are computed; the UI shows this breakdown and the roll uses `final`.
func odds(base: float) -> Dictionary:
	var bonus := 0.3 * luck() / 100.0
	return {"base": base, "luck": bonus, "final": clampf(base + bonus, 0.05, 0.95)}


# --- Wagers ---

func payout_mult() -> float:
	var m := 1.5 if streak >= 5 else (1.25 if streak >= 3 else 1.0)
	return m * (1.5 if has("blood_dividend") else 1.0)


## An offer of the given category, or {} when nothing is affordable.
func make_offer(cat: String) -> Dictionary:
	var pool := Data.WAGERS.filter(func(w): return w.cat == cat and w.min <= chips and w.get("streak", 0) <= streak)
	if pool.is_empty():
		return {}
	var o: Dictionary = pick("wager", pool).duplicate()
	var limit: int = (Data.ALL_IN_LIMIT if o.tier == "all_in" else Data.TABLE_LIMIT) * (depth + 1)
	o.stake = clampi(int(chips * o.pct), o.min, mini(chips, limit))
	o.payout = int(o.stake * o.mult * payout_mult())
	o.hits = 0
	o.left = o.get("secs", 0.0)
	o.open = true
	return o


func accept(o: Dictionary) -> bool:
	if not o.get("open", false) or not spend(o.stake):
		return false
	o.open = false
	stats.wagers += 1
	stats.largest_wager = maxi(stats.largest_wager, o.stake)
	if has("blood_dividend"):
		hp = maxi(hp - 8, 1)
	active.append(o)
	return true


## Feed combat facts to active wagers: "hit", "dash", "elite_dead", "clear".
## Returns [[wager, won], ...] for whatever that settled.
func wager_event(ev: String) -> Array:
	var done := []
	for w in active.duplicate():
		if ev == "clear" or (ev == "elite_dead" and w.cond == "elite"):
			done.append([w, true])
		elif ev == "dash" and w.cond == "dash":
			done.append([w, false])
		elif ev == "hit" and w.cond == "hits":
			w.hits += 1
			if w.hits > w.limit:
				done.append([w, false])
	return _settle_all(done)


func wager_tick(delta: float) -> Array:
	var done := []
	for w in active:
		if w.has("secs"):
			w.left -= delta
			if w.left <= 0.0:
				done.append([w, false])
	return _settle_all(done)


func _settle_all(done: Array) -> Array:
	for d in done:
		active.erase(d[0])
		if d[1]:
			earn(d[0].payout)
			record_win()
		else:
			record_loss(d[0].tier, d[0].stake)
			curses += d[0].get("curse", 0)
	return done


func record_win() -> void:
	streak += 1
	stats.wagers_won += 1
	stats.best_streak = maxi(stats.best_streak, streak)


func record_loss(tier: String, stake: int) -> void:
	stats.wagers_lost += 1
	stats.chips_lost += stake
	if has("insurance"):
		chips += floori(stake / 2.0)
	streak = 0 if has("dead_mans_hand") else streak_after_loss(streak, tier)


## TODO(Marven): this curve decides how greedy players get. See the options in godot/README.md.
static func streak_after_loss(current: int, tier: String) -> int:
	match tier:
		"low":
			return maxi(current - 1, 0)
		"medium":
			return floori(current / 2.0)
		_:
			return 0


## Probability wager: chest double-or-nothing. The stake is the relic on the table.
func double_or_nothing() -> bool:
	stats.wagers += 1
	var won: bool = rng("wager").randf() < odds(0.5).final
	if won:
		record_win()
	else:
		record_loss("medium", 0)
	return won


# --- Settlement ---

func cages_passed() -> int:
	return depth * 4 + (floori((map[node].row + 1) / float(Data.CAGE_EVERY)) if node >= 0 else 0)


func cage_mult(extra := 0) -> float:
	return 1.0 + 0.25 * (cages_passed() + extra)


func soul_payout(died: bool) -> int:
	return int(chips * 0.1 * (0.25 if died else cage_mult()))


func score() -> int:
	var s := 0
	for k in Data.POINTS:
		s += Data.POINTS[k] * stats[k]
	return int((s + stats.chips_earned) * (1.0 + 0.25 * depth))
