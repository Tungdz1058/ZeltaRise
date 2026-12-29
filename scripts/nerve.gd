class_name Nerve
extends RefCounted
## Áp lực của từng người và Tự tin của cả đội. Chỉ chạy trên host. Bản thiết kế: design/1.3-ap-luc-va-dam-lay.md
## Áp lực cao thì bắn tản, nạp chậm, không bao giờ làm chậm chân. Tự tin đầy thì khán giả chê, Mister V thả thêm quái.
const EASE := ["switch", "part", "online", "vented", "cage", "power", "powered", "purge", "gateopen", "nestdead", "siphon"]   # xong một việc: cả đội nhẹ người
const WRONG := ["fit", "code", "wire", "needle", "puzzle"]
var pride := 30.0
var boss_only := false
var on_show := 0          # màn khán giả đòi đang diễn: 0 không, 1 đàn, 2 đàn có quái đặc biệt, 3 tinh anh
var _show_t := 0.0
var _star := -1           # tinh anh được thả ra theo ý khán giả
var _quiet := 0.0         # bao lâu chưa ai mất máu
var _streak := 0          # hạ bao nhiêu con mà chưa ai trúng đòn
var _lost := 0
var _gen := -1.0
var _slips := {}          # việc nào đã làm sai
var _horde_t := -1             # nhịp mà đàn lớn bắt đầu
var _dry := {}

func step(s: Sim, dt: float) -> void:
	_each(s, dt)
	if s.phase == Sim.PLAY and not (s.job and s.job.plain):
		_team(s, dt)

# ---------- Áp lực ----------
func add(p: Sim.P, n: float) -> void:
	if p.on and p.state == Sim.NORMAL:
		p.stress = clampf(p.stress + n, 0.0, 100.0)

func all(s: Sim, n: float) -> void:
	for p in s.ps:
		add(p, n)

func hurt(p: Sim.P, lost: int) -> void:
	p.calm = 0.0
	_streak = 0
	_quiet = 0.0
	add(p, Tuning.STRESS_HURT * lost / (p.max_hp * 0.1))

func _each(s: Sim, dt: float) -> void:
	for p in s.ps:
		p.calm += dt
		if s.phase != Sim.PLAY or p.state != Sim.NORMAL or not p.on:
			p.stress = maxf(0.0, p.stress - 20.0 * dt)
			p.top = 0.0
			continue
		if (s._tick + p.slot * 3) % 12 == 0:
			var n := 0
			for z in s.zs:
				if not z.hid and z.pos.distance_squared_to(p.pos) < Tuning.STRESS_NEAR * Tuning.STRESS_NEAR:
					n += 1
			p.pressed = n
		var up := 0.0
		if p.pressed >= Tuning.STRESS_CROWD:
			up += 3.0
		if p.gash > 0.0 or p.hp < p.max_hp * 0.25 or p.tox >= 1.0:
			up += 2.0
		if p.mag == 0 and p.pressed >= 5 and not _dry.get(p.slot, false):
			add(p, 5.0)
		_dry[p.slot] = p.mag == 0
		var down := 0.0
		var pal := s.ps.any(func(q: Sim.P) -> bool: return q != p and q.on and q.state == Sim.NORMAL and q.pos.distance_to(p.pos) < Tuning.STRESS_PAL)
		if p.calm > Tuning.STRESS_CALM:
			down = 4.0 * (1.5 if pal else 1.0)
		if s.gs.any(func(g: Sim.G) -> bool: return g.kind == Skills.SHIELD and g.pos.distance_to(p.pos) < 40.0):
			down += 5.0
		p.stress = clampf(p.stress + (up - down) * dt, 0.0, 100.0)
		p.top = p.top + dt if p.stress >= 99.5 else 0.0
		if p.top >= Tuning.STRESS_VENT:   # van xả: đội đang thua vẫn gượng dậy được
			p.top = 0.0
			p.stress = 60.0

func roar(s: Sim, at: Vector2) -> void:
	for p in s.ps:
		if p.pos.distance_to(at) < Tuning.STRESS_ROAR:
			add(p, 10.0)

## Nghe mọi tin của trận đấu.
func hear(s: Sim, e: Array) -> void:
	if s.phase != Sim.PLAY:
		return
	match e[0]:
		"down", "out":
			for p in s.ps:
				if p.slot != e[1]:
					add(p, 20.0 if e[0] == "down" else 30.0)
			if e[0] == "down":
				gain(-35.0)
		"pin", "ehook":
			var p := s.get_p(e[1] if e[0] == "pin" else e[2])
			if p:
				add(p, 15.0)
		"mend":
			add(s.get_p(e[1]), -25.0)
		"revive":
			s.get_p(e[1]).stress = 50.0
			if e[1] != e[2]:
				add(s.get_p(e[2]), -20.0)
		"kill":
			_streak += 1
			if _streak >= 15:
				_streak = 0
				gain(8.0)
		"edead":
			all(s, -30.0)
			if s.ps.all(func(p: Sim.P) -> bool: return not p.on or p.state == Sim.NORMAL):
				gain(15.0)
			if e[1] == _star:
				_bow(s)
		"elite", "erage", "ehowl", "ecry":
			roar(s, e[2])
		"broar":
			if s.boss:
				roar(s, s.boss.pos)
	if e[0] in EASE:
		all(s, -20.0)
		if e[0] in ["power", "vented", "gateopen", "siphon"]:
			_done(e[0])
	if e[0] in WRONG:
		_played(e)

## Một lần bấm của mini game. Sai thì khán giả hả hê, làm trọn mà không sai lần nào thì họ chán.
func _played(e: Array) -> void:
	if not e[2]:
		_slips[e[0]] = true
		gain(-8.0)
	elif e[0] in ["wire", "code", "puzzle"] or e[0] == "fit" and e[3] >= Tuning.FIT_HITS:
		_done(e[0])

func _done(what: String) -> void:
	if not _slips.has(what):
		gain(8.0)
	_slips.erase(what)

# ---------- Tự tin ----------
func gain(n: float) -> void:
	if boss_only:   # trận The Mireborn: thanh Nổi điên thay chỗ, xem Mire
		return
	pride = clampf(pride + n, 0.0, 100.0)

func _team(s: Sim, dt: float) -> void:
	boss_only = s.job is Mire
	if boss_only:
		return
	_quiet += dt
	if _quiet >= 10.0:
		_quiet = 0.0
		if s.zs.size() + s.elites.size() > 0 or s.boss:
			gain(6.0)
	var lost := 0
	var full := 0
	for p in s.ps:
		lost += p.lost
		full += p.max_hp
	if lost > _lost:
		gain(-5.0 * (lost - _lost) / (full * 0.1))
	_lost = lost
	if s.gen_on:
		if _gen > s.gen.hp:
			gain(-8.0 * (_gen - s.gen.hp) / (s.gen.hp_max * 0.1))
		_gen = s.gen.hp
	if on_show > 0:
		_show_t += dt
		if on_show < 3 and _show_t > 6.0 and s.surge == 0 and (s.zs.size() <= maxi(3, roundi(s.alive_cap * 0.3)) or _show_t > 30.0):
			_bow(s)
		return
	if pride < 100.0 or s.hype >= Tuning.SHOW_MAX or _busy(s):
		return
	_curtain_up(s)

func _busy(s: Sim) -> bool:
	if s.breath > 0.0 or s.job and (s.job.lull > 0.0 or s.job.call_t > 0.0 and s.reg == 0):
		return true
	var sum := 0.0
	var n := 0
	for p in s.ps:
		if p.on:
			if p.state != Sim.NORMAL:
				return true
			sum += p.stress
			n += 1
	return n == 0 or sum / n > 70.0

func _curtain_up(s: Sim) -> void:
	s.hype += 1
	pride = 30.0
	_show_t = 0.0
	if s.boss:   # đang đấu Boss thì không thả thêm quái, Boss đánh dồn hơn một lúc
		s.boss.hyped = Tuning.SHOW_BOSS
		Net.send_event(["hype", s.hype, 4])
		return
	on_show = mini(3, s.hype)
	if on_show == 3 and (s.elites.size() > 0 or s.round_no in [2, 8, 9]):   # tầng đã có tinh anh riêng thì thôi
		on_show = 2
	Net.send_event(["hype", s.hype, on_show])
	if on_show == 3:
		var e := s.spawn_elite()
		if e is Reviver:
			e.make_weak()
		else:
			e.hp_max *= 0.5
			e.hp = e.hp_max
		_star = e.id
		return
	s.surge += maxi(3, roundi(Tuning.SHOW_N[on_show - 1] * s.crowd()))
	if on_show == 2:
		s.spice += maxi(1, roundi(Tuning.SHOW_SPICE * s.by_team(Tuning.PLAYER_FACTOR)))

## Đội vượt qua được màn khán giả đòi: có thưởng, để chơi giỏi vẫn có lợi.
func _bow(s: Sim) -> void:
	var tf: int = Tuning.SHOW_TF[on_show - 1]
	on_show = 0
	_star = -1
	s.bank.tf += tf
	s.bank.dirty = true
	var at := s.arena.supply
	for p in s.ps:
		if p.on and p.state == Sim.NORMAL:
			at = p.pos + Vector2(0, 26)
			break
	s.drop(Sim.D_CRATE, s.arena.supply if s.arena.blocked(at.x, at.y, 6.0) else at)
	Net.send_event(["applause", tf])

## Đàn lớn: dọn xong trong 15 giây thì được cộng.
func horde(s: Sim, on: bool) -> void:
	if on:
		_horde_t = s._tick if _horde_t < 0 else _horde_t
		return
	if _horde_t >= 0 and s._tick - _horde_t < 15 * 60:
		gain(12.0)
	_horde_t = -1
