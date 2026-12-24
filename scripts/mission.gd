class_name Mission
extends RefCounted
## Nhiệm vụ của tầng 1 tới 4 (design/0.6-nhiem-vu-va-mc.md). Chỉ chạy trên host.
## Boss có luật riêng ở brute.gd.
var plain := false        # chỉ cần diệt hết zombie, dùng cho bài kiểm tra
# Tầng 1
var loud := 0             # cầu dao hú còi
var call_t := -1.0        # chờ thang máy, âm là chưa gọi
var ambush: Array[Vector2] = []
# Tầng 2
var job := 0              # 0 mang linh kiện, 1 ghép, 2 Kẻ bọc thép, 3 lấy thẻ
var parts_in := 0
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
var _over_done := false
var _final_done := false
var _length := 1.0
# Tầng 4
var code := 0
var opened := false
var wired := [false, false]

func _init(s: Sim) -> void:
	loud = randi() % 3
	_flip_t = Tuning.BELT_FLIP
	_length = maxf(1.0, s.hold)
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
	elif s.round_no == 2:
		for g: Array in s.arena.part_spots:
			s._place(5, g.pick_random())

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
		2:
			o[0] = job
			o[1] = parts_in
			o[2] = fits | (Tuning.FIT_HITS << 4)
			o[3] = int(maxf(0.0, press_cd) / Tuning.PRESS_CD * 255.0)
			o[4] = 1 if s.arena.belt_dir > 0 else 0
		3:
			o[0] = wave
			o[1] = ceili(maxf(0.0, over))
			o[2] = int(clampf(vent / s.by_team(Tuning.VENT_NEED), 0.0, 1.0) * 255.0)
			o[3] = ceili(lull)
		4:
			o[0] = 1 if opened else 0
			o[1] = 1 if wired[0] else 0
			o[2] = 1 if wired[1] else 0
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
	if call_t < 0.0:
		if s.switches.all(func(x: float) -> bool: return x >= 1.0):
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
	var bench := s.arena.spots_of(Arena.BENCH)[0]
	for p in s.ps:
		if not p.carry:
			continue
		if not p.on or p.state != Sim.NORMAL:
			drop_part(s, p)
		elif p.pos.distance_to(bench) < Tuning.USE_RANGE + 6.0:
			p.carry = false
			p.work += Tuning.WORK_SWITCH
			parts_in += 1
			Net.send_event(["part", p.slot, parts_in])
			if parts_in >= Tuning.PARTS and job == 0:
				job = 1
				s.mc("fit")

func drop_part(s: Sim, p: Sim.P) -> void:
	if p.carry:
		p.carry = false
		s.drop(5, p.pos)

## Ghép linh kiện: máy người chơi báo khớp hay lệch.
func fit(s: Sim, p: Sim.P, ok: bool) -> void:
	if job != 1 or s._by(p, Arena.BENCH) < 0 or not s.tap_ok(p):
		return
	if ok:
		fits += 1
	else:
		_mistake(s, p)
	Net.send_event(["fit", p.slot, ok, fits])
	if fits >= Tuning.FIT_HITS:
		job = 2
		p.work += Tuning.WORK_SWITCH
		for i in 2 if s.diff == 2 and s.online() > 1 else 1:
			s.spawn_elite()
		s.surge += roundi(6 * s.crowd())
		s.mc("elite2")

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

func _press(s: Sim) -> void:
	var at := s.arena.press
	Net.send_event(["pressed", at])
	_flatten(s, at, Tuning.PRESS_ZONE, Tuning.STAMP_DMG)
	for e: Elite in s.elites.duplicate():
		if e.pos.distance_to(at) < Tuning.PRESS_ZONE:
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
	if s.round_no == 2 and s.elites.is_empty() and job == 2:
		job = 3
		s.drop(6, at)
		s.mc("card")

func card(s: Sim) -> void:
	s.sweep(s.arena.lift.get_center())
	s._round_cleared()

# ---------- Tầng 3 ----------
func _engine(s: Sim, dt: float) -> void:
	s._repair(dt)
	s.hold -= dt
	var done := 1.0 - s.hold / _length
	var w := clampi(int(done * 3.0), 0, 2)
	if w != wave:
		wave = w
		lull = Tuning.LULL
		Net.send_event(["wave", wave + 1])
		s.mc("wave%d" % (wave + 1))
	lull = maxf(0.0, lull - dt)
	s._spawn_t -= dt
	var k: Array = Tuning.WAVES[wave]
	if lull <= 0.0 and s._spawn_t <= 0.0 and s.zs.size() < int(s.alive_cap * k[0]):
		s._spawn_t = Tuning.HOLD_GAP[2] / s.by_team(Tuning.HOLD_K) / Tuning.DIFF_COUNT[s.diff] * k[1]
		s._spawn_at_gate()
	if not _over_done and done >= Tuning.OVERLOAD_AT:
		_over_done = true
		over = Tuning.OVERLOAD_TIME
		vent = 0.0
		Net.send_event(["over"])
		s.mc("over")
	if over > 0.0:
		over -= dt
		if vent >= s.by_team(Tuning.VENT_NEED):
			over = -1.0
			Net.send_event(["vented"])
		elif over <= 0.0:
			Net.send_event(["blown"])
			s._hit_gen(s.gen.hp_max * Tuning.OVERLOAD_HURT / s.by_team(Tuning.GEN_TAKEN_K))
			for p in s.ps:
				if s.arena.gen_dist(p.pos) < 3.2:
					s._hurt(p, 25)
	if s.phase != Sim.PLAY:
		return
	if not _final_done and s.hold <= Tuning.FINALE:
		_final_done = true
		for i in 2 if s.diff == 2 and s.online() > 1 else 1:
			s.spawn_elite(true)
		s.surge += roundi(Tuning.FINALE_N * s.crowd())
		s.mc("elite3")
	if s.hold <= 0.0:  # máy nạp đủ điện, phóng sạch zombie
		s.sweep(Arena.GEN)
		s._round_cleared()

# ---------- Tầng 4 ----------
func _cellar(s: Sim, _dt: float) -> void:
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
	if i < 0 or wired[i] or not opened or not s.tap_ok(p):
		return
	if not ok:
		_mistake(s, p)
		Net.send_event(["wire", p.slot, false, i])
		return
	var second: bool = wired[0] or wired[1]
	wired[i] = true
	p.work += Tuning.WORK_SWITCH
	s.surge += roundi(Tuning.NOISE[1 if second else 0] * s.crowd())
	s.to_spawn = 0 if second else s.to_spawn
	if second and s.diff == 2:
		s.spawn_elite()
	Net.send_event(["wire", p.slot, true, i])
	s.mc("noise2" if second else "noise1")
