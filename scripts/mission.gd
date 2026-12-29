class_name Mission
extends RefCounted
enum { CAGE, GEAR, BOARD }
## Nhiệm vụ của tầng 1 tới 4 (design/0.6-nhiem-vu-va-mc.md). Chỉ chạy trên host.
## Boss có luật riêng ở brute.gd.
var plain := false        # chỉ cần diệt hết zombie, dùng cho bài kiểm tra
# Tầng 1
var loud := 0             # cầu dao hú còi
var call_t := -1.0        # chờ thang máy, âm là chưa gọi
var siren_t := 0.0        # đợt đàn do còi hú còn kéo dài bao lâu
var ambush: Array[Vector2] = []
var _side := 0
# Tầng 2
var job := 0              # 0 mang linh kiện, 1 ghép, 2 Kẻ Bọc Giáp, 3 lấy thẻ
var parts_in := 0
var order := [CAGE, GEAR, BOARD]  # thứ tự các món, xáo mỗi ván
var offer := -1           # món đang phải lấy, -1 là đang nghỉ
var out := false          # món đã lấy ra khỏi chỗ của nó
var fetched := false      # đã có người cầm lên
var cage := 0.0           # lồng mở tới đâu
var latch := [0.0, 0.0]   # đội 1, 2 người: cần gạt còn tự gài bao lâu
var held := [0.0, 0.0]
var gear := Vector2.ZERO
var gear_from := 0.0
var grab := 0.0           # đã gỡ bánh răng được bao nhiêu giây
var _grabber := -1
var thief_hp := 1.0       # máu lúc đầu của Kẻ Tha Đồ
var lives := 0            # còn bao nhiêu mạng, kể cả mạng này
var dash := Vector2.INF   # đang lao vào miệng ống này
var under := -1.0         # đang ở dưới ống
var _exit := Vector2.ZERO
var _left_hp := 0
var thief: Sim.Z
var weld := 0.0           # còn phải hàn bao nhiêu giây
var _wait := 2.5
var _thief_t := 0.0
var _thief_to := Vector2.INF
var _thief_cd := 0.0
var _thief_flow := PackedInt32Array()
var fits := 0
var press_cd := 0.0
var press_t := 0.0
var _stamp_t := 3.0
var _stamp_i := 0
var _stamping: Array = [] # [thời gian, vị trí]
var _flip_t := 0.0
# Tầng 3
var wave := 0
var lull := 0.0
var over := -1.0          # máy quá tải: còn bao nhiêu giây
var valve := -1           # van đang sáng, -1 là không
var vent := 0.0
var valve2 := -1          # van thứ hai, chỉ có ở lần quá tải cuối của đội đông
var vent2 := 0.0
var _last_valve := -1
var _overs := 0           # đã quá tải mấy lần trong đợt này
var _final_done := false
# Tầng 4
var code := 0
var opened := false
var wiring := [false, false]  # đã nối dây, đang khởi động
var wired := [false, false]   # trạm đã chạy hẳn
var warm := [0.0, 0.0]
var _pour_t := 0.0
var _guard := false       # Kẻ Bọc Giáp canh trạm thứ hai đã ra
var _burst := [0, 0]      # trạm đã gọi mấy đợt dồn
var papers: Array[int] = []  # chỗ của từng mảnh giấy, theo arena.notes
var found := 0            # bit: mảnh nào đã có người đọc
var hint := false
var _look_t := 0.0
# Zombie quấy nhiễu người đang làm nhiệm vụ
var _beats := {}          # việc: [đã gọi mấy nhịp, chỗ chui lên của nhịp trước]
var _nags: Array = []     # đang chờ: [thời gian, việc, chỗ làm, số con, chỗ chui lên hoặc INF nếu chưa báo]

func _init(s: Sim) -> void:
	loud = randi() % 3
	_flip_t = Tuning.BELT_FLIP
	order.shuffle()
	if s.round_no == 3:
		s.hold = wave_time(s)
	code = randi_range(1000, 9999)
	while str(code).contains("0"):  # chỉ dùng phím 1 tới 9
		code = randi_range(1000, 9999)
	if s.round_no == 4:
		_scatter(s)
	if s.round_no == 1:
		s.to_spawn = roundi(s.to_spawn * s.by_team(Tuning.DEPOT_K))
		s.alive_cap = roundi(s.alive_cap * s.by_team(Tuning.DEPOT_K))
		var all: Array = s.arena.boxes.duplicate()
		all.shuffle()
		for b: Array in all:
			var at := Vector2((b[0] + 2) * 16, (b[1] + 2) * 16 + 9)
			if ambush.size() < Tuning.AMBUSHES and at.distance_to(s.arena.entry.get_center()) > 190.0 and not s.arena.blocked(at.x, at.y, 5.0):
				ambush.append(at)

## Việc `what` thứ i đã làm được bao nhiêu phần. Qua mỗi mốc thì gọi một nhịp, mỗi việc chỉ có 2 nhịp.
func nag(s: Sim, what: String, i: int, frac: float, at: Vector2) -> void:
	if plain:
		return
	var key := "%s%d" % [what, i]
	var b: Array = _beats.get(key, [0, Vector2.INF])
	if b[0] < Tuning.NAG_AT.size() and frac >= Tuning.NAG_AT[b[0]]:
		_call(s, key, at, _half(s, what, b[0]), 0.0)

func _half(s: Sim, what: String, beat: int) -> int:
	var n: int = roundi(s.by_team(Tuning.NAG[what]) * Tuning.DIFF_COUNT[s.diff])
	return n / 2 if beat == 0 else n - n / 2

func _call(_s: Sim, key: String, at: Vector2, n: int, wait: float) -> void:
	var b: Array = _beats.get(key, [0, Vector2.INF])
	_beats[key] = [b[0] + 1, b[1]]
	_nags.append([wait, key, at, n, Vector2.INF])

func _pester(s: Sim, dt: float) -> void:
	for x: Array in _nags.duplicate():
		x[0] -= dt
		if x[0] > 0.0:
			continue
		if x[4] == Vector2.INF:  # báo trước, để kịp bỏ tay ra bắn
			x[4] = s.hole(x[2], _beats[x[1]][1])
			if x[4] == Vector2.INF:
				_nags.erase(x)
				continue
			_beats[x[1]][1] = x[4]
			x[0] = Tuning.NAG_WARN
			Net.send_event(["nag", x[4]])
			continue
		_nags.erase(x)
		for i: int in x[3]:
			s.spawn(x[4], 1 if randf() < 0.4 else 0)
			s.zs[-1].free = true

## Người chơi vừa mở bảng nối dây ở một trạm điện.
func wire_open(s: Sim, p: Sim.P) -> void:
	var i := s._by(p, Arena.STATION)
	if i < 0 or wiring[i] or not opened:
		return
	if wiring[0] or wiring[1]:
		_call_guard(s)
	if _beats.has("wires%d" % i):
		return
	var at := s.arena.spots_of(Arena.STATION)[i]
	for k in 2:
		_call(s, "wires%d" % i, at, _half(s, "wires", k), k * Tuning.NAG_GAP)

func step(s: Sim, dt: float) -> void:
	_pester(s, dt)
	if plain:
		if s.to_spawn == 0 and s.zs.is_empty() and s.booms.is_empty():
			s._round_cleared()
		return
	match s.round_no:
		1:
			_depot(s, dt)
		2:
			_line(s, dt)
		3:
			_engine(s, dt)
		4:
			_cellar(s, dt)

func aux(s: Sim) -> PackedByteArray:
	var o := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	match s.round_no:
		1:
			for i in s.switches.size():
				o[i] = int(s.switches[i] * 255.0)
			o[3] = ceili(maxf(0.0, call_t))
			o[4] = ceili(maxf(0.0, siren_t))
		2:
			o[0] = job
			o[1] = parts_in
			o[2] = fits | (Tuning.FIT_HITS << 4)
			o[3] = int(maxf(0.0, press_cd) / Tuning.PRESS_CD * 255.0)
			o[4] = 1 if s.arena.belt_dir > 0 else 0
			o[5] = 0 if offer < 0 else (offer + 1) | (16 if out else 0)
			if job == 0:
				o[3] = int(clampf(grab / s.by_team(Tuning.GRAB_TIME), 0.0, 1.0) * 255.0)
			if job == 0 and offer == GEAR:
				o[6] = int(gear.x / 4.0)
				o[7] = int(gear.y / 4.0)
			elif job == 0:
				o[6] = int(clampf(cage / Tuning.CAGE_TIME, 0, 1) * 255.0)
				o[7] = (1 if held[0] > 0.0 or latch[0] > 0.0 else 0) | (2 if held[1] > 0.0 or latch[1] > 0.0 else 0)
			elif job == 1 and weld > 0.0:
				o[6] = maxi(1, int(weld / s.by_team(Tuning.WELD_TIME) * 255.0))
		3:
			o[0] = wave
			o[1] = ceili(maxf(0.0, over))
			o[2] = int(clampf(vent / s.by_team(Tuning.VENT_NEED), 0.0, 1.0) * 255.0)
			o[3] = ceili(lull)
			o[4] = valve + 1 if over > 0.0 else 0
			o[5] = valve2 + 1 if over > 0.0 else 0
			o[6] = int(clampf(vent2 / s.by_team(Tuning.VENT_NEED), 0.0, 1.0) * 255.0)
		4:
			o[0] = 1 if opened else 0
			for i in 2:
				o[1 + i] = 2 if wired[i] else 1 if wiring[i] else 0
				o[3 + i] = int(warm[i] * 255.0)
			for i in papers.size():
				o[5 + i] = papers[i] + 1
			o[7] = found | (4 if hint else 0)
	return o

# ---------- Tầng 1 ----------
func _depot(s: Sim, dt: float) -> void:
	s._flip(dt)
	for at: Vector2 in ambush.duplicate():
		for p in s.ps:
			if p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < Tuning.AMBUSH_AT:
				ambush.erase(at)
				Net.send_event(["ambush", at])
				for i in maxi(2, roundi(Tuning.AMBUSH_N * s.crowd())):
					s.spawn(at + Vector2(randf_range(-14, 14), 0), 1 if i == 0 else 0)
				break
	siren_t = maxf(0.0, siren_t - dt)
	if call_t < 0.0:
		if siren_t <= 0.0 and s.switches.all(func(x: float) -> bool: return x >= 1.0):
			call_t = Tuning.CALL_TIME
			s._spawn_t = 1.2
			Net.send_event(["call"])
		return
	for at: float in Tuning.DEPOT_LEAP:  # Kẻ Vồ nhảy ra đúng lúc đội đang bị ép
		if call_t > at and call_t - dt <= at:
			s.spawn(s.gate_side(0), 4)
	call_t -= dt
	s._spawn_t -= dt
	var k := s.crowd() * s.by_team(Tuning.DEPOT_K)
	if s._spawn_t <= 0.0 and s.zs.size() < int(Tuning.ROUND_ALIVE[0] * k * 1.4) + 3:
		s._spawn_t = lerpf(Tuning.CALL_GAP[1], Tuning.CALL_GAP[0], call_t / Tuning.CALL_TIME) / k
		_side += 1
		s.spawn(s.gate_side(_side % 2))  # xen kẽ hai phía của đội
	if call_t <= 0.0:
		s.sweep(s.arena.lift.get_center())
		s._round_cleared()

# ---------- Khu vực 2 dùng, xem marsh.gd ----------
func extra() -> Dictionary:
	return {}

func busy_air(_s: Sim) -> bool:
	return false

func toxic(_s: Sim, _p: Sim.P) -> float:
	return 0.0

func shot(_s: Sim, _b: Sim.B) -> bool:
	return false

func blast(_s: Sim, _at: Vector2) -> void:
	pass

func slain(_s: Sim, _z: Sim.Z) -> void:
	pass

func switched(s: Sim, i: int) -> void:
	if i == loud and not plain:
		s.surge += roundi(Tuning.SIREN * s.crowd() * s.by_team(Tuning.DEPOT_K))
		siren_t = Tuning.SIREN_LEAD  # thang máy chờ cho đợt này diễn ra trọn vẹn
		Net.send_event(["siren", s.arena.spots_of(Arena.SWITCH)[i]])

# ---------- Tầng 2 ----------
func _line(s: Sim, dt: float) -> void:
	_stamps(s, dt)
	press_cd = maxf(0.0, press_cd - dt)
	if press_t > 0.0:
		press_t -= dt
		if press_t <= 0.0:
			_press(s)
	_flip_t -= dt
	if _flip_t <= 0.0:
		_flip_t = Tuning.BELT_FLIP
		s.arena.belt_dir *= -1
		Net.send_event(["belt", s.arena.belt_dir])
	if job == 0:
		_fetch(s, dt)
	elif job == 1 and weld > 0.0:
		_weld(s, dt)
	var bench := s.arena.spots_of(Arena.BENCH)[0]
	for p in s.ps:
		if not p.carry:
			continue
		p.duty = 0.4
		if not p.on or p.state != Sim.NORMAL:
			drop_part(s, p)
		elif p.pos.distance_to(bench) < Tuning.USE_RANGE + 6.0:
			p.carry = false
			p.work += Tuning.WORK_SWITCH
			parts_in += 1
			offer = -1
			_wait = Tuning.FETCH_REST
			Net.send_event(["part", p.slot, parts_in])
			if parts_in >= Tuning.PARTS and job == 0:
				job = 1
				s.drop(1, bench + Vector2(-34, 20))  # tiếp tế trước khâu ghép
				s.drop(0, bench + Vector2(34, 20))

func drop_part(s: Sim, p: Sim.P) -> void:
	if p.carry:
		p.carry = false
		s.drop(5, p.pos)

## Đưa ra từng món một, mỗi món một cách lấy.
func _fetch(s: Sim, dt: float) -> void:
	if offer < 0:
		_wait -= dt
		if _wait <= 0.0 and parts_in < Tuning.PARTS:
			offer = order[parts_in]
			out = false
			fetched = false
			cage = 0.0
			latch = [0.0, 0.0]
			held = [0.0, 0.0]
			_thief_t = 0.0
			if offer == GEAR:
				_roll_gear(s)
			elif offer == BOARD:
				_run_thief(s)
			Net.send_event(["offer", offer])
		return
	if out:
		return
	match offer:
		CAGE:
			_cage(s, dt)
		GEAR:
			_gear(s, dt)
		BOARD:
			_burrow(s, dt)

func _cage(s: Sim, dt: float) -> void:
	var at := s.arena.spots_of(Arena.HOLD)
	var lock := s.by_team(Tuning.LATCH)
	for i in 2:
		latch[i] = maxf(0.0, latch[i] - dt)
		held[i] = maxf(0.0, held[i] - dt)
		for p in s.ps:
			if p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and s._by(p, Arena.HOLD) == i and p.pos.distance_to(at[i]) < Tuning.USE_RANGE + 8.0:
				held[i] = 0.3
				p.duty = 0.4
				latch[i] = lock
	if (held[0] > 0.0 or latch[0] > 0.0) and (held[1] > 0.0 or latch[1] > 0.0):
		cage += dt
		if cage >= Tuning.CAGE_TIME:
			for p in s.ps:
				if p.duty > 0.0:
					p.work += Tuning.WORK_SWITCH * 0.5
			_give(s, s.arena.spots_of(Arena.CAGE)[0] + Vector2(0, 18))
			Net.send_event(["cage"])
	else:
		cage = maxf(0.0, cage - dt * 0.5)

## Món đã ra khỏi chỗ, nằm dưới đất chờ người mang.
func _give(s: Sim, at: Vector2) -> void:
	out = true
	s.drop(5, at)

func _roll_gear(s: Sim) -> void:
	var row: int = Arena.BELT_ROWS.pick_random()
	var right := s.arena.belt[row * Arena.W + 30] * s.arena.belt_dir > 0
	gear = Vector2((6.0 if right else 58.0) * Arena.T, row * Arena.T)
	gear_from = gear.x
	grab = 0.0
	_grabber = -1

func _gear(s: Sim, dt: float) -> void:
	var before := gear.x
	gear.x += s.arena.belt[s.arena.cell(gear)] * s.arena.belt_dir * Tuning.GEAR_SPEED * dt
	var gone := gear.x < 5.4 * Arena.T or gear.x > 58.8 * Arena.T
	var crushers := s.arena.stamps.duplicate()
	crushers.append(s.arena.press)
	for m: Vector2 in crushers:
		if absf(m.y - gear.y) < 4.0 and (before - m.x) * (gear.x - m.x) <= 0.0 and absf(gear.x - gear_from) > 300.0:
			gone = true
	if gone:  # trượt mất, băng chuyền thả món khác
		Net.send_event(["lostgear", gear])
		s.surge += maxi(1, roundi(Tuning.MISTAKE_N * s.crowd()))
		_roll_gear(s)

	else:
		_unhook(s, dt)

## Giữ phím và đi theo bánh răng để gỡ nó ra. Nhả phím, lăn, trúng đòn hoặc để nó trôi xa thì làm lại từ đầu.
func _unhook(s: Sim, dt: float) -> void:
	var by: Sim.P = null
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and not p.pin and not p.hook and p.jolt <= 0.0 and p.flags & Sim.F_USE and not p.flags & Sim.F_ROLL \
				and p.pos.distance_to(gear) < Tuning.USE_RANGE + 12.0 and (by == null or p.slot == _grabber):
			by = p
	if by == null or by.slot != _grabber:
		grab = 0.0
	_grabber = by.slot if by else -1
	if by == null:
		return
	by.duty = 0.4
	grab += dt
	if grab >= s.by_team(Tuning.GRAB_TIME):
		grab = 0.0
		out = true
		by.work += Tuning.WORK_SWITCH * 0.5
		carried(s, by)
		Net.send_event(["take", 0, by.slot, 5])

func carried(s: Sim, p: Sim.P) -> void:
	p.carry = true
	p.duty = 0.4
	if fetched:
		return
	fetched = true
	s.surge += roundi(Tuning.FETCH_N[mini(parts_in, 2)] * s.crowd())

func _run_thief(s: Sim) -> void:
	var all := s._open_gates().duplicate()
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return s._to_player(a) > s._to_player(b))
	thief_hp = s.by_team(Tuning.THIEF_HP) * Tuning.DIFF_BOSS[s.diff]
	lives = Tuning.THIEF_LIVES
	_loose(s, all[0], int(thief_hp))

func _loose(s: Sim, at: Vector2, hp: int) -> void:
	s.spawn(at, 5)
	thief = s.zs[-1]
	thief.pos = at
	thief.hp = hp
	thief.speed = s.by_team(Tuning.THIEF_SPEED) * Tuning.DIFF_SPEED[s.diff]
	thief.state = Sim.WALK
	thief.t = 0.0
	dash = Vector2.INF
	under = -1.0
	_thief_to = Vector2.INF
	_thief_cd = 0.0

## Sát thương thật sự lên Kẻ Tha Đồ. Hết mỗi phần máu thì nó lao vào ống gần nhất, lúc đó không bắn được.
func thief_hit(s: Sim, z: Sim.Z, dmg: int) -> int:
	if dash != Vector2.INF:
		return 0
	var low := int(thief_hp * (lives - 1) / Tuning.THIEF_LIVES)
	if lives <= 1 or z.hp - dmg > low:
		return dmg
	for v in s.arena.vents:
		if dash == Vector2.INF or v.distance_to(z.pos) < dash.distance_to(z.pos):
			dash = v
	_thief_flow = s.arena.flow([dash])
	lives -= 1
	Net.send_event(["bolt", z.id])
	return maxi(0, z.hp - maxi(1, low))

## Đang ở dưới ống: miệng ống sắp ra nháy đèn, rồi nó ló lên.
func _burrow(s: Sim, dt: float) -> void:
	if under < 0.0:
		return
	under -= dt
	if under <= 0.0:
		_loose(s, _exit, _left_hp)

func _dive(s: Sim, z: Sim.Z) -> void:
	var from := dash
	var all := s.arena.vents.filter(func(v: Vector2) -> bool: return v != from)
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return s._to_player(a) > s._to_player(b))
	_exit = all.slice(0, 3).pick_random()
	_left_hp = z.hp
	thief = null
	z.hp = 0  # biến mất khỏi sân, không tính là bị hạ
	under = Tuning.THIEF_UNDER
	dash = Vector2.INF
	s.surge += maxi(2, roundi(Tuning.THIEF_CALL * s.crowd()))
	Net.send_event(["dive", z.id, from, _exit, under])

## Kẻ Tha Đồ chạy ngoằn ngoèo tới cửa xa người chơi nhất, đổi hướng khi bị chặn đầu.
func flee(s: Sim, z: Sim.Z, dt: float) -> void:
	_thief_t += dt
	_thief_cd -= dt
	var k := (0.8 if _thief_t > Tuning.THIEF_TIRED else 1.0) * (Tuning.SNARE_SLOW if z.slow > 0.0 else 1.0)
	if dash != Vector2.INF:
		if z.pos.distance_to(dash) < 12.0:
			return _dive(s, z)
		var to := dash if z.pos.distance_to(dash) < 24.0 else s.arena.next_step(_thief_flow, z.pos)
		z.left = to.x < z.pos.x
		z.pos = s.arena.slide(z.pos, (to - z.pos).limit_length(Tuning.THIEF_DASH * dt), 4.0)
		return
	if _thief_to == Vector2.INF or z.pos.distance_to(_thief_to) < 30.0 or _thief_cd <= 0.0 and s._to_player(_thief_to) < 130.0:
		var best := -1e9
		for g in s.arena.gates:
			var far := s._to_player(g) - 0.35 * g.distance_to(z.pos) + randf() * 60.0
			if g.distance_to(z.pos) > 60.0 and far > best:
				best = far
				_thief_to = g
		_thief_cd = 1.2
		_thief_flow = s.arena.flow([_thief_to])
	var way := (s.arena.next_step(_thief_flow, z.pos) - z.pos).normalized()
	z.left = way.x < 0.0
	var weave := way.orthogonal() * sin(_thief_t * 7.0) * 0.95
	z.pos = s.arena.slide(z.pos, (way + weave) * z.speed * k * dt, 4.0)

func thief_dead(s: Sim, at: Vector2) -> void:
	thief = null
	if job == 0 and offer == BOARD and not out:
		_give(s, at)

func _weld(s: Sim, dt: float) -> void:
	for p in s.ps:
		if p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and s._by(p, Arena.BENCH) >= 0:
			p.duty = 0.4
			p.work += dt * 0.8
			weld -= dt
			nag(s, "weld", fits, 1.0 - weld / s.by_team(Tuning.WELD_TIME), s.arena.spots_of(Arena.BENCH)[0])
			break
	if weld <= 0.0:
		weld = 0.0
		if fits < Tuning.FIT_HITS:
			Net.send_event(["welded"])
			return
		job = 2
		Net.send_event(["powered"])
		s.drop(1, s.arena.press + Vector2(-70, 44))
		s.drop(0, s.arena.press + Vector2(70, 44))
		s.spawn_elite(false, true)
		if s.diff == 2 and s.online() > 1:
			s.spawn_elite()
		s.surge += roundi(4 * s.crowd())

## Ghép linh kiện: máy người chơi báo khớp hay lệch.
func fit(s: Sim, p: Sim.P, ok: bool) -> void:
	if job != 1 or weld > 0.0 or s._by(p, Arena.BENCH) < 0 or not s.tap_ok(p):
		return
	if ok:
		fits += 1
	else:
		_mistake(s, p)
	Net.send_event(["fit", p.slot, ok, fits])
	if ok:
		p.duty = 1.0
		weld = s.by_team(Tuning.WELD_TIME)
		s.surge += roundi(Tuning.FIT_N[fits - 1] * s.crowd())

func _mistake(s: Sim, p: Sim.P) -> void:
	if p.hp > Tuning.NEEDLE_SHOCK * 2:
		p.grace = 0.0
		s._hurt(p, Tuning.NEEDLE_SHOCK)
	s.surge += maxi(1, roundi(Tuning.MISTAKE_N * s.crowd()))

func button(s: Sim, p: Sim.P) -> void:
	if job < 2 or press_cd > 0.0 or s._by(p, Arena.BUTTON) < 0:
		return
	press_cd = Tuning.PRESS_CD
	press_t = Tuning.PRESS_TIME
	Net.send_event(["pressing", Tuning.PRESS_TIME])
	for e: Elite in s.elites:  # nó giật mình ngước lên, nên bấm đúng lúc là trúng
		if e.pos.distance_to(s.arena.press) < Tuning.PRESS_ZONE + 8.0:
			if e.prey:
				e.let_go(s, 1.0)
			e.state = Elite.DAZED
			e.t = Tuning.PRESS_TIME + 0.25
			Net.send_event(["bclear"])

func _press(s: Sim) -> void:
	var at := s.arena.press
	Net.send_event(["pressed", at])
	_flatten(s, at, Tuning.PRESS_ZONE, Tuning.STAMP_DMG)
	for e: Elite in s.elites.duplicate():
		if e.pos.distance_to(at) < Tuning.PRESS_ZONE + 8.0:
			e.crush(s)

func _flatten(s: Sim, at: Vector2, r: float, dmg: int) -> void:
	for p in s.ps:
		if p.pos.distance_to(at) < r:
			s._hurt(p, dmg)
	for z in s.zs:
		if z.pos.distance_to(at) < r:
			s.harm(z, 999, -1, 0.0, z.pos)

func _stamps(s: Sim, dt: float) -> void:
	_stamp_t -= dt
	if _stamp_t <= 0.0:
		_stamp_t = Tuning.STAMP_GAP / s.arena.stamps.size()
		_stamp_i = (_stamp_i + 2) % s.arena.stamps.size()
		var at := s.arena.stamps[_stamp_i]
		_stamping.append([Tuning.STAMP_WARN, at])
		Net.send_event(["btel", 3, at, Vector2(Tuning.STAMP_RADIUS, 0), Tuning.STAMP_WARN])
	for x: Array in _stamping.duplicate():
		x[0] -= dt
		if x[0] <= 0.0:
			_stamping.erase(x)
			Net.send_fx(["stamp", x[1]])
			_flatten(s, x[1], Tuning.STAMP_RADIUS, Tuning.STAMP_DMG)
			for e: Elite in s.elites.duplicate():
				if e.pos.distance_to(x[1]) < Tuning.STAMP_RADIUS:
					e.hit(s, e.hp_max * 0.05)

func elite_dead(s: Sim, at: Vector2) -> void:
	if s.round_no == 2 and job == 2 and not s.elites.any(func(e: Elite) -> bool: return e.red):
		job = 3
		s.drop(6, at)

func card(s: Sim) -> void:
	s.sweep(s.arena.lift.get_center())
	s._round_cleared()

# ---------- Tầng 3 ----------
func wave_time(s: Sim) -> float:
	return Dev.num("hold", roundf(Tuning.WAVE_TIME[wave] * s.by_team(Tuning.HOLD_TIME_K)))

func _engine(s: Sim, dt: float) -> void:
	s._repair(dt)
	if lull > 0.0:
		lull -= dt
		if lull <= 0.0:
			lull = 0.0
			Net.send_event(["wave", wave + 1])
		return
	s.hold -= dt
	var length := wave_time(s)
	var done := 1.0 - s.hold / length
	s._spawn_t -= dt
	var k: Array = Tuning.WAVES[wave]
	if s._spawn_t <= 0.0 and s.zs.size() < int(s.alive_cap * k[0]):
		s._spawn_t = Tuning.HOLD_GAP[2] / s.by_team(Tuning.HOLD_K) / Tuning.DIFF_COUNT[s.diff] * k[1]
		s._spawn_at_gate()
	var plan: Array = Tuning.OVERLOAD_AT[clampi(s.online() - 1, 0, 3)][wave]
	if over <= 0.0 and _overs < plan.size() and done >= plan[_overs]:
		_overs += 1
		overload(s, wave == 2 and _overs == plan.size() and s.online() >= Tuning.TWIN_FROM)
	if over > 0.0:
		_vent(s, dt)
	if s.phase != Sim.PLAY:
		return
	if wave == 2 and not _final_done and s.hold <= s.by_team(Tuning.FINALE):
		_final_done = true
		for i in 2 if s.diff == 2 and s.online() > 1 else 1:
			s.spawn_elite(true)
		s.surge += roundi(Tuning.FINALE_N * s.crowd())
	if s.hold > 0.0 or over > 0.0:  # đang quá tải thì phải xả áp xong mới hết đợt
		return
	if wave < 2:
		wave += 1
		_overs = 0
		lull = Tuning.LULL
		s.hold = wave_time(s)
		s.sweep(Arena.GEN)  # máy phóng điện dọn sân, để 10 giây nghỉ đúng là nghỉ
		for i in 2 if s.online() > 2 else 1:  # tiếp tế để đội chia nhau trước đợt sau
			s.drop(1, Arena.GEN + Vector2(-60 + i * 120, 62))
			s.drop(0, Arena.GEN + Vector2(60 - i * 120, -62))
		Net.send_event(["lull", wave])
		return
	s.sweep(Arena.GEN)  # máy nạp đủ điện, phóng sạch zombie
	s._round_cleared()

## twin: hai van cùng sáng, đội phải tách ra.
func overload(s: Sim, twin := false) -> void:
	over = Tuning.OVERLOAD_TIME
	vent = 0.0
	vent2 = 0.0
	valve = (_last_valve + randi_range(1, 3)) % 4 if _last_valve >= 0 else randi() % 4  # không sáng lại van vừa rồi
	valve2 = (valve + randi_range(1, 3)) % 4 if twin else -1
	_last_valve = valve
	s.surge += roundi(Tuning.VALVE_N * s.crowd() * (1.5 if twin else 1.0))
	Net.send_event(["over", valve, valve2])

func _turning(s: Sim, i: int, dt: float) -> float:
	for p in s.ps:
		if p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and i >= 0 and s._by(p, Arena.VALVE) == i:
			p.duty = 0.4
			p.work += dt * 1.2
			return dt
	return 0.0

func _vent(s: Sim, dt: float) -> void:
	over -= dt
	var need := s.by_team(Tuning.VENT_NEED)
	vent += _turning(s, valve, dt)
	vent2 += _turning(s, valve2, dt)
	for v: Array in [[valve, vent], [valve2, vent2]]:
		if v[0] >= 0:
			nag(s, "valve", wave * 100 + _overs * 10 + v[0], v[1] / need, s.arena.spots_of(Arena.VALVE)[v[0]])
	if valve >= 0 and vent >= need:
		valve = -1
	if valve2 >= 0 and vent2 >= need:
		valve2 = -1
	if valve < 0 and valve2 < 0:
		over = -1.0
		Net.send_event(["vented"])
	elif over <= 0.0:
		over = -1.0
		Net.send_event(["blown"])
		s._hit_gen(s.gen.hp_max * Tuning.OVERLOAD_HURT / s.by_team(Tuning.GEN_TAKEN_K))
		for p in s.ps:
			if s.arena.gen_dist(p.pos) < 3.2:
				s._hurt(p, 25)

# ---------- Tầng 4 ----------
## Một mình: một tờ giấy đủ 4 số. Từ 2 người: hai nửa ở hai phòng khác nhau.
func _scatter(s: Sim) -> void:
	var all := range(s.arena.notes.size())
	all.shuffle()
	for i: int in all:
		if papers.is_empty() or papers.size() < 2 and s.online() > 1 and s.arena.note_room[i] != s.arena.note_room[papers[0]]:
			papers.append(i)

func _search(s: Sim, dt: float) -> void:
	_look_t += dt
	for i in papers.size():
		if found & (1 << i):
			continue
		for p in s.ps:
			if p.on and p.state == Sim.NORMAL and p.pos.distance_to(s.arena.notes[papers[i]]) < Tuning.USE_RANGE:
				found |= 1 << i
				p.work += Tuning.WORK_SWITCH * 0.5
				_look_t = minf(_look_t, Tuning.NOTE_HINT * 0.5)
				hint = false
				Net.send_event(["note", p.slot, i, papers.size()])
				break
	if not hint and _look_t > Tuning.NOTE_HINT and found != (1 << papers.size()) - 1:
		hint = true

func _cellar(s: Sim, dt: float) -> void:
	if not opened:
		_search(s, dt)
	var at := s.arena.spots_of(Arena.STATION)
	for i in 2:
		if wiring[i] and not wired[i]:
			_warm(s, i, at[i], dt)
	if wired[0] and wired[1] and s.surge == 0 and s.rush.is_empty() and s.zs.is_empty() and s.elites.is_empty() and s.booms.is_empty():
		s._round_cleared()

func try_code(s: Sim, p: Sim.P, n: int) -> void:
	if opened or s._by(p, Arena.PAD) < 0 or not s.tap_ok(p):
		return
	if n != code:
		_mistake(s, p)
		Net.send_event(["code", p.slot, false])
		return
	opened = true
	p.work += Tuning.WORK_SWITCH
	s.arena.open_bars()
	Net.send_event(["code", p.slot, true])

func wire(s: Sim, p: Sim.P, ok: bool) -> void:
	var i := s._by(p, Arena.STATION)
	if i < 0 or wiring[i] or not opened or not s.tap_ok(p):
		return
	if not ok:
		_mistake(s, p)
		Net.send_event(["wire", p.slot, false, i])
		return
	var second: bool = wiring[0] or wiring[1]
	wiring[i] = true
	p.work += Tuning.WORK_SWITCH
	s.to_spawn = 0 if second else s.to_spawn
	if second:
		_call_guard(s)
	Net.send_event(["wire", p.slot, true, i])

## Vừa chạm vào trạm thứ hai là Kẻ Bọc Giáp ra, để nó tới đúng lúc đội phải giữ vòng sáng.
func _call_guard(s: Sim) -> void:
	if _guard:
		return
	_guard = true
	for i in 2 if s.diff == 2 and s.online() > 1 else 1:
		s.spawn_elite()

## Trạm khởi động: chỉ chạy khi có người trong vòng sáng, và zombie kéo tới suốt lúc đó.
func _warm(s: Sim, i: int, at: Vector2, dt: float) -> void:
	var need := s.by_team(Tuning.WARM_TIME)
	var on := false
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < Tuning.WARM_RING:
			on = true
			p.duty = 0.4
	if on:
		warm[i] += dt / need
	var n: float = Tuning.NOISE[1 if wiring[0] and wiring[1] else 0] * s.crowd() * s.by_team(Tuning.NOISE_K)
	if _burst[i] < Tuning.WARM_BURSTS and warm[i] >= float(_burst[i]) / Tuning.WARM_BURSTS:  # đàn dồn tới, mỗi đợt một hướng
		_burst[i] += 1
		s.rush_from(_burst[i], roundi(n * Tuning.BURST_PART / Tuning.WARM_BURSTS), at)
	_pour_t -= dt
	if _pour_t <= 0.0 and s.zs.size() < s.room():
		_pour_t = need / (n * (1.0 - Tuning.BURST_PART)) * (1.0 if on else 1.6)
		s._spawn_at_gate(-1, true)
	if warm[i] >= 1.0:
		warm[i] = 1.0
		wired[i] = true
		Net.send_event(["online", i])
