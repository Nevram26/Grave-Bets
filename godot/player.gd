class_name Player
extends CharacterBody2D

const RADIUS := 5.0
const HAND := Vector2(4, -4)  # where the gun arm pivots, facing right; within RADIUS, so never in a wall
const GUN_REST := -4.0  # gun.offset.x between shots
const BARREL := 12  # pixels from HAND to the end of the barrel

var game: Game
var aim := Vector2.RIGHT
var aim_override: Variant = null  # set by tests/play.gd to aim without a mouse
var dash_left := 0.0
var dash_cd := 0.0
var iframes := 0.0
var fire_cd := 0.0
var reload_left := 0.0
var active_cd := 0.0
var alt_mag: int = Data.DERRINGER.mag
var alt_cd := 0.0
var alt_reload := 0.0
var _dash_vel := Vector2.ZERO
var _clock := 0.0
var _flash_left := 0.0

@onready var body: Sprite2D = $Body
@onready var gun: Sprite2D = $Gun
@onready var flash: Sprite2D = $Gun/Flash


func _ready() -> void:
	flash.visible = false


func _physics_process(delta: float) -> void:
	for t in ["dash_cd", "iframes", "fire_cd", "active_cd", "alt_cd"]:
		set(t, maxf(get(t) - delta, 0.0))
	_point_at(aim_override if aim_override != null else get_global_mouse_position())
	_move(delta)
	_shoot(delta)
	_animate(delta)


## Aims from the hand, not the feet, so shots cross whatever the cursor is on.
func _point_at(target: Vector2) -> void:
	var left := target.x < global_position.x
	body.flip_h = left
	gun.flip_v = left
	gun.position = HAND * Vector2(-1.0 if left else 1.0, 1.0)
	aim = (target - global_position - gun.position).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.LEFT if left else Vector2.RIGHT
	gun.rotation = aim.angle()


func _move(delta: float) -> void:
	var dir := Input.get_vector("left", "right", "up", "down")
	if dash_left > 0.0:
		dash_left -= delta
		velocity = _dash_vel
	else:
		velocity = velocity.move_toward(dir * Data.PLAYER.speed * (1.25 if game.run.drink_id == "espresso" else 1.0), 1100.0 * delta)  # ~0.09s to full speed or stop
		if Input.is_action_just_pressed("dash") and dash_cd <= 0.0 and game.run.twist != "no_dash":
			_dash_vel = (dir if dir != Vector2.ZERO else aim).normalized() * Data.PLAYER.dash_dist / Data.PLAYER.dash_time
			dash_left = Data.PLAYER.dash_time
			dash_cd = Data.PLAYER.dash_cd * (0.6 if game.run.drink_id == "espresso" else 1.0)
			iframes = maxf(iframes, Data.PLAYER.dash_iframes)
			game.sfx("dash")
	move_and_slide()


func _shoot(delta: float) -> void:
	var run := game.run
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			run.reload()
			game.sfx("reload")
	elif Input.is_action_just_pressed("reload"):
		start_reload()
	elif Input.is_action_pressed("fire") and fire_cd <= 0.0:
		fire_cd = Data.REVOLVER.cd
		if run.cylinder.is_empty():
			if run.reserve > 0:
				start_reload()
			elif Input.is_action_just_pressed("fire"):
				game.sfx("empty")
				game.ui.toast("\"Story of my life.\"  Out of ammo: right click fires the Derringer.")
		else:
			_fire_chamber(run.fire())

	if alt_reload > 0.0:
		alt_reload -= delta
		if alt_reload <= 0.0:
			alt_mag = Data.DERRINGER.mag
	elif Input.is_action_pressed("fire2") and alt_cd <= 0.0:
		alt_cd = Data.DERRINGER.cd
		alt_mag -= 1
		if alt_mag <= 0:
			alt_reload = Data.DERRINGER.reload
		var b := game.bullets.add(muzzle(), aim, Data.DERRINGER.speed, roundi(Data.DERRINGER.damage * run.damage_mult()), false)
		b.chamber = "derringer"
		_flash()
		game.sfx("shoot2")


func start_reload() -> void:
	var run := game.run
	if reload_left <= 0.0 and run.reserve > 0 and (run.russian or run.cylinder.size() < run.mag() or "skull" in run.cylinder):
		reload_left = Data.REVOLVER.reload * (1.0 - 0.06 * int(Save.meta.upgrades.get("reload", 0)))


func _fire_chamber(c: String) -> void:
	if c == "skull":
		game.ui.toast("BANG. That one was yours.", Data.pal("R4"))
		game.shake(6.0)
		hurt(Data.SKULL_DAMAGE, true)
		return
	var dmg := roundi(Data.REVOLVER.damage * Data.CHAMBERS[c].mult * game.run.damage_mult())
	var angles := [0.0]
	if game.run.has("split_hand") and game.run.shots % 3 == 0:
		angles = [0.0, -0.22, 0.22]
	for a: float in angles:
		var b := game.bullets.add(muzzle(), aim.rotated(a), Data.REVOLVER.speed, dmg, false)
		b.chamber = c
		b.pierce = c == "black"
	game.sfx("shoot")
	game.shake(3.0 if c == "green" else 1.2)
	gun.offset.x = GUN_REST - 3.0
	_flash()


func _flash() -> void:
	flash.visible = true
	_flash_left = 0.05


## End of the barrel, or as far along it as is clear: never in a wall, never past a foe at point blank.
func muzzle() -> Vector2:
	var tip := global_position
	for d in BARREL + 1:
		var p := global_position + gun.position + aim * d
		if game.is_solid(p):
			break
		tip = p
		if game.enemies.any(func(e: Enemy): return p.distance_to(e.global_position) < e.radius):
			break
	return tip


func use_active() -> void:
	if active_cd > 0.0:
		game.ui.toast("The wheel is still turning: %ds." % ceili(active_cd))
		return
	active_cd = Data.PLAYER.active_cd
	reload_left = 0.0
	game.run.spin_russian()
	game.sfx("spin")
	game.ui.toast("Russian Roulette: %d rounds at 2x, 1 is yours. Reload to walk away." % (game.run.mag() - 1), Data.pal("F3"))


func on_graze() -> void:
	var run := game.run
	if run.has("close_shave") and run.reserve > 0 and run.cylinder.size() < run.mag():
		run.reserve -= 1
		run.cylinder.append("red")
		game.sfx("chip")


## Returns true if the hit landed. `forced` is self-inflicted: it ignores i-frames, armor and wagers.
func hurt(dmg: int, forced := false) -> bool:
	if game.run.hp <= 0 or (iframes > 0.0 and not forced):
		return false
	iframes = Data.PLAYER.hurt_iframes
	if game.run.armor > 0 and not forced:  # the marker takes the whole hit, so wagers never hear of it
		game.run.armor -= 1
		game.sfx("hit")
		game.shake(2.0)
		game.ui.popup("Blocked", global_position + Vector2(0, -16), "G4")
		return true
	game.run.take_damage(dmg)
	game.sfx("hurt")
	game.shake(5.0)
	game.pain = 1.0
	if game.run.hp <= 0:
		game.die.call_deferred()
	elif not forced:
		game.wagers_settled(game.run.wager_event("hit"))
	return true


func _animate(delta: float) -> void:
	_clock += delta
	if dash_left > 0.0:
		body.frame = Data.frame("windup", 0.0)  # his sheet keeps the dash there
	else:
		body.frame = Data.frame("hurt", 0.0) if game.pain > 0.55 else Data.loop("walk" if velocity.length() > 10.0 else "idle", _clock)
	gun.visible = dash_left <= 0.0
	_flash_left -= delta
	flash.visible = _flash_left > 0.0
	body.modulate = Color(1, 1, 1, 0.45) if iframes > 0.0 and fmod(iframes, 0.14) < 0.07 else Color.WHITE
	gun.modulate = body.modulate
	gun.offset.x = move_toward(gun.offset.x, GUN_REST, delta * 20.0)


func _draw() -> void:
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(12, 4))
	draw_circle(Vector2.ZERO, 1.0, Color(Data.INK, 0.55))
