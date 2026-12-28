class_name Elite
extends RefCounted
## Kẻ Bọc Giáp, zombie tinh anh. Chỉ chạy trên host. Bảng trạng thái: design/0.8-ky-nang-va-ap-luc.md
## Mặt trước chặn đạn, phải bắn từ phía sau. Lao xong thì choáng, đó là lúc để vòng ra sau.
enum { WALK, SLAM, AIM, RUSH, DAZED, HOOK, REEL, HOWL, SPIN, KICK }

static var _ids := 0
var id := 0
var pos := Vector2.ZERO
var hp := 1.0
var hp_max := 1.0
var face := PI / 2     # hướng mặt giáp
var state: int = DAZED
var t := 1.2
var siege := false     # nhắm vào máy phát điện
var red := false       # giáp đỏ ở tầng 2: chỉ máy dập làm mất máu, bắn lưng thì khuỵu
var rage := false      # nổi điên: hết giáp (trừ con đỏ), nhanh hơn, lao 2 lần
var stagger := 0.0
var crushes := 2
var prey: Sim.P        # người đang bị móc
var taps := 0
var chain := 0.0       # xích còn chịu được bao nhiêu
var slow := 0.0
var dir := Vector2.DOWN
var _tip := Vector2.ZERO
var _out := false      # xích đang bay ra
var _kneel_cd := 0.0
var _slam_cd := 1.0
var _rush_cd := 4.0
var _hook_cd := 5.0
var _howl_cd := 8.0
var _spin_cd := 0.0
var _howled := 0.0     # đạn vào lưng lúc đang gầm
var _sore := 0.0       # đạn vào lưng gần đây
var _again := false    # còn cú lao thứ hai
var _flow := PackedInt32Array()
var _tick := 0
var _struck := {}
var mark: Sim.P        # đang ngắm ai
var _lead := 0.0       # đòn này đón đầu bao nhiêu phần
var _locked := false   # vệt báo đã khóa hướng
var _feinted := false
var _behind := 0.0     # có người bám sát lưng bao lâu rồi
var _kick_cd := 2.0
var _kick_at := Vector2.ZERO

func _init(s: Sim, at: Vector2) -> void:
	_ids = (_ids + 1) % 250
	id = _ids
	pos = at
	hp_max = s.by_team(Tuning.ELITE_HP) * Tuning.DIFF_BOSS[s.diff]
	hp = hp_max
	_tick = id * 7

func step(s: Sim, dt: float) -> void:
	_tick += 1
	_slam_cd -= dt
	_rush_cd -= dt
	_kneel_cd -= dt
	_hook_cd -= dt
	_howl_cd -= dt
	_spin_cd -= dt
	_kick_cd -= dt
	stagger = maxf(0.0, stagger - dt * 12.0)
	_sore = maxf(0.0, _sore - dt * s.by_team(Tuning.SPIN_NEED) * 0.12)
	slow = maxf(0.0, slow - dt)
	t -= dt
	match state:
		WALK:
			_walk(s, dt)
		SLAM:
			_step_in(s, dt)
			if t <= 0.0:
				if not _feinted and mark and randf() < Tuning.ELITE_FEINT:  # hạ tay xuống rồi giơ lại ngay
					_feinted = true
					_slam(Tuning.ELITE_FEINT_WARN / Tuning.ELITE_SLAM_WARN, s)
				else:
					_land(s)
		KICK:
			if t <= 0.0:
				state = WALK
				Net.send_event(["eslam", _kick_at, Tuning.KICK_RADIUS])
				for p in s.ps:
					if p.pos.distance_to(_kick_at) < Tuning.KICK_RADIUS and Skills.wall(s, pos, p.pos) == null:
						s._hurt(p, Tuning.KICK_DMG)
		AIM:
			_follow(s, dt, Tuning.ELITE_RUSH_SPEED)
			if t <= 0.0:
				state = RUSH
				t = Tuning.ELITE_RUSH_TIME
				_struck.clear()
				Net.send_fx(["erush", id])
		RUSH:
			_rush(s, dt)
		HOOK:
			_throw(s, dt)
		REEL:
			_reel(s)
		HOWL:
			if t <= 0.0:
				_rally(s)
		SPIN:
			if t <= 0.0:
				_sweep(s)
		_:
			if t <= 0.0:
				state = WALK

## Dính lửa. Chỉ Kẻ Tái Sinh mới sợ.
func scorch(_s: Sim) -> void:
	pass

func make_red(s: Sim) -> void:
	red = true
	crushes = s.by_team(Tuning.RED_HITS)

## Đang ra đòn lớn thì Boss đợi, và ngược lại.
func busy() -> bool:
	return state in [AIM, RUSH, HOOK, REEL]

func _boss_calm(s: Sim) -> bool:
	return s.boss == null or not s.boss.busy()

func _pace(s: Sim) -> float:
	return s.by_team(Tuning.ELITE_PACE) * Tuning.DIFF_QUICK[s.diff] * (1.5 if s.boss else 1.0)  # có Boss thì nhường bớt

func _goal(s: Sim) -> Vector2:
	var lure := Skills.lure(s, pos)
	if lure:
		return lure.pos
	var best := Vector2.INF
	if red and s.job and s.job.press_cd <= 1.0:  # nút máy dập kêu: nó đi về phía người đứng ở nút bên kia ô
		for p in s.ps:
			if s._by(p, Arena.BUTTON) >= 0 and p.pos.distance_to(pos) > s.arena.press.distance_to(p.pos) * 0.7 \
					and Geometry2D.get_closest_point_to_segment(s.arena.press, pos, p.pos).distance_to(s.arena.press) < Tuning.PRESS_ZONE * 1.6:
				return p.pos
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and (best == Vector2.INF or p.pos.distance_squared_to(pos) < best.distance_squared_to(pos)):
			best = p.pos
	if siege and s.gen_on and (best == Vector2.INF or best.distance_to(pos) > 70.0):
		return Arena.GEN
	return best

func _near_p(s: Sim, at: Vector2) -> Sim.P:
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.pos.distance_to(at) < 2.0:
			return p
	return null

## Bắt đầu ngắm một người: chọn lần này đón đầu hết cỡ, một nửa hay nhắm thẳng.
func _take_aim(p: Sim.P) -> void:
	mark = p
	_locked = false
	var r := randf()
	_lead = 1.0 if r < Tuning.ELITE_LEAD[0] else 0.5 if r < Tuning.ELITE_LEAD[0] + Tuning.ELITE_LEAD[1] else 0.0

## Vệt báo bám theo hướng người chơi đang chạy, rồi khóa lại trước khi ra đòn.
func _follow(s: Sim, dt: float, speed: float) -> void:
	if t <= Tuning.ELITE_LOCK or mark == null or not mark.on or mark.state != Sim.NORMAL:
		if not _locked:
			_locked = true
			Net.send_event(["elock", id])
		return
	var to := mark.pos + mark.going * _lead * (t + pos.distance_to(mark.pos) / speed)
	dir = Vector2.from_angle(rotate_toward(dir.angle(), (to - pos).angle(), Tuning.ELITE_AIM_TURN * dt))
	face = dir.angle()

## Vừa giơ tay vừa dấn tới, nên đi bộ sang ngang không thoát được.
func _step_in(s: Sim, dt: float) -> void:
	if mark == null or t <= Tuning.ELITE_LOCK or not mark.on or mark.state != Sim.NORMAL:
		if mark and not _locked:
			_locked = true
			Net.send_event(["elock", id])
		return
	var to := mark.pos + mark.going * 0.25 - pos
	if to.length() > 10.0:
		pos = s.arena.slide(pos, to.normalized() * Tuning.ELITE_STEP * dt, 5.0)
	face = rotate_toward(face, to.angle(), s.by_team(Tuning.ELITE_TURN) * dt)

## Ai bám sát lưng quá lâu thì ăn đá hậu. Trả về true nếu vừa ra đòn.
func _guard_back(s: Sim, dt: float) -> bool:
	var there := false
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and p.pos.distance_to(pos) < Tuning.KICK_NEAR and absf(angle_difference((p.pos - pos).angle(), face)) > 1.8:
			there = true
	_behind = _behind + dt if there else maxf(0.0, _behind - dt * 0.7)
	if _behind < Tuning.KICK_AFTER or _kick_cd > 0.0:
		return false
	_behind = 0.0
	_kick_cd = Tuning.KICK_CD
	state = KICK
	t = Tuning.KICK_WARN * Tuning.DIFF_QUICK[s.diff]
	_kick_at = pos - Vector2.from_angle(face) * 24.0
	Net.send_event(["btel", 0, _kick_at, Vector2(Tuning.KICK_RADIUS, 0), t])
	return true

func _walk(s: Sim, dt: float) -> void:
	if _guard_back(s, dt):
		return
	var goal := _goal(s)
	if goal == Vector2.INF:
		return
	var d := goal.distance_to(pos)
	var at_gen := siege and goal == Arena.GEN
	face = rotate_toward(face, (goal - pos).angle(), s.by_team(Tuning.ELITE_TURN) * (1.4 if rage else 1.0) * dt)
	var ahead := absf(angle_difference(face, (goal - pos).angle())) < 0.5
	if (d < Tuning.ELITE_SLAM_AT or at_gen and s.arena.gen_dist(pos) < 1.9) and _slam_cd <= 0.0:
		_feinted = at_gen
		_take_aim(null if at_gen else _near_p(s, goal))
		return _slam(1.0, s)
	if _howl_cd <= 0.0 and not rage and _crowd(s).size() >= Tuning.HOWL_NEAR:
		state = HOWL
		t = Tuning.HOWL_TIME
		_howl_cd = Tuning.HOWL_CD * _pace(s)
		_howled = 0.0
		Net.send_event(["ehowl", id, pos])
		return
	if _hook_cd <= 0.0 and _boss_calm(s) and _aim_hook(s):
		return
	if not at_gen and ahead and d > 85.0 and d < 230.0 and _rush_cd <= 0.0 and _boss_calm(s) and s.arena.sees(pos, goal):
		return _aim_rush(s, goal, 1.0)
	var step := s.arena.push(pos) * dt
	if d > 24.0 and not (at_gen and s.arena.gen_dist(pos) < 1.7):
		if _tick % 15 == 0 or _flow.is_empty():
			_flow = s.arena.flow([goal])
		var to := goal if d < 120.0 and s.arena.sees(pos, goal) else s.arena.next_step(_flow, pos)
		step += (to - pos).normalized() * Tuning.ELITE_SPEED * (Tuning.ELITE_RAGE_SPEED if rage else 1.0) * Tuning.DIFF_SPEED[s.diff] * (0.5 if slow > 0.0 else 1.0) * dt
	pos = s.arena.slide(pos, step, 5.0)

func _slam(k: float, s: Sim) -> void:
	state = SLAM
	t = Tuning.ELITE_SLAM_WARN * k * Tuning.DIFF_QUICK[s.diff]
	_locked = false
	Net.send_event(["btel", 0, pos, Vector2(Tuning.ELITE_SLAM_RADIUS, 0), t, id])

func _aim_rush(s: Sim, goal: Vector2, k: float) -> void:
	state = AIM
	t = Tuning.ELITE_RUSH_WARN * k * Tuning.DIFF_QUICK[s.diff]
	dir = Vector2.from_angle((goal - pos).angle())
	face = dir.angle()
	_take_aim(_near_p(s, goal))
	Net.send_event(["btel", 1, pos, dir * Tuning.ELITE_RUSH_SPEED * Tuning.ELITE_RUSH_TIME, t, id])

func _land(s: Sim) -> void:
	state = WALK
	_slam_cd = Tuning.ELITE_SLAM_CD * Tuning.DIFF_QUICK[s.diff]
	Net.send_event(["eslam", pos, Tuning.ELITE_SLAM_RADIUS])
	_smash(s, Tuning.ELITE_SLAM_RADIUS, Tuning.ELITE_SLAM_DMG)
	if s.gen_on and s.arena.gen_dist(pos) < 2.6:
		s._hit_gen(Tuning.ELITE_GEN)
	elif mark and mark.on and mark.state == Sim.NORMAL and mark.pos.distance_to(pos) < 95.0 and _spin_cd <= 0.0 and randf() < Tuning.ELITE_COMBO:
		_spin(s)  # đập xong quét luôn

func _smash(s: Sim, r: float, dmg: int) -> void:
	for p in s.ps:
		if p.pos.distance_to(pos) < r and Skills.wall(s, pos, p.pos) == null:
			s._hurt(p, dmg)
	for g: Sim.G in s.gs.duplicate():
		if g.pos.distance_to(pos) < r:
			Skills.damage(s, g, dmg * 3.0)

func _rush(s: Sim, dt: float) -> void:
	var move := dir * Tuning.ELITE_RUSH_SPEED * dt
	var w := Skills.wall(s, pos, pos + move + dir * 10.0)
	if w:
		Skills.damage(s, w, 99999.0)
		return _daze(s, Tuning.ELITE_DAZE * 1.5)
	var next := s.arena.slide(pos, move, 5.0)
	if next.distance_to(pos + move) > move.length() * 0.6:
		return _daze(s, Tuning.ELITE_DAZE * 1.3)
	pos = next
	for p in s.ps:
		if not _struck.has(p.slot) and p.pos.distance_to(pos) < 20.0:
			_struck[p.slot] = true
			s._hurt(p, Tuning.ELITE_RUSH_DMG)
	if t <= 0.0:
		var near := _goal(s)
		if rage and not _again and near != Vector2.INF and near != Arena.GEN and _boss_calm(s):  # nổi điên thì lao thêm một lần
			_again = true
			return _aim_rush(s, near, 0.75)
		_daze(s, Tuning.ELITE_DAZE)

func _daze(s: Sim, time: float) -> void:
	state = DAZED
	t = time
	_again = false
	_rush_cd = Tuning.ELITE_RUSH_CD * _pace(s)

# ---------- Móc xích ----------
func _aim_hook(s: Sim) -> bool:
	var who: Sim.P = null
	for p in s.ps:
		var d := p.pos.distance_to(pos)
		if p.on and p.state == Sim.NORMAL and p.pin == null and p.hook == null and not p.carry and d > Tuning.HOOK_MIN and d < Tuning.HOOK_MAX \
				and (who == null or d > who.pos.distance_to(pos)) and s.arena.sees(pos, p.pos):
			who = p
	if who == null:
		return false
	state = HOOK
	_out = false
	t = Tuning.HOOK_WARN * Tuning.DIFF_QUICK[s.diff] * (1.2 if s.online() == 1 else 1.0)
	dir = (who.pos - pos).normalized()
	face = dir.angle()
	_hook_cd = Tuning.HOOK_CD * _pace(s)
	_take_aim(who)
	Net.send_event(["btel", 6, pos, dir * (Tuning.HOOK_MAX + 20.0), t, id])
	return true

func _throw(s: Sim, dt: float) -> void:
	if not _out:
		_follow(s, dt, Tuning.HOOK_SPEED)
		if t > 0.0:
			return
		_out = true
		_tip = pos
		t = (Tuning.HOOK_MAX + 20.0) / Tuning.HOOK_SPEED
		Net.send_event(["echain", id, dir, t])
		return
	for k in 2:
		var next := _tip + dir * Tuning.HOOK_SPEED * dt * 0.5
		var w := Skills.wall(s, _tip, next)
		if w:
			Skills.damage(s, w, 80.0)
			return _miss()
		_tip = next
		if s.arena.is_solid(_tip.x, _tip.y):
			return _miss()
		for p in s.ps:
			if not p.on or p.state != Sim.NORMAL or p.pin or p.hook or p.pos.distance_to(_tip) > 13.0:
				continue
			if p.flags & Sim.F_ROLL:
				Skills.dodged(p)
				continue
			if p.grace > 0.0 or Dev.has("god"):
				continue
			prey = p
			p.hook = self
			taps = 0
			chain = s.by_team(Tuning.HOOK_HP)
			state = REEL
			t = Tuning.HOOK_HOLD
			if s.job:
				s.job.drop_part(s, p)
			Net.send_event(["ehook", id, p.slot])
			return
	if t <= 0.0:
		_miss()

func _miss() -> void:
	state = DAZED
	t = 0.9

func _reel(s: Sim) -> void:
	if prey == null or not prey.on or prey.state != Sim.NORMAL:
		return let_go(s, 0.6)
	face = (prey.pos - pos).angle()
	if prey.pos.distance_to(pos) < 36.0:
		let_go(s, 0.0)
		_feinted = true
		mark = null
		_slam(Tuning.HOOK_SLAM / Tuning.ELITE_SLAM_WARN, s)
	elif t <= 0.0:
		let_go(s, 0.8)

## Thả người bị móc. Xích bị phá thì nó choáng.
func let_go(s: Sim, daze: float) -> void:
	if prey:
		prey.hook = null
		Net.send_event(["eloose", id, prey.slot])
	prey = null
	state = DAZED if daze > 0.0 else WALK
	t = daze

func struggle(s: Sim) -> void:
	taps += 1
	if taps >= s.by_team(Tuning.HOOK_TAPS):
		let_go(s, 1.6)

## Đạn của đồng đội bay cắt qua dây xích.
func cut(s: Sim, at: Vector2, dmg: float) -> bool:
	if state != REEL or prey == null or Geometry2D.get_closest_point_to_segment(at, pos, prey.pos).distance_to(at) > 7.0:
		return false
	chain -= dmg
	if chain <= 0.0:
		Net.send_event(["ecut", at])
		let_go(s, 1.8)
	return true

# ---------- Gầm thúc quân và quét ngược ----------
func _crowd(s: Sim) -> Array:
	return s.zs.filter(func(z: Sim.Z) -> bool: return z.kind != 5 and z.pos.distance_squared_to(pos) < Tuning.HOWL_RADIUS * Tuning.HOWL_RADIUS)

func _rally(s: Sim) -> void:
	state = WALK
	var ids: Array = []
	for z: Sim.Z in _crowd(s):
		z.haste = Tuning.HASTE_TIME
		ids.append(z.id)
	Net.send_event(["erally", pos, ids])

func _sweep(s: Sim) -> void:
	Net.send_event(["eslam", pos, Tuning.SPIN_RADIUS])
	_smash(s, Tuning.SPIN_RADIUS, Tuning.SPIN_DMG)
	var goal := _goal(s)
	if goal != Vector2.INF:
		face = (goal - pos).angle()
	state = DAZED
	t = 0.5

func _spin(s: Sim) -> void:
	_sore = 0.0
	_spin_cd = Tuning.SPIN_CD * _pace(s)
	state = SPIN
	t = Tuning.SPIN_WARN * Tuning.DIFF_QUICK[s.diff]
	Net.send_event(["btel", 0, pos, Vector2(Tuning.SPIN_RADIUS, 0), t])

func jolt() -> void:
	if state == WALK or state == HOWL:
		state = DAZED
		t = 0.8

func touch(p: Vector2) -> bool:
	return absf(p.x - pos.x) < 13.0 and absf(p.y - pos.y) < 10.0

## ang: hướng bay của đạn. Bay cùng hướng với mặt nó nghĩa là bắn vào lưng. Đã vỡ giáp thì bắn đâu cũng được.
func from_back(ang: float) -> bool:
	return rage and not red or absf(angle_difference(ang, face)) < Tuning.ELITE_ARC

func hit(s: Sim, dmg: float) -> void:
	if hp <= 0.0:
		return
	_sore += dmg
	if state == HOWL:
		_howled += dmg
		if _howled >= s.by_team(Tuning.HOWL_BREAK):
			state = DAZED
			t = Tuning.HOWL_DAZE
			Net.send_event(["ehush", pos])
	elif state == WALK and _sore >= s.by_team(Tuning.SPIN_NEED) and _spin_cd <= 0.0 and not rage and (not red or _kneel_cd > 0.0):
		_spin(s)
	if red:
		stagger += dmg
		if stagger >= s.by_team(Tuning.KNEEL_NEED) and _kneel_cd <= 0.0 and not state in [RUSH, REEL]:
			stagger = 0.0
			_kneel_cd = Tuning.KNEEL_CD
			state = DAZED
			t = Tuning.KNEEL_TIME
			Net.send_event(["bclear"])
			Net.send_event(["kneel", pos])
		return
	_lose(s, dmg)

func _lose(s: Sim, dmg: float) -> void:
	hp -= dmg
	if hp <= 0.0:
		if prey:
			let_go(s, 1.0)
		s.elite_down(self)
	elif not rage and (hp < hp_max / crushes + 2.0 if red else hp <= hp_max * Tuning.RAGE_AT):
		rage = true
		_rush_cd = minf(_rush_cd, 2.0)
		Net.send_event(["erage", id, pos, red])

func crush(s: Sim) -> void:
	if prey:
		let_go(s, 1.0)
	state = DAZED
	t = 2.2
	Net.send_event(["bclear"])
	_lose(s, hp_max / crushes + 1.0)
