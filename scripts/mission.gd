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
# Tầng 2
var job := 0              # 0 mang linh kiện, 1 ghép, 2 Kẻ bọc thép, 3 lấy thẻ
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
var vent := 0.0
var valve := -1           # van đang sáng
var _overs := 0           # đã quá tải mấy lần trong đợt này
var _final_done := false
# Tầng 4
var code := 0
var opened := false
var wiring := [false, false]  # đã nối dây, đang khởi động
var wired := [false, false]   # trạm đã chạy hẳn
var warm := [0.0, 0.0]
var _pour_t := 0.0

func _init(s: Sim) -> void:
	loud = randi() % 3
	_flip_t = Tuning.BELT_FLIP
	order.shuffle()
	if s.round_no == 3:
		s.hold = wave_time(s)
	code = randi_range(1000, 9999)
	while str(code).contains("0"):  # chỉ dùng phím 1 tới 9
		code = randi_range(1000, 9999)
	if s.round_no == 1:
		var all: Array = s.arena.boxes.duplicate()
		all.shuffle()
		for b: Array in all:
			var at := Vector2((b[0] + 2) * 16, (b[1] + 2) * 16 + 9)
			if ambush.size() < Tuning.AMBUSHES and at.distance_to(s.arena.entry.get_center()) > 190.0 and not s.arena.blocked(at.x, at.y, 5.0):
				ambush.append(at)

func step(s: Sim, dt: float) -> void:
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
		4:
			o[0] = 1 if opened else 0
			for i in 2:
				o[1 + i] = 2 if wired[i] else 1 if wiring[i] else 0
				o[3 + i] = int(warm[i] * 255.0)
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
			s.mc("call")
		return
	call_t -= dt
	s._spawn_t -= dt
	if s._spawn_t <= 0.0 and s.zs.size() < int(Tuning.ROUND_ALIVE[0] * s.crowd() * 1.4) + 3:
		s._spawn_t = lerpf(Tuning.CALL_GAP[1], Tuning.CALL_GAP[0], call_t / Tuning.CALL_TIME) / s.crowd()
		s._spawn_at_gate(-1, true)
	if call_t <= 0.0:
		s.sweep(s.arena.lift.get_center())
		s._round_cleared()

func switched(s: Sim, i: int) -> void:
	if i == loud and not plain:
		s.surge += roundi(Tuning.SIREN * s.crowd())
		siren_t = Tuning.SIREN_LEAD  # thang máy chờ cho đợt này diễn ra trọn vẹn
		Net.send_event(["siren", s.arena.spots_of(Arena.SWITCH)[i]])
		s.mc("siren")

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
				s.mc("fit")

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
			s.mc(["cage", "gear", "board"][offer])
		return
	if out:
		return
	match offer:
		CAGE:
			_cage(s, dt)
		GEAR:
			_gear(s, dt)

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

## Người chơi chụp bánh răng đang trôi.
func catch_gear(s: Sim, p: Sim.P) -> bool:
	if job != 0 or offer != GEAR or out or p.pos.distance_to(gear) > Tuning.USE_RANGE + 12.0:
		return false
	out = true
	carried(s, p)
	return true

func carried(s: Sim, p: Sim.P) -> void:
	p.carry = true
	p.duty = 0.4
	if fetched:
		return
	fetched = true
	s.surge += roundi(Tuning.FETCH_N[mini(parts_in, 2)] * s.crowd())
	s.mc("carry%d" % (parts_in + 1))

func _run_thief(s: Sim) -> void:
	var all := s._open_gates().duplicate()
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return s._to_player(a) > s._to_player(b))
	s.spawn(all[0], 5)
	thief = s.zs[-1]
	thief.hp = int(s.by_team(Tuning.THIEF_HP) * Tuning.DIFF_BOSS[s.diff])
	thief.speed = s.by_team(Tuning.THIEF_SPEED) * Tuning.DIFF_SPEED[s.diff]
	thief.state = Sim.WALK
	thief.t = 0.0

## Zombie tha đồ chạy tới cửa xa người chơi nhất, đổi hướng khi bị chặn đầu.
func flee(s: Sim, z: Sim.Z, dt: float) -> void:
	_thief_t += dt
	_thief_cd -= dt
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
	var k := (0.75 if _thief_t > Tuning.THIEF_TIRED else 1.0) * (Tuning.SNARE_SLOW if z.slow > 0.0 else 1.0)
	z.pos = s.arena.slide(z.pos, way * z.speed * k * dt, 4.0)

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
		s.mc("elite2")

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
		s.mc("card")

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
		s.gen.hp = minf(s.gen.hp_max, s.gen.hp + s.gen.hp_max * Tuning.LULL_HEAL / Tuning.LULL * dt)
		if lull <= 0.0:
			lull = 0.0
			Net.send_event(["wave", wave + 1])
			s.mc("wave%d" % (wave + 1))
		return
	s.hold -= dt
	var length := wave_time(s)
	var done := 1.0 - s.hold / length
	s._spawn_t -= dt
	var k: Array = Tuning.WAVES[wave]
	if s._spawn_t <= 0.0 and s.zs.size() < int(s.alive_cap * k[0]):
		s._spawn_t = Tuning.HOLD_GAP[2] / s.by_team(Tuning.HOLD_K) / Tuning.DIFF_COUNT[s.diff] * k[1]
		s._spawn_at_gate()
	var plan: Array = Tuning.OVERLOAD_AT[wave]
	if over <= 0.0 and _overs < plan.size() and done >= plan[_overs]:
		_overs += 1
		overload(s)
	if over > 0.0:
		_vent(s, dt)
	if s.phase != Sim.PLAY:
		return
	if wave == 2 and not _final_done and s.hold <= Tuning.FINALE:
		_final_done = true
		for i in 2 if s.diff == 2 and s.online() > 1 else 1:
			s.spawn_elite(true)
		s.surge += roundi(Tuning.FINALE_N * s.crowd())
		s.mc("elite3")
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
		s.mc("lull%d" % wave)
		return
	s.sweep(Arena.GEN)  # máy nạp đủ điện, phóng sạch zombie
	s._round_cleared()

func overload(s: Sim) -> void:
	over = Tuning.OVERLOAD_TIME
	vent = 0.0
	valve = (valve + randi_range(1, 3)) % 4 if valve >= 0 else randi() % 4  # không sáng lại van vừa rồi
	s.surge += roundi(Tuning.VALVE_N * s.crowd())
	Net.send_event(["over", valve])
	s.mc("over")

func _vent(s: Sim, dt: float) -> void:
	over -= dt
	for p in s.ps:
		if p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and s._by(p, Arena.VALVE) == valve:
			vent += dt
			p.duty = 0.4
			p.work += dt * 1.2
			break
	if vent >= s.by_team(Tuning.VENT_NEED):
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
func _cellar(s: Sim, dt: float) -> void:
	var at := s.arena.spots_of(Arena.STATION)
	for i in 2:
		if wiring[i] and not wired[i]:
			_warm(s, i, at[i], dt)
	if wired[0] and wired[1] and s.surge == 0 and s.zs.is_empty() and s.elites.is_empty() and s.booms.is_empty():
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
	s.mc("gate")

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
		s.spawn_elite()
		if s.diff == 2 and s.online() > 1:
			s.spawn_elite()
	Net.send_event(["wire", p.slot, true, i])
	s.mc("noise2" if second else "noise1")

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
	_pour_t -= dt
	if _pour_t <= 0.0 and s.zs.size() < Tuning.MAX_Z:
		var n: float = Tuning.NOISE[1 if wiring[0] and wiring[1] else 0] * s.crowd() * s.by_team(Tuning.NOISE_K)
		_pour_t = need / n * (1.0 if on else 2.5)
		s._spawn_at_gate(-1, true)
	if warm[i] >= 1.0:
		warm[i] = 1.0
		wired[i] = true
		Net.send_event(["online", i])
		s.mc("on2" if wired[0] and wired[1] else "on1")
