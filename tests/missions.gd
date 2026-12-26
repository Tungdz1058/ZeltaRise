extends "res://tests/defend.gd"
## Kiểm tra nhiệm vụ từng tầng, zombie mới, độ khó và lời MC. Chạy: godot --headless --path . res://tests/missions.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_depot()
	_line()
	_engine()
	_cellar()
	_team()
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
	s.switches = [1.0, 1.0, 1.0]
	Dev.a["god"] = "1"
	run(s, Tuning.SIREN_LEAD - 0.5)
	ok(s.job.call_t < 0.0 and heard("call") == 0, "Còi ở cầu dao cuối: thang máy đợi hết đợt còi hú")
	run(s, 1)
	Dev.a.erase("god")
	ok(s.job.call_t > 28.0 and heard("call") == 1, "Sau đó mới đếm đủ 30 giây")
	s = floor_at(4, 1)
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

## Người thứ i giữ phím và bám theo bánh răng.
func hold_gear(s: Sim, i: int, time: float) -> void:
	for k in int(time * 60.0):
		if s.job.out:
			break
		s.ps[i].pos = s.job.gear
		s.ps[i].flags = Sim.F_USE | Sim.F_MOVE
		s.ps[i].jolt = 0.0
		s.step(1.0 / 60.0)
	s.ps[i].flags = 0

## Đặt món k ra và đưa vào tay người 0.
func fetch(s: Sim, kind: int) -> void:
	var p := s.ps[0]
	s.job.order[s.job.parts_in] = kind
	s.job._wait = 0.0
	run(s, 0.05)
	match kind:
		Mission.CAGE:
			for k in 2:
				s.ps[k].pos = s.arena.spots_of(Arena.HOLD)[k] + Vector2(0, 16)
				s.ps[k].flags = Sim.F_USE
				s.ps[k].jolt = 0.0
			run(s, Tuning.CAGE_TIME + 0.2)
			s.ps[0].flags = 0
			s.ps[1].flags = 0
		Mission.GEAR:
			hold_gear(s, 0, 2.0)
			return
		Mission.BOARD:
			s.job.lives = 1
			s.harm(s.job.thief, 99999, 0, 0.0, s.job.thief.pos)
			run(s, 0.05)
	for d: Array in s.drops.values():
		if d[0] == 5:
			p.pos = d[1]
	s.act(0, ["grab"])

func _line() -> void:
	var s := floor_at(4, 2)
	var seen := {}
	for i in 60:
		seen[str(Mission.new(s).order)] = true
	ok(seen.size() == 6, "Thứ tự 3 linh kiện được xáo mỗi ván, đủ 6 kiểu")
	var p := s.ps[0]
	var bench := s.arena.spots_of(Arena.BENCH)[0] + Vector2(0, 16)
	Dev.a["god"] = "1"
	ok(not s.drops.values().any(func(d: Array) -> bool: return d[0] == 5) and s.job.offer == -1, "Đầu tầng chưa có linh kiện nào")
	s.job.order = [Mission.CAGE, Mission.GEAR, Mission.BOARD]
	s.job._wait = 0.0
	run(s, 0.05)
	ok(s.job.offer == Mission.CAGE and heard("offer") == 1, "Mỗi lần chỉ đưa ra một món")
	s.ps[0].pos = s.arena.spots_of(Arena.HOLD)[0] + Vector2(0, 16)
	s.ps[0].flags = Sim.F_USE
	run(s, 5)
	ok(s.job.cage == 0.0, "Một người giữ một cần thì lồng không mở")
	fetch(s, Mission.CAGE)
	ok(s.job.out and p.carry and heard("cage") == 1, "Hai người giữ hai cần cùng lúc thì lồng mở")
	ok(s.surge + s.zs.size() >= 8, "Cầm món đồ lên thì cả đàn kéo tới")
	var shots := s.bs.size()
	s.shoot(0, p.pos, 0.0)
	ok(s.bs.size() == shots, "Đang mang thì không bắn được")
	p.pos = Vector2(600, 330)
	s.ps[1].pos = Vector2(600 + Tuning.TOSS, 330)
	p.aim = 0.0
	s.act(0, ["grab"])
	ok(not p.carry and s.ps[1].carry, "Ném trúng đồng đội thì người đó bắt luôn")
	s.ps[1].aim = PI
	p.pos = Vector2(200, 600)
	s.act(1, ["grab"])
	ok(not s.ps[1].carry and s.drops.values().any(func(d: Array) -> bool: return d[0] == 5), "Ném trượt thì rơi xuống đất")
	s.ps[1].pos = s.drops.values().filter(func(d: Array) -> bool: return d[0] == 5)[0][1]
	s.act(1, ["grab"])
	var before := s.surge
	ok(s.ps[1].carry and s.surge <= before, "Nhặt lại thì không gọi thêm đàn")
	s.ps[1].pos = bench
	run(s, 0.1)
	ok(s.job.parts_in == 1 and s.job.offer == -1, "Về tới bàn máy: xong một món, nghỉ trước món tiếp theo")
	s.job._wait = 0.0
	run(s, 0.05)
	var x := s.job.gear.x
	run(s, 1.0)
	ok(absf(s.job.gear.x - x) > 30.0, "Bánh răng trôi theo băng chuyền")
	s.job.gear.x = s.arena.press.x if s.job.gear.y == s.arena.press.y else s.job.gear.x
	s.job.gear_from = -9999.0
	for i in 60 * 30:
		s.step(1.0 / 60.0)
		if heard("lostgear") > 0:
			break
	ok(heard("lostgear") == 1 and not s.job.out, "Không chụp kịp thì bị nghiền, món khác trôi ra")
	s.zs.clear()
	hold_gear(s, 0, 0.6)
	ok(not p.carry and s.job.grab > 0.4 and p.duty > 0.0, "Giữ phím chưa đủ lâu thì chưa gỡ được bánh răng")
	run(s, 0.1)
	ok(s.job.grab == 0.0, "Nhả phím thì mất tiến độ")
	hold_gear(s, 0, 0.6)
	hold_gear(s, 1, 0.8)
	ok(not s.job.out, "Đổi người giữa chừng thì phải gỡ lại từ đầu")
	run(s, 0.1)
	fetch(s, Mission.GEAR)
	ok(p.carry, "Giữ đủ lâu thì cầm luôn")
	p.pos = bench
	run(s, 0.1)
	s.job.order[2] = Mission.BOARD
	s.job._wait = 0.0
	run(s, 0.05)
	var z := s.job.thief
	z.pos = Vector2(500, 330)
	s.zs = [z] as Array[Sim.Z]  # không để máy dập hay zombie nổ trúng nó trước
	s.surge = 0
	s.job._stamp_t = 99.0
	for q in s.ps:
		q.pos = Vector2(570, 330)
	run(s, 3)
	ok(z.kind == 5 and s._to_player(z.pos) > 130.0, "Zombie tha đồ chạy trốn người chơi")
	s.zs = [z] as Array[Sim.Z]
	s.surge = 0
	for i in Tuning.THIEF_LIVES - 1:
		z = s.job.thief
		s.harm(z, 99999, 0, 0.0, z.pos)
		ok(z.hp > 0 and s.job.dash != Vector2.INF, "Mất một phần máu thì nó lao vào ống, không chết")
		var left := z.hp
		s.harm(z, 99999, 0, 0.0, z.pos)
		ok(z.hp == left, "Đang lao vào ống thì không bắn được")
		run(s, 6)
		ok(s.job.thief != null and s.job.thief != z and heard("dive") == i + 1, "Nó ló ra ở ống khác")
	ok(s.zs.size() > 3, "Mỗi lần chui ống gọi thêm zombie")
	z = s.job.thief
	s.harm(z, 99999, 0, 0.0, z.pos)
	ok(s.drops.values().any(func(d: Array) -> bool: return d[0] == 5), "Lần cuối thì chết, rơi bảng mạch")
	for d: Array in s.drops.values():
		if d[0] == 5:
			p.pos = d[1]
	s.act(0, ["grab"])
	p.pos = bench
	run(s, 0.1)
	ok(s.job.job == 1, "Đủ 3 món thì tới bước ghép")
	run(s, 0.6)
	s.act(0, ["fit", true])
	ok(s.job.weld > 0.0 and s.job.fits == 1, "Khớp xong phải hàn")
	run(s, 0.6)
	s.act(0, ["fit", true])
	ok(s.job.fits == 1, "Chưa hàn xong thì chưa ghép tiếp được")
	var w := s.job.weld
	run(s, 1)
	ok(s.job.weld == w, "Không ai giữ phím thì mối hàn đứng yên")
	for i in 3:
		p.flags = Sim.F_USE
		p.jolt = 0.0
		run(s, Tuning.WELD_TIME[3] + 0.2)
		p.flags = 0
		s.act(0, ["fit", true])
	ok(s.job.job == 2 and s.elites.size() == 1 and s.elites[0].red, "Hàn đủ 3 lần: máy dập có điện, Kẻ bọc thép đỏ tỉnh dậy")
	s.zs.clear()
	s.surge = 0
	var e := s.elites[0]
	e.state = Elite.WALK
	e.hit(s, 9999)
	ok(e.hp == e.hp_max and e.state == Elite.DAZED and heard("kneel") == 1, "Súng không làm nó mất máu, chỉ làm nó khuỵu")
	e._kneel_cd = 9.0
	e._spin_cd = 9.0
	e.state = Elite.WALK
	e.hit(s, 9999)
	ok(e.state == Elite.WALK, "Không làm nó khuỵu liên tục được")
	for i in 3:
		ok(s.elites.size() == 1, "Máy dập lần %d: nó vẫn còn sống trước đó" % (i + 1))
		p.pos = s.arena.spots_of(Arena.BUTTON)[0] + Vector2(16, 0)
		e.pos = s.arena.press
		e.t = 9.0
		e.state = Elite.DAZED
		s.job.press_cd = 0.0
		s.act(0, ["stamp"])
		run(s, Tuning.PRESS_TIME + 0.05)
	ok(s.elites.is_empty() and s.job.job == 3, "Nghiền đủ 3 lần thì chết, rơi thẻ thang máy")
	Dev.a.erase("god")
	for d: Array in s.drops.values():
		if d[0] == 6:
			p.pos = d[1]
	run(s, 0.3)
	ok(s.phase == Sim.CLEAR, "Nhặt thẻ thì xong tầng 2")
	s = floor_at(4, 2)
	fetch(s, Mission.GEAR)
	hit(s, s.ps[0])
	ok(not s.ps[0].carry and s.drops.values().any(func(d: Array) -> bool: return d[0] == 5), "Gục khi đang mang thì linh kiện rơi tại chỗ")
	s.job._flip_t = 0.01
	run(s, 0.1)
	ok(s.arena.belt_dir == -1 and heard("belt") == 1, "Băng chuyền đổi chiều")
	s = floor_at(1, 2)
	s.job.order[0] = Mission.CAGE
	s.job._wait = 0.0
	run(s, 0.05)
	Dev.a["god"] = "1"
	for k in 2:
		s.ps[0].pos = s.arena.spots_of(Arena.HOLD)[k] + Vector2(0, 16)
		s.ps[0].flags = Sim.F_USE
		run(s, 3.2 if k else 0.5)
	Dev.a.erase("god")
	ok(s.job.out, "Một mình: cần đã giữ thì tự gài, vẫn mở được lồng")

## Zombie nhắm người làm nhiệm vụ, và người bảo vệ được thưởng.
func _team() -> void:
	var s := make(4)
	var worker := s.ps[0]
	worker.pos = Vector2(600, 300)
	s.ps[1].pos = Vector2(420, 300)
	s.ps[2].pos = Vector2(100, 650)
	s.ps[3].pos = Vector2(100, 650)
	for i in 60:
		zed(s, Vector2(470 + i % 5, 290 + i % 9))
	worker.duty = 99.0
	run(s, 0.4)
	var at_worker := s.zs.filter(func(z: Sim.Z) -> bool: return z.foe == worker).size()
	ok(at_worker > 15 and at_worker < 50, "Khoảng một nửa zombie bỏ người gần nhất để nhắm người làm nhiệm vụ")
	var work := s.ps[1].work
	s.zs[0].pos = worker.pos + Vector2(40, 0)
	s.harm(s.zs[0], 999, 1, 0.0, s.zs[0].pos)
	ok(s.ps[1].work >= work + Tuning.WORK_KILL + Tuning.WORK_GUARD, "Hạ zombie gần người làm nhiệm vụ thì được cộng đóng góp")
	s.zs.clear()
	var hp := s.ps[2].hp
	s.ps[2].grace = 0.0
	s.ps[2].carry = true
	s._hurt(s.ps[2], 20)
	ok(s.ps[2].hp == hp - 14, "Người mang chịu ít sát thương hơn 30%")
	var w := zed(s, Vector2(540, 300), 6)
	w.cool = 0.0
	worker.grace = 0.0
	run(s, 1.8)
	ok(heard("web") >= 1, "Kẻ nhả tơ làm dính người chơi")

func _engine() -> void:
	var s := floor_at(4, 3)
	far(s, 0)
	ok(s.hold == Tuning.WAVE_TIME[0], "Đợt 1 có thời gian riêng")
	s.job._overs = 9
	s.hold = 0.05
	run(s, 0.1)
	ok(s.job.wave == 1 and s.job.lull > 9.0 and s.hold == Tuning.WAVE_TIME[1] and heard("lull") == 1, "Hết đợt 1: nghỉ 10 giây, đợt 2 tính giờ lại từ đầu")
	s.zs.clear()
	s.gen.hp = 500
	run(s, 2)
	ok(s.gen.hp == 500.0, "Lúc nghỉ máy không tự hồi")
	for i in 2:
		s.ps[i].pos = Arena.GEN + Vector2(-40 + i * 80, 0)
		s.ps[i].flags = Sim.F_USE
		s.ps[i].jolt = 0.0
		s.ps[i].chr = Skills.FORT
	run(s, 2)
	ok(absf(s.gen.hp - 500.0 - Tuning.FIX_RATE * Tuning.PRESS_FIX * 2.0) < 2.0, "Hai người cùng sửa cũng chỉ tính một người")
	run(s, Tuning.LULL - 3.9)
	s.ps[0].flags = 0
	s.ps[1].flags = 0
	ok(heard("wave") == 1 and s.gen.hp > 650 and s.gen.hp < 800, "Sửa cả đợt nghỉ được khoảng một phần tư, rồi tới đợt 2")
	far(s, 0)
	s.job._overs = 0
	s.hold = Tuning.WAVE_TIME[1] * 0.6
	run(s, 0.1)
	ok(s.job.over > 0.0 and s.job.valve >= 0, "Máy quá tải: một van sáng lên")
	var was := s.job.valve
	s.zs.clear()
	s.surge = 0
	var hp := s.gen.hp
	s.job.over = 0.05
	run(s, 0.1)
	ok(s.gen.hp < hp * 0.75 and s.phase == Sim.PLAY and s.job.over < 0.0, "Không vặn kịp: máy mất máu")
	s.job._overs = 9
	s.job.overload(s)
	ok(s.job.valve != was, "Lần sau là van khác")
	var p := s.ps[0]
	Dev.a["god"] = "1"
	p.pos = Arena.GEN + Vector2(40, 0)
	p.flags = Sim.F_USE
	run(s, 1)
	ok(s.job.vent == 0.0, "Đứng ở máy thì không xả áp được")
	p.pos = s.arena.spots_of(Arena.VALVE)[s.job.valve] + Vector2(0, 16)
	run(s, 2)
	p.flags = 0
	run(s, 1)
	ok(s.job.vent > 1.5 and p.duty == 0.0, "Rời van thì tiến độ còn nguyên")
	p.flags = Sim.F_USE
	run(s, Tuning.VENT_NEED[3])
	ok(s.job.over < 0.0 and heard("vented") == 1, "Vặn đủ lâu thì xả được áp")
	p.flags = 0
	s.gen.hp = s.gen.hp_max  # để bài dài không bị máy hỏng chen ngang
	s.zs.clear()
	s.job.overload(s, true)
	ok(s.job.valve2 >= 0 and s.job.valve2 != s.job.valve, "Lần cuối của đội đông: hai van khác nhau cùng sáng")
	for i in 2:
		s.ps[i].pos = s.arena.spots_of(Arena.VALVE)[[s.job.valve, s.job.valve2][i]] + Vector2(0, 16)
	s.ps[0].flags = Sim.F_USE
	run(s, Tuning.VENT_NEED[3] + 0.1)
	ok(s.job.valve < 0 and s.job.over > 0.0, "Mới vặn một van thì chưa xong")
	s.ps[0].flags = 0
	s.ps[1].flags = Sim.F_USE
	run(s, Tuning.VENT_NEED[3] + 0.1)
	s.ps[1].flags = 0
	ok(s.job.over < 0.0 and heard("vented") == 2, "Vặn đủ hai van thì xả được áp")
	s.job.wave = 2
	s.job._overs = 9
	s.hold = Tuning.FINALE - 0.1
	run(s, 0.1)
	ok(s.elites.size() == 1 and s.elites[0].siege and not s.elites[0].red and s.surge > 0, "Cuối đợt 3: Kẻ bọc thép và đàn nhỏ nhắm vào máy")
	s.surge = 0
	s.elites[0].pos = Arena.GEN + Vector2(44, 0)
	s.elites[0].t = 0.0
	s.elites[0]._howl_cd = 99.0
	s.elites[0]._hook_cd = 99.0
	s.elites[0]._rush_cd = 99.0
	for q in s.ps:
		q.pos = Vector2(100, 650)
	s.gen.hp = s.gen.hp_max
	hp = s.gen.hp
	run(s, 3)
	ok(s.gen.hp <= hp - Tuning.ELITE_GEN * s.by_team(Tuning.GEN_TAKEN_K) * 0.9, "Kẻ bọc thép đập máy phát điện")
	s.gen.hp = s.gen.hp_max
	s.hold = 0.05
	run(s, 0.1)
	Dev.a.erase("god")
	ok(s.phase == Sim.CLEAR, "Hết đợt 3 thì xong tầng")

func _cellar() -> void:
	var s := floor_at(4, 4)
	var p := s.ps[0]
	Dev.a["god"] = "1"
	ok(s.job.papers.size() == 2 and s.arena.note_room[s.job.papers[0]] != s.arena.note_room[s.job.papers[1]], "Đội đông: mã xé hai nửa ở hai phòng khác nhau")
	var walk := s.arena.flow([s.arena.starts[0]])
	ok(s.arena.notes.all(func(v: Vector2) -> bool: return walk[s.arena.cell(v)] < 9999), "Chỗ nào có giấy cũng đi tới được trước khi mở cổng")
	var lone := floor_at(1, 4)
	ok(lone.job.papers.size() == 1, "Một mình: một tờ nguyên")
	s = floor_at(4, 4)
	p = s.ps[0]
	run(s, Tuning.NOTE_HINT + 0.2)
	ok(s.job.hint and heard("mc") >= 1, "Tìm lâu quá thì có gợi ý")
	p.pos = s.arena.notes[s.job.papers[1]]
	run(s, 0.1)
	ok(s.job.found == 2 and heard("note") == 1 and not s.job.hint, "Tới gần thì đọc được nửa đó")
	s.surge = 0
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
	ok(s.job.wiring[0] and not s.job.wired[0], "Nối dây xong thì trạm mới bắt đầu khởi động")
	run(s, 5)
	var w: float = s.job.warm[0]
	ok(w > 0.2 and s.zs.size() >= 3 and p.duty > 0.0 and heard("rush") == 1, "Có người trong vòng sáng: trạm khởi động, đợt dồn đầu tiên ùa tới")
	p.pos = s.arena.supply
	run(s, 2)
	ok(absf(s.job.warm[0] - w) < 0.02, "Rời vòng sáng thì thanh khởi động dừng lại, không tụt")
	p.pos = s.arena.spots_of(Arena.STATION)[0] + Vector2(0, 16)
	run(s, Tuning.WARM_TIME[3])
	ok(s.job.wired[0] and heard("online") == 1 and heard("rush") == 3, "Đủ 20 giây thì trạm chạy hẳn, có đủ 3 đợt dồn")
	s.zs.clear()
	p.pos = s.arena.spots_of(Arena.STATION)[1] + Vector2(0, 16)
	run(s, 0.6)
	s.act(0, ["wire", true])
	ok(s.elites.size() == 1, "Trạm thứ hai gọi Kẻ bọc thép")
	run(s, Tuning.WARM_TIME[3] + 0.5)
	ok(s.job.wired[1] and s.phase == Sim.PLAY, "Cả hai trạm chạy, còn zombie thì chưa xong")
	s.surge = 0
	s.rush.clear()
	s.zs.clear()
	s.elites.clear()
	run(s, 0.1)
	Dev.a.erase("god")
	ok(s.phase == Sim.CLEAR, "Diệt hết đàn thì xong tầng 4")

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
	s.player_state(1, Sim.pack_state(Vector2(300, 300), 0.0, 0, p.epoch, [30, 0], 0, p.gv))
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
	_elite_skills()
	var pc := s.ps[1].pc
	e.hit(s, 99999)
	ok(s.elites.is_empty() and heard("edead") == 1 and s.ps[1].pc > pc, "Hạ Kẻ bọc thép thì cả đội có tiền")

## Kẻ bọc thép đứng ở `at`, không ra đòn nào khác.
func tough(k: int) -> Sim:
	var s := make(k)
	far(s, 0)
	var e := Elite.new(s, Vector2(500, 300))
	s.elites.append(e)
	e.state = Elite.WALK
	e._slam_cd = 99.0
	e._rush_cd = 99.0
	e._hook_cd = 99.0
	e._howl_cd = 99.0
	ev.clear()
	return s

func _elite_skills() -> void:
	var s := tough(4)
	var e := s.elites[0]
	var p := s.ps[0]
	ok(e.hp_max == Tuning.ELITE_HP[3] and tough(1).elites[0].hp_max == Tuning.ELITE_HP[0], "Máu theo số người")
	p.pos = Vector2(660, 300)
	e._hook_cd = 0.0
	run(s, 0.1)
	ok(e.state == Elite.HOOK and p.hook == null, "Móc xích có báo trước")
	run(s, 1.3)
	ok(p.hook == e and e.state == Elite.REEL and heard("ehook") == 1, "Đứng yên trên đường xích thì bị móc")
	s.ps[1].pos = Vector2(580, 340)
	for i in 5:
		s.ps[1].heat = 0.0
		s.shoot(1, s.ps[1].pos, -PI / 2)
		run(s, 0.12)
	ok(p.hook == null and e.state == Elite.DAZED and heard("ecut") == 1, "Đồng đội bắn đứt xích thì được thả, nó choáng")
	s = tough(1)
	e = s.elites[0]
	p = s.ps[0]
	p.pos = Vector2(660, 300)
	e._hook_cd = 0.0
	run(s, 1.6)
	ok(p.hook == e, "Một mình cũng bị móc")
	for i in Tuning.HOOK_TAPS[0]:
		s.act(0, ["struggle"])
	ok(p.hook == null and e.state == Elite.DAZED, "Bấm liên tục thì tự thoát")
	s = tough(4)
	e = s.elites[0]
	p = s.ps[0]
	p.pos = Vector2(660, 300)
	p.flags = Sim.F_ROLL
	e._hook_cd = 0.0
	run(s, 1.8)
	ok(p.hook == null and heard("ehook") == 0, "Lăn qua thì xích không móc được")
	p.flags = 0
	e.state = Elite.WALK
	e._hook_cd = 0.0
	run(s, 1.6)
	p.pos = e.pos + Vector2(30, 0)
	run(s, 0.1)
	ok(p.hook == null and e.state == Elite.SLAM, "Kéo tới nơi thì thả ra và đập ngay")
	s = tough(4)
	e = s.elites[0]
	e._howl_cd = 0.0
	for i in 5:
		zed(s, Vector2(500 + i * 6, 380))
	run(s, 0.1)
	ok(e.state == Elite.HOWL, "Có bầy ở gần thì nó gầm")
	run(s, Tuning.HOWL_TIME + 0.1)
	ok(s.zs.any(func(z: Sim.Z) -> bool: return z.haste > 0.0) and heard("erally") == 1, "Gầm xong thì zombie quanh đó chạy nhanh hơn")
	e.state = Elite.HOWL
	e.t = 9.0
	e._howled = 0.0
	e.hit(s, Tuning.HOWL_BREAK[3] + 1.0)
	ok(e.state == Elite.DAZED and heard("ehush") == 1, "Bắn đủ vào lưng lúc gầm thì ngắt được")
	s = tough(4)
	e = s.elites[0]
	p = s.ps[0]
	e.hit(s, Tuning.SPIN_NEED[3] + 1.0)
	p.pos = e.pos - Vector2.from_angle(e.face) * 50.0
	p.grace = 0.0
	ok(e.state == Elite.SPIN, "Ăn nhiều đạn vào lưng thì gồng để quét ngược")
	run(s, Tuning.SPIN_WARN + 0.1)
	ok(p.hp < p.max_hp, "Đứng lì sau lưng thì bị quét trúng")
	s = tough(4)
	e = s.elites[0]
	ok(not e.from_back(e.face + PI), "Trước khi nổi điên thì mặt trước chặn đạn")
	e.hit(s, e.hp_max * 0.61)
	ok(e.rage and heard("erage") == 1 and e.from_back(e.face + PI), "Còn 40% máu: nổi điên, vỡ giáp")
	s.ps[0].pos = Vector2(620, 300)
	e.state = Elite.WALK
	e.face = 0.0
	e._rush_cd = 0.0
	var rushes := 0
	var was := e.state
	for i in 60 * 4:
		s.ps[0].grace = 9.0
		s.step(1.0 / 60.0)
		rushes += 1 if e.state == Elite.RUSH and was != Elite.RUSH else 0
		was = e.state
	ok(rushes == 2, "Nổi điên thì lao hai lần liên tiếp")
	s = tough(4)
	e = s.elites[0]
	e.make_red(s)
	e.crush(s)
	ok(not e.rage, "Con đỏ: mới dập một lần thì chưa nổi điên")
	e.crush(s)
	ok(e.rage and not e.from_back(e.face + PI), "Con đỏ: còn một lần dập thì nổi điên, giáp vẫn chặn đạn")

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
	var need := ["rest0", "rest1", "rest2", "rest3", "rest4", "go1", "go2", "go3", "go4", "go5", "siren", "call", "cage", "gear", "board", "carry1", "carry2", "carry3", "fit", "elite2", "card",
		"lull1", "lull2", "wave2", "wave3", "over", "elite3", "over2", "hint4", "gate", "noise1", "noise2", "on1", "on2", "clear1", "clear2", "clear3", "clear4", "lost", "wipe", "boss2", "boss3", "win", "hype1", "hype2", "hype3", "safe"]
	ok(need.all(func(k: String) -> bool: return MC.LINES.has(k)) and MC.LINES.size() == need.size(), "Mọi lời MC được gọi đều có thoại")
	var fine := true
	for k: String in MC.LINES:
		for l: String in MC.LINES[k]:
			fine = fine and l.length() <= 120 and l.count("*") % 2 == 0
	ok(fine, "Câu thoại không quá 120 ký tự, chữ tô màu đóng mở đủ")
