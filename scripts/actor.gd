class_name Actor
extends Node2D
## Hình của một người chơi (mình hoặc đồng đội).
var slot := 0
var who := ""
var chr := 0
var me := false
var target := Vector2.ZERO
var aim := 0.0
var flags := 0
var state := 0
var on := true
var hp := 100
var medkits := 0
var bleed := 0
var prog := 0.0
var kills := 0
var trail: Array = []       # [thời điểm host, vị trí] để nội suy
var _t := 0.0
var _moved := 0.0
var _last := Vector2.ZERO
var _flash := 0.0
var _kick := 0.0
var _body := Sprite2D.new()
var _gun := Sprite2D.new()
var _muzzle := PointLight2D.new()
var _tag: Label

func _ready() -> void:
	var sh := Sprite2D.new()
	sh.texture = load("res://assets/img/shadow.png")
	add_child(sh)
	_body.texture = load("res://assets/img/players.png")
	_body.hframes = 11
	_body.vframes = 4
	_body.offset = Vector2(0, -12)
	add_child(_body)
	_gun.texture = load("res://assets/img/rifle.png")
	_gun.centered = false
	_gun.offset = Vector2(-4, -4)
	add_child(_gun)
	var l := PointLight2D.new()
	l.texture = load("res://assets/img/light.png")
	l.texture_scale = 1.9 if me else 1.3
	l.energy = 0.55 if me else 0.4
	l.color = Color("ffe9c9")
	l.position.y = -8
	add_child(l)
	_muzzle.texture = l.texture
	_muzzle.texture_scale = 0.8
	_muzzle.color = Color("ffb454")
	_muzzle.energy = 0.0
	add_child(_muzzle)
	if not me:
		_tag = UI.label(who, 24, Tuning.COLORS[chr])
		_tag.scale = Vector2(0.32, 0.32)
		_tag.size = Vector2(320, 30)
		_tag.position = Vector2(-51, -39)
		_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tag.add_theme_color_override("font_outline_color", Color("101218"))
		_tag.add_theme_constant_override("outline_size", 8)
		_tag.light_mask = 0
		add_child(_tag)
	_last = position

func fire() -> void:
	_kick = 1.0
	_muzzle.energy = 1.3

func hurt() -> void:
	_flash = 1.0

func _process(dt: float) -> void:
	_t += dt
	_flash = maxf(0.0, _flash - dt * 6.0)
	_kick = maxf(0.0, _kick - dt * 12.0)
	_muzzle.energy = maxf(0.0, _muzzle.energy - dt * 18.0)
	var d := position.distance_to(_last)
	_last = position
	_moved = lerpf(_moved, d / maxf(dt, 0.001), minf(1.0, dt * 14.0))
	visible = state != 2
	modulate = Color(1, 1, 1, 1.0 if on else 0.35)
	_body.self_modulate = Color(1 + _flash * 2, 1 - _flash * 0.4, 1 - _flash * 0.4)
	var left := cos(aim) < 0.0
	_body.flip_h = left
	var f := 0
	if state == 1:
		f = 10
	elif flags & Sim.F_ROLL:
		f = 6 + int(_t * 16.0) % 4
	elif _moved > 20.0:
		f = 2 + int(_t * 9.0) % 4
	else:
		f = int(_t * 1.8) % 2
	_body.frame = chr * 11 + f
	_gun.visible = state == 0 and not flags & Sim.F_ROLL
	_gun.rotation = aim + (sin(_t * 9.0) * 0.25 + (0.7 if not left else -0.7) if flags & Sim.F_RELOAD else 0.0)
	_gun.flip_v = left
	_gun.offset.y = -4.0
	_gun.position = Vector2(0, -8) - Vector2.from_angle(aim) * _kick * 2.5
	_gun.show_behind_parent = false
	_muzzle.position = Vector2(0, -9) + Vector2.from_angle(aim) * 17.0
	queue_redraw()

func _draw() -> void:
	if state == 1:
		draw_arc(Vector2(0, -22), 7, -PI / 2, -PI / 2 + TAU, 24, Color(0, 0, 0, 0.6), 3.5)
		if prog > 0.0:
			draw_arc(Vector2(0, -22), 7, -PI / 2, -PI / 2 + TAU * prog, 24, UI.GREEN, 2.5)
		else:
			draw_arc(Vector2(0, -22), 7, -PI / 2, -PI / 2 + TAU * clampf(bleed / 30.0, 0, 1), 24, UI.RED, 2.5)
		draw_rect(Rect2(-1, -26, 2, 8), Color.WHITE)
		draw_rect(Rect2(-4, -23, 8, 2), Color.WHITE)
	elif state == 0 and not me:
		draw_rect(Rect2(-9, -28, 18, 3), Color("101218"))
		draw_rect(Rect2(-8, -27, 16.0 * hp / Tuning.HP_MAX, 1), UI.GREEN if hp > 35 else UI.RED)
