extends SceneTree
## Bot that plays the real scene: godot --path godot --script tests/play.gd --fixed-fps 60 -- seed=x [from=row] [until=row] [shots=<dir>] [god] [cash]
## Presses real input actions and real buttons. Fails if it stalls or never settles a run.

var game: Game
var args := {}
var frame := 0
var idle := 0
var shots := 0
var seen := {}
var last := ""
var finished := false
var held := false
var jumped := false
var before := {}  # checkpoint taken just before quitting to the lounge


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Save.path = "user://test_play_%d.dat" % OS.get_process_id()
	game = load("res://main.tscn").instantiate()
	root.add_child.call_deferred(game)
	physics_frame.connect(_tick)


func shot(name: String) -> void:
	if args.has("shots") and not seen.has(name):
		seen[name] = true
		held = true  # hold the screen until it has been captured
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args.shots, name])
		held = false


func press(node: Node, prefix: String) -> bool:
	for b in node.find_children("*", "Button", true, false):
		if b.text.begins_with(prefix) and not b.disabled and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false


func act(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event.call_deferred(e)


func _tick() -> void:
	if finished or held or not game.is_node_ready():
		return
	frame += 1
	idle += 1
	if idle > 60 * 90 or frame > 60 * 60 * 12:
		done("STALLED at %s foes=%s ammo=%s pos=%s vel=%s paused=%s things=%s solids=%s" % [last, game.enemies.map(func(e): return [e.def.sprite, e.position.round(), e.hp, e.state, e.elite, e.get_slide_collision_count()]), [game.run.cylinder, game.run.reserve], game.player.position, game.player.velocity, paused, game.things.map(func(t): return [t.text, t.pos]), game._solid.keys().filter(func(c): return game.center(c).distance_to(game.player.position) < 30)])
		return
	if paused:
		if frame % 20 == 0:
			menus()
		return
	if game.in_room:
		fight()


func note(s: String) -> void:
	if s != last:
		last = s
		idle = 0


func menus() -> void:
	var ui := game.ui
	if is_instance_valid(ui.map_view):
		note("map %d.%d" % [game.run.depth, game.run.node])
		if args.has("from") and not jumped:
			jumped = true
			game.run.node = int(args.from) * Data.MAP_COLS - 1
			game.run.relics = ["split_hand", "marked_chamber"]
			game.open_map()
			return
		if args.has("until") and game.run.node >= 0 and game.run.map[game.run.node].row >= int(args.until):
			done("")
			return
		if before.is_empty() and game.run.node >= 0:
			before = game.run.to_dict()
			press(ui.map_view, "Save and quit")
			return
		if args.has("cash") and press(ui.map_view, "Cash out"):
			seen["cashed"] = true
			return
		shot("map")
		if held:
			return
		if game.run.at_cage() and game.run.map[game.run.node].type == "Boss":
			seen["boss_cleared"] = true
			press(ui.map_view, "Cash out")
			return
		var open := game.run.reachable()
		var want := ["Danger", "Shop", "Treasure", "Elite", "Normal", "Boss"]
		open.sort_custom(func(a, b): return want.find(game.run.map[a].type) < want.find(game.run.map[b].type))
		# Danger is refused when broke, so fall through to the next route on a retry.
		game.choose_node(open[(idle / 20) % open.size()] if idle > 60 else open[0])
	elif is_instance_valid(ui.modal):
		var title: String = ui.modal.find_children("*", "Label", true, false)[0].text
		note("%s %d" % [title, frame / 600])
		shot("modal_" + title.to_lower().replace(" ", "_").replace("!", ""))
		if held:
			return
		if title in ["The House wins", "Cashed out"]:
			done("")
		elif title == "GRAVE BETS!":
			if not before.is_empty():
				Save.load_all()  # as after a real restart
				if not press(ui.modal, "Continue run") or game.run.to_dict() != before:
					done("continuing did not restore the run")
				return
			var box: LineEdit = ui.modal.find_children("*", "LineEdit", true, false)[0]
			box.text = args.get("seed", "bot")
			press(ui.modal, "New run")
		elif not press(ui.modal, "Accept") and not press(ui.modal, "Double") and not press(ui.modal, "Take"):
			press(ui.modal, "Resume")


func fight() -> void:
	var p := game.player
	if args.has("god"):
		game.run.hp = game.run.max_hp
	var dir := Vector2.ZERO
	if game.enemies.is_empty():
		note("leaving %d %d" % [game.run.node, game.things.size()])
		p.aim_override = p.position + Vector2.UP * 50
		Input.action_release("fire")
		var goal: Dictionary = {}
		for t in game.things:
			var wanted: bool = t.text.begins_with("Take") or t.text.begins_with("Open") or (t.has("cost") and t.cost <= game.run.chips - 40 and not t.text.begins_with("Reroll") and not (t.text.begins_with("Heal") and game.run.hp >= game.run.max_hp - 30) and not (t.text.contains("rounds") and game.run.reserve > 40))
			if wanted:
				goal = t
		if goal.is_empty() and not game.things.is_empty():
			goal = game.things.filter(func(t): return t.text == "Leave")[0]
		if game.room_type in ["Shop", "Treasure"]:
			shot("room_" + game.room_type.to_lower())
		if not goal.is_empty():
			dir = goal.pos - p.position
			if idle > 60 and idle / 40 % 2:  # walked into cover: step around it
				dir = dir.orthogonal() * (1 if idle / 160 % 2 else -1)
			if goal.pos.distance_to(p.position) < 12 and frame % 15 == 0:
				act("interact")
	else:
		var foe: Enemy = game.enemies[0]
		for e in game.enemies:
			if e.position.distance_to(p.position) < foe.position.distance_to(p.position):
				foe = e
		note("fight %d %d" % [game.run.node, foe.hp / 20])
		var to := foe.position - p.position
		p.aim_override = foe.position
		dir = to.orthogonal().normalized() * (1 if frame / 150 % 2 else -1) + (to.normalized() * (to.length() - 110) / 60.0).limit_length()
		for b in game.bullets.list:
			var gap: Vector2 = p.position - b.pos
			if b.hostile and gap.length() < 34 and gap.dot(b.vel) > 0:
				var side: Vector2 = b.vel.normalized().orthogonal()
				dir += side * signf(side.dot(gap) + 0.01) * 2.0
				if gap.length() < 14:
					act("dash")
		if foe.state == Enemy.TELEGRAPH:
			shot("telegraph_" + foe._attack.shape)
			if foe._attack.shape in ["slam", "lunge"] and to.length() < 70:
				dir = -to if foe._attack.shape == "slam" else to.orthogonal()
		Input.action_press("fire")
		if game.run.cylinder.is_empty() and game.run.reserve == 0:
			Input.action_press("fire2")
		else:
			Input.action_release("fire2")
		if frame % 400 == 0:
			act("interact")
		if not game.mid_offer.is_empty():
			seen["mid_offer"] = true
			shot("mid_offer_prompt")
			if frame % 30 == 0:
				act("wager")
		if game.boss and frame % 60 == 0:
			shot("boss_%d" % (game.boss.hp * 4 / game.boss.max_hp))
		if not game.run.active.is_empty() and game.bullets.list.size() > 14:
			shot("combat_busy")
	for a in ["left", "right", "up", "down"]:
		Input.action_release(a)
	dir = dir.normalized()
	if absf(dir.x) > 0.2:
		Input.action_press("right" if dir.x > 0 else "left", absf(dir.x))
	if absf(dir.y) > 0.2:
		Input.action_press("down" if dir.y > 0 else "up", absf(dir.y))


func done(error: String) -> void:
	finished = true
	var s := game.run.stats
	print("seed=%s %s row=%d soul=%d score=%d sim=%ds wall=%ds %s" % [args.get("seed"), error if error else ("BOSS CLEARED" if seen.has("boss_cleared") else ("SEGMENT OK" if args.has("until") and game.run.hp > 0 else ("CASHED OUT" if seen.has("cashed") else "DIED"))),
		game.run.map[game.run.node].row if game.run.node >= 0 else -1, Save.meta.soul, game.run.score(), frame / 60, Time.get_ticks_msec() / 1000, s])
	if Save.run.size() and error == "" and not args.has("until"):
		error = "run was not settled"
	if args.has("cash") and (not seen.has("cashed") or Save.meta.soul <= 0):
		error = "cash-out did not pay"
	if args.has("god") and not args.has("cash") and not args.has("until") and not seen.has("boss_cleared"):
		error = "god run did not clear the boss"
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with(Save.path.get_file()):
			DirAccess.remove_absolute("user://" + name)
	if error:
		printerr("FAIL: ", error)
	quit(1 if error else 0)
