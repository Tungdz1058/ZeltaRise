class_name EliteView
extends Node2D
## Hình Kẻ Bọc Giáp. Vòng cung sáng dưới đất chỉ hướng mặt giáp.
var trail: Array = []
var state := 0
var red := false
var rage := false
var prey: Actor          # người đang bị móc
var _fly := 0.0          # xích đang bay ra
var _fly_n := 1.0
var _dir := Vector2.ZERO
var face := 0.0
var hp := 1.0
var _t := 0.0
var _flash := 0.0
var _spr := Sprite2D.new()
var _step := 0.0
var _seen := Vector2.INF
var still := false

## Khung bước chân theo quãng đường đi được; đứng yên thì vẫn nhúc nhích nhẹ.
func _walk(stride: float, idle: float, dt: float) -> int:
	var d := position.distance_to(_seen) if _seen != Vector2.INF else 0.0
	_seen = position
	_step = fposmod(_step + (d / stride if d < 40.0 else 0.0) * 8.0 + dt * idle * 0.0, 8.0)
	return int(_step) % 8

func _ready() -> void:
	_look()
	add_child(_spr)
	var l := PointLight2D.new()
	l.texture = load("res://assets/img/light.png")
	l.texture_scale = 0.7
	l.color = Color("ff6a4a")
	l.energy = 0.5
	l.position.y = -30
	add_child(l)

func _look() -> void:
	Art.put(_spr, "elite", 11, 2, Vector2(3, -33))

func flipped() -> bool:
	return _spr.flip_h

func hurt() -> void:
	_flash = 1.0

func throw_chain(dir: Vector2, time: float) -> void:
	_dir = dir
	_fly = time
	_fly_n = time

func _process(dt: float) -> void:
	_fly = maxf(0.0, _fly - dt) if state == Elite.HOOK or _fly_n - _fly < 0.2 else 0.0
	_t += dt
	_flash = maxf(0.0, _flash - dt * 9.0)
	var f := _walk(20.0, 8.0 if state == 0 and not still else 0.0, dt)
	match state:
		Elite.SLAM, Elite.SPIN, Elite.KICK:
			f = 8
		Elite.HOWL:
			f = 8 if fmod(_t, 0.3) < 0.15 else 10
		Elite.AIM, Elite.RUSH, Elite.HOOK, Elite.REEL:
			f = 9
		Elite.DAZED:
			f = 10
	_spr.frame = f + (11 if rage else 0)   # hàng dưới là lúc giáp đã rơi hết
	_spr.flip_h = cos(face) < 0.0
	_spr.offset.x = -3.0 if _spr.flip_h else 3.0
	_spr.position.x = randf_range(-1, 1) if state in [Elite.SLAM, Elite.AIM, Elite.HOOK, Elite.HOWL, Elite.SPIN, Elite.KICK] else 0.0
	_spr.self_modulate = Color(1.5 + _flash, 0.62 + _flash, 0.5 + _flash) if red else Color(1.35 + _flash, 0.8 + _flash, 0.75 + _flash) if rage else Color(1 + _flash, 1 + _flash * 0.6, 1 + _flash * 0.6)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.4))
	var c := Color("ffcf4a") if state == Elite.DAZED else Color("ff7a4a") if red else Color("9fc4d8")
	if rage and not red:  # hết giáp: bắn hướng nào cũng được
		draw_arc(Vector2.ZERO, 23.0, 0, TAU, 30, Color("ff5a3a", 0.55 + 0.3 * sin(_t * 12.0)), 2.5)
	else:
		draw_arc(Vector2.ZERO, 23.0, face - 1.5, face + 1.5, 20, Color(c, 0.95), 3.5)
		draw_arc(Vector2.ZERO, 23.0, face + PI - 0.9, face + PI + 0.9, 14, Color("ff5a3a", 0.75), 1.5)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-17, -74, 34, 4), Color("101218"))
	draw_rect(Rect2(-16, -73, 32.0 * hp, 2), UI.RED)
	var tip := Vector2.INF
	if is_instance_valid(prey) and state == Elite.REEL:
		tip = prey.position - position
	elif _fly > 0.0:
		tip = _dir * Tuning.HOOK_SPEED * (_fly_n - _fly)
	if tip != Vector2.INF:
		var a := Vector2(0, -30)
		var b := tip + Vector2(0, -18)
		var n := maxi(1, int(a.distance_to(b) / 7.0))
		for i in n:  # từng mắt xích
			var at := a.lerp(b, float(i) / n) + Vector2(0, sin(i * 0.8 + _t * 20.0) * 1.2)
			draw_circle(at, 3.0, Color("15131c"))
			draw_circle(at, 2.0, Color("c3ccd6") if i % 2 else Color("7b838d"))
		draw_circle(b, 5.0, Color("15131c"))
		draw_circle(b, 3.6, Color("ffcf4a"))
