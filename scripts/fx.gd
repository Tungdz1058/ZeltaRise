class_name Fx
extends Node2D
## Tia đạn, hạt máu, mảnh vụn. Chỉ để nhìn, không ảnh hưởng luật chơi.
var arena: Arena
var game: Game
var shots: Array = []   # [vị trí, vận tốc, thời gian còn lại]
var bits: Array = []    # [vị trí, vận tốc, thời gian, màu, cỡ]
const UP := Vector2(0, -9)

func shot(p: Vector2, ang: float) -> void:
	shots.append([p + Vector2.from_angle(ang) * 14.0, Vector2.from_angle(ang) * Tuning.BULLET_SPEED, Tuning.BULLET_LIFE])

func burst(p: Vector2, ang: float, n: int, c: Color, spd := 90.0) -> void:
	for i in n:
		bits.append([p + UP, Vector2.from_angle(ang + randf_range(-0.8, 0.8)) * spd * randf_range(0.3, 1.2) + Vector2(0, -20), randf_range(0.15, 0.4), c.darkened(randf() * 0.3), randf_range(1, 2.4)])

func _process(dt: float) -> void:
	var a: Array = []
	for s: Array in shots:
		s[2] -= dt
		var gone: bool = s[2] <= 0.0
		for k in 2:
			s[0] += s[1] * dt * 0.5
			if gone:
				break
			if arena.is_solid(s[0].x, s[0].y):
				burst(s[0], s[1].angle() + PI, 4, Color("ffd27a"), 70.0)
				gone = true
			elif game.zombie_near(s[0]):
				gone = true
		if not gone:
			a.append(s)
	shots = a
	a = []
	for b: Array in bits:
		b[2] -= dt
		if b[2] > 0.0:
			b[0] += b[1] * dt
			b[1] *= 0.93
			a.append(b)
	bits = a
	queue_redraw()

func _draw() -> void:
	for s: Array in shots:
		var d: Vector2 = s[1].normalized()
		draw_line(s[0] + UP - d * 13.0, s[0] + UP, Color(1, 0.72, 0.3, 0.55), 2.0)
		draw_line(s[0] + UP - d * 5.0, s[0] + UP, Color(1, 0.96, 0.75), 1.5)
	for b: Array in bits:
		draw_rect(Rect2(b[0], Vector2(b[4], b[4])), b[3])

class Decals extends Node2D:
	var tex: Texture2D = load("res://assets/img/blood.png")
	var spots: Array = []
	func add(p: Vector2) -> void:
		spots.append([p, randi() % 4])
		if spots.size() > 260:
			spots.pop_front()
		queue_redraw()
	func _draw() -> void:
		for i in spots.size():
			var s: Array = spots[i]
			draw_texture_rect_region(tex, Rect2(s[0] - Vector2(12, 14), Vector2(24, 24)), Rect2(s[1] * 24, 0, 24, 24), Color(1, 1, 1, 0.8))
