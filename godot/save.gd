class_name Save
## Meta progress and the current run share one file, so paying out Soul Chips and
## ending the run is a single write: a run can never settle twice.

const VERSION := 4  # 2: three-lane map with connected rooms. 3: drinks, armor and the fountain. 4: who is playing
static var path := "user://save.dat"
static var meta := {}
static var run := {}
static var locked := false  # file came from a newer build: play on, but never overwrite it


static func _defaults() -> Dictionary:
	return {"soul": 0, "upgrades": {}, "scores": []}


## Returns a warning for the player, or "".
static func load_all() -> String:
	meta = _defaults()
	run = {}
	locked = false
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		locked = true
		return "Your save could not be opened, so progress will not be saved."
	var d: Variant = null
	if f.get_length() >= 8 and f.get_32() == 0x47424554:  # "GBET"
		d = f.get_var()
	f.close()
	if not d is Dictionary or not d.get("version") is int or not d.get("meta") is Dictionary:
		var bad := "%s.bad-%d" % [path, Time.get_unix_time_from_system()]
		if DirAccess.rename_absolute(path, bad) != OK:
			locked = true
		return "Your save was damaged. It was kept as a .bad file and a new one started."
	if d.version > VERSION:
		locked = true
		return "This save is from a newer version. Progress will not be saved."
	for k in meta:
		if typeof(d.meta.get(k)) == typeof(meta[k]):
			meta[k] = d.meta[k]
	run = d.run if d.get("run") is Dictionary else {}
	if d.version < 2 and not run.is_empty():
		run = RunState.upgrade_v1(run)
		return "The House has moved the walls. Your run continues on the new map, with everything you were carrying."
	if d.version < 3 and not run.is_empty():
		run = RunState.upgrade_v2(run)
	if d.version < 4 and not run.is_empty():
		run.who = "luciano"
	return ""


static func write() -> bool:
	if locked:
		return false
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_32(0x47424554)
	f.store_var({"version": VERSION, "meta": meta, "run": run})
	var ok := f.get_error() == OK
	f.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK


static func checkpoint(r: RunState) -> bool:
	run = r.to_dict()
	return write()


## Ends the run. Returns the Soul Chips paid, or -1 if this run is not the current one.
static func settle(r: RunState, died: bool) -> int:
	if run.get("id") != r.id:
		return -1
	var paid := r.soul_payout(died)
	meta.soul += paid
	meta.scores.append({"score": r.score(), "seed": r.seed_text, "depth": r.depth, "died": died})
	meta.scores.sort_custom(func(a, b): return a.score > b.score)
	meta.scores = meta.scores.slice(0, 5)
	run = {}
	write()
	return paid


static func buy(upgrade: String) -> bool:
	var u: Dictionary = Data.UPGRADES[upgrade]
	var lvl: int = meta.upgrades.get(upgrade, 0)
	var cost := upgrade_cost(upgrade)
	if lvl >= u.max or meta.soul < cost:
		return false
	meta.soul -= cost
	meta.upgrades[upgrade] = lvl + 1
	write()
	return true


static func upgrade_cost(upgrade: String) -> int:
	return Data.UPGRADES[upgrade].cost * (int(meta.upgrades.get(upgrade, 0)) + 1)
