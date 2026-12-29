class_name Actor
extends Node2D
## Hình của một người chơi (mình hoặc đồng đội).
const STRIDE := 40.0        # một vòng hai bước chạy được bấy nhiêu pixel, khoảng 2,3 vòng mỗi giây
var slot := 0
static var plain := false   # đang dựng cảnh cắt: không hiện tên và thanh máu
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
var gun := 0                # loại súng đang cầm
var bleed := 0
var prog := 0.0
var kills := 0
var max_hp := 100
var meter := 1.0             # mức sẵn sàng của kỹ năng
var marks := 0              # Skills.M_*, 4 bit cao là số thiết bị còn lại
var cast := 0.0             # tiến độ đặt thiết bị, 0 là không đặt
var trail: Array = []       # [thời điểm host, vị trí] để nội suy
var _t := 0.0
var _moved := 0.0
var _last := Vector2.ZERO
var _flash := 0.0
var _kick := 0.0
var _body := Sprite2D.new()
var _gun := Sprite2D.new()
var _muzzle := PointLight2D.new()
var _fire := Sprite2D.new()   # lửa ở đầu nòng
var _fire_t := 0.0
var _step := 0.0              # đã bước được bao nhiêu phần của một vòng chân
var _part := Sprite2D.new()   # linh kiện đang ôm trên đầu
var _tag: Label
var _lamp := PointLight2D.new()
const TIP := [20.0, 20.0, 17.0, 27.0, 22.0]   # từ vai tới đầu nòng
var _roll := 0.0
var _from := Vector2.ZERO
var torch := false          # tầng tối: đèn pin chiếu theo hướng ngắm
var _cone := PointLight2D.new()
var load_round := 1         # tầng nào, để biết đang mang món gì
var tox := 0.0
var keep := false      # trận The Mireborn: người bị loại vẫn nằm đó, còn kéo dậy được              # thanh nhiễm độc
var stress := 0.0           # thanh Áp lực
var gash := false           # đang chảy máu
var fit := 0                # phụ kiện trên khẩu đang cầm
var drip := 0.0             # tới giọt máu tiếp theo
var sick := false           # đang đứng trong khí
var crowd := 0              # số đồng đội đứng gần, để đèn không cộng dồn làm chói

func _ready() -> void:
	max_hp = Net.legacy.max_hp(slot, chr)
	hp = max_hp
	add_child(Art.shadow())
	Art.put(_body, "players", 24, 4, Vector2(2, -18))
	add_child(_body)
	Art.put(_part, Game.items_file(load_round), Sim.D_KINDS)
	_part.frame = 5
	add_child(_part)
	Art.put(_gun, "arms", 6, 32, Vector2(-16, -16))
	_gun.centered = false
	add_child(_gun)
	Art.put(_fire, "flash", 3, 5, Vector2(18, 0), false)
	_fire.material = Art.bright()
	_fire.visible = false
	add_child(_fire)
	var l := _lamp
	l.texture = load("res://assets/img/light.png")
	l.texture_scale = (1.0 if me else 0.7) if torch else 1.7 if me else 1.2
	l.color = Color("ffe9c9")
	l.position.y = -8
	add_child(l)
	var far := (0.62 if me else 0.5) if torch else 0.74 if me else 0.6
	_cone.texture = load("res://assets/img/cone.png")
	_cone.offset = Vector2(196, 0) * far
	_cone.texture_scale = far
	_cone.color = Color("fff0d0") if torch else Color("ffedd2")
	_cone.position.y = -10
	_cone.shadow_enabled = Settings.v.shadow
	_cone.shadow_color = Color(0, 0, 0, 0.75)
	_cone.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	_cone.shadow_filter_smooth = 2.5
	add_child(_cone)
	_muzzle.texture = l.texture
	_muzzle.texture_scale = 0.8
	_muzzle.color = Color("ffb454")
	_muzzle.energy = 0.0
	add_child(_muzzle)
	if not me:
		_tag = UI.label(who, 24, Tuning.COLORS[chr])
		_tag.scale = Vector2(0.32, 0.32)
		_tag.size = Vector2(320, 30)
		_tag.position = Vector2(-51, -52)
		_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tag.add_theme_color_override("font_outline_color", Color("101218"))
		_tag.add_theme_constant_override("outline_size", 8)
		_tag.light_mask = 0
		add_child(_tag)
	_last = position
	_from = position

func fire() -> void:
	_kick = 1.0
	_fire_t = 0.05 if gun != Items.FLAME else 0.0
	_fire.frame = gun * 3 + randi() % 3
	_muzzle.energy = [1.3, 2.2, 1.0, 2.0, 1.1][gun]

func charges() -> int:
	return (marks >> 4) & 3

## Kỹ năng bấm được ngay hay chưa.
func ready_skill() -> bool:
	if marks & Skills.M_BOOST:
		return false
	return charges() > 0 if chr == Skills.KENZA else meter >= 0.995

func hurt() -> void:
	_flash = 1.0

func _process(dt: float) -> void:
	if _tag:
		_tag.visible = not plain
	_t += dt
	_flash = maxf(0.0, _flash - dt * 6.0)
	_kick = maxf(0.0, _kick - dt * 12.0)
	_muzzle.energy = maxf(0.0, _muzzle.energy - dt * 18.0)
	var d := position.distance_to(_last)
	_last = position
	_moved = lerpf(_moved, d / maxf(dt, 0.001), minf(1.0, dt * 14.0))
	visible = state != 2 or keep
	modulate = Color(1, 1, 1, 1.0 if on else 0.35) if state != 2 else Color(0.5, 0.55, 0.62, 0.9)
	_body.self_modulate = Color(1 + _flash * 2, 1 - _flash * 0.4, 1 - _flash * 0.4)
	if tox > 0.5:
		_body.self_modulate = _body.self_modulate.lerp(Color(0.72, 1.12, 0.62), (tox - 0.5) * 1.2)
	if marks & Skills.M_AFTER:
		_body.self_modulate = _body.self_modulate.lerp(Color(0.55, 0.6, 0.8), 0.6)
	var left := cos(aim) < 0.0
	_body.flip_h = left
	_body.offset.x = -2.0 if left else 2.0
	# Chân bước theo quãng đường đi được nên không bị trượt; đi lùi thì chân cũng bước lùi
	var way := position.x - _from.x
	_from = position
	if d < 30.0:
		_step = fposmod(_step + d / STRIDE * (-1.0 if absf(way) > d * 0.4 and way < 0.0 != left else 1.0), 1.0)
	var f := 0
	var bob := 0.0
	var stuck := marks & Skills.M_PIN != 0
	var carry := marks & Skills.M_CARRY != 0
	if state > 0 or stuck:
		f = 22 + int(_t * 1.5) % 2
	elif flags & Sim.F_ROLL:
		_roll += dt * 17.0
		f = 16 + int(_roll) % 6
	elif _moved > 20.0:
		var k := int(_step * 12.0) % 12
		f = 4 + k
		bob = 0.47 + 0.53 * cos(TAU * 2.0 * (k / 12.0 - 0.16))   # tay súng nhún theo vai
	else:
		f = int(_t * 3.2) % 4
		bob = [0.0, 0.23, 0.4, 0.2][f]
	if not flags & Sim.F_ROLL:
		_roll = 0.0
	_body.frame = chr * 24 + f
	var lift := carry and not (load_round == 9 and Net.solo)   # hai tay giơ món đồ lên đầu
	_gun.visible = state == 0 and not flags & Sim.F_ROLL and not stuck
	_part.visible = carry and state == 0
	var run := _moved > 20.0
	var at := Vector2((0.5 if run else -1.6) * (-1.0 if left else 1.0), -22.7 + bob)
	if lift:
		_gun.rotation = 0.0
		_gun.flip_v = false
		_gun.flip_h = left
		_gun.offset.x = -38.0 if left else -16.0
		_gun.frame = chr * 6 + 5
		_gun.position = at
		_part.position = at + Vector2(1.5 if not left else -1.5, -20.0)
	else:
		_gun.flip_h = false
		_gun.offset.x = -16.0
		_gun.rotation = aim + (sin(_t * 9.0) * 0.25 + (0.7 if not left else -0.7) if flags & Sim.F_RELOAD else 0.0)
		_gun.flip_v = left
		_gun.frame = (fit * 4 + chr) * 6 + gun
		_gun.position = at - Vector2.from_angle(aim) * _kick * 2.2
		_part.position = Vector2(-7.0 if not left else 7.0, -12.0)
	var tip: Vector2 = at + Vector2.from_angle(aim) * TIP[gun]
	_muzzle.position = tip
	_fire_t -= dt
	_fire.visible = _fire_t > 0.0 and _gun.visible and not lift
	_fire.position = tip
	_fire.rotation = aim
	_lamp.energy = lerpf(_lamp.energy, (0.5 if me else 0.35) / (1.0 + 0.9 * crowd), minf(1.0, dt * 5.0))
	_cone.rotation = aim
	_cone.energy = (((1.1 if me else 0.7) if torch else 0.95 if me else 0.6) if state == 0 and on else 0.0) * (1.0 if randf() > 0.004 else 0.3)
	queue_redraw()

func _draw() -> void:
	if state == 0:
		_aura()
	if state == 1:
		draw_arc(Vector2(0, -22), 7, -PI / 2, -PI / 2 + TAU, 24, Color(0, 0, 0, 0.6), 3.5)
		if prog > 0.0:
			draw_arc(Vector2(0, -22), 7, -PI / 2, -PI / 2 + TAU * prog, 24, UI.GREEN, 2.5)
		else:
			draw_arc(Vector2(0, -22), 7, -PI / 2, -PI / 2 + TAU * clampf(bleed / 30.0, 0, 1), 24, UI.RED, 2.5)
		draw_rect(Rect2(-1, -26, 2, 8), Color.WHITE)
		draw_rect(Rect2(-4, -23, 8, 2), Color.WHITE)
	elif state == 0 and not me and not plain:
		draw_rect(Rect2(-9, -41, 18, 3), Color("101218"))
		draw_rect(Rect2(-8, -40, 16.0 * hp / max_hp, 1), UI.GREEN if hp > max_hp * 0.35 else UI.RED)
		if tox > 0.02:
			draw_rect(Rect2(-9, -38, 18, 3), Color("101218"))
			draw_rect(Rect2(-8, -37, 16.0 * tox, 1), Swamp.TOXIC)
	if state == 0 and flags & Sim.F_DUTY:  # đang làm nhiệm vụ: cả đội nhìn vào mà bảo vệ
		var y := -60.0 + sin(_t * 5.0) * 1.5
		var c := Color("7be0ff")
		draw_colored_polygon(PackedVector2Array([Vector2(-7, y - 7), Vector2(7, y - 7), Vector2(7, y), Vector2(0, y + 8), Vector2(-7, y)]), Color("101218"))
		draw_colored_polygon(PackedVector2Array([Vector2(-5, y - 5), Vector2(5, y - 5), Vector2(5, y - 1), Vector2(0, y + 5), Vector2(-5, y - 1)]), c)
		draw_rect(Rect2(-1, y - 4, 2, 4), Color("101218"))
		draw_rect(Rect2(-1, y + 1, 2, 2), Color("101218"))
	if state == 0 and prog > 0.0:  # đang dùng Medkit
		draw_arc(Vector2(0, -49), 6, -PI / 2, -PI / 2 + TAU, 24, Color(0, 0, 0, 0.6), 3.5)
		draw_arc(Vector2(0, -49), 6, -PI / 2, -PI / 2 + TAU * prog, 24, UI.GREEN, 2.5)
		draw_rect(Rect2(-1, -52, 2, 6), Color.WHITE)
		draw_rect(Rect2(-3, -50, 6, 2), Color.WHITE)
	if cast > 0.0:
		draw_arc(Vector2(0, -44), 5, -PI / 2, -PI / 2 + TAU * cast, 20, Tuning.COLORS[chr], 2.0)

## Vòng sáng dưới chân: đang bùng nổ, hoặc Fort đang Bất khuất.
func _aura() -> void:
	var c := Color.TRANSPARENT
	if marks & Skills.M_BOOST:
		c = Tuning.COLORS[chr]
	elif marks & Skills.M_GUARD:
		c = Color("c8ced8")
	if c.a == 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
	var r := 12.0 + sin(_t * 12.0) * 1.5
	draw_circle(Vector2.ZERO, r, Color(c, 0.28))
	draw_arc(Vector2.ZERO, r, 0, TAU, 28, c, 2.0)
	draw_set_transform(Vector2.ZERO)
