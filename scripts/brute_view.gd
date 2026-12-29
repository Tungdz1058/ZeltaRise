class_name BruteView
extends Node2D
## Hình của Boss. Dữ liệu do host gửi.
var trail: Array = []
var state := Brute.ROAR
var left := false
var open := false
var hp := 1.0
var armor := 1.0
var stage := 1
var ang := 0.0
var still := false        # cảnh cắt: đứng yên, không bước
var _t := 0.0
var _flash := 0.0
var _slam := 0.0
var _air := 0.0          # đang bay: còn bao lâu
var _air_n := 1.0
var _spr := Sprite2D.new()
var _light := PointLight2D.new()
var _cracks := Cracks.new()

func _ready() -> void:
	Art.put(_spr, "brute", 7, 4, Vector2(1.4, -52.0))
	add_child(_spr)
	_spr.add_child(_cracks)
	_light.texture = load("res://assets/img/light.png")
	_light.position.y = -46
	_light.texture_scale = 1.7
	_light.shadow_enabled = Settings.v.shadow
	_light.shadow_color = Color(0, 0, 0, 0.7)
	add_child(_light)

func hurt() -> void:
	_flash = 1.0

func leap(time: float) -> void:
	_air = time
	_air_n = time

func slam() -> void:
	_slam = 0.35

func _process(dt: float) -> void:
	_t += dt
	_flash = maxf(0.0, _flash - dt * 10.0)
	_slam = maxf(0.0, _slam - dt)
	_air = maxf(0.0, _air - dt)
	_spr.position.y = -sin(clampf(_air / _air_n, 0.0, 1.0) * PI) * 95.0
	var f := 0
	match state:
		Brute.SLAM:
			f = 8 + int(_t * 9.0) % 2
		Brute.CROUCH:
			f = 13
		Brute.AIM, Brute.CHARGE, Brute.AIR:
			f = 11 + (int(_t * 9.0) % 2 if state == Brute.CHARGE else 0)
		Brute.DAZED:
			f = 13
		Brute.ROAR:
			f = 8 + int(_t * 12.0) % 2
		_:
			f = 10 if _slam > 0.0 else 0 if still else int(_t * (7.0 + stage * 1.5)) % 8
	_spr.frame = f + (14 if open else 0)
	_spr.flip_h = left if not state in [Brute.AIM, Brute.CHARGE] else cos(ang) < 0.0
	_spr.position.x = randf_range(-1.2, 1.2) if state in [Brute.SLAM, Brute.AIM, Brute.ROAR, Brute.CROUCH] else 0.0
	_spr.self_modulate = Color(1 + _flash * 0.9, 1 + _flash * 0.8, 1 + _flash * 0.8)
	if stage == 3:
		_spr.self_modulate *= Color(1.25, 0.82, 0.8)
	_light.color = Color("ff9a3c") if open else Color("ff5a3a")
	_spr.offset.x = -1.4 if _spr.flip_h else 1.4
	_light.energy = 1.25 + 0.25 * sin(_t * 9.0) if open else 0.55 + 0.15 * stage + 0.08 * sin(_t * 13.0)
	var cracked := not open and armor > 0.1 and armor < 0.9
	if cracked != _cracks.on:
		_cracks.on = cracked
		_cracks.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 34.0, Color(0, 0, 0, 0.3))
	draw_circle(Vector2.ZERO, 27.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)

## Vết nứt trên giáp, vẽ đè lên hình Boss.
class Cracks extends Node2D:
	var on := false
	func _draw() -> void:
		if on:
			for l: Array in [[-14, -44, -6, -38], [-6, -38, -9, -31], [-9, -31, -2, -27], [4, -45, 8, -37], [8, -37, 3, -32], [3, -32, 11, -26], [-20, -49, -15, -44]]:
				var a := Vector2(l[0], l[1]) * 1.45 + Vector2(0, 2)
				var b := Vector2(l[2], l[3]) * 1.45 + Vector2(0, 2)
				draw_line(a, b, Color("0a0708"), 2.4)
				draw_line(a + Vector2(0.6, 0), b + Vector2(0.6, 0), Color(1.6, 0.8, 0.3), 1.0)

## Vùng báo trước đòn đánh, vẽ sát mặt đất.
class Warns extends Node2D:
	var list: Array = []   # [loại, vị trí, vector, tổng thời gian, đã qua]
	## owner: Kẻ Bọc Giáp đang ra đòn, vệt báo đi theo nó. -1 là đứng yên.
	func add(kind: int, at: Vector2, v: Vector2, time: float, owner := -1) -> void:
		list.append([kind, at, v, time, 0.0, owner, false])
	var waves: Array = []  # sóng xung kích: [tâm, bán kính]
	func wave(at: Vector2) -> void:
		waves.append([at, 24.0])
	func follow(elites: Dictionary, boss: BruteView) -> void:
		for w: Array in list:
			if w[5] == Brute.ID and boss and not w[6] and boss.state == Brute.AIM:
				w[1] = boss.position
				w[2] = Vector2.from_angle(boss.ang) * w[2].length()
			if w[5] >= 0 and elites.has(w[5]):
				var e: EliteView = elites[w[5]]
				if w[0] != 9:
					w[1] = e.position
				if w[0] == 1 or w[0] == 6:
					w[2] = Vector2.from_angle(e.face) * w[2].length()
	func lock(owner: int) -> void:
		for w: Array in list:
			w[6] = w[6] or w[5] == owner
	func clear_body() -> void:  # Boss bị choáng: bỏ báo đòn của cơ thể, đá đang rơi thì vẫn rơi
		list = list.filter(func(w: Array) -> bool: return w[0] >= 2 and not w[0] in [6, 8, 9])
	func _process(dt: float) -> void:
		for w: Array in waves:
			w[1] += Tuning.BOSS_WAVE_SPEED * dt
		waves = waves.filter(func(w: Array) -> bool: return w[1] < Tuning.BOSS_WAVE_MAX)
		for w: Array in list:
			w[4] += dt
		list = list.filter(func(w: Array) -> bool: return w[4] < w[3])
		queue_redraw()
	func _draw() -> void:
		for w: Array in waves:
			var a: float = 1.0 - 0.6 * w[1] / Tuning.BOSS_WAVE_MAX
			draw_arc(w[0], w[1], 0, TAU, 72, Color(1.0, 0.55, 0.25, 0.35 * a), 13.0)
			draw_arc(w[0], w[1] + 5.0, 0, TAU, 72, Color(1.0, 0.86, 0.6, a), 2.5)
		for w: Array in list:
			var k: float = w[4] / w[3]
			var c := Color("ff4a3a") if w[0] < 4 else Color("a8e83c") if w[0] == 4 else Color("e8e4f0") if w[0] == 5 else Color("ffcf4a") if w[0] < 8 else Color("ff8a2a") if w[0] == 11 else Color("ff4a3a")  # axit xanh lá, tơ trắng
			if w[6]:  # đã khóa hướng: nháy sáng, đây là lúc né
				c = c.lerp(Color.WHITE, 0.65 if fmod(w[4], 0.12) < 0.06 else 0.2)
			if w[0] == 1 or w[0] == 6:  # 6 là đường xích, hẹp hơn
				var side: Vector2 = w[2].orthogonal().normalized() * (20.0 if w[0] == 1 else 8.0)
				var a: Vector2 = w[1]
				var b: Vector2 = a + w[2]
				draw_colored_polygon(PackedVector2Array([a + side, b + side, b - side, a - side]), Color(c, 0.13))
				var m := a.lerp(b, k)
				draw_colored_polygon(PackedVector2Array([a + side, m + side, m - side, a - side]), Color(c, 0.25))
				draw_polyline(PackedVector2Array([a + side, b + side, b - side, a - side, a + side]), Color(c, 0.85), 2.0)
			elif w[0] == 8:  # hình quạt: Kẻ Tái Sinh phun nhầy
				var fan := PackedVector2Array([w[1]])
				var part := PackedVector2Array([w[1]])
				for i in 13:
					var v: Vector2 = w[2].rotated(lerpf(-Tuning.REV_SPRAY_ARC, Tuning.REV_SPRAY_ARC, i / 12.0))
					fan.append(w[1] + v)
					part.append(w[1] + v * maxf(k, 0.05))
				draw_colored_polygon(fan, Color(c, 0.14))
				draw_colored_polygon(part, Color(c, 0.22))
				fan.append(w[1])
				draw_polyline(fan, Color(c, 0.9), 2.0)
			else:
				draw_set_transform(w[1], 0.0, Vector2(1.0, 0.8))
				draw_circle(Vector2.ZERO, w[2].x, Color(c, 0.14))
				draw_circle(Vector2.ZERO, w[2].x * k, Color(c, 0.26))
				draw_arc(Vector2.ZERO, w[2].x, 0, TAU, 44, Color(c, 0.9), 2.0)
				draw_set_transform(Vector2.ZERO)
				if w[0] in [10, 11] and k > 0.4:   # cục than đang rơi
					var fall: float = (1.0 - (k - 0.4) / 0.6) * 170.0
					var z := 7.0 if w[0] == 10 else 4.5
					draw_circle(w[1] - Vector2(0, fall + 6), z + 3.0, Color(1.0, 0.35, 0.05, 0.45))
					draw_circle(w[1] - Vector2(0, fall + 6), z, Color("5a1c10"))
					draw_circle(w[1] - Vector2(1, fall + 7), z * 0.55, Color("ffb040"))
				if w[0] == 2 and k > 0.35:  # đá rơi từ trên cao
					var h: float = (1.0 - (k - 0.35) / 0.65) * 150.0
					draw_circle(w[1] - Vector2(0, h + 8), 10.0, Color("4a5058"))
					draw_circle(w[1] - Vector2(3, h + 11), 6.0, Color("7b838d"))
