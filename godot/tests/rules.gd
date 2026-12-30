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
	pot()
	twists()
	drinks_and_fountain()
	stages()
	relics_and_odds()
	saves()
	content()
	heroes()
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
	var o := r.make_offer("boss")
	ok(r.accept(o) and r.chips == 100 - o.stake, "accepting takes the stake")
	ok(not r.accept(o) and r.chips == 100 - o.stake, "an offer cannot be accepted twice")
	ok(r.wager_event("clear")[0][1] and r.chips == 100 - o.stake + o.payout and r.streak == 1, "win pays once and builds streak")
	ok(r.wager_event("clear").is_empty(), "a settled wager cannot settle again")
	var hits := {"title": "t", "tier": "high", "cond": "hits", "limit": 2, "hits": 0, "stake": 10, "payout": 30, "open": true}
	r.streak = 6
	r.accept(hits)
	ok(r.wager_event("hit").is_empty() and r.wager_event("hit").is_empty(), "hits within the limit are fine")
	ok(r.wager_event("hit") == [[hits, false]] and r.streak == 0 and r.misfortune == 1, "one hit too many loses, resets streak and counts as misfortune")
	r.accept({"tier": "low", "cond": "time", "secs": 1.0, "left": 1.0, "stake": 5, "payout": 9, "open": true})
	ok(r.wager_tick(0.5).is_empty() and not r.wager_tick(0.6)[0][1], "time runs out")
	r.accept({"tier": "medium", "cond": "elite", "secs": 9.0, "left": 9.0, "stake": 5, "payout": 9, "open": true})
	ok(r.wager_event("elite_dead")[0][1], "killing the elite wins the bounty")
	r.chips = 0
	ok(r.make_offer("boss").is_empty(), "no offer when broke")
	ok(not r.spend(1) and not r.spend(-5) and r.chips == 0, "Chips never go negative and cannot be minted by spending")
	for tier in ["low", "medium", "high", "all_in"]:
		for s in 12:
			var after := RunState.streak_after_loss(s, tier)
			ok(after >= 0 and after <= s, "losing never raises the streak")
	r.chips = 99999
	r.streak = 9
	for i in 60:
		var big := r.make_offer(["room", "boss", "elite"][i % 3])
		ok(big.stake <= (Data.ALL_IN_LIMIT if big.id == "all_in" else Data.TABLE_LIMIT), "table limit holds")
	r.streak = 3
	ok(r.payout_mult() == 1.25, "streak 3 raises payouts")
	r.chips = 100
	r.streak = 4
	ok(r.make_offer("room").is_empty(), "All In is locked below streak 5")
	r.streak = 5
	ok(r.make_offer("room").id == "all_in", "All In unlocks at streak 5")


func pot() -> void:
	var r := RunState.create("pot")
	var chips := r.chips
	r.start_stage(0)
	ok(r.pot == 0 and not r.get_up(), "an empty pot does not save you")
	r.fight_won(15)
	ok(r.pot == 15 and r.chips == chips, "a won fight feeds the pot, not your purse")
	r.next_twist = "half_ammo"
	var rounds := r.cylinder.size() + r.reserve
	r.let_it_ride()
	ok(r.pot == 30 and r.pot_value() == 15, "riding doubles the pot, but the half is not yours until you win")
	ok(r.mag() == 3 and r.cylinder.size() == 3 and r.cylinder.size() + r.reserve == rounds, "half ammo empties half the cylinder and loses no rounds")
	r.cylinder = []
	r.reload()
	ok(r.cylinder.size() == 3, "and reloads fill half")
	r.cylinder = []
	r.spin_russian()
	ok(r.cylinder.size() == 3 and r.cylinder.count("skull") == 1, "Russian Roulette is halved too")
	r.fight_won(15)
	ok(r.pot == 45 and r.pot_value() == 45 and r.twist == "" and r.mag() == 6, "winning ends the twist and makes the whole pot real")
	ok(r.bank() == 45 and r.pot == 0 and r.chips == chips + 45 and r.bank() == 0, "banking pays once")
	r.fight_won(20)
	r.next_twist = "no_dash"
	r.let_it_ride()
	ok(r.bank() == 20, "walking out on a ride pays the half you had")
	r.fight_won(20)
	r.hp = 0
	ok(r.get_up() and r.pot == 0 and r.hp == int(r.max_hp * 0.35) and r.chips == chips + 65, "a fall costs the pot and some health, never your Chips")
	r.hp = 0
	ok(not r.get_up() and r.hp == 0, "the second fall ends it")
	r.start_stage(r.map.size() - 1)
	ok(r.pot == Data.POT.Boss, "the House starts the pot for a boss")
	r.start_stage(1)
	ok(r.pot == 0 and r.path == [0, r.map.size() - 1, 1], "a pot never follows you into another stage")
	r.map[2].type = "Danger"
	r.start_stage(2)
	ok(r.pot == Data.POT.Danger and r.twist != "", "a Danger stage starts with a pot and a twist")
	for t in r.path:
		ok(not r.to_dict().has("pot"), "the pot is not saved")


## A ride is a bet: winning and losing one count like any other, and three relics work on it.
func twists() -> void:
	var r := RunState.create("ride")
	r.start_stage(0)
	r.fight_won(20)
	r.next_twist = "no_dash"
	r.streak = 2
	r.let_it_ride()
	r.fight_won(0)
	ok(r.streak == 3 and r.pot == 40, "a won ride builds the streak")
	r.relics = ["insurance"]
	r.let_it_ride()
	var chips := r.chips
	r.hp = 0
	ok(r.get_up() and r.streak == 1 and r.misfortune == 1 and r.chips == chips + 20, "a lost ride halves the streak, adds misfortune, and Insurance pays half of what was staked")
	r.fight_won(10)
	r.relics = ["blood_dividend"]
	r.hp = 5
	r.let_it_ride()
	ok(r.pot == 30 and r.pot_value() == 10 and r.hp == 1, "Blood Dividend triples the pot for health")
	r.relics = []
	ok(r.bank() == 10, "and walking out still pays only what was there")
	r.fight_won(10)
	r.cylinder = ["red", "red", "red"]
	r.reserve = 20
	r.next_twist = "bad_round"
	r.let_it_ride()
	ok(r.cylinder.count("skull") == 1, "one bad round goes in")
	r.reload()
	ok(r.cylinder.size() == 6 and r.cylinder.count("skull") == 1 and r.reserve == 16, "a reload tosses it and hides another")
	r.fight_won(0)
	ok(not "skull" in r.cylinder and r.cylinder.size() == 5 and r.reserve == 17, "and it leaves with the twist")
	for t in Data.TWISTS:
		ok(("Next: %s." % Data.TWISTS[t].name).length() <= 21 and Data.TWISTS[t].text.length() <= 21, "%s fits beside the circles" % t)


func drinks_and_fountain() -> void:
	var r := RunState.create("bar")
	r.start_stage(0)
	r.sip("whiskey")
	ok(is_equal_approx(r.damage_mult(), 1.3), "whiskey hits harder")
	r.sip("champagne")
	ok(r.damage_mult() == 1.0 and r.luck() == Data.PLAYER.luck + 15, "a new drink replaces the old")
	for i in Data.DRINK_ROOMS:
		ok(r.drink_id == "champagne", "a drink lasts its rooms")
		r.fight_won(0)
	ok(r.drink_id == "" and r.drink == 0 and r.luck() == Data.PLAYER.luck, "and then wears off")
	ok(r.add_armor() and r.add_armor() and not r.add_armor() and r.armor == 2, "two markers at most")
	for i in 5:
		r.record_loss("low", 0)
	ok(r.misfortune == 3 and r.give_misfortune() == 15 and r.luck() == Data.PLAYER.luck + 15 and r.misfortune == 0, "the fountain trades misfortune for Luck, up to three")
	r.chips = 19
	ok(r.toss() == "" and r.chips == 19, "no toss without the Chips")
	var got := {}
	for i in 4000:
		r.chips = 20
		r.armor = 0
		r.cursed = false
		var what := r.toss()
		got[what] = got.get(what, 0) + 1
		ok(r.chips == (60 if what == "chips" else 0) and r.armor == int(what == "armor") and r.cursed == (what == "curse"), "a toss costs 20 and gives what it says: " + what)
	for what in Data.FOUNTAIN.odds:
		ok(absf(got[what] / 40.0 - Data.FOUNTAIN.odds[what]) < 3.0, "the fountain's shown odds are real: " + what)
	r.armor = 2
	for i in 60:
		r.chips = 20
		ok(r.toss() != "armor" and r.armor == 2, "a marker you cannot hold turns into Chips")
	r.pot = 0
	r.cursed = true
	ok(RunState.from_dict(r.to_dict()).cursed, "a curse is saved")
	r.start_fight()
	ok(r.twist != "" and r.fight_won(15) == 0 and r.pot == 0 and not r.cursed and r.twist == "", "a curse twists one fight, which pays nothing, and is gone")
	r.start_fight()
	ok(r.twist == "" and r.fight_won(15) == 15, "the next one is normal")
	r.node = r.map.size() - 1
	for i in 60:
		r.cursed = true
		r.twist = ""
		r.start_fight()
		ok(r.twist != "crowd", "there is only one boss")


## Every room of every layout can be walked to, on every floor, and nothing important sits in the furniture.
func stages() -> void:
	var g: Game = load("res://main.tscn").instantiate()
	for n in ["tiles:Tiles", "shade:Shade", "ground:Ground", "layer:Things", "player:Player", "bullets:Bullets", "camera:Camera", "ui:UI"]:
		g.set(n.get_slice(":", 0), g.get_node(n.get_slice(":", 1)))
	g.ui.game = g
	g.ui._toasts = VBoxContainer.new()
	g.ui._speech = VBoxContainer.new()
	g.ui._theme = Theme.new()
	g.tiles.tile_set = Game._tileset()
	g.shade.tile_set = g.tiles.tile_set
	root.add_child(g.ui._toasts)
	root.add_child(g.ui._speech)
	g.run = RunState.create("stages")
	for type in ["Normal", "Shop", "Treasure", "Boss"]:
		for depth in Data.FLOORS.size():
			g.run.depth = depth
			g.room_type = type
			g._voices = []
			g.build_stage(type)
			var spots := [g.plan.exit, g.plan.start]
			if g.plan.has("chest"):
				spots.append(g.plan.chest + Vector2(17, 38))
			for t in g.things:
				spots.append(t.pos + Vector2(0, 8))
				ok(t.pos.distance_to(g.center(g._open_cell(t.pos + Vector2(0, 8)))) < 22.0, "%s: %s is within reach" % [type, t.text])
			for id in g.rooms:
				var r: Dictionary = g.rooms[id]
				spots.append(r.rect.position + r.rect.size * Vector2(0.5, 0.9))
				ok(r.kind != "fight" or type == "Boss" or r.doors.size() % 3 == 0 and r.doors.size() > 0, "%s has doors to shut" % id)
				if r.has("at"):
					for side in [-1, 1]:
						spots.append(r.at + Vector2(r.dx * side, -6))
						ok(not g.is_solid(spots[-1]), "%s circle is clear on floor %d" % [id, depth])
			for p: Vector2 in spots:
				var path := g._paths.get_id_path(g._open_cell(g.plan.start), g._open_cell(p))
				ok(not path.is_empty() and g.center(path[-1]).distance_to(p) < 24.0, "%s floor %d: %s can be reached" % [type, depth, p])
	g.run.armor = Data.MAX_ARMOR
	g.things.clear()
	g._drop_drink(Vector2(240, 130))
	g._drop_armor(Vector2(300, 130))
	for t in g.things.duplicate():
		t.use.call()
	ok(g.run.drink == Data.DRINK_ROOMS and g.things.size() == 1, "a drink on the floor is used up; a marker you cannot hold stays")
	g.run.armor = 0
	g.things[0].use.call()
	ok(g.run.armor == 1 and g.things.is_empty(), "and can be taken later, once")
	g.ui._toasts.free()
	g.ui._speech.free()
	g.free()


func relics_and_odds() -> void:
	var r := RunState.create("relic")
	var base := r.odds(0.5)
	ok(is_equal_approx(base.final, base.base + base.luck), "shown odds add up")
	ok(r.odds(5.0).final == 0.95 and r.odds(-5.0).final == 0.05, "odds are clamped")
	r.luck_bonus = -99
	ok(r.luck() == 0, "luck floors at 0")
	r.luck_bonus = 0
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
	r.accept(r.make_offer("boss"))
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
	r.node = 5  # second column: the first cage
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
	old_saves()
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


## A version 1 file, as the 20-row map wrote it: nothing carried is lost, and it lands about as far along.
func old_saves() -> void:
	var meta := Save.meta.duplicate(true)
	for node in [-1, 0, 19, 39, 59, 79, 80]:
		var r := RunState.create("old")
		r.chips = 321
		r.relics = ["insurance"]
		r.hp = 44
		r.depth = 2
		r.rng("loot").randf()
		var d := r.to_dict()
		for f in ["path", "armor", "drink", "drink_id", "luck_bonus", "misfortune", "cursed"]:
			d.erase(f)
		d.curses = 2
		d.map = []
		for i in 80:
			d.map.append({"type": "Normal", "row": i / 4, "next": [mini(i + 4, 80)]})
		d.map.append({"type": "Boss", "row": 20, "next": []})
		d.node = node
		var f := FileAccess.open(Save.path, FileAccess.WRITE)
		f.store_32(0x47424554)
		f.store_var({"version": 1, "meta": meta, "run": d})
		f.close()
		ok(Save.load_all() != "" and Save.meta.soul == meta.soul, "an old save says what changed and keeps its Soul Chips")
		var back := RunState.from_dict(Save.run)
		ok(back != null and back.id == r.id and back.chips == 321 and back.hp == 44 and back.depth == 2 and back.relics == ["insurance"] and back.luck_bonus == -10, "an old run keeps everything carried")
		ok(back.map.size() == Data.MAP_COLS * Data.MAP_ROWS + 1 and not back.reachable().is_empty() or node == 80 and back.map[back.node].type == "Boss", "and stands on the new map")
		ok(node < 0 and back.node == -1 or node >= 0 and back.cages_passed() >= mini(2 * 4 + 3, 2 * 4 + (node / 4 + 1) / 5), "with the cages it had passed")
		ok(back.rng("loot").randf() == r.rng("loot").randf(), "and the same luck ahead")
	var r := RunState.create("two")
	r.offers = {0: {"id": "cement_shoes"}}
	var d := r.to_dict()
	for f in ["drink_id", "luck_bonus", "misfortune", "cursed"]:
		d.erase(f)
	d.curses = 1
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_32(0x47424554)
	f.store_var({"version": 2, "meta": meta, "run": d})
	f.close()
	Save.load_all()
	var back := RunState.from_dict(Save.run)
	ok(back != null and back.map == r.map and back.luck_bonus == -5 and back.offers.is_empty(), "a version 2 run carries on where it was")
	Save.meta = meta


func content() -> void:
	for id in Data.ENEMIES:
		for a in Data.ENEMIES[id].attacks + Data.ENEMIES[id].get("phase2", []):
			ok(Data.ATTACKS.has(a) and Data.ATTACKS[a].tele >= 0.5, "%s: %s exists and telegraphs" % [id, a])
	for who in Data.ENEMIES.values().map(func(e): return e.sprite).filter(func(s): return not Data.Foes.ALL.has(s)):  # redrawn figures are checked below
		var sheet: Texture2D = load("res://art/sprites/%s.png" % who)
		ok(sheet != null and sheet.get_width() == sheet.get_height() and sheet.get_width() % Data.SHEET == 0, "sprite sheet " + who)
		var im := sheet.get_image()
		var n := im.get_width() / Data.SHEET
		for a in Data.ANIMS:
			for i in Data.ANIMS[a][1]:
				ok(im.get_region(Rect2i(i * n, Data.ANIMS[a][0] * n, n, n)).get_used_rect().has_area(), "%s %s frame %d is drawn" % [who, a, i])
	var frames := 0
	for a in Player.Art.ANIMS.values():
		ok(a[0] == frames, "Luciano's animations follow on")
		frames += a[1]
	ok(frames == Player.Art.SHOULDER.size() and frames <= Player.Art.COLS * Player.Art.ROWS, "every frame of Luciano has a shoulder")
	for who in Data.Foes.ALL:
		var next := 0
		for a in Data.ANIMS:
			var f: Array = Data.Foes.ALL[who].anims[a]
			ok(Data.frame(a, 0.0, who) == f[0] and Data.frame(a, 1.0, who) == f[0] + f[1].size() - 1, "%s %s plays from first frame to last" % [who, a])
			next += f[1].size()
		ok(next <= Data.Foes.COLS * Data.Foes.ALL[who].rows, who + " fits its sheet")
	for id in Data.ENEMIES:
		for big in ([false] if Data.ENEMIES[id].has("boss") else [false, true]):
			var e: Enemy = load("res://enemy.tscn").instantiate()
			e.def = Data.ENEMIES[id]
			e.elite = big
			e.body = e.get_node("Body")
			e._ready()
			if Data.Foes.ALL.has(e.def.sprite):
				ok(-e.body.offset == Data.Foes.ALL[e.def.sprite].origin and e.body.position.y == Enemy.GROUND, id + " stands on the ground")
				ok(e.gap(Vector2(0, -24)) == 0.0 and e.gap(Vector2(60, -24)) == 60.0, id + " can be shot in the chest, not beside it")
				e.free()
				continue
			var foot: float = e.body.position.y + (e.body.texture.get_height() / Data.SHEET / 2.0 - 3.0) * e.body.scale.y
			ok(absf(foot - 6.0 * e._size) < 0.1 and absf(e.body.position.y) < 24.0, id + " stands on its shadow")
			e.free()
	var atlas: TileSetAtlasSource = Game._tileset().get_source(0)
	var art := Data.house("tiles").get_image()
	for y in Game.SHADE + 1:
		for x in (1 if y == Game.SHADE else 6):
			var solid: bool = y >= Game.WALL_TOP and y != Game.SHADE
			ok((atlas.get_tile_data(Vector2i(x, y), 0).get_collision_polygons_count(0) > 0) == solid, "tile %d, %d blocks movement: %s" % [x, y, solid])
	for x in 6 * 16:  # attack warnings are red, so the ground must not be
		for y in Game.WALL_TOP * 16:
			var c := art.get_pixel(x, y)
			ok(c.r - maxf(c.g, c.b) < 0.26, "ground is not warning red at %d, %d" % [x, y])
	var colors := {Data.INK: true}
	for ramp in Data.PAL.values():
		for c in ramp:
			colors[c] = true
	for name in DirAccess.get_files_at("res://art/house"):
		if name.ends_with(".png") and name != "route_dark.png":
			var im: Image = load("res://art/house/" + name).get_image()
			var stray := 0
			for x in im.get_width():
				for y in im.get_height():
					var c := im.get_pixel(x, y)
					stray += int(c.a > 0.0 and not colors.has(Color(c, 1.0))) + int(c.a > 0.0 and c.a < 1.0 and name != "tiles.png")
			ok(stray == 0 or name == "tiles.png" and stray == 80, "%s: hard edges, approved palette (%d stray)" % [name, stray])
	for f in Data.FLOORS:
		for st in Data.STAGES.values():
			for c in st.carpets:
				ok(ResourceLoader.exists("res://art/house/carpet_%s_%dx%d.png" % [f.ramp, c.size.x, c.size.y]), "carpet for " + f.name)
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
		ok(Data.ROOMS[t].info.size() == 2 and (t == "Boss" or GameUI.CHIP.has(t)), "map entry " + t)
	var ids := {}
	for w in Data.WAGERS:
		ok(not ids.has(w.id) and w.cond in ["hits", "elite"] and w.mult > 1.0, "wager " + w.id)
		ids[w.id] = true


## Every hero's moves are drawn, land inside their own animation, and pay by their own odds.
func heroes() -> void:
	for who: String in Data.HEROES:
		var r := RunState.create("seat", {}, who)
		ok(r.max_hp == Data.HEROES[who].hp and RunState.from_dict(r.to_dict()).who == who, who + " survives a checkpoint")
		ok(Data.portrait(who) != null, who + " has a portrait")
		if who == "luciano":
			continue
		ok(not r.twists().any(func(t): return t in Data.GUN_ONLY) and not r.roll_relics(9).any(func(t): return t in Data.GUN_ONLY), who + " is never offered gun relics or twists")
		var f := Data.figure(who)
		var next := 0
		for a in f.anims:
			ok(f.anims[a][0] == next, "%s %s follows on" % [who, a])
			next += f.anims[a][1].size()
		ok(next <= Hero.Art.COLS * f.rows, who + " fits the sheet")
		var moves: Dictionary = Data.HEROES[who].moves
		for m: String in moves:
			if m == "heavy":
				ok(moves.has(moves.heavy), who + " has a right click")
				continue
			var hits: Array = moves[m].get("hits", [])
			ok(f.anims.has(m) and hits.all(func(h): return h < f.anims[m][1].size()), "%s %s lands inside its animation" % [who, m])
			if moves[m].has("next") and hits.size():
				var t: float = f.anims[m][1].slice(0, hits[-1]).reduce(func(a, b): return a + b, 0) / 1000.0
				ok(moves[m].next > t, "%s %s cannot be cut short before it lands" % [who, m])
	var run := RunState.create("reels", {}, "buster")
	var seen := {}
	for i in 2000:
		var face := Hero.reel(run, false)
		seen[face] = seen.get(face, 0) + 1
		ok(Hero.reel(run, true) != "bust", "Max Bet never busts")
	ok(seen.size() == 4 and seen.cherry > seen.gem and seen.gem > seen.seven, "the reels favour the small wins")
	ok(Hero.roll_mult(2, 4) < 0.3 and Hero.roll_mult(8, 4) == 8 / 7.0 * 2.0, "a grudge is only spent on a good roll")
	var p: Player = load("res://player.tscn").instantiate()
	p.game = Game.new()
	p.game.run = RunState.create("table", {}, "roxanne")
	p.game.ui = GameUI.new()
	p.game.ui.game = p.game
	var h := Hero.new()
	h.p = p
	h.who = "roxanne"
	h.def = Data.HEROES.roxanne
	p.aim = Vector2.RIGHT
	h.blocking = true
	for id: String in ["valerie", "buster", "silas", "roxanne"]:
		h.who = id
		h.def = Data.HEROES[id]
		for i in 12:
			h.thrown = i
			h._roll_next()
			var up := h.upcoming()
			ok(up[0].all(func(c): return c >= 0 and c < 16) and up[1] <= up[2], id + " shows a real cell and no more pips than there are")
			ok(id != "valerie" or (up[0][0] == 4) == ((i + 1) % 5 == 0), "the Joker shows when it is next")
	ok(h.guard(10, Vector2(-50, 0)) == 10 and h.count == 0, "nothing is blocked from behind")
	p.hero = h
	p._point_at(Vector2(90, 0))
	h.start("attack")
	p._point_at(Vector2(-90, 0))
	ok(p.aim.x > 0.9, "a swing keeps its aim")
	h.start("attack")
	ok(p.aim.x < -0.9, "the next swing of a held button turns to the cursor")
	ok(h.save() and not h.save(), "insurance pays once")
	h.free()
	p.game.ui.free()
	p.game.free()
	p.free()


## Pressed against a wall or cover on any side, at any angle, shots start in the open and on the aim line.
func muzzle() -> void:
	var p: Player = load("res://player.tscn").instantiate()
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
			ok(wall.x < 20 or absf(m.distance_to(p.position + p.hand()) - Player.BARREL) < 0.01, "in the open, shots leave the end of the barrel")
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
