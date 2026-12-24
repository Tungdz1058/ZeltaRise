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
var _t := 0.0
var _flash := 0.0
var _slam := 0.0
var _spr := Sprite2D.new()
var _light := PointLight2D.new()
var _cracks := Cracks.new()

func _ready() -> void:
	_spr.texture = load("res://assets/img/brute.png")
	_spr.hframes = 8
	_spr.vframes = 2
	_spr.offset = Vector2(0, -32)
	add_child(_spr)
	_spr.add_child(_cracks)
	_light.texture = load("res://assets/img/light.png")
	_light.position.y = -28
	_light.texture_scale = 0.9
	add_child(_light)

func hurt() -> void:
	_flash = 1.0

func slam() -> void:
	_slam = 0.35

func _process(dt: float) -> void:
	_t += dt
	_flash = maxf(0.0, _flash - dt * 10.0)
	_slam = maxf(0.0, _slam - dt)
	var f := 0
	match state:
		Brute.SLAM:
			f = 4
		Brute.AIM, Brute.CHARGE:
			f = 6
		Brute.DAZED:
			f = 7
		Brute.ROAR:
			f = 4 if fmod(_t, 0.3) < 0.15 else 7
		_:
			f = 5 if _slam > 0.0 else int(_t * (5.0 + stage)) % 4
	_spr.frame = f + (8 if open else 0)
	_spr.flip_h = left if not state in [Brute.AIM, Brute.CHARGE] else cos(ang) < 0.0
	_spr.position.x = randf_range(-1.2, 1.2) if state in [Brute.SLAM, Brute.AIM, Brute.ROAR] else 0.0
	_spr.self_modulate = Color(1 + _flash * 0.9, 1 + _flash * 0.8, 1 + _flash * 0.8)
	if stage == 3:
		_spr.self_modulate *= Color(1.25, 0.82, 0.8)
	_light.color = Color("ff9a3c") if open else Color("ff5a3a")
	_light.energy = 0.9 + 0.2 * sin(_t * 9.0) if open else 0.25 + 0.1 * stage
	var cracked := not open and armor > 0.1 and armor < 0.9
	if cracked != _cracks.on:
		_cracks.on = cracked
		_cracks.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, 27.0, Color(0, 0, 0, 0.38))
	draw_set_transform(Vector2.ZERO)

## Vết nứt trên giáp, vẽ đè lên hình Boss.
class Cracks extends Node2D:
	var on := false
	func _draw() -> void:
		if on:
			for l: Array in [[-14, -44, -6, -38], [-6, -38, -9, -31], [-9, -31, -2, -27], [4, -45, 8, -37], [8, -37, 3, -32], [3, -32, 11, -26], [-20, -49, -15, -44]]:
				draw_line(Vector2(l[0], l[1]), Vector2(l[2], l[3]), Color("15131c"), 2.0)
				draw_line(Vector2(l[0] + 1, l[1]), Vector2(l[2] + 1, l[3]), Color(1.0, 0.6, 0.25, 0.9), 0.8)

## Vùng báo trước đòn đánh, vẽ sát mặt đất.
class Warns extends Node2D:
	var list: Array = []   # [loại, vị trí, vector, tổng thời gian, đã qua]
	func add(kind: int, at: Vector2, v: Vector2, time: float) -> void:
		list.append([kind, at, v, time, 0.0])
	func clear_body() -> void:  # Boss bị choáng: bỏ báo đòn của cơ thể, đá đang rơi thì vẫn rơi
		list = list.filter(func(w: Array) -> bool: return w[0] >= 2)
	func _process(dt: float) -> void:
		for w: Array in list:
			w[4] += dt
		list = list.filter(func(w: Array) -> bool: return w[4] < w[3])
		queue_redraw()
	func _draw() -> void:
		for w: Array in list:
			var k: float = w[4] / w[3]
			var c := Color("ff4a3a") if w[0] < 4 else Color("a8e83c") if w[0] == 4 else Color("e8e4f0")  # axit xanh lá, tơ trắng
			if w[0] == 1:
				var side: Vector2 = w[2].orthogonal().normalized() * 20.0
				var a: Vector2 = w[1]
				var b: Vector2 = a + w[2]
				draw_colored_polygon(PackedVector2Array([a + side, b + side, b - side, a - side]), Color(c, 0.13))
				var m := a.lerp(b, k)
				draw_colored_polygon(PackedVector2Array([a + side, m + side, m - side, a - side]), Color(c, 0.25))
				draw_polyline(PackedVector2Array([a + side, b + side, b - side, a - side, a + side]), Color(c, 0.85), 2.0)
			else:
				draw_set_transform(w[1], 0.0, Vector2(1.0, 0.8))
				draw_circle(Vector2.ZERO, w[2].x, Color(c, 0.14))
				draw_circle(Vector2.ZERO, w[2].x * k, Color(c, 0.26))
				draw_arc(Vector2.ZERO, w[2].x, 0, TAU, 44, Color(c, 0.9), 2.0)
				draw_set_transform(Vector2.ZERO)
				if w[0] == 2 and k > 0.35:  # đá rơi từ trên cao
					var h: float = (1.0 - (k - 0.35) / 0.65) * 150.0
					draw_circle(w[1] - Vector2(0, h + 8), 10.0, Color("4a5058"))
					draw_circle(w[1] - Vector2(3, h + 11), 6.0, Color("7b838d"))
