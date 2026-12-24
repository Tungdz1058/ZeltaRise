class_name GeneratorView
extends Node2D
## Hình máy phát điện giữa sân. Chỉ sáng và có thanh máu ở Round phòng thủ.
var on := false
var frac := 1.0
var broken := false
var _t := 0.0
var _shake := 0.0
var _last := 1.0
var _alarm := 0.0
var _spr := Sprite2D.new()
var _light := PointLight2D.new()

func _ready() -> void:
	position = Arena.GEN
	_spr.texture = load("res://assets/img/generator.png")
	_spr.hframes = 3
	_spr.offset = Vector2(0, -13)
	add_child(_spr)
	_light.texture = load("res://assets/img/light.png")
	_light.texture_scale = 0.9
	_light.position.y = -20
	add_child(_light)

func _process(dt: float) -> void:
	_t += dt
	if frac < _last - 0.001:
		if _shake <= 0.1:
			Sfx.play("clang", position, -5.0)
		_shake = 1.0
	_last = frac
	_shake = maxf(0.0, _shake - dt * 5.0)
	_spr.position.x = randf_range(-1, 1) * _shake
	_spr.frame = 2 if broken else 1 if on else 0
	var low := on and frac < 0.35
	_light.energy = 0.0 if not on else 0.3 + 0.1 * sin(_t * (14.0 if low else 3.0))
	_light.color = Color("ff7a5a") if low else Color("6ff2d0")
	_alarm -= dt
	if low and _alarm <= 0.0:
		_alarm = 1.6
		Sfx.play("alarm")
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.35))
	if on:
		var c := Color("ff7a5a") if frac < 0.35 else Color("6ff2d0")
		draw_arc(Vector2.ZERO, 32.0 + sin(_t * 3.0) * 2.0, 0, TAU, 44, Color(c, 0.55), 2.0)
	draw_set_transform(Vector2.ZERO)
	if broken or (on and frac < 0.5):  # khói
		for i in 4:
			var k := fmod(_t * 0.7 + i * 0.25, 1.0)
			draw_circle(Vector2(-6 + i * 4 + sin(_t + i) * 3.0, -34 - k * 26), 2.0 + k * 4.0, Color(0.16, 0.16, 0.18, 0.55 * (1.0 - k)))
