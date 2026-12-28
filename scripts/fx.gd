class_name Fx
extends Node2D
## Tia đạn, hạt máu, mảnh vụn. Chỉ để nhìn, không ảnh hưởng luật chơi.
var arena: Arena
var game: Game
var shots: Array = []   # [vị trí, vận tốc, thời gian còn lại]
var nades: Array = []   # [từ, tới, tổng thời gian, đã qua]
var rings: Array = []   # [vị trí, tiến độ, bán kính, màu, thời gian]
var booms: Array = []   # [vị trí, thời gian đã nổ]
var bits: Array = []    # [vị trí, vận tốc, thời gian, màu, cỡ]
var globs: Array = []   # axit đang bay: [từ, tới, tổng thời gian, đã qua]
var bolts: Array = []   # [từ, tới, tiến độ]
const UP := Vector2(0, -9)

func shot(p: Vector2, ang: float, g := 0) -> void:
	for a in Items.fan(g, ang):
		shots.append([p + Vector2.from_angle(a) * 14.0, Vector2.from_angle(a) * Tuning.G_SPEED[g], Tuning.G_LIFE[g], g])
		if g == Items.FLAME:  # thêm vài đốm lửa cho đầy luồng
			shots.append([p + Vector2.from_angle(a) * 9.0, Vector2.from_angle(a + randf_range(-0.1, 0.1)) * Tuning.G_SPEED[g] * 0.92, Tuning.G_LIFE[g] * 0.9, g])

func ring(p: Vector2, r: float, c: Color, time := 0.6) -> void:
	rings.append([p, 0.0, r, c, time])

## Tia điện ngoằn ngoèo giữa hai điểm.
func zap(a: Vector2, b: Vector2) -> void:
	bolts.append([a - Vector2(0, 40), b - Vector2(0, 18), 0.0])

func boom(p: Vector2) -> void:
	booms.append([p, 0.0])
	burst(p, 0.0, 14, Color("d8f25a"), 170.0)
	burst(p, PI, 14, Color("ffb454"), 170.0)
	burst(p, -PI / 2, 10, Color("6f8f54"), 150.0)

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
			if arena.is_solid(s[0].x, s[0].y) and s[3] == Items.FLAME:
				gone = true
			elif arena.is_solid(s[0].x, s[0].y):
				burst(s[0], s[1].angle() + PI, 4, Color("ffd27a"), 70.0)
				gone = true
			elif not s[3] in [Items.SNIPER, Items.FLAME] and game.zombie_near(s[0]):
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
	for b: Array in booms:
		b[1] += dt * 2.8
	for n: Array in nades:
		n[3] += dt
	for z: Array in bolts:
		z[2] += dt * 1.1
	bolts = bolts.filter(func(z: Array) -> bool: return z[2] < 1.0)
	for n: Array in globs:
		n[3] += dt
	globs = globs.filter(func(n: Array) -> bool: return n[3] < n[2])
	nades = nades.filter(func(n: Array) -> bool: return n[3] < n[2])
	for r: Array in rings:
		r[1] += dt / r[4]
	rings = rings.filter(func(r: Array) -> bool: return r[1] < 1.0)
	booms = booms.filter(func(b: Array) -> bool: return b[1] < 1.0)
	queue_redraw()

func _draw() -> void:
	for s: Array in shots:
		if s[3] == Items.FLAME:
			var u: float = 1.0 - s[2] / Tuning.G_LIFE[s[3]]
			var r := 2.5 + u * 8.5
			draw_circle(s[0] + UP * (1.0 - u * 0.4), r, Color(1.0, 0.45 - u * 0.25, 0.1, 0.5 * (1.0 - u * u)))
			draw_circle(s[0] + UP * (1.0 - u * 0.4), r * 0.55, Color(1.0, 0.9 - u * 0.4, 0.45, 0.85 * (1.0 - u)))
			continue
		var d: Vector2 = s[1].normalized()
		var l: float = [13.0, 6.0, 9.0, 60.0][s[3]]
		draw_line(s[0] + UP - d * l, s[0] + UP, Color(0.6, 0.9, 1.0, 0.5) if s[3] == Items.SNIPER else Color(1, 0.72, 0.3, 0.55), 2.0)
		draw_line(s[0] + UP - d * l * 0.4, s[0] + UP, Color(1, 0.96, 0.75), 1.5)
	for n: Array in nades:
		var k: float = n[3] / n[2]
		var at: Vector2 = n[0].lerp(n[1], k)
		draw_arc(n[1], 9.0, 0, TAU, 20, Color(1, 0.6, 0.3, 0.7), 1.5)
		draw_circle(at, 2.5, Color(0, 0, 0, 0.35))
		draw_circle(at - Vector2(0, 9 + sin(k * PI) * 38.0), 3.2, Color("5d7a3c"))
		draw_circle(at - Vector2(1, 10 + sin(k * PI) * 38.0), 1.4, Color("c8e08a"))
	for n: Array in globs:
		var k: float = n[3] / n[2]
		var at: Vector2 = n[0].lerp(n[1], k) - Vector2(0, 12 + sin(k * PI) * 26.0)
		var tint: Color = n[4] if n.size() > 4 else Color("a8e83c")
		draw_circle(at, 4.5, tint.darkened(0.55))
		draw_circle(at, 3.4, tint)
		draw_circle(at - Vector2(1, 1), 1.4, tint.lightened(0.6))
	for r: Array in rings:
		var u: float = 1.0 - pow(1.0 - r[1], 2.0)
		draw_set_transform(r[0], 0.0, Vector2(1.0, 0.72))
		draw_circle(Vector2.ZERO, r[2] * u, Color(r[3], 0.12 * (1.0 - r[1])))
		draw_arc(Vector2.ZERO, r[2] * u, 0, TAU, 64, Color(r[3], 1.0 - r[1]), 4.0)
		draw_set_transform(Vector2.ZERO)
	for b: Array in booms:
		var k: float = b[1]
		var r := Tuning.BOOM_RADIUS * (0.35 + 0.65 * sqrt(k))
		draw_set_transform(b[0] + UP * 0.5, 0.0, Vector2(1.0, 0.8))
		draw_circle(Vector2.ZERO, r, Color(1.0, 0.75 - k * 0.4, 0.25, 0.5 * (1.0 - k)))
		draw_circle(Vector2.ZERO, r * 0.6 * (1.0 - k), Color(1.0, 0.97, 0.75, 0.9 * (1.0 - k)))
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(0.95, 1.0, 0.55, 1.0 - k), 2.5)
		draw_set_transform(Vector2.ZERO)
	for z: Array in bolts:
		for k in 3:
			var line := PackedVector2Array()
			for i in 9:
				line.append(z[0].lerp(z[1], i / 8.0) + (Vector2.ZERO if i % 8 == 0 else Vector2(randf_range(-9, 9), randf_range(-9, 9))))
			draw_polyline(line, Color(0.75, 0.95, 1.0, 1.0 - z[2]), 2.5 - k)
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
