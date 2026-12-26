class_name Skills
## Luật kỹ năng của 4 nhân vật (GDD mục 4). Chỉ chạy trên host, dữ liệu nằm trong Sim.
enum { FORT, KENZA, BUCKER, RENNA }
enum { SHIELD, SNARE, DECOY, PULSE, SPIKES, MINE }
const M_BOOST := 1
const M_AFTER := 2
const M_GUARD := 4
const M_CORE := 8     # đang giữ Phoenix Core
const M_PIN := 64     # bị Kẻ vồ đè (bit 4, 5 là số thiết bị)
const M_CARRY := 128  # đang mang linh kiện

# ---------- Nâng cấp nhân vật ----------
## Thời gian hồi kỹ năng (Fort, Kenza, Renna).
static func wait(p: Sim.P) -> float:
	return [Tuning.SHIELD_CD, Tuning.RIG_CD, 1.0, Tuning.RUSH_CD][p.chr] * Net.legacy.trick(p.slot, p.chr, 0 if p.chr == KENZA else 1)

## Cuồng nộ hoặc Adrenaline kéo dài bao lâu.
static func span(p: Sim.P) -> float:
	return (Tuning.RAGE_TIME if p.chr == BUCKER else Tuning.RUSH_TIME) * Net.legacy.trick(p.slot, p.chr, 0)

static func _lasting(s: Sim, slot: int) -> float:
	var p := s.get_p(slot)
	return Net.legacy.trick(slot, KENZA, 1) if p and p.chr == KENZA else 1.0

# ---------- Kích hoạt ----------
static func use(s: Sim, slot: int, pos: Vector2, aim: float) -> void:
	var p := s.get_p(slot)
	if p == null or p.state != Sim.NORMAL or p.pin or s.phase > Sim.REST or pos.distance_to(p.pos) > 60.0:
		return
	match p.chr:
		FORT:
			if p.cd <= 0.0:
				p.cd = wait(p)
				_shield(s, p, pos, aim)
		KENZA:
			if p.charges > 0:
				p.charges -= 1
				if p.cd <= 0.0:
					p.cd = wait(p)
				_device(s, p, pos)
		BUCKER:
			if p.rage >= 100.0 and p.boost <= 0.0:
				p.rage = 0.0
				p.boost = span(p)
				p.after = 0.0
				Net.send_event(["boost", slot])
		RENNA:
			if p.cd <= 0.0:
				p.cd = wait(p)
				p.boost = span(p)
				p.after = 0.0
				Net.send_event(["boost", slot])

static func _shield(s: Sim, p: Sim.P, pos: Vector2, aim: float) -> void:
	var g := _add(s, SHIELD, pos, p.slot, Tuning.SHIELD_LIFE, Tuning.SHIELD_HP * Net.legacy.trick(p.slot, p.chr, 0))
	var d := Vector2.from_angle(aim)
	for k: float in [1.0, 0.7, 0.4, 0.0]:  # lùi lại nếu vướng tường
		g.pos = pos + d * Tuning.SHIELD_DIST * k
		if not s.arena.is_solid(g.pos.x, g.pos.y):
			break
	g.ang = aim
	g.a = g.pos + d.orthogonal() * Tuning.SHIELD_LEN * 0.5
	g.b = g.pos - d.orthogonal() * Tuning.SHIELD_LEN * 0.5
	Net.send_event(["gad"] + describe(g))

static func _device(s: Sim, p: Sim.P, pos: Vector2) -> void:
	var mine: Array[Sim.G] = []
	for g in s.gs:
		if g.slot == p.slot and g.kind in [SNARE, DECOY, PULSE]:
			mine.append(g)
	if mine.size() >= Tuning.RIG_ACTIVE:
		remove(s, mine[0])
	var kind := p.rig + 1
	var g := _add(s, kind, pos, p.slot, Tuning.DECOY_TIME * _lasting(s, p.slot) if kind == DECOY else Tuning.RIG_LIFE, Tuning.DECOY_HP)
	if kind == DECOY:
		g.fired = true
		g.flow = s.arena.flow([pos])
	Net.send_event(["gad"] + describe(g))

## Bẫy chế tạo, nhân vật nào cũng đặt được.
static func trap(s: Sim, p: Sim.P, kind: int, at: Vector2) -> void:
	Net.send_event(["gad"] + describe(_add(s, kind, at, p.slot, Tuning.TRAP_LIFE, 1.0)))

static func _add(s: Sim, kind: int, pos: Vector2, slot: int, life: float, hp: float) -> Sim.G:
	var g := Sim.G.new()
	s._next += 1
	g.id = s._next
	g.kind = kind
	g.pos = pos
	g.slot = slot
	g.life = life
	g.hp = hp
	g.hp_max = hp
	s.gs.append(g)
	return g

## Những gì máy khách cần để vẽ một thiết bị.
static func describe(g: Sim.G) -> Array:
	return [g.id, g.kind, g.pos, g.ang, g.slot, g.hp / g.hp_max, g.fired]

static func remove(s: Sim, g: Sim.G) -> void:
	s.gs.erase(g)
	Net.send_event(["gadx", g.id])

static func damage(s: Sim, g: Sim.G, dmg: float) -> void:
	if g.kind in [SNARE, PULSE, SPIKES, MINE]:  # bẫy nằm sát đất, không bị đánh
		return
	g.hp -= dmg
	var own := s.get_p(g.slot)
	if own:
		own.work += minf(dmg, g.hp_max) * Tuning.WORK_BLOCK
	if g.hp <= 0.0:
		remove(s, g)
	else:
		Net.send_fx(["gadhp", g.id, g.hp / g.hp_max])

# ---------- Mỗi bước ----------
static func step(s: Sim, dt: float) -> void:
	for p in s.ps:
		_player(p, dt)
	for g: Sim.G in s.gs.duplicate():
		g.t += dt
		if g.t >= g.life:
			remove(s, g)
		elif g.kind == SNARE:
			_snare(s, g)
		elif g.kind == PULSE:
			_pulse(s, g)
		elif g.kind == SPIKES:
			_spikes(s, g)
		elif g.kind == MINE and g.t > Tuning.MINE_ARM and _touched(s, g, Tuning.MINE_TRIGGER):
			_credit(s, g)
			s.booms.append([0.0, g.pos, g.slot, true])
			remove(s, g)

static func _player(p: Sim.P, dt: float) -> void:
	p.guard = maxf(0.0, p.guard - dt)
	p.guard_cd = maxf(0.0, p.guard_cd - dt)
	p.reflex_cd = maxf(0.0, p.reflex_cd - dt)
	if p.cd > 0.0:
		p.cd = maxf(0.0, p.cd - dt)
		if p.cd == 0.0 and p.chr == KENZA:
			p.charges = mini(Tuning.RIG_CHARGES, p.charges + 1)
			if p.charges < Tuning.RIG_CHARGES:
				p.cd = wait(p)
	if p.boost > 0.0:
		p.boost = maxf(0.0, p.boost - dt)
		if p.boost == 0.0:
			p.after = Tuning.TIRED_TIME if p.chr == BUCKER else Tuning.FRAIL_TIME
	elif p.after > 0.0:
		p.after = maxf(0.0, p.after - dt)
	p.rage_idle += dt
	if p.rage_idle > Tuning.RAGE_HOLD:
		p.rage = maxf(0.0, p.rage - Tuning.RAGE_DECAY * dt)

static func _snare(s: Sim, g: Sim.G) -> void:
	if g.fired:
		if s.boss and s.boss.pos.distance_to(g.pos) < Tuning.SNARE_RADIUS:
			s.boss.slow = 0.15
		for e: Elite in s.elites:
			if e.pos.distance_to(g.pos) < Tuning.SNARE_RADIUS:
				e.slow = 0.15
		for z in s.zs:
			if z.pos.distance_squared_to(g.pos) < Tuning.SNARE_RADIUS * Tuning.SNARE_RADIUS:
				z.slow = 0.15
	elif g.t > Tuning.RIG_ARM and _touched(s, g, Tuning.SNARE_TRIGGER):
		g.fired = true
		g.life = g.t + Tuning.SNARE_TIME * _lasting(s, g.slot)
		_credit(s, g)
		Net.send_event(["gadfire", g.id])

static func _pulse(s: Sim, g: Sim.G) -> void:
	if g.t < maxf(Tuning.RIG_ARM, g.next_at) or not _touched(s, g, Tuning.PULSE_TRIGGER):
		return
	g.count += 1
	g.next_at = g.t + Tuning.PULSE_GAP
	Net.send_event(["gadfire", g.id])
	_credit(s, g)
	if s.boss and s.boss.pos.distance_to(g.pos) < Tuning.PULSE_RADIUS:
		s.boss.jolt()
	for e: Elite in s.elites:
		if e.pos.distance_to(g.pos) < Tuning.PULSE_RADIUS:
			e.jolt()
	for z in s.zs:
		if z.pos.distance_to(g.pos) < Tuning.PULSE_RADIUS:
			z.stun = Tuning.PULSE_STUN * _lasting(s, g.slot)
			s.harm(z, Tuning.PULSE_DMG, g.slot, (z.pos - g.pos).angle(), z.pos)
	if g.count >= Tuning.PULSE_COUNT:
		remove(s, g)

static func _spikes(s: Sim, g: Sim.G) -> void:
	if g.t < Tuning.RIG_ARM:
		return
	var bite := g.t >= g.next_at
	var hit := 0
	for z in s.zs:
		if z.hp <= 0 or z.state == Sim.RISE or z.pos.distance_squared_to(g.pos) > Tuning.SPIKE_RADIUS * Tuning.SPIKE_RADIUS:
			continue
		z.prick = 0.2
		if bite and g.count + hit < Tuning.SPIKE_HITS:
			hit += 1
			s.harm(z, Tuning.SPIKE_DMG, g.slot, -PI / 2, z.pos)
	if hit == 0:
		return
	if g.count == 0:
		_credit(s, g)
	g.next_at = g.t + Tuning.SPIKE_GAP
	g.count += hit
	Net.send_event(["gadfire", g.id])
	if g.count >= Tuning.SPIKE_HITS:
		remove(s, g)

static func _credit(s: Sim, g: Sim.G) -> void:
	var p := s.get_p(g.slot)
	if p:
		p.work += Tuning.WORK_TRAP

static func _touched(s: Sim, g: Sim.G, r: float) -> bool:
	if s.boss and s.boss.pos.distance_to(g.pos) < r + 8.0:
		return true
	for e: Elite in s.elites:
		if e.pos.distance_to(g.pos) < r + 6.0:
			return true
	for z in s.zs:
		if z.hp > 0 and z.state != Sim.RISE and z.pos.distance_squared_to(g.pos) < r * r:
			return true
	return false

# ---------- Sim hỏi ----------
## Khiên nằm giữa hai điểm, nếu có.
static func wall(s: Sim, a: Vector2, b: Vector2) -> Sim.G:
	for g in s.gs:
		if g.kind == SHIELD and Geometry2D.segment_intersects_segment(a, b, g.a, g.b) != null:
			return g
	return null

static func lure(s: Sim, pos: Vector2) -> Sim.G:
	for g in s.gs:
		if g.kind == DECOY and g.pos.distance_squared_to(pos) < Tuning.DECOY_RADIUS * Tuning.DECOY_RADIUS:
			return g
	return null

## Hệ số sát thương người chơi phải nhận.
static func taken(p: Sim.P) -> float:
	var k := 1.0
	if p.guard > 0.0:
		k *= Tuning.GUARD_TAKEN
	if p.chr == BUCKER and p.boost > 0.0:
		k *= Tuning.RAGE_TAKEN
	if p.chr == RENNA and p.after > 0.0:
		k *= Tuning.FRAIL_TAKEN
	return k

## Fort còn ít HP: Bất khuất.
static func wounded(p: Sim.P) -> void:
	if p.chr == FORT and p.guard_cd <= 0.0 and p.hp <= p.max_hp * Tuning.GUARD_AT:
		p.guard = Tuning.GUARD_TIME
		p.guard_cd = Tuning.GUARD_CD
		Net.send_event(["guard", p.slot])

## Đòn đánh trúng lúc đang lăn: Phản xạ của Renna.
static func dodged(p: Sim.P) -> void:
	if p.chr == RENNA and p.reflex_cd <= 0.0:
		p.reflex_cd = Tuning.REFLEX_CD
		p.grace = Tuning.REFLEX_GRACE
		Net.send_event(["reflex", p.slot])

static func rage(p: Sim.P, n: float) -> void:
	if p and p.chr == BUCKER and p.boost <= 0.0 and p.after <= 0.0:
		p.rage = minf(100.0, p.rage + n * Net.legacy.trick(p.slot, p.chr, 1))
		p.rage_idle = 0.0

## Mức sẵn sàng 0..1 để vẽ ô kỹ năng.
static func meter(p: Sim.P) -> float:
	match p.chr:
		FORT:
			return 1.0 - p.cd / wait(p)
		KENZA:
			return 1.0 if p.charges >= Tuning.RIG_CHARGES else 1.0 - p.cd / wait(p)
		BUCKER:
			return p.boost / span(p) if p.boost > 0.0 else p.rage / 100.0
	return p.boost / span(p) if p.boost > 0.0 else 1.0 - p.cd / wait(p)

static func marks(p: Sim.P) -> int:
	return (M_BOOST if p.boost > 0.0 else 0) | (M_AFTER if p.after > 0.0 else 0) | (M_GUARD if p.guard > 0.0 else 0) | (M_CORE if p.core else 0) | (p.charges << 4) | (M_PIN if p.pin else 0) | (M_CARRY if p.carry else 0)
