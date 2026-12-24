class_name Fixture
extends Node2D
## Hình của đồ dùng được: cầu dao, cột điện, hộp điện, cần cẩu, bàn chế tạo. Chỉ để nhìn.
var game: Game
var kind := 0
var idx := 0          # thứ tự trong cùng loại
var _spr := Sprite2D.new()
var _light := PointLight2D.new()
var _t := randf() * 5.0

func setup(i: int) -> void:
	kind = game.arena.spots[i][0]
	position = game.arena.spots[i][1] + Vector2(0, 6)
	idx = game.arena.spots_of(kind).find(game.arena.spots[i][1])
	_spr.texture = load("res://assets/img/fixtures.png")
	_spr.hframes = 9
	_spr.offset = Vector2(0, -34)
	add_child(_spr)
	_light.texture = load("res://assets/img/light.png")
	_light.texture_scale = 0.45
	_light.position.y = -18
	add_child(_light)

## Đồ này còn việc để làm không.
func live() -> bool:
	var a := game.aux[0]
	match kind:
		Arena.SWITCH:
			return game.phase == Sim.PLAY and game.aux[idx] < 255
		Arena.POLE_AT:
			return a & (1 << idx) != 0
		Arena.POWER:
			return a & 4 != 0
		Arena.LEVER:
			return a & 8 != 0
	return game.phase == Sim.REST

func _process(dt: float) -> void:
	_t += dt
	var on := live()
	var c := Color("8fe6ff")
	match kind:
		Arena.SWITCH:
			_spr.frame = 0 if on else 1
			c = Color("ff7a4a") if on else Color("7bd88f")
		Arena.POLE_AT:
			_spr.frame = 2 if on else 3
		Arena.POWER:
			_spr.frame = 5 if on else 4
			c = Color("ffcf5a")
		Arena.LEVER:
			_spr.frame = 6
			c = Color("ffb03c")
		Arena.CRAFT, Arena.UPGRADE:
			_spr.frame = 7 if kind == Arena.CRAFT else 8
			c = Color("ffcf8a")
	_light.color = c
	_light.energy = 0.5 + 0.15 * sin(_t * 4.0) if on or kind == Arena.SWITCH else 0.0
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	if live() and kind != Arena.POLE_AT:  # mũi tên nhấp nhô báo chỗ có thể dùng
		var y := -58.0 + sin(_t * 4.0) * 2.5
		draw_colored_polygon(PackedVector2Array([Vector2(-5, y), Vector2(5, y), Vector2(0, y + 6)]), Color("ffe07a"))
	if kind == Arena.SWITCH and game.phase == Sim.PLAY and game.aux[idx] > 0 and game.aux[idx] < 255:
		draw_rect(Rect2(-11, -50, 22, 4), Color("101218"))
		draw_rect(Rect2(-10, -49, 20.0 * game.aux[idx] / 255.0, 2), Color("7bd88f"))
	if kind == Arena.POLE_AT and live() and fmod(_t, 1.1) < 0.12:
		draw_line(Vector2(randf_range(-9, 9), -50), Vector2(randf_range(-9, 9), -40), Color("d8fbff"), 1.0)

## Sàn thang máy và ô đánh dấu dưới cần cẩu, vẽ sát mặt đất.
class Pads extends Node2D:
	var game: Game
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _plate(r: Rect2, c: Color, a: float) -> void:
		draw_rect(r, Color("2c3038"))
		for i in 3:
			draw_rect(Rect2(r.position + Vector2(3, 4 + i * 15), Vector2(r.size.x - 6, 11)), Color("3b414b"))
		for i in 8:  # viền sọc vàng đen
			for y: float in [r.position.y, r.end.y - 3]:
				draw_rect(Rect2(r.position.x + i * 8, y, 8, 3), Color("c29a35") if i % 2 else Color("2f2d31"))
		draw_rect(r.grow(1), Color(c, a), false, 2.0)
	func _draw() -> void:
		var ar := game.arena
		if ar.entry != ar.lift:
			_plate(ar.entry, Color("59626f"), 0.8)
		var ready := game.phase == Sim.REST or game.phase == Sim.CLEAR
		var c := Color("7bffb8") if ready else Color("a8433c")
		_plate(ar.lift, c, 0.9)
		if ready:
			var k := 0.5 + 0.5 * sin(_t * 4.0)
			draw_rect(ar.lift, Color(c, 0.1 + 0.14 * k))
			draw_rect(ar.lift.grow(3 + 3 * k), Color(c, 0.6 * (1.0 - k)), false, 1.5)
			var m := ar.lift.get_center()
			for i in 2:
				var y := m.y + 4 - i * 9 - fmod(_t * 8.0, 9.0) * 0.5
				draw_polyline(PackedVector2Array([Vector2(m.x - 9, y + 6), Vector2(m.x, y - 2), Vector2(m.x + 9, y + 6)]), Color(c, 0.85), 2.5)
		if ar.zone == Vector2.ZERO:
			return
		var stage := game.boss.stage if game.boss else 1
		var z := Color("ffcf4a") if stage == 2 else Color("8a7a4a")
		if stage == 2 and game.boss_in_zone() and game.aux[0] & 8:
			z = Color("7bffb8")
		var s := Tuning.ZONE_RADIUS
		var a := (0.75 + 0.25 * sin(_t * 6.0)) if stage == 2 else 0.4
		draw_set_transform(ar.zone, 0.0, Vector2(1.0, 0.8))
		draw_circle(Vector2.ZERO, s, Color(z, 0.1))
		draw_arc(Vector2.ZERO, s, 0, TAU, 48, Color(z, a), 2.5)
		for i in 4:
			var d := Vector2.from_angle(PI / 4 + i * PI / 2)
			draw_line(d * s * 0.45, d * s * 0.8, Color(z, a), 3.0)
		draw_set_transform(Vector2.ZERO)

## Container treo trên cần cẩu giữa sân Boss.
class Crane extends Node2D:
	var game: Game
	var _tex: Texture2D = load("res://assets/img/containers.png")
	var _at := Vector2.ZERO
	var _drop := -1.0     # đã rơi bao lâu, âm là chưa rơi
	func drop(at: Vector2) -> void:
		_at = at
		_drop = 0.0
	func _process(dt: float) -> void:
		if _drop >= 0.0:
			_drop += dt
			if _drop > 2.2:
				_drop = -1.0
		queue_redraw()
	func _draw() -> void:
		var stage := game.boss.stage if game.boss else 1
		if stage == 3 and _drop < 0.0:
			return
		var at := game.arena.zone
		var h := 118.0
		var a := 0.5 if stage == 1 else 0.85
		if _drop >= 0.0:
			at = _at
			h = 118.0 * (1.0 - pow(minf(1.0, _drop / Tuning.CRANE_FALL), 2.0))
			a = clampf(2.2 - _drop, 0.0, 1.0)
		else:
			h += 90.0 * game.aux[2] / 255.0  # cẩu container mới từ trên xuống
			a *= 1.0 - game.aux[2] / 255.0
		draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 34.0 - h * 0.08, Color(0, 0, 0, 0.35 * a))
		draw_set_transform(Vector2.ZERO)
		var top := at + Vector2(-32, -44 - h + 14)
		if _drop < 0.0:
			for x: float in [8.0, 56.0]:
				draw_line(top + Vector2(x, 2), top + Vector2(32, -26), Color(0.1, 0.1, 0.12, a), 1.5)
			draw_line(top + Vector2(32, -26), top + Vector2(32, -300), Color(0.1, 0.1, 0.12, a), 2.0)
		draw_texture_rect_region(_tex, Rect2(top, Vector2(64, 44)), Rect2(0, 0, 64, 44), Color(1, 1, 1, a))
