class_name Game
extends Node2D
## Scene root: builds rooms, runs waves, and moves the run between map, rooms and lounge.

const T := 16
const DOOR := Vector2i(15, 1)  # Data.COLS / 2, in the top wall
const ENEMY := preload("res://enemy.tscn")
# Columns of art/floors.png; the row is the floor.
const FLOOR := 0  # and 1
const WORN := 2  # and 3
const WALL := 4
const WALL_FACE := 5
const WALL_FEATURE := 6
const DOOR_SHUT := 7
const DOOR_OPEN := 8
const COVER := 9  # to 12
const LAMP := 13

var run: RunState
var enemies: Array[Enemy] = []
var waves: Array = []
var room_type := ""
var in_room := false
var things: Array[Dictionary] = []  # interactables: {pos, text, use: Callable, node}
var pickups: Array[Dictionary] = []  # {kind, amount, node}
var mid_offer := {}
var boss: Enemy
var _solid := {}
var _shake := 0.0
var pain := 0.0  # 0 to 1, read by shaders/grim.gdshader
var _voices: Array[AudioStreamPlayer] = []
var _sounds := {}

@onready var tiles: TileMapLayer = $Tiles
@onready var props: TileMapLayer = $Props
@onready var layer: Node2D = $Things
@onready var player: Player = $Player
@onready var bullets: Bullets = $Bullets
@onready var camera: Camera2D = $Camera
@onready var ui: GameUI = $UI
@onready var grim: ShaderMaterial = $Mood/Grim.material
var look := 0  # index into Data.FLOORS


func _ready() -> void:
	player.game = self
	bullets.game = self
	ui.game = self
	for i in 10:
		var v := AudioStreamPlayer.new()
		v.process_mode = Node.PROCESS_MODE_ALWAYS
		v.volume_db = -8.0
		add_child(v)
		_voices.append(v)
	var cross := Data.tile(0, 5).get_image()
	cross.resize(32, 32, Image.INTERPOLATE_NEAREST)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(cross), Input.CURSOR_ARROW, Vector2(16, 16))
	for x: int in Data.COLS:
		for y: int in Data.ROWS:
			_cell(Vector2i(x, y), FLOOR)
	_set_playing(false)
	ui.lounge(Save.load_all())


# --- Run flow ---

func new_run(seed_text: String) -> void:
	if seed_text.strip_edges() == "":
		seed_text = "%08x" % randi()
	run = RunState.create(seed_text.strip_edges(), Save.meta.upgrades)
	open_map()


func continue_run() -> void:
	run = RunState.from_dict(Save.run)
	if run == null:
		Save.run = {}
		ui.lounge("That run could not be restored.")
		return
	open_map()


## The map is the only checkpoint. ponytail: quitting mid-room replays that room from the map.
func open_map() -> void:
	_set_playing(false)
	_clear_room()
	if not Save.checkpoint(run):
		ui.toast("Progress is not being saved.", Color("ff5a4f"))
	ui.show_map()


func choose_node(i: int) -> void:
	if not i in run.reachable():
		return
	var type: String = run.map[i].type
	var cat: String = {"Danger": "danger", "Normal": "room", "Elite": "room"}.get(type, "")
	if cat == "":
		enter(i)
		return
	if not run.offers.has(i):
		run.offers[i] = run.make_offer(cat)
	var offer: Dictionary = run.offers[i]
	if offer.is_empty():
		if type == "Danger":
			ui.toast("You need at least 20 Chips to ante up here.")
		else:
			enter(i)
		return
	sfx("offer")
	ui.wager(offer, type == "Danger", func(accepted: bool):
		if accepted:
			run.accept(offer)
			sfx("accept")
		elif type == "Danger":
			ui.show_map()
			return
		enter(i))


func enter(i: int) -> void:
	run.node = i
	run.cleared = false
	ui.close()
	build_room(run.map[i].type)
	_set_playing(true)


func cash_out() -> void:
	if run.at_cage():
		_end(false)


func die() -> void:
	if in_room:
		_end(true)


func _end(died: bool) -> void:
	_set_playing(false)
	_clear_room()
	ui.clear_toasts()
	var souls := Save.settle(run, died)
	sfx("lose" if died else "win")
	ui.summary(run, died, souls)


func _set_playing(on: bool) -> void:
	in_room = on
	player.visible = on
	for n: Node in [player, bullets]:
		n.set_physics_process(on)
	ui.hud.visible = on


# --- Rooms ---

## Colours, light and fog for this floor. Past the last floor they loop, more decayed each time.
func _dress_floor() -> void:
	look = run.depth % Data.FLOORS.size()
	var f: Dictionary = Data.FLOORS[look]
	var decay := _decay()
	$Ambient.color = f.ambient
	player.get_node("Lantern").color = f.lantern
	var lift: float = f.get("props", 1.5)
	props.self_modulate = Color(lift, lift, lift)  # you can bump into it, so you must see it
	$Fog.material.set_shader_parameter("tint", f.fog)
	$Fog.material.set_shader_parameter("density", f.density + 0.2 * decay)
	grim.set_shader_parameter("drain", f.drain + 0.4 * decay)
	grim.set_shader_parameter("vignette", f.vignette)
	grim.set_shader_parameter("shadow_tint", f.shadow)
	grim.set_shader_parameter("light_tint", f.light)


## 0 on the first trip through the House, rising to 1.
func _decay() -> float:
	return minf(floori(run.depth / float(Data.FLOORS.size())) * 0.25, 1.0)


func _cell(c: Vector2i, tile: int, solid := false, on: TileMapLayer = tiles) -> void:
	on.set_cell(c, 0, Vector2i(tile, look))
	if solid:
		_solid[c] = true
	else:
		_solid.erase(c)


func is_solid(p: Vector2) -> bool:
	return _solid.has(Vector2i((p / T).floor()))


func center(c: Vector2i) -> Vector2:
	return Vector2(c) * T + Vector2(T, T) / 2.0


func _clear_room() -> void:
	for n in layer.get_children():
		n.queue_free()
	enemies.clear()
	things.clear()
	pickups.clear()
	bullets.list.clear()
	run.active.clear()
	waves = []
	mid_offer = {}
	boss = null


func build_room(type: String) -> void:
	_clear_active_safe()
	room_type = type
	_solid.clear()
	props.clear()
	_dress_floor()
	var worn: float = Data.FLOORS[look].get("worn", 0.05) + 0.35 * _decay()
	ui.clear_toasts()
	var g := run.rng("room")
	for x: int in Data.COLS:
		for y: int in Data.ROWS:
			var c := Vector2i(x, y)
			if x == 0 or y <= 1 or x == Data.COLS - 1 or y == Data.ROWS - 1:
				var feature := y == 1 and x % 7 == 4
				_cell(c, WALL_FEATURE if feature else (WALL_FACE if y == 1 and x > 0 and x < Data.COLS - 1 else WALL), true)
				if feature:
					_light(layer, center(c), Data.FLOORS[look].wall_glow, Data.FLOORS[look].energy, 64)
			else:
				_cell(c, (WORN if g.randf() < worn else FLOOR) + g.randi_range(0, 1))
	_cell(DOOR, DOOR_SHUT, true)
	for c: Vector2i in [Vector2i(2, 2), Vector2i(10, 2), Vector2i(20, 2), Vector2i(27, 2), Vector2i(2, 15), Vector2i(10, 15), Vector2i(20, 15), Vector2i(27, 15)]:
		_lamp(center(c))
	# Cover sits on even cells only, so there is always a full lane between two pieces.
	var spots := []
	for x: int in range(4, Data.COLS - 4, 2):
		for y: int in range(5, Data.ROWS - 4, 2):
			if absi(x - DOOR.x) > 2:
				spots.append(Vector2i(x, y))
	var pieces: int = {"Boss": 4, "Shop": 0, "Treasure": 0}.get(type, g.randi_range(6, 9))
	for i in pieces:
		var c: Vector2i = run.pick("room", spots)
		spots.erase(c)
		_cell(c, COVER + g.randi_range(0, 3), true, props)

	player.position = center(Vector2i(DOOR.x, Data.ROWS - 3))
	player.velocity = Vector2.ZERO
	player.dash_left = 0.0
	player.reload_left = 0.0
	player.iframes = 0.8
	camera.position = _camera_target()
	waves = Data.ROOMS[type].waves.duplicate()
	match type:
		"Shop":
			_build_shop()
		"Treasure":
			_build_chest()
	if waves.is_empty():
		_open_door()
	else:
		_next_wave()


## Accepted room wagers must survive the room being built.
func _clear_active_safe() -> void:
	var keep := run.active.duplicate()
	_clear_room()
	run.active = keep


func _lamp(pos: Vector2) -> void:
	var f: Dictionary = Data.FLOORS[look]
	var s := Sprite2D.new()
	s.texture = Data.tile(LAMP, look, preload("res://art/floors.png"))
	s.material = bullets.material  # unlit, so the flame stays bright in a dark room
	s.position = pos
	layer.add_child(s)
	var l := _light(s, Vector2.ZERO, f.lamp, f.energy, 192)
	if f.flicker > 0.0:
		var tw := l.create_tween().set_loops()
		for i in 5:
			tw.tween_property(l, "energy", f.energy * randf_range(1.0 - f.flicker, 1.0), randf_range(0.12, 0.4))


func _light(on: Node, pos: Vector2, color: Color, energy: float, size: int) -> PointLight2D:
	var grad := GradientTexture2D.new()
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color.WHITE)
	grad.gradient.set_color(1, Color.BLACK)
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	grad.width = size
	grad.height = size
	var l := PointLight2D.new()
	l.texture = grad
	l.color = color
	l.energy = energy
	l.position = pos
	on.add_child(l)
	return l


func _next_wave() -> void:
	var n: int = waves.pop_front()
	var last := waves.is_empty()
	var g := run.rng("room")
	for i in n:
		var id: String = "boss" if room_type == "Boss" else run.pick("room", Data.POOL)
		var elite := i == 0 and last and room_type == "Elite"
		if elite and id == "bat":
			id = "bouncer"
		var pos := center(Vector2i(DOOR.x, 5))
		if id != "boss":
			for attempt in 40:
				pos = center(Vector2i(g.randi_range(2, Data.COLS - 3), g.randi_range(3, Data.ROWS - 3)))
				if not is_solid(pos) and pos.distance_to(player.position) > 100.0:
					break
		var e: Enemy = ENEMY.instantiate()
		e.setup(self, id, elite, run.difficulty())
		e.position = pos
		layer.add_child(e)
		enemies.append(e)
		if id == "boss":
			boss = e
			sfx("boss")
			_boss_says(e, "enter")


func enemy_died(e: Enemy) -> void:
	enemies.erase(e)
	_corpse(e)
	e.queue_free()
	run.stats.kills += 1
	var n: int = e.def.chips * (3 if e.elite else 1)
	if run.has("house_money") and not run.active.is_empty():
		n *= 2
	drop("coin", e.position, n)
	var roll := run.rng("loot").randf()
	if roll < Data.DROPS.ammo_chance:
		drop("bullets", e.position + Vector2(8, 4), Data.DROPS.ammo)
	elif roll < Data.DROPS.ammo_chance + Data.DROPS.heart_chance:
		drop("heart", e.position + Vector2(-8, 4), Data.DROPS.heart)
	if e.elite:
		run.stats.elites += 1
		if mid_offer.get("cat") == "elite":
			mid_offer = {}
		wagers_settled(run.wager_event("elite_dead"))
	if e == boss:
		_boss_says(e, "dead")
		boss = null
		run.stats.bosses += 1
	if enemies.is_empty():
		if waves.is_empty():
			_room_cleared()
		else:
			_next_wave.call_deferred()


func _corpse(e: Enemy) -> void:
	var fall := 1.1 if e == boss else 0.5
	var s: Sprite2D = e.body.duplicate()
	s.frame = Data.frame("death", 0.0)
	var rot := ShaderMaterial.new()
	rot.shader = preload("res://shaders/rot.gdshader")
	rot.set_shader_parameter("amount", 0.0)  # must be set once before it can be tweened
	s.material = rot
	s.modulate = Color.WHITE
	s.position += e.position
	s.z_index = -1
	layer.add_child.call_deferred(s)
	s.tree_entered.connect(func():
		var tw := s.create_tween()
		tw.tween_method(func(t: float): s.frame = Data.frame("death", t), 0.0, 1.0, fall)
		tw.tween_interval(0.5)
		tw.tween_property(rot, "shader_parameter/amount", 1.0, 0.9)
		tw.tween_callback(s.queue_free), CONNECT_ONE_SHOT)


func _room_cleared() -> void:
	mid_offer = {}
	run.stats.rooms += 1
	wagers_settled(run.wager_event("clear"))
	for b in bullets.list:
		if b.hostile:
			b.life = 0.0
	var def: Dictionary = Data.ROOMS[room_type]
	run.earn(def.chips)
	run.add_ammo(Data.DROPS.clear_ammo)
	ui.toast("Room cleared  +%d Chips, +%d rounds" % [def.chips, Data.DROPS.clear_ammo], Color("ffd76a"))
	if run.rng("loot").randf() < def.relic:
		for id: String in run.roll_relics(1):
			_thing(center(Vector2i(DOOR.x, 7)), Data.icon(Data.RELICS[id].icon), "Take %s" % Data.RELICS[id].name, func(): _take_relic(id))
	_open_door()


func _open_door() -> void:
	run.cleared = true
	_cell(DOOR, DOOR_OPEN, false)
	things.append({"pos": center(DOOR) + Vector2(0, 14), "text": "Leave", "use": open_map, "node": null})
	sfx("door")


# --- Things you can use with E ---

func _thing(pos: Vector2, tex: Texture2D, text: String, use: Callable) -> Dictionary:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	if tex.get_width() > 16:
		s.scale = Vector2.ONE * 0.35
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(s)
	var t := {"pos": pos, "text": text, "use": use, "node": s}
	things.append(t)
	return t


func _remove_thing(t: Dictionary) -> void:
	things.erase(t)
	if t.node:
		t.node.queue_free()


func nearest_thing() -> Dictionary:
	var best := {}
	var d := 22.0
	for t in things:
		var td: float = t.pos.distance_to(player.position)
		if td < d:
			d = td
			best = t
	return best


func _take_relic(id: String) -> void:
	if not run.has(id):
		run.relics.append(id)
		ui.toast("%s: %s" % [Data.RELICS[id].name, Data.RELICS[id].text], Color("ffd76a"))
		sfx("win")
	for t in things.duplicate():
		if t.text == "Take %s" % Data.RELICS[id].name:
			_remove_thing(t)


func _build_shop() -> void:
	var keeper := Sprite2D.new()
	keeper.texture = Data.tile(3, 9)
	keeper.position = center(Vector2i(DOOR.x, 5))
	keeper.scale = Vector2.ONE * 1.4
	layer.add_child(keeper)
	ui.say(Data.line("shop"))
	_stock_shop()


func _stock_shop() -> void:
	for t in things.duplicate():
		if t.has("cost"):
			_remove_thing(t)
	var row := center(Vector2i(DOOR.x, 8))
	_sell(row + Vector2(-96, 0), "bullets", "18 rounds", Data.SHOP.ammo, func(): run.add_ammo(18), false,
		func(): return "Your pockets are full of ammo." if run.reserve >= Data.REVOLVER.max_reserve else "")
	_sell(row + Vector2(-48, 0), "medkit", "Heal 35 HP", Data.SHOP.heal, func(): run.heal(35), false,
		func(): return "You are already at full health." if run.hp >= run.max_hp else "")
	var x := 0
	for id: String in run.roll_relics(2):
		var r: Dictionary = Data.RELICS[id]
		_sell(row + Vector2(x, 0), r.icon, "%s %s: %s" % [r.name, r.suits, r.text], Data.SHOP.relic, func(): _take_relic(id), true)
		x += 48
	_sell(row + Vector2(96, 0), "tome", "Reroll the relics", Data.SHOP.reroll, func(): _stock_shop.call_deferred(), false)


func _sell(pos: Vector2, icon: String, text: String, cost: int, effect: Callable, once: bool, refuse := Callable()) -> void:
	var t := _thing(pos, Data.icon(icon), "%s  (%d Chips)" % [text, cost], Callable())
	t.cost = cost
	t.use = func():
		var no: String = refuse.call() if refuse.is_valid() else ""
		if no != "":
			ui.toast(no)
		elif not run.spend(cost):
			ui.toast("You need %d Chips. He doesn't do credit." % cost, Color("ff5a4f"))
		else:
			sfx("accept")
			effect.call()
			if once:
				_remove_thing(t)


func _build_chest() -> void:
	var offer := run.roll_relics(2)
	if offer.is_empty():
		_thing(center(Vector2i(DOOR.x, 8)), Data.tile(5, 7), "Open the chest", func():
			run.earn(60)
			_empty_chest("Nothing new inside, but 60 Chips will do."))
		return
	_thing(center(Vector2i(DOOR.x, 8)), Data.tile(5, 7), "Open the chest", func():
		ui.chest(offer, func(choice: String):
			ui.close()
			if choice == "take":
				_empty_chest("")
				_take_relic(offer[0])
			elif choice == "double":
				if run.double_or_nothing():
					_empty_chest("")
					for id: String in offer:
						_take_relic(id)
					ui.toast("DOUBLE! Both relics are yours.", Color("4dff9a"))
				else:
					sfx("lose")
					_empty_chest("Nothing. The House keeps both.")))


func _empty_chest(message: String) -> void:
	for t in things.duplicate():
		if t.text == "Open the chest":
			_remove_thing(t)
	var s := Sprite2D.new()
	s.texture = Data.tile(7, 7)
	s.position = center(Vector2i(DOOR.x, 8))
	layer.add_child(s)
	if message != "":
		ui.toast(message)


# --- Wagers in combat ---

func _boss_says(e: Enemy, moment: String) -> void:
	ui.say("%s: \"%s\"" % [e.def.name, e.def.lines[moment]], Color("ff9d5c"))


func enemy_phase_two(e: Enemy) -> void:
	sfx("boss")
	if e == boss:
		_boss_says(e, "half")
	mid_offer = run.make_offer("boss" if e == boss else "elite")
	if not mid_offer.is_empty():
		sfx("offer")


func inspect_offer() -> void:
	var offer := mid_offer
	mid_offer = {}
	ui.wager(offer, false, func(accepted: bool):
		ui.close()
		if accepted:
			run.accept(offer)
			sfx("accept"), 8.0)


func wagers_settled(results: Array) -> void:
	for r in results:
		if r[1]:
			ui.toast("%s WON  +%d Chips   Streak %d" % [r[0].title, r[0].payout, run.streak], Color("4dff9a"))
			sfx("streak" if run.streak in [3, 5] else "win")
		else:
			ui.toast("%s LOST  -%d Chips   Streak %d" % [r[0].title, r[0].stake, run.streak], Color("ff5a4f"))
			if r[0].tier == "all_in":
				ui.say(Data.line("all_in_lost"))
			sfx("lose")


# --- Pickups, input, feel ---

func drop(kind: String, pos: Vector2, amount: int) -> void:
	var s := Sprite2D.new()
	s.texture = Data.icon(kind)
	s.scale = Vector2.ONE * 0.26
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = pos.clamp(Vector2(24, 40), Vector2(Data.COLS * T - 24, Data.ROWS * T - 24))
	layer.add_child.call_deferred(s)
	pickups.append({"kind": kind, "amount": amount, "node": s})


func _collect(delta: float) -> void:
	for p in pickups.duplicate():
		var to: Vector2 = player.position - p.node.position
		var reach := 400.0 if run.cleared else 45.0  # everything flies in once the room is clear
		if to.length() < reach:
			p.node.position += to.normalized() * minf(200.0 * delta, to.length())
		if to.length() > 8.0:
			continue
		match p.kind:
			"coin":
				run.earn(p.amount)
			"bullets":
				run.add_ammo(p.amount)
			"heart":
				run.heal(p.amount)
		sfx("chip")
		p.node.queue_free()
		pickups.erase(p)


func _physics_process(delta: float) -> void:
	if not in_room:
		return
	if not run.cleared:
		wagers_settled(run.wager_tick(delta))
	_collect(delta)
	_shake = move_toward(_shake, 0.0, delta * 20.0)
	pain = move_toward(pain, 0.0, delta * 2.5)
	grim.set_shader_parameter("pain", pain)
	grim.set_shader_parameter("dread", 1.0 - smoothstep(0.1, 0.6, float(run.hp) / run.max_hp))
	camera.position = camera.position.lerp(_camera_target(), 1.0 - exp(-8.0 * delta))
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.5  # cosmetic randomness only


func _camera_target() -> Vector2:
	var half := Vector2(1280, 720) / camera.zoom / 2.0
	return (player.position + player.aim * 18.0).clamp(half, Vector2(Data.COLS, Data.ROWS) * T - half)


func _unhandled_input(event: InputEvent) -> void:
	if not in_room or run.hp <= 0:
		return
	if event.is_action_pressed("interact"):
		var t := nearest_thing()
		if t.is_empty():
			player.use_active()
		else:
			t.use.call()
	elif event.is_action_pressed("wager") and not mid_offer.is_empty():
		inspect_offer()
	elif event.is_action_pressed("pause"):
		ui.pause()
	elif event.is_action_pressed("map"):
		ui.show_map()
	else:
		return
	get_viewport().set_input_as_handled()


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func sfx(id: String) -> void:
	if not _sounds.has(id):
		_sounds[id] = load("res://sfx/%s.ogg" % id)
	for v in _voices:
		if not v.playing:
			v.stream = _sounds[id]
			v.pitch_scale = randf_range(0.94, 1.06)
			v.play()
			return
