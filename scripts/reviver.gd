class_name Reviver
extends Elite
## Kẻ Tái Sinh, mini boss của đầm lầy. Chỉ chạy trên host.
## Lớp nhầy nuốt đạn, đốt thì mất vài giây. Hết máu thì nằm xuống rồi đứng dậy, trừ khi bị đốt lúc đang nằm.
## Ba chiêu đều nhắm theo hướng người chơi đang chạy và khóa lại trước khi đánh, nên phải lướt đúng lúc.
enum { JUMP = 11, SPRAY = 12, LIE = 13, GETUP = 14, ROOTS = 15 }
var soft := 0.0        # còn mất lớp nhầy bao lâu
var lives := 1         # còn đứng dậy được mấy lần
var weak := false
var thick := false     # lớp nhầy chặn hết đạn cho tới khi bị đốt lần đầu
var stalk := false     # phòng 4: chỉ rình trong khói, lâu lâu mới đánh một đòn
var _backs := 0        # đã đứng dậy mấy lần
var _to := Vector2.ZERO
var _from := Vector2.ZERO
var _sweep_cd := 3.0
var _spray_cd := 5.0
var _cry_cd := 8.0
var _aim_id := 0
var _root_cd := 4.0
var _leap_cd := 7.0
var _raid_cd := 9.0
var _far := false      # cú nhảy này là Bật nhảy
var _roots := 0        # còn mấy nhát rễ
var _side := 1.0
var taste := 0         # trận The Mireborn: thiên về một chiêu, 1 Kéo, 2 Rễ đâm, 3 Bật nhảy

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
	return state in [SLAM, JUMP, SPRAY, SPIN, HOOK, REEL]

func from_back(_ang: float) -> bool:
	return true

func jolt() -> void:
	if state == WALK:
		state = DAZED
		t = 0.8

## Bốn đòn cũ cộng ba đòn mới thì ít người né không kịp, nên thưa ra.
func _pace(s: Sim) -> float:
	return super(s) * s.by_team(Tuning.REV_PACE)

func step(s: Sim, dt: float) -> void:
	_tick += 1
	soft = maxf(0.0, soft - dt)
	slow = maxf(0.0, slow - dt)
	_slam_cd -= dt
	_sweep_cd -= dt
	_spray_cd -= dt
	_cry_cd -= dt
	_root_cd -= dt
	_leap_cd -= dt
	_hook_cd -= dt
	_raid_cd -= dt
	match taste:
		1:
			_hook_cd -= dt * 1.5
		2:
			_root_cd -= dt * 1.5
		3:
			_leap_cd -= dt * 1.5
	t -= dt
	match state:
		WALK:
			if stalk:
				_lurk_about(s, dt)
			else:
				_prowl(s, dt)
		HOOK:
			_throw(s, dt)
		REEL:
			_reel(s)
		ROOTS:
			if t <= 0.0:
				_stab(s)
		SLAM:
			_track(s, dt)
			if t <= 0.0:
				state = JUMP
				t = _air()
				_from = pos
				Net.send_fx(["erush", id])
		JUMP:
			pos = _from.lerp(_to, clampf(1.0 - t / _air(), 0.0, 1.0))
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
	if _special(s):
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

func _air() -> float:
	return 0.42 if _far else 0.22

## Ba chiêu với tới người đứng xa: rễ đâm, kéo lại gần, nhảy vào chỗ đông.
func _special(s: Sim) -> bool:
	if _leap_cd <= 0.0:
		for p in s.ps:
			if not p.on or p.state != Sim.NORMAL or p.pos.distance_to(pos) < 130.0 or p.pos.distance_to(pos) > Tuning.REV_LEAP_FAR:
				continue
			var pals := s.ps.filter(func(q: Sim.P) -> bool: return q.on and q.state == Sim.NORMAL and q.pos.distance_to(p.pos) < 90.0).size()
			if pals >= mini(2, s.online()):
				_leap_cd = Tuning.REV_LEAP_CD * _pace(s)
				_far = true
				_begin(s, p, SLAM, Tuning.REV_SLAM_WARN * 1.15)
				return true
	if _root_cd <= 0.0 and _farthest(s, 110.0):
		_root_cd = Tuning.REV_ROOT_CD * _pace(s)
		_roots = 3
		state = ROOTS
		t = 0.3
		return true
	if _hook_cd <= 0.0 and _aim_hook(s):
		return true
	return false

func _farthest(s: Sim, least: float) -> Sim.P:
	var who: Sim.P = null
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.pos.distance_to(pos) > least and (who == null or p.pos.distance_to(pos) > who.pos.distance_to(pos)):
			who = p
	return who

## Mỗi nhát trồi lên đúng chỗ người đó đang đứng, nên phải chạy liên tục.
func _stab(s: Sim) -> void:
	var who := _farthest(s, 0.0)
	_roots -= 1
	if who and s.job is Marsh:
		face = (who.pos - pos).angle()
		s.job.stab(s, who.pos, Tuning.REV_ROOT_WARN * Tuning.DIFF_QUICK[s.diff], Tuning.REV_ROOT_RADIUS, Tuning.REV_ROOT_DMG)
	t = 0.42
	if _roots <= 0:
		state = DAZED
		t = 0.6

## Rình: đi vòng ngoài tầm mắt, tới lượt thì đánh đúng một đòn rồi lùi vào khói.
func _lurk_about(s: Sim, dt: float) -> void:
	var p := _target(s)
	if p == null:
		return
	var d := p.pos.distance_to(pos)
	face = rotate_toward(face, (p.pos - pos).angle(), 5.0 * dt)
	if _raid_cd <= 0.0 and d < 260.0:
		_raid_cd = s.by_team(Tuning.STALK_CD) * Tuning.DIFF_QUICK[s.diff] * randf_range(0.85, 1.2)
		_side = -_side
		if d < Tuning.REV_SLAM_FAR and s.arena.sees(pos, p.pos) and randf() < 0.5:
			return _begin(s, p, SLAM, Tuning.REV_SLAM_WARN * 1.15)
		_roots = 2
		state = ROOTS
		t = 0.3
		return
	var speed: float = Tuning.REV_SPEED * 1.25 * Tuning.DIFF_SPEED[s.diff] * (0.5 if slow > 0.0 else 1.0)
	var way := Vector2.ZERO
	if d > 235.0 or not s.arena.sees(pos, p.pos) and d > 150.0:
		if _tick % 15 == 0 or _flow.is_empty():
			_flow = s.arena.flow([p.pos])
		way = (s.arena.next_step(_flow, pos) - pos).normalized()
	elif d < 165.0:
		way = (pos - p.pos).normalized().rotated(0.5 * _side)
	else:
		way = (p.pos - pos).normalized().orthogonal() * _side
	var next := s.arena.slide(pos, way * speed * dt, 5.0)
	if next.distance_to(pos) < speed * dt * 0.3:
		_side = -_side
	pos = next

## Kéo được ai tới gần thì đập luôn chỗ đó. Kẻ Bọc Giáp cũng gọi hàm này sau khi kéo xích.
func _slam(k: float, s: Sim) -> void:
	var p := _target(s)
	if p:
		_begin(s, p, SLAM, Tuning.REV_SLAM_WARN * maxf(k, 0.7))
	else:
		state = WALK

func _begin(s: Sim, p: Sim.P, what: int, warn: float) -> void:
	state = what
	t = warn * Tuning.DIFF_QUICK[s.diff]
	_take_aim(p)
	_to = _reach(s, p.pos)
	dir = (p.pos - pos).normalized()
	face = dir.angle()
	if what == SLAM:
		Net.send_event(["btel", 9, _to, Vector2(_crater(), 0), t, id])
	else:
		Net.send_event(["btel", 8, pos, dir * Tuning.REV_SPRAY_FAR, t, id])

## Chỗ xa nhất nhảy tới được trên đường tới `at`.
func _reach(s: Sim, at: Vector2) -> Vector2:
	var far := (at - pos).limit_length(Tuning.REV_LEAP_FAR if _far else Tuning.REV_SLAM_FAR + 30.0)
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

func _crater() -> float:
	return Tuning.REV_LEAP_RADIUS if _far else Tuning.REV_SLAM_RADIUS

func _crash(s: Sim) -> void:
	state = DAZED
	t = 0.9
	Net.send_event(["eslam", pos, _crater()])
	_smash(s, _crater(), Tuning.REV_SLAM_DMG)
	_far = false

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
	thick = false

func hit(s: Sim, dmg: float) -> void:
	if hp <= 0.0 or state == LIE or state == GETUP:
		return
	if thick and soft <= 0.0:
		return
	hp -= dmg * (1.0 if soft > 0.0 else Tuning.REV_GOO)
	if stalk:   # chưa đủ ba trụ thì nó còn lành lại trong khói được
		hp = maxf(hp, hp_max * Tuning.STALK_FLOOR)
	if hp > 0.0:
		return
	if prey:
		let_go(s, 0.0)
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
