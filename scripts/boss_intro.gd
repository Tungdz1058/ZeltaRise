class_name BossIntro
extends Node2D
## Cảnh cắt lúc Boss xuất hiện, dựng ngay trong sân đấu. Host báo đang ở đoạn nào, còn hình thì mỗi máy tự chạy.
## Mọi thứ suy ra từ số đoạn và thời gian trong đoạn, nên bấm Enter nhảy đoạn hay vào lại giữa chừng đều đúng hình.
const HITS := [0.15, 1.0, 1.85, 2.6, 3.3]   # tiếng chân ở đoạn 4, mỗi tiếng tắt một bóng đèn
const DOOR := Vector2(520, 80)
const NIGHT := Color(0.15, 0.15, 0.23)
var game: Game
var _n := 0                # số đoạn, theo mã BS-xx
var _t := 0.0
var _long := 1.0           # đoạn này dài bao nhiêu
var _short := false        # gặp lại Boss: bản ngắn
var _done := {}            # hiệu ứng nào đã nổ
var _boss := BruteView.new()
var _own := PointLight2D.new()     # bóng đèn cuối cùng, trên đầu cả đội
var _fire := PointLight2D.new()
var _alarm := PointLight2D.new()   # đèn đỏ ở thang máy
var _herd: Array = []      # zombie chạy trốn: [hình, chỗ đầu, hướng, nhanh]
var _prey := Sprite2D.new()
var _plate := Polygon2D.new()
var _layer := CanvasLayer.new()
var _flash := ColorRect.new()
var _team := Vector2.ZERO
var _lit: Array = []       # đèn của sân, xa đội trước
var _end := -1.0

func _ready() -> void:
	z_index = 7
	_team = game.arena.lift.get_center() + Vector2(0, -38)
	var tex: Texture2D = load("res://assets/img/light.png")
	for l: PointLight2D in [_own, _fire, _alarm]:
		l.texture = tex
		l.energy = 0.0
		add_child(l)
	_own.position = _team + Vector2(0, -6)
	_own.texture_scale = 2.0
	_own.color = Color("ffd9a0")
	_fire.position = DOOR + Vector2(0, 14)
	_fire.color = Color("ff7a30")
	_alarm.position = game.arena.lift.get_center()
	_alarm.color = Color("ff2a2a")
	_alarm.texture_scale = 2.2
	_lit = game.lights.duplicate()
	_lit.sort_custom(func(a: Array, b: Array) -> bool: return a[0].position.y < b[0].position.y)
	_boss.visible = false
	game.world.add_child(_boss)
	for i in 16:
		var z := _zed(i % 3)
		var x := (i % 8 - 3.5) * 26.0 + randf_range(-9, 9)
		_herd.append([z, Vector2(520 + x, 330 - i / 8 * 46 + randf_range(-20, 20)), Vector2(x * 0.0065, 1.0).normalized(), randf_range(105, 135)])
	add_child(_plate)
	_plate.polygon = PackedVector2Array([Vector2(-15, -20), Vector2(15, -17), Vector2(13, 18), Vector2(-11, 21)])
	_plate.color = Color("aab4c0")
	var rib := Line2D.new()
	rib.points = PackedVector2Array([Vector2(-11, -9), Vector2(11, -7), Vector2(10, 8), Vector2(-9, 10)])
	rib.width = 3.0
	rib.default_color = Color("ff9a4a")
	_plate.add_child(rib)
	_plate.visible = false
	_prey = _zed(1)
	_layer.layer = 2
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_flash)
	add_child(_layer)
	Actor.plain = true
	game.crane.visible = false
	Sfx.mood("")

func _zed(row: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/img/zombies.png")
	s.hframes = 6
	s.vframes = 10
	s.offset = Vector2(0, -12)
	s.frame_coords = Vector2i(0, row)
	s.visible = false
	game.world.add_child(s)
	return s

func _exit_tree() -> void:
	Actor.plain = false
	for x: Array in _herd:
		x[0].queue_free()
	_prey.queue_free()
	_boss.queue_free()

## Sang đoạn mới. Câu CV-05 của bản ngắn dùng chung hình với đoạn 19.
func go(id: String, time: float, late := 0.0) -> void:
	_short = _short or id == "CV-05" or _n == 0 and id == "BS-10"
	_n = 19 if id == "CV-05" else int(id.right(2))
	_t = late
	_long = maxf(0.1, time)
	if _n == 20:
		finish()
	Dev.say("intro %s" % id)

## Hết cảnh: trả sân đấu về như cũ trong một giây.
func finish() -> void:
	if over():
		return
	_n = 20
	_t = 0.0
	Actor.plain = false
	game.crane.visible = true
	_long = 0.8
	_end = 0.0
	_flash.color.a = 0.0

func over() -> bool:
	return _end >= 0.0

## Thanh máu và các chỉ số hiện dần khi trao lại quyền điều khiển.
func shown() -> float:
	return clampf(_end, 0.0, 1.0)

func _at(t: float, key: String) -> bool:  # đúng một lần, khi qua mốc t của đoạn này
	var k := "%d%s" % [_n, key]
	if _t < t or _done.has(k):
		return false
	_done[k] = true
	return _t < t + 0.5

func _process(dt: float) -> void:
	_t += dt
	if _end >= 0.0:
		_end += dt
		if _end >= 1.0:
			_restore()
			queue_free()
			return
	if game.boss:
		game.boss.visible = _n >= 20
	_lights()
	_door()
	_crowd()
	_warden()
	_white(dt)
	queue_redraw()

func _restore() -> void:
	for l: Array in game.lights:
		l[0].energy = l[1]
	game.furnace.open = true
	game.crane.visible = true
	game.dim(1.0)
	if game.boss:
		game.boss.visible = true

func _lights() -> void:
	var out := 0
	if _short or _n > 4:
		out = _lit.size()
	elif _n == 4:
		for h: float in HITS:
			if _t >= h:
				out += 1
		if out > 0 and _at(HITS[out - 1], "hit%d" % out):
			Sfx.play("slam", Vector2.INF, -2.0 + out, 0.03)
			game.shake = 2.0 + out * 1.3
	var back := clampf(_end, 0.0, 1.0) if _end >= 0.0 else 0.0
	for i in _lit.size():
		_lit[i][0].energy = (_lit[i][1] * (0.7 if _n < 4 else 1.7) * (1.0 if randf() > 0.03 else 0.6) if i >= out else 0.0) if back == 0.0 else _lit[i][1] * back
	if _n == 8 and _at(0.35, "last"):
		Sfx.play("break", Vector2.INF, -4.0)
	if _n == 8 and _at(0.9, "breath"):
		Sfx.play("breath", Vector2.INF, 2.0, 0.0)
	var own := 0.0 if _short or _n > 8 or _n == 8 and _t > 0.35 else 1.0
	_own.energy = own * (1.0 if randf() > 0.05 else 0.5) * (0.9 if _n < 7 else 0.65)
	var lit := 1.0 if _n > 10 or _n == 10 and _t > 0.12 else 0.0
	_fire.energy = lit * (0.95 + 0.12 * sin(_t * 13.0) + 0.07 * sin(_t * 31.0)) if _end < 0.0 else lerpf(0.95, 0.0, back)
	_fire.texture_scale = 5.0
	_fire.color = Color("ff8a48")
	if lit == 0.0 and _n < 8 and not _short:  # vệt đỏ hắt ra từ khe cửa lò
		_fire.color = Color("ff2a18")
		_fire.texture_scale = 1.7
		_fire.energy = 0.9 + 0.35 * sin(_t * 2.6)
	_alarm.energy = (0.9 + 0.5 * sin(_t * 9.0)) * (1.0 - back) if _n in [18, 19, 20] and (_n > 18 or _t > 0.2) else 0.0
	# Đèn đã tắt hết và lửa chưa cháy: chỉ còn thấy bóng người
	var dark := NIGHT
	if _n in [8, 9] and own == 0.0:
		dark = Color(0.045, 0.045, 0.075)
	elif lit > 0.0:
		dark = Color(0.27, 0.2, 0.24)
	game.dim(back, dark)

func _door() -> void:
	game.furnace.open = _n > 10 or _n == 10 and _t > 0.12
	game.furnace.pulse = 1.0 if _n in [1, 2, 3, 4] else 0.55
	if _n != 10:
		_plate.visible = _n == 11 or _n == 12
		return
	if _at(0.12, "boom"):
		Sfx.play("boom", Vector2.INF, 6.0, 0.02)
		Sfx.play("break", Vector2.INF, 2.0)
		game.shake = 11.0
		game.fx.boom(DOOR + Vector2(0, 10))
		for i in 3:
			game.fx.burst(DOOR + Vector2(i * 20 - 20, 12), PI / 2, 18, Color("ffb04a"), 260.0)
	# Cánh thép bay qua đầu cả đội rồi cắm vào vách
	var k := clampf((_t - 0.12) / 0.62, 0.0, 1.0)
	_plate.visible = _t > 0.12
	_plate.position = DOOR.lerp(_team + Vector2(84, 78), k) - Vector2(0, sin(k * PI) * 60.0)
	_plate.scale = Vector2.ONE * (1.0 + sin(k * PI) * 1.9)
	_plate.rotation = k * 11.3
	if _at(0.74, "stick"):
		Sfx.play("clang", Vector2.INF, 5.0, 0.02)
		game.shake = maxf(game.shake, 5.0)

func _crowd() -> void:
	var run := _n in [6, 7] and not _short
	var past := _t + (3.0 if _n == 7 else 0.0)
	for x: Array in _herd:
		var s: Sprite2D = x[0]
		var p: Vector2 = x[1] + x[2] * x[3] * past
		var off := p - _team
		if absf(off.x) < 60.0 and off.y > -70.0:  # tách đôi, né cả đội chứ không lao vào
			p.x += signf(off.x + 0.01) * clampf((off.y + 70.0) * 0.9, 0.0, 74.0 - absf(off.x))
		s.visible = run and p.y < 690.0
		s.position = p
		s.frame_coords.x = int((past + x[3]) * 11.0) % 4
	if _n == 6 and _at(0.1, "run"):
		for i in 3:
			Sfx.play("groan%d" % i, Vector2.INF, 1.0, 0.3)
		Sfx.play("rush", Vector2.INF, 0.0)

func _warden() -> void:
	var home := game.arena.boss_at
	_boss.visible = (_n >= 11 or _short and _n == 10 and _t > 0.5) and _n < 20
	_boss.position = home
	_boss.state = Brute.WALK
	_boss.left = false
	_boss.still = _n >= 13
	_prey.visible = false
	match _n:
		10:
			_boss.position = Vector2(home.x, lerpf(home.y - 44, home.y, clampf((_t - 0.5) / 1.5, 0, 1)))
		11:
			_boss.position = Vector2(home.x, home.y - 44 + 26.0 * clampf(_t / _long, 0, 1))
		12:
			_boss.position = Vector2(home.x, home.y - 18 + 18.0 * clampf(_t / 3.0, 0, 1))
		13:
			_grab(home)
		14:
			_boss.left = _t < 1.0
		15:
			_boss.state = Brute.ROAR
	if _n in [11, 12] and fmod(_t, 1.1) < 0.02 and _boss.position.y < home.y - 0.5:
		game.shake = maxf(game.shake, 3.0)
		Sfx.play("slam", Vector2.INF, -4.0)

## Con zombie cuối cùng chạy không kịp.
func _grab(home: Vector2) -> void:
	var hand := home + Vector2(-30, -58)
	_boss.left = true
	_boss.state = Brute.WALK if _t < 0.8 else Brute.SLAM if _t < 2.0 else Brute.WALK
	_prey.visible = _t < 1.9
	_prey.frame_coords.x = int(_t * 11.0) % 4
	_prey.modulate = Color.WHITE
	if _t < 0.8:
		_prey.position = home + Vector2(-92 + 62 * _t / 0.8, 12)
		_prey.z_index = 0
	else:
		_prey.position = (home + Vector2(-30, 12)).lerp(hand + Vector2(0, 14), clampf((_t - 0.8) / 0.3, 0, 1)) + Vector2(randf_range(-1, 1), 0) * (1.0 if _t > 1.1 else 0.0)
		_prey.z_index = 1
		_prey.modulate = Color.WHITE.lerp(Color(0.16, 0.13, 0.13), clampf((_t - 1.2) / 0.6, 0, 1))
	if _at(0.8, "grab"):
		Sfx.play("hurt", Vector2.INF, 2.0, 0.0)
		game.shake = 3.0
	if _at(1.9, "ash"):
		Sfx.play("kill", Vector2.INF, 5.0)
		for i in 4:
			game.fx.burst(hand + Vector2(i * 6 - 9, 4), PI / 2, 14, Color("4a4448") if i % 2 else Color("8a4a30"), 60.0 + i * 20)

func _white(dt: float) -> void:
	if _n == 15 and _at(0.05, "roar"):
		Sfx.play("roar", Vector2.INF, 8.0, 0.0)
		Sfx.play("rage", Vector2.INF, 4.0, 0.0)
		_flash.color.a = 0.95
	if _n == 15:
		game.shake = maxf(game.shake, 13.0 * (1.0 - _t / _long))
	_flash.color.a = maxf(0.0, _flash.color.a - dt * 1.5)
	if _n >= 16:
		Sfx.mood("battle")
	if _n == 18 and _at(0.25, "shut"):
		Sfx.play("clang", Vector2.INF, 6.0, 0.0)
		Sfx.play("lift", Vector2.INF, 2.0, 0.0)
		game.shake = 6.0

## Máy quay: [chỗ nhìn, độ phóng]. Có khung chữ ở dưới thì nhìn thấp xuống cho người nằm ở phần trên.
func shot() -> Array:
	var home := game.arena.boss_at
	var k := clampf(_t / _long, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	match _n:
		1:
			return [DOOR + Vector2(0, 40 + 70 * e), 3.0 - 0.8 * e]
		2, 3:
			return [_team + Vector2(0, 30), 2.4]
		4:
			return [Vector2(520, 300 + 120 * e), 1.45 + 0.25 * e]
		5, 7:
			return [_team + Vector2(0, 26), 3.0]
		6:
			return [_team + Vector2(0, -40), 2.0]
		8, 9:
			return [_team + Vector2(0, 26), 3.0 + 0.3 * e]
		10:
			return [_team + Vector2(0, 6), 2.4] if _t < 1.0 and not _short else [DOOR + Vector2(0, 52), 3.0]
		11:
			return [DOOR + Vector2(0, 68), 3.0 + 0.3 * e]
		12:
			return [home + Vector2(0, -6), 3.8 + 0.5 * e]
		13:
			return [home + Vector2(-20, -26), 3.6]
		14:
			return [home + Vector2(0, -49), 3.6 + 5.4 * e]
		15, 16:
			return [home + Vector2(0, -12 if _n == 15 else 4), 3.2]
		17:
			return [_team + Vector2(0, 26), 3.2]
		18, 19:
			return [_team + Vector2(0, 40), 2.6]
	return []

## Hai cánh cửa thang máy khép lại sau lưng cả đội.
func _draw() -> void:
	if _n >= 18:
		game.furnace.shut = clampf(_t / 0.25, 0, 1) if _n == 18 else 1.0
	elif not over():
		game.furnace.shut = 0.0
