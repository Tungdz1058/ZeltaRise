extends "res://tests/skills.gd"
## Kiểm tra Round phòng thủ, Phoenix Core và file lưu. Chạy: godot --headless --path . res://tests/defend.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_defend()
	await _lost()
	_core()
	_save()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func at_round(k: int, no: int) -> Sim:
	var s := make(k)
	for p in s.ps:
		p.pos = Vector2(100, 650)
	s._begin_round(no)
	s._spawn_t = 9999.0
	return s

func _defend() -> void:
	var s := at_round(4, 2)
	ok(s.gen_on and s.defending() and s.clock() == Tuning.HOLD_TIME[1], "Round 2 là Round phòng thủ, có đồng hồ")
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
	ok(absf(by_fort - Tuning.FIX_RATE) < 1.5, "Giữ phím cạnh máy thì sửa được")
	p.flags = 0
	s.gen.hp = 500
	s.ps[1].pos = p.pos
	s.ps[1].flags = Sim.F_USE
	run(s, 1)
	ok(s.gen.hp - 500 > by_fort * 1.6, "Kenza sửa nhanh hơn")
	s.gen.hp = 900
	s.booms.append([0.0, Arena.GEN + Vector2(30, 0), -1])
	s.ps[1].flags = 0
	run(s, 0.1)
	ok(s.gen.hp <= 900 - Tuning.GEN_BOOM + 1, "Nổ cạnh máy thì máy mất nhiều máu")
	zed(s, Vector2(700, 305))
	s.hold = 0.05
	ev.clear()
	run(s, 0.2)
	ok(s.phase == Sim.REST and s.zs.is_empty() and heard("sweep") == 1, "Giữ đủ giờ: máy quét sạch zombie, qua Round")
	s = at_round(4, 3)
	z = zed(s, Vector2(620, 356))
	z.siege = true
	s._hit_gen(500)
	run(s, 3)
	ok(s.gen.hp == s.gen.hp_max and s.phase == Sim.PLAY, "Round thường: máy không bị đánh")

func _lost() -> void:
	var s := at_round(4, 2)
	s.ps[0].medkits = 3
	s.ps[0].hp = 77
	s._checkpoint(2)
	s.ps[0].medkits = 0
	s.ps[0].hp = 10
	s.ps[1].state = Sim.OUT
	Net.sim = s
	s._hit_gen(99999)
	ok(s.phase == Sim.LOST, "Máy hết máu: thua Round, không phải thua cả Region")
	run(s, Tuning.LOST_TIME + 0.1)
	await get_tree().process_frame
	var r := Net.sim
	ok(r != s and r.phase == Sim.REST and r.round_no == 1, "Chơi lại đúng Round đó sau một lúc nghỉ")
	ok(r.ps[0].medkits == 3 and r.ps[0].hp == 77, "HP và Medkit trở về như trước Round")
	ok(r.ps[1].state == Sim.NORMAL, "Người bị loại trong Round thua được chơi lại")
	run(r, Tuning.RESUME_TIME + 0.1)
	ok(r.phase == Sim.PLAY and r.round_no == 2 and r.gen_on and r.gen.hp == r.gen.hp_max, "Round 2 bắt đầu lại, máy đầy máu")

func _core() -> void:
	var s := at_round(4, 3)
	clear(s)
	var id: int = s.drops.keys().filter(func(k: int) -> bool: return s.drops[k][0] == 2)[0]
	ok(s.core_given, "Qua Round 3: Phoenix Core xuất hiện")
	var p := s.ps[2]
	p.pos = s.drops[id][1]
	run(s, 0.3)
	ok(not p.core, "Đi ngang qua không tự nhặt")
	p.flags = Sim.F_USE
	run(s, 0.3)
	ok(p.core and not s.drops.has(id), "Giữ phím thì nhận được")
	p.flags = 0
	s.round_no = 3
	s.zs.clear()
	s._round_cleared()
	ok(s.drops.values().filter(func(d: Array) -> bool: return d[0] == 2).is_empty(), "Mỗi Region chỉ có 1 viên")
	s._begin_round(4)
	s._spawn_t = 9999.0
	hit(s, p)
	run(s, 29)
	ok(p.state == Sim.DOWNED and p.core, "Gục nhưng còn giờ chờ cứu: chưa dùng Phoenix Core")
	run(s, 1.5)
	ok(p.state == Sim.NORMAL and p.hp == roundi(110 * 0.35) and not p.core, "Hết giờ: đứng dậy với 35% HP, mất Phoenix Core")
	ok(s.check.players.filter(func(d: Dictionary) -> bool: return d.core).is_empty(), "Đã dùng thì chơi lại Round cũng không có lại")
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
	ok(SaveGame.read(true).is_empty(), "Chưa qua Round 1 thì chưa có file lưu")
	s.ps[0].medkits = 2
	s.ps[1].core = true
	s.ps[3].hp = 0
	s.ps[3].state = Sim.OUT
	clear(s)
	var d := SaveGame.read(true)
	ok(d.get("next") == 2 and d.players.size() == 4 and d.drops.size() == 1, "Vào khu nghỉ thì lưu")
	Net.roster[3] = {}
	var r := Sim.new()
	r.setup(Net.roster, d)
	ok(r.phase == Sim.REST and r.round_no == 1 and r.ps.size() == 3 and r.ps[0].medkits == 2 and r.ps[1].core, "Chơi tiếp: đúng Round, Medkit, Phoenix Core")
	run(r, Tuning.RESUME_TIME + 0.2)
	ok(r.phase == Sim.PLAY and r.round_no == 2, "Chơi tiếp: vào đúng Round 2")
	ok(SaveGame.read(true).players.size() == 4, "Người chưa vào lại vẫn còn trong file lưu")
	Net.roster[3] = {"name": "P3", "char": 3, "peer": 4}
	r.set_connected(3, true)
	ok(r.get_p(3).hp == Tuning.RETURN_HP and r.get_p(3).kills == d.players[3].kills, "Người vào sau nhận lại đồ của mình")
	for p in r.ps:
		p.medkits = 0
		p.core = false
		hit(r, p)
	ok(r.phase == Sim.WIPE and SaveGame.read(true).is_empty(), "Cả đội gục hết: xóa file lưu, chơi lại từ đầu Region")
	for bad_text: String in ["", "{", "[]", "{\"v\":1}", "{\"v\":1,\"next\":\"x\",\"players\":[]}", "{\"v\":99,\"next\":3,\"players\":[{}]}"]:
		var f := FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
		f.store_string(bad_text)
		f.close()
		if not SaveGame.read(true).is_empty():
			ok(false, "File hỏng: " + bad_text)
	var g := FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
	g.store_string("{\"v\":1,\"next\":3,\"players\":[{\"id\":5,\"hp\":99999,\"medkits\":-4}],\"drops\":[[9,1e9,2],\"x\"]}")
	g.close()
	d = SaveGame.read(true)
	ok(d.players[0].hp == 200 and d.players[0].medkits == 0 and d.drops.size() == 1 and d.drops[0][0] == 2, "File hỏng bị bỏ qua, số vô lý bị giới hạn")
	SaveGame.erase(true)
	Net.saving = false
	var a := Arena.new()
	var fl := a.flow([a.starts[0]])
	ok(a.starts.all(func(q: Vector2) -> bool: return a.gen_dist(q) > 1.0) and fl[a.cell(Arena.SUPPLY)] < 99, "Chỗ xuất phát và đồ tiếp tế không bị máy che")
