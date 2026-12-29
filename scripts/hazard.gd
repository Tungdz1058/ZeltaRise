class_name Hazard
extends RefCounted
## Khu vực 2: khí độc, lửa, thùng dầu, túi bào tử và Kẻ Vùi Bùn. Chỉ chạy trên host. Bản thiết kế: design/1.2-dam-lay-doc.md
enum { LEAK, SPORE, PUFF, TRAIL }   # các loại đám khí; TRAIL là vệt khói sau bình rò
enum { BARREL, POD, EYE }          # EYE: mắt nhầy quanh ổ

class Prop:
	var id := 0
	var kind := 0
	var pos := Vector2.ZERO
	var hp := 1.0
	var gone := 0.0       # thùng dầu đã nổ: còn bao lâu thì có thùng khác
	var once := false     # thùng người chơi vác tới: nổ là hết

var clouds: Array = []     # [id, vị trí, bán kính, còn bao lâu, ngấm nhanh cỡ nào, loại]
var fires: Array = []      # [vị trí, bán kính, còn bao lâu, người gây ra]
var props: Array[Prop] = []
var _leak_t := Tuning.LEAK_FIRST
var _warn: Array = []      # chỗ sắp rò: [còn bao lâu, vị trí]
var _bite := 0.0
var _ids := 0
var _lurk_t := 3.0

func _init(s: Sim) -> void:
	for at in s.arena.barrels:
		_prop(BARREL, at, Tuning.BARREL_HP)

func _prop(kind: int, at: Vector2, hp: float) -> Prop:
	var o := Prop.new()
	_ids += 1
	o.id = _ids
	o.kind = kind
	o.pos = at
	o.hp = hp
	props.append(o)
	return o

func add_prop(kind: int, at: Vector2, hp: float) -> Prop:
	var o := _prop(kind, at, hp)
	Net.send_event(["prop", o.id, kind, at])
	return o

func drop_prop(o: Prop) -> void:
	props.erase(o)
	Net.send_event(["unprop", o.id])

func view() -> Dictionary:
	return {"clouds": clouds.duplicate(true), "fires": fires.map(func(f: Array) -> Array: return [f[0], f[1], f[2]]),
		"props": props.filter(func(o: Prop) -> bool: return o.gone <= 0.0).map(func(o: Prop) -> Array: return [o.id, o.kind, o.pos])}

# ---------- Mỗi bước ----------
func step(s: Sim, dt: float) -> void:
	_bite += dt
	var bite := _bite >= 0.5
	if bite:
		_bite = 0.0
	for c: Array in clouds.duplicate():
		c[3] -= dt
		if c[3] <= 0.0:
			clouds.erase(c)
	for f: Array in fires:
		f[2] -= dt
	fires = fires.filter(func(f: Array) -> bool: return f[2] > 0.0)
	_leaks(s, dt)
	_tox(s, dt, bite)
	if s.phase != Sim.PLAY:
		return
	for o in props:
		if o.gone > 0.0:
			o.gone -= dt
			if o.gone <= 0.0:
				if s._to_player(o.pos) < 60.0:  # đừng mọc ra ngay dưới chân ai
					o.gone = 1.0
				else:
					o.hp = Tuning.BARREL_HP
					Net.send_event(["prop", o.id, o.kind, o.pos])
	_burning(s, dt, bite)
	_spawn_lurkers(s, dt)

## Rò khí ngẫu nhiên: không ai biết trước ở đâu, chỉ có tiếng xì báo trước 2 giây.
func _leaks(s: Sim, dt: float) -> void:
	for w: Array in _warn.duplicate():
		w[0] -= dt
		if w[0] <= 0.0:
			_warn.erase(w)
			cloud(w[1], Tuning.LEAK_RADIUS, Tuning.LEAK_TIME, Tuning.LEAK_TOX, LEAK)
	if s.phase != Sim.PLAY or s.arena.murk or s.job.plain or s.breath > 0.0:
		return
	_leak_t -= dt
	if _leak_t > 0.0:
		return
	_leak_t = randf_range(Tuning.LEAK_GAP[0], Tuning.LEAK_GAP[1]) * Tuning.DIFF_QUICK[s.diff]
	if big() + _warn.size() >= Tuning.CLOUD_MAX or s.job.busy_air(s):
		return
	leak(s, _leak_spot(s))

func leak(_s: Sim, at: Vector2) -> void:
	_warn.append([Tuning.LEAK_WARN, at])
	Net.send_event(["leak", at])

func _leak_spot(s: Sim) -> Vector2:
	var who := s.ps.filter(func(p: Sim.P) -> bool: return p.on and p.state == Sim.NORMAL)
	for i in 60:
		var at := Vector2(randf_range(5, s.arena.span - 5), randf_range(6, Arena.H - 6)) * Arena.T
		if who.size() > 0 and randf() < 0.65:  # phần lớn là gần một người nào đó, để không phí
			at = who.pick_random().pos + Vector2.from_angle(randf() * TAU) * randf_range(20.0, 110.0)
		if at.x > 60 and at.y > 80 and at.x < s.arena.span * Arena.T - 60 and at.y < Arena.H * Arena.T - 60 and not s.arena.is_solid(at.x, at.y):
			return at
	return s.arena.supply

## Số đám khí lớn đang có.
func big() -> int:
	return clouds.filter(func(c: Array) -> bool: return c[5] < PUFF).size()

func cloud(at: Vector2, r: float, time: float, tox: float, kind: int) -> void:
	var same := clouds.filter(func(c: Array) -> bool: return maxi(c[5], SPORE) == maxi(kind, SPORE))
	if same.size() >= (6 if kind == TRAIL else Tuning.PUFF_MAX if kind == PUFF else Tuning.CLOUD_MAX):  # đám cũ nhất tan sớm, để khí không phủ kín sân
		_clear(same[0])
	_ids += 1
	clouds.append([_ids, at, r, time, tox, kind])
	Net.send_event(["gas", _ids, at, r, time, kind])

func _clear(c: Array) -> void:
	clouds.erase(c)
	Net.send_event(["ungas", c[0]])

func spores(_s: Sim, at: Vector2) -> void:
	cloud(at, Tuning.SPORE_RADIUS, Tuning.SPORE_TIME, Tuning.SPORE_TOX, SPORE)

## Đạn của Kẻ Phun Độc rơi xuống.
func puff(s: Sim, at: Vector2) -> void:
	for p in s.ps:
		if p.pos.distance_to(at) < Tuning.PUFF_RADIUS:
			s._hurt(p, Tuning.PUFF_DMG)
	cloud(at, Tuning.PUFF_RADIUS, Tuning.PUFF_TIME, Tuning.PUFF_TOX, PUFF)

## Khí ở chỗ này độc cỡ nào: 0 là sạch, 1 là đầy thanh sau TOX_FILL giây.
func toxic(s: Sim, p: Sim.P) -> float:
	var k := 0.0
	for c: Array in clouds:
		if p.pos.distance_to(c[1]) < c[2] * 0.92:
			k = maxf(k, c[4])
	if s.arena.flood and s.arena.ground(p.pos) == Arena.WATER:
		k = maxf(k, Tuning.WATER_TOX)
	return maxf(k, s.job.toxic(s, p)) if s.job else k

func _tox(s: Sim, dt: float, bite: bool) -> void:
	for p in s.ps:
		var k := toxic(s, p) if s.phase == Sim.PLAY and p.on and p.state != Sim.OUT and not s.job.plain else 0.0
		p.sick = k
		if k > 0.0:
			p.tox = minf(1.0, p.tox + dt * k / Tuning.TOX_FILL * (Tuning.TOX_SUIT if p.suit else 1.0) * (Tuning.TOX_USED if s.round_no >= 9 else 1.0))
		else:
			p.tox = maxf(0.0, p.tox - dt / Tuning.TOX_FADE)
		if bite and p.tox >= 1.0:
			s.poison(p, Tuning.TOX_DMG)
			Net.send_fx(["cough", p.slot])

# ---------- Lửa ----------
func flame(_s: Sim, at: Vector2, slot: int, r := Tuning.FLAME_RADIUS, time := Tuning.FLAME_TIME) -> void:
	fires.append([at, r, time, slot])
	Net.send_event(["flame", at, r, time])
	for c: Array in clouds.duplicate():
		if c[1].distance_to(at) < c[2] + r * 0.6:
			_clear(c)

func ignite(z: Sim.Z, _slot := -1) -> void:
	z.burn = 99.0 if z.kind == 10 else Tuning.BURN_TIME
	if z.kind == 7 and not z.bare:
		z.bare = true
		Net.send_fx(["bare", z.id])

func hot(at: Vector2, pad := 0.0) -> bool:
	return fires.any(func(f: Array) -> bool: return f[0].distance_to(at) < f[1] + pad)

func _burning(s: Sim, dt: float, bite: bool) -> void:
	for z in s.zs:
		if z.burn > 0.0:
			z.burn -= dt
			if bite:
				s.harm(z, Tuning.TAR_BURN if z.kind == 10 else Tuning.BURN_DMG, -1, -PI / 2, z.pos, Gore.FIRE)
	for f: Array in fires:
		for e: Elite in s.elites:
			if e.pos.distance_to(f[0]) < f[1] + 6.0:
				e.scorch(s)
				if bite:
					e.hit(s, Tuning.FLAME_DMG)
		if not bite:
			continue
		for z in s.zs:
			if z.hp > 0 and z.pos.distance_to(f[0]) < f[1]:
				ignite(z)
				s.harm(z, Tuning.FLAME_DMG, f[3], -PI / 2, z.pos, Gore.FIRE)
		for p in s.ps:
			if p.pos.distance_to(f[0]) < f[1] * 0.9:
				s._hurt(p, Tuning.FLAME_HURT)
		for o: Prop in props.duplicate():
			if o.gone <= 0.0 and o.kind != EYE and o.pos.distance_to(f[0]) < f[1]:   # mắt nhầy ướt sũng, lửa không ăn thua, phải bắn
				_hit(s, o, 12.0 if o.kind == BARREL else 30.0, f[3])

# ---------- Đạn và vụ nổ ----------
## Viên đạn chạm phải thứ gì của đầm lầy. Trả về true nếu nó dừng lại ở đó.
func shot(s: Sim, b: Sim.B) -> bool:
	var fire := b.gun == Items.FLAME
	if fire:
		for c: Array in clouds.duplicate():
			if c[1].distance_to(b.pos) < c[2] * 0.6:
				_clear(c)
				Net.send_fx(["flash", c[1], c[2]])
	for o: Prop in props:
		if o.gone <= 0.0 and absf(b.pos.x - o.pos.x) < 9.0 and absf(b.pos.y - o.pos.y) < 9.0:
			_hit(s, o, float(s._power(b)) * (2.0 if fire else 1.0), b.slot)
			return true
	return s.job.shot(s, b)

func _hit(s: Sim, o: Prop, dmg: float, slot: int) -> void:
	o.hp -= dmg
	if o.hp > 0.0:
		Net.send_fx(["prophit", o.id])
		return
	if o.kind != BARREL or o.once:
		drop_prop(o)
		if o.kind == BARREL:
			s.booms.append([0.05, o.pos, slot, false, true])
		return
	o.gone = Tuning.BARREL_BACK
	Net.send_event(["unprop", o.id])
	s.booms.append([0.1, o.pos, slot, false, true])

## Vụ nổ ở `at`: thùng dầu gần đó nổ dây chuyền.
func blast(s: Sim, at: Vector2, slot: int) -> void:
	for o: Prop in props.duplicate():
		if o.gone <= 0.0 and o.pos.distance_to(at) < Tuning.BOOM_RADIUS + 4.0:
			_hit(s, o, 90.0, slot)
	s.job.blast(s, at)

## Xong nhiệm vụ: khí và lửa tan hết.
func wipe(s: Sim) -> void:
	clouds.clear()
	fires.clear()
	_warn.clear()
	for p in s.ps:
		p.sick = 0.0

# ---------- Kẻ Vùi Bùn ----------
func _spawn_lurkers(s: Sim, dt: float) -> void:
	if s.job.plain or s.round_no < 8:
		return
	_lurk_t -= dt
	if _lurk_t > 0.0:
		return
	_lurk_t = Tuning.LURK_BACK / float(Tuning.LURKERS[clampi(s.online() - 1, 0, 3)]) if s.round_no == 8 else Tuning.LURK_BACK
	var most := roundi(s.by_team(Tuning.LURKERS) * Tuning.DIFF_COUNT[s.diff] * (1.0 if s.round_no == 8 else 0.25))
	if s.zs.filter(func(z: Sim.Z) -> bool: return z.kind == 4).size() >= most:
		return
	for i in 40:
		var at := Vector2(randf_range(4, s.arena.span - 4), randf_range(5, Arena.H - 5)) * Arena.T
		var d := s._to_player(at)
		if s.arena.mire[s.arena.cell(at)] == Arena.MUD and not s.arena.blocked(at.x, at.y, 6.0) and d > 110.0 and d < 420.0:
			s.spawn(at, 4)
			var z: Sim.Z = s.zs[-1]
			z.pos = at
			z.hid = true
			z.state = Sim.WALK
			z.cool = 1.0
			return

func _prey_near(s: Sim, z: Sim.Z) -> Sim.P:
	var best: Sim.P = null
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL and not p.pin and s.arena.ground(p.pos) != Arena.DRY and p.pos.distance_to(z.pos) < Tuning.LURK_SEE \
				and (best == null or p.pos.distance_to(z.pos) < best.pos.distance_to(z.pos)):
			best = p
	return best

## Nằm dưới bùn thì chỉ thấy bọt sủi. Tới gần chân ai thì trồi lên kéo, đồng đội phải bắn nó ra.
func lurk(s: Sim, z: Sim.Z, dt: float) -> void:
	if z.stun > 0.0:
		if z.prey:
			s._release(z, false)
		z.state = Sim.RECOVER
		z.t = 1.4
		return s._push(z, dt)
	if z.prey:
		return s._pounce(z, dt)
	z.t -= dt
	if not z.hid:
		if z.t <= 0.0:
			z.hid = true
			z.state = Sim.WALK
			z.cool = Tuning.LURK_REST
		return s._push(z, dt)
	if z.state == Sim.WINDUP:
		if z.t <= 0.0:
			_grab(s, z)
		return
	var p := _prey_near(s, z)
	if p == null:
		return
	var d := p.pos.distance_to(z.pos)
	if d < Tuning.LURK_REACH * 0.7 and z.cool <= 0.0:
		z.state = Sim.WINDUP
		z.t = Tuning.LURK_WARN * Tuning.DIFF_QUICK[s.diff]
		Net.send_event(["lurk", z.id, z.pos, z.t])
		return
	var next := s.arena.slide(z.pos, (p.pos - z.pos).limit_length(Tuning.LURK_SPEED * Tuning.DIFF_SPEED[s.diff] * dt), 4.0)
	if s.arena.mire[s.arena.cell(next)] == Arena.MUD:
		z.pos = next

func _grab(s: Sim, z: Sim.Z) -> void:
	z.hid = false
	z.state = Sim.RECOVER
	z.t = 1.6
	Net.send_event(["surface", z.id, z.pos])
	for p in s.ps:
		if not p.on or p.state != Sim.NORMAL or p.pin or p.hook or p.pos.distance_to(z.pos) > Tuning.LURK_REACH or s.arena.ground(p.pos) == Arena.DRY:
			continue
		if p.flags & Sim.F_ROLL:
			Skills.dodged(p)
			continue
		if p.grace > 0.0 or Dev.has("god"):
			continue
		z.prey = p
		z.held = 0.0
		z.t = 0.3
		p.pin = z
		p.taps = 0
		s.job.drop_part(s, p)
		Net.send_event(["pin", p.slot, z.id])
		return
