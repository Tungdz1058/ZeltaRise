class_name Gore
extends Node2D
## Xác quái: đổ gục, rơi tay chân, nổ đầu, vỡ thành mảng. Mỗi máy tự vẽ, không ảnh hưởng luật chơi và không tốn mạng.
## Lớp này vẽ những gì đã nằm trên sàn. Mảnh đang bay nằm ở lớp Air phía trên người chơi.
enum { BULLET, NEAR, FAR, SNIPE, BLAST, FIRE, PLAIN }   # chết vì gì, host gửi kèm trong tin "kill"
enum { BODY, HEAD, ARM, LEG_A, LEG_B }
const CELL := Vector2(62, 48)
const FOOT := 42.6            # từ mép trên của ô hình xuống tới chân
const STAY := 24.0            # nằm lại bao lâu
const FADE := 5.0
const LIMIT := [0, 60, 150]   # số mảnh tối đa theo mức máu me
const BODIES := [0, 18, 36]
var game: Game
var arena: Arena
var bodies: Array = []
var bits: Array = []
var _air := Air.new()
var _still := false

class Bit:
	var tex: String
	var from: Rect2
	var mid: Vector2
	var at: Vector2           # chỗ trên sàn
	var h := 0.0              # cao bao nhiêu so với sàn
	var vel := Vector2.ZERO
	var up := 0.0
	var rot := 0.0
	var spin := 0.0
	var flip := false
	var tint := Color.WHITE
	var t := 0.0
	var down := false
	var trail := 0.0          # còn vệt máu kéo bao nhiêu pixel
	var wet := true

class Corpse:
	var row := 0
	var swamp := false
	var at: Vector2
	var flip := false
	var on := [true, true, true, true, true]
	var side := 1.0
	var vel := Vector2.ZERO
	var t := 0.0
	var wait := 0.0           # đứng lảo đảo bao lâu rồi mới đổ
	var burnt := false
	var pool := false
	var quad := false         # quái bốn chân thì lật ngửa chứ không đổ nghiêng

func _ready() -> void:
	_air.gore = self
	_air.z_index = 8
	add_child(_air)

func level() -> int:
	return clampi(Settings.v.gore, 0, 2)

## Zombie loại `kind`, hình ở hàng `row`, vừa chết ở `at` vì `how`, đòn đánh bay theo hướng `ang`.
func die(kind: int, row: int, at: Vector2, flip: bool, ang: float, how: int) -> void:
	var lv := level()
	if lv == 0 or not is_visible_in_tree():
		return
	var swamp := game.swamp != null
	var d := Vector2.from_angle(ang)
	var fire := how == FIRE
	var big := (kind in [4, 6] or kind == 7 and swamp) and not fire
	var burst := kind == 2 or how == BLAST or how == NEAR or big
	if lv == 1 and burst and not big:
		burst = randf() < 0.35
	if kind == 7 and not swamp and not fire:   # tấm giáp bung ra trước
		for i in 4:
			_scrap(9 + i % 3, at, 24.0, d.rotated(randf_range(-0.9, 0.9)) * randf_range(50, 120), randf_range(90, 170))
	if burst:
		var push := 0.0 if how == BLAST and kind != 2 and not big else 150.0 if how == NEAR else 60.0
		for i in 5:
			var out := Vector2.from_angle(TAU * i / 5.0 + randf_range(-0.5, 0.5)) * randf_range(35, 95)
			if how == BLAST:
				out = out * 1.5 + d * 60.0
			_part(row, swamp, i, at, flip, out + d * push * randf_range(0.5, 1.2), randf_range(80, 200), 40.0 if big else 14.0)
		var n := (5 if big else 7) if lv == 2 else 3
		for i in n:
			_scrap(_meat(kind, swamp), at, randf_range(10, 28), Vector2.from_angle(randf() * TAU) * randf_range(20, 90) + d * push * randf_range(0.3, 1.1), randf_range(70, 190))
		_spray(at, ang, 34 if how == NEAR else 26)
		return
	var c := Corpse.new()
	c.row = row
	c.swamp = swamp
	c.at = at
	c.flip = flip
	c.burnt = fire
	c.quad = swamp and kind == 1
	c.side = -1.0 if d.x < 0.0 else 1.0
	c.vel = Vector2.ZERO if fire else d * {FAR: 95.0, SNIPE: 80.0, NEAR: 120.0, BLAST: 140.0}.get(how, 34.0)
	c.wait = 0.35 if fire else 0.16 if kind == 7 else 0.0
	var off: Array = []
	match how:
		SNIPE:
			off = [HEAD]
		FAR:
			off = [ARM, [LEG_A, LEG_B].pick_random()] if lv == 2 else [ARM]
		BULLET, NEAR, BLAST:
			off = [HEAD] if randf() < 0.25 else [[ARM, ARM, LEG_A, LEG_B].pick_random()]
	for k: int in off:
		c.on[k] = false
		if k == HEAD:   # đầu nổ thành vụn chứ không rơi nguyên
			for i in 4 if lv == 2 else 2:
				_scrap([8, 7, 0, 2][i], at, 34.0, d.rotated(randf_range(-0.7, 0.7)) * randf_range(30, 130), randf_range(60, 150), 0.8)
			_spray(at + Vector2(0, -13), ang, 30 if how == SNIPE else 16, 1.7 if how == SNIPE else 1.0)
			if how == SNIPE:   # vệt máu dài theo hướng đạn
				for i in 5:
					game.decals.add(at + d * (16.0 + i * 13.0) + Vector2(randf_range(-4, 4), randf_range(-4, 4)), i > 1)
		else:
			_part(row, swamp, k, at, flip, d.rotated(randf_range(-0.6, 0.6)) * randf_range(40, 110), randf_range(70, 140), 12.0)
	if fire:
		game.fx.smoke(at + Vector2(0, -14), 5, 15.0, Color(0.12, 0.11, 0.12), 8.0)
		game.fx.burst(at, -PI / 2, 14, Color("ff9a3c"), 90.0)
	else:
		_spray(at, ang, 14)
	bodies.append(c)
	if bodies.size() > BODIES[lv]:
		bodies.pop_front()
	_still = false

## Tinh anh: vỡ thành 8 mảng lớn, kéo vệt máu. look: 0 còn giáp, 1 hết giáp, 2 Kẻ Tái Sinh.
func smash(look: int, at: Vector2, flip: bool, burnt := false) -> void:
	if level() == 0 or not is_visible_in_tree():
		return
	for i in 8:
		var b := Bit.new()
		b.tex = "gib_big"
		b.from = Rect2(i * 84, look * 76, 84, 76)
		b.mid = Gibs.BIG[look][i]
		b.at = at + Vector2((b.mid.x - 42.0) * (-1.0 if flip else 1.0), randf_range(-3, 3))
		b.h = maxf(2.0, 72.0 - b.mid.y)
		b.flip = flip
		b.vel = Vector2.from_angle(TAU * i / 8.0 + randf_range(-0.4, 0.4)) * randf_range(45, 120) * Vector2(1, 0.7)
		b.up = randf_range(90, 210)
		b.spin = randf_range(-7, 7)
		b.trail = 70.0
		b.tint = Color(0.24, 0.2, 0.19) if burnt else Color.WHITE
		_put(b)
	for i in 14:
		_scrap((9 + i % 3) if look == 0 and i < 7 else i % 7, at, randf_range(10, 44), Vector2.from_angle(randf() * TAU) * randf_range(40, 170), randf_range(90, 240))
	_spray(at, -PI / 2, 40)

## Vài vụn thịt văng ra khi Boss trúng đòn nặng hoặc chết.
func chunks(at: Vector2, n: int, plates := false) -> void:
	if level() == 0 or not is_visible_in_tree():
		return
	for i in n:
		_scrap(9 + i % 3 if plates and i % 2 == 0 else i % 7, at, randf_range(14, 60), Vector2.from_angle(randf() * TAU) * randf_range(40, 200), randf_range(90, 260), 1.6)

func _meat(kind: int, swamp: bool) -> int:
	if swamp and kind == 7:
		return [12, 13, 12, 0][randi() % 4]
	if kind == 10:
		return 14 + randi() % 2
	return randi() % 7

func _part(row: int, swamp: bool, k: int, at: Vector2, flip: bool, vel: Vector2, up: float, trail: float) -> void:
	var b := Bit.new()
	b.tex = "gibs2" if swamp else "gibs"
	b.from = Rect2(Vector2(k, row) * CELL, CELL)
	b.mid = Gibs.MID[1 if swamp else 0][row][k]
	b.at = at + Vector2((b.mid.x - CELL.x * 0.5) * (-1.0 if flip else 1.0), 0)
	b.h = maxf(1.0, FOOT - b.mid.y)
	b.flip = flip
	b.vel = vel * Vector2(1, 0.72)
	b.up = up
	b.spin = randf_range(-9, 9)
	b.trail = trail
	_put(b)

func _scrap(i: int, at: Vector2, h: float, vel: Vector2, up: float, z := 0.0) -> void:
	var b := Bit.new()
	b.tex = "meat"
	b.from = Rect2(i * 16, 0, 16, 16)
	b.mid = Vector2(8, 8)
	b.at = at + Vector2(randf_range(-4, 4), randf_range(-2, 2))
	b.h = h
	b.vel = vel * Vector2(1, 0.72)
	b.up = up
	b.rot = randf() * TAU
	b.spin = randf_range(-14, 14)
	b.wet = i < 9
	b.trail = 6.0 if z < 1.0 else 30.0
	_put(b)

func _put(b: Bit) -> void:
	bits.append(b)
	if bits.size() > LIMIT[level()]:
		bits.pop_front()
	_still = false

func _spray(at: Vector2, ang: float, n: int, k := 1.0) -> void:
	game.fx.burst(at, ang, n, Color("8e1a22"), 150.0 * k)
	game.fx.burst(at, ang, n / 2, Color("5a0c14"), 105.0 * k)

func _process(dt: float) -> void:
	if bits.is_empty() and bodies.is_empty():
		return
	var moving := false
	for b: Bit in bits:
		b.t += dt
		if b.down:
			moving = moving or b.t > STAY
			continue
		moving = true
		b.up -= 420.0 * dt
		b.h += b.up * dt
		b.rot += b.spin * dt
		var to := b.at + b.vel * dt
		if arena.is_solid(to.x, to.y):
			b.vel *= -0.25
		else:
			if b.trail > 0.0 and b.h <= 1.0:
				b.trail -= to.distance_to(b.at)
				if randf() < 0.3:
					game.decals.add(to, true)
			b.at = to
		if b.h <= 0.0:
			b.h = 0.0
			if b.up < -70.0:
				if b.wet and randf() < 0.6:
					game.decals.add(b.at, true)
				b.up *= -0.3
				b.vel *= 0.55
				b.spin *= 0.5
			else:
				b.up = 0.0
				b.vel = b.vel.move_toward(Vector2.ZERO, 260.0 * dt)
				b.spin = move_toward(b.spin, 0.0, 30.0 * dt)
				if b.vel.length() < 4.0:
					b.down = true
	bits = bits.filter(func(b: Bit) -> bool: return b.t < STAY + FADE)
	for c: Corpse in bodies:
		c.t += dt
		if c.t < 1.2 or c.t > STAY:
			moving = true
		if c.t < 1.0:
			c.at = arena.slide(c.at, c.vel * dt, 3.0)
			c.vel = c.vel.move_toward(Vector2.ZERO, 190.0 * dt)
		if not c.pool and c.t > c.wait + 0.45:
			c.pool = true
			if not c.burnt:
				game.decals.add(c.at + Vector2(c.side * 16.0, -1))
	bodies = bodies.filter(func(c: Corpse) -> bool: return c.t < STAY + FADE)
	if moving or not _still:
		queue_redraw()
		_air.queue_redraw()
	_still = not moving

## Thuyền trôi thì xác trên thuyền trôi theo.
func drift(dx: float) -> void:
	for b: Bit in bits:
		if arena.gen_dist(b.at) < 1.0:
			b.at.x += dx
	for c: Corpse in bodies:
		if arena.gen_dist(c.at) < 1.0:
			c.at.x += dx
	_still = false

static func _fade(t: float) -> float:
	return clampf((STAY + FADE - t) / FADE, 0.0, 1.0)

func _show(on: CanvasItem, b: Bit) -> void:
	var c := b.tint
	c.a = _fade(b.t)
	on.draw_set_transform(b.at - Vector2(0, b.h), b.rot, Vector2(-1 if b.flip else 1, 1))
	on.draw_texture_rect_region(Art.tex(b.tex), Rect2(-b.mid, b.from.size), b.from, c)

func _lay(on: CanvasItem, c: Corpse) -> void:
	var k := clampf((c.t - c.wait) / 0.42, 0.0, 1.0)
	var rot := c.side * PI * (0.94 if c.quad else 0.5) * k * k
	var tint := Color(0.2, 0.17, 0.16) if c.burnt else Color(0.86, 0.8, 0.8)
	if c.burnt:
		tint = Color(1.2, 0.7, 0.4).lerp(tint, clampf(c.t * 2.2, 0, 1))
	tint.a = _fade(c.t)
	on.draw_set_transform(c.at - (Vector2(0, 24.0 * k) if c.quad else Vector2(c.side * 14.0 * k, -4.0 * k)), rot, Vector2(-1 if c.flip else 1, 1.0 - 0.08 * k))
	var t := Art.tex("gibs2" if c.swamp else "gibs")
	for i: int in [LEG_B, LEG_A, BODY, ARM, HEAD]:
		if c.on[i]:
			on.draw_texture_rect_region(t, Rect2(Vector2(-CELL.x * 0.5, -FOOT), CELL), Rect2(Vector2(i, c.row) * CELL, CELL), tint)

func _draw() -> void:
	for c: Corpse in bodies:
		if c.t >= c.wait + 0.42:
			_lay(self, c)
	for b: Bit in bits:
		if b.h <= 0.0:
			_show(self, b)
	draw_set_transform(Vector2.ZERO)

class Air extends Node2D:
	var gore: Gore
	func _draw() -> void:
		for c: Corpse in gore.bodies:
			if c.t < c.wait + 0.42:
				gore._lay(self, c)
		for b: Bit in gore.bits:
			if b.h > 0.0:
				gore._show(self, b)
		draw_set_transform(Vector2.ZERO)
