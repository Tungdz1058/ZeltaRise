class_name ReviverView
extends EliteView
## Hình Kẻ Tái Sinh.
var slimy := true
var rise := 0.0        # còn bao lâu thì đứng dậy
var rise_n := 1.0

func _look() -> void:
	Art.put(_spr, "reviver", 12, 2, Vector2(0, -34.5))

func _process(dt: float) -> void:
	_t += dt
	_flash = maxf(0.0, _flash - dt * 9.0)
	rise = maxf(0.0, rise - dt)
	var f := _walk(20.0, 0.0, dt)
	match state:
		Elite.SLAM, Elite.SPIN, Reviver.JUMP:
			f = 8
		Reviver.SPRAY:
			f = 9
		Elite.DAZED, Reviver.GETUP:
			f = 10
		Reviver.LIE:
			f = 11
	_spr.frame = f + (0 if slimy else 12)
	_spr.flip_h = cos(face) < 0.0
	_spr.position.x = randf_range(-1, 1) if state in [Elite.SLAM, Elite.SPIN, Reviver.SPRAY] or state == Reviver.LIE and rise < 2.0 else 0.0
	_spr.position.y = -20.0 if state == Reviver.JUMP else 0.0
	_spr.self_modulate = Color(1 + _flash, 1 + _flash * 0.8, 1 + _flash * 0.6)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	draw_circle(Vector2.ZERO, 23.0, Color(0, 0, 0, 0.38))
	draw_arc(Vector2.ZERO, 25.0, 0, TAU, 36, Color("5fc48a", 0.8) if slimy else Color("ffb04a", 0.6 + 0.3 * sin(_t * 10.0)), 2.5)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-20, -80, 40, 4), Color("101218"))
	draw_rect(Rect2(-19, -79, 38.0 * hp, 2), Color("5fc48a") if slimy else UI.RED)
	if state == Reviver.LIE:  # vòng đếm ngược tới lúc đứng dậy
		var k := rise / rise_n
		draw_arc(Vector2(0, -34), 11, 0, TAU, 28, Color(0, 0, 0, 0.6), 5.0)
		draw_arc(Vector2(0, -34), 11, -PI / 2, -PI / 2 + TAU * k, 28, Color("ff7a3a") if k > 0.35 or fmod(_t, 0.2) < 0.1 else Color.WHITE, 3.5)
