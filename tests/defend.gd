extends "res://tests/skills.gd"
## Kiểm tra Round phòng thủ, Phoenix Core và file lưu. Chạy: godot --headless --path . res://tests/defend.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_defend()
	await _lost()
	_core()
	_pressure()
	_save()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func at_round(k: int, no: int) -> Sim:
	var s := make(k)
	for p in s.ps:
		p.pos = Vector2(100, 650)
	s._begin_round(no)
	s.job.plain = no != 3
	s._spawn_t = 9999.0
	return s

func _defend() -> void:
	var s := at_round(4, 3)
	ok(s.gen_on and s.defending() and s.clock() == Tuning.HOLD_TIME[2], "Tầng 3 là tầng phòng thủ, có đồng hồ")
	var z := zed(s, Vector2(620, 356))
	z.siege = true
	run(s, 6)
	ok(s.gen.hp < s.gen.hp_max, "Zombie đi tới và đánh máy phát điện")
	ok(s.arena.gen_dist(z.pos) >= 1.0, "Zombie không đi xuyên qua máy")
	var p := s.ps[0]
	p.pos = z.pos + Vector2(20, 0)
	z.state = Sim.WALK
	run(s, 1.5)
	ok(p.hp < p.max_hp, "Người chơi đứng sát thì zombie bỏ máy, đánh người")
	s.zs.clear()
	s.gen.hp = 500
	p.pos = Arena.GEN + Vector2(40, 0)
	p.jolt = 0.0
	run(s, 1)
	ok(s.gen.hp == 500, "Đứng cạnh mà không giữ phím thì không sửa")
	p.flags = Sim.F_USE
	run(s, 1)
	var by_fort := s.gen.hp - 500
	ok(absf(by_fort - Tuning.FIX_RATE * Tuning.PRESS_FIX * Tuning.FIX_K[3]) < 1.5, "Giữ phím cạnh máy thì sửa được")
	p.flags = 0
	s.gen.hp = 500
	s.ps[1].pos = p.pos
	s.ps[1].flags = Sim.F_USE
	run(s, 1)
	ok(s.gen.hp - 500 > by_fort * (Tuning.FIX_KENZA - 0.1), "Kenza sửa nhanh hơn")
	s.gen.hp = 900
	s.booms.append([0.0, Arena.GEN + Vector2(30, 0), -1])
	s.ps[1].flags = 0
	run(s, 0.1)
	ok(s.gen.hp <= 900 - Tuning.GEN_BOOM * s.by_team(Tuning.GEN_TAKEN_K) + 1, "Nổ cạnh máy thì máy mất nhiều máu")
	zed(s, Vector2(700, 305))
	s.job.wave = 2
	s.job._overs = 9
	s.hold = 0.05
	ev.clear()
	run(s, 0.2)
	ok(s.phase == Sim.CLEAR and s.zs.is_empty() and heard("sweep") == 1, "Giữ đủ giờ: máy quét sạch zombie, xong tầng")
	s = at_round(4, 4)
	z = zed(s, Vector2(620, 356))
	z.siege = true
	s._hit_gen(500)
	run(s, 3)
	ok(s.gen.hp == s.gen.hp_max and s.phase == Sim.PLAY, "Tầng thường: máy không bị đánh")

func _lost() -> void:
	var s := at_round(4, 3)
	s.ps[0].medkits = 3
	s.ps[0].hp = 77
	s.ps[0].pc = 90
	s._checkpoint(3)
	s.ps[0].pc = 5
	s.ps[0].medkits = 0
	s.ps[0].hp = 10
	s.ps[1].state = Sim.OUT
	Net.sim = s
	s._hit_gen(99999)
	ok(s.phase == Sim.LOST, "Máy hết máu: thua tầng, không phải thua cả Region")
	run(s, Tuning.LOST_TIME + 0.1)
	await get_tree().process_frame
	var r := Net.sim
	ok(r != s and r.phase == Sim.REST and r.round_no == 2 and r.arena.floor_no == 0, "Về phòng nghỉ trước tầng đó")
	ok(r.ps[0].medkits == 3 and r.ps[0].hp == r.ps[0].max_hp and int(r.ps[0].pc) == 90, "Đầy máu, Medkit và tiền trở về như lúc bước vào phòng nghỉ")
	ok(r.ps[1].state == Sim.NORMAL, "Người bị loại trong tầng thua được chơi lại")
	board(r)
	run(r, Tuning.LIFT_TIME + 0.1)
	r = await next_sim(r)
	ok(r.phase == Sim.PLAY and r.round_no == 3 and r.gen_on and r.gen.hp == r.gen.hp_max, "Tầng 3 bắt đầu lại, máy đầy máu")

func _pressure() -> void:
	var s := at_round(2, 3)
	var p := s.ps[0]
	p.pos = Arena.GEN + Vector2(40, 0)
	s.gen.hp = 500
	run(s, 5)
	s.act(0, ["press"])
	s.act(0, ["press"])
	ok(is_equal_approx(s.gen.hp, 500 + Tuning.PRESS_BONUS), "Giữ áp suất: thưởng máu cho máy, không gửi dồn được")
	p.pos = Vector2(100, 650)
	run(s, 5)
	s.act(0, ["press"])
	ok(s.gen.hp < 500 + Tuning.PRESS_BONUS + 1, "Đứng xa máy thì không được thưởng")
	s = at_round(1, 3)
	p = s.ps[0]
	p.pos = Arena.GEN + Vector2(40, 0)
	p.flags = Sim.F_USE
	s.gen.hp = 300
	run(s, 1)
	ok(absf(s.gen.hp - 300 - Tuning.FIX_RATE * Tuning.FIX_K[0]) < 1.5, "Chơi một mình: giữ phím sửa như cũ")

func _core() -> void:
	make(4)
	var s := Sim.new()
	s.setup(Net.roster, {"next": 4, "fresh": true, "players": []})
	var id: int = s.drops.keys().filter(func(k: int) -> bool: return s.drops[k][0] == 2)[0]
	ok(s.core_given, "Qua tầng 3: Phoenix Core có ở phòng nghỉ")
	var p := s.ps[2]
	p.pos = s.drops[id][1]
	run(s, 0.3)
	ok(not p.core, "Đi ngang qua không tự nhặt")
	p.flags = Sim.F_USE
	run(s, 0.3)
	ok(p.core and not s.drops.has(id), "Giữ phím thì nhận được")
	p.flags = 0
	var again := Sim.new()
	again.setup(Net.roster, s.check)
	ok(again.drops.values().filter(func(d: Array) -> bool: return d[0] == 2).size() == 1 and again.drops.size() == 2, "Chơi tiếp từ file lưu: đồ trong phòng không nhân đôi")
	var kept := s.check
	s = at_round(4, 4)
	s.check = kept
	p = s.ps[2]
	p.core = true
	hit(s, p)
	run(s, 29)
	ok(p.state == Sim.DOWNED and p.core, "Gục nhưng còn giờ chờ cứu: chưa dùng Phoenix Core")
	run(s, 1.5)
	ok(p.state == Sim.NORMAL and p.hp == roundi(110 * 0.35) and not p.core, "Hết giờ: đứng dậy với 35% HP, mất Phoenix Core")
	ok(s.check.players.all(func(d: Dictionary) -> bool: return not d.core) and s.check.drops.all(func(d: Array) -> bool: return d[0] != 2), "Đã dùng thì chơi lại tầng cũng không có lại")
	p.grace = 0.0
	hit(s, p)
	run(s, 23)
	ok(p.state == Sim.OUT, "Lần sau thì bị loại như thường")
	s = at_round(4, 4)
	s.ps[3].core = true
	for q in s.ps:
		hit(s, q)
	ok(s.phase == Sim.PLAY and s.ps[3].state == Sim.NORMAL, "Cả đội cùng gục: Phoenix Core kích hoạt ngay")
	hit(s, s.ps[3])
	ok(s.phase == Sim.WIPE, "Hết Phoenix Core mà gục hết thì thua")

func _save() -> void:
	SaveGame.erase(true)
	var s := at_round(4, 1)
	Net.saving = true
	s._checkpoint(1)
	ok(SaveGame.read(true).is_empty(), "Chưa qua tầng 1 thì chưa có file lưu")
	s.ps[0].medkits = 2
	s.ps[1].core = true
	s.ps[3].hp = 0
	s.ps[3].state = Sim.OUT
	clear(s)
	var d := SaveGame.read(true)
	ok(d.get("next") == 2 and d.players.size() == 4 and d.fresh, "Xong tầng thì lưu")
	Net.roster[3] = {}
	var r := Sim.new()
	r.setup(Net.roster, d)
	ok(r.phase == Sim.REST and r.round_no == 1 and r.drops.size() == 1 and r.ps.size() == 3 and r.ps[0].medkits == 2 and r.ps[1].core, "Chơi tiếp: đúng tầng, Medkit, Phoenix Core")
	ok(SaveGame.read(true).players.size() == 4, "Người chưa vào lại vẫn còn trong file lưu")
	Net.roster[3] = {"name": "P3", "char": 3, "peer": 4}
	r.set_connected(3, true)
	ok(r.get_p(3).hp == Tuning.RETURN_HP and r.get_p(3).kills == d.players[3].kills, "Người vào sau nhận lại đồ của mình")
	r._begin_round(2)
	for p in r.ps:
		p.medkits = 0
		p.core = false
		hit(r, p)
	ok(r.phase == Sim.WIPE and SaveGame.read(true).get("next") == 2, "Cả đội gục hết: vẫn còn file lưu ở tầng đang chơi")
	for bad_text: String in ["", "{", "[]", "{\"v\":1}", "{\"v\":1,\"next\":\"x\",\"players\":[]}", "{\"v\":99,\"next\":3,\"players\":[{}]}"]:
		var f := FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
		f.store_string(bad_text)
		f.close()
		if not SaveGame.read(true).is_empty():
			ok(false, "File hỏng: " + bad_text)
	var g := FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
	g.store_string("{\"v\":1,\"next\":3,\"players\":[{\"id\":5,\"hp\":99999,\"medkits\":-4}],\"drops\":[[99,1e9,2],\"x\"]}")
	g.close()
	d = SaveGame.read(true)
	ok(d.players[0].hp == 200 and d.players[0].bag[Items.MEDKIT] == 0 and d.players[0].guns == [0, -1] and d.drops.size() == 1 and d.drops[0][0] == 0, "File hỏng bị bỏ qua, số vô lý bị giới hạn")
	SaveGame.erase(true)
	Net.saving = false
	Net.tales = false
