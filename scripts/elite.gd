class_name Elite
extends RefCounted
## Kẻ bọc thép, zombie tinh anh. Chỉ chạy trên host.
## Mặt trước chặn đạn, phải bắn từ phía sau. Lao xong thì choáng, đó là lúc để vòng ra sau.
enum { WALK, SLAM, AIM, RUSH, DAZED }

static var _ids := 0
var id := 0
var pos := Vector2.ZERO
var hp := 1.0
var hp_max := 1.0
var face := PI / 2     # hướng mặt giáp
var state := DAZED
var t := 1.2
var siege := false     # nhắm vào máy phát điện
var red := false       # giáp đỏ ở tầng 2: chỉ máy dập làm mất máu, bắn lưng thì khuỵu
var stagger := 0.0
var crushes := 2
var _kneel_cd := 0.0
var slow := 0.0
var dir := Vector2.DOWN
var _slam_cd := 1.0
var _rush_cd := 4.0
var _flow := PackedInt32Array()
var _tick := 0
var _struck := {}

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
	stagger = maxf(0.0, stagger - dt * 12.0)
	slow = maxf(0.0, slow - dt)
	t -= dt
	match state:
		WALK:
			_walk(s, dt)
		SLAM:
			if t <= 0.0:
				_land(s)
		AIM:
			if t <= 0.0:
				state = RUSH
				t = Tuning.ELITE_RUSH_TIME
				_struck.clear()
				Net.send_fx(["erush", id])
		RUSH:
			_rush(s, dt)
		_:
			if t <= 0.0:
				state = WALK

func make_red(s: Sim) -> void:
	red = true
	crushes = s.by_team(Tuning.RED_HITS)

## Boss đang lao thì nó không lao cùng lúc.
func _boss_calm(s: Sim) -> bool:
	return s.boss == null or not s.boss.state in [Brute.AIM, Brute.CHARGE]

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

func _walk(s: Sim, dt: float) -> void:
	var goal := _goal(s)
	if goal == Vector2.INF:
		return
	var d := goal.distance_to(pos)
	var at_gen := siege and goal == Arena.GEN
	face = rotate_toward(face, (goal - pos).angle(), s.by_team(Tuning.ELITE_TURN) * dt)
	var ahead := absf(angle_difference(face, (goal - pos).angle())) < 0.5
	if (d < Tuning.ELITE_SLAM_AT or at_gen and s.arena.gen_dist(pos) < 1.9) and _slam_cd <= 0.0:
		state = SLAM
		t = Tuning.ELITE_SLAM_WARN * Tuning.DIFF_QUICK[s.diff]
		Net.send_event(["btel", 0, pos, Vector2(Tuning.ELITE_SLAM_RADIUS, 0), t])
		return
	if not at_gen and ahead and d > 85.0 and d < 230.0 and _rush_cd <= 0.0 and _boss_calm(s) and s.arena.sees(pos, goal):
		state = AIM
		t = Tuning.ELITE_RUSH_WARN * Tuning.DIFF_QUICK[s.diff]
		dir = Vector2.from_angle((goal - pos).angle())
		face = dir.angle()
		Net.send_event(["btel", 1, pos, dir * Tuning.ELITE_RUSH_SPEED * Tuning.ELITE_RUSH_TIME, t])
		return
	var step := s.arena.push(pos) * dt
	if d > 24.0 and not (at_gen and s.arena.gen_dist(pos) < 1.7):
		if _tick % 15 == 0 or _flow.is_empty():
			_flow = s.arena.flow([goal])
		var to := goal if d < 120.0 and s.arena.sees(pos, goal) else s.arena.next_step(_flow, pos)
		step += (to - pos).normalized() * Tuning.ELITE_SPEED * Tuning.DIFF_SPEED[s.diff] * (0.5 if slow > 0.0 else 1.0) * dt
	pos = s.arena.slide(pos, step, 5.0)

func _land(s: Sim) -> void:
	state = WALK
	_slam_cd = Tuning.ELITE_SLAM_CD * Tuning.DIFF_QUICK[s.diff]
	Net.send_event(["eslam", pos])
	for p in s.ps:
		if p.pos.distance_to(pos) < Tuning.ELITE_SLAM_RADIUS and Skills.wall(s, pos, p.pos) == null:
			s._hurt(p, Tuning.ELITE_SLAM_DMG)
	for g: Sim.G in s.gs.duplicate():
		if g.pos.distance_to(pos) < Tuning.ELITE_SLAM_RADIUS:
			Skills.damage(s, g, Tuning.ELITE_SLAM_DMG * 3.0)
	if s.gen_on and s.arena.gen_dist(pos) < 2.6:
		s._hit_gen(Tuning.ELITE_GEN)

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
		_daze(s, Tuning.ELITE_DAZE)

func _daze(s: Sim, time: float) -> void:
	state = DAZED
	t = time
	_rush_cd = Tuning.ELITE_RUSH_CD * Tuning.DIFF_QUICK[s.diff]

func jolt() -> void:
	if state == WALK:
		state = DAZED
		t = 0.8

func touch(p: Vector2) -> bool:
	return absf(p.x - pos.x) < 13.0 and absf(p.y - pos.y) < 10.0

## ang: hướng bay của đạn. Bay cùng hướng với mặt nó nghĩa là bắn vào lưng.
func from_back(ang: float) -> bool:
	return absf(angle_difference(ang, face)) < Tuning.ELITE_ARC

func hit(s: Sim, dmg: float) -> void:
	if hp <= 0.0:
		return
	if red:
		stagger += dmg
		if stagger >= s.by_team(Tuning.KNEEL_NEED) and _kneel_cd <= 0.0 and state != RUSH:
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
		s.elite_down(self)

func crush(s: Sim) -> void:
	state = DAZED
	t = 2.2
	Net.send_event(["bclear"])
	_lose(s, hp_max / crushes + 1.0)
