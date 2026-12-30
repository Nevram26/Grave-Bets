extends SceneTree
## Headless rule checks. Run: godot --headless --path godot --script tests/rules.gd

var failed := 0
var count := 0


func ok(cond: bool, what: String) -> void:
	count += 1
	if not cond:
		failed += 1
		printerr("FAIL: ", what)


func _init() -> void:
	Save.path = "user://test_save_%d.dat" % OS.get_process_id()
	rng_and_map()
	ammo()
	wagers()
	relics_and_odds()
	saves()
	content()
	muzzle()
	print("%d checks, %d failed" % [count, failed])
	quit(1 if failed else 0)


func rng_and_map() -> void:
	var a := RunState.create("abc")
	var b := RunState.create("abc")
	ok(a.map == b.map and a.cylinder == b.cylinder, "same seed gives the same map and cylinder")
	ok(a.map != RunState.create("abd").map, "different seed gives a different map")
	b.rng("shop").randf()
	ok(a.rng("loot").randf() == b.rng("loot").randf(), "streams are independent")
	var r := RunState.from_dict(bytes_to_var(var_to_bytes(a.to_dict())))
	ok(r.rng("loot").randf() == a.rng("loot").randf(), "restore resumes the exact next value")
	for i in 200:
		var m := RunState.create("map%d" % i).map
		var parents := {}
		ok(m.size() == Data.MAP_ROWS * Data.MAP_COLS + 1, "map size")
		for n in m:
			for j in n.next:
				parents[j] = true
				ok(m[j].row == n.row + 1, "links go up one row")
			ok(n.next.is_empty() or n.next.any(func(j): return m[j].type != "Danger"), "a non-Danger route always exists")
		ok(parents.size() == m.size() - Data.MAP_COLS, "every node is reachable")


func ammo() -> void:
	var r := RunState.create("ammo")
	ok(r.cylinder.size() == 6 and r.reserve == 30, "first load comes out of reserve")
	for i in 6:
		ok(r.fire() != "", "fires while loaded")
	ok(r.fire() == "", "empty cylinder cannot fire")
	r.reserve = 4
	r.reload()
	ok(r.cylinder.size() == 4 and r.reserve == 0, "reload takes only what is left")
	r.reload()
	ok(r.reserve == 0 and r.cylinder.size() == 4, "reserve never goes negative")
	r.add_ammo(999)
	ok(r.reserve == Data.REVOLVER.max_reserve, "pickups respect the cap")
	r.reserve = 20
	r.spin_russian()
	ok(r.reserve == 24 and r.cylinder.count("skull") == 1 and r.cylinder.count("hot") == 5, "roulette returns loaded rounds and hides one skull")
	r.fire()
	r.spin_russian()
	ok(r.reserve == 24, "re-spinning does not mint ammo")
	r.reload()
	ok(not r.russian and not "skull" in r.cylinder and r.reserve == 18, "reloading walks away from the skull")


func wagers() -> void:
	var r := RunState.create("wager")
	r.chips = 100
	var o := r.make_offer("danger")
	ok(r.accept(o) and r.chips == 100 - o.stake, "accepting takes the stake")
	ok(not r.accept(o) and r.chips == 100 - o.stake, "an offer cannot be accepted twice")
	ok(r.wager_event("clear")[0][1] and r.chips == 100 - o.stake + o.payout and r.streak == 1, "win pays once and builds streak")
	ok(r.wager_event("clear").is_empty(), "a settled wager cannot settle again")
	var hits := {"title": "t", "tier": "high", "cond": "hits", "limit": 2, "hits": 0, "stake": 10, "payout": 30, "open": true, "curse": 1}
	r.streak = 6
	r.accept(hits)
	ok(r.wager_event("hit").is_empty() and r.wager_event("hit").is_empty(), "hits within the limit are fine")
	ok(r.wager_event("hit") == [[hits, false]] and r.streak == 0 and r.curses == 1, "one hit too many loses, resets streak and curses")
	r.accept({"tier": "low", "cond": "time", "secs": 1.0, "left": 1.0, "stake": 5, "payout": 9, "open": true})
	ok(r.wager_tick(0.5).is_empty() and not r.wager_tick(0.6)[0][1], "time runs out")
	r.accept({"tier": "low", "cond": "dash", "stake": 5, "payout": 9, "open": true})
	ok(not r.wager_event("dash")[0][1], "dashing breaks a no-dash wager")
	r.accept({"tier": "medium", "cond": "elite", "secs": 9.0, "left": 9.0, "stake": 5, "payout": 9, "open": true})
	ok(r.wager_event("elite_dead")[0][1], "killing the elite wins the bounty")
	r.chips = 0
	ok(r.make_offer("danger").is_empty(), "no offer when broke")
	ok(not r.spend(1) and not r.spend(-5) and r.chips == 0, "Chips never go negative and cannot be minted by spending")
	for tier in ["low", "medium", "high", "all_in"]:
		for s in 12:
			var after := RunState.streak_after_loss(s, tier)
			ok(after >= 0 and after <= s, "losing never raises the streak")
	r.chips = 99999
	r.streak = 9
	for i in 60:
		var big := r.make_offer("room")
		ok(big.stake <= (Data.ALL_IN_LIMIT if big.id == "all_in" else Data.TABLE_LIMIT), "table limit holds")
	r.streak = 3
	ok(r.payout_mult() == 1.25, "streak 3 raises payouts")
	r.chips = 100
	r.streak = 4
	var ids := {}
	for i in 60:
		ids[r.make_offer("room").id] = true
	ok(not ids.has("all_in"), "All In is locked below streak 5")
	r.streak = 5
	for i in 60:
		ids[r.make_offer("room").id] = true
	ok(ids.has("all_in"), "All In unlocks at streak 5")


func relics_and_odds() -> void:
	var r := RunState.create("relic")
	var base := r.odds(0.5)
	ok(is_equal_approx(base.final, base.base + base.luck), "shown odds add up")
	ok(r.odds(5.0).final == 0.95 and r.odds(-5.0).final == 0.05, "odds are clamped")
	r.curses = 99
	ok(r.luck() == 0, "luck floors at 0")
	r.curses = 0
	r.relics = ["dead_mans_hand"]
	r.hp = 20
	ok(r.luck() == 35 and r.damage_mult() == 1.4, "Dead Man's Hand works at low HP")
	r.streak = 4
	r.record_loss("low", 10)
	ok(r.streak == 0, "Dead Man's Hand wipes streak")
	r.relics = ["insurance"]
	r.chips = 0
	r.record_loss("low", 11)
	ok(r.chips == 5, "Insurance refunds half")
	r.relics = ["blood_dividend"]
	r.hp = 5
	r.chips = 50
	r.streak = 0
	r.accept(r.make_offer("danger"))
	ok(r.hp == 1 and r.payout_mult() == 1.5, "Blood Dividend costs HP but never kills")
	r.relics = ["marked_chamber"]
	r.cylinder = []
	r.reload()
	ok(r.cylinder[-1] == "green", "Marked Chamber")
	r.relics = Data.RELICS.keys()
	ok(r.roll_relics(2).is_empty(), "no duplicate relics")
	r.relics = []
	var wins := 0
	for i in 2000:
		wins += int(r.double_or_nothing())
	ok(absf(wins / 2000.0 - r.odds(0.5).final) < 0.04, "simulated odds match the displayed odds")


func saves() -> void:
	ok(Save.load_all() == "" and Save.meta.soul == 0, "fresh save")
	var r := RunState.create("save", {"hp": 2, "chips": 1})
	ok(r.max_hp == 110 and r.chips == 80, "upgrades apply")
	r.chips = 400
	r.relics = ["insurance"]
	r.streak = 3
	r.node = 17
	r.cleared = true
	ok(Save.checkpoint(r), "checkpoint writes")
	Save.load_all()
	var back := RunState.from_dict(Save.run)
	ok(back != null and back.to_dict() == r.to_dict(), "a run survives a restart unchanged")
	ok(back.at_cage() and back.soul_payout(false) == 50 and back.soul_payout(true) == 10, "cash-out beats dying")
	var stale := RunState.from_dict(Save.run)
	ok(Save.settle(back, false) == 50 and Save.meta.soul == 50, "settlement pays")
	ok(Save.settle(stale, false) == -1 and Save.meta.soul == 50, "the same run cannot settle twice")
	Save.load_all()
	ok(Save.run.is_empty() and Save.meta.soul == 50 and Save.meta.scores.size() == 1, "settlement persists and clears the run")
	ok(Save.buy("chips") and Save.meta.soul == 30 and Save.upgrade_cost("chips") == 40, "upgrades cost Soul Chips")
	ok(RunState.from_dict({"id": "x"}) == null, "an incomplete run is refused")
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_32(0x47424554)
	f.store_var({"version": 99, "meta": {}, "run": {}})
	f.close()
	ok(Save.load_all() != "" and not Save.write(), "a newer save is never overwritten")
	f = FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string("garbage garbage garbage")
	f.close()
	ok(Save.load_all() != "" and Save.meta.soul == 0 and not Save.locked, "a damaged save is set aside")
	ok(Save.write(), "and play continues")
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(Save.path.get_file()):
			DirAccess.remove_absolute("user://" + name)


func content() -> void:
	for id in Data.ENEMIES:
		for a in Data.ENEMIES[id].attacks + Data.ENEMIES[id].get("phase2", []):
			ok(Data.ATTACKS.has(a) and Data.ATTACKS[a].tele >= 0.5, "%s: %s exists and telegraphs" % [id, a])
	for who in ["luciano", "valerie", "buster", "silas", "roxanne"] + Data.ENEMIES.values().map(func(e): return e.sprite):
		var sheet: Texture2D = load("res://art/sprites/%s.png" % who)
		ok(sheet != null and sheet.get_width() == sheet.get_height() and sheet.get_width() % Data.SHEET == 0, "sprite sheet " + who)
		var im := sheet.get_image()
		var n := im.get_width() / Data.SHEET
		for a in Data.ANIMS:
			for i in Data.ANIMS[a][1]:
				ok(im.get_region(Rect2i(i * n, Data.ANIMS[a][0] * n, n, n)).get_used_rect().has_area(), "%s %s frame %d is drawn" % [who, a, i])
	for id in Data.ENEMIES:
		for big in ([false] if Data.ENEMIES[id].has("boss") else [false, true]):
			var e: Enemy = load("res://enemy.tscn").instantiate()
			e.def = Data.ENEMIES[id]
			e.elite = big
			e.body = e.get_node("Body")
			e._ready()
			var foot: float = e.body.position.y + (e.body.texture.get_height() / Data.SHEET / 2.0 - 3.0) * e.body.scale.y
			ok(absf(foot - 6.0 * e._size) < 0.1 and absf(e.body.position.y) < 24.0, id + " stands on its shadow")
			e.free()
	var atlas: TileSetAtlasSource = load("res://art/floors.tres").get_source(0)
	var art: Image = load("res://art/floors.png").get_image()
	for f in Data.FLOORS.size():
		for t in Game.LAMP:  # walls, shut door and cover block; floor and the open door don't
			var solid: bool = t >= Game.WALL and t != Game.DOOR_OPEN
			ok((atlas.get_tile_data(Vector2i(t, f), 0).get_collision_polygons_count(0) > 0) == solid, "floor %d tile %d blocks movement: %s" % [f, t, solid])
		for x in 4 * 16:  # attack warnings are red, so the ground must not be
			for y in 16:
				var c := art.get_pixel(x, f * 16 + y)
				ok(c.r - maxf(c.g, c.b) < 0.26, "floor %d ground is not warning red at %d, %d" % [f, x, y])
	for id in Data.ENEMIES:
		if Data.ENEMIES[id].has("boss"):
			for m in ["enter", "half", "dead"]:
				ok(Data.ENEMIES[id].get("lines", {}).get(m, "") != "", "%s has a line for: %s" % [id, m])
	for f in ["ui.gd", "game.gd"]:
		for hit in RegEx.create_from_string('Data\\.line\\("(\\w+)"').search_all(FileAccess.get_file_as_string("res://" + f)):
			ok(Data.LINES.has(hit.get_string(1)), "House line exists: " + hit.get_string(1))
	for k in ["first", "back_dead", "back_cash", "died", "cashed"]:
		ok(not Data.LINES[k].is_empty(), "House line exists: " + k)
	for id in Data.RELICS:
		ok(ResourceLoader.exists("res://art/icons/%s.png" % Data.RELICS[id].icon), "relic icon " + id)
	for t in Data.ROOMS:
		ok(ResourceLoader.exists("res://art/icons/%s.png" % Data.ROOMS[t].icon), "room icon " + t)
	var ids := {}
	for w in Data.WAGERS:
		ok(not ids.has(w.id) and w.cond in ["hits", "time", "dash", "elite"] and w.mult > 1.0, "wager " + w.id)
		ids[w.id] = true


## Pressed against a wall or cover on any side, at any angle, shots start in the open and on the aim line.
func muzzle() -> void:
	var p: Player = load("res://player.tscn").instantiate()
	p.body = p.get_node("Body")
	p.gun = p.get_node("Gun")
	p.game = Game.new()
	var mid := p.game.center(Vector2i(10, 10))
	for wall: Vector2i in [Vector2i(9, 10), Vector2i(11, 10), Vector2i(10, 9), Vector2i(10, 11), Vector2i(9, 9), Vector2i(11, 9), Vector2i(9, 11), Vector2i(11, 11), Vector2i(20, 20)]:
		p.game._solid = {wall: true}
		p.position = mid + Vector2(wall - Vector2i(10, 10)).limit_length(1.5) * 2.9 if wall.x < 20 else mid
		for i in 72:
			var target := p.position + Vector2.from_angle(TAU * i / 72.0) * 60.0
			p._point_at(target)
			var m := p.muzzle()
			ok(not p.game.is_solid(m), "muzzle clear of wall %s at %d degrees" % [wall, i * 5])
			ok(absf((target - m).cross(p.aim)) < 0.01, "shot crosses the cursor beside %s at %d degrees" % [wall, i * 5])
			ok(wall.x < 20 or absf(m.distance_to(p.position + p.gun.position) - Player.BARREL) < 0.01, "in the open, shots leave the end of the barrel")
	var foe: Enemy = load("res://enemy.tscn").instantiate()
	p.game.enemies = [foe]
	p.game._solid = {}
	for i in 72:
		foe.position = p.position + Vector2.from_angle(TAU * i / 72.0) * 9.0
		p._point_at(foe.position)
		var first := p.muzzle() + p.aim * Data.REVOLVER.speed / 60.0  # bullets move once before they can hit
		ok(first.distance_to(foe.position) < foe.radius + 2.5, "point blank shot lands at %d degrees" % (i * 5))
	foe.free()
	p.game.free()
	p.free()
