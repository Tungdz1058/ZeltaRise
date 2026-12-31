class_name Brute
extends RefCounted
## Boss The Furnace Warden. Chỉ chạy trên host. Giai đoạn: design/0.5-tang-va-boss.md. Đòn mới: design/0.8-ky-nang-va-ap-luc.md
## Súng không phá được giáp. Giai đoạn 1: dụ lao vào cột điện. Giai đoạn 2: thả container.
## Giai đoạn 3: hóa điên, mất giáp hoàn toàn.
enum { WALK, SLAM, AIM, CHARGE, DAZED, ROAR, CROUCH, AIR }
const ID := -2         # mã trong vệt báo đòn, để máy khách biết vệt này đi theo Boss

var pos := Vector2.ZERO
var hp := 1.0
var hp_max := 1.0
var armor := 1.0       # 1 đầy, 0.5 nứt, 0 vỡ
var open := 0.0        # còn lộ lõi bao nhiêu giây
var shown := 0         # đã lộ lõi mấy lần
var state := ROAR
var t := 2.4
var dir := Vector2.DOWN
var left := false
var stage := 1
var fury := 0.0        # giai đoạn 3: 0..1, còn nhiều máu thì càng dữ
var slow := 0.0
var goal := Vector2.ZERO
var rocks: Array = []  # đá đang rơi: [thời gian, vị trí]
# Đồ trong sân
var poles: Array[bool] = [true, true]
var refills := 1       # hộp điện hồi cột được mấy lần nữa
var hits := 0          # canh kim trúng mấy lần
var need := 3
var crane_cd := 0.0
var falling := 0.0     # container đang rơi
var _team := 0
var _diff := 0
var _slam_cd := 1.0
var _charge_cd := 3.5
var _rock_cd := 9.0
var _jolt_cd := 0.0
var _trickle := 5.0
var _combo := 0
var _struck := {}
var _flow := PackedInt32Array()
var _tick := 0
var waves: Array = []  # sóng xung kích: [tâm, bán kính, ai đã trúng]
var _leap_cd := 6.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _chain_cd := 6.0
var _chain := 0        # chuỗi 3 đòn: đang ở đòn thứ mấy, 0 là không
var _slams := 0
var _radius := Tuning.BOSS_SLAM_RADIUS
var _burnt := Vector2.INF
var _mark: Sim.P       # cú lao đang nhắm ai
var _lead := 0.0       # và đón đầu bao nhiêu phần
var _locked := true
var _coal_cd := 7.0
var _rain_cd := 14.0
var coals: Array = []  # than đang rơi: [thời gian, vị trí]
var rain: Array = []   # vùng đỏ dưới chân: [thời gian, người, vị trí]
var _prey: Sim.P       # đang dí ai, và được bao lâu
var _prey_t := 0.0
var hyped := 0.0       # khán giả đòi: đánh dồn hơn trong bao lâu

func _init(players: int, at: Vector2, diff := 0) -> void:
	_diff = diff
	_team = clampi(players - 1, 0, 3)
	hp_max = Tuning.BOSS_HP * Tuning.BOSS_FACTOR[_team] * Tuning.DIFF_BOSS[_diff]
	hp = hp_max
	need = Tuning.NEEDLE_HITS[_team]
	pos = at

func step(s: Sim, dt: float) -> void:
	_tick += 1
	_slam_cd -= dt
	_charge_cd -= dt
	_rock_cd -= dt
	_jolt_cd -= dt
	_leap_cd -= dt
	_chain_cd -= dt
	hyped = maxf(0.0, hyped - dt)
	_ripple(s, dt)
	_embers(s, dt)
	crane_cd = maxf(0.0, crane_cd - dt)
	slow = maxf(0.0, slow - dt)
	_fall(s, dt)
	_reinforce(s, dt)
	if falling > 0.0:
		falling -= dt
		if falling <= 0.0:
			_crush(s)
	if open > 0.0 and stage < 3 and state != AIR:
		open -= dt
		if open <= 0.0:
			_close(s)
	t -= dt
	match state:
		WALK:
			_walk(s, dt)
		SLAM:
			if t <= 0.0:
				_land(s)
		AIM:
			_follow(s, dt)
			if t <= 0.0:
				state = CHARGE
				t = Tuning.BOSS_CHARGE_TIME
				_struck.clear()
				Net.send_event(["bcharge"])
		CHARGE:
			_charge(s, dt)
		CROUCH:
			if t <= 0.0:
				_take_off(s)
		AIR:
			pos = _from.lerp(_to, clampf(1.0 - t / _air(), 0.0, 1.0))
			if t <= 0.0:
				_touch_down(s)
		_:
			if t <= 0.0:
				state = WALK

func quick() -> float:
	return [1.0, 0.92, 0.84 - 0.16 * fury][stage - 1] * (Tuning.SHOW_BOSS_K if hyped > 0.0 else 1.0) * lerpf(1.0, Tuning.DIFF_QUICK[_diff], 0.6)

## Đang ra đòn lớn thì Kẻ Bọc Giáp đợi.
func busy() -> bool:
	return state in [AIM, CHARGE, CROUCH, AIR] or _chain > 0

func _pace() -> float:
	return Tuning.BOSS_PACE[_team] * quick()

func _air() -> float:
	return Tuning.BOSS_AIR * Tuning.BOSS_SLOW[_team]

func _speed() -> float:
	return (Tuning.BOSS_SPEED[stage - 1] + Tuning.BOSS_FURY_SPEED * fury) * (0.55 if slow > 0.0 else 1.0)

func _pick(s: Sim) -> Vector2:
	var lure := Skills.lure(s, pos)
	if lure:
		return lure.pos
	var best := Vector2.INF
	if crane_ready():  # giai đoạn 2: tiếng cần cẩu kéo nó về phía người đứng ở cần kéo bên kia ô đánh dấu
		for p in s.ps:
			if s._by(p, Arena.LEVER) >= 0 and p.pos.distance_to(pos) > s.arena.zone.distance_to(p.pos) * 0.6 \
					and Geometry2D.get_closest_point_to_segment(s.arena.zone, pos, p.pos).distance_to(s.arena.zone) < Tuning.ZONE_RADIUS * 1.5:
				return p.pos
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and (best == Vector2.INF or p.pos.distance_squared_to(pos) < best.distance_squared_to(pos)):
			best = p.pos
	if _team > 0 and best != Vector2.INF and (best.distance_to(pos) > Tuning.BOSS_SLAM_AT or _slam_cd > 0.0):
		if _prey == null or not _prey.on or _prey.state != Sim.NORMAL or _prey_t > Tuning.PREY_MAX:
			var was := _prey
			_prey = null
			_prey_t = 0.0
			for p in s.ps:   # người lâu chưa bị đánh nhất
				if p.on and p.state == Sim.NORMAL and p != was and (_prey == null or _due(p) > _due(_prey)):
					_prey = p
			_prey = _prey if _prey else was
		if _prey and _prey.on and _prey.state == Sim.NORMAL:
			return _prey.pos
	return best

## Càng lâu chưa bị đánh và càng gần thì càng dễ bị nhắm.
func _due(p: Sim.P) -> float:
	return minf(p.calm, 40.0) - p.pos.distance_to(pos) * 0.04

func _walk(s: Sim, dt: float) -> void:
	_prey_t += dt
	goal = _pick(s)
	if goal == Vector2.INF:
		return
	var d := goal.distance_to(pos)
	left = goal.x < pos.x
	if d < Tuning.BOSS_SLAM_AT and _slam_cd <= 0.0:
		if stage == 3 and _chain_cd <= 0.0 and _elite_calm(s):
			_chain_cd = Tuning.BOSS_CHAIN_CD * _pace()
			_chain = 1
			return _link()
		_radius = Tuning.BOSS_SLAM_RADIUS
		return _raise(Tuning.BOSS_SLAM_WARN * quick())
	var bait := _baited(s) if _charge_cd <= 0.0 else Vector2.INF
	if bait != Vector2.INF:
		goal = bait
		d = goal.distance_to(pos)
	elif _leap_cd <= 0.0 and _elite_calm(s) and _crouch(s):
		return
	if d > Tuning.BOSS_CHARGE_MIN and d < 420.0 and _charge_cd <= 0.0 and _elite_calm(s) and s.arena.sees_big(pos, goal) and not _fenced(s, goal):
		state = AIM
		t = Tuning.BOSS_CHARGE_WARN * quick()
		dir = (goal - pos).normalized()
		_take_aim(s, goal)
		_burnt = pos
		Net.send_event(["btel", 1, pos, dir * Tuning.BOSS_CHARGE_SPEED * Tuning.BOSS_CHARGE_TIME, t, ID])
		return
	if stage >= 2 and _team == 0 and _rock_cd <= 0.0 and d > 70.0:
		_throw(s)
	if d < 20.0:
		return
	if _tick % 15 == 0 or _flow.is_empty():
		_flow = s.arena.flow([goal], true)
	var to := goal if d < 160.0 and s.arena.sees_big(pos, goal) else s.arena.next_step(_flow, pos, true)
	pos = s.arena.slide_big(pos, (to - pos).normalized() * _speed() * dt)

## Giai đoạn 1: ai đứng sau cột còn điện thì Boss ưu tiên lao vào người đó, để cả đội dụ được dù nó đang đuổi người khác.
func _baited(s: Sim) -> Vector2:
	if stage != 1 or open > 0.0:
		return Vector2.INF
	var at := s.arena.spots_of(Arena.POLE_AT)
	for p in s.ps:
		var d := p.pos.distance_to(pos)
		if not p.on or p.state != Sim.NORMAL or d < Tuning.BOSS_CHARGE_MIN or d > Tuning.BOSS_CHARGE_SPEED * Tuning.BOSS_CHARGE_TIME:
			continue
		for i in at.size():
			if poles[i] and Geometry2D.get_closest_point_to_segment(at[i], pos, p.pos).distance_to(at[i]) < Tuning.POLE_RADIUS * 0.6 and at[i].distance_to(p.pos) < d:
				return p.pos
	return Vector2.INF

## Giai đoạn 3: có cột điện chắn giữa đường thì nó đi vòng, không lao đầu vào. Hai giai đoạn đầu vẫn dụ được.
func _fenced(s: Sim, to: Vector2) -> bool:
	if stage < 3:
		return false
	for at in s.arena.spots_of(Arena.POLE_AT):
		if Geometry2D.get_closest_point_to_segment(at, pos, to).distance_to(at) < Tuning.POLE_RADIUS + 4.0:
			return true
	return false

## Kẻ Bọc Giáp đang lao thì Boss đợi, để không ai phải né hai cú lao một lúc.
func _elite_calm(s: Sim) -> bool:
	return not s.elites.any(func(e: Elite) -> bool: return e.busy())

func _raise(warn: float) -> void:
	state = SLAM
	t = warn
	Net.send_event(["btel", 0, pos, Vector2(_radius, 0), t])

func _land(s: Sim) -> void:
	state = WALK
	_slam_cd = Tuning.BOSS_SLAM_CD * quick()
	_smash(s, _radius, Tuning.BOSS_SLAM_DMG)
	if _chain > 0:
		_chain += 1
		if _chain > 3:
			_chain = 0
			_daze(Tuning.BOSS_TIRED)
			Net.send_event(["btired"])
			return
		var near := _pick(s)
		if near != Vector2.INF and near.distance_to(pos) > 24.0:  # bước dấn theo người gần nhất
			for i in 6:
				pos = s.arena.slide_big(pos, (near - pos).limit_length(5.0))
		return _link()
	_slams += 1
	if stage >= 2 and _slams % Tuning.BOSS_WAVE_EVERY == 0:
		_wave()

func _smash(s: Sim, r: float, dmg: int) -> void:
	Net.send_event(["bslam", pos, r])
	for p in s.ps:
		if p.pos.distance_to(pos) < r and Skills.wall(s, pos, p.pos) == null:
			s._hurt(p, dmg)
	for g: Sim.G in s.gs.duplicate():
		if g.pos.distance_to(pos) < r:
			Skills.damage(s, g, dmg * 3.0)

# ---------- Chuỗi 3 đòn ----------
func _link() -> void:
	_radius = Tuning.BOSS_CHAIN_RADIUS[_chain - 1]
	_raise(Tuning.BOSS_CHAIN_WARN[_chain - 1] * Tuning.BOSS_SLOW[_team] * lerpf(1.0, Tuning.DIFF_QUICK[_diff], 0.6))

# ---------- Nhảy bổ ----------
## Nhắm vào người đứng xa nhất, để đứng xa bắn cũng không yên.
func _crouch(s: Sim) -> bool:
	if stage == 2 and _team == 0:  # một mình phải vừa dụ vừa kéo cần, nên Boss chỉ đi bộ
		return false
	if stage == 2 and crane_ready():  # đang có người chờ thả container thì đừng phá
		for p in s.ps:
			if s._by(p, Arena.LEVER) >= 0:
				return false
	var who: Sim.P = null
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.pos.distance_to(pos) > Tuning.BOSS_LEAP_MIN and (who == null or p.pos.distance_to(pos) > who.pos.distance_to(pos)):
			who = p
	if who == null:
		return false
	_leap_cd = Tuning.BOSS_LEAP_CD[stage - 1] * _pace()
	state = CROUCH
	t = Tuning.BOSS_CROUCH
	left = who.pos.x < pos.x
	_to = who.pos
	return true

func _take_off(s: Sim) -> void:
	var who := Vector2.INF
	for p in s.ps:  # bám theo người đó tới lúc rời đất, từ đó điểm rơi cố định
		if p.on and p.state == Sim.NORMAL and (who == Vector2.INF or p.pos.distance_to(_to) < who.distance_to(_to)):
			who = p.pos
	_from = pos
	_to = s.arena.roomy(who if who != Vector2.INF else _to)
	state = AIR
	t = _air()
	Net.send_event(["btel", 0, _to, Vector2(Tuning.BOSS_LEAP_RADIUS, 0), t])
	Net.send_event(["bleap", _to, t])

func _touch_down(s: Sim) -> void:
	pos = _to
	state = WALK
	_flow = PackedInt32Array()
	_slam_cd = maxf(_slam_cd, 0.8)
	_smash(s, Tuning.BOSS_LEAP_RADIUS, Tuning.BOSS_LEAP_DMG)
	if stage >= 2:
		_wave()
	else:
		_daze(0.9)

# ---------- Sóng xung kích ----------
func _wave() -> void:
	waves.append([pos, 24.0, {}])
	Net.send_event(["bwave", pos])

func _ripple(s: Sim, dt: float) -> void:
	for w: Array in waves:
		var was: float = w[1]
		w[1] += Tuning.BOSS_WAVE_SPEED * dt
		for p in s.ps:
			var d := p.pos.distance_to(w[0])
			if w[2].has(p.slot) or d > w[1] + 5.0 or d < was - 5.0:
				continue
			w[2][p.slot] = true  # sóng chỉ lướt qua mỗi người một lần
			if p.flags & Sim.F_AIR:      # nhảy qua được
				continue
			if Skills.wall(s, w[0], p.pos) == null:
				s._hurt(p, Tuning.BOSS_WAVE_DMG)
	waves = waves.filter(func(w: Array) -> bool: return w[1] < Tuning.BOSS_WAVE_MAX)

# ---------- Lao bám hướng và vệt lửa ----------
## Giai đoạn 1 luôn lao thẳng, để người chơi dụ vào cột điện. Từ giai đoạn 2 thì ngắm như Kẻ Bọc Giáp:
## vệt báo bám theo hướng chạy, khóa lại BOSS_LOCK giây trước khi lao.
func _take_aim(s: Sim, to: Vector2) -> void:
	_mark = null
	_locked = stage == 1
	for p in s.ps:
		if stage > 1 and p.pos == to:
			_mark = p
	var r := randf()
	_lead = 1.0 if r < Tuning.ELITE_LEAD[0] else 0.5 if r < Tuning.ELITE_LEAD[0] + Tuning.ELITE_LEAD[1] else 0.0

func _follow(s: Sim, dt: float) -> void:
	if _locked:
		return
	if t <= Tuning.BOSS_LOCK[_team] or _mark == null or not _mark.on or _mark.state != Sim.NORMAL:
		_locked = true
		Net.send_event(["elock", ID])
		return
	var to := _mark.pos + _mark.going * _lead * (t + pos.distance_to(_mark.pos) / Tuning.BOSS_CHARGE_SPEED)
	dir = Vector2.from_angle(rotate_toward(dir.angle(), (to - pos).angle(), Tuning.BOSS_AIM_TURN * dt))

func _burn(s: Sim) -> void:
	if stage < 3 or pos.distance_to(_burnt) < Tuning.FIRE_STEP:
		return
	_burnt = pos
	s.burn(pos)

func _charge(s: Sim, dt: float) -> void:
	var move := dir * Tuning.BOSS_CHARGE_SPEED * dt
	var w := Skills.wall(s, pos, pos + move + dir * 14.0)
	if w:  # khiên của Fort chặn được cú lao, nhưng vỡ
		Skills.damage(s, w, 99999.0)
		return _crash(Tuning.BOSS_SHIELD_DAZE)
	var at := s.arena.spots_of(Arena.POLE_AT)
	for i in at.size():
		if pos.distance_to(at[i]) < Tuning.POLE_RADIUS and dir.dot(at[i] - pos) > 0.0:
			return _ram(i, at[i])
	var next := s.arena.slide_big(pos, move)
	if next.distance_to(pos + move) > move.length() * 0.6:
		return _crash(Tuning.BOSS_CRASH_DAZE)
	pos = next
	_burn(s)
	for p in s.ps:
		if not _struck.has(p.slot) and p.pos.distance_to(pos) < 25.0:
			_struck[p.slot] = true
			s._hurt(p, Tuning.BOSS_CHARGE_DMG)
	if t <= 0.0:
		state = WALK
		_rest_charge()

## Giai đoạn 3 lao ba lần liên tiếp rồi mới nghỉ.
func _rest_charge() -> void:
	_combo = (_combo + 1) % 3 if stage == 3 else 0
	_charge_cd = 0.5 if _combo > 0 else Tuning.BOSS_CHARGE_CD[stage - 1] * quick()

func _daze(time: float) -> void:
	_chain = 0
	state = DAZED
	t = time
	Net.send_event(["bclear"])

## Đâm phải vật cản thì hết chuỗi lao, để nó không húc mãi một chỗ.
func _crash(time: float) -> void:
	_combo = 0
	_charge_cd = Tuning.BOSS_CHARGE_CD[stage - 1] * quick()
	_daze(time)
	Net.send_event(["bcrash", pos])

# ---------- Phá giáp ----------
## Lao trúng cột. Cột hết điện hoặc đang lộ lõi thì chỉ choáng, không tốn cột.
func _ram(i: int, at: Vector2) -> void:
	if not poles[i] or open > 0.0 or stage != 1:
		return _crash(Tuning.BOSS_CRASH_DAZE)
	poles[i] = false
	_rest_charge()
	Net.send_event(["bzap", at])
	_crack(Tuning.POLE_DAZE, Tuning.BOSS_BREAK_DAZE)

func _crack(daze: float, broken: float) -> void:
	if armor > 0.5:
		armor = 0.5
		_daze(daze)
		Net.send_event(["bcrack", pos])
		return
	armor = 0.0
	open = Tuning.BOSS_OPEN
	shown += 1
	_daze(broken)
	Net.send_event(["bopen", pos])

## Hết lộ lõi: giáp mọc lại, hoặc sang giai đoạn sau.
func _close(s: Sim) -> void:
	open = 0.0
	if stage == 1 and shown < 2:
		armor = 1.0
		_roar(s, Tuning.BOSS_ROAR_LONG[_team])
		Net.send_event(["bheal"])
		return
	stage += 1
	armor = 1.0
	if stage == 3:
		armor = 0.0
		open = 1.0  # không đếm ngược ở giai đoạn 3
		var low: float = Tuning.BOSS_FLOOR[2]
		fury = clampf((hp / hp_max - low) / (1.0 - low), 0.0, 1.0)
	s.drop(1, s.arena.supply + Vector2(0, -20))  # tiếp tế 1 Medkit mỗi giai đoạn
	if stage == 2 or s.diff == 2:
		var e := s.spawn_elite()
		e.hp_max *= s.by_team(Tuning.ELITE_BOSS_K)
		e.hp = e.hp_max
	_combo = 0
	_chain = 0
	_leap_cd = maxf(_leap_cd, 5.0)
	_charge_cd = 7.0 if stage == 2 else 2.0
	Net.send_event(["bstage", stage, fury])
	_roar(s, Tuning.BOSS_ROAR)

## Mini game ở hộp điện: máy người chơi báo bấm trúng hay trượt.
func needle(s: Sim, p: Sim.P, ok: bool) -> void:
	if not power_on() or s._tick - p.shocked < int(Tuning.NEEDLE_WAIT * 0.7 * 60):
		return
	p.shocked = s._tick
	if not ok:
		if p.hp > Tuning.NEEDLE_SHOCK * 2:  # giật nhẹ, không bao giờ làm gục
			p.grace = 0.0
			s._hurt(p, Tuning.NEEDLE_SHOCK)
		Net.send_event(["needle", p.slot, false, hits])
		return
	hits += 1
	Net.send_event(["needle", p.slot, true, hits])
	if hits >= need:
		hits = 0
		refills -= 1
		poles = [true, true]
		p.work += Tuning.WORK_SWITCH
		Net.send_event(["power", p.slot])

func power_on() -> bool:
	return stage == 1 and refills > 0 and not poles[0] and not poles[1]

func in_zone(s: Sim) -> bool:
	return state != AIR and pos.distance_to(s.arena.zone) < Tuning.ZONE_RADIUS + 12.0  # nới cho người chơi có độ trễ mạng

func crane_ready() -> bool:
	return stage == 2 and crane_cd <= 0.0 and falling <= 0.0 and open <= 0.0

## Kéo cần cẩu: chỉ thả khi Boss đứng trong ô đánh dấu.
func pull(s: Sim, p: Sim.P) -> void:
	if not crane_ready() or not in_zone(s):
		return
	falling = Tuning.CRANE_FALL
	crane_cd = Tuning.CRANE_CD
	p.work += Tuning.WORK_SWITCH
	_daze(1.5)  # giật mình ngước lên, nên đã kéo là trúng
	Net.send_event(["cdrop", pos, p.slot])

func _crush(s: Sim) -> void:
	Net.send_event(["ccrash", pos])
	for p in s.ps:
		if p.pos.distance_to(pos) < 36.0:
			s._hurt(p, Tuning.CRANE_DMG)
	for z in s.zs:
		if z.pos.distance_to(pos) < 48.0:
			s.harm(z, 999, -1, 0.0, z.pos)
	for e: Elite in s.elites.duplicate():
		if e.pos.distance_to(pos) < 54.0:
			e.crush(s)
	_crack(Tuning.CRANE_DAZE, Tuning.BOSS_OPEN)

func aux() -> PackedByteArray:
	var m := (1 if poles[0] else 0) | (2 if poles[1] else 0) | (4 if power_on() else 0) | (8 if crane_ready() else 0) | (16 if refills > 0 else 0)
	return PackedByteArray([m, hits | (need << 4), int(crane_cd / Tuning.CRANE_CD * 255.0), ceili(open) if stage < 3 else 0, 0, 0, 0, 0])

# ---------- Than hồng ----------
## Hai đòn tầm xa, không cần dừng bước: Phun than vào người đứng xa nhất, Mưa than hồng dưới chân từng người.
func _embers(s: Sim, dt: float) -> void:
	_coal_cd -= dt
	_rain_cd -= dt
	var calm := state in [WALK, SLAM, AIM]
	if calm and _coal_cd <= 0.0 and rain.is_empty():
		var who: Sim.P = null
		for p in s.ps:
			if p.on and p.state == Sim.NORMAL and p.pos.distance_to(pos) > Tuning.COAL_FAR and (who == null or p.pos.distance_to(pos) > who.pos.distance_to(pos)):
				who = p
		if who:
			_coal_cd = Tuning.COAL_CD[stage - 1] * _pace()
			_puke(who)
		else:
			_coal_cd = 1.0
	if calm and _team > 0 and _rain_cd <= 0.0 and coals.is_empty() and s.elites.is_empty():   # Kẻ Bọc Giáp đang ở đó thì thôi mưa than
		_rain_cd = Tuning.RAIN_CD[stage - 1] * _pace()
		for p in s.ps:
			if p.on and p.state == Sim.NORMAL:
				rain.append([Tuning.RAIN_WARN, p, p.pos])
				Net.send_event(["btel", 10, p.pos, Vector2(Tuning.RAIN_RADIUS, p.slot), Tuning.RAIN_WARN])
		Net.send_event(["brain"])
	for c: Array in coals.duplicate():
		c[0] -= dt
		if c[0] <= 0.0:
			coals.erase(c)
			Net.send_event(["bcoal", c[1], Tuning.COAL_RADIUS])
			_sear(s, c[1], Tuning.COAL_RADIUS, Tuning.COAL_DMG)
	for r: Array in rain.duplicate():
		r[0] -= dt
		if r[0] > Tuning.RAIN_LOCK and r[1].on and r[1].state == Sim.NORMAL:
			r[2] = r[1].pos
		if r[0] <= 0.0:
			rain.erase(r)
			Net.send_event(["bcoal", r[2], Tuning.RAIN_RADIUS])
			_sear(s, r[2], Tuning.RAIN_RADIUS, Tuning.RAIN_DMG)
			if stage == 3:
				for k in 3:
					s.burn(r[2] + Vector2.from_angle(TAU * k / 3.0) * 20.0)

func _puke(who: Sim.P) -> void:
	var spots: Array = []
	for k: int in Tuning.COAL_N[_team]:
		var at := who.pos + who.going * 0.45 * k + (Vector2.ZERO if k == 0 else Vector2.from_angle(randf() * TAU) * 22.0)
		var time := Tuning.COAL_WARN + 0.22 * k
		coals.append([time, at])
		spots.append([at, time])
		Net.send_event(["btel", 11, at, Vector2(Tuning.COAL_RADIUS, 0), time])
	left = who.pos.x < pos.x
	Net.send_event(["bpuke", pos, spots])

func _sear(s: Sim, at: Vector2, r: float, dmg: int) -> void:
	for p in s.ps:
		if p.pos.distance_to(at) < r:
			p.grace = minf(p.grace, 0.05) if _team > 0 else p.grace   # đứng chụm thì ăn cả vùng của nhau
			s._hurt(p, dmg)

# ---------- Đòn khác ----------
## Ném đá vào chỗ từng người đang đứng.
func _throw(s: Sim) -> void:
	_rock_cd = Tuning.BOSS_ROCK_CD * quick()
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL:
			for k in stage - 1 if _team < 2 else 1:  # đội đông thì đã có đủ vòng đá trên sân
				var at := p.pos + (Vector2.ZERO if k == 0 else Vector2.from_angle(randf() * TAU) * 45.0)
				rocks.append([Tuning.BOSS_ROCK_WARN + k * 0.25, at])
				Net.send_event(["btel", 2, at, Vector2(Tuning.BOSS_ROCK_RADIUS, 0), Tuning.BOSS_ROCK_WARN + k * 0.25])

func _fall(s: Sim, dt: float) -> void:
	for r: Array in rocks.duplicate():
		r[0] -= dt
		if r[0] <= 0.0:
			rocks.erase(r)
			Net.send_event(["brock", r[1]])
			for p in s.ps:
				if p.pos.distance_to(r[1]) < Tuning.BOSS_ROCK_RADIUS:
					s._hurt(p, Tuning.BOSS_ROCK_DMG)

func _roar(s: Sim, time: float) -> void:
	state = ROAR
	t = time
	Net.send_event(["broar"])
	_call(s, Tuning.BOSS_SUMMON[stage - 1])

func _reinforce(s: Sim, dt: float) -> void:
	_trickle -= dt
	if _trickle <= 0.0:
		_trickle = Tuning.BOSS_TRICKLE[stage - 1]
		_call(s, Tuning.BOSS_TRICKLE_N)

func _call(s: Sim, n: int) -> void:
	var k: float = Tuning.BOSS_ADD_K[_team]
	for i in maxi(1, roundi(n * k)):
		if s.zs.size() < maxi(6, int(Tuning.BOSS_CROWD * k)):
			var r := randf()
			s._spawn_at_gate(1 if r < 0.12 * stage else 2 if stage == 3 and r > 0.9 else 0)

# ---------- Nhận sát thương ----------
func touch(p: Vector2) -> bool:
	return state != AIR and absf(p.x - pos.x) < 17.0 and absf(p.y - pos.y) < 13.0

func hit(s: Sim, dmg: float) -> void:
	if hp <= 0.0 or open <= 0.0:
		return
	var low: float = 0.0 if stage == 3 else hp_max * Tuning.BOSS_FLOOR[clampi(shown - 1, 0, 2)]
	hp = maxf(minf(hp, low), hp - dmg)
	if hp <= 0.0:
		s.boss_down()
	elif stage < 3 and hp <= low:
		open = minf(open, 0.01)  # đã tới mức máu tối thiểu: khép lõi sớm

## Bẫy xung điện: khựng ngắn, không choáng liên tục được.
func jolt() -> void:
	if _jolt_cd <= 0.0 and not state in [CHARGE, AIR]:
		_jolt_cd = Tuning.BOSS_JOLT_CD
		_daze(maxf(t if state == DAZED else 0.0, 1.0))
