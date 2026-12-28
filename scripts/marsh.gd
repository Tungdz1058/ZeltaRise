class_name Marsh
extends Mission
## Nhiệm vụ của bốn phòng ở khu vực 2 (design/1.2-dam-lay-doc.md). Chỉ chạy trên host.
enum { BURST, SHUT, LEAK, ROOT }                 # sự kiện ở mỗi tủ bình lọc
enum { BRING, PURGE, ESCAPE }                    # phòng 1
enum { DRY, HIGH }                               # phòng 2: nước cạn, nước lên
enum { WIRES, HAND, STAND }                      # việc ở mỗi trụ điện

# Phòng 1
var events := [BURST, SHUT, LEAK, ROOT]          # tủ thứ i gặp sự kiện nào, xáo mỗi ván
var taken := [false, false, false]
var here := -1                                   # tủ đang có sự kiện
var bar := 0.0                                   # sự kiện làm được tới đâu
var shut_t := 0.0
var loose := false                               # bình đã ra khỏi tủ, đang chờ mang về
var filters := 0
var stage := BRING
var left := 0.0
var clog := -1
var unclog := 0.0
var _clogs := 0
var _pods: Array = []
var _pod_t := 0.0
var _who := -1
# Phòng 2
var dock := 0
var tide := HIGH
var tide_t := 0.0
var turn := [0.0, 0.0]
var turning := [0.0, 0.0]
var gate_open := false
var _warned := false
var _from_x := 0.0
# Phòng 3
var nest := [0.0, 0.0, 0.0]                      # đốt được bao nhiêu giây, âm là đã cháy rụi
var heat := [0.0, 0.0, 0.0]                      # còn bao lâu thì vỏ liền lại
var _nest_calls := [0, 0, 0]
var _nest_t := 4.0
var _keg_t := [0.0, 0.0]
var boss_t := -1.0
var risen := false                               # Kẻ Tái Sinh đã ra
# Phòng 4
var live: Array[int] = []                        # ba trụ còn sửa được
var tasks := [WIRES, HAND, STAND]
var lit := [false, false, false]
var work := [0.0, 0.0, 0.0]
var busy := [0.0, 0.0, 0.0]
var _hint_t := 0.0

func _init(s: Sim) -> void:
	super(s)
	events.shuffle()
	if Dev.has("event"):  # thử riêng một sự cố ở cả ba tủ
		events.fill(int(Dev.num("event")))
	tasks.shuffle()
	match s.round_no:
		6:
			for i in 3:  # tủ nào sập cửa thì phải có người ở ngoài, một mình vẫn tự mở được
				s.arena.hatch(i, false)
		7:
			call_t = 0.0  # phòng này tự thả zombie theo con nước
			s.gen_on = true
			s.gen.hp_max = Tuning.BOAT_HP * s.bank.gen_hp() / Tuning.GEN_HP  # nâng cấp máy phát điện thì thuyền cũng dày hơn
			s.gen.hp = s.gen.hp_max
			s.gen.pos = s.arena.gen_at
			_rise(s, true)
		8:
			for i in s.arena.kegs.size():
				_put_keg(s, i)
		9:
			var all := range(s.arena.spots_of(Arena.PYLON).size())
			all.shuffle()
			for i in Tuning.PYLONS:
				live.append(all[i])
			s.drop(5, s.arena.entry.get_center() + Vector2(0, 30))

	if Dev.has("rev"):  # thử thẳng Kẻ Tái Sinh
		nest = [-1.0, -1.0, -1.0]
		lit = [true, true, true]

func extra() -> Dictionary:
	return {"events": events, "live": live, "tasks": tasks}

func step(s: Sim, dt: float) -> void:
	if plain:
		return super(s, dt)
	_pester(s, dt)
	for p in s.ps:
		if p.carry:
			p.duty = 0.4
			if not p.on or p.state != Sim.NORMAL:
				drop_part(s, p)
	match s.round_no:
		6:
			_filters(s, dt)
		7:
			_boat(s, dt)
		8:
			_nests(s, dt)
		9:
			_pylons(s, dt)

func aux(s: Sim) -> PackedByteArray:
	var o := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	match s.round_no:
		6:
			o[0] = filters | (here + 1) << 4
			o[1] = int(clampf(bar, 0.0, 1.0) * 255.0)
			o[2] = (1 if taken[0] else 0) | (2 if taken[1] else 0) | (4 if taken[2] else 0) | (8 if loose else 0) | stage << 4
			o[3] = ceili(left)
			o[4] = clog + 1
			o[5] = int(clampf(unclog / Tuning.CLOG_NEED, 0.0, 1.0) * 255.0)
			o[6] = int(_smoke(s))
			o[7] = ceili(maxf(0.0, shut_t))
		7:
			o[0] = dock | (16 if tide == HIGH else 0) | (32 if gate_open else 0) | (64 if turning[0] > 0.0 else 0) | (128 if turning[1] > 0.0 else 0)
			o[1] = ceili(maxf(0.0, tide_t))
			o.encode_u16(2, int(s.arena.gen_at.x * 16.0))
			for i in 2:
				o[4 + i] = int(clampf(turn[i] / s.by_team(Tuning.WHEEL_NEED), 0.0, 1.0) * 255.0)
		8:
			for i in 3:
				o[i] = 255 if nest[i] < 0.0 else int(clampf(nest[i] / s.by_team(Tuning.NEST_NEED), 0.0, 1.0) * 250.0)
				if heat[i] > 0.0:
					o[3] |= 1 << i
			o[4] = burnt() | (16 if risen else 0)
		9:
			for i in 3:
				o[i] = 255 if lit[i] else int(clampf(work[i], 0.0, 1.0) * 250.0)
				if busy[i] > 0.0:
					o[3] |= 1 << i
			o[4] = lights() | (16 if risen else 0)
			o[5] = 1 if _hint_t > Tuning.PYLON_HINT else 0
	return o

# ---------- Chung ----------
## Người đang đứng yên giữ phím dùng ở món đồ thứ i.
func _hands(s: Sim, kind: int, i: int) -> Array[Sim.P]:
	return s.ps.filter(func(p: Sim.P) -> bool: return p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and p.jolt <= 0.0 and s._by(p, kind) == i)

func _horde(s: Sim, n: float) -> void:
	s.surge += maxi(2, roundi(n * s.crowd()))

## Đang bận chuyện khác thì đừng rò khí thêm.
func busy_air(s: Sim) -> bool:
	return s.round_no == 6 and (here >= 0 and events[here] in [BURST, SHUT] or stage != BRING) or risen

func toxic(s: Sim, p: Sim.P) -> float:
	match s.round_no:
		6:
			var k := 0.0
			if p.pos.distance_to(s.arena.lift.get_center()) < _smoke(s) * 0.92:
				k = 1.0
			if loose and p.carry and events[here] == LEAK:
				k = maxf(k, Tuning.LEAKY * Tuning.TOX_FILL)
			if here >= 0 and not loose and events[here] == BURST:
				var d := p.pos.distance_to(s.arena.spots_of(Arena.LOCKER)[here])
				if d > Tuning.BURST_RADIUS and d < Tuning.BURST_SMOKE:
					k = maxf(k, 1.1)
			return k
		9:
			return 0.0 if clear_air(s, p.pos) else 0.8
	return 0.0

## Phòng 4: chỗ này có được đèn lọc hay trụ điện nào giữ sạch không.
func clear_air(s: Sim, at: Vector2) -> bool:
	if lights() >= Tuning.PYLONS or at.distance_to(s.arena.entry.get_center()) < 90.0:
		return true
	for i in 3:
		if lit[i] and at.distance_to(s.arena.spots_of(Arena.PYLON)[live[i]]) < Tuning.PYLON_RADIUS:
			return true
	var r: float = s.by_team(Tuning.LAMP_RADIUS)
	for q in s.ps:
		if q.carry and q.pos.distance_to(at) < r:
			return true
	for d: Array in s.drops.values():
		if d[0] == 5 and d[1].distance_to(at) < r:
			return true
	return false

func carried(s: Sim, p: Sim.P) -> void:
	p.carry = true
	p.duty = 0.4
	if s.round_no == 6 and loose and not fetched:
		fetched = true
		_horde(s, Tuning.EVENT_N * (1.0 if events[here] == LEAK else 0.6))

# ---------- Phòng 1: Trạm kiểm soát ----------
func open_locker(s: Sim, p: Sim.P) -> void:
	var i := s._by(p, Arena.LOCKER)
	if s.round_no != 6 or i < 0 or here >= 0 or taken[i] or stage != BRING:
		return
	here = i
	taken[i] = true
	bar = 0.0
	loose = false
	fetched = false
	_who = p.slot
	p.work += Tuning.WORK_SWITCH * 0.5
	var at := s.arena.spots_of(Arena.LOCKER)[i]
	Net.send_event(["case", i, events[i]])
	match events[i]:
		BURST:
			_horde(s, Tuning.EVENT_N * 0.6)
		SHUT:
			shut_t = Tuning.SHUT_TIME[0] if _outside(s, i) == 0 else s.by_team(Tuning.SHUT_TIME)
			_clear_hatch(s, i)
			s.arena.hatch(i, true)
			Net.send_event(["hatch", i, true])
			_free(s, at)
			for k in maxi(1, roundi(2.5 * s.crowd())):
				s.spawn(_front(s, at) + Vector2(randf_range(40, 70) * (1 if k % 2 else -1), 0) + (_front(s, at) - at) * 2.0, 0)
			_horde(s, Tuning.EVENT_N * 0.6)
		LEAK:
			_free(s, at)
		ROOT:
			var eye := _front(s, at)
			for k in s.by_team(Tuning.PODS):
				var to := eye
				for j in 60:
					to = eye + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 96.0)
					if s.arena.sees(eye, to) and not s.arena.blocked(to.x, to.y, 7.0) and not _pods.any(func(o: Hazard.Prop) -> bool: return o.pos.distance_to(to) < 26.0):
						break
				_pods.append(s.haz.add_prop(Hazard.POD, to, Tuning.POD_HP * Tuning.DIFF_BOSS[s.diff]))
			_pod_t = 2.0
			_horde(s, Tuning.EVENT_N * 0.5)

## Không ai, kể cả zombie, được đứng ngay ô cửa lúc nó sập.
func _clear_hatch(s: Sim, i: int) -> void:
	var c: int = s.arena.hatches[i][0][1]
	var at := s.arena.cell_pos(c)
	var inside := (s.arena.spots_of(Arena.LOCKER)[i] - at).normalized()
	for p in s.ps:
		if absf(p.pos.x - at.x) < 32.0 and absf(p.pos.y - at.y) < 15.0:
			p.pos = at + Vector2(0, signf(inside.y) * 22.0)
			p.epoch = (p.epoch + 1) % 256
			Net.send_event(["place", p.slot, p.pos, p.epoch, true])
	for z in s.zs:
		if absf(z.pos.x - at.x) < 32.0 and absf(z.pos.y - at.y) < 13.0:
			z.pos = at - Vector2(0, signf(inside.y) * 20.0)

## Có mấy người còn đứng được ở ngoài nhà kho thứ i.
func _outside(s: Sim, i: int) -> int:
	return s.ps.filter(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL and not _inside(s, i, p.pos)).size()

func _inside(s: Sim, i: int, at: Vector2) -> bool:
	return Rect2(Vector2(s.arena.rooms[i].position) * 16.0, Vector2(s.arena.rooms[i].size) * 16.0).has_point(at)

func _free(s: Sim, at: Vector2) -> void:
	loose = true
	s.drop(5, _front(s, at))

## Chỗ trống ngay trước tủ.
func _front(s: Sim, at: Vector2) -> Vector2:
	return at + Vector2(0, -20 if s.arena.is_solid(at.x, at.y + 20) else 20)

func _smoke(_s: Sim) -> float:
	return Tuning.PURGE_FOG * (1.0 if stage == BRING else clampf(left / Tuning.PURGE_TIME, 0.0, 1.0))

func _filters(s: Sim, dt: float) -> void:
	if stage == PURGE:
		return _purge(s, dt)
	if here < 0:
		return
	var at := s.arena.spots_of(Arena.LOCKER)[here]
	match events[here]:
		BURST:
			if not loose:
				if s.ps.any(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < Tuning.BURST_RADIUS):
					bar += dt / Tuning.BURST_TIME
					for p in s.ps:
						if p.pos.distance_to(at) < Tuning.BURST_RADIUS:
							p.duty = maxf(p.duty, 0.2)
				nag(s, "burst", here, bar, at)
				if bar >= 1.0:
					_free(s, at)
					Net.send_event(["cased", here])
		SHUT:
			_shut(s, dt)
		ROOT:
			if not loose:
				_roots(s, at, dt)
	if not loose:
		return
	var sink := s.arena.spots_of(Arena.PURIFIER)[0]
	for p in s.ps:
		if p.carry and p.on and p.state == Sim.NORMAL and p.pos.distance_to(sink) < Tuning.USE_RANGE + 6.0:
			p.carry = false
			p.work += Tuning.WORK_SWITCH
			filters += 1
			here = -1
			loose = false
			Net.send_event(["part", p.slot, filters])
			if filters >= Tuning.BOTTLES:
				stage = PURGE
				left = Tuning.PURGE_TIME
				call_t = 0.0
				s.to_spawn = 0
				s._spawn_t = 2.5
				s.drop(1, sink + Vector2(-34, 22))
				for k in 2:
					s.drop(0, sink + Vector2(20 + k * 18, 22))
				Net.send_event(["siren", sink])
				Net.send_event(["purge"])
			return

func _shut(s: Sim, dt: float) -> void:
	if shut_t <= 0.0:
		return
	shut_t -= dt
	var outside := _hands(s, Arena.CRANK, here)
	if outside.size() > 0:
		outside[0].duty = 0.4
		outside[0].work += dt
		bar += dt / s.by_team(Tuning.CRANK_NEED)
		nag(s, "crank", here, bar, s.arena.spots_of(Arena.CRANK)[here])
	if _outside(s, here) == 0:  # không còn ai ở ngoài để quay
		shut_t = minf(shut_t, Tuning.SHUT_TIME[0])
	if bar >= 1.0 or shut_t <= 0.0:
		shut_t = 0.0
		s.arena.hatch(here, false)
		Net.send_event(["hatch", here, false])

func _roots(s: Sim, at: Vector2, dt: float) -> void:
	_pods = _pods.filter(func(o: Hazard.Prop) -> bool: return o.hp > 0.0)
	var cutter := _hands(s, Arena.LOCKER, here)
	if cutter.size() > 0:
		cutter[0].duty = 0.4
		cutter[0].work += dt
		bar += dt / s.by_team(Tuning.ROOT_NEED) * (0.35 if _pods.size() > 0 else 1.0)
		nag(s, "root", here, bar, at)
	_pod_t -= dt
	if _pod_t <= 0.0 and _pods.size() > 0:  # túi bào tử phun về phía người đang cắt
		_pod_t = 3.4 * Tuning.DIFF_QUICK[s.diff]
		var o: Hazard.Prop = _pods.pick_random()
		var to: Vector2 = cutter[0].pos if cutter.size() > 0 else at + Vector2(randf_range(-30, 30), 24)
		s.spits.append([0.9, to, false, 3])
		Net.send_event(["spit", o.pos, to, 0.9, true, 3])
	if bar >= 1.0:
		for o: Hazard.Prop in _pods:
			s.haz.drop_prop(o)
		_pods.clear()
		_free(s, at)
		Net.send_event(["cased", here])

func _purge(s: Sim, dt: float) -> void:
	var sink := s.arena.spots_of(Arena.PURIFIER)[0]
	if clog < 0 and _clogs < Tuning.CLOG_AT.size() and left <= Tuning.CLOG_AT[_clogs]:
		_clogs += 1
		clog = _clogs - 1
		unclog = 0.0
		Net.send_event(["clog", clog])
	if clog >= 0:
		var by := _hands(s, Arena.PURIFIER, 0)
		if by.size() > 0:
			by[0].duty = 0.4
			by[0].work += dt
			unclog += dt
			if unclog >= Tuning.CLOG_NEED:
				clog = -1
				Net.send_event(["vented"])
	else:
		left -= dt
	s._spawn_t -= dt * (0.45 if clog >= 0 else 1.0)  # đồng hồ đứng yên thì quái cũng tới thưa hơn
	var k := s.crowd()
	if s._spawn_t <= 0.0 and s.zs.size() < int(Tuning.ROUND_ALIVE[5] * k) + 2:
		s._spawn_t = lerpf(Tuning.PURGE_GAP[1], Tuning.PURGE_GAP[0], left / Tuning.PURGE_TIME) / k
		_side += 1
		if _side % 4 == 0:
			s._spawn_at_gate(-1, true)
		else:
			s.spawn(s.gate_side(_side % 2))
	if left <= 0.0:
		left = 0.0
		stage = ESCAPE
		s.sweep(sink)
		s._round_cleared()

# ---------- Phòng 2: Hồ nước độc ----------
## Bánh xe thứ i (0 hoặc 1) của cổng đang chờ mở.
func wheel(i: int) -> int:
	return (dock - 1) * 2 + i

func _rise(s: Sim, first := false) -> void:
	tide = HIGH
	tide_t = 7.0 if first else Tuning.FLOOD
	_from_x = s.arena.gen_at.x
	if first or gate_open:
		dock += 1
	_warned = false
	s.arena.flood = true
	Net.send_event(["tide", true, tide_t, dock])
	for z in s.zs:  # nước dâng: con nào còn đứng giữa hồ thì chìm, chừa lại một ít
		if s.arena.mire[s.arena.cell(z.pos)] == Arena.WATER and s.arena.gen_dist(z.pos) > 1.6 and z.prey == null and randf() < 0.6:
			s.harm(z, 999, -1, 0.0, z.pos)

func _fall_back(s: Sim) -> void:
	tide = DRY
	tide_t = Tuning.EBB
	gate_open = false
	turn = [turn[0] * Tuning.WHEEL_KEEP, turn[1] * Tuning.WHEEL_KEEP]
	_warned = false
	s.arena.flood = false
	Net.send_event(["tide", false, tide_t, dock])
	_horde(s, Tuning.BOAT_WAVE)
	s._spawn_t = 1.0

func _boat(s: Sim, dt: float) -> void:
	tide_t -= dt
	for i in 2:
		turning[i] = maxf(0.0, turning[i] - dt)
	if tide == HIGH:
		_sail(s)
		if s.phase != Sim.PLAY:
			return
		if tide_t <= 0.0:
			_fall_back(s)
	else:
		_repair_boat(s, dt)
		_wheels(s, dt)
		if tide_t <= Tuning.TIDE_WARN and not _warned:
			_warned = true
			Net.send_event(["tidewarn"])
		if tide_t <= 0.0:
			return _rise(s)
	s._spawn_t -= dt
	var k := s.crowd()
	var cap := int(s.alive_cap * (1.0 if tide == DRY else 0.45)) + 2
	if s._spawn_t <= 0.0 and s.zs.size() < cap and s.breath <= 0.0:
		s._spawn_t = Tuning.BOAT_GAP / k * (1.0 if tide == DRY else 2.0)
		s._spawn_at_gate(-1, randf() < 0.5)
		s.zs[-1].siege = tide == DRY and randf() < Tuning.BOAT_SIEGE

## Thuyền trôi qua cổng đã mở. Ai đứng trên thuyền thì trôi theo, phần đó máy người chơi tự tính.
func _sail(s: Sim) -> void:
	var to := s.arena.docks[dock]
	var length := 7.0 if dock == 1 else Tuning.FLOOD
	var k := smoothstep(0.0, 1.0, clampf((length - tide_t) / (length * 0.75), 0.0, 1.0))
	if s.arena.gen_at.x == to:
		if dock == s.arena.docks.size() - 1:
			s.arena.flood = false
			s.sweep(s.arena.gen_at)
			s._round_cleared()
		return
	s.arena.gen_at.x = to if k >= 1.0 else lerpf(_from_x, to, k)
	s.gen.pos = s.arena.gen_at
	if s._tick % 15 == 0 or k >= 1.0:
		s.gen.flow = s.arena.flow([s.arena.gen_at])

func _repair_boat(s: Sim, dt: float) -> void:
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.jolt <= 0.0 and p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and s.arena.gen_dist(p.pos) < 2.0:
			var d := s._nearest_down(p)
			if d and d.pos.distance_to(p.pos) < Tuning.REVIVE_RANGE or s.gen.hp >= s.gen.hp_max:
				continue
			var add: float = Tuning.BOAT_FIX * dt * (Tuning.FIX_KENZA if p.chr == Skills.KENZA else 1.0)
			p.duty = 0.4
			p.work += add * Tuning.WORK_FIX
			s.gen.hp = minf(s.gen.hp_max, s.gen.hp + add)
			return

func _wheels(s: Sim, dt: float) -> void:
	if gate_open:
		return
	var need: float = s.by_team(Tuning.WHEEL_NEED)
	var both := s.online() >= Tuning.WHEEL_BOTH
	for i in 2:
		var by := _hands(s, Arena.WHEEL, wheel(i))
		if by.size() > 0:
			turning[i] = 0.35
			by[0].duty = 0.4
			by[0].work += dt
	if both and (turning[0] > 0.0) != (turning[1] > 0.0):  # chỉ một bánh quay thì xích trượt, không nhúc nhích
		return
	for i in 2:
		if turning[i] > 0.0:
			turn[i] += dt
			nag(s, "wheel", dock * 10 + i, turn[i] / need, s.arena.spots_of(Arena.WHEEL)[wheel(i)])
	if turn[0] >= need and turn[1] >= need or not both and maxf(turn[0], turn[1]) >= need:
		gate_open = true
		turn = [0.0, 0.0]
		s.arena.hatch(dock - 1, false)
		Net.send_event(["hatch", dock - 1, false])
		tide_t = minf(tide_t, Tuning.EBB_LEFT)

# ---------- Phòng 3: Đầm lầy ----------
func burnt() -> int:
	return nest.filter(func(x: float) -> bool: return x < 0.0).size()

func _put_keg(s: Sim, i: int) -> void:
	s.drop(5, s.arena.kegs[i])

func _nests(s: Sim, dt: float) -> void:
	for i in s.arena.kegs.size():
		if s.drops.values().any(func(d: Array) -> bool: return d[0] == 5 and d[1].distance_to(s.arena.kegs[i]) < 20.0):
			_keg_t[i] = Tuning.KEG_BACK
		else:
			_keg_t[i] -= dt
			if _keg_t[i] <= 0.0:
				_put_keg(s, i)
	for p in s.ps:  # vác tới sát ổ thì đặt xuống, bắn hoặc đốt cho nổ
		if p.carry:
			for i in 3:
				if nest[i] >= 0.0 and p.pos.distance_to(s.arena.nests[i]) < 40.0:
					p.carry = false
					p.work += Tuning.WORK_SWITCH * 0.5
					var o := s.haz.add_prop(Hazard.BARREL, s.arena.nests[i] + (p.pos - s.arena.nests[i]).normalized() * 26.0, Tuning.BARREL_HP * 0.5)
					o.once = true
					Net.send_event(["part", p.slot, i])
					break
	var need: float = s.by_team(Tuning.NEST_NEED)
	for i in 3:
		if nest[i] < 0.0:
			continue
		var at := s.arena.nests[i]
		heat[i] = maxf(0.0, heat[i] - dt)
		if s.haz.hot(at, 14.0):
			heat[i] = Tuning.NEST_COOL
			_scorch(s, i, dt, need)
		elif heat[i] <= 0.0 and nest[i] > 0.0:
			nest[i] = maxf(0.0, nest[i] - dt * Tuning.NEST_HEAL)
	_nest_t -= dt
	if _nest_t <= 0.0 and burnt() < Tuning.NESTS:
		_nest_t = Tuning.NEST_GAP / s.crowd() * 1.36
		var i := _near_nest(s)
		if s.zs.size() < s.alive_cap and i >= 0:
			s.spawn(s.arena.nests[i] + Vector2(0, 24), 2 if randf() < 0.12 else -1)
			Net.send_fx(["birth", i])
	if burnt() == Tuning.NESTS and boss_t < 0.0:
		boss_t = s.by_team(Tuning.REV_WAIT)
		wiring = [true, true]  # hết ổ thì zombie thôi lai rai
		s.to_spawn = 0
		s.drop(1, s.arena.supply + Vector2(-20, 0))
		if s.online() > 2:
			s.drop(1, s.arena.supply + Vector2(-38, 0))
		s.drop(0, s.arena.supply + Vector2(20, 0))
	if boss_t > 0.0:
		boss_t -= dt
		if boss_t <= 0.0:
			boss_t = 0.0
			risen = true
			s.spawn_elite()
			_horde(s, 8 if s.online() > 1 else 5)

## Ổ còn sống gần người chơi nhất: nó đẻ để tự vệ.
func _near_nest(s: Sim) -> int:
	var best := -1
	for i in 3:
		if nest[i] >= 0.0 and (best < 0 or s._to_player(s.arena.nests[i]) < s._to_player(s.arena.nests[best])):
			best = i
	return best

func _scorch(s: Sim, i: int, sec: float, need: float) -> void:
	nest[i] += sec
	if _nest_calls[i] == 0 or _nest_calls[i] == 1 and nest[i] >= need * 0.5 and s.zs.size() < s.alive_cap:  # đang đông thì thôi gọi thêm
		_nest_calls[i] += 1
		s.rush_from(1 + _nest_calls[i], roundi(Tuning.NEST_CALL * 0.5 * s.crowd()), s.arena.nests[i])
		Net.send_event(["nestcry", i])
	if nest[i] >= need:
		nest[i] = -1.0
		heat[i] = 0.0
		Net.send_event(["nestdead", i, burnt()])
		s.breath = Tuning.NEST_REST  # cháy xong một ổ thì được thở
		_nest_t = maxf(_nest_t, Tuning.NEST_REST)
		if burnt() == 2 and s.online() > 1:
			s.drop(1, _front(s, s.arena.nests[i]) + Vector2(0, 12))
		for p in s.ps:
			if p.pos.distance_to(s.arena.nests[i]) < 200.0:
				p.work += Tuning.WORK_SWITCH

func shot(s: Sim, b: Sim.B) -> bool:
	if s.round_no != 8:
		return false
	for i in 3:
		if nest[i] >= 0.0 and s.arena.nests[i].distance_to(b.pos) < 17.0:
			if b.gun == Items.FLAME:
				heat[i] = Tuning.NEST_COOL
				_scorch(s, i, Tuning.G_DELAY[Items.FLAME] * 0.8, s.by_team(Tuning.NEST_NEED))
			else:
				Net.send_fx(["nesthit", i])
			return true
	return false

func elite_dead(s: Sim, at: Vector2) -> void:
	if risen and s.elites.is_empty() and s.round_no >= 8:
		s.sweep(at)
		s._round_cleared()

# ---------- Phòng 4: Trạm nghiên cứu ----------
func lights() -> int:
	return lit.count(true)

## Trụ thứ mấy trong ba trụ sửa được mà người này đang đứng cạnh.
func pylon(s: Sim, p: Sim.P) -> int:
	var i := s._by(p, Arena.PYLON)
	return live.find(i) if i >= 0 else -1

func wire(s: Sim, p: Sim.P, ok: bool) -> void:
	var i := pylon(s, p)
	if s.round_no != 9 or i < 0 or lit[i] or tasks[i] != WIRES or not s.tap_ok(p):
		return
	if not ok:
		_mistake(s, p)
		Net.send_event(["wire", p.slot, false, live[i]])
		return
	Net.send_event(["wire", p.slot, true, live[i]])
	_light(s, i)

func wire_open(s: Sim, p: Sim.P) -> void:
	var i := pylon(s, p)
	if s.round_no == 9 and i >= 0 and not lit[i]:
		busy[i] = 0.5
		_wake(s, i)

## Lần đầu có người đụng vào trụ: tiếng động gọi đàn tới.
func _wake(s: Sim, i: int) -> void:
	if work[i] <= 0.0:
		work[i] = 0.001
		_hint_t = 0.0
		s.rush_from(1 + randi() % 3, roundi(Tuning.PYLON_N * 0.55 * s.crowd()), s.arena.spots_of(Arena.PYLON)[live[i]])

func _pylons(s: Sim, dt: float) -> void:
	if risen:
		return
	if lights() == Tuning.PYLONS:
		if boss_t < 0.0:
			boss_t = 5.0
			wiring = [true, true]
			s.to_spawn = 0
			for p in s.ps:
				p.carry = false
			for id: int in s.drops.keys():
				if s.drops[id][0] == 5:
					s.drops.erase(id)
					Net.send_event(["take", id, -1, 5])
		boss_t -= dt
		if boss_t <= 0.0:
			risen = true
			var e: Reviver = s.spawn_elite()
			e.make_weak()
			_horde(s, Tuning.PYLON_N * 0.7)
		return
	_hint_t += dt
	for i in 3:
		busy[i] = maxf(0.0, busy[i] - dt)
		if lit[i]:
			continue
		var at := s.arena.spots_of(Arena.PYLON)[live[i]]
		var need := 1.0
		var on := false
		if tasks[i] == HAND:
			need = s.by_team(Tuning.HAND_NEED)
			var by := _hands(s, Arena.PYLON, live[i])
			on = by.size() >= (2 if s.online() >= Tuning.HAND_BOTH else 1)
			for p in by:
				p.duty = 0.4
				busy[i] = 0.4
		elif tasks[i] == STAND:
			need = s.by_team(Tuning.STAND_TIME)
			for p in s.ps:
				if p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < Tuning.WARM_RING:
					on = true
					p.duty = maxf(p.duty, 0.4)
		if not on:
			continue
		busy[i] = 0.4
		_wake(s, i)
		work[i] += dt / need
		nag(s, "pylon", i, work[i], at)
		if work[i] >= 1.0:
			_light(s, i)

func _light(s: Sim, i: int) -> void:
	lit[i] = true
	_hint_t = 0.0
	Net.send_event(["online", live[i]])
	if lights() < Tuning.PYLONS:
		_horde(s, Tuning.PYLON_N * 0.45)
	else:
		Net.send_event(["clearair"])
