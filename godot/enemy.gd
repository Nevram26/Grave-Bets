class_name Enemy
extends CharacterBody2D
## Data-driven enemy: MOVE -> TELEGRAPH -> ACT -> RECOVER. Damage only happens in ACT.

enum { MOVE, TELEGRAPH, ACT, RECOVER }
const RISE := 0.45  # seconds to climb out of the floor; harmless until then
const GROUND := 7.0  # from its position down to its soles, as for Luciano
const WARN := Color(1.0, 0.45, 0.4)
const STRIKE := 0.36  # length of the attack animation on the older sheets

var game: Game
var def: Dictionary
var hp := 1
var max_hp := 1
var elite := false
var radius := 7.0
var state := MOVE
var _timer := 0.0
var _cd := 0.0
var _attack: Dictionary
var _aim := Vector2.RIGHT
var _phase := 1
var _flash := 0.0
var _clock := 0.0
var _size := 1.0
var _spawn := RISE
var _strike := 9.0  # seconds since the attack landed
var _ouch := 0.0
var _struck := false
var _shots := 0
var _strafe := 1.0
var stunned := 0.0
var pull := Vector2.INF  # where a stunned one is being dragged
var _reach := 0.0  # how far up from its feet a tall one can be shot

@onready var body: Sprite2D = $Body


func setup(g: Game, id: String, is_elite: bool, hp_mult: float) -> void:
	game = g
	def = Data.ENEMIES[id]
	elite = is_elite
	max_hp = roundi(def.hp * hp_mult * (3.0 if elite else 1.0))
	hp = max_hp
	_cd = game.run.rng("enemy").randf_range(0.7, 1.6)
	_strafe = 1.0 if game.run.rng("enemy").randf() < 0.5 else -1.0


func _ready() -> void:
	Data.dress(body, def.sprite)
	var tint := Data.FIGURE
	if Data.Foes.ALL.has(def.sprite):  # drawn at full size, so an elite is gold but no bigger
		radius = def.get("radius", 7.0)
		body.position.y = GROUND
		_reach = Data.Foes.ALL[def.sprite].tall - GROUND - radius
	else:
		var s := 2.6 if def.has("boss") else (1.6 if elite else 1.0)
		_size = s
		if elite:
			body.scale = Vector2.ONE * s
		# Stand the feet on the shadow, whatever the frame size.
		body.position.y = 6.0 * s - (body.texture.get_height() / Data.SHEET / 2.0 - 3.0) * body.scale.y
		radius = 7.0 * s
	if elite:
		body.self_modulate = Color("ffd76a") * tint


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_ouch = maxf(_ouch - delta, 0.0)
	_strike += delta
	_spawn = maxf(_spawn - delta, 0.0)
	var to: Vector2 = game.player.global_position - global_position
	velocity = Vector2.ZERO
	if stunned > 0.0:
		stunned -= delta
		if pull != Vector2.INF and global_position.distance_to(pull) > radius + 4.0:
			velocity = global_position.direction_to(pull) * 320.0
		if stunned <= 0.0:
			pull = Vector2.INF
	else: match state:
		MOVE when _spawn <= 0.0:
			_steer(to)
			_cd -= delta
			if _cd <= 0.0:
				_begin(to)
		TELEGRAPH:
			_timer -= delta
			if _timer <= 0.0:
				_execute()
		ACT:
			_act(delta)
		RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				state = MOVE
	move_and_slide()
	_clock += delta
	body.frame = _frame()
	# It faces you, but sees an attack through the way it was aimed.
	body.flip_h = (_aim.x if state == TELEGRAPH or _strike < Data.seconds("attack", def.sprite, STRIKE) else to.x) < 0.0
	if not body.centered:
		var f: Dictionary = Data.Foes.ALL[def.sprite]
		body.offset.x = f.origin.x - f.size.x if body.flip_h else -f.origin.x
	body.modulate = Color(4, 4, 4) if _flash > 0.0 else Color.WHITE
	queue_redraw()


func _frame() -> int:
	if _spawn > 0.0:
		return Data.frame("death", _spawn / RISE, def.sprite)  # dying in reverse: it climbs out of the floor
	if state == TELEGRAPH:
		return Data.frame("windup", 1.0 - _timer / float(_attack.tele), def.sprite)
	var strike := Data.seconds("attack", def.sprite, STRIKE)
	if state == ACT and _attack.shape == "spiral":
		return Data.loop("attack", _clock, def.sprite)
	if state == ACT or _strike < strike:
		return Data.frame("attack", _strike / strike, def.sprite)
	if _ouch > 0.0:
		return Data.frame("hurt", 1.0 - _ouch / Data.seconds("hurt", def.sprite, 0.16), def.sprite)
	return Data.loop("walk" if velocity.length() > 5.0 else "idle", _clock, def.sprite)


func _steer(to: Vector2) -> void:
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var move := game.way(global_position, game.player.global_position) if dist > def.keep + 12.0 else (-dir if dist < def.keep - 12.0 else dir.orthogonal() * _strafe)
	for other: Enemy in game.enemies:  # keep a crowd from stacking into one sprite
		var gap := global_position - other.global_position
		if other != self and gap.length() < radius + other.radius + 4.0:
			move += gap.normalized() * 0.8
	velocity = move.limit_length() * def.speed
	if get_slide_collision_count() > 0:
		_strafe = -_strafe


func _begin(to: Vector2) -> void:
	var ids: Array = def.phase2 if _phase == 2 and def.has("phase2") else def.attacks
	ids = ids.filter(func(a): return to.length() <= Data.ATTACKS[a].range)
	if ids.is_empty():
		return
	_attack = Data.ATTACKS[game.run.pick("enemy", ids)]
	_aim = to.normalized()  # locked now, so sidestepping the telegraph works
	_timer = _attack.tele
	state = TELEGRAPH
	game.sfx("windup")


func _execute() -> void:
	state = ACT
	_strike = 0.0
	_struck = false
	_shots = 0
	match _attack.shape:
		"fan":
			var arc := deg_to_rad(_attack.arc)
			for i: int in _attack.count:
				_shoot(_aim.rotated(-arc / 2 + arc * i / (_attack.count - 1)))
			_recover()
		"ring":
			for i: int in _attack.count:
				_shoot(_aim.rotated(TAU * (i + 0.5) / _attack.count))
			_recover()
		"slam":
			if global_position.distance_to(game.player.global_position) <= _attack.radius + Player.RADIUS:
				game.player.hurt(_attack.dmg, false, global_position)
			game.sfx("slam")
			game.shake(4.0)
			_recover()
		"lunge":
			_timer = _attack.dist / _attack.speed
		"spiral":
			_timer = _attack.time


func _act(delta: float) -> void:
	_timer -= delta
	match _attack.shape:
		"lunge":
			velocity = _aim * _attack.speed
			if not _struck and global_position.distance_to(game.player.global_position) < radius + Player.RADIUS:
				_struck = game.player.hurt(_attack.dmg, false, global_position)
		"spiral":
			var due := int((1.0 - maxf(_timer, 0.0) / _attack.time) * _attack.count)
			while _shots < due:
				_shoot(_aim.rotated(_shots * 0.62))
				_shots += 1
	if _timer <= 0.0:
		_recover()


func _recover() -> void:
	state = RECOVER
	_timer = _attack.recover
	_cd = _attack.cd * (0.7 if _phase == 2 or elite else 1.0)


func _shoot(dir: Vector2) -> void:
	var b := game.bullets.add(global_position + dir * radius, dir, _attack.speed * (1.25 if game.run.twist == "fast" else 1.0), _attack.dmg, true)
	b.card = def.sprite == "dealer"
	b.lift.y = -_reach / 2.0  # leaves the hands, then settles onto its path
	if _attack.shape != "ring":
		b.violet = true


## Distance from a point to the middle of the body: a spot on the older ones, an upright line in the tall ones.
func gap(p: Vector2) -> float:
	var d := p - global_position
	d.y -= clampf(d.y, -_reach, 0.0)
	return d.length()


## Drops whatever it was about to do. Bosses don't stop for anyone.
func stun(secs: float) -> void:
	if def.has("boss"):
		return
	stunned = maxf(stunned, secs)
	state = MOVE
	_cd = maxf(_cd, 0.5)


func hurt(dmg: int, push := Vector2.ZERO) -> void:
	if hp <= 0:
		return
	hp -= dmg
	_flash = 0.08
	_ouch = Data.seconds("hurt", def.sprite, 0.16)
	game.sfx("hit")
	game.ui.popup(str(dmg), global_position + Vector2(0, -12 - _reach))
	if not def.has("boss") and state != ACT:
		move_and_collide(push * 2.0)
	if hp <= 0:
		game.enemy_died(self)
	elif _phase == 1 and (elite or def.has("boss")) and hp * 2 <= max_hp:
		_phase = 2
		game.enemy_phase_two(self)


func _draw() -> void:
	draw_set_transform(Vector2(0, 6 * _size), 0.0, Vector2(1.0, 0.45))  # flat, so big ones stand rather than hover
	draw_circle(Vector2.ZERO, radius * 0.9, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	if hp < max_hp and not def.has("boss"):
		var w := radius * 2.0
		draw_rect(Rect2(-w / 2, -_reach - radius - 9, w, 2), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-w / 2, -_reach - radius - 9, w * hp / max_hp, 2), Color("ff5a4f"))
	if state != TELEGRAPH:
		return
	var t := 1.0 - _timer / float(_attack.tele)
	var fill := Color(1.0, 0.18, 0.3, 0.12 + 0.25 * t)
	match _attack.shape:
		"lunge":
			var side := _aim.orthogonal() * radius
			var end: Vector2 = _aim * _attack.dist
			draw_line(Vector2.ZERO, end, fill, radius * 2)
			_warn([side, end + side, end - side, -side])
			_warn([Vector2.ZERO, end * t])
		"fan":
			var arc := deg_to_rad(_attack.arc)
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 13:
				pts.append(_aim.rotated(-arc / 2 + arc * i / 12.0) * 70.0)
			draw_colored_polygon(pts, fill)
			pts.append(Vector2.ZERO)
			_warn(pts)
			_warn_arc(70.0 * t, _aim.angle() - arc / 2, _aim.angle() + arc / 2)
		"slam":
			draw_circle(Vector2.ZERO, _attack.radius, fill)
			_warn_arc(_attack.radius)
			draw_circle(Vector2.ZERO, _attack.radius * t, fill)
		_:
			_warn_arc(radius + 14.0 * (1.0 - t))
			draw_circle(Vector2.ZERO, radius + 4.0, fill)


## Warning lines have a dark rim, so they show on neon and white floors alike.
func _warn(pts: PackedVector2Array) -> void:
	draw_polyline(pts, Bullets.EDGE, 3.5)
	draw_polyline(pts, WARN, 1.5)


func _warn_arc(r: float, from := 0.0, to := TAU) -> void:
	draw_arc(Vector2.ZERO, r, from, to, 40, Bullets.EDGE, 3.5)
	draw_arc(Vector2.ZERO, r, from, to, 40, WARN, 1.5)
