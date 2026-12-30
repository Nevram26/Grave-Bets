class_name Bullets
extends Node2D
## Every bullet in the room, player and enemy, stepped and drawn by one node.
# ponytail: O(bullets x enemies) scan; add a spatial grid if rooms ever pass ~1000 bullets.

class Bullet:
	var pos: Vector2
	var vel: Vector2
	var dmg := 0
	var radius := 2.5
	var hostile := false
	var pierce := false
	var chamber := ""
	var violet := false  # fans; the rest are fire
	var face := -1  # one of Val's cards: its suit, or 4 for the Joker
	var card := false  # dealt by a Ghost Dealer
	var hit: Array = []
	var grazed := false
	var life := 5.0
	var lift := Vector2.ZERO  # drawn this far from pos: it leaves the barrel and settles onto its path

const BALLS := preload("res://art/house/balls.png")
const CARD := preload("res://art/enemies/card.png")  # 8 steps of half a turn
const HAND := preload("res://art/heroes/card.png")  # a row per face, 8 steps of half a turn
const SLUGS := preload("res://art/house/slugs.png")
const SLUG := ["green", "red", "black", "hot", "derringer"]  # order of the cells in slugs.png

const EDGE := Color("12060c")  # dark rim, so attack warnings show on any floor

var game: Game
var list: Array[Bullet] = []
var ring := Vector2.ZERO  # middle of the cards around whoever Val has pinned
var ring_left := 0.0


func add(pos: Vector2, dir: Vector2, speed: float, dmg: int, hostile: bool) -> Bullet:
	var b := Bullet.new()
	b.pos = pos
	b.vel = dir * speed
	b.dmg = dmg
	b.hostile = hostile
	if hostile:
		b.radius = 3.0
	list.append(b)
	return b


func _physics_process(delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		if not _step(list[i], delta):
			list.remove_at(i)
	ring_left = maxf(ring_left - delta, 0.0)
	queue_redraw()


func _step(b: Bullet, delta: float) -> bool:
	b.pos += b.vel * delta
	b.lift = b.lift.move_toward(Vector2.ZERO, 90.0 * delta)
	b.life -= delta
	if b.life <= 0.0 or game.is_solid(b.pos):
		return false
	if b.hostile:
		var p := game.player
		if b.pos.distance_to(p.global_position) < b.radius + p.RADIUS:
			if p.dash_left > 0.0:
				if not b.grazed:
					b.grazed = true
					p.on_graze()
			elif p.hurt(b.dmg, false, b.pos - b.vel):
				return false
		return true
	for e: Enemy in game.enemies.duplicate():
		if e in b.hit or e.gap(b.pos) > b.radius + e.radius:
			continue
		b.hit.append(e)
		e.hurt(b.dmg, b.vel.normalized())
		if b.chamber == "green":
			game.drop("coin", b.pos, 5)
		if not b.pierce:
			return false
	return true


func _held(face: int, at: Vector2, turn: int) -> void:
	draw_texture_rect_region(HAND, Rect2((at - Vector2(9, 9)).round(), Vector2(18, 18)), Rect2(posmod(turn, 8) * 18, face * 18, 18, 18))


func _draw() -> void:
	for i in (8 if ring_left > 0.0 else 0):
		var a := TAU * i / 8.0 + ring_left * 2.0
		_held(i % 4, ring + Vector2(cos(a), sin(a) * 0.6) * 34.0 * minf(ring_left * 4.0, 1.0) + Vector2(0, -6), 4)
	for b in list:
		if b.card:
			draw_texture_rect_region(CARD, Rect2((b.pos + b.lift - Vector2(8, 8)).round(), Vector2(16, 16)), Rect2(posmod(int(b.life * 20.0), 8) * 16, 0, 16, 16))
		elif b.face >= 0:
			_held(b.face, b.pos + b.lift, int(b.life * 24.0))
		elif b.hostile:
			draw_texture_rect_region(BALLS, Rect2((b.pos + b.lift - Vector2(6, 6)).round(), Vector2(12, 12)), Rect2(12 if b.violet else 0, 0, 12, 12))
		else:
			draw_set_transform((b.pos + b.lift).round(), b.vel.angle())
			draw_texture_rect_region(SLUGS, Rect2(-11, -3, 15, 7), Rect2(SLUG.find(b.chamber) * 15, 0, 15, 7))
			draw_set_transform(Vector2.ZERO)
