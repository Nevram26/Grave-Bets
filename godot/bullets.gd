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
	var hit: Array = []
	var grazed := false
	var life := 5.0

const BALLS := preload("res://art/house/balls.png")
const SLUGS := preload("res://art/house/slugs.png")
const SLUG := ["green", "red", "black", "hot", "derringer"]  # order of the cells in slugs.png

const EDGE := Color("12060c")  # dark rim, so attack warnings show on any floor

var game: Game
var list: Array[Bullet] = []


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
	queue_redraw()


func _step(b: Bullet, delta: float) -> bool:
	b.pos += b.vel * delta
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
			elif p.hurt(b.dmg):
				return false
		return true
	for e: Enemy in game.enemies.duplicate():
		if e in b.hit or b.pos.distance_to(e.global_position) > b.radius + e.radius:
			continue
		b.hit.append(e)
		e.hurt(b.dmg, b.vel.normalized())
		if b.chamber == "green":
			game.drop("coin", b.pos, 5)
		if not b.pierce:
			return false
	return true


func _draw() -> void:
	for b in list:
		if b.hostile:
			draw_texture_rect_region(BALLS, Rect2((b.pos - Vector2(6, 6)).round(), Vector2(12, 12)), Rect2(12 if b.violet else 0, 0, 12, 12))
		else:
			draw_set_transform(b.pos.round(), b.vel.angle())
			draw_texture_rect_region(SLUGS, Rect2(-11, -3, 15, 7), Rect2(SLUG.find(b.chamber) * 15, 0, 15, 7))
			draw_set_transform(Vector2.ZERO)
