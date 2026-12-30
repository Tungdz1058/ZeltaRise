extends "res://tests/rules.gd"
## Bản 0.9: súng, túi đồ, trọng lượng, chế tạo, bẫy, kho chung, lưu game.

func bag(s: Sim, i: int) -> Array:
	return s.ps[i].bag

func rest_room(k: int) -> Sim:
	var s := make(k)
	s.phase = Sim.REST
	for p in s.ps:
		p.pc = 1000.0
		for m in 3:
			p.bag[m] = 60
	return s

func total(s: Sim, i: int) -> int:
	var n: int = s.bank.store[i]
	for p in s.ps:
		n += p.bag[i]
	return n

func zed(s: Sim, at: Vector2, kind := 0, hp := 0) -> Sim.Z:
	s.spawn(at, kind)
	var z: Sim.Z = s.zs[-1]
	z.pos = at
	z.state = Sim.WALK
	z.speed = 0.0
	z.hp = hp if hp > 0 else z.hp
	return z

func _ready() -> void:
	Net.legacy.prints.fill(1)
	_cells()
	_guns()
	_swap_guns()
	_ammo()
	_craft()
	_moves()
	_loot()
	_traps()
	_saves()
	_fuzz()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func _cells() -> void:
	var b := Items.empty()
	b[Items.SCRAP] = 11
	b[Items.GUN] = 1
	b[Items.AMMO] = 76
	ok(Items.cells(b) == 2 + 3 + 2, "Số ô: chồng 10 sắt vụn, súng 3 ô, chồng 75 viên")
	ok(Items.room(b, Items.SCRAP, 99, 8) == 19, "Chỗ trống tính cả chồng đang dở")
	ok(Items.room(b, Items.GUN + 1, 1, 9) == 0 and Items.room(b, Items.GUN + 1, 1, 10) == 1, "Súng cần đủ 3 ô")
	ok(Items.burden(29.9, 60.0) == 0 and Items.burden(30.0, 60.0) == 1 and Items.burden(48.0, 60.0) == 2 and Items.burden(60.0, 60.0) == 2 and Items.burden(60.1, 60.0) == 3, "Bốn bậc tải của Fort")
	ok(Items.burden(35.0, Tuning.CARRY_KG[3]) > Items.burden(35.0, Tuning.CARRY_KG[1]) and Items.burden(35.0, Tuning.CARRY_KG[1]) > Items.burden(27.0, Tuning.CARRY_KG[0]), "Renna mang được ít nhất")
	var s := make(4)
	for p in s.ps:
		ok(Items.burden(Items.weight(p.bag, p.guns, false, 0), Tuning.CARRY_KG[p.chr]) == 0, "%s vào trận không bị nặng" % Tuning.CHARS[p.chr])

func _guns() -> void:
	for g in 4:
		var s := make(1)
		s.gen_on = false
		var p := s.ps[0]
		p.pos = Vector2(500, 305)
		p.guns = [g, -1]
		var a := zed(s, p.pos + Vector2(60, 0), 0, 5000)
		var b := zed(s, p.pos + Vector2(85, 0), 0, 5000)
		s.step(0.001)      # đạn súng ngắm bay 66 px mỗi nhịp, nên lưới tìm zombie phải có sẵn
		s.shoot(0, p.pos, 0.0, g)
		ok(s.bs.size() == Tuning.G_PELLETS[g], "%s: %d viên mỗi phát" % [Tuning.GUNS[g], Tuning.G_PELLETS[g]])
		for i in 40:
			for z: Sim.Z in s.zs:
				z.knock = Vector2.ZERO
			s.step(1.0 / 60.0)
		if g == Items.SNIPER:
			ok(a.hp == 4875 and b.hp == 5000 - int(125 * 0.65), "Súng ngắm xuyên qua, con sau ăn ít hơn [%d, %d]" % [a.hp, b.hp])
		elif g == Items.SHOTGUN:
			ok(5000 - a.hp >= 60, "Shotgun: nhiều viên trúng ở gần (%d)" % (5000 - a.hp))
		else:
			ok(5000 - a.hp == Tuning.G_DMG[g] and b.hp == 5000, "%s: dừng ở con đầu tiên" % Tuning.GUNS[g])
	var s := make(2)
	var far_z := zed(s, s.ps[0].pos + Vector2(300, 0), 0, 5000)
	s.ps[0].guns = [Items.SHOTGUN, -1]
	s.shoot(0, s.ps[0].pos, 0.0, Items.SHOTGUN)
	run(s, 0.6)
	ok(far_z.hp == 5000, "Shotgun không tới được 300 px")
	s = make(2)
	var k := zed(s, s.ps[1].pos + Vector2(0, 0), 4, 5000)
	s.ps[0].pos = s.ps[1].pos - Vector2(50, 0)
	k.prey = s.ps[1]
	s.ps[1].pin = k
	s.ps[0].guns = [Items.SHOTGUN, -1]
	s.shoot(0, s.ps[0].pos, 0.0, Items.SHOTGUN)
	run(s, 0.3)
	ok(s.ps[1].pin == null and k.hp > 4000, "Shotgun hất Kẻ vồ khỏi người bị đè")
	s = make(1)
	s.ps[0].guns = [Items.RIFLE, -1]
	s.shoot(0, s.ps[0].pos, 0.0, Items.SNIPER)
	ok(s.bs[0].gun == Items.RIFLE, "Không có súng ngắm thì không bắn được đạn súng ngắm")
	for i in 60:
		s.shoot(0, s.ps[0].pos, 0.0, 0)
	ok(s.bs.size() < 12, "Gửi dồn 60 phát thì host chặn bớt (%d)" % s.bs.size())

func _swap_guns() -> void:
	var s := rest_room(2)
	var p := s.ps[0]
	s.act(0, ["craft", 1])
	ok(p.guns == [0, 1] and p.mags[1] == Tuning.G_MAG[1] and p.bag[Items.AMMO + 1] == Tuning.G_BOX[1] and p.gv == 1, "Súng mới vào tay trống, đầy băng, kèm một hộp đạn")
	s.act(0, ["craft", 1])
	ok(p.pc == 1000.0 - Tuning.RECIPES[1][0], "Đã có thì không chế thêm, không mất tiền")
	s.act(0, ["craft", 3])
	ok(p.bag[Items.GUN + 3] == 1, "Hai tay đã đầy thì súng vào túi")
	for m in 3:  # chừa chỗ cho súng
		p.bag[m] = 0
	p.mags = [7, 3]
	var rifle: int = p.bag[Items.AMMO] + 7
	s.act(0, ["item", Items.HOLD_A, Items.GUN + 3])
	ok(p.guns == [3, 1] and p.bag[Items.GUN] == 1 and p.bag[Items.GUN + 3] == 0, "Đổi súng: khẩu cũ vào túi")
	ok(p.bag[Items.AMMO] == mini(300, rifle) and p.mags[0] == 5 and p.mags[1] == 3, "Đạn trong băng cũ về túi, khẩu mới nạp luôn ở phòng nghỉ")
	var old := Sim.pack_state(p.pos, 0.0, 0, p.epoch, [30, 6], 0, p.gv - 1)
	s.player_state(0, old)
	ok(p.mags == [5, 3], "Gói cũ gửi trước lúc đổi súng không ghi đè số đạn")
	s.player_state(0, Sim.pack_state(p.pos, 0.0, 0, p.epoch, [2, 1], 1, p.gv))
	ok(p.mags == [2, 1] and p.gi == 1 and p.mag == 1, "Gói mới thì nhận số đạn và khẩu đang cầm")
	s.act(0, ["item", Items.UNHOLD, 1])
	ok(p.guns == [3, -1] and p.gi == 0 and p.bag[Items.GUN + 1] == 1, "Cất súng vào túi")
	s.act(0, ["item", Items.UNHOLD, 0])
	ok(p.guns == [3, -1], "Không cất được khẩu cuối cùng")
	s.phase = Sim.PLAY
	s.act(0, ["item", Items.HOLD_B, Items.GUN])
	ok(p.guns == [3, 0] and p.mags[1] == 0, "Đổi súng trong trận thì phải tự nạp đạn")

func _ammo() -> void:
	var s := make(1)
	var p := s.ps[0]
	p.mags[0] = 4
	s.act(0, ["load", 0, 26])
	ok(p.bag[Items.AMMO] == 274 and p.loads == 1, "Nạp đạn: trừ đúng số viên trong túi")
	s.act(0, ["load", 0, 9999])
	ok(p.bag[Items.AMMO] == 244, "Số viên vô lý bị giới hạn")
	p.guns = [0, 2]
	p.bag[Items.AMMO] = 0
	p.bag[Items.AMMO + 2] = 0
	Gear.ammo_box(p)
	ok(p.bag[Items.AMMO] == 90 and p.bag[Items.AMMO + 2] == 72, "Hộp đạn: đủ cho khẩu đang cầm, 60% cho khẩu kia")
	Gear.refill(p)
	ok(p.bag[Items.AMMO] == 180 and p.bag[Items.AMMO + 2] == 240, "Qua tầng: bù tới 60% dự trữ")
	p.bag[Items.AMMO] = 200
	Gear.refill(p)
	ok(p.bag[Items.AMMO] == 200, "Đang có nhiều hơn thì giữ nguyên")
	p.mags = [0, 40]
	p.bag[Items.AMMO] = 0
	ok(not Gear.low(p), "Còn một khẩu đầy đạn thì chưa tiếp tế")
	p.mags = [0, 0]
	p.bag[Items.AMMO + 2] = 0
	ok(Gear.low(p), "Cả hai khẩu cạn thì tiếp tế")

func _craft() -> void:
	var s := rest_room(2)
	var p := s.ps[0]
	var k := s.ps[1]
	s.phase = Sim.PLAY
	s.act(0, ["craft", 8])
	ok(p.bag[Items.SPIKE] == 0 and p.pc == 1000.0, "Trong trận không chế tạo được")
	s.phase = Sim.REST
	s.act(0, ["craft", 8])
	s.act(1, ["craft", 8])
	ok(p.bag[Items.SPIKE] == 1 and p.pc == 985.0 and p.bag[0] == 54, "Bẫy gai: trừ PC và sắt vụn")
	ok(k.pc == 988.0 and k.bag[0] == 55, "Kenza tốn ít hơn 20%")
	for i in 5:
		s.act(0, ["craft", 9])
	ok(p.bag[Items.MINE] == 3 and p.pc == 925.0, "Mang tối đa 3 mìn, bấm thừa không mất tiền")
	p.pc = 5.0
	s.act(0, ["craft", 9])
	s.act(0, ["craft", 11])
	ok(p.pack == 0 and p.pc == 5.0, "Không đủ PC thì không được")
	p.pc = 1000.0
	p.bag[0] = 100
	p.bag[2] = 40
	for i in 5:
		s.act(0, ["craft", 11])
	ok(p.pack == 3 and Gear.cap(p) == 40 and p.pc == 1000.0 - 190.0, "Balo lên cấp 3 là hết")
	s.act(0, ["craft", 10])
	ok(p.heavy and p.vest == 100, "Giáp nặng: 100 điểm")
	var pc := p.pc
	s.act(0, ["craft", 10])
	ok(p.pc == pc, "Giáp còn đầy thì không chế lại")
	p.vest = 30
	s.act(0, ["buy", Bank.ARMOR])
	ok(p.vest == 80 and p.heavy, "Mua áo giáp khi mặc giáp nặng: vá thêm 50")
	for r in [-1, 12, 99]:
		s.act(0, ["craft", r])
	var full := rest_room(1)
	full.ps[0].bag[Items.SCRAP] = 200
	full.ps[0].bag[Items.CHEM] = 100
	full.act(0, ["craft", 8])
	ok(full.ps[0].bag[Items.SPIKE] == 0 and full.ps[0].bag[0] == 200 and full.ps[0].pc == 1000.0, "Túi đầy: không mất nguyên liệu và tiền")

func _moves() -> void:
	var s := rest_room(2)
	var p := s.ps[0]
	var q := s.ps[1]
	s.act(0, ["item", Items.STORE, Items.SCRAP])
	ok(s.bank.store[0] == 10 and p.bag[0] == 50, "Cất một chồng vào kho")
	s.act(1, ["item", Items.TAKE, Items.SCRAP])
	ok(s.bank.store[0] == 0 and q.bag[0] == 70, "Đồng đội lấy từ kho")
	p.bag[Items.CHEM] = 200
	for i in 40:
		s.act(1, ["item", Items.STORE, i % 3])
		s.act(0, ["item", Items.STORE, Items.CHEM])
	ok(Items.cells(s.bank.store) == 20 and total(s, 0) + total(s, 1) + total(s, 2) == 500, "Kho đầy thì dừng ở 20 ô, không mất món nào")
	s.bank.upg[Bank.CHEST] = 1
	ok(Gear.store_cap(s) == 30, "Nâng cấp kho: 30 ô")
	s.act(0, ["item", Items.GIVE + 1, Items.MEDKIT])
	ok(p.medkits == 0 and q.medkits == 2, "Đưa Medkit cho đồng đội")
	p.bag = Items.empty()
	p.bag[0] = 90
	q.bag[0] = 0
	s.act(0, ["item", Items.GIVE + 0, Items.SCRAP])
	s.act(0, ["item", Items.GIVE + 3, Items.SCRAP])
	ok(p.bag[0] == 90, "Không đưa cho chính mình hoặc chỗ trống")
	s.phase = Sim.PLAY
	q.pos = p.pos + Vector2(300, 0)
	s.act(0, ["item", Items.GIVE + 1, Items.SCRAP])
	s.act(0, ["item", Items.STORE, Items.SCRAP])
	s.act(0, ["item", Items.SELL, Items.SCRAP])
	ok(p.bag[0] == 90, "Trong trận: đứng xa không đưa được, không dùng được kho, không bán được")
	q.pos = p.pos + Vector2(30, 0)
	s.act(0, ["item", Items.GIVE + 1, Items.SCRAP])
	ok(q.bag[0] == 10, "Đứng gần thì đưa được")
	s.act(0, ["item", Items.TOSS, Items.SCRAP])
	ok(p.bag[0] == 70, "Vứt một chồng")
	s.phase = Sim.REST
	p.bag[Items.GUN + 1] = 1
	q.bag[Items.GUN + 1] = 1
	var before := [p.bag[0], q.bag[0]]
	s.act(0, ["item", Items.BREAK, Items.GUN + 1])
	s.act(1, ["item", Items.BREAK, Items.GUN + 1])
	ok(p.bag[0] - before[0] == 7 and q.bag[0] - before[1] == 10, "Rã Shotgun: 7 sắt vụn, Kenza được 10")
	p.bag[Items.MINE] = 1
	var pc := p.pc
	s.act(0, ["item", Items.SELL, Items.MINE])
	ok(p.pc == pc + 8.0 and p.bag[Items.MINE] == 0, "Bán mìn được 40% giá")
	# không có vòng kiếm lời: bán thành phẩm, hoặc rã rồi bán, đều ít hơn số đã bỏ ra, kể cả Kenza
	for chr in 4:
		for i: int in [9, 10, 11, 12, 13, 14]:
			var c := Items.cost(Items.recipe_of(i), chr, 0)
			var m := Items.scraps(i, chr)
			ok(Items.price(i) < c[0] and m[0] + m[1] + m[2] < c[0] + c[1] + c[2] + c[3], "%s chế %s rồi bán hoặc rã: lỗ" % [Tuning.CHARS[chr], Tuning.ITEMS[i]])
		ok(Items.price(Items.MEDKIT) < Bank.cost(chr, 0) and Items.price(Items.NADE) < Bank.cost(chr, 2), "%s mua rồi bán lại: lỗ" % Tuning.CHARS[chr])

func _loot() -> void:
	var s := make(1)
	s.loot_left = 3
	for i in 300:
		var z := zed(s, Vector2(700, 305))
		s.harm(z, 999, 0, 0.0, z.pos)
	ok(s.drops.values().filter(func(d: Array) -> bool: return d[0] in [7, 8, 9]).size() == 3 and s.loot_left == 0, "Nguyên liệu từ zombie có giới hạn mỗi tầng")
	s.drops.clear()
	var p := s.ps[0]
	var had: int = p.bag[Items.CHEM]
	s.drop(9, p.pos)
	run(s, 0.3)
	ok(p.bag[Items.CHEM] == had + 3 and s.drops.is_empty(), "Đi ngang thì nhặt nguyên liệu")
	p.bag[0] = 999
	s.drop(8, p.pos)
	run(s, 0.3)
	ok(s.drops.size() == 1, "Túi đầy thì để lại trên sàn")
	s.drops.clear()
	p.bag[0] = 0
	s._place(Sim.D_CRATE, p.pos + Vector2(10, 0))
	run(s, 0.3)
	ok(s.drops.size() == 1, "Thùng đồ không tự mở")
	s.act(0, ["open"])
	ok(s.drops.size() == Tuning.CRATE_PILES + 1 and not s.drops.values().any(func(d: Array) -> bool: return d[0] == Sim.D_CRATE), "Bấm phím: thùng mở ra nguyên liệu và đạn")
	s.act(0, ["open"])
	ok(s.drops.size() <= Tuning.CRATE_PILES + 1, "Không mở được hai lần")
	for fl in [1, 2, 3, 4]:
		for t in 6:
			var o := Sim.new()
			Net.roster = [{"name": "A", "char": 0, "peer": 1}, {}, {}, {}]
			o.setup(Net.roster, {"next": fl}, true)
			var at: Array = o.drops.values().filter(func(d: Array) -> bool: return d[0] in [Sim.D_CRATE, Sim.D_SAFE, Sim.D_DOC]).map(func(d: Array) -> Vector2: return d[1])
			var dist := o.arena.flow([o.arena.starts[0]])
			if at.size() != 5 or at.any(func(v: Vector2) -> bool: return o.arena.is_solid(v.x, v.y) or dist[o.arena.cell(v)] > 9000):
				ok(false, "Tầng %d: thùng đồ đặt sai chỗ %s" % [fl, at])
			elif t == 0:
				ok(true, "Tầng %d: 2 thùng đồ ở chỗ tới được" % fl)

func _traps() -> void:
	var s := make(1)
	s.gen_on = false
	var p := s.ps[0]
	p.pos = Vector2(300, 100)
	while s.arena.is_solid(p.pos.x, p.pos.y):
		p.pos.x += 16
	p.bag[Items.SPIKE] = 2
	p.bag[Items.MINE] = 3
	var at := Vector2(700, 305)
	s.act(0, ["trap", Items.SPIKE, at])
	ok(s.gs.is_empty() and p.bag[Items.SPIKE] == 2, "Không đặt bẫy từ xa")
	p.pos = at
	s.act(0, ["trap", Items.SPIKE, at])
	ok(s.gs.size() == 1 and p.bag[Items.SPIKE] == 1, "Đặt bẫy gai, túi bớt một")
	var z := zed(s, at + Vector2(6, 0), 0, 5000)
	p.pos = at + Vector2(0, 120)
	run(s, 2.6)
	ok(5000 - z.hp >= 60 and 5000 - z.hp <= 120 and z.prick > 0.0, "Bẫy gai đâm đều và làm chậm (%d)" % (5000 - z.hp))
	run(s, 9.0)
	ok(s.gs.is_empty() and 5000 - z.hp == Tuning.SPIKE_HITS * Tuning.SPIKE_DMG, "Đâm đủ %d lượt thì hỏng" % Tuning.SPIKE_HITS)
	s.zs.clear()
	p.pos = at
	for i in 5:
		s.act(0, ["trap", Items.MINE, at + Vector2(i * 4, 0)])
	ok(s.gs.size() == 3 and p.bag[Items.MINE] == 0, "Tối đa 3 bẫy cùng lúc")
	p.pos = at + Vector2(0, 120)
	run(s, 1.2)
	var a := zed(s, at + Vector2(3, 0), 0, 60)
	run(s, 0.2)
	ok(a.hp <= 0 and p.kills == 1, "Mìn nổ hạ zombie, tính cho người đặt")
	s = make(2)
	s.ps[1].bag[Items.SPIKE] = 3
	s.act(1, ["trap", Items.SPIKE, s.ps[1].pos])
	Skills.use(s, 1, s.ps[1].pos, 0.0)
	Skills.use(s, 1, s.ps[1].pos, 0.0)
	ok(s.gs.size() == 3, "Bẫy chế tạo không chiếm chỗ thiết bị của Kenza")

func _saves() -> void:
	Net.saving = true
	var s := rest_room(2)
	var p := s.ps[0]
	s.act(0, ["craft", 2])
	s.act(0, ["craft", 11])
	s.act(0, ["craft", 10])
	s.act(0, ["item", Items.STORE, Items.CHEM])
	s._checkpoint(3)
	SaveGame.write(true, s.check)
	var d := SaveGame.read(true)
	var r := Sim.new()
	r.setup(Net.roster, d)
	var q := r.ps[0]
	ok(q.guns == [0, 2] and q.mags == p.mags and q.bag == p.bag and q.pack == 1 and q.heavy and q.vest == 100, "Lưu và mở lại: súng, đạn, túi, balo, giáp nặng")
	ok(r.bank.store == s.bank.store and r.bank.store[2] == 10, "Kho chung được lưu")
	ok(q.guns.all(func(x: Variant) -> bool: return x is int) and q.bag.all(func(x: Variant) -> bool: return x is int), "Số đọc từ file là số nguyên")
	var w := FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
	w.store_string("{\"v\":4,\"next\":3,\"tf\":50,\"upg\":[1,2,0],\"players\":[{\"id\":\"x\",\"hp\":90,\"medkits\":2,\"nades\":1,\"mag\":12,\"reserve\":77,\"pc\":40,\"vest\":20}]}")
	w.close()
	d = SaveGame.read(true)
	var o: Dictionary = d.players[0]
	ok(o.guns == [0, -1] and o.mags == [12, 0] and o.bag[3] == 77 and o.bag[7] == 2 and o.bag[8] == 1 and d.upg == [1, 2, 0, 0], "File lưu bản 0.8 mở được, giữ nguyên đồ")
	for junk: String in ["\"guns\":[9,9]", "\"guns\":[-1,-1]", "\"guns\":\"x\"", "\"guns\":[1,1],\"mags\":[999,-5]", "\"bag\":[1,2]", "\"bag\":[1e9,-5,\"a\",0,0,0,0,0,0,0,0,0,0,0,0],\"mags\":[1,1],\"guns\":[-1,2]"]:
		w = FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
		w.store_string("{\"v\":5,\"next\":3,\"store\":[5],\"players\":[{\"id\":\"slot0\",%s}]}" % junk)
		w.close()
		d = SaveGame.read(true)
		r = Sim.new()
		r.setup(Net.roster, d)
		if r.ps[0].guns[r.ps[0].gi] < 0 or r.ps[0].bag.size() != Items.COUNT or r.ps[0].bag.min() < 0:
			ok(false, "File hỏng: " + junk)
	SaveGame.erase(true)
	Net.saving = false
	Net.tales = false
	s = rest_room(1)
	s.act(0, ["craft", 1])
	s._checkpoint(2)
	var kept := s.check.duplicate(true)
	s.ps[0].bag[0] = 5
	s.ps[0].guns[0] = 3
	r = Sim.new()
	r.setup(Net.roster, s.check)
	ok(r.ps[0].bag == kept.players[0].bag and r.ps[0].guns == [0, 1], "Chơi lại tầng: đồ trở về lúc vào phòng nghỉ")
	var st := s.full_state(0)
	ok(st.bags[0].guns == s.ps[0].guns and st.has("gi") and not st.has("mag"), "Người vào lại nhận đủ túi và súng")

## Bấm loạn 20 000 thao tác: không món nào âm, vượt ô, vượt mức, và nguyên liệu không tự sinh ra khi chỉ chuyển qua lại.
func _fuzz() -> void:
	var s := rest_room(4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var start: int = total(s, 0) + total(s, 1) + total(s, 2)
	var wrong := ""
	for i in 20000:
		var slot := rng.randi() % 4
		s.phase = Sim.REST if rng.randf() < 0.8 else Sim.PLAY
		var ops := [Items.STORE, Items.TAKE, Items.HOLD_A, Items.HOLD_B, Items.UNHOLD, Items.GIVE + rng.randi() % 5, 7, 8, 99, -3]
		s.act(slot, ["item", ops[rng.randi() % ops.size()], rng.randi_range(-1, 15)])
		if total(s, 0) + total(s, 1) + total(s, 2) != start:
			wrong = "nguyên liệu lệch"
	for i in 20000:
		var slot := rng.randi() % 4
		var p := s.ps[slot]
		s.phase = Sim.REST
		p.pc = 500.0
		match rng.randi() % 4:
			0: s.act(slot, ["craft", rng.randi_range(0, 11)])
			1: s.act(slot, ["buy", rng.randi_range(0, 2)])
			_: s.act(slot, ["item", rng.randi_range(0, 14), rng.randi_range(0, 14)])
		Gear.give(p, rng.randi() % 3, rng.randi() % 9)
		if p.guns[p.gi] < 0 or p.guns[0] == p.guns[1] or p.bag.min() < 0 or s.bank.store.min() < 0:
			wrong = "súng hoặc số lượng sai"
		if Items.cells(s.bank.store) > Gear.store_cap(s):
			wrong = "kho quá ô"
		for k in range(3, 15):
			if p.bag[k] > Items.limit(k):
				wrong = "%s vượt mức" % Tuning.ITEMS[k]
	for p in s.ps:
		if Items.cells(p.bag) > maxi(Gear.cap(p), 31):
			wrong = "túi quá ô"
	ok(wrong == "", "40 000 thao tác loạn: không nhân đôi, không âm, không quá ô %s" % wrong)
