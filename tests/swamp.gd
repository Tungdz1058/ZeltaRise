extends "res://tests/missions.gd"
## Kiểm tra khu vực 2: độc, lửa, zombie mới, bốn phòng, đồ mới, lưu game. Chạy: godot --headless --path . res://tests/swamp.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_map()
	_tox()
	_fire()
	_foes()
	_reviver()
	_room1()
	_room2()
	_room3()
	_room4()
	_gear()
	_flow_of_regions()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func room(k: int, no: int) -> Sim:
	var s := floor_at(k, no)
	s.haz._leak_t = 9999.0
	s.haz._lurk_t = 9999.0
	for p in s.ps:
		p.grace = 0.0
	return s

func safe_spot(s: Sim) -> void:
	for p in s.ps:
		p.pos = s.arena.entry.get_center()

func _map() -> void:
	for no in range(6, 12):
		var a := Arena.new(no)
		var f := a.flow([a.lift.get_center()])
		var lost := a.gates.filter(func(g: Vector2) -> bool: return f[a.cell(g)] >= 9999)
		ok(lost.is_empty() and a.starts.all(func(v: Vector2) -> bool: return f[a.cell(v)] < 9999), "%s: cửa ra tới được từ mọi cửa zombie và chỗ xuất phát %s" % [Tuning.FLOORS[no] if no < 11 else "Phòng nghỉ", lost])
		var bad_spots: Array = []
		for x: Array in a.spots:
			var near := [Vector2(0, 16), Vector2(16, 0), Vector2(-16, 0), Vector2(0, -16)].any(func(d: Vector2) -> bool: return f[a.cell(x[1] + d)] < 9999)
			if not near:
				bad_spots.append(x)
		ok(bad_spots.is_empty(), "Đồ dùng nào cũng tới gần được %s" % [bad_spots])
		ok(a.barrels.all(func(b: Vector2) -> bool: return not a.is_solid(b.x, b.y)) and a.nests.all(func(b: Vector2) -> bool: return not a.is_solid(b.x, b.y)) and a.kegs.all(func(b: Vector2) -> bool: return not a.is_solid(b.x, b.y)), "Thùng dầu, ổ không nằm trong tường")
		a.free()
	var y := Arena.new(7)
	ok(y.docks.size() == 5 and y.hatches.size() == 3 and y.hatches.all(func(h: Array) -> bool: return h[1]), "Hồ có năm chỗ đỗ và ba cổng đang đóng")
	y.free()

func _tox() -> void:
	var s := room(4, 6)
	safe_spot(s)
	var p := s.ps[0]
	s.haz.cloud(p.pos, 60, 30, 1.0, Hazard.LEAK)
	for q in s.ps.slice(1):
		q.pos += Vector2(300, 0)
	run(s, 6)
	ok(absf(p.tox - 6.0 / Tuning.TOX_FILL) < 0.03 and s.ps[1].tox == 0.0, "Đứng trong khí thì ngấm độc, người ở ngoài thì không")
	ok(p.hp == p.max_hp, "Chưa đầy thanh thì chưa mất máu")
	run(s, 7)
	ok(p.tox == 1.0 and p.hp < p.max_hp, "Đầy thanh thì mất máu dần")
	var hp := p.hp
	s.haz.clouds.clear()
	run(s, 3)
	ok(p.tox < 0.7, "Ra chỗ thoáng thì độc tan")
	p.tox = 0.9
	p.hp = p.max_hp
	p.medkits = 1
	p.flags = Sim.F_HEAL
	run(s, 5.0)
	ok(p.tox == 0.0 and p.medkits == 0, "Đầy máu mà nhiễm độc nặng vẫn dùng Medkit để giải độc được")
	p.flags = 0
	s.ps[1].suit = true
	s.haz.cloud(s.ps[1].pos, 60, 30, 1.0, Hazard.LEAK)
	run(s, 6)
	ok(absf(s.ps[1].tox - 0.5 * Tuning.TOX_SUIT) < 0.03, "Áo chống độc làm độc ngấm chậm hơn")
	s = room(4, 6)
	ev.clear()
	s.haz.leak(s, s.arena.supply)
	run(s, 1)
	ok(heard("leak") == 1 and s.haz.clouds.is_empty(), "Rò khí báo trước hai giây")
	run(s, 1.5)
	ok(s.haz.clouds.size() == 1, "Rồi khí mới phun")
	for i in 4:
		s.haz.cloud(s.arena.supply + Vector2(i * 50, 0), 70, 20, 1, Hazard.LEAK)
	ok(s.haz.big() == Tuning.CLOUD_MAX, "Không bao giờ có quá %d đám khí lớn" % Tuning.CLOUD_MAX)
	s.haz._leak_t = 0.1
	run(s, 0.3)
	ok(s.haz._warn.is_empty(), "Đang đủ khí thì không rò thêm")
	hp = 0

func _fire() -> void:
	var s := room(4, 6)
	safe_spot(s)
	var at := s.arena.supply
	s.haz.cloud(at, 50, 20, 1, Hazard.LEAK)
	s.haz.flame(s, at, 0)
	ok(s.haz.clouds.is_empty(), "Lửa đốt sạch khí độc")
	var z := zed(s, at + Vector2(10, 0))
	z.hp = 400
	z.stun = 99
	var p := s.ps[0]
	p.pos = at + Vector2(-10, 0)
	run(s, 2.1)
	var lost_z := 400 - z.hp
	ok(p.hp < p.max_hp and lost_z > 0, "Lửa đốt cả zombie lẫn người chơi")
	p.pos = s.arena.entry.get_center()
	s = room(4, 6)
	safe_spot(s)
	var o: Hazard.Prop = s.haz.props[0]
	var b := Sim.B.new()
	b.pos = o.pos
	b.vel = Vector2(1, 0)
	b.dmg = 50
	b.life = 1.0
	b.pierce = 1
	s.bs.append(b)
	ev.clear()
	run(s, 0.4)
	ok(heard("unprop") >= 1 and heard("boom") >= 1 and s.haz.fires.size() >= 1, "Bắn thùng dầu thì nổ và để lại lửa")
	run(s, Tuning.BARREL_BACK + 0.5)
	ok(o.gone <= 0.0 and o.hp > 0.0, "Một lúc sau có thùng khác")
	p = s.ps[0]
	p.bag[Items.NADE] = 0
	p.nades = 1
	p.pos = s.arena.supply + Vector2(-110, 0)
	s.haz.fires.clear()
	s._throw(p, p.pos, s.arena.supply)
	run(s, 1.2)
	ok(s.haz.fires.size() >= 1, "Lựu đạn ở khu vực 2 để lại vùng lửa")

func _foes() -> void:
	var s := room(4, 6)
	safe_spot(s)
	var at := s.arena.supply
	s.spawn(at, 2)
	s.harm(s.zs[-1], 999, 0, 0, at)
	ok(s.haz.clouds.size() == 1 and s.haz.clouds[0][5] == Hazard.SPORE and s.booms.is_empty(), "Kẻ Mang Bào Tử chết thì thành đám khí, không nổ")
	s.spawn(at, 7)
	var z: Sim.Z = s.zs[-1]
	z.hp = 1000
	var b := Sim.B.new()
	b.gun = Items.SNIPER
	b.dmg = 100
	b.vel = Vector2.RIGHT
	b.pos = z.pos
	s._hit(z, b)
	ok(z.hp == 1000 - int(100 * Tuning.GOO_TAKEN), "Chất nhầy nuốt bớt sát thương của mọi khẩu súng")
	s.haz.ignite(z)
	var hp := z.hp
	s._hit(z, b)
	ok(z.bare and z.hp == hp - 100, "Đốt hết nhầy thì ăn đủ sát thương")
	s = room(4, 8)
	safe_spot(s)
	var p := s.ps[0]
	var mud := Vector2(22.5, 21.5) * 16
	ok(s.arena.ground(mud) == Arena.MUD, "Chỗ thử là bùn")
	p.pos = mud
	s.spawn(mud + Vector2(8, 0), 4)
	z = s.zs[-1]
	z.pos = mud + Vector2(8, 0)
	z.hid = true
	z.cool = 0
	run(s, 0.3)
	ok(z.hid and heard("lurk") == 1 and p.pin == null, "Kẻ Vùi Bùn sủi bọt báo trước")
	run(s, 0.6)
	ok(p.pin == z and not z.hid, "Rồi trồi lên kéo người đứng trong bùn")
	for i in 20:
		s._struggle(p)
	ok(p.pin == null, "Bấm liên tục thì thoát được")
	s = room(4, 8)
	safe_spot(s)
	p = s.ps[0]
	s.spawn(mud, 4)
	z = s.zs[-1]
	z.pos = Vector2(26.5, 21.5) * 16
	z.hid = true
	z.cool = 0
	p.pos = Vector2(28.5, 21.5) * 16
	run(s, 3)
	ok(p.pin == null and z.hid, "Đứng trên đất khô thì nó không kéo được")

func _reviver() -> void:
	var s := room(2, 8)
	safe_spot(s)
	s.job.risen = true
	s.job.boss_t = 0.0
	s.job.nest = [-1.0, -1.0, -1.0]
	var e: Reviver = s.spawn_elite()
	Dev.a["god"] = "1"
	ok(e is Reviver and e.hp_max == Tuning.REV_HP[1], "Tinh anh khu vực 2 là Kẻ Tái Sinh")
	e.hit(s, 100)
	ok(absf(e.hp_max - e.hp - 100 * Tuning.REV_GOO) < 0.1, "Còn nhầy thì đạn chỉ gây một phần")
	e.scorch(s)
	var hp := e.hp
	e.hit(s, 100)
	ok(absf(hp - e.hp - 100) < 0.1, "Bị đốt thì ăn đủ sát thương")
	run(s, Tuning.REV_SOFT + 0.2)
	ok(e.soft <= 0.0, "Rồi lớp nhầy mọc lại")
	e.scorch(s)
	e.hit(s, 99999)
	ok(e.state == Reviver.LIE and e in s.elites, "Hết máu thì nằm xuống chứ chưa chết")
	run(s, Tuning.REV_LIE + 0.2)
	ok(e.state != Reviver.LIE and absf(e.hp - e.hp_max * Tuning.REV_BACK[0]) < 1, "Không đốt thì nó đứng dậy")
	run(s, 1.0)
	e.scorch(s)
	e.hit(s, 99999)
	ev.clear()
	e.scorch(s)
	ok(s.elites.is_empty() and s.phase == Sim.CLEAR, "Đốt lúc đang nằm thì chết hẳn, xong phòng")
	s = room(1, 9)
	s.job.lit = [true, true, true]
	s.job.boss_t = 0.1
	run(s, 0.3)
	ok(s.elites.size() == 1 and s.elites[0].lives == 0 and s.elites[0].hp_max == Tuning.REV_HP[0] * Tuning.REV_WEAK, "Phòng 4 có bản yếu hơn, không đứng dậy")
	Dev.a.erase("god")

func use(s: Sim, i: int, at: Vector2, sec: float) -> void:
	s.ps[i].pos = at
	s.ps[i].flags = Sim.F_USE
	run(s, sec)
	s.ps[i].flags = 0

func _open(s: Sim, i: int, kind: int) -> Vector2:
	s.job.events[i] = kind
	var at := s.arena.spots_of(Arena.LOCKER)[i]
	s.ps[0].pos = at + Vector2(0, 16 if i == 0 else -16)
	s.job.open_locker(s, s.ps[0])
	s.surge = 0
	return at

func _room1() -> void:
	Dev.a["god"] = "1"
	var s := room(4, 6)
	ok(s.job.events.slice(0, 3).all(func(e: int) -> bool: return s.job.events.count(e) == 1), "Ba tủ gặp ba sự cố khác nhau")
	safe_spot(s)
	var at := _open(s, 0, Marsh.BURST)
	ok(s.job.here == 0 and heard("case") == 1, "Mở tủ thì có sự cố")
	s.job.open_locker(s, s.ps[0])
	ok(heard("case") == 1, "Mỗi lúc chỉ một tủ")
	s.ps[1].pos = at + Vector2(0, 110)
	ok(s.haz.toxic(s, s.ps[1]) > 0.0 and s.haz.toxic(s, s.ps[0]) == 0.0, "Vỡ ống: cạnh tủ sạch, xa hơn thì độc")
	run(s, Tuning.BURST_TIME + 0.3)
	ok(s.job.loose and s.drops.values().any(func(d: Array) -> bool: return d[0] == 5), "Giữ đủ lâu thì lấy được bình")
	s.zs.clear()
	s._grab(s.ps[0])
	ok(s.ps[0].carry, "Nhặt bình lên mang")
	s.ps[0].pos = s.arena.spots_of(Arena.PURIFIER)[0] + Vector2(0, 18)
	run(s, 0.1)
	ok(s.job.filters == 1 and s.job.here < 0, "Mang tới máy lọc thì lắp vào")
	at = _open(s, 1, Marsh.SHUT)
	ok(s.arena.hatches[1][1], "Sập cửa: nhà kho bị khóa")
	s.job.shut_t = 26.0
	use(s, 1, s.arena.spots_of(Arena.CRANK)[1] + Vector2(16, 0), s.by_team(Tuning.CRANK_NEED) + 0.2)
	ok(not s.arena.hatches[1][1], "Người ở ngoài quay tay thì cửa mở")
	s.job.filters = 1
	s.job.here = -1
	s.job.loose = false
	_clear_load(s)
	s.haz.clouds.clear()  # khí rò ngẫu nhiên có thể đang phủ đúng chỗ người thứ hai
	at = _open(s, 2, Marsh.LEAK)
	s._grab(s.ps[0])
	ok(s.ps[0].carry and s.haz.toxic(s, s.ps[0]) > 0.0 and s.haz.toxic(s, s.ps[1]) == 0.0, "Bình rò: chỉ người cầm bị ngấm độc")
	s.ps[0].carry = false
	s.job.taken = [false, false, false]
	s.job.here = -1
	s.job.loose = false
	_clear_load(s)
	at = _open(s, 0, Marsh.ROOT)
	ok(s.haz.props.filter(func(o: Hazard.Prop) -> bool: return o.kind == Hazard.POD).size() == Tuning.PODS[3], "Rễ bào tử: có túi mọc quanh tủ")
	for k in 3:
		var w := room(4, 6)
		_open(w, k, Marsh.ROOT)
		var eye: Vector2 = w.job._front(w, w.arena.spots_of(Arena.LOCKER)[k])
		ok(w.job._pods.all(func(o: Hazard.Prop) -> bool: return w.arena.sees(eye, o.pos) and not w.arena.is_solid(o.pos.x, o.pos.y)), "Tủ %d: túi nào cũng bắn tới được từ trước tủ" % (k + 1))
	s.ps[0].flags = Sim.F_USE
	run(s, 1)
	var slow: float = s.job.bar
	for o: Hazard.Prop in s.haz.props.duplicate():
		if o.kind == Hazard.POD:
			s.haz._hit(s, o, 999, 0)
	s.job.bar = 0.0
	run(s, 1)
	ok(s.job.bar > slow * 2.0, "Bắn hết túi thì cắt nhanh hơn hẳn")
	run(s, 8)
	s.ps[0].flags = 0
	ok(s.job.loose, "Cắt xong thì lấy được bình")
	s.job.filters = 2
	s._grab(s.ps[0])
	s.ps[0].pos = s.arena.spots_of(Arena.PURIFIER)[0] + Vector2(0, 18)
	run(s, 0.1)
	ok(s.job.stage == Marsh.PURGE and heard("purge") == 1, "Đủ ba bình thì máy lọc chạy")
	run(s, 12)
	ok(s.job.clog >= 0, "Một lúc sau bình bị tắc")
	var left: float = s.job.left
	run(s, 2)
	ok(s.job.left == left, "Đang tắc thì đồng hồ đứng yên")
	for i in 60:
		if s.phase != Sim.PLAY:
			break
		use(s, 0, s.arena.spots_of(Arena.PURIFIER)[0] + Vector2(0, 16), 1)
	ok(s.phase == Sim.CLEAR and s.zs.is_empty(), "Gỡ tắc và giữ đủ giờ thì xong phòng")
	s = room(1, 6)
	_open(s, 1, Marsh.SHUT)
	ok(s.job.shut_t <= Tuning.SHUT_TIME[0], "Một mình thì cửa tự mở sớm")
	run(s, Tuning.SHUT_TIME[0] + 0.2)
	ok(not s.arena.hatches[1][1], "Và mở thật")
	Dev.a.erase("god")

func _clear_load(s: Sim) -> void:
	for id: int in s.drops.keys():
		if s.drops[id][0] == 5:
			s.drops.erase(id)

func _room2() -> void:
	Dev.a["god"] = "1"
	var s := room(4, 7)
	safe_spot(s)
	s.gen.hp = 99999
	ok(s.job.tide == Marsh.HIGH and s.arena.flood, "Mở phòng: nước đang cao, thuyền ra bến đầu")
	var w := s.ps[1]
	w.pos = Vector2(9, 20) * 16
	ok(s.haz.toxic(s, w) > 0.0, "Lội nước độc thì ngấm")
	run(s, 7.2)
	ok(s.job.tide == Marsh.DRY and absf(s.arena.gen_at.x - s.arena.docks[1]) < 1.0, "Nước rút, thuyền nằm ở bến một")
	ok(s.haz.toxic(s, w) == 0.0, "Nước cạn thì lội được")
	var wh := s.arena.spots_of(Arena.WHEEL)
	s.ps[0].pos = wh[0] + Vector2(-16, 0)
	s.ps[0].flags = Sim.F_USE
	run(s, 3)
	ok(s.job.turn[0] == 0.0, "Bốn người: một bánh quay thì không nhúc nhích")
	s.ps[1].pos = wh[1] + Vector2(-16, 0)
	s.ps[1].flags = Sim.F_USE
	run(s, Tuning.WHEEL_NEED[3] + 0.5)
	ok(s.job.gate_open and not s.arena.hatches[0][1] and s.job.tide_t <= Tuning.EBB_LEFT, "Quay cả hai bánh thì cổng mở, nước lên sớm")
	s.ps[0].flags = 0
	s.ps[1].flags = 0
	run(s, Tuning.EBB_LEFT + Tuning.FLOOD + 0.2)
	ok(s.job.dock == 2 and absf(s.arena.gen_at.x - s.arena.docks[2]) < 1.0, "Nước lên đưa thuyền qua cổng")
	s.gen.hp = 99999
	run(s, Tuning.EBB + 1.0)
	ok(s.job.tide == Marsh.HIGH and s.job.dock == 2, "Không mở kịp thì thuyền nằm yên chờ lượt sau")
	run(s, 1)
	s.gen.hp = 100
	s.job.tide = Marsh.DRY
	s.job.tide_t = 20
	s.zs.clear()
	s.spits.clear()
	s.surge = 0
	s._spawn_t = 99
	use(s, 1, s.arena.gen_at + Vector2(0, 20), 1)
	ok(s.gen.hp > 100, "Giữ phím cạnh thuyền thì vá được")
	s._hit_gen(99999)
	ok(s.phase == Sim.LOST, "Thuyền hỏng hẳn thì thua phòng này")
	s = room(1, 7)
	run(s, 7.2)
	s.gen.hp = 99999
	wh = s.arena.spots_of(Arena.WHEEL)
	use(s, 0, wh[1] + Vector2(-16, 0), Tuning.WHEEL_NEED[0] + 0.3)
	ok(s.job.gate_open, "Một mình thì một bánh là đủ")
	for k in 2:
		s.job.gate_open = true
		s.arena.hatch(k + 1, false)
		s.job.tide = Marsh.DRY
		s.job.tide_t = 0.05
		run(s, Tuning.FLOOD + 0.3)
		s.gen.hp = 99999
	s.job.gate_open = true
	s.job.tide_t = 0.05
	run(s, Tuning.FLOOD + 0.5)
	ok(s.phase == Sim.CLEAR, "Thuyền qua cổng cuối và cập bến thì xong phòng")
	Dev.a.erase("god")

func _room3() -> void:
	Dev.a["god"] = "1"
	var s := room(2, 8)
	safe_spot(s)
	run(s, 0.1)
	ok(s.drops.values().filter(func(d: Array) -> bool: return d[0] == 5).size() == Tuning.KEGS, "Có sẵn hai thùng dầu để vác")
	var b := Sim.B.new()
	b.pos = s.arena.nests[0]
	b.dmg = 500
	ok(s.job.shot(s, b) and s.job.nest[0] == 0.0, "Đạn thường không làm gì được ổ")
	s.ps[0].pos = s.arena.kegs[0]
	s._grab(s.ps[0])
	s.ps[0].pos = s.arena.nests[0] + Vector2(0, 34)
	run(s, 0.1)
	var put: Array = s.haz.props.filter(func(o: Hazard.Prop) -> bool: return o.once)
	ok(not s.ps[0].carry and put.size() == 1, "Vác thùng tới ổ thì tự đặt xuống")
	s.ps[0].pos = s.arena.entry.get_center()
	s.haz._hit(s, put[0], 999, 0)
	run(s, 1)
	ok(s.job.nest[0] > 0.5 and heard("nestcry") >= 1, "Bắn nổ thì ổ bốc cháy, đàn kéo tới")
	s.haz.fires.clear()
	var was: float = s.job.nest[0]
	run(s, Tuning.NEST_COOL - 0.5)
	ok(s.job.nest[0] == was, "Lửa tắt thì vỏ còn nóng một lúc")
	run(s, 2)
	ok(s.job.nest[0] < was, "Để nguội thì vỏ liền lại")
	for i in 3:
		s.haz.flame(s, s.arena.nests[i], 0, 44, 20)
	run(s, Tuning.NEST_NEED[1] + 0.5)
	ok(s.job.burnt() == 3 and heard("nestdead") == 3, "Cháy đủ lâu thì ổ rụi")
	s.haz.fires.clear()
	run(s, Tuning.REV_WAIT[1] + 1)
	ok(s.job.risen and s.elites.size() == 1, "Hết ba ổ thì Kẻ Tái Sinh trồi lên")
	s.ps[1].pos = s.arena.supply
	s.ps[1].carry = true
	s._grab(s.ps[1])
	ok(not s.ps[1].carry and s.haz.props.any(func(o: Hazard.Prop) -> bool: return o.once), "Ném thùng dầu xuống đất thì nó nằm đó chờ bắn")
	Dev.a.erase("god")

func _room4() -> void:
	Dev.a["god"] = "1"
	var s := room(4, 9)
	var at := s.arena.spots_of(Arena.PYLON)
	s.job.tasks = [Marsh.WIRES, Marsh.HAND, Marsh.STAND]
	var a: Vector2 = at[s.job.live[0]]
	var b: Vector2 = at[s.job.live[1]]
	var c: Vector2 = at[s.job.live[2]]
	for p in s.ps:
		p.pos = a + Vector2(0, 16)
	ok(s.haz.toxic(s, s.ps[1]) > 0.0, "Trong khói dày thì ngấm độc")
	s.ps[0].carry = true
	ok(s.haz.toxic(s, s.ps[1]) == 0.0, "Đứng gần người cầm đèn thì không")
	s.job.wire_open(s, s.ps[1])
	s.job.wire(s, s.ps[1], true)
	ok(s.job.lights() == 1, "Nối dây xong thì trụ chạy")
	s.ps[0].carry = false
	ok(s.haz.toxic(s, s.ps[1]) == 0.0, "Quanh trụ đang chạy thì sạch khói")
	s.ps[1].flags = Sim.F_USE
	s.ps[1].pos = b + Vector2(0, 16)
	run(s, 2)
	ok(s.job.work[1] < 0.01, "Bốn người: một người quay thì không đủ sức")
	s.ps[2].flags = Sim.F_USE
	s.ps[2].pos = b + Vector2(16, 0)
	run(s, Tuning.HAND_NEED[3] + 0.3)
	ok(s.job.lights() == 2, "Hai người cùng quay thì trụ chạy")
	for p in s.ps:
		p.flags = 0
	s.ps[3].pos = c + Vector2(0, 30)
	run(s, Tuning.STAND_TIME[3] + 0.3)
	ok(s.job.lights() == 3 and heard("clearair") == 1, "Đứng giữ đủ lâu thì trụ cuối chạy, khói tan")
	ok(s.job.toxic(s, s.ps[0]) == 0.0, "Hết khói thì đâu cũng sạch")
	run(s, 5.5)
	ok(s.elites.size() == 1 and s.elites[0].weak, "Kẻ Tái Sinh yếu xuất hiện")
	s = room(1, 9)
	s.ps[0].carry = true
	s.shoot(0, s.ps[0].pos, 0.0, Items.RIFLE)
	ok(s.bs.size() == 1, "Một mình thì vừa mang đèn vừa bắn được")
	s = room(2, 9)
	s.ps[0].carry = true
	s.shoot(0, s.ps[0].pos, 0.0, Items.RIFLE)
	ok(s.bs.is_empty(), "Có đồng đội thì người mang đèn không bắn được")
	Dev.a.erase("god")

func _gear() -> void:
	make(2)
	var s := Sim.new()
	s.setup(Net.roster, {"next": 6})
	Net.legacy.open_all = true
	var p := s.ps[0]
	ok(s.phase == Sim.REST and Items.reg == 1 and p.bag[Items.OIL] == Tuning.START_MATS2[2] and p.bag[Items.CHEM] == 0, "Khu vực 2 có nguyên liệu riêng lúc bắt đầu")
	p.pc = 999
	for m: int in Items.mats():
		p.bag[m] = 40
	p.pack = 3
	Gear.craft(s, p, 12)
	ok(p.guns == [Items.RIFLE, Items.FLAME] and p.bag[Items.FUEL] == Tuning.G_BOX[4], "Chế được súng phun lửa, vào tay kèm nhiên liệu")
	Gear.craft(s, p, 13)
	ok(p.bag[Items.FUEL] > Tuning.G_BOX[4], "Chế được nhiên liệu")
	Gear.craft(s, p, 14)
	ok(p.nades == 1, "Chế được lựu đạn lửa")
	Gear.craft(s, p, 15)
	ok(p.suit, "Chế được áo chống độc")
	var pc := p.pc
	Gear.craft(s, p, 15)
	ok(p.pc == pc, "Áo chống độc chỉ một chiếc")
	Gear.craft(s, p, 1)
	ok(p.bag[Items.GUN + 1] == 1, "Ba khẩu cũ vẫn chế được")
	for i in 60:
		ok_quiet(Items.mat_of(Gear.pick()) in Items.mats(), "Rơi đúng nguyên liệu của khu vực 2")
	ok(true, "Rơi đúng nguyên liệu của khu vực 2")
	Net.legacy.open_all = false
	var d: Dictionary = s.snapshot_for(7)
	ok(d.players[0].suit and d.players[0].guns[1] == Items.FLAME, "Sang phòng sau vẫn giữ áo và súng")
	Net.saving = true
	SaveGame.write(true, d)
	var r := SaveGame.read(true)
	ok(r.next == 7 and r.players[0].suit and r.players[0].guns[1] == Items.FLAME and r.players[0].bag[Items.OIL] == d.players[0].bag[Items.OIL], "Ghi rồi đọc lại đủ đồ mới")
	SaveGame.erase(true)
	Net.saving = false

func ok_quiet(c: bool, what: String) -> void:
	if not c:
		ok(false, what)

func _flow_of_regions() -> void:
	make(2)
	Net.start_region(1)
	var s := Net.sim
	ok(s.round_no == 5 and s.phase == Sim.REST and s.arena.floor_no == Arena.REST2 and s.reg == 1, "Chọn khu vực 2: vào phòng nghỉ của khu vực 2")
	s = Sim.new()
	s.setup(Net.roster, {"next": 9, "fresh": true})
	ok(s.round_no == 8 and s.drops.values().any(func(d: Array) -> bool: return d[0] == 2), "Phòng nghỉ sau phòng 3 có Phoenix Core")
	s = Sim.new()
	s.setup(Net.roster, {"next": 10}, true)
	run(s, 0.2)
	ok(s.phase == Sim.WIN and s.boss == null, "Phòng 5: hết cảnh Boss xuất hiện thì dừng")
	ok(Tuning.spot(6) == "Phòng 1" and Tuning.spot(3) == "Tầng 3" and Tuning.local(10) == 5, "Đánh số phòng đúng")
	ok(Tale.for_rest(5, 0, [], false, 1) == ["2P0"] and Tale.for_rest(6, 0, [], false, 1) == ["2P1"] and Tale.opening(8, true) == "2V3" and Tale.opening(10, true) == "2BS" and Tale.opening(10, false) == "2C5", "Cảnh truyện đúng phòng")
	ok(Tale.lines("2P1", 0).size() == 10 and Tale.lines("2P1", 1).size() == 13 and Tale.lines("2P1", 1 | Tale.OLD).size() == 14, "Tài liệu 5 chỉ hiện khi đã nhặt")
	ok(Tale.lines("2C5", 0).size() == 5 and Tale.lines("2C2", 0).size() == 1, "Lần sau chỉ chiếu bản ngắn")
	make(1)
	s = Sim.new()
	s.setup(Net.roster, {"next": 2}, true)
	ok(Items.reg == 0 and s.haz == null and s.job is Mission and not s.job is Marsh, "Quay về khu vực 1 thì luật cũ")
