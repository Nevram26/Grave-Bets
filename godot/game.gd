class_name Game
extends Node2D
## Scene root: builds stages, runs fights, and moves the run between map, stage and lounge.

const T := 16
const ENEMY := preload("res://enemy.tscn")
static var haze_look := _haze()
# Rows of art/house/tiles.png; six variants each, the last one cracked.
const WALL_TOP := 8  # its last variant is the upper half of a wall face
const PANEL := 9  # to 12, one per Data.RAMPS
const SHADE := 13

var run: RunState
var enemies: Array[Enemy] = []
var waves: Array = []
var room_type := ""
var in_room := false  # inside a stage, not on the map
var plan := {}  # the Data.STAGES entry being played
var rooms := {}  # id -> {rect in pixels, cells, kind, guard, seen, done, doors: [cells], next: [ids]}
var here := ""  # room the player stands in; stays set in a passage
var fighting := ""  # room whose doors are shut
var choice := {}  # take it or let it ride: {at, dx, held, armed, nodes}
var things: Array[Dictionary] = []  # interactables: {pos, text, use: Callable, node}
var pickups: Array[Dictionary] = []  # {kind, amount, node}
var mid_offer := {}
var boss: Enemy
var _solid := {}  # cells
var _blocks := {}  # cell -> [Rect2] of furniture in it
var _bars: Array[Node] = []
var _paths := AStarGrid2D.new()
var _shadows: Array[Rect2] = []
var _cam := Vector2.ZERO
var _shake := 0.0
var _dark := 0.0  # 1 while the lights are out
var pain := 0.0  # 0 to 1, read by shaders/grim.gdshader
var _voices: Array[AudioStreamPlayer] = []
var _sounds := {}

@onready var tiles: TileMapLayer = $Tiles
@onready var shade: TileMapLayer = $Shade
@onready var ground: Node2D = $Ground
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
	cross.resize(48, 48, Image.INTERPOLATE_NEAREST)
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(cross), Input.CURSOR_ARROW, Vector2(24, 24))
	tiles.tile_set = _tileset()
	shade.tile_set = tiles.tile_set
	ground.draw.connect(_draw_shadows)
	shade.draw.connect(_draw_void)
	var colors := PackedVector3Array([Vector3(Data.INK.r, Data.INK.g, Data.INK.b)])
	for ramp: Array in Data.PAL.values():
		for c: Color in ramp:
			colors.append(Vector3(c.r, c.g, c.b))
	$Palette/Snap.material.set_shader_parameter("palette", colors)
	_set_playing(false)
	ui.lounge(Save.load_all())


# --- Run flow ---

func new_run(seed_text: String, who := "luciano") -> void:
	if seed_text.strip_edges() == "":
		seed_text = "%08x" % randi()
	run = RunState.create(seed_text.strip_edges(), Save.meta.upgrades, who)
	_set_playing(false)
	ui.show_climb(open_map)


func continue_run() -> void:
	run = RunState.from_dict(Save.run)
	if run == null:
		Save.run = {}
		ui.lounge("That run could not be restored.")
		return
	open_map()


## The map is the only checkpoint. ponytail: quitting mid-stage replays that stage from the map.
func open_map() -> void:
	_set_playing(false)
	_clear_room()
	if not Save.checkpoint(run):
		ui.toast("Progress is not being saved.", Data.pal("R4"))
	ui.show_map()


func choose_node(i: int) -> void:
	if not i in run.reachable():
		return
	if not run.map[i].type in ["Normal", "Elite", "Danger"]:
		enter(i)
		return
	if not run.offers.has(i):
		run.offers[i] = run.make_offer("room")
	var offer: Dictionary = run.offers[i]
	if offer.is_empty():
		enter(i)
		return
	sfx("offer")
	ui.wager(offer, func(accepted: bool):
		if accepted:
			run.accept(offer)
			sfx("accept")
		enter(i))


func enter(i: int) -> void:
	run.start_stage(i)
	ui.close()
	build_stage(run.map[i].type)
	player.sit()
	if run.twist != "":
		_announce_twist("The pot is %d already." % run.pot)
	_set_playing(true)


func _announce_twist(before: String) -> void:
	var t: Dictionary = Data.TWISTS[run.twist]
	ui.toast("%s %s: %s" % [before, t.name, t.text], Data.pal("R4"))


## Out of the stage, with whatever the pot is worth.
func leave() -> void:
	var paid := run.bank()
	if paid > 0:
		sfx("win")
	run.cleared = true
	open_map()


func descend() -> void:
	run.descend()
	ui.show_climb(open_map)


func cash_out() -> void:
	if run.at_cage():
		_end(false)


## A fall. With a pot on the table the House takes that instead.
func die() -> void:
	if not in_room or run.hp > 0:
		return
	if not run.get_up():
		await player.fall()
		_end(true)
		return
	player.iframes = 2.0
	_clear_hostile()
	sfx("lose")
	ui.toast("The House takes the pot. Get up.", Data.pal("R4"))
	wagers_settled(run.wager_event("hit"))


func _clear_hostile() -> void:
	for b in bullets.list:
		if b.hostile:
			b.life = 0.0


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


# --- Building a stage ---

static func _tileset() -> TileSet:
	var set := TileSet.new()
	set.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = Data.house("tiles")
	set.add_source(src, 0)
	for y in SHADE + 1:
		for x in (1 if y == SHADE else 6):
			src.create_tile(Vector2i(x, y))
			if y >= WALL_TOP and y < SHADE:
				var t := src.get_tile_data(Vector2i(x, y), 0)
				t.add_collision_polygon(0)
				t.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]))
	return set


func is_solid(p: Vector2) -> bool:
	var c := Vector2i((p / T).floor())
	return _solid.has(c) or _blocks.get(c, []).any(func(r: Rect2): return r.has_point(p))


func center(c: Vector2i) -> Vector2:
	return Vector2(c) * T + Vector2(T, T) / 2.0


func _clear_room() -> void:
	for n in layer.get_children() + ground.get_children():
		n.queue_free()
	enemies.clear()
	things.clear()
	pickups.clear()
	bullets.list.clear()
	_bars.clear()
	_shadows.clear()
	ground.queue_redraw()
	run.active.clear()
	waves = []
	mid_offer = {}
	choice = {}
	fighting = ""
	here = ""
	boss = null


func build_stage(type: String) -> void:
	var keep := run.active.duplicate()  # wagers accepted on the map
	_clear_room()
	run.active = keep
	ui.clear_toasts()
	room_type = type
	plan = Data.STAGES[type if Data.STAGES.has(type) else "house"]
	look = run.depth % Data.FLOORS.size()
	var f: Dictionary = Data.FLOORS[look]
	$Ambient.color = Color(plan.ambient, plan.ambient, plan.ambient)  # not WHITE * ambient: that fades alpha too
	_lay_cells(f)
	for c: Rect2i in plan.carpets:
		_sprite(ground, Data.house("carpet_%s_%dx%d" % [f.ramp, c.size.x, c.size.y]), Vector2(c.position * T))
	for w: Array in plan.wall:
		_sprite(ground, Data.house(w[0]), Vector2(w[1], w[2])).z_index = 1  # may stand taller than the wall
	for c: Vector2i in plan.sconces:
		_sprite(ground, Data.house("sconce"), Vector2(c * T) + Vector2(3, -17))
		_light(Vector2(c * T) + Vector2(8, -8), 95, Data.pal(f.lamp), 1.0)
	for l: Array in plan.lights:
		_light(Vector2(l[0], l[1]), l[2], Data.pal(l[3] if l[3] != "" else f.lamp), l[4])
	for p: Array in plan.put:
		furnish(p[0], Vector2(p[1], p[2]))
	for r: Array in plan.rows:
		_row(f.rows, Vector2(r[0], r[1]), r[2], r[3])
	player.position = plan.start
	bullets.ring_left = 0.0
	player.velocity = Vector2.ZERO
	player.dash_left = 0.0
	player.reload_left = 0.0
	player.iframes = 0.8
	_look_around()
	_cam = _camera_target()
	match type:
		"Shop":
			_build_shop()
		"Treasure":
			_build_chest(run.roll_relics(2))
		"Boss":
			pass
		_:
			_build_chip_chest()
			_build_fountain()
			_leave_thing()
	if type in ["Shop", "Treasure"]:
		_leave_thing()


func _leave_thing() -> void:
	things.append({"pos": plan.exit, "text": "Leave", "use": leave, "node": null})


## Floor, walls and their shadows, with the sketch's own rules for which stone goes where.
func _lay_cells(f: Dictionary) -> void:
	var g := run.rng("room")
	var open := {}
	rooms = {}
	for id: String in plan.rooms:
		var r: Dictionary = plan.rooms[id].duplicate()
		r.cells = r.rect
		r.rect = Rect2(r.cells.position * T, r.cells.size * T)
		r.merge({"guard": false, "seen": false, "done": false, "doors": [], "next": []})
		rooms[id] = r
	for r: Rect2i in rooms.values().map(func(q): return q.cells) + plan.halls:
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				open[Vector2i(x, y)] = true
	for h: Rect2i in plan.halls:
		var ends := rooms.keys().filter(func(id): return h.grow(1).intersects(rooms[id].cells))
		for id: String in ends:
			rooms[id].next.append_array(ends.filter(func(o): return o != id))
			for x in range(h.position.x, h.end.x):
				for y in range(h.position.y, h.end.y):
					if rooms[id].cells.grow(1).has_point(Vector2i(x, y)):
						rooms[id].doors.append(Vector2i(x, y))
	tiles.clear()
	shade.clear()
	shade.queue_redraw()
	_solid = {}
	_blocks = {}
	_paths.region = Rect2i(Vector2i.ZERO, plan.size)
	_paths.cell_size = Vector2(T, T)
	_paths.offset = Vector2(T, T) / 2.0
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_paths.update()
	_paths.fill_solid_region(_paths.region)
	for y: int in plan.size.y:
		for x: int in plan.size.x:
			var c := Vector2i(x, y)
			var spot := Vector2i(g.randi_range(0, 4), 0)
			if open.has(c):
				var slab := (x + y / 2 * 3) / 2 * 7 + y / 2 * 13
				spot.y = (4 if slab % 5 == 0 else 0) + (2 if (x + y / 2) % 2 == 0 else 0) + (1 if y % 2 == 0 else 0)
				if g.randf() < 0.07:
					spot.x = 5
				_paths.set_point_solid(c, false)
				if not open.has(c + Vector2i.UP):
					shade.set_cell(c, 0, Vector2i(0, SHADE))
			else:
				_solid[c] = true
				if open.has(c + Vector2i.DOWN):
					spot = Vector2i(5 if g.randf() < 0.12 else 0, PANEL + Data.RAMPS.find(f.ramp))
				elif open.has(c + Vector2i.DOWN * 2):
					spot = Vector2i(5, WALL_TOP)
				elif _near(open, c):
					spot.y = WALL_TOP
				else:
					continue
			tiles.set_cell(c, 0, spot)


func _near(open: Dictionary, c: Vector2i) -> bool:
	for x in [-1, 0, 1]:
		for y in [-2, -1, 0, 1, 2]:
			if open.has(c + Vector2i(x, y)):
				return true
	return false


func _sprite(on: Node, tex: Texture2D, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = at
	on.add_child(s)
	return s


## Something standing on the floor, placed by its top left corner. It sorts by its foot, level with a figure's feet,
## and blocks the way if Data.SOLID says so.
func furnish(id: String, at: Vector2, tex: Texture2D = null) -> Sprite2D:
	if tex == null:
		tex = Data.house(id)
	var size := tex.get_size()
	var s := _sprite(layer, tex, at + Vector2(0, size.y - 6))
	s.offset.y = 6 - size.y
	_shadows.append(Rect2(at.x + size.x * 0.1, at.y + size.y - maxf(5, size.x * 0.16), size.x * 0.85, maxf(5, size.x * 0.16) + maxf(2, size.x * 0.07)))
	ground.queue_redraw()
	if Data.SOLID.has(id):
		var r := Rect2(at.x + 1, at.y + size.y - Data.SOLID[id], size.x - 2, Data.SOLID[id])
		_block(s, r)
		for x in range(int(r.position.x) / T - 1, int(r.end.x) / T + 2):
			for y in range(int(r.position.y) / T - 1, int(r.end.y) / T + 2):
				var c := Vector2i(x, y)
				if r.intersects(Rect2(c * T, Vector2(T, T))):
					_blocks.get_or_add(c, []).append(r)
				if r.intersects(Rect2(c * T, Vector2(T, T)).grow(-2)):  # no room for a 12 px body
					_paths.set_point_solid(c)
	return s


func _block(on: Node2D, r: Rect2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = r.size
	body.position = r.get_center() - on.position
	body.add_child(shape)
	on.add_child(body)


## Five slot machines' worth of whatever this floor keeps in rows.
func _row(kind: String, at: Vector2, dead: int, flip: int) -> void:
	match kind:
		"slots":
			for i in 5:
				furnish(kind, at + Vector2(i * 24, 0), Data.cell(Data.house(kind), Rect2(((2 if i == dead else 0) + (i + flip) % 2) * 22, 0, 22, 34)))
		"table":
			for i in 2:
				furnish(kind, at + Vector2(i * 64, -4))
		"chips":
			for i in 8:
				furnish(kind, at + Vector2(i * 15, -2), _chips(3 + (i * 5 + dead) % 7, i + flip))
		"candle":
			for i in 5:
				furnish(kind, at + Vector2(i * 24, 14))
		"pillar":
			for i in 3:
				furnish(kind, at + Vector2(i * 48, -16))


func _chips(n: int, shade_of: int) -> AtlasTexture:
	return Data.cell(Data.house("chips"), Rect2((n - 1) * 12, shade_of % 4 * 36, 12, 36))


func _draw_shadows() -> void:
	for r in _shadows:
		ground.draw_set_transform(r.get_center(), 0.0, r.size / 2.0)
		ground.draw_circle(Vector2.ZERO, 1.0, Color(Data.INK, 0.55))
	ground.draw_set_transform(Vector2.ZERO)


## Nothing is lit outside the walls, so cover the haze there.
func _draw_void() -> void:
	for x: int in plan.get("size", Vector2i.ZERO).x:
		for y: int in plan.size.y:
			if tiles.get_cell_source_id(Vector2i(x, y)) < 0:
				shade.draw_rect(Rect2(x * T, y * T, T, T), Data.INK)


static var _glow := {}


static func _haze() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


## Light falls off in five dithered steps, never smoothly, and is flatter than it is wide.
func _light(at: Vector2, radius: int, color: Color, strength: float) -> PointLight2D:
	if not _glow.has(radius):
		const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
		var im := Image.create_empty(radius * 2, radius * 2, false, Image.FORMAT_L8)
		for x in radius * 2:
			for y in radius * 2:
				var q := maxf(0.0, 1.0 - Vector2(x - radius, (y - radius) * 1.25).length() / radius)
				im.set_pixel(x, y, Color.WHITE * (floorf(q * 5.0 + BAYER[y % 4 * 4 + x % 4] / 16.0 * 0.7) / 5.0))
		_glow[radius] = ImageTexture.create_from_image(im)
	var l := PointLight2D.new()
	l.texture = _glow[radius]
	l.energy = (1.12 - plan.ambient) * strength
	l.position = at
	layer.add_child(l)
	var haze := Sprite2D.new()  # the lamp's colour, laid over the floor and walls but not the figures
	haze.texture = l.texture
	haze.material = haze_look
	haze.modulate = Color(color * 0.13 * strength, 1.0)
	haze.z_index = -3
	l.add_child(haze)
	return l


# --- Moving through it ---

## A direction to walk from one point to another, around furniture.
func way(from: Vector2, to: Vector2) -> Vector2:
	var dir := from.direction_to(to)
	var side := dir.orthogonal() * 6.0
	var clear := true
	for d in range(0, int(from.distance_to(to)), 6):
		if is_solid(from + dir * d + side) or is_solid(from + dir * d - side):
			clear = false
			break
	if not clear:
		var a := _open_cell(from)
		var path := _paths.get_id_path(a, _open_cell(to), true)
		if not path.is_empty():
			var next: Vector2i = path[1] if path.size() > 1 and from.distance_to(center(a)) < 10.0 else a
			return from.direction_to(center(next))
	return dir


## The cell a point is in, or the nearest one with room to stand.
func _open_cell(p: Vector2) -> Vector2i:
	var c := Vector2i((p / T).floor()).clamp(Vector2i.ZERO, plan.size - Vector2i.ONE)
	if not _paths.is_point_solid(c):
		return c
	var best := c
	var d := INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var n := c + Vector2i(x, y)
			if _paths.is_in_boundsv(n) and not _paths.is_point_solid(n) and center(n).distance_to(p) < d:
				d = center(n).distance_to(p)
				best = n
	return best


func _look_around() -> void:
	for id: String in rooms:
		if rooms[id].rect.has_point(player.position):
			here = id
			rooms[id].seen = true
	if fighting == "" and choice.is_empty() and here != "":
		var r: Dictionary = rooms[here]
		if r.kind == "fight" and not r.done and r.rect.grow(-T).has_point(player.position):
			_start_fight()


func _start_fight() -> void:
	fighting = here
	for c: Vector2i in rooms[here].doors:
		var s := _sprite(layer, Data.house("bars"), Vector2(c * T) + Vector2(0, 10))
		s.offset.y = -22
		_block(s, Rect2(c * T, Vector2(T, T)))
		_solid[c] = true
		_paths.set_point_solid(c)
		_bars.append(s)
	if not _bars.is_empty():
		sfx("door")
	var twisted := run.twist != ""
	run.start_fight()
	if run.cursed:
		if twisted:
			ui.toast("Cursed: this fight pays nothing.", Data.pal("R4"))
		else:
			_announce_twist("Cursed: this fight pays nothing.")
	waves = Data.ROOMS[room_type].waves.duplicate()
	if run.twist == "crowd":
		waves.append(waves[-1])
	_next_wave()


func _open_doors() -> void:
	for c: Vector2i in rooms[here].doors:
		_solid.erase(c)
		_paths.set_point_solid(c, false)
	for s in _bars:
		s.queue_free()
	if not _bars.is_empty():
		sfx("door")
	_bars.clear()


func _next_wave() -> void:
	var n: int = waves.pop_front()
	var last := waves.is_empty()
	var g := run.rng("room")
	for i in n:
		var id: String = "boss" if room_type == "Boss" else run.pick("room", Data.POOL)
		var elite: bool = i == 0 and last and room_type == "Elite" and rooms[fighting].guard
		if elite and id == "bat":
			id = "bouncer"
		var area: Rect2i = rooms[fighting].cells.grow(-1)
		var pos := Vector2(area.get_center() * T)
		if id == "boss":
			pos = Vector2(240, 104)
		else:
			var far := 100.0
			while true:  # the wanted distance shrinks, so a small room still finds a spot
				var c := Vector2i(g.randi_range(area.position.x, area.end.x - 1), g.randi_range(area.position.y, area.end.y - 1))
				pos = center(c)
				far -= 1.0
				if not _paths.is_point_solid(c) and pos.distance_to(player.position) > far:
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
	if run.has("house_money") and (run.riding or not run.active.is_empty()):
		n *= 2
	drop("coin", e.position, n)
	var roll := run.rng("loot").randf()
	if run.twist == "dry":
		pass
	elif roll < Data.DROPS.ammo_chance:
		if run.who == "luciano":  # nobody else has a use for them
			drop("bullets", e.position + Vector2(8, 4), Data.DROPS.ammo)
	elif roll < Data.DROPS.ammo_chance + Data.DROPS.heart_chance:
		drop("heart", e.position + Vector2(-8, 4), Data.DROPS.heart)
	elif roll < Data.DROPS.ammo_chance + Data.DROPS.heart_chance + Data.DROPS.drink_chance:
		_drop_drink(e.position)
	if e.elite:
		run.stats.elites += 1
		if run.rng("loot").randf() < Data.DROPS.armor_chance:
			_drop_armor(e.position)
		if mid_offer.get("cat") == "elite":
			mid_offer = {}
		wagers_settled(run.wager_event("elite_dead"))
	if e == boss:
		_boss_says(e, "dead")
		boss = null
		run.stats.bosses += 1
	if enemies.is_empty():
		if waves.is_empty():
			_fight_won()
		else:
			_next_wave.call_deferred()


func _corpse(e: Enemy) -> void:
	var sheet: String = e.def.sprite
	var fall := Data.seconds("death", sheet, 1.1 if e == boss else 0.5)
	var s: Sprite2D = e.body.duplicate()
	s.frame = Data.frame("death", 0.0, sheet)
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
		tw.tween_method(func(t: float): s.frame = Data.frame("death", t, sheet), 0.0, 1.0, fall)
		tw.tween_interval(0.5)
		tw.tween_property(rot, "shader_parameter/amount", 1.0, 0.9)
		tw.tween_callback(s.queue_free), CONNECT_ONE_SHOT)


func _fight_won() -> void:
	var room: Dictionary = rooms[fighting]
	room.done = true
	fighting = ""
	mid_offer = {}
	run.stats.rooms += 1
	wagers_settled(run.wager_event("clear"))
	_clear_hostile()
	var def: Dictionary = Data.ROOMS[room_type]
	var rode := run.riding
	var drink := run.drink_id
	var fed := run.fight_won(def.chips)
	run.add_ammo(Data.DROPS.clear_ammo)
	ui.toast("Room cleared. Pot +%d" % fed + (", +%d rounds" % Data.DROPS.clear_ammo if run.who == "luciano" else ""), Data.pal("G4"))
	if rode:
		ui.toast("The ride is won. Streak %d" % run.streak, Data.pal("N2"))
	if drink != "" and run.drink_id == "":
		ui.toast("The %s wears off." % Data.DRINKS[drink].name)
	if (room.guard or room_type == "Boss") and run.rng("loot").randf() < def.relic:
		_drop_relics(run.roll_relics(2 if room_type == "Elite" else 1), room.rect.get_center() + Vector2(0, 60 if room.guard else 0))
	if room_type == "Boss":
		_leave_thing()
		sfx("door")
	elif rooms.values().any(func(r): return r.kind == "fight" and not r.done):
		_offer_ride(room)
	else:
		_open_doors()


## Taking one takes the others off the table.
func _drop_relics(ids: Array, at: Vector2) -> void:
	for i in ids.size():
		var id: String = ids[i]
		_thing(at + Vector2((i - (ids.size() - 1) / 2.0) * 40, 0), Data.icon(Data.RELICS[id].icon), "Take %s" % Data.RELICS[id].name, func():
			for other: String in ids:
				_remove_relic_things(other)
			_take_relic(id))


# --- Take it, or let it ride ---

func _offer_ride(room: Dictionary) -> void:
	run.next_twist = run.pick("pot", run.twists())
	var nodes := []
	for x: int in [-1, 1]:
		var tex := Data.house("ring_take" if x < 0 else "ring_ride")
		nodes.append(_sprite(ground, tex, room.at + Vector2(room.dx * x - 37, -19)))
	if room.get("table", false):
		nodes.append(_sprite(layer, Data.house("pot_table"), room.at + Vector2(-35, -20)))
		nodes[-1].offset.y = -45
		for x in [-52, 36]:
			nodes.append(_sprite(layer, Data.house("candle2"), room.at + Vector2(x, -31)))
			nodes[-1].offset.y = -14
	var heights := chip_heights([5, 8, 10, 7, 4])
	for i in 5:
		nodes.append(_sprite(layer, _chips(heights[i], i), Vector2(room.pot.x - 27 + i * 11, room.pot.y + 20)))
		nodes[-1].offset.y = -56
	for n: CanvasItem in nodes:
		n.material = bullets.material
	nodes.append(_light(room.at + Vector2(0, -37), 130, Data.pal("F2"), 1.0))
	nodes.append(_light(room.at + Vector2(-room.dx, -2), 70, Data.pal("G3"), 1.0))
	nodes.append(_light(room.at + Vector2(room.dx, -2), 80, Data.pal("F2"), 1.0))
	choice = {"at": room.at, "dx": room.dx, "held": 0.0, "nodes": nodes, "armed": false}
	sfx("offer")


## Stacks for the pot, at the sketch's sizes when it holds 240.
func chip_heights(full: Array) -> Array:
	return full.map(func(n): return clampi(ceili(n * run.pot / 240.0), 1, 10))


## -1 in the gold circle, 1 in the red one, 0 in neither.
func _circle() -> int:
	for side: int in [-1, 1]:
		if ((player.position + Vector2(0, 6) - choice.at - Vector2(choice.dx * side, 0)) / Vector2(35, 17)).length() < 1.0:
			return side
	return 0


## Standing in a circle for a moment chooses it. Being in one when it appears does not count.
func _tick_choice(delta: float) -> void:
	var side := _circle()
	if side == 0:
		choice.armed = true
		choice.held = 0.0
	elif choice.armed:
		choice.held += delta
		if choice.held > 0.4:
			choose_pot(side > 0)


func choose_pot(ride: bool) -> void:
	if ride:
		run.let_it_ride()
		sfx("streak")
		_announce_twist("The pot is %d." % run.pot)
	else:
		ui.toast("+%d Chips" % run.bank(), Data.pal("G4"))
		sfx("win")
	for n: Node in choice.nodes:
		n.queue_free()
	choice = {}
	_open_doors()


# --- Things you can use with E ---

func _thing(pos: Vector2, tex: Texture2D, text: String, use: Callable) -> Dictionary:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	if tex.get_width() > 16:
		s.scale = Vector2.ONE * 0.35
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.material = bullets.material  # unlit, so stock is easy to see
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
		ui.toast("%s: %s" % [Data.RELICS[id].name, Data.RELICS[id].text], Data.pal("G4"))
		sfx("win")
	_remove_relic_things(id)


func _remove_relic_things(id: String) -> void:
	for t in things.duplicate():
		if t.text == "Take %s" % Data.RELICS[id].name:
			_remove_thing(t)


## A drink or a marker left on the floor. Taken with E, so walking past never swaps your drink.
func _drop_drink(at: Vector2) -> void:
	var id: String = run.pick("loot", Data.DRINKS.keys())
	var d: Dictionary = Data.DRINKS[id]
	_floor_thing(at, Data.BOTTLE, "Drink the %s: %s, %d rooms" % [d.name, d.text, Data.DRINK_ROOMS], func(): return _sip(id))


func _drop_armor(at: Vector2) -> void:
	_floor_thing(at, Data.MARKER, "Take the marker: blocks one hit", func():
		if run.add_armor():
			sfx("accept")
			return true
		ui.toast("You can only hold %d markers." % Data.MAX_ARMOR)
		return false)


func _sip(id: String) -> bool:
	run.sip(id)
	sfx("reload")
	ui.toast("%s: %s for %d rooms." % [Data.DRINKS[id].name, Data.DRINKS[id].text, Data.DRINK_ROOMS], Data.pal("G4"))
	return true


## `use` returns whether the thing was used up.
func _floor_thing(at: Vector2, piece: int, text: String, use: Callable) -> void:
	var area: Rect2 = rooms[here].rect.grow(-12)
	var t := _thing(center(_open_cell(at.clamp(area.position, area.end))), Data.piece(piece), text, Callable())
	t.node.offset = Vector2(2, 2)
	t.use = func():
		if use.call():
			_remove_thing(t)


# --- The fountain ---

## Once a stage: give it your bad luck, or toss Chips in.
func _build_fountain() -> void:
	var t := {"pos": Vector2(503, 130), "text": "Look into the fountain", "node": null}
	t.use = func():
		sfx("offer")
		ui.fountain(func(choice_made: String):
			ui.close()
			if choice_made == "":
				return
			things.erase(t)
			if choice_made == "give":
				ui.toast("The water takes it. +%d Luck for the run." % run.give_misfortune(), Data.pal("N2"))
				sfx("win")
				return
			_toss())
	things.append(t)


func _toss() -> void:
	match run.toss():
		"chips":
			ui.toast("It spits back %d Chips." % Data.FOUNTAIN.chips, Data.pal("G4"))
			sfx("win")
		"armor":
			ui.toast("A marker floats up. It blocks one hit.", Data.pal("G4"))
			sfx("win")
		"drink":
			_sip(run.drink_id)
		"curse":
			ui.toast("Cursed. Your next fight has a twist and pays nothing.", Data.pal("R4"))
			sfx("lose")


var _bar_drink := ""  # what this shop pours


func _build_shop() -> void:
	_bar_drink = run.pick("shop", Data.DRINKS.keys())
	ui.say(Data.line("shop"))
	_stock_shop()


func _stock_shop() -> void:
	for t in things.duplicate():
		if t.has("cost"):
			_remove_thing(t)
	var row := Vector2(240, 146)
	if run.who == "luciano":
		_sell(row + Vector2(-120, 0), "bullets", "18 rounds", Data.SHOP.ammo, func(): run.add_ammo(18), false,
			func(): return "Your pockets are full of ammo." if run.reserve >= Data.REVOLVER.max_reserve else "")
	_sell(row + Vector2(-80, 0), "medkit", "Heal 35 HP", Data.SHOP.heal, func(): run.heal(35), false,
		func(): return "You are already at full health." if run.hp >= run.max_hp else "")
	_sell(row + Vector2(-40, 0), "", "Marker: blocks one hit", Data.SHOP.armor, func(): run.add_armor(), false,
		func(): return "You can only hold %d markers." % Data.MAX_ARMOR if run.armor >= Data.MAX_ARMOR else "", Data.MARKER)
	var d: Dictionary = Data.DRINKS[_bar_drink]
	_sell(row, "", "%s: %s, %d rooms" % [d.name, d.text, Data.DRINK_ROOMS], Data.SHOP.drink, func(): run.sip(_bar_drink), false,
		func(): return "Finish that one first." if run.drink_id == _bar_drink and run.drink == Data.DRINK_ROOMS else "", Data.BOTTLE)
	var x := 40
	for id: String in run.roll_relics(2):
		var r: Dictionary = Data.RELICS[id]
		_sell(row + Vector2(x, 0), r.icon, "%s: %s" % [r.name, r.text], Data.SHOP.relic, func(): _take_relic(id), true)
		x += 40
	_sell(row + Vector2(120, 0), "tome", "Reroll the relics", Data.SHOP.reroll, func(): _stock_shop.call_deferred(), false)


func _sell(pos: Vector2, icon: String, text: String, cost: int, effect: Callable, once: bool, refuse := Callable(), piece := -1) -> void:
	var t := _thing(pos, Data.icon(icon) if piece < 0 else Data.piece(piece), "%s  (%d Chips)" % [text, cost], Callable())
	if piece >= 0:
		t.node.offset = Vector2(2, 2)
	t.cost = cost
	t.use = func():
		var no: String = refuse.call() if refuse.is_valid() else ""
		if no != "":
			ui.toast(no)
		elif not run.spend(cost):
			ui.toast("You need %d Chips. He doesn't do credit." % cost, Data.pal("R4"))
		else:
			sfx("accept")
			effect.call()
			if once:
				_remove_thing(t)


func _chest(open: Callable) -> void:
	var s := furnish("chest", plan.chest)
	things.append({"pos": s.position + Vector2(17, 10), "text": "Open the chest", "use": open, "node": s})


func _build_chest(offer: Array) -> void:
	if offer.is_empty():
		_build_chip_chest()
		return
	_chest(func():
		ui.chest(offer, func(choice_made: String):
			ui.close()
			if choice_made == "take":
				_empty_chest("")
				_take_relic(offer[0])
			elif choice_made == "double":
				if run.double_or_nothing():
					_empty_chest("")
					for id: String in offer:
						_take_relic(id)
					ui.toast("Double! Both relics are yours.", Data.pal("N2"))
				else:
					sfx("lose")
					_empty_chest("Nothing. The House keeps both.")))


## Free, or bet it.
func _build_chip_chest() -> void:
	_chest(func():
		ui.chip_chest(Data.STAGE_CHEST, func(choice_made: String):
			ui.close()
			if choice_made == "take":
				run.earn(Data.STAGE_CHEST)
				sfx("chip")
				_empty_chest("+%d Chips" % Data.STAGE_CHEST)
			elif choice_made == "double":
				if run.double_or_nothing():
					run.earn(Data.STAGE_CHEST * 2)
					sfx("win")
					_empty_chest("Double! +%d Chips" % (Data.STAGE_CHEST * 2))
				else:
					sfx("lose")
					_empty_chest("Nothing. The House keeps it.")))


## The empty chest stays where it was, in the dark.
func _empty_chest(message: String) -> void:
	for t in things.duplicate():
		if t.text == "Open the chest":
			things.erase(t)
			t.node.self_modulate = Color(0.45, 0.45, 0.5)
	if message != "":
		ui.toast(message)


# --- Wagers in combat ---

func _boss_says(e: Enemy, moment: String) -> void:
	ui.say("%s: \"%s\"" % [e.def.name, e.def.lines[moment]], Data.pal("F2"))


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
	ui.wager(offer, func(accepted: bool):
		ui.close()
		if accepted:
			run.accept(offer)
			sfx("accept"), 8.0)


func wagers_settled(results: Array) -> void:
	for r in results:
		if r[1]:
			ui.toast("%s WON  +%d Chips   Streak %d" % [r[0].title, r[0].payout, run.streak], Data.pal("N2"))
			sfx("streak" if run.streak in [3, 5] else "win")
		else:
			ui.toast("%s LOST  -%d Chips   Streak %d" % [r[0].title, r[0].stake, run.streak], Data.pal("R4"))
			if r[0].tier == "all_in":
				ui.say(Data.line("all_in_lost"))
			sfx("lose")


# --- Pickups, input, feel ---

func drop(kind: String, pos: Vector2, amount: int) -> void:
	var s := Sprite2D.new()
	s.texture = Data.piece({"coin": Data.CHIP, "bullets": Data.ROUND, "heart": Data.HEART}[kind])
	s.offset = Vector2(5 if kind == "bullets" else 2, 2)  # hud.png cells are filled from the top left
	s.material = bullets.material
	var area: Rect2 = rooms[here].rect.grow(-12)
	s.position = pos.clamp(area.position, area.end)
	layer.add_child.call_deferred(s)
	pickups.append({"kind": kind, "amount": amount, "node": s})


func _collect(delta: float) -> void:
	for p in pickups.duplicate():
		var to: Vector2 = player.position - p.node.position
		var reach := 500.0 if fighting == "" else 45.0  # everything flies in once the room is clear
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
	_look_around()
	if fighting != "":
		wagers_settled(run.wager_tick(delta))
	elif not choice.is_empty():
		_tick_choice(delta)
	_collect(delta)
	_shake = move_toward(_shake, 0.0, delta * 20.0)
	pain = move_toward(pain, 0.0, delta * 2.5)
	grim.set_shader_parameter("pain", pain)
	_dark = move_toward(_dark, 1.0 if run.twist == "dark" else 0.0, delta * 2.0)
	grim.set_shader_parameter("dark", _dark)
	grim.set_shader_parameter("eye", (player.position - camera.position + Vector2(240, 130)).round())
	grim.set_shader_parameter("dread", 1.0 - smoothstep(0.1, 0.6, float(run.hp) / run.max_hp))
	_cam = _cam.lerp(_camera_target(), 1.0 - exp(-8.0 * delta))
	camera.position = _cam.round()  # whole pixels, so the room never shimmers against the HUD
	camera.offset = (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.5).round()  # cosmetic randomness only


## A fight frames its whole room; the pot frames its circles; anywhere else the view follows the player.
func _camera_target() -> Vector2:
	var half := Vector2(240, 135)
	var to := player.position + player.aim * 18.0
	if not choice.is_empty():
		to = choice.at - Vector2(0, 22)
	elif fighting != "":
		var mid: Vector2 = rooms[fighting].rect.get_center() - Vector2(0, 16)  # the walls stand above the floor
		to = mid + (to - mid) * 0.25
	var top := Vector2(0, 20 if plan.halls.is_empty() and fighting == "" else 0)  # the gate stands taller than its wall
	return to.clamp(half - top, Vector2(plan.size * T) - half)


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
