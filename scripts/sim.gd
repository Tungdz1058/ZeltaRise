class_name Sim
extends RefCounted
## Luật chơi. Chỉ chạy trên máy host; mọi kết quả (máu, chết, nhặt đồ) do host quyết định.
enum { NORMAL, DOWNED, OUT }
enum { PLAY, REST, WIPE, WIN }
enum { WALK, WINDUP, RECOVER, RISE }
const F_ROLL := 1
const F_USE := 2
const F_MOVE := 4
const F_SHOOT := 8
const F_RELOAD := 16
const CELL := 16.0

class P:
	var slot := 0
	var on := true
	var pos := Vector2.ZERO
	var aim := 0.0
	var flags := 0
	var state := NORMAL
	var hp := Tuning.HP_MAX
	var medkits := Tuning.MEDKIT_START
	var bleed := 0.0
	var times_down := 0
	var prog := 0.0       # tiến độ được cứu
	var grace := 0.0
	var jolt := 0.0       # vừa trúng đòn: ngắt sơ cứu
	var epoch := 0        # tăng mỗi lần host dời vị trí, để bỏ gói vị trí cũ
	var mag := Tuning.MAG
	var reserve := Tuning.RESERVE_MAX
	var heat := 0.0
	var kills := 0
	var saves := 0

class Z:
	var id := 0
	var pos := Vector2.ZERO
	var dir := Vector2.ZERO
	var knock := Vector2.ZERO
	var hp := Tuning.Z_HP
	var speed := 50.0
	var state := RISE
	var t := 0.6
	var kind := 0
	var left := false
	var foe: P

class B:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var life := Tuning.BULLET_LIFE
	var slot := 0

var arena := Arena.new()
var ps: Array[P] = []
var zs: Array[Z] = []
var bs: Array[B] = []
var drops := {}              # id: [loại, vị trí]; 0 = đạn, 1 = medkit
var phase := PLAY
var round_no := 1
var to_spawn := 0
var alive_cap := 0
var rest := 0.0
var session := 0
var step_ms := 0.0           # thời gian tính toán mỗi bước, để theo dõi hiệu năng
var _next := 1
var _tick := 0
var _spawn_t := 0.0
var _flow := PackedInt32Array()
var _hash := {}

static var _session_seq := 0

func setup(roster: Array) -> void:
	_session_seq = (_session_seq + 1) % 250
	session = _session_seq
	for i in 4:
		if not roster[i].is_empty():
			_add_player(i, roster[i].peer != 0)
	_begin_round(1)

func _add_player(s: int, on: bool) -> P:
	var p := P.new()
	p.slot = s
	p.on = on
	p.pos = arena.starts[s]
	ps.append(p)
	return p

func get_p(s: int) -> P:
	for p in ps:
		if p.slot == s:
			return p
	return null

func online() -> int:
	var n := 0
	for p in ps:
		if p.on:
			n += 1
	return n

func set_connected(s: int, on: bool) -> void:
	var p := get_p(s)
	if p == null:
		p = _add_player(s, on)
	p.on = on
	p.prog = 0.0
	p.flags = 0
	p.grace = 2.5
	if on:
		p.epoch = (p.epoch + 1) % 256
	else:
		_check_wipe()

func full_state(s: int) -> Dictionary:
	var p := get_p(s)
	var d: Array = []
	for id: int in drops:
		d.append([id, drops[id][0], drops[id][1]])
	return {"session": session, "phase": phase, "round": round_no, "drops": d, "stats": stats(),
		"pos": p.pos, "epoch": p.epoch, "mag": p.mag, "reserve": p.reserve}

func stats() -> Array:
	var o: Array = []
	for p in ps:
		o.append([p.slot, p.kills, p.saves, p.times_down])
	return o

# ---------- Nhận từ người chơi ----------
static func pack_state(p: Vector2, aim: float, flags: int, epoch: int, mag: int, reserve: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(10)
	b.encode_u16(0, int(clampf(p.x, 0, 4000) * 16))
	b.encode_u16(2, int(clampf(p.y, 0, 4000) * 16))
	b[4] = int(fposmod(aim, TAU) / TAU * 256.0) & 255
	b[5] = flags
	b[6] = epoch
	b[7] = mag
	b.encode_u16(8, reserve)
	return b

func player_state(s: int, b: PackedByteArray) -> void:
	var p := get_p(s)
	if p == null or b.size() != 10 or b[6] != p.epoch or p.state == OUT:
		return
	var to := Vector2(b.decode_u16(0), b.decode_u16(2)) / 16.0
	if not arena.is_solid(to.x, to.y):
		p.pos = to
	p.aim = b[4] / 256.0 * TAU
	p.flags = b[5]
	p.mag = mini(b[7], Tuning.MAG)
	p.reserve = mini(b.decode_u16(8), Tuning.RESERVE_MAX)

func shoot(s: int, from: Vector2, ang: float) -> void:
	var p := get_p(s)
	if p == null or p.state != NORMAL or p.heat > Tuning.FIRE_DELAY * 4.0 or from.distance_to(p.pos) > 60.0:
		return
	p.heat += Tuning.FIRE_DELAY
	var b := B.new()
	b.slot = s
	b.pos = from
	b.vel = Vector2.from_angle(ang) * Tuning.BULLET_SPEED
	bs.append(b)
	Net.send_fx(["shot", s, from, ang], Net.roster[s].get("peer", 0))

# ---------- Mỗi bước 1/60 giây ----------
func step(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick += 1
	if Dev.has("stress") and zs.size() < int(Dev.num("stress")):
		_spawn_at_gate()
	if phase == PLAY or phase == REST:
		_players(dt)
		_bullets(dt)
		_zombies(dt)
		_pickups()
		_rounds(dt)
	if _tick % 3 == 0 and not Net.solo:
		_send()
	step_ms = lerpf(step_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)

func _players(dt: float) -> void:
	for p in ps:
		p.heat = maxf(0.0, p.heat - dt)
		p.grace = maxf(0.0, p.grace - dt)
		p.jolt = maxf(0.0, p.jolt - dt)
	for p in ps:
		if p.state != DOWNED or not p.on:
			continue
		var by := _rescuer(p)
		if by:
			p.prog += dt / Tuning.REVIVE_TIME
			if p.prog >= 1.0:
				by.medkits -= 1
				if by != p:
					by.saves += 1
				p.state = NORMAL
				p.hp = Tuning.REVIVE_HP
				p.prog = 0.0
				p.grace = 1.5
				Net.send_event(["revive", p.slot, by.slot])
			continue
		p.prog = 0.0
		p.bleed -= dt
		if p.bleed <= 0.0:
			p.state = OUT
			Net.send_event(["out", p.slot])
			_check_wipe()

func _rescuer(d: P) -> P:
	if online() == 1:  # chơi một mình: tự dùng Medkit
		return d if d.medkits > 0 and d.flags & F_USE else null
	for p in ps:
		if p != d and p.on and p.state == NORMAL and p.medkits > 0 and p.jolt <= 0.0 \
				and p.flags & F_USE and not p.flags & (F_MOVE | F_ROLL) and p.pos.distance_to(d.pos) < Tuning.REVIVE_RANGE:
			if _nearest_down(p) == d:
				return p
	return null

func _nearest_down(p: P) -> P:
	var best: P = null
	var bd := 1e9
	for q in ps:
		if q != p and q.on and q.state == DOWNED:
			var d := q.pos.distance_squared_to(p.pos)
			if d < bd:
				bd = d
				best = q
	return best

func _hurt(p: P, dmg: int) -> void:
	if Dev.has("god") or p.state != NORMAL or not p.on or p.grace > 0.0 or p.flags & F_ROLL:
		return
	p.hp -= dmg
	p.grace = Tuning.HURT_GRACE
	p.jolt = 0.5
	if p.hp > 0:
		Net.send_event(["hurt", p.slot])
		return
	p.hp = 0
	p.state = DOWNED
	p.bleed = Tuning.BLEED[mini(p.times_down, Tuning.BLEED.size() - 1)]
	p.times_down += 1
	p.prog = 0.0
	Net.send_event(["down", p.slot])
	_check_wipe()

func _check_wipe() -> void:
	if phase != PLAY and phase != REST:
		return
	var alone := online() == 1
	for p in ps:
		if p.on and (p.state == NORMAL or (alone and p.state == DOWNED and p.medkits > 0)):
			return
	phase = WIPE
	Net.send_event(["phase", phase, round_no, stats()])

func _bullets(dt: float) -> void:
	var keep: Array[B] = []
	for b in bs:
		b.life -= dt
		var gone := b.life <= 0.0
		for k in 2:
			if gone:
				break
			b.pos += b.vel * dt * 0.5
			if arena.is_solid(b.pos.x, b.pos.y):
				gone = true
				break
			for z in _near(b.pos):
				if z.hp > 0 and z.pos.distance_squared_to(b.pos) < 81.0:
					gone = true
					_hit(z, b)
					break
		if not gone:
			keep.append(b)
	bs = keep

func _near(p: Vector2) -> Array[Z]:
	var o: Array[Z] = []
	var cx := int(p.x / CELL)
	var cy := int(p.y / CELL)
	for y in range(cy - 1, cy + 2):
		for x in range(cx - 1, cx + 2):
			var c: Variant = _hash.get(y * 4096 + x)
			if c:
				o.append_array(c)
	return o

func _hit(z: Z, b: B) -> void:
	z.hp -= Tuning.BULLET_DMG
	z.knock = b.vel.normalized() * Tuning.KNOCKBACK
	if z.hp > 0:
		Net.send_fx(["hit", z.id, b.pos, b.vel.angle()])
		return
	var p := get_p(b.slot)
	if p:
		p.kills += 1
	Net.send_event(["kill", z.id, z.pos, b.vel.angle(), b.slot])
	var r := randf()
	if r < Tuning.DROP_MEDKIT:
		drop(1, z.pos)
	elif r < Tuning.DROP_MEDKIT + Tuning.DROP_AMMO:
		drop(0, z.pos)

func drop(kind: int, at: Vector2) -> void:
	_next += 1
	drops[_next] = [kind, at]
	Net.send_event(["drop", _next, kind, at])

func _pickups() -> void:
	if _tick % 6 != 0:
		return
	for id: int in drops.keys():
		var d: Array = drops[id]
		for p in ps:
			if p.on and p.state == NORMAL and p.pos.distance_squared_to(d[1]) < 256.0:
				if d[0] == 1:
					if p.medkits >= Tuning.MEDKIT_MAX:
						continue
					p.medkits += 1
				elif p.reserve >= Tuning.RESERVE_MAX:
					continue
				drops.erase(id)
				Net.send_event(["take", id, p.slot, d[0]])
				break

# ---------- Zombie ----------
func _zombies(dt: float) -> void:
	_hash.clear()
	var live: Array[Z] = []
	for z in zs:
		if z.hp > 0:
			live.append(z)
			var k := int(z.pos.y / CELL) * 4096 + int(z.pos.x / CELL)
			if _hash.has(k):
				_hash[k].append(z)
			else:
				var c: Array[Z] = [z]
				_hash[k] = c
	zs = live
	var foes: Array[P] = []
	var at: Array[Vector2] = []
	for p in ps:
		if p.on and p.state == NORMAL:
			foes.append(p)
			at.append(p.pos)
	if _tick % 15 == 1 or _flow.is_empty():
		_flow = arena.flow(at)
	for z in zs:
		if z.t > 0.0:
			z.t -= dt
		if z.state == WALK:
			if (_tick + z.id) % 5 == 0:
				_think(z, foes)
			if z.foe and z.foe.state == NORMAL and z.foe.on and z.pos.distance_squared_to(z.foe.pos) < 196.0:
				z.state = WINDUP
				z.t = Tuning.Z_WINDUP
				z.left = z.foe.pos.x < z.pos.x
			else:
				z.pos = arena.slide(z.pos, z.dir * z.speed * dt, 4.0)
		elif z.t <= 0.0:
			if z.state == WINDUP:
				z.state = RECOVER
				z.t = Tuning.Z_RECOVER
				if z.foe and z.pos.distance_to(z.foe.pos) < Tuning.Z_REACH:
					_hurt(z.foe, Tuning.Z_DMG)
			else:
				z.state = WALK
		if z.knock.length_squared() > 16.0:
			z.pos = arena.slide(z.pos, z.knock * dt, 4.0)
			z.knock *= 0.84

func _think(z: Z, foes: Array[P]) -> void:
	z.foe = null
	var bd := 1e9
	for p in foes:
		var d := p.pos.distance_squared_to(z.pos)
		if d < bd:
			bd = d
			z.foe = p
	if z.foe == null:
		z.dir = Vector2.ZERO
		return
	var to: Vector2
	if bd < 8100.0 and arena.sees(z.pos + Vector2(4, 0), z.foe.pos) and arena.sees(z.pos - Vector2(4, 0), z.foe.pos):
		to = z.foe.pos - z.pos
	else:
		to = arena.next_step(_flow, z.pos) - z.pos
	var push := Vector2.ZERO
	for o in _near(z.pos):
		if o != z:
			var v := z.pos - o.pos
			var l := v.length()
			if l < 13.0:
				push += (v / l if l > 0.1 else Vector2.from_angle(z.id)) * (13.0 - l) / 13.0
	z.dir = (to.normalized() + push * 1.3).limit_length(1.0)
	z.left = to.x < 0.0

func spawn(at: Vector2) -> void:
	var z := Z.new()
	_next += 1
	z.id = _next % 65535
	z.pos = at + Vector2(randf_range(-9, 9), randf_range(-3, 3))
	z.speed = randf_range(Tuning.Z_SPEED_MIN, Tuning.Z_SPEED_MAX) + round_no
	z.kind = randi() % 3
	zs.append(z)

func _spawn_at_gate() -> void:
	var ok: Array[Vector2] = []
	for g in arena.gates:
		var far := true
		for p in ps:
			if p.on and p.state == NORMAL and p.pos.distance_to(g) < 190.0:
				far = false
		if far:
			ok.append(g)
	spawn((ok if ok.size() > 0 else arena.gates).pick_random())

## Dùng để thử tải: thả thêm n zombie ngay lập tức (host bấm F9).
func stress(n: int) -> void:
	for i in n:
		_spawn_at_gate()

# ---------- Round ----------
func _begin_round(n: int) -> void:
	round_no = n
	phase = PLAY
	var k: float = Tuning.PLAYER_FACTOR[clampi(online() - 1, 0, 3)]
	to_spawn = int(Dev.num("zombies", Tuning.ROUND_ZOMBIES[n - 1] * k))
	alive_cap = int(Dev.num("zombies", Tuning.ROUND_ALIVE[n - 1] * k))
	_spawn_t = 2.0
	Net.send_event(["phase", phase, round_no, stats()])

func remaining() -> int:
	return to_spawn + zs.size()

func _rounds(dt: float) -> void:
	if phase == REST:
		rest -= dt
		if rest <= 0.0:
			_begin_round(round_no + 1)
		return
	if to_spawn > 0:
		_spawn_t -= dt
		if _spawn_t <= 0.0 and zs.size() < alive_cap:
			_spawn_t = maxf(0.07, 0.42 - round_no * 0.07) / Tuning.PLAYER_FACTOR[clampi(online() - 1, 0, 3)]
			to_spawn -= 1
			_spawn_at_gate()
	elif zs.is_empty():
		_round_cleared()

func _round_cleared() -> void:
	if round_no >= Tuning.ROUNDS:
		phase = WIN
		Net.send_event(["phase", phase, round_no, stats()])
		return
	phase = REST
	rest = Tuning.REST_TIME
	var near := arena.starts[0]
	for p in ps:
		if p.on and p.state == NORMAL:
			near = p.pos
	for p in ps:
		if p.state == OUT:  # chỉ trở lại khi đội đã qua được Round
			p.state = NORMAL
			p.hp = Tuning.RETURN_HP
			p.pos = near
			p.epoch = (p.epoch + 1) % 256
			Net.send_event(["place", p.slot, p.pos, p.epoch])
		elif p.state == NORMAL:
			p.hp = mini(Tuning.HP_MAX, p.hp + Tuning.REST_HEAL)
	drop(1, arena.lamps[4])
	Net.send_event(["phase", phase, round_no, stats()])

# ---------- Gửi trạng thái ----------
func _send() -> void:
	var now := Time.get_ticks_msec()
	var b := PackedByteArray()
	b.resize(12 + ps.size() * 14)
	b[0] = 0
	b[1] = session
	b.encode_u32(2, now)
	b[6] = phase
	b[7] = round_no
	b.encode_u16(8, remaining())
	b[10] = maxi(0, ceili(rest))
	b[11] = ps.size()
	var o := 12
	for p in ps:
		b[o] = p.slot
		b.encode_u16(o + 1, int(p.pos.x * 16))
		b.encode_u16(o + 3, int(p.pos.y * 16))
		b[o + 5] = int(fposmod(p.aim, TAU) / TAU * 256.0) & 255
		b[o + 6] = p.flags
		b[o + 7] = p.hp
		b[o + 8] = p.state | (4 if p.on else 0)
		b[o + 9] = p.medkits
		b[o + 10] = ceili(maxf(0.0, p.bleed))
		b[o + 11] = int(clampf(p.prog, 0, 1) * 255)
		b.encode_u16(o + 12, p.kills)
		o += 14
	Net.send_snapshot(b)
	var i := 0
	while i < zs.size():
		var n := mini(130, zs.size() - i)
		b = PackedByteArray()
		b.resize(7 + n * 7)
		b[0] = 1
		b[1] = session
		b.encode_u32(2, now)
		b[6] = n
		o = 7
		for k in n:
			var z := zs[i + k]
			b.encode_u16(o, z.id)
			b.encode_u16(o + 2, int(z.pos.x * 16))
			b.encode_u16(o + 4, int(z.pos.y * 16))
			b[o + 6] = z.state | (z.kind << 2) | (16 if z.left else 0)
			o += 7
		Net.send_snapshot(b)
		i += n
