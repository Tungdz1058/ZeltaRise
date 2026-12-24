class_name EliteView
extends Node2D
## Hình Kẻ bọc thép. Vòng cung sáng dưới đất chỉ hướng mặt giáp.
var trail: Array = []
var state := 0
var red := false
var face := 0.0
var hp := 1.0
var _t := 0.0
var _flash := 0.0
var _spr := Sprite2D.new()

func _ready() -> void:
	_spr.texture = load("res://assets/img/elite.png")
	_spr.hframes = 7
	_spr.offset = Vector2(0, -28)
	add_child(_spr)
	var l := PointLight2D.new()
	l.texture = load("res://assets/img/light.png")
	l.texture_scale = 0.7
	l.color = Color("ff6a4a")
	l.energy = 0.5
	l.position.y = -16
	add_child(l)

func hurt() -> void:
	_flash = 1.0

func _process(dt: float) -> void:
	_t += dt
	_flash = maxf(0.0, _flash - dt * 9.0)
	var f := int(_t * 5.0) % 4
	match state:
		Elite.SLAM:
			f = 4
		Elite.AIM, Elite.RUSH:
			f = 5
		Elite.DAZED:
			f = 6
	_spr.frame = f
	_spr.flip_h = cos(face) < 0.0
	_spr.position.x = randf_range(-1, 1) if state in [Elite.SLAM, Elite.AIM] else 0.0
	_spr.self_modulate = Color(1.5 + _flash, 0.62 + _flash, 0.5 + _flash) if red else Color(1 + _flash, 1 + _flash * 0.6, 1 + _flash * 0.6)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.38))
	var c := Color("ffcf4a") if state == Elite.DAZED else Color("ff7a4a") if red else Color("9fc4d8")
	draw_arc(Vector2.ZERO, 23.0, face - 1.5, face + 1.5, 20, Color(c, 0.95), 3.5)
	draw_arc(Vector2.ZERO, 23.0, face + PI - 0.9, face + PI + 0.9, 14, Color("ff5a3a", 0.75), 1.5)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-17, -52, 34, 4), Color("101218"))
	draw_rect(Rect2(-16, -51, 32.0 * hp, 2), UI.RED)
