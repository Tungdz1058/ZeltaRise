class_name Reviver
extends Elite
## Kẻ Tái Sinh, mini boss của đầm lầy. Chỉ chạy trên host.
## Lớp nhầy nuốt đạn, đốt thì mất vài giây. Hết máu thì nằm xuống rồi đứng dậy, trừ khi bị đốt lúc đang nằm.
## Ba chiêu đều nhắm theo hướng người chơi đang chạy và khóa lại trước khi đánh, nên phải lướt đúng lúc.
enum { JUMP = 11, SPRAY = 12, LIE = 13, GETUP = 14 }
var soft := 0.0        # còn mất lớp nhầy bao lâu
var lives := 1         # còn đứng dậy được mấy lần
var weak := false
var _backs := 0        # đã đứng dậy mấy lần
var _to := Vector2.ZERO
var _from := Vector2.ZERO
var _sweep_cd := 3.0
var _spray_cd := 5.0
var _cry_cd := 8.0
var _aim_id := 0

func _init(s: Sim, at: Vector2) -> void:
	super(s, at)
	hp_max = s.by_team(Tuning.REV_HP) * Tuning.DIFF_BOSS[s.diff]
	hp = hp_max
	lives = s.by_team(Tuning.REV_LIVES)
	_backs = 0

func make_weak() -> void:
	weak = true
	hp_max *= Tuning.REV_WEAK
	hp = hp_max
	lives = 0

func busy() -> bool:
	return state in [SLAM, JUMP, SPRAY, SPIN]

func from_back(_ang: float) -> bool:
	return true

func jolt() -> void:
	if state == WALK:
		state = DAZED
		t = 0.8

func step(s: Sim, dt: float) -> void:
	_tick += 1
	soft = maxf(0.0, soft - dt)
	slow = maxf(0.0, slow - dt)
	_slam_cd -= dt
	_sweep_cd -= dt
	_spray_cd -= dt
	_cry_cd -= dt
	t -= dt
	match state:
		WALK:
			_prowl(s, dt)
		SLAM:
			_track(s, dt)
			if t <= 0.0:
				state = JUMP
				t = 0.22
				_from = pos
				Net.send_fx(["erush", id])
		JUMP:
			pos = _from.lerp(_to, clampf(1.0 - t / 0.22, 0.0, 1.0))
			if t <= 0.0:
				pos = _to
				_crash(s)
		SPIN:
			if t <= 0.0:
				_round(s)
		SPRAY:
			_track(s, dt)
			if t <= 0.0:
				_spit(s)
		LIE:
			if t <= 0.0:
				_rise(s)
		_:
			if t <= 0.0:
				state = WALK

func _target(s: Sim) -> Sim.P:
	var best: Sim.P = null
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and (best == null or p.pos.distance_squared_to(pos) < best.pos.distance_squared_to(pos)):
			best = p
	return best

func _prowl(s: Sim, dt: float) -> void:
	var lure := Skills.lure(s, pos)
	var p := _target(s)
	if p == null:
		return
	var goal: Vector2 = lure.pos if lure else p.pos
	var d := goal.distance_to(pos)
	face = rotate_toward(face, (goal - pos).angle(), 5.0 * dt)
	if _cry_cd <= 0.0:
		_cry_cd = Tuning.REV_CRY * _pace(s) * (1.6 if weak else 1.0)
		s.surge += maxi(2, roundi(Tuning.REV_CRY_N * s.crowd()))
		Net.send_event(["ecry", id, pos])
	var near := s.ps.filter(func(q: Sim.P) -> bool: return q.on and q.state == Sim.NORMAL and q.pos.distance_to(pos) < Tuning.REV_SWEEP_RADIUS * 0.85).size()
	if near > 0 and _sweep_cd <= 0.0:
		state = SPIN
		t = Tuning.REV_SWEEP_WARN * Tuning.DIFF_QUICK[s.diff]
		_sweep_cd = Tuning.REV_SWEEP_CD * _pace(s)
		Net.send_event(["btel", 0, pos, Vector2(Tuning.REV_SWEEP_RADIUS, 0), t, id])
		return
	if d < Tuning.REV_SLAM_FAR and _slam_cd <= 0.0 and s.arena.sees(pos, goal):
		_begin(s, p, SLAM, Tuning.REV_SLAM_WARN)
		_slam_cd = Tuning.REV_SLAM_CD * _pace(s)
		return
	if d < Tuning.REV_SPRAY_FAR and _spray_cd <= 0.0 and s.arena.sees(pos, goal):
		_begin(s, p, SPRAY, Tuning.REV_SPRAY_WARN)
		_spray_cd = Tuning.REV_SPRAY_CD * _pace(s)
		return
	if d > 34.0:
		if _tick % 15 == 0 or _flow.is_empty():
			_flow = s.arena.flow([goal])
		var to := goal if d < 120.0 and s.arena.sees(pos, goal) else s.arena.next_step(_flow, pos)
		pos = s.arena.slide(pos, (to - pos).normalized() * Tuning.REV_SPEED * Tuning.DIFF_SPEED[s.diff] * (0.5 if slow > 0.0 else 1.0) * dt, 5.0)

func _begin(s: Sim, p: Sim.P, what: int, warn: float) -> void:
	state = what
	t = warn * Tuning.DIFF_QUICK[s.diff]
	_take_aim(p)
	_to = _reach(s, p.pos)
	dir = (p.pos - pos).normalized()
	face = dir.angle()
	if what == SLAM:
		Net.send_event(["btel", 9, _to, Vector2(Tuning.REV_SLAM_RADIUS, 0), t, id])
	else:
		Net.send_event(["btel", 8, pos, dir * Tuning.REV_SPRAY_FAR, t, id])

## Chỗ xa nhất nhảy tới được trên đường tới `at`.
func _reach(s: Sim, at: Vector2) -> Vector2:
	var far := (at - pos).limit_length(Tuning.REV_SLAM_FAR + 30.0)
	for k: float in [1.0, 0.85, 0.7, 0.5, 0.3]:
		var v := pos + far * k
		if not s.arena.blocked(v.x, v.y, 7.0):
			return v
	return pos

## Vệt báo bám theo hướng đang chạy, còn 0,3 giây thì khóa: đó là lúc lướt.
func _track(s: Sim, _dt: float) -> void:
	if t <= Tuning.ELITE_LOCK or mark == null or not mark.on or mark.state != Sim.NORMAL:
		if not _locked:
			_locked = true
			Net.send_event(["elock", id, _to if state == SLAM else pos + dir * Tuning.REV_SPRAY_FAR])
		return
	var ahead := mark.pos + mark.going * maxf(_lead, 0.5) * (t + 0.12)
	if state == SLAM:
		_to = _to.move_toward(_reach(s, ahead), 210.0 * _dt)
		dir = (_to - pos).normalized() if _to != pos else dir
	else:
		dir = Vector2.from_angle(rotate_toward(dir.angle(), (ahead - pos).angle(), Tuning.ELITE_AIM_TURN * _dt))
	face = dir.angle()
	if _tick % 3 == 0:
		Net.send_fx(["emark", id, _to if state == SLAM else pos + dir * Tuning.REV_SPRAY_FAR])

func _crash(s: Sim) -> void:
	state = DAZED
	t = 0.9
	Net.send_event(["eslam", pos, Tuning.REV_SLAM_RADIUS])
	_smash(s, Tuning.REV_SLAM_RADIUS, Tuning.REV_SLAM_DMG)

func _round(s: Sim) -> void:
	state = DAZED
	t = 0.7
	Net.send_event(["eslam", pos, Tuning.REV_SWEEP_RADIUS])
	_smash(s, Tuning.REV_SWEEP_RADIUS, Tuning.REV_SWEEP_DMG)

func _spit(s: Sim) -> void:
	state = DAZED
	t = 0.7
	Net.send_event(["espray", id, pos, dir * Tuning.REV_SPRAY_FAR])
	for p in s.ps:
		var v := p.pos - pos
		if v.length() < Tuning.REV_SPRAY_FAR and absf(angle_difference(v.angle(), dir.angle())) < Tuning.REV_SPRAY_ARC and Skills.wall(s, pos, p.pos) == null:
			var rolled := p.flags & Sim.F_ROLL != 0
			s._hurt(p, Tuning.REV_SPRAY_DMG)
			if not rolled and p.state == Sim.NORMAL:
				p.tox = minf(1.0, p.tox + Tuning.REV_SPRAY_TOX)
				if p.web <= 0.0:
					p.web = s.by_team(Tuning.REV_WEB) + s.by_team(Tuning.WEB_FREE)
					Net.send_event(["web", p.slot, s.by_team(Tuning.REV_WEB)])

# ---------- Máu, lửa, đứng dậy ----------
func scorch(s: Sim) -> void:
	if state == LIE:
		return _burn_out(s)
	if soft <= 0.0:
		Net.send_event(["esoft", id, pos])
	soft = Tuning.REV_SOFT

func hit(s: Sim, dmg: float) -> void:
	if hp <= 0.0 or state == LIE or state == GETUP:
		return
	hp -= dmg * (1.0 if soft > 0.0 else Tuning.REV_GOO)
	if hp > 0.0:
		return
	if lives <= 0:
		hp = 0.0
		return s.elite_down(self)
	hp = 0.5
	soft = 0.0
	state = LIE
	t = Tuning.REV_LIE
	Net.send_event(["bclear"])
	Net.send_event(["elie", id, pos, t])

func _burn_out(s: Sim) -> void:
	hp = 0.0
	s.elite_down(self)

func _rise(s: Sim) -> void:
	hp = hp_max * Tuning.REV_BACK[_backs]
	_backs += 1
	lives -= 1
	state = GETUP
	t = 0.8
	_slam_cd = 1.0
	Net.send_event(["eback", id, pos])
	for p in s.ps:
		if p.pos.distance_to(pos) < 46.0:
			s._hurt(p, 10)
