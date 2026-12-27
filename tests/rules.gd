extends Node
## Kiểm tra luật đã chốt. Chạy: godot --headless --path . res://tests/rules.tscn
var bad := 0
var n := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
	print(("ĐẠT   " if c else "HỎNG  ") + what)

func make(k: int) -> Sim:
	Net.mode = Net.HOST
	Net.solo = true  # không gửi mạng
	Net.saving = false
	Net.tales = false
	Net.roster = [{}, {}, {}, {}]
	for i in k:
		Net.roster[i] = {"name": "P%d" % i, "char": i, "peer": i + 1}
	var s := Sim.new()
	s.setup(Net.roster, {"next": 1}, true)
	s.arena.free()  # dùng bản đồ rộng ở tầng 3 cho mọi bài kiểm tra luật
	s.arena = Arena.new(3)
	s.gen.flow = s.arena.flow([Arena.GEN])
	s.switches.clear()
	s.job.plain = true
	s.to_spawn = 5
	s._spawn_t = 9999.0
	for p in s.ps:
		p.pos = Vector2(500, 305)
		p.pc = 0.0
	return s

func board(s: Sim) -> void:
	for p in s.ps:
		p.pos = s.arena.lift.get_center()

## Chờ Net dựng tầng mới sau khi thang máy chạy.
func next_sim(s: Sim) -> Sim:
	for i in 6:
		if Net.sim != s:
			break
		await get_tree().process_frame
	return Net.sim

func run(s: Sim, sec: float) -> void:
	for i in int(sec * 60):
		s.step(1.0 / 60.0)

func hit(s: Sim, p: Sim.P) -> void:
	p.grace = 0.0
	s._hurt(p, 999)

## Tự dùng Medkit để hồi máu.
func _heal(s: Sim, p: Sim.P) -> void:
	p.medkits = 2
	p.hp = 20
	p.flags = Sim.F_HEAL | Sim.F_MOVE
	run(s, 1.0)
	ok(p.hp == 20 and p.medkits == 2 and p.prog > 0.4, "Đang dùng Medkit: vẫn đi được, chưa mất Medkit")
	p.grace = 0.0
	s._hurt(p, 5)
	var at := p.prog
	run(s, 0.4)
	ok(is_equal_approx(p.prog, at) and p.medkits == 2, "Trúng đòn thì khựng lại, không mất Medkit và tiến độ")
	run(s, 1.4)
	ok(p.hp == 15 + Tuning.HEAL_HP and p.medkits == 1, "Dùng xong: hồi %d HP, mất 1 Medkit" % Tuning.HEAL_HP)
	run(s, 3.0)
	ok(p.medkits == 1, "Vẫn giữ phím thì không dùng luôn Medkit thứ hai")
	p.flags = 0
	run(s, 0.1)
	p.flags = Sim.F_HEAL
	run(s, 1.0)
	p.flags = 0
	run(s, 0.1)
	ok(p.prog == 0.0 and p.medkits == 1, "Nhả phím giữa chừng: làm lại từ đầu, không mất Medkit")
	p.hp = p.max_hp
	p.flags = Sim.F_HEAL
	run(s, 3.0)
	ok(p.medkits == 1, "Máu đầy thì không dùng Medkit")

## Cả đội gục ở tầng nào thì chơi lại tầng đó.
func _again() -> void:
	Net.host(true)
	for i in 2:
		Net.roster[i] = {"name": "P%d" % i, "char": i, "rig": 0, "vote": 0, "peer": i + 1, "id": "w%d" % i}
	Net.sim = Sim.new()
	Net.sim.setup(Net.roster, {"next": 4, "diff": 1, "tf": 70, "players": [{"id": "w0", "name": "P0", "hp": 40, "bag": Items.empty(), "pack": 0, "heavy": false, "guns": [0, -1], "mags": [9, 0], "kills": 3, "saves": 0, "downs": 1, "core": false, "pc": 55}]}, true)
	var s := Net.sim
	s.ps[0].pc = 999.0
	s.ps[0].bag[0] = 50
	for p in s.ps:
		hit(s, p)
	ok(s.phase == Sim.WIPE and Net.elected() == 1, "Cả đội gục ở tầng 4: phiếu độ khó giữ mức đang chơi")
	Net.retry()
	await get_tree().process_frame
	var r := Net.sim
	ok(r != s and r.phase == Sim.REST and r.round_no == 3 and r.diff == 1 and r.bank.tf == 70, "Chơi lại: về phòng nghỉ trước tầng 4, cùng độ khó")
	ok(r.ps[0].hp == r.ps[0].max_hp and r.ps[0].medkits == 1 and int(r.ps[0].pc) == 55 and r.ps[0].bag[0] == 0, "Đầy máu, có ít nhất 1 Medkit, đồ và tiền như lúc bước vào tầng")
	Net.retry()
	ok(Net.sim == r, "Chưa thua thì không chơi lại được")
	Net.sim = null

func clear(s: Sim) -> void:
	s.to_spawn = 0
	s.zs.clear()
	run(s, 0.05)

func _ready() -> void:
	var s := make(4)
	var a := s.ps[0]
	var b := s.ps[1]
	hit(s, a)
	ok(a.state == Sim.DOWNED, "Hết HP thì Downed")
	b.flags = Sim.F_USE
	b.medkits = 0
	run(s, 2.5)
	b.grace = 0.0
	s._hurt(b, 5)
	run(s, 0.1)
	ok(a.prog == 0.0, "Trúng đòn khi đang cứu: hủy tiến độ")
	run(s, 4.7)
	ok(a.state == Sim.NORMAL and a.hp == Tuning.REVIVE_HP , "Cứu bằng tay không: đứng dậy với %d HP, không cần Medkit" % Tuning.REVIVE_HP)
	_heal(s, b)
	b.flags = 0
	hit(s, a)
	ok(absf(a.bleed - 22.0) < 0.1, "Gục lần 2: thời gian chờ còn 22 giây")
	run(s, 23)
	ok(a.state == Sim.OUT, "Hết giờ chờ thì Eliminated")
	run(s, 3)
	ok(a.state == Sim.OUT, "Eliminated không tự trở lại giữa Round")
	clear(s)
	ok(s.phase == Sim.CLEAR and a.state == Sim.NORMAL and a.hp == Tuning.RETURN_HP, "Đội qua tầng: Eliminated trở lại với %d HP" % Tuning.RETURN_HP)
	s = make(4)
	for p in s.ps:
		hit(s, p)
	ok(s.phase == Sim.WIPE, "Cả đội gục: thua")
	await _again()
	s = make(4)
	s.set_connected(2, false)
	hit(s, s.ps[2])
	ok(s.ps[2].state == Sim.NORMAL, "Người rớt mạng không bị đánh")
	hit(s, s.ps[0]); hit(s, s.ps[1]); hit(s, s.ps[3])
	ok(s.phase == Sim.WIPE, "Những người còn kết nối gục hết: thua")
	s = make(2)
	hit(s, s.ps[1])
	var t := s.ps[1].bleed
	s.ps[1].hp = 0
	s.set_connected(1, false)
	run(s, 5)
	ok(absf(s.ps[1].bleed - t) < 0.01, "Rớt mạng khi đang gục: đồng hồ dừng lại")
	s.set_connected(1, true)
	run(s, 1)
	ok(s.ps[1].bleed < t, "Vào lại: đồng hồ chạy tiếp")
	s = make(1)
	hit(s, s.ps[0])
	ok(s.phase == Sim.PLAY, "Chơi một mình, còn Medkit: chưa thua")
	s.ps[0].flags = Sim.F_USE
	run(s, Tuning.SELF_TIME + 0.1)
	ok(s.ps[0].state == Sim.NORMAL and s.ps[0].medkits == 0, "Chơi một mình: gục thì dùng Medkit tự đứng dậy")
	hit(s, s.ps[0])
	ok(s.phase == Sim.WIPE, "Chơi một mình, hết Medkit: thua")
	await _lift()
	await _switches()
	_maps()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

## Phòng nghỉ không tính giờ; thang máy đợi đủ người, kể cả người mất kết nối.
func _lift() -> void:
	make(4)
	var s := Sim.new()
	s.setup(Net.roster)
	Net.sim = s
	ok(s.phase == Sim.REST and s.round_no == 0 and s.arena.floor_no == 0, "Chơi mới: bắt đầu ở phòng nghỉ")
	ok(s.ps.all(func(p: Sim.P) -> bool: return int(p.pc) == Tuning.START_PC), "Phòng nghỉ đầu tiên: mỗi người có sẵn %d PC" % Tuning.START_PC)
	run(s, 90)
	ok(s.phase == Sim.REST and not s.riding, "Phòng nghỉ không tính giờ")
	s.act(0, ["buy", Bank.MEDKIT])
	board(s)
	s.ps[3].pos = s.arena.starts[3]
	run(s, 10)
	ok(not s.riding, "Thiếu một người thì thang máy không chạy")
	board(s)
	s.set_connected(2, false)
	run(s, 10)
	ok(not s.riding and s.missing().size() == 1, "Có người mất kết nối thì thang máy đợi")
	s.set_connected(2, true)
	run(s, 1)
	s.ps[1].pos = s.arena.starts[1]
	run(s, 0.1)
	ok(s.lift_t == 0.0, "Bước ra khi đang đếm thì đếm lại từ đầu")
	board(s)
	run(s, Tuning.LIFT_TIME + 0.1)
	var r := await next_sim(s)
	ok(r != s and r.phase == Sim.PLAY and r.round_no == 1 and r.arena.floor_no == 1, "Đủ người: tới tầng 1")
	ok(r.ps[0].medkits == 2 and int(r.ps[0].pc) == 20, "Đồ đã mua được mang theo")
	ok(r.ps[0].epoch != s.ps[0].epoch, "Gói vị trí gửi trễ từ tầng trước bị bỏ qua")
	r.job.call_t = 0.01
	run(r, 0.1)
	ok(r.phase == Sim.CLEAR and not r.riding, "Xong tầng: thang máy mở, chưa đi đâu cả")
	var at := r.ps[0]
	at.grace = 0.0
	r._hurt(at, 50)
	ok(at.hp == at.max_hp, "Xong tầng rồi thì không mất máu nữa")
	board(r)
	run(r, Tuning.LIFT_TIME + 0.1)
	var q := await next_sim(r)
	ok(q.phase == Sim.REST and q.round_no == 1 and q.drops.size() == 1, "Lên thang máy: phòng nghỉ, có 1 Medkit chung")
	ok(q.check.next == 2 and not q.check.fresh, "Hiện trạng được ghi lúc bước vào phòng nghỉ")

func _switches() -> void:
	var s := Sim.new()
	s.setup(Net.roster, {"next": 1}, true)
	s.to_spawn = 0
	run(s, 1)
	ok(s.phase == Sim.PLAY, "Tầng 1: chưa bật cầu dao thì chưa xong")
	var at := s.arena.spots_of(Arena.SWITCH)
	var p := s.ps[0]
	p.pos = at[0] + Vector2(0, 14)
	p.flags = Sim.F_USE
	run(s, s.by_team(Tuning.SWITCH_TIME) * 0.5)
	p.flags = 0
	run(s, 1)
	ok(s.switches[0] > 0.4 and s.switches[0] < 0.6, "Bỏ giữa chừng: tiến độ cầu dao còn nguyên")
	p.flags = Sim.F_USE
	Dev.a["god"] = "1"
	for k in 3:
		p.pos = at[k] + Vector2(0, 14)
		p.jolt = 0.0
		run(s, s.by_team(Tuning.SWITCH_TIME) + 0.2)
	ok(s.phase == Sim.PLAY, "Bật đủ 3 cầu dao: phải chờ thang máy")
	run(s, Tuning.CALL_TIME + Tuning.SIREN_LEAD + 0.2)
	Dev.a.erase("god")
	ok(s.phase == Sim.CLEAR and s.zs.is_empty(), "Cầm cự đủ giờ: thang máy tới, zombie bị quét sạch")
	s = Sim.new()
	s.setup(Net.roster, {"next": 2}, true)
	s._spawn_t = 9999.0
	var z := Sim.Z.new()
	z.pos = Vector2(400, 180)
	z.t = 99.0
	z.state = Sim.WALK
	s.zs.append(z)
	var x := z.pos.x
	s._walk(z, 0.5)
	ok(absf(z.pos.x - x) > Tuning.BELT_SPEED * 0.3, "Tầng 2: băng chuyền đẩy zombie")

func _maps() -> void:
	for no in 6:
		var a := Arena.new(no)
		if no == 4:
			var shut := a.flow([a.starts[0]])
			ok(shut[a.cell(a.lift.get_center())] > 9999 and shut[a.cell(a.spots_of(Arena.PAD)[0] + Vector2(0, 16))] < 999 and a.notes.all(func(q: Vector2) -> bool: return shut[a.cell(q)] < 999), "Tầng hầm: cổng đóng thì chưa tới được thang máy, nhưng tới được bàn phím và mọi chỗ có giấy")
			a.open_bars()
		var f := a.flow([a.starts[0]])
		var cut := 0
		for i in Arena.W * Arena.H:
			if a.solid[i] == 0 and f[i] > 9999:
				cut += 1
		var fit := a.starts.all(func(q: Vector2) -> bool: return not a.blocked(q.x, q.y, 5.0) and (a.entry.has_point(q) or no == Tuning.ROUNDS and a.entry.grow(24).has_point(q)))  # tầng Boss: đứng ngay ngoài cửa thang máy
		var reach := func(q: Vector2) -> bool:
			return [Vector2(0, 16), Vector2(16, 0), Vector2(-16, 0), Vector2(0, -16)].any(func(o: Vector2) -> bool: return not a.is_solid(q.x + o.x, q.y + o.y))
		var use := a.spots.all(func(c: Array) -> bool: return reach.call(c[1]))
		ok(cut == 0 and fit and use and not a.is_solid(a.supply.x, a.supply.y) and f[a.cell(a.lift.get_center())] < 999, "Bản đồ %d (%s): mọi ô, thang máy và đồ dùng đều tới được" % [no, Tuning.FLOORS[no]])
		var gate_ok := a.gates.all(func(g: Vector2) -> bool: return not a.blocked(g.x - 9, g.y - 3, 4) and not a.blocked(g.x + 9, g.y + 3, 4))
		ok(gate_ok and (no == 0 or a.gates.size() >= 8), "Bản đồ %d: zombie không chui lên trong tường" % no)
		if no == 2:
			ok(a.vents.all(func(v: Vector2) -> bool: return not a.blocked(v.x, v.y, 5.0) and f[a.cell(v)] < 999), "Tầng 2: mọi miệng ống đều tới được")
		a.free()
