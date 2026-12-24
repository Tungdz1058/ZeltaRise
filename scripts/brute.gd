class_name Brute
extends RefCounted
## Boss Mutated Brute (GDD mục 3.7). Chỉ chạy trên host.
## Vòng lặp: phá giáp -> choáng, lộ lõi, HP mới mất được -> giáp mọc lại và gọi thêm zombie.
enum { WALK, SLAM, AIM, CHARGE, DAZED, ROAR }

var pos := Vector2.ZERO
var hp := 1.0
var hp_max := 1.0
var armor := 1.0
var armor_max := 1.0
var open := 0.0        # còn lộ lõi bao nhiêu giây
var state := ROAR
var t := 2.4
var dir := Vector2.DOWN
var left := false
var stage := 1         # 1..3, đổi khi HP còn 2/3 và 1/3
var slow := 0.0
var goal := Vector2.ZERO
var rocks: Array = []  # đá đang rơi: [thời gian, vị trí]
var _slam_cd := 1.0
var _charge_cd := 5.0
var _rock_cd := 9.0
var _jolt_cd := 0.0
var _struck := {}
var _flow := PackedInt32Array()
var _tick := 0

func _init(players: int) -> void:
	var k: float = Tuning.BOSS_FACTOR[clampi(players - 1, 0, 3)]
	hp_max = Tuning.BOSS_HP * k
	hp = hp_max
	armor_max = Tuning.BOSS_ARMOR * k
	armor = armor_max
	pos = Tuning.BOSS_START

func step(s: Sim, dt: float) -> void:
	_tick += 1
	_slam_cd -= dt
	_charge_cd -= dt
	_rock_cd -= dt
	_jolt_cd -= dt
	slow = maxf(0.0, slow - dt)
	_fall(s, dt)
	if open > 0.0:
		open -= dt
		if open <= 0.0:
			armor = armor_max
			_roar(s)
	t -= dt
	match state:
		WALK:
			_walk(s, dt)
		SLAM:
			if t <= 0.0:
				_land(s)
		AIM:
			if t <= 0.0:
				state = CHARGE
				t = Tuning.BOSS_CHARGE_TIME
				_struck.clear()
				Net.send_event(["bcharge"])
		CHARGE:
			_charge(s, dt)
		_:
			if t <= 0.0:
				state = WALK

func quick() -> float:
	return 0.78 if stage == 3 else 1.0

func _pick(s: Sim) -> Vector2:
	var lure := Skills.lure(s, pos)
	if lure:
		return lure.pos
	var best := Vector2.INF
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and (best == Vector2.INF or p.pos.distance_squared_to(pos) < best.distance_squared_to(pos)):
			best = p.pos
	return best

func _walk(s: Sim, dt: float) -> void:
	goal = _pick(s)
	if goal == Vector2.INF:
		return
	var d := goal.distance_to(pos)
	left = goal.x < pos.x
	if d < Tuning.BOSS_SLAM_AT and _slam_cd <= 0.0:
		state = SLAM
		t = Tuning.BOSS_SLAM_WARN * quick()
		Net.send_event(["btel", 0, pos, Vector2(Tuning.BOSS_SLAM_RADIUS, 0), t])
		return
	if d > 105.0 and d < 420.0 and _charge_cd <= 0.0 and s.arena.sees_big(pos, goal):
		state = AIM
		t = Tuning.BOSS_CHARGE_WARN * quick()
		dir = (goal - pos).normalized()
		Net.send_event(["btel", 1, pos, dir * Tuning.BOSS_CHARGE_SPEED * Tuning.BOSS_CHARGE_TIME, t])
		return
	if stage >= 2 and _rock_cd <= 0.0 and d > 70.0:
		_throw(s)
	if d < 20.0:
		return
	if _tick % 15 == 0 or _flow.is_empty():
		_flow = s.arena.flow([goal], true)
	var to := goal if d < 160.0 and s.arena.sees_big(pos, goal) else s.arena.next_step(_flow, pos, true)
	var sp: float = Tuning.BOSS_SPEED[stage - 1] * (0.55 if slow > 0.0 else 1.0)
	pos = s.arena.slide_big(pos, (to - pos).normalized() * sp * dt)

func _land(s: Sim) -> void:
	state = WALK
	_slam_cd = Tuning.BOSS_SLAM_CD * quick()
	Net.send_event(["bslam", pos])
	for p in s.ps:
		if p.pos.distance_to(pos) < Tuning.BOSS_SLAM_RADIUS and Skills.wall(s, pos, p.pos) == null:
			s._hurt(p, Tuning.BOSS_SLAM_DMG)
	for g: Sim.G in s.gs.duplicate():
		if g.pos.distance_to(pos) < Tuning.BOSS_SLAM_RADIUS:
			Skills.damage(s, g, Tuning.BOSS_SLAM_DMG * 3.0)

func _charge(s: Sim, dt: float) -> void:
	var move := dir * Tuning.BOSS_CHARGE_SPEED * dt
	var w := Skills.wall(s, pos, pos + move + dir * 14.0)
	if w:  # khiên của Fort chặn được cú lao, nhưng vỡ
		Skills.damage(s, w, 99999.0)
		return _crash(s, Tuning.BOSS_CRASH_SHIELD, 2.8)
	var next := s.arena.slide_big(pos, move)
	if next.distance_to(pos + move) > move.length() * 0.6:
		return _crash(s, Tuning.BOSS_CRASH_WALL, 2.0)
	pos = next
	for p in s.ps:
		if not _struck.has(p.slot) and p.pos.distance_to(pos) < 25.0:
			_struck[p.slot] = true
			s._hurt(p, Tuning.BOSS_CHARGE_DMG)
	if t <= 0.0:
		state = WALK
		_charge_cd = Tuning.BOSS_CHARGE_CD * quick()

func _crash(s: Sim, part: float, daze: float) -> void:
	_charge_cd = Tuning.BOSS_CHARGE_CD * quick()
	Net.send_event(["bcrash", pos])
	state = DAZED
	t = daze
	if armor > 0.0:
		hit(s, armor_max * part)

## Ném đá vào chỗ từng người đang đứng.
func _throw(s: Sim) -> void:
	_rock_cd = Tuning.BOSS_ROCK_CD * quick()
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL:
			for k in stage - 1:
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

func _roar(s: Sim) -> void:
	state = ROAR
	t = 1.3
	Net.send_event(["broar"])
	var n := roundi(Tuning.BOSS_SUMMON[stage - 1] * Tuning.HOLD_K[clampi(s.online() - 1, 0, 3)])
	for i in n:
		if s.zs.size() < 45:
			var r := randf()
			s._spawn_at_gate(1 if stage >= 2 and r < 0.3 else 2 if stage == 3 and r > 0.88 else 0)

# ---------- Nhận sát thương ----------
func touch(p: Vector2) -> bool:
	return absf(p.x - pos.x) < 17.0 and absf(p.y - pos.y) < 13.0

func hit(s: Sim, dmg: float) -> void:
	if hp <= 0.0:
		return
	if armor > 0.0:
		armor -= dmg
		if armor <= 0.0:
			armor = 0.0
			open = Tuning.BOSS_OPEN
			state = DAZED
			t = Tuning.BOSS_BREAK_DAZE
			Net.send_event(["bopen", pos])
		return
	hp = maxf(0.0, hp - dmg)
	if hp <= 0.0:
		s.boss_down()
	elif hp < hp_max * (3 - stage) / 3.0:
		stage += 1
		Net.send_event(["bstage", stage])

## Bẫy xung điện: khựng ngắn, không choáng liên tục được.
func jolt() -> void:
	if _jolt_cd <= 0.0 and state != CHARGE:
		_jolt_cd = Tuning.BOSS_JOLT_CD
		state = DAZED
		t = maxf(t if state == DAZED else 0.0, 1.0)
		Net.send_event(["bclear"])
