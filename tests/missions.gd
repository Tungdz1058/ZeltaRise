extends "res://tests/defend.gd"
## Kiểm tra nhiệm vụ từng tầng, zombie mới, độ khó và lời MC. Chạy: godot --headless --path . res://tests/missions.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_depot()
	_line()
	_engine()
	_cellar()
	_spit()
	_leap()
	_elite()
	_diff()
	_mc()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func floor_at(k: int, no: int) -> Sim:
	make(k)
	var s := Sim.new()
	s.setup(Net.roster, {"next": no}, true)
	s.to_spawn = 0
	s._spawn_t = 9999.0
	ev.clear()
	return s

func _depot() -> void:
	var s := floor_at(4, 1)
	var quiet := (s.job.loud + 1) % 3
	s.job.switched(s, quiet)
	ok(s.surge == 0 and heard("siren") == 0, "Cầu dao thường không hú còi")
	s.job.switched(s, s.job.loud)
	ok(s.surge >= 10 and heard("siren") == 1, "Đúng cầu dao có còi thì cả đàn kéo tới")
	ok(s.job.ambush.size() == Tuning.AMBUSHES, "Có container phục kích")
	s.surge = 0
	var at := s.job.ambush[0]
	s.ps[0].pos = at + Vector2(0, 10)
	s.ps[0].grace = 9.0
	run(s, 0.1)
	ok(heard("ambush") == 1 and s.zs.size() >= 2 and s.job.ambush.size() == Tuning.AMBUSHES - 1, "Tới gần thì container bật cửa, chỉ một lần")
	var seen := {}
	for i in 40:
		seen[Mission.new(s).loud] = true
	ok(seen.size() == 3, "Cầu dao hú còi là ngẫu nhiên")

func _line() -> void:
	var s := floor_at(4, 2)
	var parts: Array = s.drops.values().filter(func(d: Array) -> bool: return d[0] == 5)
	ok(parts.size() == 3, "Tầng 2 có 3 linh kiện")
	var p := s.ps[0]
	var bench := s.arena.spots_of(Arena.BENCH)[0] + Vector2(0, 16)
	Dev.a["god"] = "1"
	for i in 3:
		for d: Array in s.drops.values():
			if d[0] == 5:
				p.pos = d[1]
		s.act(0, ["grab"])
		if i == 0:
			ok(p.carry, "Nhặt linh kiện")
			var shots := s.bs.size()
			s.shoot(0, p.pos, 0.0)
			ok(s.bs.size() == shots, "Đang mang thì không bắn được")
			s.act(0, ["grab"])
			ok(not p.carry, "Bấm lần nữa thì đặt xuống")
			s.act(0, ["grab"])
		p.pos = bench
		run(s, 0.1)
	ok(s.job.parts_in == 3 and s.job.job == 1, "Mang đủ về bàn máy thì tới bước ghép")
	for i in 3:
		s.act(0, ["fit", true])
		run(s, 0.6)
	ok(s.job.job == 2 and s.elites.size() == 1, "Ghép xong: Kẻ bọc thép xuất hiện")
	s.zs.clear()
	s.surge = 0
	var e := s.elites[0]
	p.pos = s.arena.spots_of(Arena.BUTTON)[0] + Vector2(16, 0)
	e.pos = s.arena.press
	e.t = 9.0
	s.act(0, ["stamp"])
	run(s, Tuning.PRESS_TIME + 0.05)
	ok(e.hp < e.hp_max * 0.51 and e.hp > 0.0, "Máy dập nghiền mất nửa máu")
	s.act(0, ["stamp"])
	ok(s.job.press_t <= 0.0, "Máy dập phải nâng lên rồi mới dùng lại được")
	s.job.press_cd = 0.0
	e.pos = s.arena.press
	s.act(0, ["stamp"])
	run(s, Tuning.PRESS_TIME + 0.05)
	ok(s.elites.is_empty() and s.job.job == 3, "Nghiền lần hai thì chết, rơi thẻ thang máy")
	Dev.a.erase("god")
	for d: Array in s.drops.values():
		if d[0] == 6:
			p.pos = d[1]
	run(s, 0.3)
	ok(s.phase == Sim.CLEAR, "Nhặt thẻ thì xong tầng 2")
	s = floor_at(4, 2)
	for d: Array in s.drops.values():
		s.ps[1].pos = d[1]
	s.act(1, ["grab"])
	hit(s, s.ps[1])
	ok(not s.ps[1].carry and s.drops.values().filter(func(d: Array) -> bool: return d[0] == 5).size() == 3, "Gục khi đang mang thì linh kiện rơi tại chỗ")
	s.job._flip_t = 0.01
	run(s, 0.1)
	ok(s.arena.belt_dir == -1 and heard("belt") == 1, "Băng chuyền đổi chiều")

func _engine() -> void:
	var s := floor_at(4, 3)
	far(s, 0)
	s.hold = s.job._length * 0.6
	run(s, 0.1)
	ok(s.job.wave == 1 and heard("wave") == 1, "Qua một phần ba thời gian: đợt 2")
	s.hold = s.job._length * (1.0 - Tuning.OVERLOAD_AT) - 0.1
	run(s, 0.1)
	ok(s.job.over > 0.0, "Giữa trận thì máy quá tải")
	s.zs.clear()
	var hp := s.gen.hp
	s.job.over = 0.05
	run(s, 0.1)
	ok(s.gen.hp < hp * 0.72 and s.phase == Sim.PLAY, "Không xả áp kịp: máy mất 35% máu")
	s = floor_at(4, 3)
	s.job.over = 10.0
	s.job._over_done = true
	s.ps[0].pos = Arena.GEN + Vector2(40, 0)
	s.ps[0].flags = Sim.F_USE
	run(s, Tuning.VENT_NEED[3] + 0.3)
	ok(s.job.over < 0.0 and heard("vented") == 1, "Sửa máy đủ lâu thì xả được áp")
	s.hold = Tuning.FINALE - 0.1
	run(s, 0.1)
	ok(s.elites.size() == 1 and s.elites[0].siege and s.surge > 0, "Cuối trận: Kẻ bọc thép và đàn nhỏ nhắm vào máy")
	s.surge = 0
	s.elites[0].pos = Arena.GEN + Vector2(44, 0)
	s.elites[0].t = 0.0
	s.ps[0].flags = 0
	for p in s.ps:
		p.pos = Vector2(100, 650)
	hp = s.gen.hp
	run(s, 3)
	ok(s.gen.hp <= hp - Tuning.ELITE_GEN, "Kẻ bọc thép đập máy phát điện")

func _cellar() -> void:
	var s := floor_at(4, 4)
	var p := s.ps[0]
	Dev.a["god"] = "1"
	s.act(0, ["code", s.job.code])
	ok(not s.job.opened, "Đứng xa bàn phím thì không nhập được")
	p.pos = s.arena.spots_of(Arena.PAD)[0] + Vector2(0, 16)
	run(s, 0.6)
	s.act(0, ["code", 1])
	ok(not s.job.opened and s.surge > 0, "Sai mã: gây tiếng động gọi zombie")
	run(s, 0.6)
	s.act(0, ["code", s.job.code])
	ok(s.job.opened and s.arena.bars.is_empty(), "Đúng mã: cổng mở")
	s.surge = 0
	s.zs.clear()
	p.pos = s.arena.spots_of(Arena.STATION)[0] + Vector2(0, 16)
	run(s, 0.6)
	s.act(0, ["wire", true])
	var first := s.surge
	s.surge = 0
	p.pos = s.arena.spots_of(Arena.STATION)[1] + Vector2(0, 16)
	run(s, 0.6)
	s.act(0, ["wire", true])
	ok(first > 5 and s.surge > first, "Mỗi trạm bật lên kéo một đàn, trạm sau đông hơn")
	run(s, 0.2)
	ok(s.phase == Sim.PLAY, "Còn đàn zombie thì chưa xong")
	s.surge = 0
	s.zs.clear()
	run(s, 0.1)
	Dev.a.erase("god")
	ok(s.phase == Sim.CLEAR, "Diệt hết đàn thì xong tầng 4")
	ok(not str(s.job.code).contains("0"), "Mã chỉ gồm số từ 1 tới 9")

func _spit() -> void:
	var s := make(4)
	far(s, 1)
	var p := s.ps[1]
	p.pos = Vector2(400, 300)
	var z := zed(s, Vector2(540, 300), 3)
	z.cool = 0.0
	run(s, 1.2)
	ok(heard("spit") >= 1 and z.pos.distance_to(p.pos) > 80.0, "Kẻ phun axit đứng xa mà bắn")
	run(s, 0.6)
	ok(p.hp < p.max_hp and s.acid.size() >= 1, "Trúng thì mất máu và có vũng axit")
	z.hp = 0
	p.pos = Vector2(400, 420)
	p.grace = 0.0
	var hp := p.hp
	run(s, 1.2)
	ok(p.hp == hp, "Ra khỏi vũng thì an toàn")
	p.pos = s.acid[0][1]
	run(s, 1.1)
	ok(p.hp < hp, "Đứng trong vũng thì mất máu dần")

func _leap() -> void:
	var s := make(4)
	far(s, 1)
	var p := s.ps[1]
	p.pos = Vector2(400, 300)
	var z := zed(s, Vector2(490, 300), 4)
	z.cool = 0.0
	run(s, 1.2)
	ok(p.pin == z and heard("pin") == 1, "Kẻ vồ chồm tới đè người")
	var at := p.pos
	s.player_state(1, Sim.pack_state(Vector2(300, 300), 0.0, 0, p.epoch, 30, 90))
	ok(p.pos == at, "Đang bị đè thì không đi được")
	var hp := p.hp
	run(s, 1.0)
	ok(p.hp < hp, "Bị đè thì mất máu dần")
	s.harm(z, 999, 0, 0.0, z.pos)
	ok(p.pin == null and heard("free") == 1, "Đồng đội giết nó thì được thả")
	z = zed(s, p.pos, 4)
	z.prey = p
	p.pin = z
	for i in int(Tuning.PIN_TAPS[3]):
		s.act(1, ["struggle"])
	ok(p.pin == null and z.stun > 0.0, "Bấm liên tục thì tự thoát, nó bị choáng")
	z.hp = 0
	p.grace = 0.0
	p.flags = Sim.F_ROLL
	z = zed(s, p.pos + Vector2(70, 0), 4)
	z.foe = p
	z.leap = Vector2.LEFT * Tuning.LEAP_SPEED
	run(s, 0.6)
	ok(p.pin == null, "Lăn đúng lúc thì tránh được")

func _elite() -> void:
	var s := make(4)
	far(s, 0)
	var e := Elite.new(s, Vector2(500, 250))
	s.elites.append(e)
	e.state = Elite.DAZED
	e.t = 99.0
	e.face = 0.0
	s.shoot(0, Vector2(100, 650), 0.0)
	ok(not e.from_back(PI) and e.from_back(0.2), "Phân biệt được bắn vào mặt và bắn vào lưng")
	var front := e.hp
	s.ps[0].pos = Vector2(560, 250)
	s.shoot(0, s.ps[0].pos, PI)
	run(s, 0.3)
	front -= e.hp
	var back := e.hp
	s.ps[0].pos = Vector2(440, 250)
	s.shoot(0, s.ps[0].pos, 0.0)
	run(s, 0.3)
	back -= e.hp
	ok(front > 0.0 and back > front * 10.0, "Bắn vào lưng mạnh hơn hẳn bắn vào mặt")
	var pc := s.ps[1].pc
	e.hit(s, 99999)
	ok(s.elites.is_empty() and heard("edead") == 1 and s.ps[1].pc > pc, "Hạ Kẻ bọc thép thì cả đội có tiền")

func _diff() -> void:
	Net.mode = Net.HOST
	Net.roster = [{"peer": 1, "vote": 2}, {"peer": 2, "vote": 1}, {"peer": 3, "vote": 2}, {"peer": 0, "vote": 0}]
	ok(Net.elected() == 2, "Mức nhiều phiếu nhất thắng")
	Net.roster[2].vote = 1
	Net.roster[2].peer = 0
	ok(Net.elected() == 1, "Hòa phiếu thì lấy mức thấp hơn, người mất kết nối không tính")
	var pay: Array = []
	var many: Array = []
	for d in 3:
		make(4)
		var s := Sim.new()
		s.setup(Net.roster, {"next": 4, "diff": d}, true)
		many.append(s.to_spawn)
		s.ps[0].pc = 0.0
		for i in 400:
			s.bank.earn(s, 0)
		pay.append(s.ps[0].pc)
	ok(many[2] > many[1] and many[1] > many[0], "Khó hơn thì đông hơn")
	ok(absf(pay[1] / pay[0] - 1.2) < 0.05 and absf(pay[2] / pay[0] - 1.35) < 0.05, "Tiền mỗi tầng chỉ tăng x1,2 và x1,35, giết thêm không có thêm")
	var r := Sim.new()
	r.setup(Net.roster, {"next": 3, "fresh": true, "diff": 2, "players": []})
	ok(r.drops.size() == 3 and r.check.diff == 2, "Ác mộng: phòng nghỉ thêm 2 món, độ khó được lưu")

func _mc() -> void:
	var need := ["rest0", "rest1", "rest2", "rest3", "rest4", "go1", "go2", "go3", "go4", "go5", "siren", "call", "fit", "elite2", "card", "wave2", "wave3",
		"over", "elite3", "gate", "noise1", "noise2", "clear1", "clear2", "clear3", "clear4", "lost", "wipe", "boss2", "boss3", "win"]
	ok(need.all(func(k: String) -> bool: return MC.LINES.has(k)) and MC.LINES.size() == need.size(), "Mọi lời MC được gọi đều có thoại")
	var fine := true
	for k: String in MC.LINES:
		for l: String in MC.LINES[k]:
			fine = fine and l.length() <= 120 and l.count("*") % 2 == 0
	ok(fine, "Câu thoại không quá 120 ký tự, chữ tô màu đóng mở đủ")
