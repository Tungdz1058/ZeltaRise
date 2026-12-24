extends "res://tests/defend.gd"
## Kiểm tra Boss, tiền, xưởng, lựu đạn. Chạy: godot --headless --path . res://tests/boss.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_boss()
	_roam()
	_attacks()
	_money()
	_shop()
	_nade()
	_ammo()
	_solo()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func fight(k := 4) -> Sim:
	var s := at_round(k, Tuning.ROUNDS)
	s.boss.state = Brute.WALK
	s.boss.t = 0.0
	s.boss._charge_cd = 999.0
	s.boss._rock_cd = 999.0
	s.boss._slam_cd = 999.0
	return s

func _boss() -> void:
	var s := fight()
	var b := s.boss
	ok(b != null and s.to_spawn == 0, "Round cuối là Boss")
	var y := b.pos.distance_to(s.ps[0].pos)
	run(s, 3)
	ok(b.pos.distance_to(s.ps[0].pos) < y - 60, "Boss đi về phía người chơi")
	b.hit(s, 100)
	ok(b.hp == b.hp_max and b.armor < b.armor_max, "Còn giáp thì không mất HP")
	ev.clear()
	b.hit(s, 99999)
	ok(b.armor == 0.0 and b.open > 0.0 and b.hp == b.hp_max and heard("bopen") == 1, "Vỡ giáp thì lộ lõi, sát thương dư không ăn vào HP")
	b.hit(s, 500)
	ok(b.hp == b.hp_max - 500, "Lộ lõi thì mất HP")
	run(s, Tuning.BOSS_OPEN + 0.1)
	ok(b.armor == b.armor_max and s.zs.size() > 0, "Hết giờ: giáp mọc lại và gọi thêm zombie")
	b.armor = 0.0
	b.open = 5.0
	b.hit(s, b.hp_max * 0.4)
	ok(b.stage == 2, "HP xuống dưới 2/3: giai đoạn 2")
	b.hit(s, b.hp_max * 0.3)
	ok(b.stage == 3, "HP xuống dưới 1/3: giai đoạn 3")
	b.hit(s, 99999)
	ok(s.phase == Sim.WIN and s.boss == null and s.zs.is_empty(), "Boss chết: đội thắng, zombie gục theo")
	s = fight()
	s.ps[0].pos = Vector2(512, 240)
	s.boss.pos = Vector2(512, 150)
	s.shoot(0, s.ps[0].pos, -PI / 2)
	run(s, 0.4)
	ok(s.boss.armor < s.boss.armor_max, "Đạn bắn trúng Boss")
	var r := fight(1)
	ok(r.boss.hp_max < s.boss.hp_max * 0.4, "Chơi một mình thì Boss ít HP hơn")

## Boss phải tới được người chơi từ mọi chỗ, không kẹt ở tường, container hay máy phát điện.
func _roam() -> void:
	var s := fight()
	var free: Array[Vector2] = []
	for i in Arena.W * Arena.H:
		if s.arena.solid[i] == 0 and s.arena.gen_dist(s.arena.cell_pos(i)) > 1.8:
			free.append(s.arena.cell_pos(i))
	seed(5)
	var stuck := 0
	for k in 160:
		far(s, 1)
		for p in s.ps:
			p.on = p.slot == 1
			p.hp = 9999
			p.state = Sim.NORMAL
		s.phase = Sim.PLAY
		var b := s.boss
		b.pos = free.pick_random()
		s.ps[1].pos = free.pick_random()
		b._flow = PackedInt32Array()
		b.state = Brute.WALK
		for i in 60 * 40:
			b.step(s, 1.0 / 60.0)
			b._slam_cd = 999.0
			b._charge_cd = 999.0
			if b.pos.distance_to(s.ps[1].pos) < Tuning.BOSS_SLAM_AT:
				break
		if b.pos.distance_to(s.ps[1].pos) >= Tuning.BOSS_SLAM_AT:
			stuck += 1
			print("   kẹt ở ", b.pos, " khi tìm ", s.ps[1].pos)
	ok(stuck == 0, "Boss tới được người chơi từ 160 vị trí ngẫu nhiên")

func _attacks() -> void:
	var s := fight()
	far(s, 1)
	var b := s.boss
	var p := s.ps[1]
	b.pos = Vector2(620, 300)
	p.pos = b.pos + Vector2(30, 0)
	b._slam_cd = 0.0
	run(s, 0.1)
	ok(b.state == Brute.SLAM and p.hp == p.max_hp, "Đập đất có báo trước")
	run(s, 0.9)
	ok(p.hp == p.max_hp - Tuning.BOSS_SLAM_DMG, "Đứng trong vòng thì trúng đòn đập")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.pos = Vector2(420, 250)
	p.pos = Vector2(620, 250)
	b._charge_cd = 0.0
	run(s, 0.2)
	ok(b.state == Brute.AIM, "Ở xa thì chuẩn bị lao")
	p.pos = Vector2(620, 330)
	run(s, 2.2)
	ok(p.hp == p.max_hp and b.pos.x > 560, "Tránh khỏi đường lao thì không trúng")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.pos = Vector2(420, 250)
	p.pos = Vector2(600, 250)
	b._charge_cd = 0.0
	run(s, 0.1)
	Skills._shield(s, s.ps[0], p.pos, PI)
	run(s, 1.8)
	ok(b.state == Brute.DAZED and p.hp == p.max_hp and s.gs.is_empty(), "Khiên của Fort chặn cú lao, vỡ và làm Boss choáng")
	ok(b.armor <= b.armor_max * 0.51, "Lao vào khiên làm Boss mất nửa giáp")
	s = fight()
	far(s, 1)
	b = s.boss
	b.pos = Vector2(620, 250)
	s.ps[1].pos = Vector2(760, 250)
	b.jolt()
	ok(b.state == Brute.DAZED, "Bẫy xung làm Boss khựng")
	run(s, 1.2)
	b.jolt()
	ok(b.state != Brute.DAZED, "Không choáng Boss liên tục được")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.stage = 2
	b.pos = Vector2(620, 150)
	p.pos = Vector2(620, 300)
	b._rock_cd = 0.0
	run(s, 0.1)
	ok(b.rocks.size() == 4, "Giai đoạn 2: ném đá vào từng người")
	p.pos = Vector2(700, 300)
	run(s, 1.3)
	ok(p.hp == p.max_hp and b.rocks.is_empty(), "Chạy khỏi vòng đá thì an toàn")

func _money() -> void:
	var s := make(4)
	var z := zed(s, Vector2(700, 305))
	s.harm(z, 999, 0, 0.0, z.pos)
	ok(s.ps.all(func(p: Sim.P) -> bool: return is_equal_approx(p.pc, 5 * 0.4)), "Hạ zombie: cả đội nhận PC như nhau")
	s.ps[1].work = 12.0
	s.ps[2].work = 500.0
	clear(s)
	ok(s.bank.tf == Tuning.TF_ROUND[0], "Qua Round: quỹ đội nhận TF")
	ok(int(s.ps[1].pc) == 14 and int(s.ps[2].pc) == 2 + Tuning.BONUS_MAX, "Thưởng đóng góp cộng riêng từng người, có trần")
	ok(s.ps[1].work == 0.0, "Điểm đóng góp tính lại từ đầu mỗi Round")
	s = make(1)
	z = zed(s, Vector2(700, 305))
	s.harm(z, 999, 0, 0.0, z.pos)
	ok(is_equal_approx(s.ps[0].pc, 5.0), "Chơi một mình: mỗi zombie đáng giá hơn")

func _shop() -> void:
	var s := make(4)
	var f := s.ps[0]
	var k := s.ps[1]
	f.pc = 500
	k.pc = 500
	s.act(0, ["buy", Bank.MEDKIT])
	ok(f.medkits == 1 and f.pc == 500, "Đang đánh thì không mua được")
	clear(s)
	f.pc = 100
	k.pc = 100
	s.act(0, ["buy", Bank.MEDKIT])
	s.act(1, ["buy", Bank.MEDKIT])
	ok(f.medkits == 2 and f.pc == 60 and k.pc == 66, "Mua Medkit bằng PC, Kenza trả ít hơn 15%")
	s.act(0, ["buy", Bank.ARMOR])
	s.act(0, ["buy", Bank.NADE])
	ok(f.vest == Tuning.VEST_MAX and f.nades == 0 and f.pc == 5, "Không đủ PC thì không mua được")
	f.grace = 0.0
	s._hurt(f, 60)
	ok(f.vest == 0 and f.hp == f.max_hp - 10, "Áo giáp đỡ thay sát thương trước")
	s.bank.tf = 200
	s.act(0, ["vote", Bank.GUN])
	s.act(1, ["vote", Bank.GUN])
	ok(s.bank.upg[0] == 0 and s.bank.tf == 200, "4 người: 2 phiếu chưa đủ")
	s.act(1, ["vote", Bank.GUN])
	s.act(2, ["vote", Bank.GUN])
	ok(s.bank.votes[0].size() == 2, "Bấm lại thì rút phiếu")
	s.act(3, ["vote", Bank.GUN])
	ok(s.bank.upg[0] == 1 and s.bank.tf == 130, "Đủ 3/4 phiếu thì mua, trừ TF một lần")
	s.shoot(0, f.pos, 0.0)
	ok(s.bs[-1].dmg == int(Tuning.BULLET_DMG * 1.15), "Nâng cấp súng: đạn mạnh hơn cho cả đội")
	s.set_connected(3, false)
	ok(Bank.need(s) == 2, "Còn 3 người kết nối: cần 2 phiếu")
	for i in 3:
		s.act(i, ["ready"])
	ok(s.rest <= 1.5, "Người đang kết nối sẵn sàng hết thì vào Round sớm")
	for junk: Array in [[], ["buy"], ["buy", 99], ["buy", -1], ["vote", 7], ["vote", "x"], ["nade", 1, 2], ["hack", 1]]:
		s.act(0, junk)
	ok(true, "Yêu cầu sai định dạng bị bỏ qua")
	s._checkpoint(2)
	var r := Sim.new()
	r.setup(Net.roster, s.check)
	ok(r.bank.tf == 130 and r.bank.upg[0] == 1 and int(r.ps[1].pc) == int(k.pc) and r.ps[1].medkits == 2, "Tiền và nâng cấp được lưu")
	SaveGame.write(true, s.check)
	var d := SaveGame.read(true)
	ok(d.tf == 130 and d.upg == [1, 0, 0] and d.players[1].pc == int(k.pc), "Đọc lại đúng từ file")
	var t := FileAccess.get_file_as_string(SaveGame.path(true)).replace("\"v\": 2", "\"v\": 1").replace("\"tf\"", "\"xx\"")
	var w := FileAccess.open(SaveGame.path(true), FileAccess.WRITE)
	w.store_string(t)
	w.close()
	ok(SaveGame.read(true).get("tf", -1) == 0, "File lưu của bản 0.3 vẫn dùng được")
	SaveGame.erase(true)

func _nade() -> void:
	var s := make(4)
	far(s, 1)
	var p := s.ps[1]
	s.act(1, ["nade", p.pos, p.pos + Vector2(100, 0)])
	ok(s.booms.is_empty(), "Hết lựu đạn thì không ném được")
	p.nades = 1
	var z := zed(s, p.pos + Vector2(110, 0))
	z.speed = 0.0
	s.act(1, ["nade", p.pos, p.pos + Vector2(900, 0)])
	ok(p.nades == 0 and s.booms[0][1].distance_to(p.pos) < Tuning.NADE_RANGE + 1, "Ném tối đa trong tầm")
	s.booms[0][1] = z.pos
	run(s, 1.2)
	ok(z.hp <= 0 and p.kills == 1, "Lựu đạn hạ zombie, tính cho người ném")

func _ammo() -> void:
	var s := fight()
	run(s, 0.2)
	ok(s.drops.is_empty(), "Còn đủ đạn thì không có tiếp tế")
	s.ps[2].mag = 0
	s.ps[2].reserve = 0
	run(s, 0.2)
	ok(s.drops.size() == 2, "Có người sắp hết đạn: 2 hộp đạn ở giữa sân")
	run(s, 15)
	ok(s.drops.size() == 2, "Chưa ai nhặt thì không thả thêm")

func _solo() -> void:
	var one := at_round(1, 4)
	var four := at_round(4, 4)
	ok(one.alive_cap < four.alive_cap * 0.3 and one.hold < four.hold, "Một người: ít zombie và giữ máy ngắn hơn")
	one._hit_gen(100)
	four._hit_gen(100)
	ok(one.gen.hp > four.gen.hp, "Một người: máy phát điện bền hơn")
	var k := [0, 0]
	for i in 3000:
		k[0] += 1 if one._pick_kind() == 2 else 0
		k[1] += 1 if four._pick_kind() == 2 else 0
	ok(k[0] < k[1] * 0.55, "Một người: ít zombie nổ hơn")
