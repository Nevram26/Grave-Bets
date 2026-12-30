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
	var color := Color.WHITE
	var card: Texture2D
	var hit: Array = []
	var grazed := false
	var life := 5.0

const CARDS := [preload("res://art/card_spades.png"), preload("res://art/card_hearts.png"),
	preload("res://art/card_clubs.png"), preload("res://art/card_diamonds.png")]

const EDGE := Color("12060c")  # dark rim, so shots show on any floor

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
			draw_circle(b.pos, b.radius + 3.5, EDGE)
			draw_circle(b.pos, b.radius + 2.5, Color("ff2e63"))
			if b.card:
				draw_set_transform(b.pos, b.vel.angle() + PI / 2, Vector2.ONE * 9.0 / b.card.get_height())
				draw_texture(b.card, -b.card.get_size() / 2)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_circle(b.pos, b.radius + 0.5, Color("fff1d6"))
		else:
			var tail := b.vel.normalized() * 6.0
			draw_line(b.pos - tail * 1.2, b.pos + tail * 0.2, EDGE, 5.0)
			draw_line(b.pos - tail, b.pos, b.color, 3.0)
			draw_circle(b.pos, 1.5, Color.WHITE)
