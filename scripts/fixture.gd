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
	_spr.hframes = 21
	if kind >= Arena.LOCKER:
		_spr.texture = load("res://assets/img/fixtures2.png")
		_spr.hframes = 12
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
		Arena.BENCH:
			return a == 1 and game.aux[6] == 0
		Arena.CAGE:
			return a == 0 and game.aux[5] == Mission.CAGE + 1
		Arena.HOLD:
			return a == 0 and game.aux[5] == Mission.CAGE + 1 and not game.aux[7] & (1 << idx)
		Arena.VALVE:
			return game.aux[4] == idx + 1 or game.aux[5] == idx + 1
		Arena.BUTTON:
			return a >= 2 and game.aux[3] == 0
		Arena.SCREEN, Arena.PAD:
			return a == 0
		Arena.STATION:
			return a == 1 and game.aux[1 + idx] == 0
		Arena.LOCKER:
			return game.phase == Sim.PLAY and a >> 4 == 0 and not game.aux[2] & (1 << idx) and game.aux[2] >> 4 == 0
		Arena.CRANK:
			return game.phase == Sim.PLAY and (a >> 4) - 1 == idx and game.swamp.events[idx] == Marsh.SHUT and game.aux[7] > 0
		Arena.PURIFIER:
			return game.phase == Sim.PLAY and game.aux[4] > 0
		Arena.WHEEL:
			return game.phase == Sim.PLAY and not a & 48 and idx / 2 == (a & 15) - 1
		Arena.PYLON:
			var k := game.swamp.live.find(idx)
			return game.phase == Sim.PLAY and k >= 0 and game.aux[k] < 255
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
		Arena.CAGE:
			_spr.frame = 15 if on else 16
			c = Color("7be0ff")
		Arena.HOLD:
			_spr.frame = 18 if game.aux[0] == 0 and game.aux[5] == Mission.CAGE + 1 and game.aux[7] & (1 << idx) else 17
			c = Color("7be0ff")
		Arena.VALVE:
			_spr.frame = 20 if on else 19
			c = Color("ff5a3a")
		Arena.BENCH:
			_spr.frame = 9
			c = Color("7be0ff")
		Arena.BUTTON:
			_spr.frame = 10
			c = Color("ff7a4a")
		Arena.SCREEN:
			_spr.frame = 11
			c = Color("8dff9f")
		Arena.PAD:
			_spr.frame = 12
			c = Color("ffcf5a")
		Arena.STATION:
			_spr.frame = 14 if game.aux[1 + idx] == 2 or game.aux[1 + idx] == 1 and fmod(_t, 0.4) < 0.2 else 13
			c = Color("ffe9a0") if game.aux[1 + idx] else Color("ff7a4a")
		Arena.LOCKER:
			_spr.frame = 0 if on or not game.aux[2] & (1 << idx) else 1 if (game.aux[0] >> 4) - 1 == idx and not game.aux[2] & 8 else 2
			c = Color("8dffcf")
		Arena.CRANK:
			_spr.frame = 3
			c = Color("ffcf5a")
			_spr.position.x = 0.0
		Arena.PURIFIER:
			_spr.frame = 6 if game.aux[2] >> 4 == Marsh.PURGE and not on or game.phase == Sim.CLEAR else 5
			c = Color("ff7a4a") if on else Color("8dffcf")
		Arena.WHEEL:
			_spr.frame = 7 if on else 8
			c = Color("ffcf5a")
		Arena.PYLON:
			var k := game.swamp.live.find(idx)
			_spr.frame = 11 if k < 0 else 10 if game.aux[k] == 255 or game.phase == Sim.CLEAR else 9
			c = Color("ffcf5a") if _spr.frame == 9 else Color("8dffcf")
	_light.color = c
	_light.energy = 0.5 + 0.15 * sin(_t * 4.0) if on or kind == Arena.SWITCH or _spr.frame in [6, 10] and kind >= Arena.LOCKER else 0.0
	if kind == Arena.STATION and game.aux[1 + idx]:  # trạm đã bật thì soi sáng cả phòng
		_light.texture_scale = 2.2
		_light.energy = 0.8
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	if kind == Arena.PURIFIER and game.phase == Sim.PLAY:  # ba ngăn bình lọc
		for i in 3:
			var r := Rect2(-10 + i * 7, -31, 6, 14)
			if game.aux[0] & 15 > i:
				draw_rect(r, Color("8fd8e8") if game.aux[4] != i + 1 or fmod(_t, 0.4) < 0.2 else Color("ff5a4a"))
	if live() and kind != Arena.POLE_AT and (kind != Arena.PYLON or game.swamp.near(position)):  # mũi tên nhấp nhô báo chỗ có thể dùng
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
	func _flames(at: Vector2, k: float) -> void:
		draw_set_transform(at, 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, Tuning.FIRE_RADIUS, Color(0.55, 0.16, 0.05, 0.6 * k))
		draw_set_transform(Vector2.ZERO)
		for i in 5:
			var g := fmod(_t * 1.8 + i * 0.37 + at.x * 0.01, 1.0)
			var b := at + Vector2((i - 2) * 6.0 + sin(_t * 7.0 + i) * 2.0, 4.0 - g * 15.0)
			draw_circle(b, 5.0 * (1.0 - g) + 1.0, Color(1.0, 0.75 - g * 0.5, 0.2, (1.0 - g * 0.6) * k))
	func _plate(r: Rect2, c: Color, a: float) -> void:
		draw_rect(r, Color("2c3038"))
		for i in 3:
			draw_rect(Rect2(r.position + Vector2(3, 4 + i * 15), Vector2(r.size.x - 6, 11)), Color("3b414b"))
		for i in 8:  # viền sọc vàng đen
			for y: float in [r.position.y, r.end.y - 3]:
				draw_rect(Rect2(r.position.x + i * 8, y, 8, 3), Color("c29a35") if i % 2 else Color("2f2d31"))
		draw_rect(r.grow(1), Color(c, a), false, 2.0)
	func _mat(r: Rect2, c: Color, a: float) -> void:  # bậc thềm trước cửa lớn
		draw_rect(r, Color("2a302b"))
		for i in 4:
			draw_rect(Rect2(r.position + Vector2(2, 2 + i * 11.5), Vector2(r.size.x - 4, 9)), Color("39423b"))
		draw_rect(r.grow(1), Color(c, a), false, 2.0)
	func _draw() -> void:
		var ar := game.arena
		if ar.entry != ar.lift:
			if Items.reg:
				_mat(ar.entry, Color("59626f"), 0.5)
			else:
				_plate(ar.entry, Color("59626f"), 0.8)
		var ready := game.phase == Sim.REST or game.phase == Sim.CLEAR
		var c := Color("7bffb8") if ready else Color("a8433c")
		if Items.reg:
			_mat(ar.lift, c, 0.8)
		else:
			_plate(ar.lift, c, 0.9)
		if ready:
			var k := 0.5 + 0.5 * sin(_t * 4.0)
			draw_rect(ar.lift, Color(c, 0.1 + 0.14 * k))
			draw_rect(ar.lift.grow(3 + 3 * k), Color(c, 0.6 * (1.0 - k)), false, 1.5)
			var m := ar.lift.get_center()
			for i in 2:
				var y := m.y + 4 - i * 9 - fmod(_t * 8.0, 9.0) * 0.5
				draw_polyline(PackedVector2Array([Vector2(m.x - 9, y + 6), Vector2(m.x, y - 2), Vector2(m.x + 9, y + 6)]), Color(c, 0.85), 2.5)
		for x: Array in game.pools:
			if x[2]:
				_flames(x[0], clampf(x[1], 0.0, 1.0))
				continue
			if x[1] > Tuning.ACID_TIME:  # axit còn đang bay
				continue
			var k := clampf(x[1], 0.0, 1.0)
			draw_set_transform(x[0], 0.0, Vector2(1.0, 0.8))
			draw_circle(Vector2.ZERO, Tuning.ACID_RADIUS, Color(0.36, 0.55, 0.12, 0.55 * k))
			draw_circle(Vector2(3, -2), Tuning.ACID_RADIUS * 0.7, Color(0.62, 0.86, 0.22, 0.5 * k))
			draw_arc(Vector2.ZERO, Tuning.ACID_RADIUS, 0, TAU, 32, Color(0.82, 1.0, 0.4, 0.8 * k), 1.5)
			for i in 4:
				var g := fmod(_t * 0.9 + i * 0.25, 1.0)
				draw_arc(Vector2.from_angle(i * 2.4 + 1) * 15.0, 1.0 + g * 3.0, 0, TAU, 10, Color(0.9, 1.0, 0.6, (1.0 - g) * k), 1.0)
			draw_set_transform(Vector2.ZERO)
		for v in ar.vents:
			var hot: bool = game.grates.has(v)
			draw_set_transform(v, 0.0, Vector2(1.0, 0.7))
			draw_circle(Vector2.ZERO, 13.0, Color("15131c"))
			draw_circle(Vector2.ZERO, 11.0, Color("7be0ff") if hot and fmod(_t, 0.24) < 0.12 else Color("2c3038"))
			for i in 4:
				draw_line(Vector2(-9 + i * 6, -8), Vector2(-9 + i * 6, 8), Color("59626f"), 2.0)
			draw_arc(Vector2.ZERO, 12.0, 0, TAU, 28, Color("7b838d"), 2.0)
			if hot:
				draw_arc(Vector2.ZERO, 16.0 + 8.0 * fmod(_t * 2.0, 1.0), 0, TAU, 32, Color("7be0ff", 1.0 - fmod(_t * 2.0, 1.0)), 2.5)
			draw_set_transform(Vector2.ZERO)
		if ar.dark:  # vòng khởi động của trạm điện: phải có người đứng trong
			var st := ar.spots_of(Arena.STATION)
			for i in 2:
				if game.aux[1 + i] != 1:
					continue
				var w := game.aux[3 + i] / 255.0
				draw_circle(st[i], Tuning.WARM_RING, Color(1.0, 0.8, 0.35, 0.1 + 0.05 * sin(_t * 5.0)))
				draw_arc(st[i], Tuning.WARM_RING, 0, TAU, 56, Color(1.0, 0.8, 0.35, 0.45), 1.5)
				draw_arc(st[i], Tuning.WARM_RING, -PI / 2, -PI / 2 + TAU * w, 56, Color(1.0, 0.88, 0.5, 0.95), 4.0)
		if ar.press != Vector2.ZERO:
			var hot := game.aux[0] >= 2
			var pc := Color("ff7a4a") if hot else Color("8a7a4a")
			draw_set_transform(ar.press, 0.0, Vector2(1.0, 0.8))
			draw_circle(Vector2.ZERO, Tuning.PRESS_ZONE, Color(pc, 0.14))
			draw_arc(Vector2.ZERO, Tuning.PRESS_ZONE, 0, TAU, 40, Color(pc, 0.6 + 0.3 * sin(_t * 6.0) if hot else 0.4), 2.0)
			draw_set_transform(Vector2.ZERO)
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

## Máy dập nhỏ trên băng chuyền và máy dập lớn ở tầng 2.
class Stamps extends Node2D:
	var game: Game
	var _down := {}        # vị trí: thời gian từ lúc giáng xuống
	var _big := -1.0
	func hit(at: Vector2) -> void:
		_down[at] = 0.0
	func press() -> void:
		_big = 0.0
	func _process(dt: float) -> void:
		for k: Vector2 in _down.keys():
			_down[k] += dt
			if _down[k] > 0.7:
				_down.erase(k)
		if _big >= 0.0:
			_big += dt
			if _big > Tuning.PRESS_TIME + 1.0:
				_big = -1.0
		queue_redraw()
	func _head(at: Vector2, h: float, w: float, c: Color) -> void:
		draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, w * 0.62, Color(0, 0, 0, 0.32))
		draw_set_transform(Vector2.ZERO)
		var y := at.y - h
		draw_rect(Rect2(at.x - w * 0.18, y - 190, w * 0.36, 172), Color("6a6f78", 0.55))
		draw_rect(Rect2(at.x - w * 0.5 - 1, y - 23, w + 2, 26), Color("15131c"))
		draw_rect(Rect2(at.x - w * 0.5, y - 22, w, 24), c)
		draw_rect(Rect2(at.x - w * 0.5, y - 22, w, 3), c.lightened(0.35))
		for i in int(w / 6):
			draw_rect(Rect2(at.x - w * 0.5 + i * 6, y - 3, 3, 5), Color("c29a35"))
	func _draw() -> void:
		for at in game.arena.stamps:
			var t: float = _down.get(at, 0.7)
			_head(at, 62.0 * clampf((t - 0.18) / 0.5, 0.0, 1.0), 30.0, Color("59626f"))
		var h := 74.0
		if _big >= 0.0:
			h = 74.0 * (1.0 - pow(minf(1.0, _big / Tuning.PRESS_TIME), 3.0)) if _big < Tuning.PRESS_TIME + 0.35 else 74.0 * clampf((_big - Tuning.PRESS_TIME - 0.35) / 0.6, 0.0, 1.0)
		var on := game.aux[0] >= 2
		_head(game.arena.press, h, 62.0, Color("a83a2e") if on else Color("5a4a4a"))

## Cổng laser chắn khu trạm điện ở tầng hầm.
class Bars extends Node2D:
	var game: Game
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		for b in game.arena.bars:
			draw_rect(Rect2(b.x - 8, b.y - 10, 16, 16), Color("2c3038"))
			for i in 3:
				var x := b.x - 5 + i * 5
				draw_rect(Rect2(x - 1.5, b.y - 24, 3, 28), Color(1.0, 0.25, 0.2, 0.35 + 0.15 * sin(_t * 9.0 + i)))
				draw_rect(Rect2(x - 0.5, b.y - 24, 1, 28), Color(1.0, 0.75, 0.65, 0.95))

## Mảnh giấy ghi mã ở tầng hầm: gần như không thấy, chỉ lóe lên khi đèn pin quét qua.
class Notes extends Node2D:
	var game: Game
	var _t := 0.0
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		if game.phase != Sim.PLAY or game.aux[0] != 0:
			return
		for k in 2:
			if game.aux[5 + k] == 0:
				continue
			var at := game.arena.notes[game.aux[5 + k] - 1]
			var lit := 0.12
			for a: Actor in game.actors.values():
				var v := at - a.position
				if a.on and a.state == Sim.NORMAL and game.arena.sees(a.position, at) and (v.length() < 45.0 or v.length() < 190.0 and absf(angle_difference(a.aim, v.angle())) < 0.45):
					lit = 1.0
			if game.aux[7] & (1 << k):
				lit = 1.0
			draw_set_transform(at, 0.18, Vector2.ONE)
			draw_rect(Rect2(-5, -6, 10, 12), Color(0.93, 0.89, 0.74, lit))
			for i in 3:
				draw_line(Vector2(-3, -3 + i * 3), Vector2(3, -3 + i * 3), Color(0.35, 0.3, 0.3, lit), 1.0)
			draw_set_transform(Vector2.ZERO)
			if lit > 0.5:  # tia lóe hình sao
				var g := 5.0 + 5.0 * absf(sin(_t * 3.0))
				for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
					draw_line(at + Vector2(5, -6) - d * g, at + Vector2(5, -6) + d * g, Color(1, 1, 0.85, 0.9), 1.5)

## Tầng 5: cửa lò ở vách trên, nơi Boss bước ra, và cửa thang máy khép lại trong lúc đánh.
class Furnace extends Node2D:
	const W := 60.0
	const H := 46.0
	var game: Game
	var open := true
	var shut := 1.0
	var pulse := 1.0
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		var o := Vector2(520 - W * 0.5, 84 - H) - position
		draw_rect(Rect2(o - Vector2(7, 7), Vector2(W + 14, H + 9)), Color("15131c"))
		draw_rect(Rect2(o - Vector2(5, 5), Vector2(W + 10, H + 6)), Color("4c5562"))
		draw_rect(Rect2(o - Vector2(5, 5), Vector2(W + 10, 2)), Color("8d97a4"))
		for i in 5:
			for x: float in [o.x - 4, o.x + W + 1]:
				draw_rect(Rect2(x, o.y + i * 10, 2, 2), Color("20242b"))
		draw_rect(Rect2(o, Vector2(W, H)), Color("170a0a"))
		if open:  # lòng lò cháy đỏ
			for i in 5:
				var g := 1.0 - i * 0.17
				draw_rect(Rect2(o.x + W * 0.5 * (1.0 - g), o.y + H * (1.0 - g), W * g, H * g), Color("7a1c10").lerp(Color("ffd070"), i / 5.0))
			for i in 7:
				var h := 10.0 + 9.0 * absf(sin(_t * (3.0 + i * 0.7) + i * 1.9))
				var x := o.x + 4 + i * 8.0
				draw_colored_polygon(PackedVector2Array([Vector2(x - 5, o.y + H), Vector2(x, o.y + H - h), Vector2(x + 5, o.y + H)]), Color("ff8a30") if i % 2 else Color("ffc858"))
			draw_colored_polygon(PackedVector2Array([o + Vector2(0, 0), o + Vector2(8, 4), o + Vector2(3, 17), o + Vector2(7, 30), o + Vector2(0, H)]), Color("39424e"))  # bản lề còn dính mảnh cửa rách
			draw_colored_polygon(PackedVector2Array([o + Vector2(W, 0), o + Vector2(W - 6, 9), o + Vector2(W - 9, 20), o + Vector2(W, 28)]), Color("39424e"))
		else:
			for k in 2:
				var x := o.x + k * (W * 0.5 + 1.0)
				draw_rect(Rect2(x, o.y, W * 0.5 - 1.0, H), Color("39424e"))
				draw_rect(Rect2(x + 3, o.y + 4, W * 0.5 - 7, 15), Color("2b323c"))
				draw_rect(Rect2(x + 3, o.y + 25, W * 0.5 - 7, 16), Color("2b323c"))
				draw_rect(Rect2(x, o.y + 21, W * 0.5 - 1.0, 2), Color("59626f"))
			var a := pulse * (0.75 + 0.25 * sin(_t * 2.6))
			draw_rect(Rect2(o.x + W * 0.5 - 1.5, o.y, 3, H), Color(1.0, 0.25, 0.12, a))
			draw_rect(Rect2(o.x + W * 0.5 - 0.5, o.y, 1, H), Color(1.0, 0.8, 0.5, a))
			draw_rect(Rect2(o.x + W * 0.5 - 6, o.y, 12, H), Color(1.0, 0.2, 0.1, 0.18 * a))

## Cửa thang máy của tầng 5, khép từ hai bên vào giữa.
class Shutter extends Node2D:
	var game: Game
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var r := game.arena.lift
		var k := game.furnace.shut
		if k <= 0.0 or game.phase != Sim.PLAY:
			return
		for side in 2:
			var w := r.size.x * 0.5 * k
			var x := r.position.x if side == 0 else r.end.x - w
			draw_rect(Rect2(x, r.position.y, w, r.size.y), Color("39424e"))
			for i in 6:
				draw_rect(Rect2(x, r.position.y + i * 8, w, 1.5), Color("2b323c"))
			draw_rect(Rect2(x + (w - 3.0 if side == 0 else 0.0), r.position.y, 3, r.size.y), Color("c29a35"))
		draw_rect(r.grow(1), Color(1.0, 0.25, 0.2, 0.55 + 0.35 * sin(Time.get_ticks_msec() * 0.006)), false, 2.0)
