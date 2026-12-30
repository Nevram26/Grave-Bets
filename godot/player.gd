class_name Player
extends CharacterBody2D

const RADIUS := 5.0
const HAND := Vector2(4, -4)  # where shots are aimed from, facing right; within RADIUS, so never in a wall
const BARREL := 12  # pixels from HAND to where shots start
const Art := preload("res://art/luciano/frames.gd")
const KICK := 0.2  # seconds for the gun to settle after a shot

var game: Game
var aim := Vector2.RIGHT
var target_at := Vector2.ZERO  # the cursor, even while a swing holds the aim still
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
var _shot := 9.0  # seconds since the last shot
var _left := false
var hero: Hero = null  # the weapon and picture of anyone but Luciano

@onready var figure: Node2D = $Figure  # drawn facing right, and flipped whole


## Takes a seat at the start of a stage. Anything a hero had saved up starts over.
func sit() -> void:
	if hero:
		hero.queue_free()
		hero = null
	alt_mag = Data.DERRINGER.mag
	figure.visible = game.run.who == "luciano"
	if not figure.visible:
		hero = Hero.new()
		hero.material = $Figure/Body.material
		add_child(hero)
		hero.sit(self, game.run.who)


func _physics_process(delta: float) -> void:
	for t in ["dash_cd", "iframes", "fire_cd", "active_cd", "alt_cd"]:
		set(t, maxf(get(t) - delta, 0.0))
	_point_at(aim_override if aim_override != null else get_global_mouse_position())
	_move(delta)
	if hero:
		hero.tick(delta)
		_clock += delta if velocity.x * (-1.0 if _left else 1.0) >= 0.0 else -delta
		hero.look(delta, _left, _clock)
		hero.modulate.a = _flicker()
		return
	_shoot(delta)
	_animate(delta)


## Aims from the hand, not the feet, so shots cross whatever the cursor is on.
func _point_at(target: Vector2) -> void:
	target_at = target
	if hero and hero.locked():
		return
	_left = target.x < global_position.x
	aim = (target - global_position - hand()).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.LEFT if _left else Vector2.RIGHT


func hand() -> Vector2:
	return HAND * Vector2(-1.0 if _left else 1.0, 1.0)


func _move(delta: float) -> void:
	var dir := Input.get_vector("left", "right", "up", "down")
	if dash_left > 0.0:
		dash_left -= delta
		velocity = _dash_vel
	elif hero and hero.push != Vector2.ZERO:
		velocity = hero.push
	else:
		velocity = velocity.move_toward(dir * Data.HEROES[game.run.who].speed * (hero.pace() if hero else 1.0) * (1.25 if game.run.drink_id == "espresso" else 1.0), 1100.0 * delta)  # ~0.09s to full speed or stop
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
		_shot = 0.0
		var b := game.bullets.add(muzzle(), aim, Data.DERRINGER.speed, roundi(Data.DERRINGER.damage * run.damage_mult()), false)
		b.chamber = "derringer"
		b.lift = barrel() - b.pos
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
	_shot = 0.0
	for a: float in angles:
		var b := game.bullets.add(muzzle(), aim.rotated(a), Data.REVOLVER.speed, dmg, false)
		b.chamber = c
		b.pierce = c == "black"
		b.lift = barrel() - b.pos
	game.sfx("shoot")
	game.shake(3.0 if c == "green" else 1.2)


## End of the barrel, or as far along it as is clear: never in a wall, never past a foe at point blank.
func muzzle() -> Vector2:
	var tip := global_position
	for d in BARREL + 1:
		var p := global_position + hand() + aim * d
		if game.is_solid(p):
			break
		tip = p
		if game.enemies.any(func(e: Enemy): return e.gap(p) < e.radius):
			break
	return tip


func use_active() -> void:
	if active_cd > 0.0:
		game.ui.toast(("Not yet: %ds." if hero else "The wheel is still turning: %ds.") % ceili(active_cd))
		return
	if hero:
		if hero.active():
			active_cd = Data.HEROES[game.run.who].active_cd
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


## Returns true if the hit landed. `from`: where it came from, so it can be blocked. `forced` is self-inflicted: it ignores i-frames, armor and wagers.
func hurt(dmg: int, forced := false, from := Vector2.INF) -> bool:
	if game.run.hp <= 0 or (iframes > 0.0 and not forced):
		return false
	if hero and not forced:
		dmg = hero.guard(dmg, from)
		if dmg <= 0:
			return true
	iframes = Data.PLAYER.hurt_iframes
	if game.run.armor > 0 and not forced:  # the marker takes the whole hit, so wagers never hear of it
		game.run.armor -= 1
		game.sfx("hit")
		game.shake(2.0)
		game.ui.popup("Blocked", global_position + Vector2(0, -16), "G4")
		return true
	if hero and dmg >= game.run.hp and hero.save():
		dmg = game.run.hp - 1
		iframes = 1.5
		game.ui.toast("Insurance pays out. Once.", Data.pal("G4"))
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
	_shot += delta
	var ahead := -1.0 if _left else 1.0
	if dash_left > 0.0:
		_show("dash" if _dash_vel.x * ahead >= 0.0 else "dodge", Data.PLAYER.dash_time - dash_left)
	elif game.pain > 0.3:  # it fades by 2.5 a second
		_show("hurt", (1.0 - game.pain) / 2.5)
	elif velocity.length() > 10.0:
		_show("walk", _clock if velocity.x * ahead >= 0.0 else -_clock)  # backing away steps backwards
	elif _shot < Art.ANIMS.attack[2]:
		_show("attack", _shot)
	else:
		_show("idle", _clock)
	figure.modulate.a = _flicker()


func _flicker() -> float:
	return 0.45 if iframes > 0.0 and fmod(iframes, 0.14) < 0.07 else 1.0


## Draws one moment of an animation, with the gun arm laid between the coat and the scarf.
func _show(anim: String, t: float) -> void:
	var a: Array = Art.ANIMS[anim]
	var i := floori(t / a[2] * a[1])
	i = a[0] + (posmod(i, a[1]) if a[3] else clampi(i, 0, a[1] - 1))
	figure.scale.x = -1.0 if _left else 1.0
	$Figure/Body.frame = i
	$Figure/Head.frame = i
	var kick := maxf(1.0 - _shot / KICK, 0.0) if _shot > 0.05 else 0.0  # the flash first, then the kick
	var deg := _aim_deg()
	var up := maxf(deg - kick * 25.0, -90.0)
	var arm := clampi(roundi(up / 180.0 * (Art.AIMS - 1)) + Art.AIMS / 2, 0, Art.AIMS - 1)
	var shoulder: Vector2 = Art.SHOULDER[i]
	for s: Sprite2D in [$Figure/Arm, $Figure/Raised]:
		s.visible = anim != "death"  # that one is drawn with its gun
		s.position = (shoulder - Vector2.from_angle(deg_to_rad(deg)) * kick * 2.0).round()
	$Figure/Arm.frame = arm
	$Figure/Raised.frame = arm + Art.AIMS
	$Figure/Puff.visible = _shot < 0.2 and anim != "death"
	$Figure/Puff.frame = 0 if _shot <= 0.05 else clampi(1 + int(_shot / 0.07), 1, 3)
	$Figure/Puff.position = (shoulder + _tip(up)).round()


## Degrees below level, facing right. The gun is held parallel to the shot, so a level shot is a level gun.
func _aim_deg() -> float:
	return rad_to_deg(Vector2(maxf(aim.x * (-1.0 if _left else 1.0), 0.0), aim.y).angle())


## Hand from shoulder. tools/figures/luciano.py draws the arm with the same sum.
static func reach(deg: float) -> Vector2:
	var q := deg_to_rad(deg)
	return Vector2(2.6 + 6.4 * cos(q) + 4.4 * pow(maxf(0.0, -sin(q)), 3.0), 1.6 + (9.2 if deg < 0.0 else 7.6) * sin(q))


static func _tip(deg: float) -> Vector2:
	return reach(deg) + Vector2(14, -2).rotated(deg_to_rad(deg))


## The drawn end of the barrel. Shots are only shown leaving from here; muzzle() is where they really start.
func barrel() -> Vector2:
	var at: Vector2 = Art.SHOULDER[$Figure/Body.frame] + _tip(_aim_deg())
	return global_position + figure.position + at * Vector2(-1.0 if _left else 1.0, 1.0)


## Plays his death with the world held still.
func fall() -> void:
	get_tree().paused = true
	if hero:
		hero.modulate.a = 1.0
		var times: Array = Data.figure(hero.who).anims.death[1]
		for i in times.size():
			game.grim.set_shader_parameter("pain", maxf(1.0 - i / 4.0, 0.0))
			hero.frame = Data.frame("death", 0.0, hero.who) + i
			await get_tree().create_timer(times[i] / 1000.0).timeout
		get_tree().paused = false
		return
	figure.modulate.a = 1.0
	var a: Array = Art.ANIMS.death
	for i: int in a[1]:
		game.grim.set_shader_parameter("pain", maxf(1.0 - i / 4.0, 0.0))  # game.gd fades it, but is held still too
		_show("death", (i + 0.5) / a[1] * a[2])
		await get_tree().create_timer(0.7 if i == a[1] - 1 else 0.08).timeout
	get_tree().paused = false


func _draw() -> void:
	draw_set_transform(Vector2(0, 6), 0.0, Vector2(12, 4))
	draw_circle(Vector2.ZERO, 1.0, Color(Data.INK, 0.55))
