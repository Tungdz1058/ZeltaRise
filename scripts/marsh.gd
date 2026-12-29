class_name Marsh
extends Mission
## Nhiệm vụ của bốn phòng ở khu vực 2 (design/1.2-dam-lay-doc.md). Chỉ chạy trên host.
enum { BURST, SHUT, LEAK, ROOT }                 # sự kiện ở mỗi tủ bình lọc
enum { BRING, PURGE, ESCAPE }                    # phòng 1
enum { AWAIT, SAIL, GATE, PLUG, PUMP }           # phòng 2: chờ lên thuyền, đang chạy, mở cổng, nối máy bơm, đang bơm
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
var _clogs := 0
var _pods: Array = []
var _pod_t := 0.0
var _who := -1
var clogs := [Mini.PIPES, Mini.NEEDLE, Mini.PRESS]   # ba lần nghẹt, ba mini game
var _trail := 0.0
# Phòng 2
var dock := 0                                    # đang đỗ hoặc đang tới bến nào
var leg := AWAIT
var leg_t := 0.0
var turn := [0.0, 0.0]
var turning := [0.0, 0.0]
var plug := 0.0
var pump := 0.0
var _from_x := 0.0
var _climb := {}                                 # zombie đang bám mạn thuyền: id: bao lâu
# Phòng 3
var nest := [0.0, 0.0, 0.0]                      # đốt được bao nhiêu giây, âm là đã cháy rụi
var heat := [0.0, 0.0, 0.0]                      # còn bao lâu thì vỏ liền lại
var _nest_calls := [0, 0, 0]
var _nest_t := 4.0
var _keg_t := [0.0, 0.0]
var shells := [[], [], []]                       # mắt nhầy còn sống của từng ổ: còn con nào thì vỏ còn khép
var _shut_at := [1, 1, 1]                        # lần khép vỏ tiếp theo
var _lash_t := 3.0
var _slime_t := 5.0
var stabs: Array = []                            # rễ sắp đâm lên: [thời gian, vị trí, bán kính, sát thương]
var boss_t := -1.0
var risen := false                               # Kẻ Tái Sinh đã ra
# Phòng 4
var live: Array[int] = []                        # ba trụ còn sửa được
var tasks := [WIRES, HAND, STAND]
var lit := [false, false, false]
var work := [0.0, 0.0, 0.0]
var busy := [0.0, 0.0, 0.0]
var _hint_t := 0.0
var _rooted := -1                                # trụ đang bị rễ quấn
var hunter: Reviver                              # con đang rình trong khói
# Chung
enum { NONE, SWALLOW, SLIME }
var fate := NONE                                 # sự kiện của phòng này
var fate_t := 0.0
var fog := []                                    # Khói nuốt phòng: [tâm, còn báo trước bao lâu, còn bao lâu]
var need_slime := 0
var owed := 0                                    # đã hạ mấy Kẻ Nhầy
var tars := 0
var _tar_t := Tuning.TAR_FIRST

func _init(s: Sim) -> void:
	super(s)
	events.shuffle()
	if Dev.has("event"):  # thử riêng một sự cố ở cả ba tủ
		events.fill(int(Dev.num("event")))
	tasks.shuffle()
	clogs.shuffle()
	tars = s.by_team(Tuning.TARS) if s.round_no < 10 else 0
	if s.online() == 1:   # một mình thì ổ chỉ khép vỏ một lần
		_shut_at = [2, 2, 2]
	if s.round_no == 7:   # quanh thuyền ít chỗ đứng, khó dụ nó lại gần thùng
		tars = maxi(0, tars - 2)
	var may: Array = {6: [SWALLOW, SLIME], 7: [SLIME], 8: [SWALLOW]}.get(s.round_no, [])   # phòng 3, 4 đã có Kẻ Tái Sinh; phòng 2, 4 đã có khói và nước
	if may.size() > 0 and randf() < Tuning.EVENT_ODDS:
		fate = may.pick_random()
		fate_t = randf_range(Tuning.SWALLOW_AT[0], Tuning.SWALLOW_AT[1])
	if Dev.has("fate"):
		fate = int(Dev.num("fate"))
		fate_t = 8.0
	need_slime = roundi(s.by_team(Tuning.DEBT) * (1.5 if s.round_no == 7 else 1.0))   # trên thuyền khó tránh Kẻ Nhầy hơn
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
			s.arena.flood = true
			_from_x = s.arena.gen_at.x
			leg_t = 20.0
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
	return {"events": events, "live": live, "tasks": tasks, "clogs": clogs, "debt": [owed, need_slime] if fate == SLIME else [], "fog": fog.duplicate()}

func step(s: Sim, dt: float) -> void:
	if plain:
		return super(s, dt)
	_pester(s, dt)
	_fates(s, dt)
	_tars(s, dt)
	_stabs(s, dt)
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
			o[5] = int(_ring_r())
			o[6] = int(_smoke(s))
			o[7] = ceili(maxf(0.0, shut_t))
		7:
			o[0] = dock | (16 if leg == SAIL else 0) | (64 if turning[0] > 0.0 else 0) | (128 if turning[1] > 0.0 else 0)
			o[1] = ceili(clampf(leg_t, 0.0, 255.0))
			o[6] = leg
			o[7] = int(clampf(pump / Tuning.PUMP_TIME if leg == PUMP else plug / Tuning.PLUG_NEED, 0.0, 1.0) * 255.0)
			o.encode_u16(2, int(s.arena.gen_at.x * 16.0))
			for i in 2:
				o[4 + i] = int(clampf(turn[i] / s.by_team(Tuning.WHEEL_NEED), 0.0, 1.0) * 255.0)
		8:
			for i in 3:
				o[i] = 255 if nest[i] < 0.0 else int(clampf(nest[i] / s.by_team(Tuning.NEST_NEED), 0.0, 1.0) * 250.0)
				if heat[i] > 0.0:
					o[3] |= 1 << i
				if shells[i].size() > 0:
					o[5] |= 1 << i
			o[4] = burnt() | (16 if risen else 0)
		9:
			for i in 3:
				o[i] = 255 if lit[i] else int(clampf(work[i], 0.0, 1.0) * 250.0)
				if busy[i] > 0.0:
					o[3] |= 1 << i
			o[4] = lights() | (16 if risen else 0) | (32 if _flicker() else 0) | (64 if hunter else 0)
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
	return s.round_no == 6 and (here >= 0 and events[here] in [BURST, SHUT] or stage != BRING) or risen or not fog.is_empty()

func toxic(s: Sim, p: Sim.P) -> float:
	if not fog.is_empty() and fog[1] <= 0.0 and p.pos.distance_to(fog[0]) > s.by_team(Tuning.SWALLOW_R):
		return Tuning.SWALLOW_TOX
	match s.round_no:
		6:
			var k := 0.0
			if p.pos.distance_to(s.arena.lift.get_center()) < _smoke(s) * 0.92:
				k = 1.0
			if loose and p.carry and events[here] == LEAK:
				k = maxf(k, s.by_team(Tuning.LEAKY) * Tuning.TOX_FILL)
			if here >= 0 and not loose and events[here] == BURST:
				var d := p.pos.distance_to(s.arena.spots_of(Arena.LOCKER)[here])
				if d > _ring_r() and d < Tuning.BURST_SMOKE:
					k = maxf(k, Tuning.BURST_TOX)
			return k
		9:
			return 0.0 if clear_air(s, p.pos) else Tuning.FOG_TOX
	return 0.0

## Phòng 4: chỗ này có được đèn lọc hay trụ điện nào giữ sạch không.
func clear_air(s: Sim, at: Vector2) -> bool:
	if lights() >= Tuning.PYLONS or at.distance_to(s.arena.entry.get_center()) < 90.0:
		return true
	for i in 3:
		if lit[i] and at.distance_to(s.arena.spots_of(Arena.PYLON)[live[i]]) < Tuning.PYLON_RADIUS:
			return true
	var r: float = s.by_team(Tuning.LAMP_RADIUS) * (Tuning.FLICKER if _flicker() else 1.0)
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
			for k in maxi(2, roundi(5.0 * s.crowd())):
				s.spawn(_front(s, at) + Vector2(randf_range(40, 70) * (1 if k % 2 else -1), 0) + (_front(s, at) - at) * 2.0, 0)
			_horde(s, Tuning.EVENT_N * 1.1)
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

## Vỡ ống: vòng khí sạch thu nhỏ dần.
func _ring_r() -> float:
	return lerpf(Tuning.BURST_RADIUS, Tuning.BURST_END, clampf(bar, 0.0, 1.0)) if here >= 0 and events[here] == BURST else 0.0

func _filters(s: Sim, dt: float) -> void:
	if stage == PURGE:
		return _purge(s, dt)
	if here < 0:
		return
	var at := s.arena.spots_of(Arena.LOCKER)[here]
	match events[here]:
		BURST:
			if not loose:
				if s.ps.any(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < _ring_r()):
					bar += dt / Tuning.BURST_TIME
					for p in s.ps:
						if p.pos.distance_to(at) < _ring_r():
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
	if events[here] == LEAK:   # bình rò để lại vệt khói phía sau người cầm
		_trail -= dt
		for p in s.ps:
			if p.carry and _trail <= 0.0 and p.going.length() > 15.0:
				_trail = Tuning.TRAIL_GAP
				s.haz.cloud(p.pos - p.going.normalized() * 30.0, 21.0, 4.0, 1.0, Hazard.TRAIL)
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
	if _outside(s, here) == 0:  # không còn ai ở ngoài để quay
		shut_t = minf(shut_t, Tuning.SHUT_TIME[0])
	if bar >= 1.0 or shut_t <= 0.0:
		shut_t = 0.0
		s.arena.hatch(here, false)
		Net.send_event(["hatch", here, false])

## Kết quả mini game của khu vực 2 do máy người chơi báo. turn_crank: một nhịp quay tay, còn lại là cả mini game.
func puzzle(s: Sim, p: Sim.P, turn_crank: bool, good: bool) -> void:
	if turn_crank:
		if s.round_no == 6 and here >= 0 and events[here] == SHUT and shut_t > 0.0 and s._by(p, Arena.CRANK) == here and s._tick - p.shocked > 12:
			p.shocked = s._tick
			p.duty = 1.0
			p.work += 1.0 if good else 0.0
			bar = maxf(0.0, bar + (1.0 if good else -0.5) / s.by_team(Tuning.CRANK_NEED))
			nag(s, "crank", here, bar, s.arena.spots_of(Arena.CRANK)[here])
			if not good:
				s.nerve.gain(-3.0)
			Net.send_fx(["cranked", good, s.arena.spots_of(Arena.CRANK)[here]])
		return
	if not s.tap_ok(p):
		return
	if s.round_no == 6 and clog >= 0 and s._by(p, Arena.PURIFIER) == 0:
		p.duty = 1.0
		Net.send_event(["puzzle", p.slot, good])
		if good:
			clog = -1
			p.work += Tuning.WORK_SWITCH
			Net.send_event(["vented"])
		else:   # khói tràn vào lại
			left = minf(Tuning.PURGE_TIME, left + Tuning.RELAPSE)
			_horde(s, Tuning.MISTAKE_N)
			var sink := s.arena.spots_of(Arena.PURIFIER)[0]
			s.haz.cloud(sink + Vector2(0, 26), 58.0, 5.0, 1.0, Hazard.SPORE)
	elif s.round_no == 7 and leg == GATE and dock >= 2 and s._by(p, Arena.WHEEL) / 2 == dock - 1:
		p.duty = 1.0
		Net.send_event(["puzzle", p.slot, good])
		if good:
			p.work += Tuning.WORK_SWITCH
			_open_gate(s)
		else:
			_mistake(s, p)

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
		Net.send_event(["clog", clog])
	if clog < 0:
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
## Nước lúc nào cũng cao, cả đội sống trên thuyền. Máy bơm duy nhất nằm trên thuyền: qua ba cổng, tới cuối hồ thì nối nó
## và giữ 30 giây để rút nước, cửa ra mới lộ. Zombie lội được và trèo lên từ mọi phía.
func aboard(s: Sim, at: Vector2) -> bool:
	return s.arena.gen_dist(at) < 1.0

func _all_aboard(s: Sim) -> bool:
	return s.ps.all(func(p: Sim.P) -> bool: return not p.on or p.state == Sim.OUT or aboard(s, p.pos))

func _go(s: Sim) -> void:
	dock += 1
	leg = SAIL
	leg_t = Tuning.SAIL_TIME * (0.6 if dock == 1 else 1.0)
	_from_x = s.arena.gen_at.x
	Net.send_event(["leg", leg, dock])

func _open_gate(s: Sim) -> void:
	s.arena.hatch(dock - 1, false)
	turn = [0.0, 0.0]
	leg = AWAIT
	leg_t = Tuning.BOARD_WAIT
	Net.send_event(["hatch", dock - 1, false])
	Net.send_event(["gateopen"])
	_horde(s, Tuning.BOAT_WAVE * 0.7)

func _boat(s: Sim, dt: float) -> void:
	for i in 2:
		turning[i] = maxf(0.0, turning[i] - dt)
	s.arena.supply = s.arena.gen_at + Vector2(0, 8)
	match leg:
		AWAIT:
			leg_t -= dt
			if _all_aboard(s) or leg_t <= 0.0:
				_go(s)
		SAIL:
			leg_t -= dt
			_sail(s)
		GATE:
			if dock == 1:
				_wheels(s, dt)
		PLUG:
			_plug(s, dt)
		PUMP:
			_pump(s, dt)
	if s.phase != Sim.PLAY:
		return
	_repair_boat(s, dt)
	_climbers(s, dt)
	if leg == GATE:
		leg_t = fmod(leg_t + dt, Tuning.BOAT_WAVES + s.by_team(Tuning.BOAT_LULL))
	if leg != GATE or leg_t < Tuning.BOAT_WAVES:
		s._spawn_t -= dt
	var k := s.crowd()
	var hot := 0 if leg in [AWAIT, SAIL] else 2 if leg == PUMP else 1
	var ease_: float = s.by_team(Tuning.BOAT_EASE)
	var cap := int(s.alive_cap * [0.6, 0.95, 1.2][hot] / ease_) + 2
	if s._spawn_t <= 0.0 and s.zs.size() < cap and s.breath <= 0.0:
		s._spawn_t = Tuning.BOAT_GAP[hot] / k * ease_
		s._spawn_at_gate(-1, randf() < 0.6)
		s.zs[-1].siege = randf() < Tuning.BOAT_SIEGE

## Thuyền chạy tới bến kế tiếp. Ai và con gì đang ở trên thuyền thì trôi theo; phần của người chơi do máy họ tự tính.
func _sail(s: Sim) -> void:
	var to := s.arena.docks[dock]
	var length := Tuning.SAIL_TIME * (0.6 if dock == 1 else 1.0)
	var k := smoothstep(0.0, 1.0, clampf(1.0 - leg_t / length, 0.0, 1.0))
	var was := s.arena.gen_at.x
	var next := to if leg_t <= 0.0 else lerpf(_from_x, to, k)
	for z in s.zs:
		if aboard(s, z.pos):
			z.pos.x += next - was
	for d: Array in s.drops.values():
		if aboard(s, d[1]):
			d[1].x += next - was
	s.arena.gen_at.x = next
	s.gen.pos = s.arena.gen_at
	if s._tick % 15 == 0 or leg_t <= 0.0:
		s.gen.flow = s.arena.flow([s.arena.gen_at])
	if leg_t > 0.0:
		return
	leg = PLUG if dock == s.arena.docks.size() - 1 else GATE
	leg_t = 0.0
	Net.send_event(["leg", leg, dock])
	_horde(s, Tuning.BOAT_WAVE)
	s.drop(0, s.arena.gen_at + Vector2(-26, 6))
	if dock in [2, 4]:
		s.drop(1, s.arena.gen_at + Vector2(26, 6))

## Zombie phải bám mạn thuyền một lúc mới trèo lên được, đó là lúc bắn nó rơi xuống.
func _climbers(s: Sim, dt: float) -> void:
	for z in s.zs:
		var d := s.arena.gen_dist(z.pos)
		if d < 0.8 or d > 1.12 or z.hid:
			if d > 1.12:
				_climb.erase(z.id)
			continue
		var held: float = _climb.get(z.id, 0.0)
		if held >= Tuning.CLIMB:
			continue
		_climb[z.id] = held + dt
		if held == 0.0:
			Net.send_fx(["climb", z.id])
		var out := (z.pos - s.arena.gen_at) / Arena.BOAT_SIZE   # giữ nó ở ngoài mạn
		z.pos = s.arena.gen_at + out.normalized() * 1.06 * Arena.BOAT_SIZE
	if s._tick % 600 == 0:
		var ids := s.zs.map(func(z: Sim.Z) -> int: return z.id)
		for id: int in _climb.keys():
			if not id in ids:
				_climb.erase(id)

func _repair_boat(s: Sim, dt: float) -> void:
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.jolt <= 0.0 and p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and s.arena.gen_dist(p.pos) < 0.95:
			var d := s._nearest_down(p)
			if d and d.pos.distance_to(p.pos) < Tuning.REVIVE_RANGE or s.gen.hp >= s.gen.hp_max or p.gash > 0.0 or leg == PLUG:
				continue
			var add: float = Tuning.BOAT_FIX * dt * (Tuning.FIX_KENZA if p.chr == Skills.KENZA else 1.0)
			p.duty = 0.4
			p.work += add * Tuning.WORK_FIX
			s.gen.hp = minf(s.gen.hp_max, s.gen.hp + add)
			return

## Cổng 1: giữ kim ở vùng xanh. Từ 3 người thì hai người giữ hai kim cùng lúc. Máy người chơi chỉ báo "đang dùng" khi kim ở vùng xanh.
func _wheels(s: Sim, dt: float) -> void:
	var need: float = s.by_team(Tuning.WHEEL_NEED)
	var both := s.online() >= Tuning.WHEEL_BOTH
	for i in 2:
		var by := _hands(s, Arena.WHEEL, i)
		if by.size() > 0:
			turning[i] = 0.3
			by[0].duty = 0.4
			by[0].work += dt
	if both and (turning[0] > 0.0) != (turning[1] > 0.0):
		return
	for i in 2:
		if turning[i] > 0.0:
			turn[i] = minf(need, turn[i] + dt)
			nag(s, "wheel", i, turn[i] / need, s.arena.spots_of(Arena.WHEEL)[i])
	if turn[0] >= need and turn[1] >= need or not both and turn[0] + turn[1] >= need:   # ít người: kim nào cũng được, cộng dồn
		_open_gate(s)

func _plug(s: Sim, dt: float) -> void:
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.jolt <= 0.0 and p.flags & Sim.F_USE and not p.flags & (Sim.F_MOVE | Sim.F_ROLL) and aboard(s, p.pos):
			p.duty = 0.4
			plug += dt
			if plug >= Tuning.PLUG_NEED:
				leg = PUMP
				p.work += Tuning.WORK_SWITCH
				Net.send_event(["leg", leg, dock])
				Net.send_event(["siren", s.arena.gen_at])
				_horde(s, Tuning.BOAT_WAVE)
			return

## Bơm chạy thì nước rút dần. Trên thuyền không còn ai thì bơm đứng yên.
func _pump(s: Sim, dt: float) -> void:
	if not s.ps.any(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL and aboard(s, p.pos)):
		return
	var was := pump
	pump += dt
	if int(was / 10.0) != int(pump / 10.0):
		s.rush_from(1 + randi() % 3, roundi(Tuning.BOAT_WAVE * 0.7 * s.crowd()), s.arena.gen_at)
	if pump >= Tuning.PUMP_TIME:
		s.arena.flood = false
		Net.send_event(["siphon"])
		s.sweep(s.arena.gen_at)
		s._round_cleared()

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
		if shells[i].size() > 0:
			_shell(s, i)
		elif s.haz.hot(at, 14.0):
			heat[i] = Tuning.NEST_COOL
			_scorch(s, i, dt, need)
		elif heat[i] <= 0.0 and nest[i] > 0.0:
			nest[i] = maxf(0.0, nest[i] - dt * s.by_team(Tuning.NEST_HEAL))
	_fight_back(s, dt)
	_nest_t -= dt
	if _nest_t <= 0.0 and burnt() < Tuning.NESTS:
		_nest_t = Tuning.NEST_GAP / s.crowd() * 1.36
		var i := _near_nest(s)
		if s.zs.size() < s.alive_cap and i >= 0:
			s.spawn(s.arena.nests[i] + Vector2(0, 24), 2 if randf() < 0.12 else -1)
			Net.send_fx(["birth", i])
	if burnt() == Tuning.NESTS and boss_t < 0.0 and fog.is_empty():
		boss_t = s.by_team(Tuning.REV_WAIT)
		wiring = [true, true]  # hết ổ thì zombie thôi lai rai
		s.to_spawn = 0
		s.drop(1, s.arena.supply + Vector2(-20, 0))
		if s.online() > 1:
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

## Ổ khép vỏ: các mắt nhầy trồi ra quanh nó, bắn vỡ hết thì vỏ mở lại.
func _shell(s: Sim, i: int) -> void:
	shells[i] = shells[i].filter(func(o: Hazard.Prop) -> bool: return o.hp > 0.0)
	if shells[i].is_empty():
		heat[i] = Tuning.NEST_COOL
		Net.send_event(["nestopen", i])
		s.haz.flame(s, s.arena.nests[i], -1, 30.0, Tuning.NEST_FLARE)   # vỏ nứt ra thì lửa bên trong bùng lại, khỏi đi lấy thùng khác

func _close_shell(s: Sim, i: int) -> void:
	_shut_at[i] += 1
	var n: int = s.by_team(Tuning.NEST_EYES)
	for k in n:
		var at := s.arena.nests[i] + Vector2.from_angle(TAU * k / n + 0.5 + i) * Vector2(38, 27)
		if not s.arena.is_solid(at.x, at.y):
			shells[i].append(s.haz.add_prop(Hazard.EYE, at, Tuning.EYE_HP * Tuning.DIFF_BOSS[s.diff]))
	if shells[i].size() > 0:
		Net.send_event(["nestshut", i])

## Ổ gần người chơi nhất chống trả: rễ quật quanh nó, và phun nhầy vào người đang đốt.
func _fight_back(s: Sim, dt: float) -> void:
	_lash_t -= dt
	_slime_t -= dt
	if burnt() == Tuning.NESTS or _lash_t > 0.0 and _slime_t > 0.0:
		return
	var i := _near_nest(s)
	if i < 0:
		return
	var at := s.arena.nests[i]
	var near := s.ps.filter(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < Tuning.LASH_NEAR)
	if _lash_t <= 0.0:
		_lash_t = 1.0
		if near.size() > 0:
			_lash_t = s.by_team(Tuning.LASH_CD) * Tuning.DIFF_QUICK[s.diff]
			var p: Sim.P = near.pick_random()
			for k in 2 if s.online() < 3 else 3:
				stab(s, p.pos + p.going * 0.3 * k + (Vector2.ZERO if k == 0 else Vector2.from_angle(randf() * TAU) * 24.0), Tuning.LASH_WARN + k * 0.2, Tuning.LASH_RADIUS, Tuning.LASH_DMG)
	if _slime_t <= 0.0:
		_slime_t = 1.0
		var far := s.ps.filter(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < Tuning.NEST_NEAR)
		if far.size() > 0 and heat[i] > 0.0:
			_slime_t = Tuning.NEST_SPIT_CD * Tuning.DIFF_QUICK[s.diff]
			var p: Sim.P = far.pick_random()
			var time := 0.45 + p.pos.distance_to(at) / Tuning.SPIT_SPEED
			s.spits.append([time, p.pos, false, 3])
			Net.send_event(["spit", at - Vector2(0, 20), p.pos, time, true, 3])

func _scorch(s: Sim, i: int, sec: float, need: float) -> void:
	if s._to_player(s.arena.nests[i]) > Tuning.NEST_NEAR or shells[i].size() > 0:   # châm lửa rồi bỏ chạy thì không cháy
		return
	nest[i] += sec
	if _shut_at[i] < 3 and nest[i] >= need * _shut_at[i] / 3.0:
		nest[i] = need * _shut_at[i] / 3.0
		return _close_shell(s, i)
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
		if burnt() in [1, 2] and s.online() > 1:
			s.drop(1, _front(s, s.arena.nests[i]) + Vector2(0, 12))
		for p in s.ps:
			if p.pos.distance_to(s.arena.nests[i]) < 200.0:
				p.work += Tuning.WORK_SWITCH

func shot(s: Sim, b: Sim.B) -> bool:
	if s.round_no != 8:
		return false
	for i in 3:
		if nest[i] >= 0.0 and s.arena.nests[i].distance_to(b.pos) < 17.0:
			if b.gun == Items.FLAME and shells[i].is_empty():
				heat[i] = Tuning.NEST_COOL
				_scorch(s, i, Tuning.G_DELAY[Items.FLAME] * 0.8, s.by_team(Tuning.NEST_NEED))
			else:
				Net.send_fx(["nesthit", i])
			return true
	return false

func elite_dead(s: Sim, at: Vector2) -> void:
	if risen and s.elites.is_empty() and s.round_no >= 8 and (s.round_no == 8 or lights() == Tuning.PYLONS):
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
	if i == _rooted and _pods.size() > 0:
		return Net.send_event(["nope", p.slot, "Rễ còn quấn kín bảng điện. Bắn hết túi bào tử đã"])
	Net.send_event(["wire", p.slot, true, live[i]])
	_light(s, i)

func wire_open(s: Sim, p: Sim.P) -> void:
	var i := pylon(s, p)
	if s.round_no == 9 and i >= 0 and not lit[i]:
		busy[i] = 0.5
		_wake(s, i)

## Trụ đầu tiên đang được sửa: đèn lọc chập chờn, vòng sạch co lại.
func _flicker() -> bool:
	return lights() == 0 and (busy[0] > 0.0 or busy[1] > 0.0 or busy[2] > 0.0)

## Lần đầu có người đụng vào trụ: tiếng động gọi đàn tới. Trụ thứ hai thì rễ và túi bào tử trồi lên quấn kín.
func _wake(s: Sim, i: int) -> void:
	if lights() == 1 and _rooted < 0:
		_rooted = i
		var at := s.arena.spots_of(Arena.PYLON)[live[i]]
		for k in s.by_team(Tuning.PODS):
			for j in 40:
				var to := at + Vector2.from_angle(randf() * TAU) * randf_range(34.0, 84.0)
				if not s.arena.blocked(to.x, to.y, 7.0) and s.arena.sees(_front(s, at), to) and not _pods.any(func(o: Hazard.Prop) -> bool: return o.pos.distance_to(to) < 24.0):
					_pods.append(s.haz.add_prop(Hazard.POD, to, Tuning.POD_HP * Tuning.DIFF_BOSS[s.diff]))
					break
		_pod_t = 2.0
		Net.send_event(["rooted", live[i]])
	if work[i] <= 0.0:
		work[i] = 0.001
		_hint_t = 0.0
		s.rush_from(1 + randi() % 3, roundi(Tuning.PYLON_N * 0.55 * s.crowd()), s.arena.spots_of(Arena.PYLON)[live[i]])

## Kẻ Tái Sinh rình trong khói từ lúc trụ thứ nhất sáng, lâu lâu mới đánh một đòn. Đủ ba trụ thì khói tan và nó đánh thật.
func _loose_hunter(s: Sim) -> void:
	hunter = s.spawn_elite()
	hunter.hp_max *= Tuning.REV_HUNT
	hunter.hp = hunter.hp_max
	hunter.lives = 0
	hunter.stalk = true
	Net.send_event(["stalk", hunter.id])

func _pylons(s: Sim, dt: float) -> void:
	_pods = _pods.filter(func(o: Hazard.Prop) -> bool: return o.hp > 0.0)
	if risen:
		return
	if lights() == Tuning.PYLONS:
		if boss_t < 0.0:
			boss_t = 4.0
			wiring = [true, true]
			s.to_spawn = 0
			for p in s.ps:
				p.carry = false
			for id: int in s.drops.keys():
				if s.drops[id][0] == 5:
					s.drops.erase(id)
					Net.send_event(["take", id, -1, 5])
			s.drop(1, s.arena.supply + Vector2(-20, 0))
			s.drop(0, s.arena.supply + Vector2(20, 0))
		boss_t -= dt
		if boss_t <= 0.0:
			risen = true
			if hunter == null:
				_loose_hunter(s)
			hunter.stalk = false
			Net.send_event(["hunt", hunter.id])
			_horde(s, Tuning.PYLON_N * 0.6)
		return
	_pod_t -= dt
	if _rooted >= 0 and not lit[_rooted] and _pods.size() > 0 and _pod_t <= 0.0:
		_pod_t = 3.6 * Tuning.DIFF_QUICK[s.diff]
		var o: Hazard.Prop = _pods.pick_random()
		var to := o.pos
		for p in s.ps:
			if p.on and p.state == Sim.NORMAL and p.pos.distance_to(o.pos) < 170.0 and (to == o.pos or p.duty > 0.0):
				to = p.pos
		if to != o.pos:
			s.spits.append([0.9, to, false, 3])
			Net.send_event(["spit", o.pos, to, 0.9, true, 3])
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
		work[i] += dt / need * (Tuning.ROOTED if i == _rooted and _pods.size() > 0 else 1.0)
		nag(s, "pylon", i, work[i], at)
		if work[i] >= 1.0:
			_light(s, i)

func _light(s: Sim, i: int) -> void:
	lit[i] = true
	_hint_t = 0.0
	Net.send_event(["online", live[i]])
	for o: Hazard.Prop in _pods if i == _rooted else []:
		s.haz.drop_prop(o)
	if lights() == 1:
		_loose_hunter(s)
		s.alive_cap = maxi(3, roundi(s.alive_cap * Tuning.STALK_CROWD))
	if lights() < Tuning.PYLONS:
		_horde(s, Tuning.PYLON_N * 0.45)
	else:
		Net.send_event(["clearair"])

# ---------- Rễ đâm, dùng chung cho ổ và Kẻ Tái Sinh ----------
func stab(s: Sim, at: Vector2, wait: float, r: float, dmg: int) -> void:
	stabs.append([wait, at, r, dmg])
	Net.send_event(["btel", 11, at, Vector2(r, 1), wait])

func _stabs(s: Sim, dt: float) -> void:
	for x: Array in stabs.duplicate():
		x[0] -= dt
		if x[0] > 0.0:
			continue
		stabs.erase(x)
		Net.send_event(["eroot", x[1], x[2]])
		for p in s.ps:
			if p.pos.distance_to(x[1]) < x[2]:
				s._hurt(p, x[3])

# ---------- Kẻ Bọc Nhựa: từng con một, lúc nào cũng có thùng dầu ở gần ----------
func _tars(s: Sim, dt: float) -> void:
	if tars <= 0 or risen or s.phase != Sim.PLAY:
		return
	if s.zs.any(func(z: Sim.Z) -> bool: return z.kind == 10):
		_tar_t = Tuning.TAR_GAP
		return
	_tar_t -= dt
	if _tar_t > 0.0 or s.breath > 0.0:
		return
	tars -= 1
	s._spawn_at_gate(10, true)
	spare_keg(s)
	Net.send_event(["tar", s.zs[-1].id])

## Không có thùng dầu còn nguyên quanh đội thì đặt thêm một thùng.
func spare_keg(s: Sim) -> void:
	var who := s.ps.filter(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL)
	if who.is_empty():
		return
	var mid: Vector2 = who.pick_random().pos
	if s.haz.props.any(func(o: Hazard.Prop) -> bool: return o.kind == Hazard.BARREL and o.gone <= 0.0 and o.pos.distance_to(mid) < 210.0 and s.arena.sees(mid, o.pos)):
		return
	for r: float in [115.0, 95.0, 135.0, 80.0]:
		for k in 12:
			var at := mid + Vector2.from_angle(TAU * k / 12.0 + r) * r
			if not s.arena.blocked(at.x, at.y, 8.0) and s.arena.sees(mid, at) and s._to_player(at) > 70.0 and (s.round_no != 7 or s.arena.gen_dist(at) > 2.0):
				s.haz.add_prop(Hazard.BARREL, at, Tuning.BARREL_HP).once = true
				return

# ---------- Sự kiện chung ----------
func _fates(s: Sim, dt: float) -> void:
	if fog.size() > 0:
		if fog[1] > 0.0:
			fog[1] -= dt
			if fog[1] <= 0.0:
				Net.send_event(["swallowed"])
				_four_sides(s, fog[0])
		else:
			fog[2] -= dt
			if fog[2] <= 0.0:
				fog = []
				Net.send_event(["swallow", Vector2.ZERO, 0.0, 0.0])
		return
	if fate != SWALLOW or s.phase != Sim.PLAY:
		return
	fate_t -= dt
	if fate_t > 0.0 or busy_air(s) or s.breath > 0.0 or here >= 0 or s.ps.any(func(p: Sim.P) -> bool: return p.on and p.state == Sim.DOWNED):
		return
	fate = NONE
	fog = [_clean_spot(s), Tuning.SWALLOW_WARN, Tuning.SWALLOW_TIME]
	Net.send_event(["swallow", fog[0], fog[1], fog[2]])

## Vòng sạch: chỗ thoáng cách đội vừa đủ để chạy tới trong lúc báo trước.
func _clean_spot(s: Sim) -> Vector2:
	var mid := Vector2.ZERO
	var n := 0
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL:
			mid += p.pos
			n += 1
	mid /= maxi(1, n)
	var way := s.arena.flow([mid])
	for k in 60:
		var at := mid + Vector2.from_angle(randf() * TAU) * randf_range(60.0, 190.0)
		if Rect2(110, 130, s.arena.span * Arena.T - 220, Arena.H * Arena.T - 240).has_point(at) and not s.arena.blocked(at.x, at.y, 14.0) and way[s.arena.cell(at)] < 18:
			return at
	return s.arena.supply

func _four_sides(s: Sim, at: Vector2) -> void:
	var each := maxi(2, roundi(Tuning.SWALLOW_N * s.crowd() / 4.0))
	for k in 4:
		var best := Vector2.INF
		for g in s._open_gates():
			if absf(angle_difference((g - at).angle(), k * PI / 2.0)) < PI / 4.0 + 0.2 and (best == Vector2.INF or g.distance_to(at) < best.distance_to(at)):
				best = g
		for i in each if best != Vector2.INF else 0:
			s.rush.append(best)

## Nợ nhầy: hạ đủ Kẻ Nhầy thì con mẹ tới, bọc lớp nhầy chặn hết đạn cho tới khi bị đốt.
func slain(s: Sim, z: Sim.Z) -> void:
	if fate != SLIME or z.kind != 7 or s.phase != Sim.PLAY:
		return
	owed += 1
	Net.send_event(["debt", owed, need_slime])
	if owed < need_slime:
		return
	fate = NONE
	var e: Reviver = s.spawn_elite()
	e.make_weak()
	e.thick = true
	spare_keg(s)
	Net.send_event(["paid", e.id])
