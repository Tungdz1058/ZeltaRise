class_name MireIntro
extends Node2D
## Hai cảnh dựng ngay trong phòng: 2V5 trên con đường chìm (đoạn 1 tới 7, 21 tới 23) và 2BS lúc The Mireborn trồi lên cạnh đảo (đoạn 8 tới 16).
## Cùng cách làm với BossIntro:
## host báo đang ở đoạn nào, mọi hình suy ra từ số đoạn và thời gian trong đoạn.
const HOME := Vector2(1368, 234)         # chân của nó, ngay mép trên của đảo
const KNOCKS := [0.2, 0.75, 1.3, 1.85]
const NIGHT := Color(0.13, 0.2, 0.2)
var game: Game
var _n := 0
var _t := 0.0
var _long := 1.0
var _done := {}
var _end := -1.0
var _team := Vector2.ZERO
var _body := Sprite2D.new()
var _hands: Array[Sprite2D] = []
var _glow := PointLight2D.new()
var _own := PointLight2D.new()
var _deep := Deep.new()
var _top := Top.new()
var _layer := CanvasLayer.new()
var _flash := ColorRect.new()
var _scars: Array = []     # vết đạn đang khép lại: [chỗ, tuổi]
var _up := 0.0             # đã trồi lên bao nhiêu phần

func _ready() -> void:
	z_index = 7
	_team = game.pos if game.pos.x > Arena.SEAL else game.arena.starts[0] + Vector2(20, 14)
	var tex: Texture2D = load("res://assets/img/light.png")
	for l: PointLight2D in [_glow, _own]:
		l.texture = tex
		add_child(l)
	_glow.position = HOME + Vector2(0, -40)
	_glow.color = Color("c4ffd8")
	_glow.texture_scale = 4.0
	_own.position = _team
	_own.color = Color("d8f0e0")
	_own.texture_scale = 2.2
	_body.texture = Art.tex("mireborn")
	_body.region_enabled = true
	_body.centered = false
	game.world.add_child(_body)
	for k in 2:
		var h := Art.pic("mirehand", 1, 1, Vector2(0, -26))
		h.flip_h = k == 1
		h.visible = false
		game.world.add_child(h)
		_hands.append(h)
	_deep.o = self
	_deep.z_index = -15  # con của nút này, nên nằm trên mặt nước và dưới sân
	add_child(_deep)
	_top.o = self
	add_child(_top)
	_layer.layer = 2
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(0, 0, 0, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_flash)
	add_child(_layer)
	Actor.plain = true
	Sfx.mood("")

func _exit_tree() -> void:
	Actor.plain = false
	_body.queue_free()
	for h in _hands:
		h.queue_free()

func go(id: String, time: float, late := 0.0) -> void:
	_n = 7 if id == "2CV-05" else int(id.right(2)) + (0 if id.begins_with("2BS") or int(id.right(2)) < 8 else 13)   # 2V5-08 tới 10 là đoạn 21 tới 23
	_t = late
	_long = maxf(0.1, time)
	if _n == 16:
		finish()
	Dev.say("intro %s" % id)

func finish() -> void:
	if over():
		return
	_n = 16
	_t = 0.0
	_long = 0.8
	_end = 0.0
	Actor.plain = false

func over() -> bool:
	return _end >= 0.0

func shown() -> float:
	return clampf(_end, 0.0, 1.0)

func _at(t: float, key: String) -> bool:
	var k := "%d%s" % [_n, key]
	if _t < t or _done.has(k):
		return false
	_done[k] = true
	return _t < t + 0.5

func _process(dt: float) -> void:
	_t += dt
	if _end >= 0.0:
		_end += dt
		if _end >= 1.0:
			game.dim(1.0)
			queue_free()
			return
	var goal := 0.0 if _n < 8 or _n > 20 else 0.18 if _n == 8 else 1.0
	_up = move_toward(_up, goal, dt * (0.5 if _n == 8 else 0.42 if _n < 13 else 2.5))
	_shape()
	_noise()
	for s: Array in _scars:
		s[1] += dt
	_scars = _scars.filter(func(s: Array) -> bool: return s[1] < 1.1)
	game.dim(clampf(_end, 0.0, 1.0), NIGHT if _n > 5 else NIGHT * 0.75)
	_own.energy = 0.75
	_glow.energy = 0.0 if _n < 8 or _n > 20 else 0.55 + 0.12 * sin(_t * 2.2) + (0.7 if _n in [13, 14] else 0.0)
	_flash.color.a = clampf(1.0 - absf(_t - 0.25) * 4.0, 0.0, 1.0) if _n == 13 else 0.0  # một nhịp tối sầm khi nó gầm
	_deep.queue_redraw()
	_top.queue_redraw()

func _shape() -> void:
	var h := 152.0 * _up
	var sway := sin(Time.get_ticks_msec() / 700.0) * 2.0
	var k := 1.5
	_body.visible = _up > 0.02 and _n >= 8 and _n < 20
	var open := _n >= 12
	_body.region_rect = Rect2(int(Time.get_ticks_msec() / 260.0) % 4 * 240, 152 if open else 0, 240, maxf(1.0, h))
	_body.scale = Vector2(k, k * (1.0 + 0.015 * sin(_t * 2.0)))
	_body.position = HOME + Vector2(sway, -8)
	_body.offset = Vector2(-120, -h)
	if _n == 13:
		_body.position += Vector2(randf_range(-2, 2), randf_range(-2, 2))
	if _n > 20 or _n < 8:   # con đường: chỉ có một bàn tay, đập xuống ngay trước mặt đội
		_hands[1].visible = false
		_hands[0].visible = _n > 21 and (_n > 22 or _t > 0.8)
		var drop := clampf((_t - 0.8) / 0.18, 0.0, 1.0) if _n == 22 else 1.0
		_hands[0].position = _team + Vector2(118, 6) - Vector2(0, (1.0 - drop) * 150.0)
		_hands[0].scale = Vector2(1.5, 1.5)
		return
	for i in 2:
		var hand := _hands[i]
		var when := 0.7 + i * 0.9
		var on := _n > 8 or _n == 8 and _t > when
		hand.visible = on
		var fall := clampf((_t - when) / 0.22, 0.0, 1.0) if _n == 8 else 1.0
		hand.position = HOME + Vector2(-156 + i * 312, 64) - Vector2(0, (1.0 - fall) * 130.0)
		hand.scale = Vector2(1.5, 1.5)

func _noise() -> void:
	match _n:
		1:
			if _at(0.1, "door"):
				Sfx.play("clang", Vector2.INF, 2.0)
		5:
			for i in 4:
				if _at(KNOCKS[i], "k%d" % i):
					Sfx.play("knock", Vector2.INF, 7.0, 0.0)
					game.shake = 2.5
		6:
			for i in 4:
				if _at(0.3 + i * 0.55, "l%d" % i):
					Sfx.play("power", Vector2.INF, -8.0, 0.02)
			if _at(1.8, "pass"):
				Sfx.play("wave", Vector2.INF, 3.0)
		8:
			if _at(0.05, "rise"):
				Sfx.play("wave", Vector2.INF, 7.0)
				Sfx.play("splash", Vector2.INF, 6.0)
				game.shake = 6.0
				game.fx.burst(HOME, -PI / 2, 60, Color("6fae7a"), 330.0)
			for i in 2:
				if _at(0.92 + i * 0.9, "h%d" % i):
					Sfx.play("slam", Vector2.INF, 7.0, 0.02)
					game.shake = 11.0
					game.fx.burst(_hands[i].position, -PI / 2, 26, Color("5a6a3a"), 190.0)
		9:
			if _at(0.2, "drip"):
				Sfx.play("bubble", Vector2.INF, 5.0)
		10:
			for i in 7:
				if _at(0.1 + i * 0.12, "s%d" % i):
					var hit := HOME + Vector2(randf_range(-50, 50), randf_range(-150, -60))
					_scars.append([hit, 0.0])
					for a: Actor in game.actors.values():
						if a.chr == 0 or game.actors.size() == 1:
							game.fx.shot(a.position, (hit - a.position).angle(), Items.RIFLE)
					Sfx.play("shot", Vector2.INF, 0.0)
		12:
			if _at(0.15, "eye"):
				Sfx.play("splash", Vector2.INF, 2.0)
			for i in 4:
				if _at(0.9 + i * 0.75, "look%d" % i):
					Sfx.play("knock", Vector2.INF, -1.0, 0.0)
		13:
			if _at(0.05, "roar"):
				Sfx.play("roar", Vector2.INF, 9.0, 0.0)
				Sfx.play("wave", Vector2.INF, 8.0)
				game.fx.burst(HOME, -PI / 2, 70, Color("8fcf9a"), 380.0)
			game.shake = maxf(game.shake, 12.0 * (1.0 - _t / _long))
		22:
			if _at(0.1, "up"):
				Sfx.play("wave", Vector2.INF, 6.0)
				game.fx.burst(_team + Vector2(118, -30), -PI / 2, 50, Color("6fae7a"), 300.0)
			if _at(0.98, "hit"):
				Sfx.play("slam", Vector2.INF, 8.0, 0.02)
				game.shake = 12.0
				game.fx.burst(_team + Vector2(118, 6), -PI / 2, 40, Color("7b838d"), 240.0)
	if _n >= 14:
		Sfx.mood("battle")

## Con mắt nhìn lần lượt từng người.
func look() -> Vector2:
	if _n == 12 and _t > 0.9:
		return Vector2([-15.0, -5.0, 5.0, 15.0][clampi(int((_t - 0.9) / 0.75), 0, 3)], 4.0)
	return Vector2(sin(_t * 0.9) * 4.0, 3.0)

func shot() -> Array:
	var k := smoothstep(0.0, 1.0, clampf(_t / _long, 0.0, 1.0))
	match _n:
		1:
			return [_team + Vector2(150.0 * k, 0), 2.6 - 0.9 * k]
		2, 3, 4, 7, 11, 15, 21, 23:
			return [_team + Vector2(0, 26), 3.0]
		5:
			return [_team + Vector2(0, 4), 2.7]
		6:
			return [_team + Vector2(170, 10), 1.6]
		22:
			return [_team + Vector2(70, 0), 2.2]
		8:
			return [HOME + Vector2(0, 68), 1.75]
		9, 10:
			return [HOME + Vector2(0, -70 if _n == 10 else -56), 1.75 + 0.2 * k]
		12:
			return [HOME + Vector2(0, -122), 2.8 + 1.6 * k]
		13, 14:
			return [HOME + Vector2(0, -80), 1.7]
		16:
			return []
	return []

## Dưới mặt nước: vòng sóng, đèn đáy hồ, cái bóng.
class Deep extends Node2D:
	var o: MireIntro
	func _draw() -> void:
		var t := o._t
		if o._n == 5:
			for x: float in MireIntro.KNOCKS:
				var u := (t - x) / 1.4
				if u > 0.0 and u < 1.0:
					draw_set_transform(o._team, 0.0, Vector2(1.0, 0.62))
					draw_arc(Vector2.ZERO, 60.0 + 230.0 * u, 0, TAU, 70, Color(0.7, 1.0, 0.8, 0.8 * (1.0 - u)), 4.0)
					draw_set_transform(Vector2.ZERO)
		if o._n < 6:
			return
		var lit: Array = [o._team + Vector2(10, -110), o._team + Vector2(210, -120), o._team + Vector2(70, 120), o._team + Vector2(300, 110)]
		if o._n >= 8 and o._n < 20:
			lit = [MireIntro.HOME + Vector2(-322, -40), MireIntro.HOME + Vector2(322, -40), MireIntro.HOME + Vector2(-282, 240), MireIntro.HOME + Vector2(288, 230)]
		for i in 4:
			var on := 1.0 if o._n > 6 else clampf((t - 0.3 - i * 0.55) * 4.0, 0.0, 1.0)
			for r: float in [70.0, 48.0, 26.0]:
				draw_circle(lit[i], r, Color(0.55, 1.0, 0.75, 0.13 * on))
		if o._n == 6 and t > 1.2 or o._n == 7:
			var u := (t - 1.2) / 2.6 if o._n == 6 else 1.0 + t * 0.25
			var p := o._team + Vector2(-160, -96).lerp(Vector2(420, 118), u)
			for i in 9:
				draw_circle(p - Vector2(i * 26, sin(i * 0.9 + t * 3.0) * 12.0), 78.0 - i * 7.5, Color(0.01, 0.05, 0.04, 0.42))
		if o._up > 0.0:
			draw_set_transform(MireIntro.HOME, 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 175.0, Color(0.02, 0.08, 0.06, 0.6))
			for i in 3:
				draw_arc(Vector2.ZERO, 165.0 + fmod(t * 40.0 + i * 30.0, 90.0), 0, TAU, 60, Color(0.6, 0.95, 0.7, 0.5 * (1.0 - fmod(t * 40.0 + i * 30.0, 90.0) / 90.0)), 5.0)
			draw_set_transform(Vector2.ZERO)

## Trên cùng: cột nước, vết đạn khép lại, con ngươi.
class Top extends Node2D:
	var o: MireIntro
	func _draw() -> void:
		if o._n == 8 and o._t < 1.3:
			var k := sin(clampf(o._t / 1.3, 0, 1) * PI)
			for i in 26:
				var x := (i - 12.5) * 11.0
				var h := 190.0 * k * (1.0 - absf(x) / 170.0) * (0.75 + 0.25 * sin(i * 5.1 + o._t * 20.0))
				draw_rect(Rect2(MireIntro.HOME + Vector2(x, -h), Vector2(9, h)), Color(0.45, 0.8, 0.55, 0.55))
				draw_rect(Rect2(MireIntro.HOME + Vector2(x, -h), Vector2(9, 5)), Color(0.85, 1.0, 0.9, 0.8))
		if o._n >= 12 and o._up > 0.95 and o._n < 16 and not o.over():  # con mắt người
			var at := o._body.position + Vector2(0.6, -79.0 * 1.5)
			var w := clampf(o._t * 3.0, 0.06, 1.0) if o._n == 12 else 1.0
			draw_set_transform(at, 0.0, Vector2(1.5, 1.5 * w))
			var t2 := Art.tex("mire_eye")
			draw_texture_rect_region(t2, Rect2(-13, -8, 26, 16), Rect2(0, 0, 26, 16))
			draw_texture_rect_region(t2, Rect2(o.look() * Vector2(0.62, 0.5) - Vector2(6, 6), Vector2(12, 12)), Rect2(28, 2, 12, 12))
			draw_set_transform(Vector2.ZERO)
		if o._up > 0.02 and o._n >= 8 and o._n < 20:  # nước sủi quanh chân, che mép dưới của thân
			var foam := Art.tex("puff", true)
			for i in 46:
				var a := TAU * i / 46.0 + sin(i * 7.3) * 0.05
				var p := MireIntro.HOME + Vector2(cos(a) * (168.0 + 9.0 * sin(i * 3.1)), -10.0 + absf(sin(a)) * 18.0 + 3.0 * sin(o._t * 1.8 + i * 2.3))
				var z := 24.0 + 9.0 * sin(i * 5.7) + 4.0 * sin(o._t * 2.6 + i * 1.7)
				draw_texture_rect_region(foam, Rect2(p - Vector2(z, z * 0.62) * 0.5, Vector2(z, z * 0.62)), Rect2(i % 4 * 20, 0, 20, 20), Color(0.30, 0.66, 0.45, 0.9))
			for i in 90:   # bọt nhỏ, mọc rồi vỡ mỗi hạt một nhịp
				var k := fposmod(o._t * (0.5 + 0.4 * absf(sin(i * 2.9))) + i * 0.37, 1.0)
				var x := sin(i * 12.9898) * 174.0
				var y := 8.0 * sqrt(maxf(0.0, 1.0 - pow(x / 178.0, 2.0))) + sin(i * 4.1) * 5.0 - 5.0
				var z := 1.0 + 2.4 * absf(sin(i * 1.3)) * k
				draw_rect(Rect2(MireIntro.HOME + Vector2(x, y) - Vector2(z, z) * 0.5, Vector2(z, z)), Color(0.62, 0.95, 0.70, 0.75 * (1.0 - k)))
		for s: Array in o._scars:
			var r: float = 7.0 * (1.0 - s[1] / 1.1)
			draw_circle(s[0], r + 1.5, Color("5e3638"))
			draw_circle(s[0], r, Color("1a0c0c"))
			draw_line(s[0] - Vector2(8 - r, 0), s[0] + Vector2(8 - r, 0), Color("a86a62"), 1.5)
