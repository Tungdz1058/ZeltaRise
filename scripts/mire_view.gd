class_name MireView
extends Node2D
## Phần nhìn, điều khiển và thông tin của trận The Mireborn trên từng máy. Host quyết định mọi chuyện, xem Mire.
const K := 1.15                       # thân Boss phóng bao nhiêu
const NAME := "The Mireborn"
const SLIME := Color("5fc48a")
const GOLD := Color("ffcf5a")
const STEEL := Color("7be0ff")
const VENOM := Color("b45cff")
const PARTS := ["Nòng phụ", "Ống dẫn", "Kim áp suất"]
var game: Game
# Đọc từ host, xem Mire.pack()
var part := 0
var sub := 0
var act := 0
var hp := 1.0
var rage := 0
var fury := false
var takes := 25
var at := Mire.SPOTS[0]
var act_t := 0.0
var show_t := 0.0
var rev := 0
var raged := 0
var puller := -1
var hands := [[0, 0.0, Vector2.ZERO], [0, 0.0, Vector2.ZERO]]
var coils := [0.0, 0.0]
var dive := 0.0
var steps := [0, 0, 0]
var gate := false
var cans := 0
var sink := 0.0
var mounts := [0.0, 0.0, 0.0, 0.0]
var ammo := 0
var hits := 0
var lap := 1
var rider := -1
var fix_kind := Mini.PIPES
var gang := -PI / 2
var reload := 0.0
var jam := 0.0
var hunt := 0.0
var wash := 0
var wash_x := 0.0
var turtles: Array = []       # [vị trí, trạng thái, còn nổi bao nhiêu]
var wall := 2
var swipe := 0
var halted := false
var swipe_at := Vector2.ZERO
var shaft := Arena.RUBBLE
var team := 0
var drain := 0.0
var rewind := 0.0
var safe := Vector2.ZERO
var safe_next := Vector2.ZERO
var last_t := 0.0
# Riêng để vẽ
var _t := 0.0
var _up := 0.0                # thân đã nhô lên bao nhiêu
var _flash := 0.0
var _bubbles: Array = []      # chỗ sủi bọt: [vị trí, thật hay giả, còn bao lâu]
var _tele: Array = []         # vệt báo quét tay: [y, hướng, tổng, đã qua]
var _dir := 1
var _shots: Array = []        # đạn pháo: [từ, tới, tổng, đã qua]
var _turt := {}
var _wet := 0.0
var _trig := 0.0
var _angle := -PI / 2
var _sinks := [[0.0, Vector2.ZERO], [0.0, Vector2.ZERO]]   # tay đang rút xuống
var _show := 0.0              # đã quay lia chuyển giai đoạn bao lâu
var _burst := -1.0
var _pops := 0
var _face := 0.0
var _gone := false
var _dead := false
var _body := Sprite2D.new()
var _glow := Sprite2D.new()
var _hand: Array[Sprite2D] = []
var _big: Sprite2D            # bàn tay quét ngang
var _coil: Array[Sprite2D] = []
var _relic: Array[Sprite2D] = []
var _mount: Array[Sprite2D] = []
var _cannon: Sprite2D
var _barrel: Sprite2D
var _shell: Array[Sprite2D] = []
var _rubble: Sprite2D
var _shaft: Sprite2D
var _drain: Sprite2D
var _under := Under.new()
var _over := Over.new()
var _light := PointLight2D.new()

## Chỉ còn mình đứng được: việc hai người thì làm một mình.
func alone() -> bool:
	return game.actors.values().filter(func(a: Actor) -> bool: return a.on and a.state == Sim.NORMAL).size() <= 1

## Đội từ 3 người thì hai đồng hồ và trụ xoay cần hai người cùng làm.
func pair() -> bool:
	return game.online() > 2 and not alone()

func _ready() -> void:
	var ar := game.arena
	_body.region_enabled = true
	_body.centered = false
	_body.texture = Art.tex("mireborn")
	game.world.add_child(_body)
	_glow.region_enabled = true
	_glow.centered = false
	_glow.material = Art.bright()
	_body.add_child(_glow)
	for i in 2:
		_hand.append(_pic("mirehand", 1, Vector2.ZERO, Vector2(0, -26)))
		_hand[i].flip_h = i == 1
		_hand[i].scale = Vector2(1.35, 1.35)
	_big = _pic("mirehand", 1, Vector2.ZERO, Vector2(0, 0))
	_big.scale = Vector2(1.6, 1.6)
	for v in ar.wrecks:
		_pic("wreck", 2, v, Vector2(0, -22)).frame = 0 if v.x < 500 else 1
	for r in ar.wires:
		for i in int(r.size.y / 12.0):
			_pic("barbed", 2, Vector2(r.get_center().x, r.position.y + 8 + i * 12.0), Vector2(0, -9)).frame = i % 2
	for v in ar.spots_of(Arena.COIL):
		_coil.append(_pic("coil", 2, v + Vector2(0, 6), Vector2(0, -36)))
	for v in ar.spots_of(Arena.RELIC):
		_relic.append(_pic("relic", 4, v + Vector2(0, 7), Vector2(0, -25)))
	for v in ar.spots_of(Arena.MOUNT):
		_mount.append(_pic("relic", 4, v + Vector2(0, 7), Vector2(0, -25)))
		_mount[-1].scale = Vector2(0.8, 0.8)
	_cannon = _pic("cannon", 3, Arena.ISLE + Vector2(0, 11), Vector2(0, -22))
	_barrel = _pic("cannon_gun", 2, Arena.ISLE + Vector2(0, 11.2), Vector2.ZERO)
	_barrel.centered = false
	_barrel.offset = Vector2(-17, -16)
	for i in 5:
		_shell.append(_pic("turtle", 4, Vector2.ZERO, Vector2(0, -10)))
	_rubble = _pic("rubble", 3, Arena.RUBBLE, Vector2(0, -30))
	_shaft = _pic("shaft", 1, Arena.RUBBLE, Vector2(0, -9))
	_drain = _pic("drain", 3, ar.spots_of(Arena.DRAIN)[0] + Vector2(0, 7), Vector2(0, -30))
	for x: Array in [[_under, -5], [_over, 6]]:
		x[0].o = self
		x[0].z_index = x[1]
		add_child(x[0])
	_light.texture = load("res://assets/img/light.png")
	_light.color = Color("c4ffd8")
	_light.texture_scale = 3.4
	add_child(_light)
	var b: Variant = game.boot.rush_job.get("mire")
	if b is PackedByteArray:
		read(b)

func _pic(file: String, frames: int, p: Vector2, off: Vector2) -> Sprite2D:
	var s := Art.pic(file, frames, 1, off)
	s.position = p
	game.world.add_child(s)
	return s

func read(bytes: PackedByteArray) -> void:
	var b := StreamPeerBuffer.new()
	b.data_array = bytes
	var spot := func() -> Vector2:
		var x := b.get_u16()
		return Vector2(x, b.get_u16()) / 8.0
	var h := b.get_u8()
	part = h & 3
	sub = h >> 2 & 7
	act = h >> 5
	hp = b.get_u16() / 65535.0
	var r := b.get_u8()
	rage = r & 127
	fury = r & 128 != 0
	takes = b.get_u8()
	at = spot.call()
	act_t = b.get_u8() / 10.0
	show_t = b.get_u8() / 10.0
	r = b.get_u8()
	rev = r & 3
	raged = r >> 2 & 3
	puller = (r >> 4) - 1
	for i in 2:
		r = b.get_u8()
		var to: Vector2 = spot.call()
		if r & 3 == 0 and hands[i][0] == 2:
			_sinks[i] = [0.5, hands[i][2]]
		hands[i] = [r & 3, (r >> 2) / 10.0, to]
	match part:
		Mire.ROAD:
			for i in 2:
				coils[i] = b.get_u8() / 10.0
			dive = b.get_u8() / 10.0
			r = b.get_u8()
			steps = [r & 3, r >> 2 & 3, r >> 4 & 3]
			gate = r & 64 != 0
			cans = b.get_u8()
			sink = b.get_u8() / 10.0
		Mire.GUN:
			for i in 4:
				mounts[i] = b.get_u8() / 255.0
			r = b.get_u8()
			ammo = r & 15
			hits = r >> 4 & 3
			lap = (r >> 6) + 1
			r = b.get_u8()
			rider = (r & 15) - 1
			fix_kind = r >> 4
			gang = b.get_u8() / 256.0 * TAU
			reload = b.get_u8() / 100.0
			jam = b.get_u8() / 10.0
			hunt = b.get_u8() / 10.0
			wash = b.get_u8()
			wash_x = b.get_u16() / 8.0
			turtles = []
			for i in b.get_u8():
				var p: Vector2 = spot.call()
				var st := b.get_u8()
				turtles.append([p, st, b.get_u8() / 255.0])
		Mire.DRY_UP:
			r = b.get_u8()
			wall = r & 15
			swipe = r >> 4 & 3
			halted = r & 128 != 0
			swipe_at = spot.call()
			shaft = spot.call()
			team = b.get_u8()
			drain = b.get_u8() / 255.0
			rewind = b.get_u8() / 255.0
		Mire.BED:
			safe = spot.call()
			safe_next = spot.call()
			last_t = b.get_u8() / 10.0
	_ground()

## Mặt đất trên máy này đổi theo host.
func _ground() -> void:
	var ar := game.arena
	if ar.lake([Arena.ROAD, Arena.ISLAND, Arena.BANKS, Arena.BED][part]) and game.swamp:
		game.swamp.remire()
	ar.hatch(0, not (part == Mire.ROAD and gate))
	if not _gone and (part == Mire.BED or part == Mire.DRY_UP and sub >= Mire.CARRY):
		_gone = true
		ar.open_rubble()
	ar.whirl = 58.0 if part == Mire.GUN and fury else 0.0
	ar.floats = []
	if part == Mire.GUN:
		for t: Array in turtles:
			if t[1] == Mire.FLIP:
				ar.floats.append([t[0], Tuning.MB_SHELL_R])
	else:
		rider = -1
		wash = 0
		turtles = []

## Mực nước để tô: 1 là đầy, 0 là cạn.
func water() -> float:
	return 0.0 if part == Mire.BED else lerpf(0.3, 1.0, drain) if part == Mire.DRY_UP and sub == Mire.RUN else 0.93 if part == Mire.DRY_UP else 1.0

func mounted() -> bool:
	return rider == Net.my_slot and part == Mire.GUN

func pull_trigger() -> void:
	if _trig > 0.0:
		return
	_trig = 0.25
	if reload <= 0.0 and ammo > 0 and jam <= 0.0:
		Net.act(["fire"])
	else:
		Sfx.play("empty")

## Có chỗ nào trên người Boss bắn được lúc này không. INF là không.
func prey() -> Vector2:
	var best := Vector2.INF
	for h: Array in hands:
		if h[0] == 2 and h[1] > 0.3 and h[2].distance_to(game.pos) < best.distance_to(game.pos):
			best = h[2] - Vector2(0, 18)
	if swipe == 3:
		best = swipe_at - Vector2(0, 8)
	if _up > 0.5 and takes >= 25 and (takes > 60 or best == Vector2.INF):
		best = at - Vector2(0, 46)
	return best

func showing() -> bool:
	return show_t > 0.0 or _burst >= 0.0

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	_t += dt
	_trig -= dt
	_flash = maxf(0.0, _flash - dt * 7.0)
	_wet = maxf(0.0, _wet - dt)
	_show = _show + dt if show_t > 0.0 else 0.0
	_angle = lerp_angle(_angle, gang, minf(1.0, dt * 14.0))
	for x: Array in _bubbles:
		x[2] -= dt
	_bubbles = _bubbles.filter(func(x: Array) -> bool: return x[2] > 0.0)
	for x: Array in _tele + _shots:
		x[3] += dt
	_tele = _tele.filter(func(x: Array) -> bool: return x[3] < x[2])
	_shots = _shots.filter(func(x: Array) -> bool: return x[3] < x[2])
	for s: Array in _sinks:
		s[0] = maxf(0.0, s[0] - dt)
	for k: int in _turt.keys():
		_turt[k] -= dt
		if _turt[k] <= 0.0:
			_turt.erase(k)
	for a: Actor in game.actors.values():
		a.keep = true
	_shape(dt)
	_props()
	if _burst >= 0.0:
		_blow_up(dt)
	_under.queue_redraw()
	_over.queue_redraw()

func _shape(dt: float) -> void:
	var intro: bool = is_instance_valid(game.intro) and not game.intro.over()
	var goal := 0.0
	if part > Mire.ROAD and game.phase == Sim.PLAY:
		goal = [0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.72][act]
		if part == Mire.BED:
			goal = 0.8 if sub == Mire.DYING else 1.0
	_up = move_toward(_up, goal, dt * (3.4 if goal > _up else 2.2))
	if intro or _dead:
		_up = 1.0 if intro and part == Mire.GUN else 0.0
	_body.visible = _up > 0.02 and not intro and not _dead
	var bare := takes > 90 and part > Mire.ROAD
	var h := 152.0 * _up
	var open := act != Mire.STUN or sub == Mire.STORM and part == Mire.BED
	var name := "mireborn_bare" if bare else "mireborn"
	_body.texture = Art.tex(name)
	var row := 0 if bare or not open else 152
	_body.region_rect = Rect2(int(_t / 0.26) % 4 * 240, row, 240, maxf(1.0, h))
	if DisplayServer.get_name() != "headless":
		_glow.texture = Art.tex(name + "_e")
		_glow.region_rect = _body.region_rect
	var shaky := act == Mire.STUN or fury or act == Mire.ARMS
	var drift := Vector2(sin(_t * 1.4) * 2.0, 0) + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 1.4 if shaky else Vector2.ZERO)
	var pos := at + drift + Vector2(0, 6)
	_body.position = pos if _body.position.distance_to(pos) > 60.0 else _body.position.lerp(pos, minf(1.0, dt * 12.0))
	_body.offset = Vector2(-120, -h)
	_glow.offset = _body.offset
	_body.scale = Vector2(K, K * (1.0 + 0.02 * sin(_t * (6.0 if act == Mire.TIRED else 2.0))))
	_body.self_modulate = Color(1, 1, 1).lerp(Color(2.4, 2.2, 2.0), _flash) if bare else Color(1, 1, 1).lerp(Color(1.5, 1.7, 1.5), _flash)
	if fury:
		_body.self_modulate = _body.self_modulate.lerp(Color(1.7, 0.6, 0.5), 0.35 + 0.25 * sin(_t * 14.0))
	_light.position = _body.position - Vector2(0, 60)
	_light.energy = 0.55 * _up if _body.visible else 0.0
	for i in 2:
		var s := _hand[i]
		var x: Array = hands[i]
		var fall := 0.0
		s.visible = not intro and not _dead
		s.rotation = 0.0
		s.self_modulate = (Color.WHITE if bare else Color(0.72, 0.92, 0.78)).lerp(Color(1.5, 1.7, 1.5), _flash * 0.6)
		if x[0] == 1 and x[1] <= 0.42:
			fall = clampf(x[1] / 0.3, 0.0, 1.0) * 130.0
			s.position = x[2] + Vector2(0, 5)
			s.offset = Vector2(0, -26 - fall / 1.35)
		elif x[0] == 2:
			s.position = x[2] + Vector2(randf_range(-0.7, 0.7), 5)
			s.offset = Vector2(0, -26)
		elif _sinks[i][0] > 0.0:
			s.position = _sinks[i][1] + Vector2(0, 5)
			s.offset = Vector2(0, -26 - (0.5 - _sinks[i][0]) * 220.0)
			s.self_modulate.a = _sinks[i][0] * 2.0
		elif act == Mire.ARMS and part != Mire.ROAD and wash == 0:   # giơ hai tay lên trời
			s.position = at + Vector2(-116 + i * 232, 8)
			s.offset = Vector2(0, 86 + sin(_t * 9.0 + i) * 3.0)
			s.rotation = PI
		else:
			s.visible = false
	_big.visible = false
	if part == Mire.DRY_UP and swipe >= 2:
		_big.visible = true
		_big.position = swipe_at + Vector2(0, 14)
		_big.rotation = -PI / 2 * _dir
		_big.offset = Vector2(0, -6)
	elif wash > 0:
		_big.visible = true
		_big.position = Vector2(wash_x, 560)
		_big.rotation = 0.0
		_big.offset = Vector2(0, -20)

func _props() -> void:
	for i in 2:
		_coil[i].frame = 1 if coils[i] <= 0.0 and part == Mire.ROAD else 0
	for i in 3:
		_relic[i].frame = 3 if steps[i] >= Tuning.MB_STEPS or part > Mire.ROAD else i
	for i in 4:
		var k: int = [0, 1, 2, 2][i]
		var full: float = mounts[i] if part == Mire.GUN else 1.0
		_mount[i].frame = k if full >= 1.0 else 3
		_mount[i].visible = part < Mire.DRY_UP
	var ready := part == Mire.GUN and sub in [Mire.FIRE, Mire.ASHORE, Mire.SHELLS, Mire.SWEEP]
	_cannon.frame = 2 if part > Mire.GUN or part == Mire.GUN and sub == Mire.BROKEN else 1 if ready else 0
	_barrel.visible = part < Mire.DRY_UP and (part == Mire.ROAD or mounts[0] >= 1.0 or true)
	_barrel.position = Mire.PIVOT + Vector2(0, 42)
	_barrel.offset = Vector2(-17, -16)
	_barrel.rotation = _angle if part == Mire.GUN and ready else 0.35
	_barrel.position = Arena.ISLE + Vector2(0, 11.2)
	var lift := Vector2(0, -41).rotated(-_barrel.rotation)   # trục xoay nằm trên nóc bệ, nhưng xếp lớp theo chân bệ
	_barrel.offset += lift
	_barrel.flip_v = absf(angle_difference(_barrel.rotation, 0.0)) > PI / 2
	_barrel.frame = 1 if reload > 0.7 else 0
	for i in 5:
		var s := _shell[i]
		if part == Mire.BED:   # mai rùa bỏ lại trong lòng hồ, nấp sau được
			s.visible = i < 4
			if i < 4:
				s.position = Mire.COVERS[i] + Vector2(0, 10)
				s.frame = 3
				s.flip_h = i % 2 == 0
			continue
		s.visible = i < turtles.size() and turtles[i][1] != Mire.GONE
		if not s.visible:
			continue
		var t: Array = turtles[i]
		s.position = t[0] + Vector2(0, 10 + sin(_t * 2.2 + i) * 1.6)
		s.frame = 3 if t[1] == Mire.FLIP else 2 if _turt.has(i) else int(_t * 3.0) % 2
		s.flip_h = t[1] != Mire.FLIP and game.pos.x < t[0].x
		s.modulate = Color(1, 1, 1, 1.0 if t[2] > 0.25 or fmod(_t, 0.3) < 0.15 else 0.45)
		s.offset.y = -10 + (1.0 - t[2]) * 7.0 if t[1] == Mire.FLIP else -10.0
	_rubble.frame = 2 if _gone else 1 if part == Mire.DRY_UP and wall < Tuning.MB_WALL[clampi(game.online() - 1, 0, 3)] else 0
	var held := part == Mire.DRY_UP and sub == Mire.CARRY
	_shaft.visible = held
	_shaft.position = shaft + Vector2(0, 4)
	_shaft.offset.y = -9.0 - (12.0 if team > 0 else 0.0)
	_drain.frame = 0 if part < Mire.DRY_UP or part == Mire.DRY_UP and sub < Mire.TURN else 1 if part == Mire.DRY_UP and (sub == Mire.TURN or halted) else 2

## Cảnh Boss vỡ tung, dựng trên từng máy.
func _blow_up(dt: float) -> void:
	_burst += dt
	if _burst < 2.1 and _burst > _pops * 0.22:
		_pops += 1
		var p := at + Vector2(randf_range(-60, 60), randf_range(-100, -8))
		game.fx.boom(p)
		game.fx.burst(p, -PI / 2, 26, Color("a01c1c"), 260.0)
		game.gore.chunks(p, 5, false)
		game.shake = maxf(game.shake, 5.0)
		_flash = 1.0
		Sfx.play("boom", p, -2.0, 0.25)
	if _burst >= 2.1 and not _dead:
		_dead = true
		for k in 7:
			game.fx.boom(at + Vector2(randf_range(-70, 70), randf_range(-100, 6)))
		game.gore.chunks(at - Vector2(0, 30), 60, true)
		game.fx.ring(at, 620.0, Color("9dffb8"), 1.4)
		game.fx.burst(at - Vector2(0, 50), -PI / 2, 120, Color("8e1a22"), 460.0)
		game.shake = 14.0
		Sfx.play("break", Vector2.INF, 6.0, 0.02)
		Sfx.play("boom", Vector2.INF, 5.0, 0.02)
		Sfx.play("sweep", Vector2.INF, 3.0)
	Engine.time_scale = Dev.num("speed", 1.0) * (0.35 if _burst < 0.5 else 1.0)

func _exit_tree() -> void:
	Engine.time_scale = Dev.num("speed", 1.0)

## Máy quay lúc chuyển giai đoạn và lúc Boss chết: [vị trí, độ phóng], rỗng là không can thiệp.
func shot() -> Array:
	if _burst >= 0.0:
		return [at + Vector2(0, -44), 2.6 if _burst < 2.1 else 1.8]
	if show_t <= 0.0:
		return []
	if part == Mire.DRY_UP:   # súng bị bóp nát, nước hạ, rồi lia sang bức tường
		return [Arena.ISLE + Vector2(0, -30), 1.9] if _show < 1.7 else [Arena.RUBBLE + Vector2(120, 40), 1.5] if _show < 3.2 else [Arena.ISLE, 1.4]
	return [at + Vector2(0, -20), 1.35 + 0.12 * _show]

## Độ phóng và chỗ nhìn thường ngày của trận này.
func frame() -> Array:
	if mounted():
		return [Arena.ISLE + Vector2.from_angle(_angle) * 70.0, 1.3]
	return [Vector2.INF, [2.0, 1.6, 1.6, 1.5][part]]

## Ở hồ lớn thì máy quay ngả về phía Boss, để luôn thấy nó đang làm gì.
func lean(to: Vector2) -> Vector2:
	if part == Mire.ROAD:
		return to
	return to.lerp(Arena.ISLE + Vector2(0, -50), 0.5 if part == Mire.GUN else 0.18) if part < Mire.BED else to.lerp(at - Vector2(0, 40), 0.35)

# ---------- Điều khiển ----------
func _near(kind: int) -> int:
	return game.near_spot(kind)

func locked() -> bool:
	var n := int(mounts[0] >= 1.0) + int(mounts[1] >= 1.0) + int(mounts[2] >= 1.0 and mounts[3] >= 1.0)
	return n >= 2 and rev != 2

func target() -> String:
	if game.phase != Sim.PLAY or showing():
		return ""
	var carry := game.mine().marks & Skills.M_CARRY != 0
	match part:
		Mire.ROAD:
			var i := _near(Arena.RELIC)
			return "relic" if i >= 0 and steps[i] < Tuning.MB_STEPS else ""
		Mire.GUN:
			if mounted():
				return "riding"
			if carry:
				return "putdown"
			if sub == Mire.BUILD:
				var i := _near(Arena.MOUNT)
				if i < 0 or mounts[i] >= 1.0:
					return ""
				return "locked" if locked() else ["mountweld", "mountpipe", "gauge", "gauge"][i]
			for s: Sprite2D in game.drops.values():
				if s.frame == 5 and s.position.distance_to(game.pos) < Tuning.USE_RANGE:
					return "part"
			if _near(Arena.CANNON) >= 0:
				return "gunfix" if sub == Mire.BROKEN else "ride" if sub == Mire.FIRE and rider < 0 else ""
		Mire.DRY_UP:
			if carry:
				return "putshaft"
			if sub == Mire.CARRY and team < 2 and shaft.distance_to(game.pos) < Tuning.USE_RANGE + 4.0:
				return "shaft"
			if _near(Arena.DRAIN) >= 0:
				return "wind" if sub == Mire.TURN else "rewind" if sub == Mire.RUN and halted else ""
	return ""

## Mở mini game hoặc bấm một lần. Trả về true nếu việc này của trận Boss.
func press(what: String) -> bool:
	match what:
		"relic":
			var i := _near(Arena.RELIC)
			game.puzzle = Mini.new(game, [Mini.CRANK, Mini.SEQ, Mini.WIRES][i], what, steps[i])
		"mountpipe":
			game.puzzle = Mini.new(game, Mini.PIPES, what)
		"gauge":
			game.puzzle = Mini.new(game, Mini.PRESS, what)
		"gunfix":
			game.puzzle = Mini.new(game, fix_kind, what, 2)
		"wind":
			game.puzzle = Mini.new(game, Mini.CRANK, what)
		"ride", "riding":
			game._tap_lock = 0.35
			Net.act(["ride"])
		"shaft", "putshaft":
			game._tap_lock = 0.35
			Net.act(["grab"])
		_:
			return false
	return true

func prompt(what: String) -> Array:
	var key := Settings.key_name("use")
	var use := game.hud._use_text()
	match what:
		"relic":
			var i := _near(Arena.RELIC)
			return ["Bấm %s để gỡ %s (%d/%d bước)" % [key, PARTS[i].to_lower(), steps[i], Tuning.MB_STEPS], 0.0, UI.HOT]
		"mountweld":
			return ["%s và đứng yên để hàn nòng phụ" % use, maxf(0.01, mounts[0]), UI.HOT]
		"mountpipe":
			return ["Bấm %s để xoay ống dẫn cho thông" % key, mounts[1], UI.HOT]
		"gauge":
			return ["Bấm %s để giữ kim áp suất" % key + (". Phải có hai người ở hai đồng hồ cùng lúc" if pair() else ". Một người làm là đủ" + (", người kia dụ Boss" if not alone() else "")), mounts[clampi(_near(Arena.MOUNT), 2, 3)], UI.HOT]
		"locked":
			return ["Kẻ Tái Sinh còn sống thì chưa lắp được món cuối" if rev == 1 else "Có thứ gì đó đang bơi tới...", 0.0, UI.RED]
		"part":
			return ["Bấm %s để vác bình nhiên liệu. Khi vác thì không bắn được" % key, 0.0, UI.TEXT]
		"putdown":
			return ["Mang tới sát khẩu pháo là tự nạp. Bấm %s để ném cho đồng đội" % key, 0.0, STEEL]
		"ride":
			return ["Bấm %s để lên bệ pháo" % key + ("" if ammo > 0 else ". Chưa có nhiên liệu"), 0.0, UI.HOT]
		"riding":
			return ["Chuột để xoay nòng, %s để bắn, %s để rời bệ" % [Settings.key_name("shoot"), key], 0.0, UI.TEXT]
		"gunfix":
			return ["Bấm %s để sửa khẩu pháo" % key, 0.0, UI.HOT]
		"shaft":
			return ["Bấm %s để %s trụ xoay" % [key, "kéo lê" if alone() else "khiêng"] + ("" if alone() else ". Cần hai người"), 0.0, UI.HOT]
		"putshaft":
			return ["Khiêng sang máy xả nước ở bờ phải. Bấm %s để bỏ xuống" % key if team > 1 or alone() else "Nặng quá! Gọi thêm một người khiêng đầu kia", 0.0, STEEL if team > 1 or alone() else UI.RED]
		"wind":
			return ["Bấm %s để quay trụ theo nhịp" % key + (". Hai người cùng quay thì mới nhanh" if pair() else ""), maxf(0.01, game.aux[1] / 255.0), UI.HOT]
		"rewind":
			return ["%s và đứng yên để gỡ kẹt van" % use, maxf(0.01, rewind), UI.HOT]
	return ["", 0.0, UI.TEXT]

## Người khiêng trụ xoay đi nhanh bao nhiêu.
func haul() -> float:
	return Tuning.MB_HAUL[clampi(game.online() - 1, 0, 3)] if alone() or team > 1 else Tuning.MB_DRAG

func announce() -> void:
	match part:
		Mire.ROAD:
			game.hud.banner("CON ĐƯỜNG CHÌM", "Lấy 3 phụ kiện trên ba bệ đá và 2 bình nhiên liệu trên đường")
		Mire.GUN:
			game.hud.banner("PHÁO LỬA", "Lắp ba phụ kiện vào bệ súng giữa đảo")
		Mire.DRY_UP:
			game.hud.banner("CẠN HỒ", "Rút hết nước thì nó không tự lành được nữa")
		Mire.BED:
			game.hud.banner("LÒNG HỒ CẠN", "Nó hết lớp nhầy rồi. Bắn hạ nó!")

# ---------- Thông tin trên màn hình ----------
func title() -> String:
	return "%s, giai đoạn %d/4" % [NAME, part + 1]

func line(h: Hud, s: Vector2) -> String:
	var x := s.x * 0.5
	var bar := Rect2(x - 240, 78, 480, 14)
	h._bar(bar, hp, UI.RED if takes > 90 else Color("7a4a3a"))
	var k := 1.0
	for i in 3:
		k -= Tuning.MB_SHARE[i]
		h._c.draw_rect(Rect2(bar.position.x + bar.size.x * k, 78, 2, 14), Color("0d1015"))
	if takes < 95:   # lớp nhầy: còn dày thì đạn ăn rất ít
		h._bar(Rect2(x - 240, 97, 480, 5), 1.0 - (takes - 10) / 90.0, SLIME)
	var full := rage >= 100 or fury
	var rb := Rect2(x - 240, 107, 480, 8)
	h._bar(rb, 1.0 if fury else rage / 100.0, Color("ff5a3a") if not full or fmod(_t, 0.24) < 0.12 else Color("ffe08a"))
	h._txt(Vector2(x - 350, 116), "NỔI ĐIÊN" if fury else "Nổi điên", 15, UI.RED if full else UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	for i in Tuning.RAGE_MAX:
		h._c.draw_rect(Rect2(x + 250 + i * 13, 106, 9, 9), UI.RED if i < raged else Color("20262e"))
	if puller >= 0:
		h._txt(Vector2(x - 500, 92), "Đang nhắm: %s" % ("BẠN" if puller == Net.my_slot else game.nm(puller)), 16, UI.HOT, HORIZONTAL_ALIGNMENT_RIGHT, 250)
	match part:
		Mire.ROAD:
			return _road_line(h, s)
		Mire.GUN:
			return _gun_line(h, s)
		Mire.DRY_UP:
			return _dry_line(h, s)
	if sub == Mire.DYING:
		h._pointer(at, s, UI.RED, "Bắn!")
		return "Bắn phát cuối"
	if sub == Mire.BLOWN:
		return "The Mireborn đã chết"
	h._pointer(at - Vector2(0, 40), s, UI.RED, "Boss")
	if sub == Mire.STORM:
		var to := safe_next if safe_next != Vector2.ZERO else safe
		h._pointer(to, s, Color("fff1a8"), "Vòng sáng")
		return "BÃO ĐỘC! Vào vòng sáng, chạm độc tím là mất máu ngay"
	return "Nó kiệt sức rồi, bắn thả ga!" if act == Mire.TIRED else "Động đất! Lướt xuyên qua từng vòng sóng" if fury else "Hạ Kẻ Tái Sinh, Boss chỉ đánh nhẹ lúc này" if rev == 1 else "Bắn hạ The Mireborn. Nấp sau mai rùa khi nó phun độc"

func _icons(h: Hud, s: Vector2, have: Array) -> void:
	var tex := Art.tex("relic", true)
	for i in 3:
		var r := Rect2(s.x * 0.5 - 100 + i * 46, 138, 38, 38)
		h._frame(r, UI.GREEN if have[i] else UI.LINE)
		h._c.draw_texture_rect_region(tex, r.grow(-3), Rect2(i * 42 + 5, 0, 32, 30), Color.WHITE if have[i] else Color(0.28, 0.3, 0.34))

func _road_line(h: Hud, s: Vector2) -> String:
	var ar := game.arena
	_icons(h, s, steps.map(func(n: int) -> bool: return n >= Tuning.MB_STEPS))
	var jerry := Art.tex(Game.items_file(10), true)
	for i in 2:
		h._c.draw_texture_rect_region(jerry, Rect2(s.x * 0.5 + 44 + i * 28, 144, 28, 28), Rect2(80, 0, 16, 16), Color.WHITE if cans & (1 << i) else Color(0.25, 0.27, 0.3))
	if gate:
		h._pointer(Vector2(Arena.SEAL, 368), s, UI.GREEN, "Cổng")
		return "Cổng đã mở, con đường đang chìm. Chạy vào trong!"
	for i in 3:
		if steps[i] < Tuning.MB_STEPS:
			h._pointer(ar.spots_of(Arena.RELIC)[i], s, STEEL if dive > 0.0 else Color("5a7a8a"), PARTS[i])
	for i in 2:
		if not cans & (1 << i):
			h._pointer(ar.cans[i], s, Color("ff8a5a"), "Nhiên liệu")
		elif coils[i] <= 0.0 and dive <= 0.0 and rev != 1:
			pass
		if coils[i] <= 0.0 and dive <= 0.0 and rev != 1:
			h._pointer(ar.spots_of(Arena.COIL)[i], s, Color("9fdcff"), "Trụ điện")
	if dive > 0.0:
		h._bar(Rect2(s.x * 0.5 - 150, 124, 300, 7), dive / Tuning.MB_DIVE[clampi(game.online() - 1, 0, 3)], UI.RED if dive <= 5.0 else STEEL)
		return "NÓ SẮP TRỞ LẠI! Rời khỏi bệ đá ngay" if dive <= 5.0 else "Boss đang lặn. Lướt sang bệ đá lấy phụ kiện (%d giây)" % ceili(dive)
	if rev == 1:
		return "Hạ Kẻ Tái Sinh, đừng để nó kéo ra mép nước"
	return "Đứng cạnh trụ điện đang sáng để dụ nó đập vào, rồi lướt ra" if coils.min() <= 0.0 else "Trụ điện đang nạp lại, cầm cự thêm %d giây" % ceili(coils.min())

func _gun_line(h: Hud, s: Vector2) -> String:
	var ar := game.arena
	var spots := ar.spots_of(Arena.MOUNT)
	match sub:
		Mire.BUILD:
			_icons(h, s, [mounts[0] >= 1.0, mounts[1] >= 1.0, mounts[2] >= 1.0 and mounts[3] >= 1.0])
			if rev == 1:
				return "Kẻ Tái Sinh lên bờ! Hạ nó thì mới lắp được món cuối"
			for i in 4:
				if mounts[i] < 1.0:
					h._pointer(spots[i], s, GOLD, "Bệ lắp")
			return "Lắp ba phụ kiện: hàn nòng, xoay ống, %s" % ("hai người ở hai đồng hồ" if pair() else "giữ một đồng hồ")
		Mire.FIRE:
			for i in 6:   # phát đạn còn trong súng
				h._c.draw_rect(Rect2(s.x * 0.5 - 62 + i * 22, 124, 16, 9), Color("ff8a3a") if i < ammo else Color("20262e"))
			for i in 3:
				h._c.draw_circle(Vector2(s.x * 0.5 + 100 + i * 20, 128), 7.0, UI.RED if i < hits else Color("20262e"))
			if ammo == 0:
				for d: Sprite2D in game.drops.values():
					if d.frame == 5:
						h._pointer(d.position, s, Color("ff8a5a"), "Nhiên liệu")
			if fury:
				return "XOÁY NƯỚC! Chạy vào giữa đảo"
			if act == Mire.TIRED:
				return "Nó kiệt sức ngay sát bờ. Bắn pháo!"
			if ammo == 0:
				return "Vác bình nhiên liệu nạp cho pháo"
			if jam > 0.0:
				return "Pháo dính độc, chờ %d giây" % ceili(jam)
			if rider < 0:
				return "Pháo đã nạp. Một người lên bắn!"
			return "Xoay pháo theo chỗ sủi bọt%s, trúng 3 phát thì nó dạt lên bờ" % (". Bọt thật to và có mắt đỏ" if lap > 1 else "")
		Mire.ASHORE:
			h._pointer(at - Vector2(0, 40), s, UI.RED, "Boss")
			return "NÓ CHOÁNG RỒI! Cả đội bắn, còn %d giây" % ceili(act_t)
		Mire.SHELLS:
			var left := turtles.filter(func(t: Array) -> bool: return t[1] == Mire.SWIM).size()
			for t: Array in turtles:
				if t[1] == Mire.SWIM:
					h._pointer(t[0], s, SLIME, "Rùa")
			return "Bắn lật ngửa rùa để làm bè (còn %d con). Nó sắp quét sau %d giây" % [left, ceili(hunt) + int(Tuning.MB_RAISE)]
		Mire.SWEEP:
			for t: Array in turtles:
				if t[1] == Mire.FLIP:
					h._pointer(t[0], s, GOLD, "Mai rùa")
			return "LÊN MAI RÙA! Mỗi mai một người" if wash == 0 else "Đứng yên trên mai! Nó còn quét về" if wash == 1 else "Sắp xong rồi, giữ nguyên!"
	h._pointer(Arena.ISLE, s, GOLD, "Pháo")
	return "Pháo hỏng rồi. Sửa lại rồi nạp nhiên liệu"

func _dry_line(h: Hud, s: Vector2) -> String:
	var to := game.arena.spots_of(Arena.DRAIN)[0]
	match sub:
		Mire.QUIET:
			return "Nước đang hạ, hai bên bờ lộ ra. Lấy đạn và cứu người đã"
		Mire.RUBBLE:
			h._pointer(Arena.RUBBLE, s, GOLD, "Tường đổ")
			return "Đứng trước bức tường đổ bên trái để dụ nó quét trúng (còn %d cú)" % wall
		Mire.CARRY:
			h._pointer(shaft if team == 0 else to, s, GOLD, "Trụ xoay" if team == 0 else "Máy xả")
			return "Khiêng trụ xoay sang máy xả nước ở bờ phải" if rev != 1 else "Che cho người khiêng! Kẻ Tái Sinh nhắm vào họ"
		Mire.TURN:
			h._pointer(to, s, GOLD, "Máy xả")
			h._bar(Rect2(s.x * 0.5 - 150, 124, 300, 8), game.aux[1] / 255.0, UI.GREEN)
			return "Quay trụ xoay theo nhịp%s" % (", hai người cùng quay" if pair() else "" if alone() else ", người kia dụ Boss")
	h._pointer(to, s, UI.RED if halted else GOLD, "Máy xả")
	h._bar(Rect2(s.x * 0.5 - 150, 124, 300, 8), 1.0 - drain, STEEL)
	return "VAN BỊ KẸT! Gỡ ra thì nước mới rút tiếp" if halted else "Nước đang rút, giữ máy xả! Đạn ăn %d%%" % takes

# ---------- Sự kiện ----------
func handle(e: Array) -> bool:
	var hud := game.hud
	match e[0]:
		"mhit":
			_flash = 1.0 if e[3] else 0.5
			game.fx.burst(e[1], e[2] + PI, 7 if e[3] else 4, Color("a01c1c") if e[3] else SLIME, 120.0)
			Sfx.play("hit" if e[3] else "slime", e[1], -5.0 if e[3] else -12.0)
		"mland":
			game.fx.ring(e[1], e[2], SLIME if e[4] == "splash" else Color("d8c8b0"), 0.4)
			game.fx.burst(e[1], -PI / 2, 14, Color("5a6a3a") if e[3] >= 0 else Color("7b838d") if e[4] in ["slab", "round"] else SLIME, 170.0)
			game.shake = maxf(game.shake, (8.0 if e[3] >= 0 or e[4] in ["slab", "quake", "round"] else 3.0) * (1.0 - minf(1.0, game.pos.distance_to(e[1]) / 340.0)))
			Sfx.play("slam" if e[3] >= 0 or e[4] in ["slab", "quake", "round"] else "splash", e[1], 2.0)
			if e[4] == "gun":
				hud.feed("Pháo dính độc, phải chờ khô", SLIME)
		"mwave":
			game.warns.wave(e[1])
		"mpull":
			if e[1] == Net.my_slot:
				Sfx.play("alarm", Vector2.INF, -8.0)
		"mrage":
			hud.banner("NÓ NỔI ĐIÊN", ["Hai tay đập dọc con đường. Lướt liên tục!", "Xoáy nước kéo ra mép. Chạy vào giữa đảo!", "Nó nhổ tường ném tới. Né các vòng đỏ!", "Động đất! Lướt xuyên qua từng vòng sóng"][e[1]])
			game.shake = 8.0
			Sfx.play("roar", Vector2.INF, 7.0, 0.05)
		"mspent":
			hud.banner("NÓ KIỆT SỨC", ["Hai tay kẹt rồi, bắn đi!", "Nó trồi ngay sát bờ, bắn pháo!", "Lớp nhầy đang rã ra, bắn đi!", "Nó đang thở dốc, bắn thả ga!"][e[1]])
			Sfx.play("ready")
		"mpart":
			part = e[1]
			show_t = e[2]
			_show = 0.0
			_tele.clear()
			_bubbles.clear()
			if part == Mire.DRY_UP:
				game.fx.boom(Arena.ISLE - Vector2(0, 30))
				Sfx.play("break", Vector2.INF, 6.0)
				Sfx.play("wave", Vector2.INF, 6.0)
				game.shake = 10.0
			elif part == Mire.BED:
				Sfx.play("wave", Vector2.INF, 5.0)
				Sfx.play("roar", Vector2.INF, 6.0)
			if part > Mire.GUN:
				announce()
		"mcoil":
			hud.feed("Trụ điện %d đã nạp đầy" % (e[1] + 1), STEEL)
			Sfx.play("power", game.arena.spots_of(Arena.COIL)[e[1]])
		"mcan":
			hud.feed("Đã có bình nhiên liệu", Color("ff8a5a"))
			game.fx.burst(game.arena.cans[e[1]], -PI / 2, 10, Color("ff8a5a"), 90.0)
			Sfx.play("pickup")
		"mzap":
			var c: Vector2 = e[2]
			hud.banner("BOSS MẤT LỚP NHẦY VÀ LẶN XUỐNG", "Có %d giây để sang bệ đá lấy phụ kiện" % int(e[3]))
			for i in 7:
				game.fx.zap(c - Vector2(0, 60), c + Vector2.from_angle(TAU * i / 7.0) * randf_range(50, 100))
			game.fx.ring(c, 260.0, STEEL, 0.8)
			game.shake = 10.0
			Sfx.play("zap", c, 6.0)
			Sfx.play("roar", Vector2.INF, 3.0)
		"mback":
			hud.banner("NÓ SẮP TRỞ LẠI", "Ai ở ngoài bệ đá thì về đường ngay!")
			Sfx.play("alarm", Vector2.INF, 2.0)
		"msurge":
			for r: Rect2 in game.arena.isles:
				game.fx.burst(r.get_center(), -PI / 2, 40, Color("6fae7a"), 260.0)
				Sfx.play("splash", r.get_center(), 4.0)
		"mrelic":
			hud.feed("%s: %d/%d bước" % [PARTS[e[1]], e[2], Tuning.MB_STEPS] if e[2] < Tuning.MB_STEPS else "ĐÃ LẤY: %s" % PARTS[e[1]].to_upper(), UI.GREEN)
			if e[2] >= Tuning.MB_STEPS:
				game.fx.ring(game.arena.spots_of(Arena.RELIC)[e[1]], 70.0, STEEL, 0.6)
				Sfx.play("upgrade")
				if game.puzzle and game.puzzle.target == "relic":
					game.puzzle = null
			elif game.puzzle and game.puzzle.target == "relic":   # bước sau khó hơn một chút
				game.puzzle = Mini.new(game, game.puzzle.kind, "relic", e[2])
		"mgate":
			hud.banner("CỔNG ĐÃ MỞ", "Con đường đang chìm. Chạy sang hồ lớn!")
			Sfx.play("clang", Vector2.INF, 4.0)
			game.shake = 6.0
		"mfit":
			hud.banner("ĐÃ LẮP %d/3" % e[1], ["", "Một đàn quái đang bơi tới", "Có thứ gì đó đang trồi lên...", "Nạp nhiên liệu rồi lên bắn!"][e[1]])
			Sfx.play("upgrade")
			game.puzzle = null
		"mopen":
			hud.feed("Kẻ Tái Sinh đã gục. Lắp nốt món cuối", UI.GREEN)
		"mload":
			hud.feed("%s nạp nhiên liệu: pháo có %d phát" % [game.nm(e[1]), e[2]], Color("ff8a5a"))
			Sfx.play("shell", Arena.ISLE, 5.0)
		"mseen":
			_bubbles.append([e[1], true, e[3] + 0.3])
			for v: Vector2 in e[2]:
				_bubbles.append([v, false, e[3] + 0.3])
			Sfx.play("bubble", e[1], 8.0)
		"mup":
			game.fx.burst(e[1], -PI / 2, 40, Color("6fae7a"), 280.0)
			Sfx.play("splash", e[1], 7.0)
			Sfx.play("roar", e[1], 2.0, 0.1)
		"mdown":
			game.fx.burst(e[1], -PI / 2, 24, Color("6fae7a"), 180.0)
			Sfx.play("splash", e[1], 3.0)
		"mshell":
			var d := Vector2.from_angle(e[1])
			_shots.append([Mire.PIVOT + d * 58.0, Mire.PIVOT + d * float(e[2]), e[2] / 760.0, 0.0])
			game.fx.glow(Mire.PIVOT + d * 66.0, Color("ffb45a"), 60.0, 0.25)
			game.fx.smoke(Mire.PIVOT + d * 66.0, 8, 12.0)
			game.shake = maxf(game.shake, 5.0)
			Sfx.play("boom", Mire.PIVOT, -4.0, 0.05)
			Sfx.play("shotgun", Mire.PIVOT, 4.0, 0.05)
		"mmiss":
			game.fx.burst(e[1], -PI / 2, 26, Color("6fae7a"), 200.0)
			Sfx.play("splash", e[1])
			hud.feed("Trượt rồi", UI.DIM)
		"mbang":
			game.fx.boom(e[1])
			_flash = 1.0
			game.shake = 8.0
			hud.feed("TRÚNG! %d/%d" % [e[2], Tuning.MB_HITS], UI.HOT)
			Sfx.play("boom", e[1], 4.0)
			Sfx.play("roar", e[1], 4.0)
		"mashore":
			hud.banner("NÓ DẠT LÊN BỜ", "Choáng %d giây. Cả đội xả đạn!" % int(Tuning.MB_ASHORE))
			game.fx.burst(e[1], -PI / 2, 60, SLIME, 320.0)
			game.shake = 11.0
			Sfx.play("slam", Vector2.INF, 6.0)
		"mturtles":
			hud.banner("RÙA ZOMBIE", "Bắn lật ngửa chúng: mai nổi được, đứng lên để tránh cú quét")
			Sfx.play("wave", Vector2.INF, 3.0)
		"mflip":
			game.fx.burst(e[2], -PI / 2, 22, Color("8e1a22"), 150.0)
			Sfx.play("kill", e[2])
			Sfx.play("splash", e[2], 2.0)
		"mturt":
			_turt[e[1]] = 0.35
			Sfx.play("spit", turtles[e[1]][0] if e[1] < turtles.size() else Vector2.INF)
		"msunk":
			game.fx.burst(e[2], -PI / 2, 16, Color("6fae7a"), 130.0)
			Sfx.play("bubble", e[2], 5.0)
			if e[2].distance_to(game.pos) < 30.0:
				hud.toast("Mai chìm rồi!")
		"marms":
			hud.banner("NÓ SẮP QUÉT CẢ ĐẢO", "Lên mai rùa trong %d giây. Mỗi mai một người!" % int(e[1]))
			Sfx.play("siren", Vector2.INF, 2.0)
			Sfx.play("roar", Vector2.INF, 5.0)
		"mwash":
			Sfx.play("wave", Vector2.INF, 8.0)
			game.shake = 7.0
		"mwet":
			if e[1] == Net.my_slot:
				_wet = 1.2
				hud.sick = 1.0
				hud.pain = 1.0
				game.shake = 9.0
			if game.actors.has(e[1]):
				game.fx.burst(game.actors[e[1]].position, randf() * TAU, 24, SLIME, 200.0)
			hud.feed("%s bị quét trúng" % game.nm(e[1]), UI.RED)
		"mcrush":
			Sfx.play("break", Vector2.INF, 4.0)
		"mbroke":
			hud.banner("KHẨU PHÁO HỎNG RỒI", "Sửa lại, nạp nhiên liệu rồi bắn tiếp")
			game.fx.boom(Arena.ISLE - Vector2(0, 26))
			Sfx.play("break", Vector2.INF, 2.0)
		"mfixed":
			hud.banner("PHÁO CHẠY LẠI RỒI", "Lần này nó biết thả bọt giả. Bọt thật to hơn và có mắt đỏ")
			game.puzzle = null
			Sfx.play("power")
		"mrubble":
			hud.banner("BỨC TƯỜNG ĐỔ BÊN TRÁI", "Đứng trước nó để dụ Boss quét tay phá tường. Lướt xuyên qua cánh tay!")
			Sfx.play("round")
		"mswipe":
			_tele.append([e[1], e[2], e[3], 0.0])
			_dir = e[2]
			Sfx.play("rush", Vector2(game.pos.x, e[1]), 3.0)
		"mswing":
			Sfx.play("wave", swipe_at, 5.0)
			game.shake = maxf(game.shake, 3.0)
		"mstuck":
			game._quake(e[1], 50.0)
		"mwall":
			game.fx.burst(Arena.RUBBLE - Vector2(0, 30), 0.0, 50, Color("8a8f86"), 260.0)
			game.shake = 9.0
			Sfx.play("break", Arena.RUBBLE, 6.0)
			if e[1] > 0:
				hud.feed("Tường nứt rồi, còn %d cú nữa" % e[1], UI.HOT)
			else:
				hud.banner("TRỤ XOAY LỘ RA", "Kéo lê nó sang máy xả nước ở bờ phải" if game.online() == 1 else "Hai người khiêng nó sang máy xả nước ở bờ phải")
		"mlift":
			hud.feed("%s nhấc trụ xoay" % game.nm(e[1]), STEEL)
			Sfx.play("pickup")
		"mdrop":
			hud.feed("%s tuột tay, rơi trụ!" % game.nm(e[1]), UI.RED)
			Sfx.play("clang", shaft, 2.0)
		"mseat":
			hud.banner("ĐÃ LẮP TRỤ XOAY", "Quay cho đều tay để xả nước")
			Sfx.play("clang", Vector2.INF, 4.0)
		"mdrain":
			hud.banner("NƯỚC ĐANG RÚT", "Giữ máy xả. Nước càng cạn, lớp nhầy của nó càng mỏng")
			game.puzzle = null
			Sfx.play("wave", Vector2.INF, 5.0)
			Sfx.play("power")
		"mlevel":
			hud.feed("Nước hạ một nấc, đạn ăn nhiều hơn rồi", UI.GREEN)
			Sfx.play("wave", Vector2.INF, 2.0)
		"mhalt":
			if e[1]:
				hud.banner("VAN BỊ KẸT", "Nước ngừng rút! Một người chạy lại gỡ ra")
				Sfx.play("alarm")
			else:
				hud.feed("Van chạy lại rồi", UI.GREEN)
				Sfx.play("power")
		"mface":
			_face = e[1]
		"mstorm":
			hud.banner("BÃO ĐỘC", "Chạy vào vòng sáng! Chạm độc tím là mất 20 máu ngay")
			game.shake = 9.0
			Sfx.play("roar", Vector2.INF, 7.0)
			Sfx.play("siren", Vector2.INF, 0.0)
		"mvenom":
			Sfx.play("hiss", Vector2.INF, 8.0)
		"msafe":
			hud.feed("Vòng sáng đổi chỗ, chạy theo!", Color("fff1a8"))
			Sfx.play("beep", Vector2.INF, 4.0)
		"mburn":
			if e[1] == Net.my_slot:
				hud.pain = 1.0
				hud.sick = 1.0
				Sfx.play("cough", Vector2.INF, 0.0)
			if game.actors.has(e[1]):
				game.fx.burst(game.actors[e[1]].position, -PI / 2, 14, VENOM, 130.0)
		"mcalm":
			hud.banner("NÓ HẾT HƠI RỒI", "Dồn hết đạn, kết thúc nó!")
			Sfx.play("ready")
		"mlast":
			_tele.clear()
			game._clear_zombies(SLIME)
			hud.banner("NÓ GỤC RỒI", "Nó đang gõ...")
			get_tree().create_timer(Tuning.MB_KNOCK).timeout.connect(func() -> void:
				if is_inside_tree() and sub == Mire.DYING:
					hud.banner("BẮN PHÁT CUỐI", "Ai bắn cũng được"))
			Sfx.mood("")
			for i in 4:
				get_tree().create_timer(1.2 + i * 0.55).timeout.connect(func() -> void:
					Sfx.play("knock", Vector2.INF, 7.0, 0.0)
					game.shake = maxf(game.shake, 2.0))
		"mburst":
			_burst = 0.0
			Sfx.play("roar", Vector2.INF, 8.0, 0.0)
		_:
			return false
	return true

# ---------- Vẽ sát mặt đất và mặt nước ----------
class Under extends Node2D:
	var o: MireView
	func _foam(p: Vector2, r: float, a: float, c := Color(0.55, 0.9, 0.62)) -> void:
		var big := r > 100.0
		draw_set_transform(p, 0.0, Vector2(1.0, 0.24 if big else 0.5))
		draw_circle(Vector2.ZERO, r, Color(0.02, 0.08, 0.06, 0.55 * a))
		for i in 3:
			var u := fmod(o._t * 1.1 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, r * (0.5 + u * 0.75), 0, TAU, 40, Color(c, 0.6 * a * (1.0 - u)), 3.0)
		draw_set_transform(Vector2.ZERO)
		if big:
			return
		for i in int(r * 0.6):
			var u := fmod(o._t * (0.9 + 0.5 * absf(sin(i * 2.9))) + i * 0.37, 1.0)
			var q := p + Vector2(sin(i * 12.98) * r * 0.8, cos(i * 7.7) * r * 0.36 - u * 8.0)
			draw_circle(q, 1.0 + 2.8 * u, Color(c, a * 0.8 * (1.0 - u)))
	func _draw() -> void:
		var g := o.game
		var t := o._t
		if g.phase != Sim.PLAY or is_instance_valid(g.intro) and not g.intro.over():
			return
		if o.part == Mire.ROAD:
			for i in 2:   # nhiên liệu nằm trên đường
				if not o.cans & (1 << i):
					var p: Vector2 = g.arena.cans[i]
					draw_circle(p, 11.0 + sin(t * 4.0), Color(1.0, 0.55, 0.3, 0.16))
					draw_texture_rect_region(Art.tex("items9"), Rect2(p - Vector2(10, 15 + sin(t * 3.0) * 1.5), Vector2(20, 20)), Rect2(80, 0, 16, 16))
			for i in 2:
				if o.coils[i] <= 0.0 and o.dive <= 0.0:
					var p: Vector2 = g.arena.spots_of(Arena.COIL)[i]
					draw_arc(p, 40.0, 0, TAU, 44, Color(0.5, 0.9, 1.0, 0.35 + 0.2 * sin(t * 5.0)), 1.6)
			for i in 3:   # lúc Boss sắp trở lại, nước quanh bệ sủi lên
				var r: Rect2 = g.arena.isles[i]
				if o.dive > 0.0 and o.dive <= 5.0:
					for k in 6:
						_foam(r.get_center() + Vector2.from_angle(TAU * k / 6.0) * Vector2(54, 44), 16.0, 1.0, Color(1.0, 0.45, 0.35))
				elif o.dive > 0.0 and o.steps[i] < Tuning.MB_STEPS:
					draw_rect(r.grow(2.0), Color(0.5, 0.9, 1.0, 0.5 + 0.3 * sin(t * 4.0)), false, 1.5)
		for h: Array in o.hands:
			if h[0] == 1:
				_foam(h[2], 24.0, 1.0, Color(0.8, 0.95, 0.6))
			elif h[0] == 2:
				_foam(h[2] + Vector2(0, 4), 26.0, 0.7)
		for b: Array in o._bubbles:
			_foam(b[0], 74.0 if b[1] else 48.0, 1.0)
			if b[1]:   # bọt thật: hai con mắt đỏ dưới nước
				for sd: float in [-1.0, 1.0]:
					draw_circle(b[0] + Vector2(16 * sd, -3), 5.5 + sin(t * 8.0), Color(1.0, 0.16, 0.1, 0.5))
					draw_circle(b[0] + Vector2(16 * sd, -3), 2.6, Color(1.0, 0.75, 0.5, 0.95))
		if o._up > 0.05 and o._body.visible and o.part != Mire.BED:
			_foam(o.at + Vector2(0, 2), 120.0 * MireView.K, 0.9)
		if o.part == Mire.GUN:
			if o.fury:
				for i in 5:
					var u := fmod(t * 0.5 + i / 5.0, 1.0)
					draw_set_transform(Arena.ISLE, 0.0, Vector2(1.0, 0.62))
					draw_arc(Vector2.ZERO, 190.0 + 90.0 * u, t * 3.0 + i, t * 3.0 + i + 4.6, 60, Color(0.6, 0.95, 0.75, 0.7 * (1.0 - u)), 6.0)
					draw_set_transform(Vector2.ZERO)
			for i in o.turtles.size():
				var x: Array = o.turtles[i]
				if x[1] == Mire.FLIP:   # vòng quanh mai: còn nổi được bao lâu
					draw_set_transform(x[0], 0.0, Vector2(1.0, 0.66))
					draw_circle(Vector2.ZERO, 27.0, Color(0.02, 0.08, 0.06, 0.5))
					draw_arc(Vector2.ZERO, 27.0, -PI / 2, -PI / 2 + TAU * x[2], 40, Color("ffcf5a") if x[2] > 0.3 else Color("ff5a4a"), 3.0)
					draw_set_transform(Vector2.ZERO)
				elif x[1] == Mire.SWIM:
					_foam(x[0] + Vector2(0, 6), 25.0, 0.6)
		if o.part == Mire.BED:
			for i in 4:
				draw_set_transform(Mire.COVERS[i] + Vector2(0, 8), 0.0, Vector2(1.0, 0.5))
				draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.35))
				draw_set_transform(Vector2.ZERO)
			if o._body.visible:
				draw_set_transform(o._body.position, 0.0, Vector2(1.0, 0.32))
				draw_circle(Vector2.ZERO, 104.0, Color(0, 0, 0, 0.5))
				draw_set_transform(Vector2.ZERO)
			var r: float = Tuning.MB_SAFE_R[clampi(g.online() - 1, 0, 3)]
			for k in 2:
				var c: Vector2 = [o.safe, o.safe_next][k]
				if c != Vector2.ZERO:
					draw_circle(c, r, Color(1.0, 0.95, 0.66, 0.13))
					draw_arc(c, r, 0, TAU, 60, Color(1.0, 0.95, 0.66, 0.95 if k == 0 or fmod(t, 0.3) < 0.15 else 0.4), 3.0)
		for x: Array in o._tele:   # dải đất sắp bị quét
			var k: float = x[3] / x[2]
			var a := Vector2(Arena.ISLE.x + 20.0 * x[1], x[0] - 40.0)
			var b := Vector2(Arena.COAST[1 if x[1] > 0 else 0], x[0] + 40.0)
			var box := Rect2(a, b - a).abs()
			draw_rect(box, Color(1.0, 0.29, 0.23, 0.13))
			var part_ := box
			part_.size.x *= k
			if x[1] < 0:
				part_.position.x = box.end.x - part_.size.x
			draw_rect(part_, Color(1.0, 0.29, 0.23, 0.2))
			draw_rect(box, Color(1.0, 0.35, 0.28, 0.9), false, 2.0)

# ---------- Vẽ trên cùng: khúc tay, sóng độc, con ngươi, đạn pháo ----------
class Over extends Node2D:
	var o: MireView
	## Cánh tay ghép từ nhiều khúc thịt, võng lên giữa.
	func _arm(a: Vector2, b: Vector2, high: float, w0 := 34.0, w1 := 26.0) -> void:
		var tex := Art.tex("mire_arm")
		var n := maxi(3, int(a.distance_to(b) / 13.0) + int(high / 16.0))
		for i in n + 1:
			var u := float(i) / n
			var p := a.lerp(b, u) - Vector2(0, sin(u * PI) * high) + Vector2(sin(o._t * 3.0 + i * 0.7), cos(o._t * 2.4 + i)) * 1.2
			var w := lerpf(w0, w1, u) * 1.5
			draw_texture_rect_region(tex, Rect2(p - Vector2(w, w) * 0.5, Vector2(w, w)), Rect2(i % 4 * 34, 0, 34, 34), (Color(0.86, 0.8, 0.78) if o.takes > 90 and o.part > Mire.ROAD else Color(0.42, 0.66, 0.5)).lerp(Color(1.5, 1.7, 1.5), o._flash * 0.4))
	func _draw() -> void:
		var g := o.game
		var t := o._t
		if g.phase != Sim.PLAY or is_instance_valid(g.intro) and not g.intro.over():
			return
		var sh: Vector2 = o._body.position + Vector2(0, -34)
		for i in 2:
			var h: Array = o.hands[i]
			var s := o._hand[i]
			if not s.visible:
				continue
			var top: Vector2 = s.position + Vector2(0, (s.offset.y - 26.0) * 1.35)
			if s.rotation != 0.0:
				_arm(o.at + Vector2(-70 + i * 140, -24), s.position + Vector2(0, -118), 0.0, 40.0, 34.0)
			elif o.part == Mire.ROAD:
				_arm(Vector2(s.position.x + 26.0, 286.0), top + Vector2(0, 6), 40.0, 30.0, 24.0)
			elif o._up > 0.3 and h[0] > 0:
				_arm(sh + Vector2(-62 if s.position.x < o.at.x else 62, 0), top, 46.0, 40.0, 26.0)
		if o.part == Mire.DRY_UP and o.swipe >= 2:
			_arm(Vector2(o.at.x + 50.0 * o._dir, o.at.y - 20.0), o.swipe_at + Vector2(-34.0 * o._dir, -2), 0.0, 44.0, 38.0)
		if o._up > 0.05 and o._body.visible and o.part != Mire.BED:   # nước sủi che mép dưới của thân
			var foam := Art.tex("puff", true)
			var wide := lerpf(100.0, 128.0, 1.0 - o._up) * MireView.K
			for i in 40:
				var a := TAU * i / 40.0 + sin(i * 7.3) * 0.05
				var p := o._body.position + Vector2(cos(a) * (wide + 6.0 * sin(i * 3.1)), -9.0 + absf(sin(a)) * 9.0 + 2.5 * sin(t * 1.8 + i * 2.3))
				var z := 19.0 + 7.0 * sin(i * 5.7) + 3.0 * sin(t * 2.6 + i * 1.7)
				draw_texture_rect_region(foam, Rect2(p - Vector2(z, z * 0.62) * 0.5, Vector2(z, z * 0.62)), Rect2(i % 4 * 20, 0, 20, 20), Color(0.30, 0.66, 0.45, 0.95))
		if o.wash > 0:
			var x := o.wash_x
			var d := 1.0 if o.wash == 1 else -1.0
			for k in 5:   # làn nước độc trước cánh tay
				draw_rect(Rect2(x + (k * 9.0 - 6.0) * d - (9.0 if d < 0 else 0.0), 196, 9, 380), Color(0.35, 0.95, 0.45, 0.42 - k * 0.07))
			for k in 26:
				var y := 200.0 + k * 14.6
				var u := fmod(t * 3.0 + k * 0.31, 1.0)
				draw_circle(Vector2(x + (18.0 + u * 34.0) * d, y - sin(u * PI) * 16.0), 5.0 * (1.0 - u) + 1.0, Color(0.75, 1.0, 0.78, 0.9 * (1.0 - u)))
			_arm(o.at + Vector2(44.0 * signf(x - o.at.x), -24), Vector2(x, 536), 0.0, 46.0, 40.0)
		if o._up > 0.92 and o._body.visible and o.act != Mire.STUN and not (o.part == Mire.BED and o.sub == Mire.DYING):   # con mắt nhìn người đang bị nhắm
			var who: Actor = g.actors.get(o.puller)
			var to: Vector2 = (who.position if who else g.pos) - o._body.position
			var look := to.limit_length(1.0) * Vector2(7.0, 4.0) if to.length() > 1.0 else Vector2.ZERO
			draw_set_transform(o._body.position + Vector2(0.6, -79.0 * MireView.K * o._body.scale.y / MireView.K), 0.0, Vector2.ONE * MireView.K)
			var e := Art.tex("mire_eye")
			draw_texture_rect_region(e, Rect2(-13, -8, 26, 16), Rect2(0, 0, 26, 16))
			draw_texture_rect_region(e, Rect2(look - Vector2(6, 6), Vector2(12, 12)), Rect2(28, 2, 12, 12), Color(1.6, 0.6, 0.5) if o.fury else Color.WHITE)
			draw_set_transform(Vector2.ZERO)
		for x: Array in o._shots:
			var k: float = clampf(x[3] / x[2], 0.0, 1.0)
			var p: Vector2 = x[0].lerp(x[1], k) - Vector2(0, sin(k * PI) * 26.0)
			for i in 6:
				var q: Vector2 = x[0].lerp(x[1], maxf(0.0, k - i * 0.05))
				draw_circle(q - Vector2(0, sin(maxf(0.0, k - i * 0.05) * PI) * 26.0), 9.0 - i, Color(1.0, 0.5 - i * 0.05, 0.12, 0.5 - i * 0.07))
			draw_circle(p, 6.0, Color(1.0, 0.95, 0.7))
		if o.mounted():   # đường ngắm của xạ thủ
			var d := Vector2.from_angle(o._angle)
			var c := Color("ffcf5a") if o.reload <= 0.0 and o.ammo > 0 and o.jam <= 0.0 else Color("ff5a4a")
			for i in 14:
				draw_line(Mire.PIVOT + d * (80.0 + i * 22.0), Mire.PIVOT + d * (90.0 + i * 22.0), Color(c, 0.75 - i * 0.04), 2.0)
