class_name Mire
extends Marsh
## Trận siêu Boss The Mireborn, bốn giai đoạn (design/1.4-the-mireborn.md). Chỉ chạy trên host.
## Người chơi không bao giờ tự sống dậy khi sang giai đoạn mới; cả đội gục thì chơi lại từ đầu trận.
enum { ROAD, GUN, DRY_UP, BED }                         # bốn giai đoạn
enum { BUILD, FIRE, ASHORE, SHELLS, SWEEP, BROKEN }     # giai đoạn 2
enum { QUIET, RUBBLE, CARRY, TURN, RUN }                # giai đoạn 3
enum { FIGHT, STORM, DYING, BLOWN }                     # giai đoạn 4
enum { DEEP, BUBBLE, UP, SPIT, STUN, ARMS, TIRED, LOW } # thân Boss đang làm gì. LOW: nhô nửa người, chưa phải lúc bắn
enum { SWIM, FLIP, GONE }                               # rùa
const ISLE := Arena.ISLE
const SPOTS: Array[Vector2] = [Vector2(1368, 218), Vector2(1140, 244), Vector2(1596, 244), Vector2(1052, 424), Vector2(1684, 424), Vector2(1368, 622)]
const SEAT := Vector2(1368, 379)                       # chỗ xạ thủ đứng
const PIVOT := Vector2(1368, 330)                       # trục xoay nòng súng
const DEPOTS: Array[Vector2] = [Vector2(1216, 366), Vector2(1520, 366)]

class Blow:             # một đòn đã báo, sắp rơi xuống
	var t := 0.0
	var at := Vector2.ZERO
	var r := 40.0
	var dmg := 10
	var tox := 0.0
	var hand := -1      # tay nào đập, -1 là không phải tay
	var what := ""      # "gun": phun vào súng, "valve": đập vào van, "slab": mảng tường, "quake"
	var near := {}      # ai vừa ở trong vùng này: lúc nào
	var gain := 0.0     # đã cộng vào thanh Nổi điên bao nhiêu

class Hand:
	var on := 0         # 0 dưới nước, 1 sắp đập, 2 kẹt trên bờ
	var t := 0.0
	var pos := Vector2.ZERO

class Turtle:
	var id := 0
	var pos := Vector2.ZERO
	var hp := 1.0
	var st := 0
	var left := 1.0     # mai còn nổi được bao nhiêu phần
	var cd := 2.0

var part := ROAD                 # đang ở giai đoạn nào
var sub := 0
var show_t := 0.0                # chuyển giai đoạn: cả trận đứng yên
var dealt := [0.0, 0.0, 0.0, 0.0]
var rage := 0.0
var raged := 0                   # đã nổi điên mấy lần ở giai đoạn này
var fury := 0.0                  # chiêu nổi điên đang diễn ra còn bao lâu
var _fury_t := 0.0
var _fury_i := 0
var act := DEEP
var act_t := 1.0
var at := SPOTS[0]
var spot_i := 0
var soft := 0.0                  # hết nhầy bao lâu nữa
var hands: Array[Hand] = [Hand.new(), Hand.new()]
var blows: Array[Blow] = []
var clock := 0.0                 # đã ở giai đoạn này bao lâu
var _hand_cd := 5.0
var _mob_t := 6.0
var _heat := {}                  # ai vừa bắn Boss bao nhiêu
var puller := -1
var pull_t := 0.0
var _pull_cd := 0.0
var rev := 0                     # Kẻ Tái Sinh ở giai đoạn này: 0 chưa ra, 1 đang đánh, 2 đã hạ
var _last := -1                  # người vừa bị nhắm
# Giai đoạn 1
var coils := [0.0, 0.0]          # còn bao lâu thì trụ đầy điện
var dive := 0.0
var _warned := false
var steps := [0, 0, 0]
var turn_k := 0.0                # quay tay ở bước hiện tại
var cans := 0                    # bit: đã nhặt bình nào
var _gate := false
var _sink := 0.0
# Giai đoạn 2
var mounts := [0.0, 0.0, 0.0, 0.0]
var _spin := [0.0, 0.0]          # người giữ kim vừa ở vùng xanh
var pipes := 0
var ammo := 0
var rider := -1
var gang := -PI / 2              # nòng súng đang chỉ hướng nào
var reload := 0.0
var jam := 0.0
var flying: Array = []           # đạn pháo đang bay: [còn bao lâu, trúng hay không, chỗ nổ]
var hits := 0
var lap := 1
var _fuel_t := [0.0, 0.0]
var turtles: Array[Turtle] = []
var _hunt := 0.0
var wash_x := 0.0                # cánh tay đang quét ngang đảo
var wash := 0                    # 0 không, 1 quét đi, 2 quét về
var _washed := {}
var fix_kind := Mini.PIPES
# Giai đoạn 3
var wall := 2
var swipe := 0                   # 0 không, 1 đang báo, 2 đang quét, 3 kẹt
var swipe_t := 0.0
var swipe_y := 0.0
var swipe_x := 0.0
var swipe_dir := 1
var _swipe_cd := 0.0
var _swiped := {}
var _swipe_gain := 0.0
var shaft := Arena.RUBBLE
var team: Array[int] = []        # ai đang khiêng trụ
var wind := 0.0
var _taps := {}
var drain := 0.0
var halted := false
var rewind := 0.0
var _valve_cd := 6.0
# Giai đoạn 4
var _quake := []                 # sóng đang lan: [tâm, bán kính, ai đã dính]
var safe := Vector2.ZERO         # vòng sạch lúc bão độc
var safe_next := Vector2.ZERO
var _safe_t := 0.0
var _lead := 2.8
var _venom := {}
var _venom_t := 0.0
var stormed := false
var _calls := 0
var _cloud_t := 9.0
var last_t := 0.0
var knocks := 0

func _init(s: Sim) -> void:
	super(s)
	call_t = 0.0        # tự thả quái, không rải đều như các phòng khác
	tars = 0
	fate = NONE
	s.arena.lake(Arena.ROAD)
	wall = s.by_team(Tuning.MB_WALL)
	for v in [Vector2(18.5, 20.7), Vector2(44.5, 21.4)]:
		s._place(Sim.D_CRATE, v * Arena.T)
	if Dev.has("mb"):   # thử thẳng một giai đoạn: --mb=2 tới 4
		_skip.call_deferred(s, int(Dev.num("mb")) - 1)

func _skip(s: Sim, k: int) -> void:
	for i in k:
		dealt[i] = pool(s, i)
	part = k - 1
	_enter(s, Dev.has("read"))
	for i in s.ps.size():
		_move(s, s.ps[i], _seat_at(i))
	if Dev.has("fury"):   # --fury: thanh Nổi điên đầy sẵn
		rage = 100.0
	var n := int(Dev.num("mbs"))   # --mbs=: nhảy tới bước giữa giai đoạn, chỉ để xem hình
	if part == GUN and n > 0:
		mounts = [1.0, 1.0, 1.0, 1.0]
		rev = 2
		sub = FIRE
		act = DEEP
		ammo = 3
		if n == 2:
			lap = int(Dev.num("lap", 1))
			_call_turtles(s)
	elif part == DRY_UP and n > 0:
		clock = 20.0
		wall = 1
		rev = 2 if n > 1 else 0
		_crack_wall(s)
		if n > 1:
			sub = RUN
			drain = 1.0
	elif part == BED and n > 0:
		rev = 2
		raged = 1
		dealt[3] = last_pool(s) * [0.0, 0.0, 0.74, 0.99][n]
		stormed = n == 3

func extra() -> Dictionary:
	return {"mire": pack()}

func busy_air(_s: Sim) -> bool:
	return true

# ---------- Máu, lớp nhầy, sự chú ý ----------
func pool(s: Sim, i: int) -> float:
	return Tuning.MB_POOL[i] * s.by_team(Tuning.MB_TEAM) * Tuning.DIFF_BOSS[s.diff]

## Chỉ còn một người đứng được: mọi việc cần hai người thì một mình cũng làm được, không thì cả trận kẹt lại.
func alone(s: Sim) -> bool:
	return s.ps.filter(func(p: Sim.P) -> bool: return _able(p)).size() <= 1

## Hai đồng hồ và trụ xoay chỉ cần hai người cùng làm khi đội có từ 3 người. Đội 2 người: một người làm, người kia dụ Boss.
func pair(s: Sim) -> bool:
	return s.online() > 2 and not alone(s)

## Phần máu còn lại trên thanh, 0 tới 1. Đội gây ít sát thương ở ba giai đoạn đầu thì giai đoạn cuối phải bắn nhiều hơn.
func life(s: Sim) -> float:
	var k := 1.0
	for i in 3:
		k -= Tuning.MB_SHARE[i] * minf(1.0, dealt[i] / pool(s, i))
	return k * (1.0 - minf(1.0, dealt[3] / last_pool(s))) if part == BED else k

func last_pool(s: Sim) -> float:
	var k := 1.0
	for i in 3:
		k -= Tuning.MB_SHARE[i] * minf(1.0, dealt[i] / pool(s, i))
	return pool(s, 3) * k / Tuning.MB_SHARE[3]

## Đạn ăn được bao nhiêu phần.
func takes() -> float:
	if soft > 0.0 or part == BED:
		return 1.0
	if part == DRY_UP and sub == RUN:
		return [1.0, 0.75, 0.5, 0.25][clampi(level() - 1, 0, 3)]
	return Tuning.MB_THICK

## Nước còn mấy nấc, 4 là đầy.
func level() -> int:
	return clampi(ceili(4.0 * drain), 0, 4) if part == DRY_UP and sub == RUN else 0 if part == BED else 4

func wound(s: Sim, dmg: float, slot: int) -> void:
	if part == BED and sub != FIGHT:
		return
	# bão độc chưa tới thì chưa hạ hẳn được nó
	dealt[part] = minf(dealt[part] + dmg, pool(s, part) if part != BED else 1e9 if stormed else last_pool(s) * (1.0 - Tuning.MB_STORM_AT) + 1.0)
	if slot >= 0:
		_heat[slot] = _heat.get(slot, 0.0) + dmg / maxf(takes(), Tuning.MB_GOO)

## Thân Boss có đang ở trên mặt nước để trúng đạn không.
func bared() -> bool:
	return part > ROAD and act in [UP, SPIT, STUN, ARMS, TIRED, LOW]

func body(p: Vector2, pad := 0.0) -> bool:
	return bared() and (((p - at + Vector2(0, 52)) / Vector2(66.0 + pad, 58.0 + pad)).length() < 1.0)

func shot(s: Sim, b: Sim.B) -> bool:
	var dmg: float = s._power(b) * Tuning.G_ARMOR[b.gun]
	for t in turtles:
		if t.st == SWIM and absf(b.pos.x - t.pos.x) < 24.0 and absf(b.pos.y - t.pos.y + 6.0) < 14.0:
			_hit_turtle(s, t, dmg)
			Net.send_fx(["mhit", b.pos, b.vel.angle(), true])
			return true
	for h in hands:
		if h.on == 2 and absf(b.pos.x - h.pos.x) < 24.0 and b.pos.y < h.pos.y + 4.0 and b.pos.y > h.pos.y - 52.0:
			wound(s, dmg * maxf(takes(), 0.5 if b.gun == Items.FLAME else Tuning.MB_GOO), b.slot)
			Net.send_fx(["mhit", b.pos, b.vel.angle(), takes() > 0.9])
			if part == ROAD:
				s.voice.say("2T5-03")
			return true
	if swipe == 3 and absf(b.pos.x - swipe_x) < 26.0 and absf(b.pos.y - swipe_y + 14.0) < 30.0:
		wound(s, dmg * maxf(takes(), 0.5 if b.gun == Items.FLAME else Tuning.MB_GOO), b.slot)
		Net.send_fx(["mhit", b.pos, b.vel.angle(), takes() > 0.9])
		return true
	if not body(b.pos):
		return false
	if part == BED and sub == DYING:
		if ready():
			_explode(s)
		else:
			Net.send_fx(["mhit", b.pos, b.vel.angle(), true])
		return true
	if part == BED and sub == STORM:
		Net.send_fx(["mhit", b.pos, b.vel.angle(), false])
		return true
	var k := maxf(takes(), 0.5 if b.gun == Items.FLAME else 0.0)   # lửa đốt được lớp nhầy
	wound(s, dmg * k, b.slot)
	if k > 0.9:
		Skills.rage(s.get_p(b.slot), Tuning.RAGE_HIT)
	Net.send_fx(["mhit", b.pos, b.vel.angle(), k > 0.9])
	return true

func blast(s: Sim, p: Vector2) -> void:
	if body(p, Tuning.BOOM_RADIUS * 0.7):
		if part == BED and sub == DYING:
			if ready():
				_explode(s)
			return
		wound(s, Tuning.BOOM_DMG_ZOMBIE * 1.6 * takes(), -1)
	for t in turtles:
		if t.st == SWIM and t.pos.distance_to(p) < Tuning.BOOM_RADIUS + 14.0:
			_hit_turtle(s, t, Tuning.BOOM_DMG_ZOMBIE)

func _attention(s: Sim, dt: float) -> void:
	_pull_cd -= dt
	pull_t -= dt
	for k: int in _heat.keys():
		_heat[k] = maxf(0.0, _heat[k] - dt * 70.0)
		if _heat[k] > s.by_team(Tuning.MB_PULL_NEED) and _pull_cd <= 0.0 and pull_t <= 0.0:
			puller = k
			pull_t = Tuning.MB_PULL
			_pull_cd = Tuning.MB_PULL + Tuning.MB_PULL_CD
			_heat.clear()
			Net.send_event(["mpull", k])
			return

func _able(p: Sim.P) -> bool:
	return p and p.on and p.state == Sim.NORMAL

## Boss ưu tiên phá người đang làm mini game. Ai bắn nó nhiều thì chỉ kéo được sự chú ý một lúc.
func target(s: Sim) -> Sim.P:
	if pull_t > 0.0 and _able(s.get_p(puller)):
		return s.get_p(puller)
	var all := s.ps.filter(func(p: Sim.P) -> bool: return _able(p))
	if all.is_empty():
		return null
	var busy := all.filter(func(p: Sim.P) -> bool: return p.duty > 0.0 or p.carry)
	if busy.size() > 0 and (all.size() == 1 or _last != busy[0].slot or randf() < 0.6):
		_last = busy[0].slot
		return busy.pick_random()
	var rest := all.filter(func(p: Sim.P) -> bool: return p.slot != _last or all.size() == 1)
	var p: Sim.P = rest.pick_random()
	_last = p.slot
	return p

# ---------- Đòn báo trước ----------
func blow(s: Sim, where: Vector2, wait: float, r: float, dmg: int, kind := 0, hand := -1, what := "", tox := 0.0) -> Blow:
	var b := Blow.new()
	b.t = wait * Tuning.DIFF_QUICK[s.diff]
	b.at = where
	b.r = r
	b.dmg = dmg
	b.hand = hand
	b.what = what
	b.tox = tox
	blows.append(b)
	if hand >= 0:
		hands[hand].on = 1
		hands[hand].t = b.t
		hands[hand].pos = where
	Net.send_event(["btel", kind, where, Vector2(r, 0), b.t])
	return b

func gain(n: float) -> void:
	rage = clampf(rage + n, 0.0, 100.0)

func _credit(b: Blow, n: float) -> void:
	var add := minf(n, Tuning.RAGE_CAP - b.gain)
	if add > 0.0:
		b.gain += add
		gain(add)

func _blows(s: Sim, dt: float) -> void:
	for b in blows.duplicate():
		b.t -= dt
		for p in s.ps:
			if _able(p) and p.pos.distance_to(b.at) < b.r:
				b.near[p.slot] = clock
		if b.t > 0.0:
			continue
		blows.erase(b)
		_land(s, b)

func _land(s: Sim, b: Blow) -> void:
	var struck := false
	for p in s.ps:
		if not _able(p):
			continue
		var inside := p.pos.distance_to(b.at) < b.r
		if inside and p.flags & Sim.F_ROLL:
			_credit(b, Tuning.RAGE_ROLL)
			s._hurt(p, b.dmg)
		elif inside:
			var was := p.lost
			s._hurt(p, b.dmg)
			if p.lost > was:
				struck = true
				gain(Tuning.RAGE_HURT)
				if b.tox > 0.0 and p.state == Sim.NORMAL:
					p.tox = minf(1.0, p.tox + b.tox)
				if p.carry and part == DRY_UP:
					drop_part(s, p)
		elif b.near.has(p.slot) and clock - b.near[p.slot] < 0.7:
			_credit(b, Tuning.RAGE_LEFT)
	for z in s.zs:
		if z.pos.distance_to(b.at) < b.r and b.hand >= 0:
			s.harm(z, 999, -1, (z.pos - b.at).angle(), z.pos, Gore.BLAST)
	Net.send_event(["mland", b.at, b.r, b.hand, b.what])
	if b.hand >= 0:
		var h := hands[b.hand]
		h.on = 2
		h.t = Tuning.MB_STUCK if not struck else 1.2
		if fury > 0.0 and part == ROAD:
			h.t = 0.35
		if part == ROAD:
			_on_coil(s, b)
	match b.what:
		"gun":
			jam = 4.0
		"valve":
			if sub == RUN and not halted:
				halted = true
				rewind = 0.0
				Net.send_event(["mhalt", true])
				s.voice.say("2T5-28")
		"slab":
			if sub == RUBBLE and b.at.distance_to(Arena.RUBBLE) < b.r + 40.0:
				_crack_wall(s)
		"quake":
			_quake.append([b.at, 18.0, {}])
			Net.send_event(["mwave", b.at])

func _hands_step(dt: float) -> void:
	for h in hands:
		if h.on == 2:
			h.t -= dt
			if h.t <= 0.0:
				h.on = 0

func _free_hand() -> int:
	for i in 2:
		if hands[i].on == 0:
			return i
	return -1

func _slam(s: Sim, p: Sim.P, lead := 0.35, dmg := Tuning.MB_SLAM_DMG) -> bool:
	var i := _free_hand()
	if i < 0 or p == null:
		return false
	var to := p.pos + p.going * (0.0 if p.carry else lead)   # người đang khiêng nặng chỉ cần đi tiếp là thoát, đứng lại thì trúng
	if s.arena.is_solid(to.x, to.y):
		to = p.pos
	blow(s, to, Tuning.MB_BUBBLE, Tuning.MB_SLAM_R, roundi(dmg * (Tuning.MB_LIGHT if rev == 1 else 1.0)), 0, i)   # Kẻ Tái Sinh còn sống thì Boss chỉ đánh nhẹ
	return true

# ---------- Mỗi bước ----------
func step(s: Sim, dt: float) -> void:
	clock += dt
	soft = maxf(0.0, soft - dt)
	_attention(s, dt)
	_pester(s, dt)
	_stabs(s, dt)
	_hands_step(dt)
	_blows(s, dt)
	if s.phase != Sim.PLAY:
		return
	for p in s.ps:
		if p.carry:
			p.duty = 0.4
			if not _able(p):
				drop_part(s, p)
	_waves(s, dt)
	_mobs(s, dt)
	_rage(s, dt)
	var mid := Vector2.ZERO
	var n := 0
	for p in s.ps:
		if _able(p):
			mid += p.pos
			n += 1
	if n > 0:   # tiếp tế rơi gần đội
		mid /= n
		s.arena.supply = Vector2(clampf(mid.x, 60.0, 900.0), 23.4 * 16.0) if part == ROAD else ISLE + Vector2(0, 74)
	match part:
		ROAD:
			_road(s, dt)
		GUN:
			_gun(s, dt)
		DRY_UP:
			_dry(s, dt)
		BED:
			_bed(s, dt)

## Ai còn đứng được cũng đang khiêng trụ, không ai rảnh tay bắn: Boss và quái chậm lại.
func _laden(s: Sim) -> float:
	return Tuning.MB_LADEN if part == DRY_UP and team.size() > 0 and not s.ps.any(func(p: Sim.P) -> bool: return _able(p) and not p.carry) else 1.0

## Quái nhỏ lai rai do Boss gọi.
func _mobs(s: Sim, dt: float) -> void:
	_mob_t -= dt / _laden(s)
	if _mob_t > 0.0 or part == BED and sub != FIGHT or part == GUN and sub in [ASHORE, SWEEP] or part == ROAD and _gate:
		return
	_mob_t = s.by_team(Tuning.MB_MOB[part]) / Tuning.DIFF_COUNT[s.diff] * (2.4 if rev == 1 else 1.0)
	if s.zs.size() < roundi(s.by_team(Tuning.MB_MOB_CAP) * Tuning.DIFF_COUNT[s.diff]):
		s._spawn_at_gate(-1, true)

func _reborn(s: Sim, taste: int, k: float) -> void:
	rev = 1
	var e := s.spawn_elite()
	e.hp_max *= k * s.by_team(Tuning.MB_REV)
	e.hp = e.hp_max
	var r: Reviver = e
	r.lives = 0
	r.taste = taste
	r._hook_cd = 3.0 if taste == 1 else 9.0
	r._root_cd = 3.0 if taste == 2 else 8.0
	r._leap_cd = 3.0 if taste == 3 else 12.0
	s.voice.say("2T5-09" if part == ROAD else "2T5-16" if part == GUN else "", 0.8)

func elite_dead(s: Sim, _p: Vector2) -> void:
	if rev == 1 and s.elites.is_empty():
		rev = 2
		if part == GUN and sub == BUILD:
			Net.send_event(["mopen"])

# ---------- Thanh Nổi điên ----------
func _rage(s: Sim, dt: float) -> void:
	if fury > 0.0:
		fury -= dt
		_fury(s, dt)
		if fury <= 0.0:
			_spent(s)
		return
	if rage < 100.0 or raged >= Tuning.RAGE_MAX or rev == 1 or s.tale.on():
		return
	match part:
		ROAD:
			if dive > 0.0 or _gate:
				return
			fury = 5.4
		GUN:
			if sub != FIRE or act != DEEP or not flying.is_empty():
				return
			fury = 6.5
			s.arena.whirl = 58.0
		DRY_UP:
			if sub == QUIET or swipe != 0:
				return
			fury = 5.2
		BED:
			if sub != FIGHT:
				return
			fury = Tuning.MB_QUAKES * Tuning.MB_QUAKE_GAP + 0.4
	raged += 1
	rage = 0.0
	_fury_t = 0.9
	_fury_i = 0
	Net.send_event(["mrage", part])
	s.voice.say("2T5-07", 0.8)

func _fury(s: Sim, dt: float) -> void:
	_fury_t -= dt
	if _fury_t > 0.0:
		return
	var p := target(s)
	match part:
		ROAD:   # hai tay đập nối nhau chạy dọc con đường, đuổi theo cả đội
			_fury_t = 0.62
			if p and _fury_i < 7:
				var from := p.pos.x - 150.0
				blow(s, Vector2(clampf(from + _fury_i * 48.0, 60.0, 920.0), 23.0 * 16.0 + (22.0 if _fury_i % 2 else -22.0)), 0.95, 47.0, Tuning.MB_SLAM_DMG, 0, _fury_i % 2)
				_fury_i += 1
		GUN:    # nước độc hất lên quanh mép đảo
			_fury_t = 0.5
			for i in 2:
				var a := randf() * TAU
				blow(s, ISLE + Vector2(cos(a) * 150.0, sin(a) * 84.0), 1.0, 30.0, 12, 4, -1, "splash", 0.2)
		DRY_UP: # ném từng mảng tường
			_fury_t = 1.1
			if p and _fury_i < 4:
				blow(s, p.pos + p.going * (0.0 if p.carry else 0.5), 1.35, 42.0, 24, 2, -1, "slab")
				_fury_i += 1
		BED:    # động đất
			_fury_t = Tuning.MB_QUAKE_GAP
			if _fury_i < Tuning.MB_QUAKES:
				blow(s, at + Vector2(30.0 if _fury_i % 2 else -30.0, 12), 0.55, 60.0, 20, 0, -1, "quake")
				_fury_i += 1

## Nổi điên xong thì kiệt sức.
func _spent(s: Sim) -> void:
	Net.send_event(["mspent", part])
	match part:
		ROAD:
			for h in hands:
				h.on = 2
				h.t = 5.0
				if h.pos == Vector2.ZERO:
					h.pos = s.arena.supply
			_hand_cd = 5.5
		GUN:
			s.arena.whirl = 0.0
			spot_i = 0
			at = SPOTS[0] + Vector2(0, 10)
			act = TIRED
			act_t = 9.0
		DRY_UP:
			soft = maxf(soft, 5.0)
			_swipe_cd = 5.5
			_hand_cd = 5.5
		BED:
			act = TIRED
			act_t = Tuning.MB_TIRED

## Vòng sóng lan ra trên mặt đất: lướt xuyên qua.
func _waves(s: Sim, dt: float) -> void:
	for w: Array in _quake.duplicate():
		var was: float = w[1]
		w[1] += Tuning.BOSS_WAVE_SPEED * dt
		for p in s.ps:
			var d := p.pos.distance_to(w[0])
			if not _able(p) or w[2].has(p.slot) or d < was - 5.0 or d > w[1] + 5.0:
				continue
			w[2][p.slot] = true
			if p.flags & (Sim.F_ROLL | Sim.F_AIR):
				gain(4.0)
			if p.flags & Sim.F_AIR:      # nhảy qua được
				continue
			var lost := p.lost
			s._hurt(p, 14)
			if p.lost > lost:
				gain(Tuning.RAGE_HURT)
		if w[1] > Tuning.BOSS_WAVE_MAX:
			_quake.erase(w)

# ---------- Chuyển giai đoạn ----------
func _enter(s: Sim, scene := true) -> void:
	part += 1
	sub = 0
	s.voice._later.clear()   # lời của giai đoạn trước mà chưa kịp nói thì thôi
	clock = 0.0
	rage = 0.0
	raged = 0
	fury = 0.0
	rev = 0
	blows.clear()
	stabs.clear()
	_quake.clear()
	_nags.clear()
	_heat.clear()
	turtles.clear()
	team.clear()
	flying.clear()
	s.arena.floats.clear()
	s.arena.whirl = 0.0
	swipe = 0
	wash = 0
	rider = -1
	_mob_t = Tuning.MB_CALM
	for h in hands:
		h.on = 0
	for p in s.ps:
		if p.carry:
			p.carry = false
	s.sweep(at)
	Net.send_event(["bclear"])
	s.arena.lake([Arena.ROAD, Arena.ISLAND, Arena.BANKS, Arena.BED][part])
	var home := ISLE + Vector2(0, 78)
	match part:
		GUN:
			s.arena.hatch(0, true)
			at = SPOTS[0]
			act = LOW
			act_t = 0.0
			_hand_cd = 6.0
			for i in s.ps.size():   # cả đội đã chạy lên đảo; người gục và người bị loại cũng được đưa theo
				_move(s, s.ps[i], _seat_at(i))
			for id: int in s.drops.keys():
				if s.drops[id][1].x < Arena.SEAL:
					s.drops.erase(id)
					Net.send_event(["take", id, -1, 0, 0])
		DRY_UP:
			for id: int in s.drops.keys():   # bình nhiên liệu không còn dùng nữa
				if s.drops[id][0] == 5:
					s.drops.erase(id)
					Net.send_event(["take", id, -1, 5, 0])
			at = SPOTS[0]
			act = LOW
			_hand_cd = 8.0
			_swipe_cd = Tuning.MB_QUIET
			show_t = 4.6
			s.voice.say("2T5-21", 5.0)
		BED:
			at = SPOTS[0] + Vector2(0, 8)
			act = UP
			act_t = 2.0
			show_t = 4.6
			s.voice.chain(["2T5-29", "2T5-30"], 5.0)
	for i in s.online() + 1:
		s.drop(0, home + Vector2((i - s.online() * 0.5) * 22.0, 0))
	_kits(s)
	Net.send_event(["mpart", part, show_t])
	if part == GUN and scene and Net.tales:
		s.tale.start(["2BS" if s._unseen(Tale.RISE) else "2C6"], 0)
	if part == GUN:
		s.voice.chain(["2T5-12", "2T5-13"], 1.5)

## Chỗ đứng của từng người khi lên đảo: dải trống phía dưới, không chạm bệ máy nào.
static func _seat_at(i: int) -> Vector2:
	return ISLE + Vector2(-42 + 28 * i, 84)

## Thua là đánh lại từ đầu, nên đầu mỗi giai đoạn và giữa giai đoạn 2, 3 đều có mỗi người một Medkit.
func _kits(s: Sim) -> void:
	var n := maxi(2, s.online())   # một mình thì không có ai cứu nên được hai
	for i in n:
		s.drop(1, ISLE + Vector2((i - (n - 1) * 0.5) * 34.0, 100))

func _move(s: Sim, p: Sim.P, to: Vector2) -> void:
	if p.pin:
		s._release(p.pin, false)
	if to != SEAT:   # không bao giờ đặt ai vào trong vật cản
		var from := to
		for k in 48:
			if not s.arena.blocked(to.x, to.y, 7.0):
				break
			to = from + Vector2.from_angle(k * 0.785) * (6.0 + 6.0 * (k / 8))
	p.pos = to
	p.was = to
	p.epoch = (p.epoch + 1) % 256
	Net.send_event(["place", p.slot, p.pos, p.epoch, true])

## Trận đứng yên trong lúc máy quay lia: không ai mất máu, đồng hồ chờ cứu cũng dừng.
func show(s: Sim, dt: float) -> void:
	show_t -= dt
	if part == BED and sub == BLOWN and show_t <= 0.0:
		s.mire_down()

# ---------- Giai đoạn 1: con đường chìm ----------
func isle(s: Sim, p: Vector2) -> int:
	for i in s.arena.isles.size():
		if s.arena.isles[i].grow(3.0).has_point(p):
			return i
	return -1

func relics() -> int:
	return steps.filter(func(n: int) -> bool: return n >= Tuning.MB_STEPS).size()

func _road(s: Sim, dt: float) -> void:
	for i in 2:
		if coils[i] > 0.0:
			coils[i] -= dt
			if coils[i] <= 0.0:
				Net.send_event(["mcoil", i, true])
				s.voice.say("2T5-10")
	for i in s.arena.cans.size():
		if not cans & (1 << i) and s.ps.any(func(p: Sim.P) -> bool: return _able(p) and p.pos.distance_to(s.arena.cans[i]) < 17.0):
			cans |= 1 << i
			Net.send_event(["mcan", i])
	if clock > 6.0:
		s.voice.say("2T5-02")
	if _gate:
		return _to_gate(s, dt)
	if relics() == 3 and cans == 3 and rev != 1:
		_gate = true
		_sink = 26.0
		s.arena.hatch(0, false)
		Net.send_event(["mgate"])
		s.voice.say("2T5-11", 0.6)
		return
	if dive > 0.0:
		dive -= dt
		if dive <= 5.0 and not _warned:
			_warned = true
			Net.send_event(["mback"])
			s.voice.say("2T5-06" if s.online() > 1 else "")
		if dive <= 0.0:
			_return(s)
		return
	if rev == 0 and relics() >= 2:
		return _reborn(s, 1, 1.0)
	_hand_cd -= dt
	if _hand_cd > 0.0 or fury > 0.0:
		return
	_hand_cd = s.by_team(Tuning.MB_HAND_CD) * Tuning.DIFF_QUICK[s.diff] * (1.8 if rev == 1 else 1.0) * randf_range(0.9, 1.15)
	if (s.online() == 1 or rev == 1) and hands.any(func(h: Hand) -> bool: return h.on != 0):
		_hand_cd = 0.4
		return
	_slam(s, target(s))

## Tay đập trúng trụ phát điện đang đầy: nhầy cháy hết, Boss phải lặn.
func _on_coil(s: Sim, b: Blow) -> void:
	for i in 2:
		var c := s.arena.spots_of(Arena.COIL)[i]
		if coils[i] > 0.0 or dive > 0.0 or _gate or c.distance_to(b.at) > b.r + 12.0:
			continue
		coils[i] = Tuning.MB_COIL
		dive = s.by_team(Tuning.MB_DIVE)
		_warned = false
		fury = 0.0
		wound(s, pool(s, 0) * 0.12, -1)
		for h in hands:
			h.on = 0
		blows.clear()
		Net.send_event(["bclear"])
		Net.send_event(["mzap", i, c, dive])
		for z in s.zs:   # điện giật chết quái quanh trụ, không hại người chơi
			if z.pos.distance_to(c) < 95.0:
				s.harm(z, 999, -1, (z.pos - c).angle(), z.pos, Gore.BLAST)
		s.voice.say("2T5-04", 0.5)
		s.voice.say("2T5-05", 4.2)
		return

## Hết giờ lặn: ai còn trên bệ thì bị hất về đường.
func _return(s: Sim) -> void:
	_hand_cd = 1.5
	Net.send_event(["msurge"])
	for p in s.ps:
		var i := isle(s, p.pos)
		if i < 0 or not _able(p):
			continue
		s._hurt(p, roundi(p.max_hp * Tuning.MB_BACK))
		p.tox = minf(1.0, p.tox + 0.25)
		_move(s, p, Vector2(p.pos.x, 21.0 * 16.0 if p.pos.y < 320.0 else 25.0 * 16.0))

## Cổng đã mở: con đường chìm dần sau lưng.
func _to_gate(s: Sim, dt: float) -> void:
	_sink -= dt
	_hand_cd -= dt
	if _hand_cd <= 0.0:
		_hand_cd = 2.4
		var last: Sim.P = null
		for p in s.ps:
			if _able(p) and p.pos.x < Arena.SEAL and (last == null or p.pos.x < last.pos.x):
				last = p
		if last:
			_slam(s, last, 0.0)
	var out := s.ps.filter(func(p: Sim.P) -> bool: return _able(p) and p.pos.x < Arena.SEAL + 40.0)
	if out.is_empty() or _sink <= 0.0 and out.size() < s.ps.filter(func(p: Sim.P) -> bool: return _able(p)).size():
		_enter(s)

# ---------- Giai đoạn 2: pháo lửa ----------
func _near_spot(s: Sim, p: Sim.P, kind: int) -> int:
	return s._by(p, kind)

func built(s: Sim, i: int) -> bool:
	return mounts[i] >= 1.0 if i < 2 else mounts[2] >= 1.0 and mounts[3] >= 1.0

func done(s: Sim) -> int:
	return int(built(s, 0)) + int(built(s, 1)) + int(built(s, 2))

## Món thứ ba chỉ lắp được khi Kẻ Tái Sinh đã chết.
func locked(s: Sim) -> bool:
	return done(s) >= 2 and rev != 2

func _gun(s: Sim, dt: float) -> void:
	reload = maxf(0.0, reload - dt)
	jam = maxf(0.0, jam - dt)
	_turtles(s, dt)
	_tap_isle(s, dt)
	match sub:
		BUILD:
			_build(s, dt)
		FIRE:
			_fire(s, dt)
		ASHORE:
			act_t -= dt
			if act_t <= 0.0:
				_call_turtles(s)
		SHELLS:
			_hunt -= dt
			if turtles.all(func(t: Turtle) -> bool: return t.st != SWIM) and _hunt > 3.0:
				_hunt = 3.0
			if _hunt <= 0.0:
				sub = SWEEP
				act = ARMS
				act_t = Tuning.MB_RAISE
				wash = 0
				Net.send_event(["marms", act_t])
				s.voice.say("2T5-19")
		SWEEP:
			_sweep(s, dt)

## Đòn nhẹ xen giữa: tay đập lên đảo.
func _tap_isle(s: Sim, dt: float) -> void:
	if fury > 0.0 or sub in [ASHORE, SWEEP]:
		return
	_hand_cd -= dt
	if _hand_cd > 0.0:
		return
	var gap := 2.3 if not sub in [BUILD, BROKEN] else 2.5 if s.online() == 1 else 1.5   # một mình thì phải chừa đủ lâu để làm xong một mini game
	_hand_cd = s.by_team(Tuning.MB_HAND_CD) * gap * (1.6 if rev == 1 else 1.0) * Tuning.DIFF_QUICK[s.diff]
	if hands.any(func(h: Hand) -> bool: return h.on != 0):
		return
	_slam(s, target(s))

func _build(s: Sim, dt: float) -> void:
	var was := done(s)
	if was == 2 and rev == 0:
		return _reborn(s, 0, 1.3)
	var by := _hands(s, Arena.MOUNT, 0)
	if by.size() > 0 and mounts[0] < 1.0 and not locked(s):
		mounts[0] = minf(1.0, mounts[0] + dt / s.by_team(Tuning.MB_WELD))
		by[0].duty = 0.4
		by[0].work += dt
		nag(s, "mount", 0, mounts[0], s.arena.spots_of(Arena.MOUNT)[0])
	for k in 2:
		_spin[k] -= dt
		var who := _hands(s, Arena.MOUNT, 2 + k)
		if who.size() > 0 and mounts[2 + k] < 1.0 and not locked(s):
			_spin[k] = 0.35
			who[0].duty = 0.4
			who[0].work += dt
	var one := not pair(s)   # giữ đồng hồ nào cũng được
	if one and (_spin[0] > 0.0 or _spin[1] > 0.0) or _spin[0] > 0.0 and _spin[1] > 0.0:
		for k in 2:
			mounts[2 + k] = minf(1.0, mounts[2 + k] + dt / s.by_team(Tuning.MB_GAUGE))
			if _spin[k] > 0.0:
				nag(s, "mount", 2 + k, mounts[2 + k], s.arena.spots_of(Arena.MOUNT)[2 + k])
	_built(s, was)

func _built(s: Sim, was: int) -> void:
	var now := done(s)
	if now == was:
		return
	Net.send_event(["mfit", now])
	if now < 3:
		_horde(s, 6.0 if now == 1 else 3.0)   # món thứ hai xong thì đã có Kẻ Tái Sinh
		_mob_t = 5.0
		s.voice.say("2T5-14" if now == 1 else "2T5-15", 0.4)
		return
	sub = FIRE
	act = DEEP
	act_t = 5.0
	s.voice.say("2T5-17", 0.5)

func _fire(s: Sim, dt: float) -> void:
	for i in 2:   # hai chỗ để bình nhiên liệu ở hai đầu đảo
		_fuel_t[i] -= dt
		if _fuel_t[i] <= 0.0 and not s.drops.values().any(func(d: Array) -> bool: return d[0] == 5 and d[1].distance_to(DEPOTS[i]) < 30.0):
			_fuel_t[i] = Tuning.MB_FUEL
			if ammo + 3 * s.ps.filter(func(p: Sim.P) -> bool: return p.carry).size() < 9:
				s.drop(5, DEPOTS[i])
	for p in s.ps:
		if p.carry and p.pos.distance_to(ISLE) < 48.0 and ammo <= 3:
			p.carry = false
			ammo += Tuning.MB_SHOTS
			p.work += Tuning.WORK_SWITCH
			Net.send_event(["mload", p.slot, ammo])
	var g := s.get_p(rider)
	if g and (not _able(g) or g.pin or g.pos.distance_to(SEAT) > 26.0):
		rider = -1
	elif g:
		g.duty = 0.4
		gang = rotate_toward(gang, g.aim, Tuning.MB_TURN * dt)
	for x: Array in flying.duplicate():
		x[0] -= dt
		if x[0] <= 0.0:
			flying.erase(x)
			_bang(s, x)
	if fury > 0.0:
		return
	act_t -= dt
	if act_t > 0.0:
		return
	match act:
		DEEP:
			act = BUBBLE
			act_t = Tuning.MB_SEEN
			var all := range(6)
			all.erase(spot_i)
			all.shuffle()
			if s.online() == 1:   # một mình thì không bắt quay hẳn ra sau
				all = all.filter(func(i: int) -> bool: return i != 5)
			spot_i = all[0]
			at = SPOTS[spot_i]
			var fake := []
			if lap > 1:
				for i in (1 if s.online() < 3 else 2):
					fake.append(SPOTS[all[1 + i]])
			Net.send_event(["mseen", at, fake, act_t])
		BUBBLE:
			act = UP
			act_t = s.by_team(Tuning.MB_UP)
			Net.send_event(["mup", at])
		UP:
			act = SPIT
			act_t = 1.3
			blow(s, SEAT, 1.15, 58.0, 15, 4, -1, "gun", 0.4)
		SPIT, TIRED:
			_down()

func _down() -> void:
	act = DEEP
	act_t = 1.6
	Net.send_event(["mdown", at])

## Xạ thủ bóp cò.
func fire(s: Sim, p: Sim.P) -> void:
	if part != GUN or sub != FIRE or rider != p.slot or ammo <= 0 or reload > 0.0 or jam > 0.0:
		return
	ammo -= 1
	reload = Tuning.MB_RELOAD
	var d := Vector2.from_angle(gang)
	var v := at - Vector2(0, 46) - PIVOT
	var ok := act in [UP, SPIT, TIRED] and v.dot(d) > 0.0 and absf(v.cross(d)) < 52.0
	var far := v.dot(d) if ok else 420.0
	flying.append([far / 760.0, ok, PIVOT + d * far])
	Net.send_event(["mshell", gang, far, ok])

func _bang(s: Sim, x: Array) -> void:
	if not x[1] or not act in [UP, SPIT, TIRED]:
		Net.send_event(["mmiss", x[2]])
		return
	hits += 1
	wound(s, pool(s, 1) * Tuning.MB_BANG, rider)
	Net.send_event(["mbang", x[2], hits])
	blows = blows.filter(func(b: Blow) -> bool: return b.what != "gun")
	if hits < Tuning.MB_HITS:
		if act == TIRED:   # đang kiệt sức thì chịu thêm phát nữa cũng được
			act_t = minf(act_t, 4.0)
			return
		return _down()
	hits = 0
	sub = ASHORE
	act = STUN
	act_t = Tuning.MB_ASHORE
	soft = Tuning.MB_ASHORE
	at = SPOTS[0] + Vector2(0, 26)
	spot_i = 0
	rider = -1
	blows.clear()
	for h in hands:
		h.on = 0
	Net.send_event(["bclear"])
	Net.send_event(["mashore", at])
	s.voice.say("2T5-18", 0.4)

## Lên bệ súng hoặc rời bệ.
func ride(s: Sim, p: Sim.P) -> void:
	if part != GUN or sub != FIRE:
		return
	if rider == p.slot:
		rider = -1
	elif rider < 0 and not p.carry and s._by(p, Arena.CANNON) >= 0:
		rider = p.slot
		_move(s, p, SEAT)

# ---------- Rùa và cú quét ----------
func _call_turtles(s: Sim) -> void:
	sub = SHELLS
	act = LOW
	at = SPOTS[0]
	soft = 0.0
	_hunt = Tuning.MB_HUNT
	turtles.clear()
	var able := s.ps.filter(func(p: Sim.P) -> bool: return _able(p)).size()
	var n := mini(s.by_team(Tuning.MB_TURTLES), able + 1)
	var far := 0 if s.online() == 1 or n < 3 else (1 if lap == 1 else n / 2)   # con xa phải nhảy qua con gần
	var a0 := randf_range(-0.35, 0.35)
	var ring := [0.42, 2.72, 1.57, 1.0, 2.14]   # nửa dưới và hai bên đảo, tránh chỗ Boss đứng
	for i in n - far:
		_add_turtle(s, _shore(s, ring[i] + a0 * 0.4, 30.0))
	for i in far:
		var base := turtles[i]
		_add_turtle(s, base.pos + (base.pos - ISLE).normalized() * 54.0)
	Net.send_event(["mturtles", n])
	s.voice.say("2T5-20", 0.3)

func _add_turtle(s: Sim, p: Vector2) -> void:
	var t := Turtle.new()
	t.id = turtles.size()
	t.pos = p
	t.hp = s.by_team(Tuning.MB_TURTLE_HP) * Tuning.DIFF_BOSS[s.diff]
	t.cd = 2.5 + t.id * 0.7
	turtles.append(t)

## Điểm ngoài bờ đảo theo hướng này, cách mép `gap`.
func _shore(s: Sim, a: float, gap: float) -> Vector2:
	var d := Vector2(cos(a), sin(a) * 0.6).normalized()
	var r := 60.0
	while s.arena.mire[s.arena.cell(ISLE + d * r)] == Arena.DRY and r < 260.0:
		r += 4.0
	return ISLE + d * (r + gap)

func _hit_turtle(s: Sim, t: Turtle, dmg: float) -> void:
	t.hp -= dmg
	if t.hp > 0.0:
		return
	t.st = FLIP
	t.left = 1.0
	Net.send_event(["mflip", t.id, t.pos])
	_floats(s)

func _floats(s: Sim) -> void:
	s.arena.floats = []
	for t in turtles:
		if t.st == FLIP:
			s.arena.floats.append([t.pos, Tuning.MB_SHELL_R])

func _turtles(s: Sim, dt: float) -> void:
	var dirty := false
	for t in turtles:
		if t.st == SWIM:
			t.cd -= dt
			if t.cd <= 0.0 and sub == SHELLS:
				t.cd = 4.2 * Tuning.DIFF_QUICK[s.diff]
				var p := target(s)
				if p:
					var time := 0.5 + t.pos.distance_to(p.pos) / Tuning.SPIT_SPEED
					s.spits.append([time, p.pos + p.going * 0.4, false, 3])
					Net.send_event(["spit", t.pos + Vector2(20, -10), p.pos + p.going * 0.4, time, true, 3])
					Net.send_fx(["mturt", t.id])
		elif t.st == FLIP:
			var n := s.ps.filter(func(p: Sim.P) -> bool: return _able(p) and p.pos.distance_to(t.pos) < Tuning.MB_SHELL_R + 4.0).size()
			if n > 0:
				t.left -= dt / (Tuning.MB_FLOAT if n == 1 else Tuning.MB_SINK)
			if t.left <= 0.0:
				t.st = GONE
				dirty = true
				Net.send_event(["msunk", t.id, t.pos])
	if dirty:
		_floats(s)

func _sweep(s: Sim, dt: float) -> void:
	act_t -= dt
	if wash == 0:
		if act_t > 0.0:
			return
		wash = 1
		_washed.clear()
		wash_x = ISLE.x - 300.0
		Net.send_event(["mwash", 1])
	var v := 600.0 / Tuning.MB_WASH_TIME * (1.0 if wash == 1 else -1.0)
	if act_t < -100.0:
		pass
	wash_x += v * dt
	for p in s.ps:
		if not _able(p) or _washed.has(p.slot) or absf(p.pos.x - wash_x) > 20.0:
			continue
		_washed[p.slot] = true
		if s.arena.floats.any(func(f: Array) -> bool: return p.pos.distance_to(f[0]) < f[1] + 3.0):
			gain(Tuning.RAGE_LEFT)
			continue
		# lướt không thoát được: cả làn nước độc rộng hơn cú lướt. Người đang gục thì sóng trùm qua
		s.poison(p, roundi(p.max_hp * Tuning.MB_WASH * minf(1.0, Tuning.DIFF_DMG[s.diff])))
		p.tox = 1.0
		gain(Tuning.RAGE_HURT)
		Net.send_event(["mwet", p.slot])
	if wash == 1 and wash_x > ISLE.x + 300.0:
		wash = 2
		_washed.clear()
		Net.send_event(["mwash", 2])
	elif wash == 2 and wash_x < ISLE.x - 300.0:
		_swept(s)

func _swept(s: Sim) -> void:
	wash = 0
	for t in turtles:
		t.st = GONE
	_floats(s)
	if lap >= 2:
		Net.send_event(["mcrush"])
		return _enter(s)
	lap = 2
	sub = BROKEN
	act = LOW
	at = SPOTS[0]
	ammo = 0
	_mob_t = 3.0
	fix_kind = Mini.PIPES if s.online() == 1 else [Mini.PIPES, Mini.SEQ].pick_random()
	Net.send_event(["mbroke"])
	_kits(s)

# ---------- Mini game ----------
func puzzle(s: Sim, p: Sim.P, crank: bool, good: bool) -> void:
	if part == ROAD:
		var i := s._by(p, Arena.RELIC)
		if i < 0 or steps[i] >= Tuning.MB_STEPS or (i == 0) != crank:
			return
		if crank:
			if s._tick - p.shocked <= 12:
				return
			p.shocked = s._tick
			turn_k = maxf(0.0, turn_k + (1.0 if good else -0.5) / 4.0)
			Net.send_fx(["cranked", good, s.arena.spots_of(Arena.RELIC)[i]])
			if turn_k >= 0.99:
				turn_k = 0.0
				_relic(s, p, i)
			p.duty = 1.2
		elif s.tap_ok(p):
			p.duty = 1.2
			Net.send_event(["puzzle", p.slot, good])
			if good:
				_relic(s, p, i)
	elif part == GUN:
		if crank or not s.tap_ok(p):
			return
		if sub == BUILD and s._by(p, Arena.MOUNT) == 1 and mounts[1] < 1.0 and not locked(s):
			p.duty = 1.2
			Net.send_event(["puzzle", p.slot, good])
			if good:
				var was := done(s)
				mounts[1] = minf(1.0, mounts[1] + (1.0 if s.online() == 1 else 0.5))
				nag(s, "mount", 1, mounts[1], s.arena.spots_of(Arena.MOUNT)[1])
				p.work += Tuning.WORK_SWITCH
				_built(s, was)
			else:
				_mistake(s, p)
		elif sub == BROKEN and s._by(p, Arena.CANNON) >= 0:
			p.duty = 1.2
			Net.send_event(["puzzle", p.slot, good])
			if good:
				sub = FIRE
				act = DEEP
				act_t = 4.0
				p.work += Tuning.WORK_SWITCH
				Net.send_event(["mfixed"])
			else:
				_mistake(s, p)
	elif part == DRY_UP and sub == TURN and crank and s._by(p, Arena.DRAIN) >= 0:
		if s._tick - p.shocked <= 12:
			return
		p.shocked = s._tick
		p.duty = 1.2
		_taps[p.slot] = clock
		var both := not pair(s) or _taps.values().filter(func(t: float) -> bool: return clock - t < 2.2).size() >= 2
		wind = clampf(wind + (1.0 if good else -0.5) / s.by_team(Tuning.MB_WIND) * (1.0 if both else 0.35), 0.0, 1.0)
		nag(s, "wind", 0, wind, s.arena.spots_of(Arena.DRAIN)[0])
		Net.send_fx(["cranked", good, s.arena.spots_of(Arena.DRAIN)[0]])
		if wind >= 0.995:
			sub = RUN
			drain = 1.0
			_valve_cd = 7.0
			Net.send_event(["mdrain"])
			s.voice.say("2T5-27", 0.4)

func wire(s: Sim, p: Sim.P, ok: bool) -> void:
	if part != ROAD or s._by(p, Arena.RELIC) != 2 or steps[2] >= Tuning.MB_STEPS or not s.tap_ok(p):
		return
	p.duty = 1.2
	Net.send_event(["puzzle", p.slot, ok])
	if ok:
		_relic(s, p, 2)

func _mistake(s: Sim, _p: Sim.P) -> void:
	_horde(s, 2.0)

func _relic(s: Sim, p: Sim.P, i: int) -> void:
	steps[i] += 1
	p.work += Tuning.WORK_SWITCH * 0.5
	nag(s, "relic", i, steps[i] / 3.0, s.arena.spots_of(Arena.RELIC)[i])
	Net.send_event(["mrelic", i, steps[i]])
	if steps[i] >= Tuning.MB_STEPS:
		s.voice.say("2T5-08" if relics() == 1 else "", 0.4)

# ---------- Giai đoạn 3: cạn hồ ----------
func _dry(s: Sim, dt: float) -> void:
	_swing(s, dt)
	if fury > 0.0:
		return
	_hand_cd -= dt / _laden(s)
	if _hand_cd <= 0.0 and swipe == 0:
		_hand_cd = s.by_team(Tuning.MB_HAND_CD) * (1.8 if s.online() > 1 else 2.1) * (1.5 if rev == 1 or sub == QUIET else 1.0) * Tuning.DIFF_QUICK[s.diff]
		if not hands.any(func(h: Hand) -> bool: return h.on != 0):
			_slam(s, target(s))
	match sub:
		QUIET:
			if clock > Tuning.MB_QUIET - 1.0:
				sub = RUBBLE
				Net.send_event(["mrubble"])
				s.voice.say("2T5-22")
		RUBBLE:
			_swipe_cd -= dt
			if _swipe_cd <= 0.0 and swipe == 0 and rev != 1:
				_start_swipe(s)
		CARRY:
			_haul(s, dt)
			_swipe_cd -= dt / _laden(s)
			if _swipe_cd <= 0.0 and swipe == 0 and rev != 1:
				_start_swipe(s)
		TURN:
			_swipe_cd -= dt
			if _swipe_cd <= 0.0 and swipe == 0 and rev != 1:
				_start_swipe(s)
			if rev == 0:
				_reborn(s, 2, 1.0)
		RUN:
			_run(s, dt)

func _start_swipe(s: Sim) -> void:
	var p := target(s)
	if p == null:
		return
	swipe = 1
	swipe_t = Tuning.MB_SWIPE_WARN * Tuning.DIFF_QUICK[s.diff]
	swipe_y = clampf(p.pos.y, 90.0, 620.0)
	swipe_dir = 1 if p.pos.x > ISLE.x else -1
	swipe_x = ISLE.x + 20.0 * swipe_dir
	_swiped.clear()
	_swipe_gain = 0.0
	Net.send_event(["mswipe", swipe_y, swipe_dir, swipe_t])

func _swing(s: Sim, dt: float) -> void:
	if swipe == 0:
		return
	swipe_t -= dt
	if swipe == 1:
		if swipe_t <= 0.0:
			swipe = 2
			Net.send_event(["mswing"])
		return
	if swipe == 3:
		if swipe_t <= 0.0:
			swipe = 0
			_swipe_cd = 5.5 * Tuning.DIFF_QUICK[s.diff] * (1.4 if s.online() == 1 else 1.0)
		return
	swipe_x += Tuning.MB_SWIPE_SPEED * swipe_dir * dt
	for p in s.ps:
		if not _able(p) or _swiped.has(p.slot) or absf(p.pos.x - swipe_x) > 17.0 or absf(p.pos.y - swipe_y) > 40.0:
			continue
		_swiped[p.slot] = true
		if p.flags & Sim.F_ROLL and _swipe_gain < Tuning.RAGE_CAP:
			var add := minf(Tuning.RAGE_ROLL, Tuning.RAGE_CAP - _swipe_gain)
			_swipe_gain += add
			gain(add)
		var was := p.lost
		s._hurt(p, Tuning.MB_SWIPE_DMG)
		if p.lost > was:
			gain(Tuning.RAGE_HURT)
			if p.carry:
				drop_part(s, p)
	for z in s.zs:
		if absf(z.pos.x - swipe_x) < 14.0 and absf(z.pos.y - swipe_y) < 36.0:
			s.harm(z, 999, -1, 0.0 if swipe_dir > 0 else PI, z.pos, Gore.BLAST)
	var end: float = Arena.COAST[1 if swipe_dir > 0 else 0]
	if sub == RUBBLE and swipe_dir < 0 and absf(swipe_y - Arena.RUBBLE.y + 24.0) < 62.0:
		end = Arena.RUBBLE.x + 44.0
	if (swipe_x - end) * swipe_dir < 0.0:
		return
	swipe = 3
	swipe_x = end
	swipe_t = 1.5
	if sub == RUBBLE and end == Arena.RUBBLE.x + 44.0:
		swipe_t = Tuning.MB_STUCK
		_crack_wall(s)
	Net.send_event(["mstuck", Vector2(swipe_x, swipe_y)])

func _crack_wall(s: Sim) -> void:
	wall -= 1
	Net.send_event(["mwall", wall])
	if wall > 0:
		s.voice.say("2T5-23", 0.4)
		return
	sub = CARRY
	shaft = Arena.RUBBLE + Vector2(8, 0)
	s.arena.open_rubble()
	s.voice.say("2T5-24" if s.online() > 1 else "2T5-25", 0.5)

## Nhấc trụ xoay lên hoặc bỏ xuống. Trả về true nếu đã xử lý.
func lift(s: Sim, p: Sim.P) -> bool:
	if part != DRY_UP:
		return false
	if p.carry:
		drop_part(s, p)
	elif sub == CARRY and p.pos.distance_to(shaft) < Tuning.USE_RANGE + 8.0 and team.size() < 2:
		p.carry = true
		team.append(p.slot)
		Net.send_event(["mlift", p.slot])
	return true

func drop_part(s: Sim, p: Sim.P) -> void:
	if part != DRY_UP:
		return super(s, p)
	if p.carry:
		p.carry = false
		team.erase(p.slot)
		Net.send_event(["mdrop", p.slot])

func _haul(s: Sim, _dt: float) -> void:
	if rev == 0 and clock > 1.0 and team.size() > 0:
		_reborn(s, 2, 1.0)
	var who: Array = team.map(func(k: int) -> Sim.P: return s.get_p(k))
	if who.size() == 2 and who[0].pos.distance_to(who[1].pos) > 110.0:   # mỗi người một hướng thì tuột tay
		for p: Sim.P in who:
			drop_part(s, p)
		return
	if who.size() == 2:
		shaft = (who[0].pos + who[1].pos) * 0.5
	elif who.size() == 1:
		var v: Vector2 = shaft - who[0].pos
		shaft = who[0].pos + v.limit_length(18.0)
	var to := s.arena.spots_of(Arena.DRAIN)[0]
	if who.size() > 0 and shaft.distance_to(to) < 46.0:
		for p: Sim.P in who:
			p.carry = false
			p.work += Tuning.WORK_SWITCH * 2.0
		team.clear()
		sub = TURN
		Net.send_event(["mseat"])
		_kits(s)
		s.voice.say("2T5-26", 0.3)

func _run(s: Sim, dt: float) -> void:
	if not halted:
		var was := level()
		drain -= dt / s.by_team(Tuning.MB_DRAIN)
		if level() != was:
			Net.send_event(["mlevel", level()])
			if level() == 2:
				s.voice.say("2T5-35")
		if drain <= 0.0:
			return _enter(s)
	else:
		var by := _hands(s, Arena.DRAIN, 0)
		if by.size() > 0:
			by[0].duty = 0.4
			rewind += dt / 2.0 * (1.5 if by.size() > 1 else 1.0)
			if rewind >= 1.0:
				halted = false
				_valve_cd = 7.0
				Net.send_event(["mhalt", false])
	_swipe_cd -= dt
	if not halted:
		_valve_cd -= dt
	if _valve_cd <= 0.0 and not halted and pull_t <= 0.0 and swipe == 0:   # có người kéo được sự chú ý thì nó quên cái van
		var i := _free_hand()
		if i >= 0:
			_valve_cd = 9.0 * Tuning.DIFF_QUICK[s.diff]
			blow(s, s.arena.spots_of(Arena.DRAIN)[0] + Vector2(0, 14), 1.5, 50.0, Tuning.MB_SLAM_DMG, 0, i, "valve")
	elif _swipe_cd <= 0.0 and swipe == 0:
		_start_swipe(s)

# ---------- Giai đoạn 4: lòng hồ cạn ----------
func _bed(s: Sim, dt: float) -> void:
	if sub == BLOWN:
		return
	cone(s, dt)
	match sub:
		STORM:
			return _storm(s, dt)
		DYING:
			last_t -= dt
			if last_t <= 0.0:
				_explode(s)
			return
	var left := life(s) / maxf(0.001, last_pool(s) / pool(s, 3) * Tuning.MB_SHARE[3])   # còn bao nhiêu phần máu của giai đoạn này
	if left <= 0.0:
		return _die(s)
	if left <= Tuning.MB_STORM_AT and not stormed and fury <= 0.0 and rev != 1:
		return _start_storm(s)
	if left <= 0.5 and raged == 0 and fury <= 0.0:
		rage = 100.0
	if rev == 0 and raged > 0 and fury <= 0.0 and act != TIRED:
		_reborn(s, 3, 1.0)
	if _calls == 0 and left < 0.75:
		_calls = 1
		_horde(s, 7.0)
		s.voice.say("2T5-31", 0.3)
	if fury > 0.0:
		act = ARMS
		return
	act_t -= dt
	if act == TIRED:
		if act_t <= 0.0:
			act = UP
			act_t = 1.0
		return
	act = UP
	var p := target(s)
	if p == null:
		return
	var d := p.pos.distance_to(at)
	if d > 96.0:
		at = at.move_toward(p.pos, Tuning.MB_SPEED * Tuning.DIFF_SPEED[s.diff] * (1.35 if d > 240.0 else 1.0) * dt)
	_cloud_t -= dt
	if _cloud_t <= 0.0 and rev != 1:
		_cloud_t = 11.0 * Tuning.DIFF_QUICK[s.diff]
		s.haz.leak(s, p.pos + Vector2.from_angle(randf() * TAU) * 50.0)
	if act_t > 0.0:
		return
	act_t = s.by_team(Tuning.MB_ATK) * Tuning.DIFF_QUICK[s.diff] * (1.5 if rev == 1 else 1.0) * randf_range(0.9, 1.15)
	var r := randf()
	if d < Tuning.MB_REACH and r < 0.6 and rev != 1:       # quét tay quanh mình
		blow(s, at + Vector2(0, 6), 1.0, Tuning.MB_REACH, 26, 0, -1, "round")
		act_t += 0.4
	elif d > 170.0 and r < 0.45:                            # ném bùn
		for i in 3:
			blow(s, p.pos + p.going * 0.5 + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * 62.0), 1.15 + i * 0.16, 33.0, 17, 2, -1, "mud", 0.1)
	elif r > 0.72 and rev != 1 and _cone_t <= 0.0:          # phun độc hình quạt, mai rùa che được
		_cone_t = 5.0
		_cone = [1.15 * Tuning.DIFF_QUICK[s.diff], (p.pos - at).normalized()]
		Net.send_event(["btel", 8, at - Vector2(0, 20), _cone[1] * 235.0, _cone[0]])
		Net.send_event(["mface", _cone[1].angle()])
		act_t += 0.5
	else:                                                   # đập đón đầu, đông người thì đập hai tay
		_slam(s, p, 0.75)
		if s.online() > 1 and randf() < 0.55:
			_slam(s, target(s), 0.4)

var _cone := []
var _cone_t := 0.0
const COVERS: Array[Vector2] = [Vector2(1200, 470), Vector2(1540, 470), Vector2(1180, 300), Vector2(1560, 300)]

func cone(s: Sim, dt: float) -> void:
	_cone_t -= dt
	if _cone.is_empty():
		return
	_cone[0] -= dt
	if _cone[0] > 0.0:
		return
	var d: Vector2 = _cone[1]
	_cone = []
	var from := at - Vector2(0, 20)
	Net.send_event(["espray", -1, from, d * 235.0])
	for p in s.ps:
		var v := p.pos - from
		if not _able(p) or v.length() > 235.0 or absf(angle_difference(v.angle(), d.angle())) > Tuning.REV_SPRAY_ARC:
			continue
		if covered(from, p.pos) or Skills.wall(s, from, p.pos):
			gain(Tuning.RAGE_LEFT)
			continue
		if p.flags & Sim.F_ROLL:
			gain(Tuning.RAGE_ROLL)
		var was := p.lost
		s._hurt(p, 14)
		if p.lost > was and p.state == Sim.NORMAL:
			p.tox = minf(1.0, p.tox + 0.4)
			gain(Tuning.RAGE_HURT)

## Đứng sau mai rùa bỏ lại thì đạn độc không tới.
static func covered(from: Vector2, p: Vector2) -> bool:
	for c in COVERS:
		var v := p - from
		var k := (c - from).dot(v) / v.length_squared()
		if k > 0.0 and k < 1.0 and (from + v * k).distance_to(c) < 22.0 and p.distance_to(c) < 90.0:
			return true
	return false

func _start_storm(s: Sim) -> void:
	sub = STORM
	stormed = true
	act = STUN
	act_t = Tuning.MB_STORM
	blows.clear()
	_cone = []
	for h in hands:
		h.on = 0
	Net.send_event(["bclear"])
	_venom.clear()
	_safe_t = 0.0
	_calls = 10
	var mid := Vector2.ZERO
	var n := 0
	for p in s.ps:
		if _able(p):
			mid += p.pos
			n += 1
	safe_next = _spot_near(s, mid / maxi(1, n), 95.0)
	safe = Vector2.ZERO
	_lead = 2.8   # đội đang đứng xa nhau thì người xa nhất vẫn phải kịp chạy tới
	for p in s.ps:
		if _able(p):
			_lead = clampf(p.pos.distance_to(safe_next) / 72.0 + 0.8, _lead, 7.0)
	act_t += _lead - 2.8
	Net.send_event(["mstorm", safe_next])
	s.voice.say("2T5-32")

func _spot_near(s: Sim, from: Vector2, far: float) -> Vector2:
	for i in 40:
		var v := from + Vector2.from_angle(randf() * TAU) * randf_range(far * 0.7, far * 1.25)
		if v.distance_to(at) > 110.0 and Rect2(1030, 110, 676, 500).has_point(v) and not s.arena.blocked(v.x, v.y, 20.0):
			return v
	return ISLE + Vector2(0, 90)

## Bão độc: chỗ sạch đổi ba lần. Ra ngoài là mất máu ngay, không cần đợi đầy thanh độc.
func _storm(s: Sim, dt: float) -> void:
	act_t -= dt
	_safe_t += dt
	var r: float = s.by_team(Tuning.MB_SAFE_R)
	if safe == Vector2.ZERO:
		if _safe_t < _lead:   # vòng đầu: chưa có độc, kịp chạy tới
			return
		safe = safe_next
		_safe_t = 0.0
		Net.send_event(["mvenom", safe])
	elif safe_next == Vector2.ZERO:
		if _safe_t > 2.2 and _calls < 12:
			_calls += 1
			_safe_t = 0.0
			safe_next = _spot_near(s, safe, 88.0 if s.online() == 1 else 104.0)
			Net.send_event(["msafe", safe_next])
	elif _safe_t > 2.1:
		safe = safe_next
		_safe_t = 0.0
	if safe == safe_next:
		safe_next = Vector2.ZERO
	_venom_t += dt
	for p in s.ps:
		if not _able(p):
			continue
		var ok := p.pos.distance_to(safe) < r or safe_next != Vector2.ZERO and p.pos.distance_to(safe_next) < r
		if not ok and safe_next != Vector2.ZERO and _between(p.pos, r * 0.55):   # lối đi giữa hai vòng còn thoáng
			ok = true
		if ok:
			_venom.erase(p.slot)
		elif not _venom.has(p.slot):
			_venom[p.slot] = 0.5
			s.poison(p, Tuning.MB_VENOM)
			Net.send_event(["mburn", p.slot])
		else:
			_venom[p.slot] -= dt
			if _venom[p.slot] <= 0.0:
				_venom[p.slot] = 0.5
				s.poison(p, Tuning.MB_VENOM / 2)
				Net.send_fx(["mburn", p.slot])
	if act_t <= 0.0:
		sub = FIGHT
		act = TIRED
		act_t = 3.0
		safe = Vector2.ZERO
		safe_next = Vector2.ZERO
		Net.send_event(["mcalm"])
		s.voice.say("2T5-33")

func _between(p: Vector2, w: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(p, safe, safe_next).distance_to(p) < w

func _die(s: Sim) -> void:
	sub = DYING
	act = STUN
	act_t = 99.0
	last_t = Tuning.MB_LAST
	fury = 0.0
	blows.clear()
	_cone = []
	_quake.clear()
	for h in hands:
		h.on = 0
	s.sweep(at)
	Net.send_event(["bclear"])
	Net.send_event(["mlast", at])
	s.voice.say("2T5-34", 1.8)

## Nó phải kịp gục xuống và gõ bốn tiếng đã, đạn bắn dồn lúc nó vừa hết máu chưa tính là phát cuối.
func ready() -> bool:
	return last_t <= Tuning.MB_LAST - Tuning.MB_KNOCK

func _explode(s: Sim) -> void:
	if sub == BLOWN:
		return
	sub = BLOWN
	show_t = 5.2
	Net.send_event(["mburst", at])

# ---------- Gửi cho các máy ----------
func toxic(_s: Sim, _p: Sim.P) -> float:
	return 0.0

func aux(_s: Sim) -> PackedByteArray:
	return PackedByteArray([part, int(clampf(wind if part == DRY_UP else turn_k, 0.0, 1.0) * 255.0), sub, 0, int(minf(1.0, mounts[2]) * 255.0), int(minf(1.0, mounts[3]) * 255.0), int(_spin[0] > 0.0) | int(_spin[1] > 0.0) << 1, 0])

## Toàn bộ trạng thái để vẽ, xem MireView.read(). Chơi đơn cũng đọc đúng gói này.
func pack() -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	var s := Net.sim
	b.put_u8(part | sub << 2 | act << 5)
	b.put_u16(int(clampf(life(s) if s and s.job == self else 1.0, 0.0, 1.0) * 65535.0))
	b.put_u8(int(rage) | (128 if fury > 0.0 else 0))
	b.put_u8(int(takes() * 100.0))
	b.put_u16(int(at.x * 8.0))
	b.put_u16(int(at.y * 8.0))
	b.put_u8(int(clampf(act_t, 0.0, 25.0) * 10.0))
	b.put_u8(int(clampf(show_t, 0.0, 25.0) * 10.0))
	b.put_u8(rev | raged << 2 | (puller + 1 if pull_t > 0.0 else 0) << 4)
	for h in hands:
		b.put_u8(h.on | int(clampf(h.t, 0.0, 6.0) * 10.0) << 2)
		b.put_u16(int(h.pos.x * 8.0))
		b.put_u16(int(h.pos.y * 8.0))
	match part:
		ROAD:
			for i in 2:
				b.put_u8(int(coils[i] * 10.0))
			b.put_u8(int(dive * 10.0))
			b.put_u8(steps[0] | steps[1] << 2 | steps[2] << 4 | (64 if _gate else 0))
			b.put_u8(cans)
			b.put_u8(int(clampf(_sink, 0.0, 25.0) * 10.0))
		GUN:
			for k: float in mounts:
				b.put_u8(int(k * 255.0))
			b.put_u8(ammo | hits << 4 | (lap - 1) << 6)
			b.put_u8(rider + 1 | fix_kind << 4)
			b.put_u8(int(fposmod(gang, TAU) / TAU * 256.0) & 255)
			b.put_u8(int(reload * 100.0))
			b.put_u8(int(jam * 10.0))
			b.put_u8(int(clampf(_hunt, 0.0, 25.0) * 10.0))
			b.put_u8(wash)
			b.put_u16(int(wash_x * 8.0))
			b.put_u8(turtles.size())
			for t in turtles:
				b.put_u16(int(t.pos.x * 8.0))
				b.put_u16(int(t.pos.y * 8.0))
				b.put_u8(t.st)
				b.put_u8(int(clampf(t.left, 0.0, 1.0) * 255.0))
		DRY_UP:
			b.put_u8(maxi(0, wall) | swipe << 4 | (128 if halted else 0))
			b.put_u16(int(swipe_x * 8.0))
			b.put_u16(int(swipe_y * 8.0))
			b.put_u16(int(shaft.x * 8.0))
			b.put_u16(int(shaft.y * 8.0))
			b.put_u8(team.size())
			b.put_u8(int(clampf(drain, 0.0, 1.0) * 255.0))
			b.put_u8(int(clampf(rewind, 0.0, 1.0) * 255.0))
		BED:
			for v in [safe, safe_next]:
				b.put_u16(int(v.x * 8.0))
				b.put_u16(int(v.y * 8.0))
			b.put_u8(int(clampf(last_t, 0.0, 25.0) * 10.0))
	return b.data_array
