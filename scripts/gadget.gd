class_name Gadget
extends Node2D
## Hình của khiên và thiết bị trên sàn.
var kind := 0
var ang := 0.0
var frac := 1.0
var fired := false
var _t := 0.0
var _wave := 1.0
var _shake := 0.0
var _beep := 0.0
var _spr: Sprite2D

func setup(d: Array) -> void:
	kind = d[1]
	position = d[2]
	ang = d[3]
	frac = d[5]
	fired = d[6]
	if kind != Skills.SHIELD:
		_spr = Sprite2D.new()
		_spr.texture = load("res://assets/img/devices.png")
		_spr.hframes = 7
		_spr.offset = Vector2(0, -7)
		add_child(_spr)

func hit(f: float) -> void:
	frac = f
	_shake = 1.0

func fire() -> void:
	fired = true
	_wave = 0.0
	_shake = 1.0 if kind == Skills.SPIKES else _shake

func _process(dt: float) -> void:
	_t += dt
	_wave = minf(1.0, _wave + dt * 2.6)
	_shake = maxf(0.0, _shake - dt * 6.0)
	if _spr:
		_spr.frame = [0, 0, 2, 3, 4, 6][kind] + (1 if kind == Skills.SNARE and fired or kind == Skills.SPIKES and _shake > 0.0 else 0)
		_spr.position.x = randf_range(-1, 1) * _shake
	if kind == Skills.DECOY:
		_beep -= dt
		if _beep <= 0.0:
			_beep = 0.55
			_wave = 0.0
			Sfx.play("beep", position, -4.0)
	queue_redraw()

func _ring(r: float, c: Color, w := 1.5) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.72))
	draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, w)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	match kind:
		Skills.SHIELD:
			_draw_shield()
		Skills.SNARE:
			if fired:
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.72))
				draw_circle(Vector2.ZERO, Tuning.SNARE_RADIUS, Color(0.25, 0.76, 0.72, 0.13))
				draw_set_transform(Vector2.ZERO)
				_ring(Tuning.SNARE_RADIUS, Color(0.35, 0.9, 0.85, 0.6))
				for i in 6:
					var a := TAU * i / 6.0 + _t * 0.3
					var p := Vector2.from_angle(a) * Tuning.SNARE_RADIUS * 0.75 * Vector2(1, 0.72)
					draw_line(Vector2.ZERO, p, Color(0.6, 0.75, 0.8, 0.35), 1.0)
		Skills.DECOY:
			_ring(12.0 + _wave * 40.0, Color(0.95, 0.82, 0.3, 0.7 * (1.0 - _wave)), 2.0)
			_bar(-20.0)
		Skills.SPIKES:
			_ring(Tuning.SPIKE_RADIUS, Color(0.85, 0.87, 0.9, 0.22))
		Skills.MINE:
			if _t > Tuning.MINE_ARM and fmod(_t, 1.2) < 0.2:
				draw_circle(Vector2(0, -7), 3.0, Color(1, 0.35, 0.3, 0.7))
			_ring(Tuning.MINE_TRIGGER, Color(0.95, 0.35, 0.3, 0.25))
		Skills.PULSE:
			if _wave < 1.0:
				_ring(Tuning.PULSE_RADIUS * _wave, Color(0.6, 0.92, 1.0, 1.0 - _wave), 3.0)
			else:
				_ring(9.0 + sin(_t * 5.0) * 1.5, Color(0.6, 0.92, 1.0, 0.35))

## Hàng tấm chắn xếp dọc theo khiên, nên nhìn rõ ở mọi hướng ngắm.
func _draw_shield() -> void:
	var side := Vector2.from_angle(ang).orthogonal() * Tuning.SHIELD_LEN * 0.5
	if side.y > 0.0:
		side = -side  # vẽ từ trên xuống để tấm trước che tấm sau
	var steel := Color("c8ced8").lerp(Color("b0555a"), 1.0 - frac)
	var w := lerpf(6.0, 10.0, absf(side.x) / side.length())
	for i in 5:
		var p := side.lerp(-side, i / 4.0) + Vector2(randf_range(-1, 1) * _shake * 1.5, 0)
		p = p.round()
		var h := 17.0
		draw_rect(Rect2(p.x - w * 0.5 - 1, p.y - h - 1, w + 2, h + 2), Color("15131c"))
		draw_rect(Rect2(p.x - w * 0.5, p.y - h, w, h), steel)
		draw_rect(Rect2(p.x - w * 0.5, p.y - h, w, 2), steel.lightened(0.4))
		draw_rect(Rect2(p.x - w * 0.5, p.y - 3, w, 3), steel.darkened(0.35))
		draw_rect(Rect2(p.x - w * 0.5, p.y - h * 0.62, w, 3), Color("f08a3c"))
	_bar(-26.0 - absf(side.y))

func _bar(y: float) -> void:
	if frac < 1.0:
		draw_rect(Rect2(-11, y, 22, 3), Color("101218"))
		draw_rect(Rect2(-10, y + 1, 20.0 * frac, 1), Color("7bd88f") if frac > 0.35 else Color("e5484d"))
