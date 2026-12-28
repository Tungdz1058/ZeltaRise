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
var puffs: Array = []   # khói: [vị trí, vận tốc, tuổi, sống bao lâu, hình, cỡ, màu]
var lamps: Array = []   # đèn đang lóe
var _hot := Hot.new()
var globs: Array = []   # axit đang bay: [từ, tới, tổng thời gian, đã qua]
var bolts: Array = []   # [từ, tới, tiến độ]
const UP := Vector2(0, -21.5)

func _ready() -> void:
	_hot.fx = self
	_hot.material = Art.bright()
	add_child(_hot)

func shot(p: Vector2, ang: float, g := 0) -> void:
	var d := Vector2.from_angle(ang)
	if g != Items.FLAME:  # vỏ đạn văng ra sau
		bits.append([p + UP, Vector2(-d.x * 40.0 + randf_range(-15, 15), -70 + randf_range(-15, 15)), 0.45, Color("d8a83c") if g != Items.SHOTGUN else Color("b83a2c"), 1.3, 320.0])
	if g in [Items.SHOTGUN, Items.SNIPER]:
		smoke(p + UP + d * 24.0, 3, 9.0, Color(0.5, 0.5, 0.52), 2.0)
	for a in Items.fan(g, ang):
		shots.append([p + Vector2.from_angle(a) * 20.0, Vector2.from_angle(a) * Tuning.G_SPEED[g], Tuning.G_LIFE[g], g])
		if g == Items.FLAME:  # thêm vài đốm lửa cho đầy luồng
			shots.append([p + Vector2.from_angle(a) * 18.0, Vector2.from_angle(a + randf_range(-0.1, 0.1)) * Tuning.G_SPEED[g] * 0.92, Tuning.G_LIFE[g] * 0.9, g])

func ring(p: Vector2, r: float, c: Color, time := 0.6) -> void:
	rings.append([p, 0.0, r, c, time])

## Tia điện ngoằn ngoèo giữa hai điểm.
func zap(a: Vector2, b: Vector2) -> void:
	bolts.append([a - Vector2(0, 40), b - Vector2(0, 18), 0.0])

func boom(p: Vector2) -> void:
	booms.append([p, 0.0])
	glow(p, Color("ffa050"), 3.4, 0.55, 2.4)
	burst(p, 0.0, 14, Color("ffd07a"), 190.0)
	burst(p, PI, 14, Color("ff8a34"), 190.0)
	burst(p, -PI / 2, 12, Color("4a3c38"), 170.0)
	smoke(p + Vector2(0, -8), 12, 26.0, Color(0.16, 0.15, 0.17), 20.0)

func burst(p: Vector2, ang: float, n: int, c: Color, spd := 90.0) -> void:
	for i in n:
		bits.append([p + UP, Vector2.from_angle(ang + randf_range(-0.8, 0.8)) * spd * randf_range(0.3, 1.2) + Vector2(0, -20), randf_range(0.2, 0.5), c.darkened(randf() * 0.4), randf_range(0.7, 2.0), 210.0])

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
			b[1] *= 0.95
			b[1].y += b[5] * dt
			a.append(b)
	bits = a
	for f: Array in puffs:
		f[2] += dt
		f[0] += f[1] * dt
		f[1] *= 0.97
	puffs = puffs.filter(func(f: Array) -> bool: return f[2] < f[3])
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
	_hot.queue_redraw()

## Ngọn lửa hoạt hình, vẽ vào nút đang vẽ. z là bề ngang và cao, chân lửa ở p.
static func flame(on: CanvasItem, p: Vector2, z: Vector2, t: float, c := Color.WHITE) -> void:
	if z.x < 1.0:
		return
	on.draw_texture_rect_region(Art.tex("fire"), Rect2(p - Vector2(z.x * 0.5, z.y), z), Rect2(int(t * 13.0) % 8 * 22, 0, 22, 32), c)

## Đèn lóe rồi tắt dần: nổ, đạn lớn, lửa.
func glow(p: Vector2, c: Color, size: float, time: float, power := 1.6) -> void:
	if lamps.size() > 10:
		return
	var l := PointLight2D.new()
	l.texture = load("res://assets/img/light.png")
	l.color = c
	l.texture_scale = size
	l.energy = power
	l.position = p + Vector2(0, -8)
	l.shadow_enabled = Settings.v.shadow and size > 1.5
	l.shadow_color = Color(0, 0, 0, 0.7)
	add_child(l)
	lamps.append(l)
	var tw := create_tween()
	tw.tween_property(l, "energy", 0.0, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		lamps.erase(l)
		l.queue_free())

func smoke(p: Vector2, n: int, size: float, c := Color(0.32, 0.31, 0.34), spread := 6.0) -> void:
	if puffs.size() > 90:
		return
	for i in n:
		puffs.append([p + Vector2(randf_range(-spread, spread), randf_range(-spread, spread) * 0.6), Vector2(randf_range(-9, 9), randf_range(-26, -10)), 0.0, randf_range(0.6, 1.4), randi() % 4, size * randf_range(0.6, 1.2), c])

## Phần chịu ánh sáng của tầng: máu, mảnh vụn, khói, bóng của lựu đạn.
func _draw() -> void:
	for b: Array in bits:
		draw_rect(Rect2(b[0], Vector2(b[4], b[4])), b[3])
	var t := Art.tex("puff")
	for f: Array in puffs:
		var k: float = f[2] / f[3]
		var z: float = f[5] * (0.6 + k * 1.1)
		draw_texture_rect_region(t, Rect2(f[0] - Vector2(z, z) * 0.5, Vector2(z, z)), Rect2(f[4] * 20, 0, 20, 20), Color(f[6], 0.62 * (1.0 - k)))

## Phần tự sáng: đạn, lửa, nổ, điện.
class Hot extends Node2D:
	var fx: Fx
	func _draw() -> void:
		for s: Array in fx.shots:
			if s[3] == Items.FLAME:
				var u: float = 1.0 - s[2] / Tuning.G_LIFE[s[3]]
				var r := 3.0 + u * 11.0
				var at: Vector2 = s[0] + UP * (1.0 - u * 0.4)
				draw_circle(at, r, Color(0.85, 0.24 - u * 0.12, 0.05, 0.42 * (1.0 - u * u)))
				Fx.flame(self, at + Vector2(0, r * 0.9), Vector2(r * 1.7, r * 2.2), s[2] * 3.0 + s[0].x * 0.01, Color(1, 1, 1, 1.0 - u * u))
				draw_circle(at, r * 0.42, Color(1.0, 0.95 - u * 0.4, 0.6, 0.9 * (1.0 - u)))
				continue
			var d: Vector2 = s[1].normalized()
			var l: float = [22.0, 11.0, 15.0, 90.0][s[3]]
			var c := Color(0.6, 0.9, 1.0) if s[3] == Items.SNIPER else Color(1, 0.62, 0.22)
			draw_line(s[0] + UP - d * l, s[0] + UP, Color(c, 0.22), 2.6)
			draw_line(s[0] + UP - d * l * 0.7, s[0] + UP, Color(c, 0.6), 1.3)
			draw_line(s[0] + UP - d * l * 0.35, s[0] + UP, Color(1, 0.96, 0.8), 1.0)
		for n: Array in fx.nades:
			var k: float = n[3] / n[2]
			var at: Vector2 = n[0].lerp(n[1], k)
			draw_arc(n[1], 9.0, 0, TAU, 20, Color(1, 0.6, 0.3, 0.7), 1.5)
			draw_circle(at, 2.5, Color(0, 0, 0, 0.35))
			draw_texture_rect_region(Art.tex("items"), Rect2(at - Vector2(6, 16 + sin(k * PI) * 38.0), Vector2(12, 12)), Rect2(48, 0, 16, 16))
		for n: Array in fx.globs:
			var k: float = n[3] / n[2]
			var at: Vector2 = n[0].lerp(n[1], k) - Vector2(0, 12 + sin(k * PI) * 26.0)
			var tint: Color = n[4] if n.size() > 4 else Color("a8e83c")
			draw_circle(at, 4.5, tint.darkened(0.55))
			draw_circle(at, 3.4, tint)
			draw_circle(at - Vector2(1, 1), 1.4, tint.lightened(0.6))
		for r: Array in fx.rings:
			var u: float = 1.0 - pow(1.0 - r[1], 2.0)
			draw_set_transform(r[0], 0.0, Vector2(1.0, 0.72))
			draw_circle(Vector2.ZERO, r[2] * u, Color(r[3], 0.12 * (1.0 - r[1])))
			draw_arc(Vector2.ZERO, r[2] * u, 0, TAU, 64, Color(r[3], 1.0 - r[1]), 4.0)
			draw_set_transform(Vector2.ZERO)
		for b: Array in fx.booms:
			var k: float = b[1]
			var z := Tuning.BOOM_RADIUS * 2.5
			var f := mini(9, int(k * 10.0))
			draw_texture_rect_region(Art.tex("boom"), Rect2(b[0] + UP * 0.45 - Vector2(z, z) * 0.5, Vector2(z, z)), Rect2(f % 5 * 80, f / 5 * 80, 80, 80))
			draw_set_transform(b[0], 0.0, Vector2(1.0, 0.8))
			draw_arc(Vector2.ZERO, Tuning.BOOM_RADIUS * (0.4 + 0.6 * sqrt(k)), 0, TAU, 40, Color(1.0, 0.9, 0.6, 0.7 * (1.0 - k)), 1.5)
			draw_set_transform(Vector2.ZERO)
		for z: Array in fx.bolts:
			for k in 3:
				var line := PackedVector2Array()
				for i in 9:
					line.append(z[0].lerp(z[1], i / 8.0) + (Vector2.ZERO if i % 8 == 0 else Vector2(randf_range(-9, 9), randf_range(-9, 9))))
				draw_polyline(line, Color(0.75, 0.95, 1.0, 1.0 - z[2]), 2.5 - k)

class Decals extends Node2D:
	var spots: Array = []
	func add(p: Vector2, small := false) -> void:
		spots.append([p, randi() % 8, randf() < 0.5, randf_range(0.35, 0.55) if small else randf_range(0.8, 1.25)])
		if spots.size() > 320:
			spots.pop_front()
		queue_redraw()
	func _draw() -> void:
		var tex := Art.tex("blood")
		for s: Array in spots:
			var z := Vector2(30, 30) * float(s[3])
			var to := Rect2(s[0] - z * Vector2(0.5, 0.55), z)
			if s[2]:
				to.size.x = -to.size.x
			draw_texture_rect_region(tex, to, Rect2(s[1] % 6 * 30 if s[3] < 0.6 else s[1] * 30, 0, 30, 30), Color(1, 1, 1, 0.92))
