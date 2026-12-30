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
	_new_beasts()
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
	ok(got[0] == 22 and got[1] < 18, "Shotgun gần thì đủ lực, xa thì yếu %s" % [got])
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
		s.step(0.001)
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

## Bản 1.3: Áp lực từng người, Tự tin cả đội.
func _audience_test() -> void:
	var s := arena_of(1, 2)
	var n := s.nerve
	s.alive_cap = 0
	n.hurt(s.ps[0], s.ps[0].max_hp / 5)
	ok(absf(s.ps[0].stress - 16.0) < 1.0 and s.ps[1].stress == 0.0, "Mất 20% máu thì tăng 16 Áp lực, chỉ người đó")
	n.hear(s, ["down", 0])
	ok(s.ps[1].stress == 20.0, "Đồng đội gục: +20")
	s.ps[1].calm = 9.0
	s.ps[0].pos = s.ps[1].pos + Vector2(400, 0)
	for i in 60:
		n._each(s, 1.0 / 60.0)
	ok(absf(s.ps[1].stress - 16.0) < 0.3, "5 giây không trúng đòn: giảm 4 mỗi giây")
	s.ps[0].pos = s.ps[1].pos + Vector2(30, 0)
	for i in 60:
		n._each(s, 1.0 / 60.0)
	ok(absf(s.ps[1].stress - 10.0) < 0.3, "Có đồng đội bên cạnh: giảm nhanh gấp rưỡi")
	s.ps[1].stress = 100.0
	s.ps[1].calm = 0.0
	for i in 250:
		n._each(s, 1.0 / 60.0)
		s.ps[1].calm = 0.0
	ok(s.ps[1].stress <= 60.0, "Đầy 100 trong 4 giây thì tự tụt về 60")
	s = arena_of(1, 2)
	n = s.nerve
	n.gain(100.0)
	n._team(s, 0.1)
	ok(s.hype == 1 and s.surge >= 3 and n.pride == 30.0, "Tự tin đầy: khán giả đòi thêm quái, thanh về 30")
	s.surge = 0
	var tf: int = s.bank.tf
	for i in 80:
		n._team(s, 0.1)
	ok(s.bank.tf == tf + Tuning.SHOW_TF[0] and s.drops.values().any(func(d: Array) -> bool: return d[0] == Sim.D_CRATE), "Qua được thì có TF và thùng tiếp tế")
	n.gain(100.0)
	s.ps[0].state = Sim.DOWNED
	n._team(s, 0.1)
	ok(s.hype == 1, "Có người đang gục thì không thả thêm")
	s.ps[0].state = Sim.NORMAL
	for p in s.ps:
		p.stress = 80.0
	n._team(s, 0.1)
	ok(s.hype == 1, "Cả đội đang căng thẳng thì không thả thêm")
	for p in s.ps:
		p.stress = 0.0
	n._team(s, 0.1)
	ok(s.hype == 2 and s.spice > 0, "Lần hai: đàn có quái đặc biệt")
	s.surge = 0
	for i in 80:
		n._team(s, 0.1)
	n.gain(100.0)
	n._team(s, 0.1)
	ok(s.hype == 3 and s.elites.size() == 1 and s.elites[0].hp < s.by_team(Tuning.ELITE_HP) * 0.6, "Lần ba: một tinh anh nửa máu")
	n.hear(s, ["edead", s.elites[0].id, Vector2.ZERO])
	ok(n.on_show == 0, "Hạ nó là xong màn")
	n.gain(100.0)
	n._team(s, 0.1)
	ok(s.hype == 3, "Mỗi tầng tối đa 3 lần")
	n.pride = 50.0
	n._played(["fit", 0, false, 0])
	ok(n.pride == 42.0, "Làm sai mini game: -8")
	n._played(["fit", 0, true, Tuning.FIT_HITS])
	ok(n.pride == 42.0, "Đã sai một lần thì làm xong cũng không được cộng")
	n._played(["wire", 0, true, 0])
	ok(n.pride == 50.0, "Đúng ngay lần đầu: +8")
	s = arena_of(3)
	n = s.nerve
	n._team(s, 0.1)
	n.pride = 50.0
	s.gen.hp -= s.gen.hp_max * 0.1
	n._team(s, 0.1)
	ok(absf(n.pride - 42.0) < 0.1, "Máy mất 10% máu: -8")
	var t := arena_of(2)
	ok(t.hype == 0, "Sang tầng mới thì tính lại từ đầu")

## Bản 1.3: Kẻ Xé Thịt, Kẻ Tru, Kẻ Bọc Nhựa, phụ kiện súng.
func _new_beasts() -> void:
	Dev.a.erase("god")
	var s := arena_of(2, 2)
	s.to_spawn = 0
	var p := s.ps[0]
	s.zs.clear()
	s.spawn(p.pos + Vector2(12, 0), 8)
	var z: Sim.Z = s.zs[-1]
	z.pos = p.pos + Vector2(12, 0)
	z.foe = p
	z.kind = 8
	s._strike(z)
	ok(p.gash == Tuning.GASH_TIME, "Kẻ Xé Thịt cắn trúng thì chảy máu 10 giây")
	s.zs.clear()
	var hp := p.hp
	for i in 120:
		s._gashes(1.0 / 60.0)
	ok(hp - p.hp in [3, 4], "Mất 2 máu mỗi giây (%d)" % (hp - p.hp))
	p.jolt = 0.0
	p.flags = Sim.F_USE
	for i in 95:
		s._gashes(1.0 / 60.0)
	ok(p.gash == 0.0, "Đứng yên giữ phím 1,5 giây thì cầm máu")
	p.gash = 9.0
	p.flags = 0
	s.ps[1].pos = p.pos + Vector2(10, 0)
	s.ps[1].flags = Sim.F_USE
	for i in 48:
		s._gashes(1.0 / 60.0)
	ok(p.gash == 0.0, "Đồng đội băng giúp thì nhanh gấp đôi")
	s.ps[1].flags = 0
	s.zs.clear()
	for i in 4:
		s.spawn(p.pos + Vector2(120, i * 8), 0)
	s.spawn(p.pos + Vector2(150, 0), 9)
	z = s.zs[-1]
	z.foe = p
	z.cool = 0.0
	z.state = Sim.WALK
	s._lead_pack(z, 0.016)
	ok(z.state == Sim.WINDUP, "Kẻ Tru có bầy quanh nó thì ngửa cổ tru")
	s._strike(z)
	ok(s.zs.filter(func(o: Sim.Z) -> bool: return o.mad > 0.0).size() == 4, "Tru xong cả bầy phát cuồng, nó thì không")
	z.state = Sim.WINDUP
	var b := Sim.B.new()
	b.vel = Vector2.RIGHT * 600.0
	b.dmg = 1
	s._hit(z, b)
	ok(z.state == Sim.RECOVER and z.cool > 5.0, "Bắn trúng lúc đang tru thì ngắt được")
	s.spawn(p.pos, 10)
	z = s.zs[-1]
	s.harm(z, 200, 0, 0.0, z.pos)
	ok(z.hp == Tuning.Z_HP[10], "Kẻ Bọc Nhựa không sợ đạn")
	s.harm(z, 200, 0, 0.0, z.pos, Gore.FIRE)
	ok(z.hp <= 0, "Chỉ lửa giết được nó")
	s = rest_room(1)
	p = s.ps[0]
	p.pc = 300
	p.bag[Items.SCRAP] = 30
	p.bag[Items.ELEC] = 9
	var l := Net.legacy
	var had := l.prints.duplicate()
	l.prints.fill(0)
	s.act(0, ["part", 0, 0])
	ok(p.fit[0] == 0, "Chưa có bản vẽ thì không lắp được")
	l.prints.fill(1)
	s.act(0, ["part", 0, 0])
	s.act(0, ["part", 0, 1])
	ok(p.fit[0] == 3 and Items.mag(0, p.fit) == 45 and Items.limit(Items.AMMO, p.fit) == 375 and p.pc < 300, "Lắp băng đạn và tay cầm: 45 viên, mang được 375")
	s.act(0, ["part", 1, 0])
	ok(p.fit[1] == 0, "Không có khẩu đó thì không lắp được")
	var snap := s.snapshot_for(2)
	ok(SaveGame._player(JSON.parse_string(JSON.stringify(snap.players[0]))).fit == [3, 0, 0, 0, 0], "Phụ kiện nằm trong file lưu")
	p.guns = [1, -1]
	p.stir = true
	Gear.step(s)
	ok(p.fit[0] == 0, "Mất súng thì mất phụ kiện")
	l.prints = had
	Dev.a["god"] = "1"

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
		for t in 95 * 60:
			s._tick += 1
			s._zombies(1.0 / 60.0)
		for z in s.zs:
			tot += 1
			if z.pos.distance_to(spot) > 220.0:
				bads.append([fl, z.kind, z.pos.round(), z.ruts])
	ok(tot > 200 and bads.is_empty(), "Không con zombie nào kẹt lại trong góc (%d con, %s)" % [tot, bads.slice(0, 4)])
