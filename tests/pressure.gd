extends "res://tests/gear.gd"
## Bản 0.9.1: súng có điểm yếu, tinh anh đón đầu, Kẻ mặc giáp vụn, zombie quấy nhiễu, MC tăng áp lực.

func _ready() -> void:
	Dev.a["god"] = "1"
	_power_fall()
	_plates()
	_lead_test()
	_back()
	_feints()
	_nag_test()
	_audience_test()
	_economy()
	_jams()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func arena_of(fl: int, k := 1) -> Sim:
	Net.roster = []
	for i in 4:
		Net.roster.append({"name": "P%d" % i, "char": i, "peer": i + 1, "id": "slot%d" % i} if i < k else {})
	var s := Sim.new()
	s.setup(Net.roster, {"next": fl}, true)
	s.to_spawn = 0
	s._spawn_t = 9999.0
	return s

func _power_fall() -> void:
	var s := make(1)
	s.gen_on = false
	var p := s.ps[0]
	p.guns = [Items.SHOTGUN, -1]
	var got := []
	for far: float in [30.0, 140.0]:
		s.zs.clear()
		s.bs.clear()
		p.heat = 0.0
		p.pos = Vector2(500, 305)
		var b := Sim.B.new()
		b.gun = Items.SHOTGUN
		b.dmg = Tuning.G_DMG[1]
		b.life = Tuning.G_LIFE[1] - far / Tuning.G_SPEED[1]
		got.append(s._power(b))
	ok(got[0] == 22 and got[1] < 11, "Shotgun gần thì đủ lực, xa thì yếu %s" % [got])
	ok(Tuning.G_MAG[1] * Tuning.G_PELLETS[1] * Tuning.G_DMG[1] * Tuning.G_ARMOR[1] * 4.0 < Tuning.ELITE_HP[0], "Bốn băng Shotgun không đủ hạ tinh anh khi chơi một mình")
	ok(Tuning.G_DMG[3] * Tuning.G_ARMOR[3] * Tuning.G_MAG[3] < Tuning.ELITE_HP[0] * Tuning.ELITE_BOSS_K[0], "Một băng súng ngắm không đủ hạ tinh anh ra cùng Boss")

func _plates() -> void:
	var s := make(1)
	s.gen_on = false
	var p := s.ps[0]
	p.pos = Vector2(500, 305)
	for g: int in [0, 2, 3]:
		s.zs.clear()
		s.bs.clear()
		p.heat = 0.0
		p.guns = [g, -1]
		var z := zed(s, p.pos + Vector2(60, 0), 7, 5000)
		s.shoot(0, p.pos, 0.0, g)
		run(s, 0.3)
		ok(5000 - z.hp == Tuning.G_DMG[g] - Tuning.PLATE[g], "%s bắn Kẻ mặc giáp vụn: trừ %d" % [Tuning.GUNS[g], Tuning.PLATE[g]])
	var z := zed(s, p.pos + Vector2(100, 0), 7, 5000)
	s.harm(z, 50, 0, 0.0, z.pos)
	ok(z.hp == 4950, "Nổ và gai không bị giáp vụn cản")
	z = zed(s, p.pos + Vector2(90, 0), 7)
	z.speed = 50.0
	z.cool = 0.0
	run(s, 1.0)
	ok(z.leap == Vector2.ZERO and z.pos.distance_to(p.pos) < 60.0, "Nó đi bộ tới, không chồm như Kẻ vồ")
	z.hp = 100
	var b := PackedByteArray([Sim._pose(z) | ((z.kind & 3) << 2) | 128])
	ok(((b[0] >> 2) & 3) + (4 if b[0] & 128 else 0) == 7, "Loại 7 gửi qua mạng được")

## Người chạy đều một hướng: đón đầu thì trúng, nhắm thẳng thì trượt. Đổi hướng sau khi khóa thì thoát.
func rush_hit(lead: float, turn_back: bool) -> bool:
	var s := arena_of(4)
	s.job.plain = true
	var p := s.ps[0]
	var e := Elite.new(s, Vector2(480, 200))
	s.elites.append(e)
	var from := Vector2.INF
	for i in 400:  # tìm chỗ trống rộng
		var v := Vector2(randf_range(120, 800), randf_range(150, 480))
		var clear := true
		for x in range(-7, 8):
			for y in range(-7, 8):
				clear = clear and not s.arena.is_solid(v.x + x * 15, v.y + y * 15)
		if clear:
			from = v
			break
	if from == Vector2.INF:
		from = Vector2(480, 300)
	e.pos = from + Vector2(-95, 0)
	p.pos = from + Vector2(0, -80)
	var way := Vector2(0, 92.0 / 60.0)
	for i in 30:
		p.pos += way * 0.5
		s._tick += 1
		s._players(1.0 / 60.0)
	e.state = Elite.WALK
	e._aim_rush(s, p.pos, 1.0)
	e._lead = lead
	for i in 100:
		if e._locked and turn_back:
			way = -way.abs()
		p.pos += way
		s._players(1.0 / 60.0)
		e.step(s, 1.0 / 60.0)
		if e._struck.has(0):
			return true
		if e.state == Elite.DAZED:
			break
	return false

func _lead_test() -> void:
	ok(rush_hit(1.0, false), "Lao đón đầu trúng người chạy đều một hướng")
	ok(not rush_hit(1.0, true), "Đổi hướng ngay khi vệt báo khóa thì thoát")
	var s := arena_of(4)
	var e := Elite.new(s, Vector2(480, 300))
	var full := 0
	var none := 0
	for i in 2000:
		e._take_aim(s.ps[0])
		full += 1 if e._lead == 1.0 else 0
		none += 1 if e._lead == 0.0 else 0
	ok(full > 950 and full < 1250 and none > 250, "Lúc đón đầu, lúc nhắm thẳng (%d, %d trên 2000)" % [full, none])
	ok(Tuning.ELITE_LOCK * Tuning.SPEED > 20.0, "Từ lúc khóa còn đủ thời gian đi ra khỏi vệt lao")

func _back() -> void:
	var s := arena_of(4)
	s.job.plain = true
	var p := s.ps[0]
	var e := Elite.new(s, Vector2(480, 300))
	s.elites.append(e)
	e._slam_cd = 99.0
	e._rush_cd = 99.0
	e._hook_cd = 99.0
	e._howl_cd = 99.0
	e._kick_cd = 0.0
	var kicked := false
	for i in 150:
		p.pos = e.pos - Vector2.from_angle(e.face) * 34.0
		e.state = Elite.WALK if e.state == Elite.DAZED else e.state
		e.step(s, 1.0 / 60.0)
		kicked = kicked or e.state == Elite.KICK
	ok(kicked, "Bám sát lưng quá lâu thì bị đá hậu")
	e._behind = 0.0
	e._kick_cd = 0.0
	e.state = Elite.WALK
	kicked = false
	for i in 150:
		p.pos = e.pos - Vector2.from_angle(e.face) * 75.0
		e.step(s, 1.0 / 60.0)
		kicked = kicked or e.state == Elite.KICK
	ok(not kicked, "Đứng sau lưng nhưng giữ khoảng cách thì không bị đá")

func _feints() -> void:
	seed(5)
	var s := arena_of(4)
	s.job.plain = true
	var e := Elite.new(s, Vector2(480, 300))
	s.elites.append(e)
	var fakes := 0
	for i in 200:
		e._feinted = false
		e._take_aim(s.ps[0])
		s.ps[0].pos = e.pos + Vector2(30, 0)
		e._slam(1.0, s)
		var steps := 0
		while e.state == Elite.SLAM and steps < 200:
			e.step(s, 1.0 / 60.0)
			steps += 1
		fakes += 1 if steps > 60 else 0
	ok(fakes > 25 and fakes < 85, "Khoảng một phần tư cú đập là giả đòn, và chỉ giả một lần (%d/200)" % fakes)

func _nag_test() -> void:
	var s := arena_of(1)
	var p := s.ps[0]
	var at := s.arena.spots_of(Arena.SWITCH)[(s.job.loud + 1) % 3]
	p.pos = at + Vector2(0, 14)
	p.flags = Sim.F_USE
	run(s, 0.6)
	ok(s.job._nags.size() == 1 and s.zs.is_empty(), "Vừa gạt cầu dao: báo trước, zombie chưa ra")
	var hole: Vector2 = s.job._nags[0][4]
	ok(hole != Vector2.INF and hole.distance_to(p.pos) < 180.0 and hole.distance_to(p.pos) > 75.0 and not s.arena.is_solid(hole.x, hole.y), "Chỗ chui lên vừa tầm, không sát người (%d px)" % hole.distance_to(p.pos))
	run(s, 1.1)
	ok(s.zs.size() >= 1 and s.zs.all(func(z: Sim.Z) -> bool: return z.free), "Sau 1 giây thì chui lên")
	p.flags = 0
	run(s, 1.0)
	p.flags = Sim.F_USE
	var pc := p.pc
	var loot := s.loot_left
	for z in s.zs:
		s.harm(z, 999, 0, 0.0, z.pos)
	ok(p.pc == pc and s.loot_left == loot, "Zombie quấy nhiễu không cho tiền và nguyên liệu")
	run(s, 6.0)
	ok(s.job._beats.size() == 1 and s.job._beats.values()[0][0] == 2, "Mỗi cầu dao đúng 2 nhịp, bỏ ra làm lại không gọi thêm")
	ok(s.switches.max() >= 1.0, "Tiến độ không mất khi bỏ dở")
	for fl in [1, 2, 3, 4]:
		s = arena_of(fl)
		var missed := 0
		for kind: int in [Arena.SWITCH, Arena.BENCH, Arena.VALVE, Arena.STATION]:
			for v: Vector2 in s.arena.spots_of(kind):
				s.ps[0].pos = v + Vector2(0, 14)
				s._flow = s.arena.flow([s.ps[0].pos])
				for i in 15:
					missed += 1 if s.hole(v, Vector2.INF) == Vector2.INF else 0
		ok(missed == 0, "Tầng %d: chỗ làm nhiệm vụ nào cũng có lỗ cho zombie chui lên (%d lần hụt)" % [fl, missed])
	s = arena_of(4)
	s.job.opened = true
	s.ps[0].pos = s.arena.spots_of(Arena.STATION)[0] + Vector2(0, 14)
	s.act(0, ["wires"])
	s.act(0, ["wires"])
	ok(s.job._nags.size() == 2, "Mở bảng nối dây: 2 nhịp, đóng mở lại không gọi thêm")

func _audience_test() -> void:
	var s := arena_of(1, 2)
	s.job.siren_t = 999.0
	var base := s.crowd()
	for i in 2 * 40 * 10 + 5:
		s._audience(0.1)
	ok(s.hype == 2, "Không mất máu: cứ 40 giây tăng một mức")
	for i in 400:
		s._audience(0.1)
	ok(s.hype == 2 and s.crowd() > base * 1.15 and s.crowd() < base * 1.25, "Tối đa 2 mức, zombie đông hơn khoảng một phần năm")
	for p in s.ps:
		p.hp = 5
		p.lost += 500
	for i in 400:
		s._audience(0.1)
	ok(s.hype == 2, "Gặp khó thì giữ nguyên, không giảm")
	s = arena_of(1, 2)
	for p in s.ps:
		p.hp = 5  # máu thấp sẵn, nhưng không mất thêm
	for i in 405:
		s._audience(0.1)
	ok(s.hype == 1, "Cố tình giữ máu thấp không ngăn được MC")
	s = arena_of(1, 2)
	for i in 305:
		s._audience(0.1)
		if i == 100:
			s.ps[0].lost += 60
	ok(s.hype == 0, "Đội đang mất nhiều máu thì không tăng")
	s = arena_of(3)
	s.gen.hp *= 0.7
	for i in 305:
		s._audience(0.1)
	ok(s.hype == 0, "Máy phát điện đang bị phá thì không tăng")
	s = arena_of(1)
	s.hype = 2
	s.bank.round_end(s)
	ok(s.bank.tf == Tuning.TF_ROUND[0] + 2 * Tuning.HYPE_TF, "Xong tầng: thưởng TF theo mức áp lực")
	var t := arena_of(2)
	ok(t.hype == 0, "Sang tầng mới thì tính lại từ đầu")

func _economy() -> void:
	var s := make(1)
	s.phase = Sim.REST
	for r in 4:
		s.act(0, ["craft", r])
	ok(s.ps[0].guns == [0, -1] and s.ps[0].bag[Items.GUN + 1] == 0, "Phòng nghỉ đầu chưa đủ đồ chế súng")
	s = rest_room(1)
	var p := s.ps[0]
	p.bag[Items.AMMO] = 0
	for i in 4:
		s.act(0, ["craft", 4])
	ok(p.bag[Items.AMMO] == Tuning.AMMO_CRAFT[0] * 2 and p.packs == 2, "Mỗi phòng nghỉ chỉ chế được 2 gói đạn")
	ok(p.pc == 1000.0 - 2 * Tuning.RECIPES[4][0], "Bấm thừa không mất tiền")

## Zombie bị hất vào góc hay vào tường thì phải tự thoát ra, không thì tầng 4 không bao giờ dọn sạch được.
func _jams() -> void:
	var tot := 0
	var bads: Array = []
	for fl in [1, 2, 4, 5]:
		var s := arena_of(fl, 1)
		if fl == 4:
			s.arena.open_bars()
		s.job = null
		s.boss = null
		var spot := s.ps[0].pos
		s._flow = s.arena.flow([spot])
		for i in 300:
			var q := Vector2(randf() * Arena.W, randf() * Arena.H) * Arena.T
			var c := s.arena.cell(q)
			if s._flow[c] < 9999 or i % 10 == 0 and s.arena.is_solid(q.x, q.y) and q.distance_to(spot) < 600.0:  # cứ mười con thì một con bị nhét thẳng vào tường
				s.spawn(q, 0 if s.arena.is_solid(q.x, q.y) else [0, 4, 7][i % 3])
		for z in s.zs:
			z.hp = 99999
		for t in 80 * 60:
			s._tick += 1
			s._zombies(1.0 / 60.0)
		for z in s.zs:
			tot += 1
			if z.pos.distance_to(spot) > 220.0:
				bads.append([fl, z.kind, z.pos.round(), z.ruts])
	ok(tot > 200 and bads.is_empty(), "Không con zombie nào kẹt lại trong góc (%d con, %s)" % [tot, bads.slice(0, 4)])
