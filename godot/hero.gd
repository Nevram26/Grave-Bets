class_name Hero
extends Sprite2D
## The four who don't carry the revolver. player.gd still moves, dashes and takes hits; this picks their weapon and their
## picture. A move is one animation from Data.HEROES that lands on set frames.

const Art := preload("res://art/heroes/frames.gd")
const GRIP := Vector2(18, -25)  # Val's deck from her position, facing right: where cards are seen to leave
const REELS := ["cherry", "gem", "seven", "bust"]
const BLAST := 84.0

var p: Player
var who := ""
var def: Dictionary
var move := ""
var anim := ""  # usually the move's own name
var clock := 0.0  # seconds into the move, at its own pace
var landed := 0  # hits of this move already dealt
var push := Vector2.ZERO  # carries the player along, instead of the keys
var blocking := false
# Everything below lasts for one stage.
var thrown := 0  # Val: every fifth card is the Joker
var comp := 0  # Buster: damage the House will cover
var hot := 0.0  # Buster: seconds of Max Bet left
var grudge := 0  # Silas: low rolls saved up for a good one
var count := 0  # Roxanne: what the shield shows
var doubled := false  # Roxanne: the next bash hits twice as hard
# Rolled ahead and shown in the corner of the HUD, like the revolver's chambers: you see it, you don't choose it.
var next_reel := "cherry"
var next_dice := [3, 5]
var next_card := 3
var insured := true  # Roxanne: her one save
var _struck: Array = []  # hit by this charge already
var _whirl := 0.0
var _link := 0  # Buster: where he is in his chain
var _rest := 0.0  # and how long since the last punch was free to follow
var _clang := 9.0  # seconds since the shield last took a hit


func sit(player: Player, id: String) -> void:
	p = player
	who = id
	def = Data.HEROES[id]
	var f: Dictionary = Art.ALL[id]
	texture = load("res://art/heroes/%s.png" % id)
	hframes = Art.COLS
	vframes = f.rows
	centered = false
	offset = -f.origin
	position = Vector2(0, 7)  # on the same ground as Luciano
	_roll_next()


func _roll_next() -> void:
	var g := p.game.run.rng("character")
	match who:
		"buster":
			next_reel = reel(p.game.run, hot > 0.0)
		"silas":
			next_dice = [g.randi_range(1, 6), g.randi_range(1, 6)]
		"roxanne":
			next_card = g.randi_range(1, 6)


func tick(delta: float) -> void:
	hot = maxf(hot - delta, 0.0)
	_clang += delta
	push = Vector2.ZERO
	if p.dash_left > 0.0 and move != "bust":
		move = ""
	if move != "":
		_advance(delta)
	var free: bool = p.dash_left <= 0.0 and (move == "" or _done())
	blocking = who == "roxanne" and free and Input.is_action_pressed("fire2")
	_rest = _rest + delta if free else 0.0
	if _rest > 0.4:
		_link = 0
	if not free or blocking:
		return
	if Input.is_action_pressed("fire"):
		match who:
			"valerie":
				thrown += 1
				start("joker" if thrown % 5 == 0 else "attack")
			"buster":
				var punch: String = def.chain[_link % 4]
				_link += 1
				start(punch, next_reel if punch == "attack" else "")
				if punch == "attack":
					_roll_next()
			_:
				start("attack")
	elif Input.is_action_pressed("fire2") and def.moves.has("heavy"):
		start("slam" if who == "buster" and move == "combo" else def.moves.heavy)  # straight on from the uppercut
		_link = 0


func start(id: String, look := "") -> void:
	move = ""  # lets go of the last swing's aim, or a held button would keep hitting the same way
	p._point_at(p.target_at)
	move = id
	anim = look if look != "" else id
	clock = 0.0
	landed = 0
	_struck = []
	_whirl = 0.0
	if id != "bust":
		p.game.sfx("dash" if who == "valerie" or id in ["jab", "cross", "body"] else "windup")


## Share of walking speed left.
func pace() -> float:
	return 0.5 if blocking else (def.moves[move].get("walk", 0.4) if move != "" and not _done() else 1.0)


## Aim and facing hold still through a swing, so it lands where it was thrown.
func locked() -> bool:
	return move != "" and not _done() and move != "spin"


## Far enough through to start something else.
func _done() -> bool:
	return clock >= def.moves[move].get("next", 99.0)


func _advance(delta: float) -> void:
	var m: Dictionary = def.moves[move]
	clock += delta * m.get("rate", 1.0) * (1.5 if hot > 0.0 and move != "special" else 1.0)
	while move != "" and landed < m.get("hits", []).size() and clock >= at(anim, m.hits[landed]):
		landed += 1
		_land(landed)
	if move == "spin":
		_spin(delta)
	elif move == "special" and who == "silas":
		_charge()
	if move != "" and clock >= Data.seconds(anim, who):
		move = ""


## When a frame of an animation comes up.
func at(name: String, frame_no: int) -> float:
	return Art.ALL[who].anims[name][1].slice(0, frame_no).reduce(func(a, b): return a + b, 0) / 1000.0


func _land(n: int) -> void:
	var game := p.game
	var run := game.run
	match who + " " + move:
		"valerie attack":
			_throw(0.0, def.damage, (thrown - 1) % 5)
			game.sfx("shoot2")
		"valerie joker":
			for i in 5:
				_throw((i - 2) * 0.2, def.joker if i == 2 else def.damage, 4 if i == 2 else [0, 1, 4, 2, 3][i])
			game.sfx("shoot")
			game.shake(2.0)
		"valerie special":
			_ante_up()
		"buster attack":
			_punch()
		"buster jab":
			strike(24, 16, 14)
		"buster cross":
			strike(26, 18, 22)
			game.shake(1.0)
		"buster body":
			strike(24, 18, 18)
			game.shake(1.0)
		"buster slam":
			strike(28, 30, 70, 0.6)
			game.sfx("slam")
			game.shake(6.0)
		"buster combo":
			strike(26, 18, 18 if n == 1 else 50)
			game.shake(1.5 if n == 1 else 4.0)
		"buster special":
			hot = def.hot
			_roll_next()
			game.sfx("win")
			game.ui.popup("Max Bet", global_position + Vector2(0, -44), "G4")
		"silas attack":
			var roll := next_dice
			_roll_next()
			var sum: int = roll[0] + roll[1]
			game.ui.popup("%d + %d" % roll, global_position + p.aim * 40 + Vector2(0, -30), "G4" if sum >= 8 else "B3")
			strike(44, 26, roundi(def.damage * roll_mult(sum, grudge)))
			grudge = 0 if sum >= 8 else (mini(grudge + 1, def.grudge_max) if sum <= 5 else grudge)
			game.sfx("slam")
			game.shake(4.0)
		"silas special":  # snake eyes: it hurts him, and he remembers it
			run.hp = maxi(run.hp - def.cost, 1)
			grudge = def.grudge_max
			game.sfx("hurt")
			game.ui.popup("1 + 1", global_position + Vector2(0, -40), "R4")
		"roxanne attack":
			strike(24, 22, bash())
			count = 0
			doubled = false
			game.sfx("slam")
			game.shake(3.0)
		"roxanne special":
			_blast()


func _throw(turn: float, dmg: int, face: int) -> void:
	var b := p.game.bullets.add(p.muzzle(), p.aim.rotated(turn), def.shot, roundi(dmg * p.game.run.damage_mult()), false)
	b.pierce = true
	b.face = face
	b.lift = global_position + GRIP * Vector2(scale.x, 1) - b.pos


## Hits everyone within `size` of a spot in front of you, unless a wall is between. Returns how many.
func strike(ahead: float, size: float, dmg: int, stun := 0.0) -> int:
	var spot := p.global_position + p.aim * ahead
	var n := 0
	for e: Enemy in p.game.enemies.duplicate():
		if e.gap(spot) <= size + e.radius and sees(e.global_position):
			_hurt(e, dmg, stun)
			n += 1
	return n


func _hurt(e: Enemy, dmg: int, stun := 0.0) -> void:
	e.hurt(roundi(dmg * p.game.run.damage_mult()), p.global_position.direction_to(e.global_position))
	if stun > 0.0 and e.hp > 0:
		e.stun(stun)


func sees(to: Vector2) -> bool:
	var from := p.global_position
	var steps := ceili(from.distance_to(to) / 6.0)
	return range(1, steps).all(func(i): return not p.game.is_solid(from.lerp(to, i / float(steps))))


# --- Val ---

## Ante Up: drags the room to one spot in front of her and pins it there in a ring of cards.
func _ante_up() -> void:
	var spot := p.global_position
	for d in range(4, 60, 4):  # as far ahead as is clear
		if p.game.is_solid(p.global_position + p.aim * (d + 8)):
			break
		spot = p.global_position + p.aim * d
	for e: Enemy in p.game.enemies.duplicate():
		if e.global_position.distance_to(p.global_position) > def.reach or not sees(e.global_position):
			continue
		_hurt(e, def.damage, def.trap)
		if e.hp > 0 and not e.def.has("boss"):
			e.pull = spot
	p.game.bullets.ring = spot
	p.game.bullets.ring_left = def.trap


# --- Buster ---

## The fist's reels. Max Bet takes the busts off.
static func reel(run: RunState, max_bet: bool) -> String:
	var w: Array = [30, 35, 35, 0] if max_bet else [45, 28, 10 + run.luck() / 10, 15]
	return REELS[run.rng("character").rand_weighted(PackedFloat32Array(w))]


func _punch() -> void:
	var game := p.game
	var hit := strike(26, 20, roundi(def.damage * def.reels[anim]))
	game.shake(5.0 if anim == "seven" else 2.5)
	if hit == 0:
		return  # nothing in the slot, nothing out of it
	var over := global_position + Vector2(0, -48)
	match anim:
		"cherry":
			comp = mini(comp + def.comp, def.comp_max)
			game.ui.popup("Comped", over, "N2")
		"gem":
			game.run.earn(def.gem)
			game.sfx("chip")
			game.ui.popup("+%d Chips" % def.gem, over, "G4")
		"seven":
			game.sfx("win")
			game.ui.popup("777", over, "R4")
		"bust":
			game.run.hp = maxi(game.run.hp - def.bust, 1)
			game.sfx("lose")
			game.ui.popup("Bust", over, "R4")


# --- Silas ---

## Seven is an ordinary hit. A good roll spends every low one before it.
static func roll_mult(sum: int, saved: int) -> float:
	return sum / 7.0 * (1.0 + (0.25 * saved if sum >= 8 else 0.0))


## Goes round for as long as the button is held.
func _spin(delta: float) -> void:
	var from := at("spin", 4)
	var to := at("spin", 14)
	if clock < from or clock >= to and not Input.is_action_pressed("fire2"):
		return
	if clock >= to:
		clock -= to - from
	_whirl -= delta
	if _whirl <= 0.0:
		_whirl = 0.28
		strike(0, 46, def.spin)
		p.game.sfx("dash")


func _charge() -> void:
	if clock < at("special", 11) or clock >= at("special", 23):
		return
	push = p.aim * def.charge
	p.iframes = maxf(p.iframes, 0.1)
	for e: Enemy in p.game.enemies.duplicate():
		if not e in _struck and e.gap(p.global_position) <= 16 + e.radius:
			_struck.append(e)
			_hurt(e, def.charge_damage, 0.6)
			p.game.shake(3.0)


# --- Roxanne ---

func bash() -> int:
	return (def.damage + def.per_count * count) * (2 if doubled else 1)


## Her next card goes on the count. Twenty-one pays the whole table; past it, the shield breaks.
func draw_card() -> void:
	count += next_card
	_roll_next()
	p.game.ui.popup(str(count), global_position + Vector2(0, -46), "G4" if count <= 21 else "R4")
	if count == 21:
		p.iframes = maxf(p.iframes, 0.8)
		start("special")
	elif count > 21:
		count = 0
		doubled = false
		p.game.sfx("lose")
		p.game.ui.popup("Bust", global_position + Vector2(0, -56), "R4")
		start("bust")


func _blast() -> void:
	count = 0
	doubled = false
	strike(0, BLAST, def.blast, 1.6)
	for b in p.game.bullets.list:
		if b.hostile and b.pos.distance_to(p.global_position) < BLAST:
			b.life = 0.0
	p.game.sfx("win")
	p.game.shake(7.0)


# --- Shared ---

## E. Returns false when it can't be used now, so the wait isn't spent.
func active() -> bool:
	if move != "" and not _done():
		return false
	if who == "roxanne":
		doubled = true
		draw_card()
	else:
		start("special")
	return true


## What gets through of a hit from `from`.
func guard(dmg: int, from: Vector2) -> int:
	if blocking and from != Vector2.INF and p.global_position.direction_to(from).dot(p.aim) > 0.0:
		_clang = 0.0
		blocking = false  # one hit a frame, so a volley can't run past a bust
		p.game.sfx("hit")
		p.game.shake(1.5)
		draw_card()
		return 0
	var paid := mini(comp, dmg)
	comp -= paid
	return dmg - paid


## Insurance Policy: once a stage, the hit that would finish her doesn't.
func save() -> bool:
	if who != "roxanne" or not insured:
		return false
	insured = false
	return true


func look(delta: float, left: bool, walked: float) -> void:
	scale.x = -1.0 if left else 1.0
	if move != "":
		frame = Data.frame(anim, clock / Data.seconds(anim, who), who)
	elif p.dash_left > 0.0:
		frame = Data.frame("dash", 1.0 - p.dash_left / Data.PLAYER.dash_time, who)
	elif blocking or _clang < 0.12:
		frame = Data.frame("block", 0.0, who) + (3 if _clang < 0.12 else 2)
	elif p.game.pain > 0.3:
		frame = Data.frame("hurt", (1.0 - p.game.pain) / 2.5 / Data.seconds("hurt", who), who)
	elif p.velocity.length() > 10.0:
		frame = Data.loop("walk", walked * 1.4, who)
	else:
		frame = Data.loop("idle", walked, who)


## What comes next: cells of art/heroes/next.png, then how many of how many pips are lit under them.
func upcoming() -> Array:
	match who:
		"valerie":
			var n := thrown % 5
			return [[4 if n == 4 else n], n + 1, 5]
		"buster":
			return [[6 + REELS.find(next_reel)], _link % 4 + 1, 4]
		"silas":
			return [[9 + next_dice[0], 9 + next_dice[1]], grudge, def.grudge_max]
	return [[5], 0, 0]


## The one line of the HUD that is about the weapon.
func status() -> Array:
	match who:
		"valerie":
			var n := 5 - thrown % 5
			return ["Joker next" if n == 1 else "Joker in %d" % n, "V4" if n == 1 else "B4"]
		"buster":
			return ["Max Bet", "G4"] if hot > 0.0 else ["Comped %d" % comp, "N2" if comp > 0 else "B4"]
		"silas":
			return ["Grudge %d/%d" % [grudge, def.grudge_max], "R4" if grudge > 0 else "B4"]
	return ["Broken", "R4"] if move == "bust" else ["Count %d%s" % [count, " x2" if doubled else ""], "G4" if count > 0 else "B4"]
