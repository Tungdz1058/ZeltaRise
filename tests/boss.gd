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
	make(k)
	var s := Sim.new()
	s.setup(Net.roster, {"next": Tuning.ROUNDS}, true)
	for p in s.ps:
		p.pos = Vector2(130, 560)
	var b := s.boss
	b.state = Brute.WALK
	b.t = 0.0
	b._charge_cd = 999.0
	b._rock_cd = 999.0
	b._slam_cd = 999.0
	b._leap_cd = 999.0
	b._chain_cd = 999.0
	b._trickle = 9999.0
	return s

## Cho Boss lao từ trên xuống trúng cột số i.
func ram(s: Sim, i: int) -> void:
	var b := s.boss
	b.pos = s.arena.spots_of(Arena.POLE_AT)[i] - Vector2(0, 90)
	b.dir = Vector2.DOWN
	b.state = Brute.CHARGE
	b.t = 1.0
	run(s, 0.4)

func _boss() -> void:
	var s := fight()
	var b := s.boss
	ok(b != null and s.to_spawn == 0, "Tầng cuối là Boss")
	var y := b.pos.distance_to(s.ps[0].pos)
	run(s, 3)
	ok(b.pos.distance_to(s.ps[0].pos) < y - 60, "Boss đi về phía người chơi")
	b.hit(s, 99999)
	s.booms.append([0.0, b.pos, 0, true])
	run(s, 0.1)
	ok(b.hp == b.hp_max and b.armor == 1.0, "Súng và lựu đạn không phá được giáp")
	ev.clear()
	ram(s, 0)
	ok(b.armor == 0.5 and not b.poles[0] and b.state == Brute.DAZED and heard("bzap") == 1, "Lao vào cột điện: giáp nứt, Boss choáng, cột hết điện")
	b.hit(s, 500)
	ok(b.hp == b.hp_max, "Giáp mới nứt thì chưa mất máu")
	ram(s, 0)
	ok(b.armor == 0.5, "Cột hết điện thì lao vào không nứt thêm")
	ok(not b.power_on(), "Còn một cột thì hộp điện chưa mở")
	ram(s, 1)
	ok(b.open > 11.0 and heard("bopen") == 1, "Cột thứ hai: giáp vỡ, lộ lõi 12 giây")
	ok(b.power_on(), "Hết hai cột: hộp điện mở")
	b.hit(s, 500)
	ok(b.hp == b.hp_max - 500, "Lộ lõi thì mất máu")
	var p := s.ps[0]
	s.act(0, ["needle", true])
	ok(b.hits == 0, "Đứng xa hộp điện thì không canh kim được")
	p.pos = s.arena.spots_of(Arena.POWER)[0] + Vector2(0, 16)
	p.grace = 9.0
	var hp := p.hp
	run(s, 0.1)
	s.act(0, ["needle", false])
	ok(b.hits == 0 and p.hp == hp - Tuning.NEEDLE_SHOCK, "Canh trượt: bị giật nhẹ, không mất tiến độ")
	s.act(0, ["needle", true])
	ok(b.hits == 0, "Bấm dồn dập thì không tính")
	for k in 3:
		run(s, 0.6)
		s.act(0, ["needle", true])
	ok(b.poles == [true, true] and not b.power_on() and b.refills == 0, "Trúng 3 lần: hồi 2 cột, chỉ được một lần")
	ram(s, 0)
	ok(b.poles[0], "Đang lộ lõi mà lao vào cột thì không tốn cột")
	b.open = 0.05
	run(s, 0.1)
	ok(b.stage == 1 and b.armor == 1.0, "Hết 12 giây: giáp hồi đầy")
	b.hit(s, 500)
	ram(s, 0)
	ram(s, 1)
	ok(b.open > 11.0 and b.shown == 2 and not b.power_on(), "Hai cột nữa: lộ lõi lần 2, hộp điện hỏng hẳn")
	b.open = 0.05
	run(s, 0.1)
	ok(b.stage == 2 and b.armor == 1.0 and b.hp > b.hp_max * 0.9, "Hết lượt thì sang giai đoạn 2 dù Boss còn nhiều máu")
	ok(s.elites.size() == 1 and not s.elites[0].red, "Đầu giai đoạn 2: Kẻ bọc thép vào sân")
	var el := s.elites[0]
	el.state = Elite.RUSH
	ok(not b._elite_calm(s), "Kẻ bọc thép đang lao thì Boss không lao")
	b.state = Brute.CHARGE
	ok(not el._boss_calm(s), "Boss đang lao thì nó không lao")
	el.state = Elite.DAZED
	el.t = 999.0
	el._hook_cd = 999.0
	el.pos = Vector2(150, 130)
	s.zs.clear()
	b.state = Brute.WALK
	p.pos = s.arena.spots_of(Arena.LEVER)[0] + Vector2(0, 16)
	b.pos = s.arena.zone + Vector2(0, -120)
	s.act(0, ["crane"])
	ok(b.falling == 0.0 and b.crane_cd == 0.0, "Boss chưa vào ô đánh dấu thì không thả được")
	b.pos = s.arena.zone + Vector2(10, 0)
	p.pos = Vector2(130, 560)
	s.act(0, ["crane"])
	ok(b.falling == 0.0, "Đứng xa cần kéo thì không thả được")
	p.pos = s.arena.spots_of(Arena.LEVER)[0] + Vector2(0, 16)
	s.act(0, ["crane"])
	ok(b.falling > 0.0 and b.state == Brute.DAZED, "Boss đứng đúng ô: thả container")
	el.pos = b.pos + Vector2(20, 0)
	run(s, 0.6)
	ok(b.armor == 0.5 and b.open == 0.0, "Container lần 1: giáp nứt")
	ok(el.hp < el.hp_max * 0.55, "Container rơi trúng cả Kẻ bọc thép thì nó mất nửa máu")
	s.elites.clear()
	b.pos = s.arena.zone
	s.act(0, ["crane"])
	ok(b.falling <= 0.0, "Phải chờ cần cẩu kéo container mới")
	b.crane_cd = 0.0
	s.act(0, ["crane"])
	run(s, 0.6)
	ok(b.open > 11.0 and b.state == Brute.DAZED and b.t > 11.0, "Container lần 2: vỡ giáp, choáng suốt lúc lộ lõi")
	b.open = 0.05
	run(s, 0.1)
	ok(b.stage == 3 and b.fury > 0.8, "Hết choáng: hóa điên, còn nhiều máu thì càng dữ")
	run(s, 20)
	b.hit(s, 100)
	ok(b.armor == 0.0 and b.open > 0.0 and b.hp < b.hp_max - 550, "Giai đoạn 3: lộ lõi đến hết trận")
	b.hit(s, 999999)
	ok(s.phase == Sim.WIN and s.boss == null and s.zs.is_empty(), "Boss chết: đội thắng, zombie gục theo")
	s = fight()
	b = s.boss
	b.stage = 2
	b.pos = s.arena.zone + Vector2(0, -20) + Vector2(150, 0)
	s.ps[1].pos = b.pos + Vector2(0, 90)
	s.ps[2].pos = s.arena.spots_of(Arena.LEVER)[0] + Vector2(-14, 0)
	ok(b._pick(s) == s.ps[2].pos, "Giai đoạn 2: Boss đi về phía người đứng ở cần kéo bên kia ô")
	s = fight()
	b = s.boss
	var pole := s.arena.spots_of(Arena.POLE_AT)[0]
	b.pos = pole + Vector2(0, 150)
	s.ps[1].pos = b.pos + Vector2(60, 0)
	s.ps[2].pos = pole - Vector2(0, 40)
	b._charge_cd = 0.0
	run(s, 0.1)
	ok(b.state == Brute.AIM and b.dir.y < -0.9, "Boss ưu tiên lao vào người đứng sau cột điện, dù có người khác gần hơn")
	s.ps[2].pos = Vector2(130, 560)
	run(s, 1.8)
	ok(b.armor == 0.5, "Dụ như vậy thì nó đâm trúng cột")
	s = fight()
	b = s.boss
	ram(s, 0)
	ram(s, 1)
	b.hit(s, 999999)
	ok(is_equal_approx(b.hp, b.hp_max * Tuning.BOSS_FLOOR[0]) and s.phase == Sim.PLAY, "Bắn mạnh cỡ nào cũng không bỏ qua giai đoạn được")
	run(s, 0.1)
	ok(b.stage == 1 and b.armor == 1.0, "Chạm mức máu tối thiểu thì khép lõi sớm")
	s = fight()
	s.ps[0].pos = Vector2(400, 300)
	s.boss.pos = Vector2(400, 200)
	s.boss.open = 5.0
	s.shoot(0, s.ps[0].pos, -PI / 2)
	run(s, 0.4)
	ok(s.boss.hp < s.boss.hp_max, "Đạn bắn trúng lõi")
	var r := fight(1)
	ok(r.boss.hp_max < s.boss.hp_max * 0.4 and r.boss.need == 1, "Chơi một mình: Boss ít máu hơn, canh kim 1 lần là đủ")
	ram(r, 0)
	ram(r, 1)
	r.boss.open = 0.05
	run(r, 0.1)
	ok(r.boss.state == Brute.ROAR and r.boss.t > 5.0, "Chơi một mình: Boss gầm đứng yên đủ lâu để chạy tới hộp điện")

## Boss phải tới được người chơi từ mọi chỗ, không kẹt ở tường, container hay cột điện.
func _roam() -> void:
	var s := fight()
	var free: Array[Vector2] = []
	for i in Arena.W * Arena.H:
		if s.arena.solid[i] == 0:
			free.append(s.arena.cell_pos(i))
	seed(5)
	var stuck := 0
	var b := s.boss
	for k in 160:
		for p in s.ps:
			p.on = p.slot == 1
			p.hp = 9999
			p.state = Sim.NORMAL
		b.pos = free.pick_random()
		s.ps[1].pos = free.pick_random()
		b._flow = PackedInt32Array()
		b.state = Brute.WALK
		b._trickle = 9999.0
		for i in 60 * 40:
			b.step(s, 1.0 / 60.0)
			b._slam_cd = 999.0
			b._charge_cd = 999.0
			b._leap_cd = 999.0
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
	b.pos = Vector2(620, 270)
	p.pos = b.pos + Vector2(30, 0)
	b._slam_cd = 0.0
	run(s, 0.1)
	ok(b.state == Brute.SLAM and p.hp == p.max_hp, "Đập đất có báo trước")
	run(s, Tuning.BOSS_SLAM_WARN + 0.1)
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
	ok(b.armor == 1.0, "Lao vào khiên không làm hỏng giáp")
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
	b._rain_cd = 0.0
	run(s, 0.1)
	ok(b.rain.size() == 4, "Mưa than hồng: mỗi người một vùng đỏ")
	p.pos = Vector2(700, 300)
	run(s, 1.3)
	ok(p.hp == p.max_hp and b.rocks.is_empty(), "Chạy khỏi vòng đá thì an toàn")

	_moves()

## Đòn mới của bản 0.8.
func _moves() -> void:
	var s := fight()
	far(s, 1)
	var b := s.boss
	var p := s.ps[1]
	b.pos = Vector2(520, 150)
	p.pos = Vector2(520, 400)
	for q: Sim.P in [s.ps[0], s.ps[2], s.ps[3]]:
		q.pos = Vector2(420, 170)
	b._leap_cd = 0.0
	ev.clear()
	run(s, 0.1)
	ok(b.state == Brute.CROUCH, "Có người đứng xa thì Boss lấy đà nhảy")
	run(s, Tuning.BOSS_CROUCH + 0.2)
	ok(b.state == Brute.AIR and not b.touch(b.pos), "Đang bay thì không bắn trúng")
	p.pos += Vector2(90, 0)
	run(s, Tuning.BOSS_AIR)
	ok(p.hp == p.max_hp and b.pos.distance_to(Vector2(520, 400)) < 40.0 and heard("bslam") == 1, "Chạy khỏi bóng thì không trúng")
	ok(b.waves.is_empty(), "Giai đoạn 1 nhảy không có sóng")
	var bad_at := 0
	for i in 200:
		var q := s.arena.roomy(Vector2(randf_range(100, 920), randf_range(80, 620)))
		if s.arena._big_hit(q):
			bad_at += 1
	ok(bad_at == 0, "Boss luôn đáp xuống chỗ trống")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.pos = Vector2(520, 250)
	p.pos = Vector2(520, 370)
	b.state = Brute.DAZED
	b.t = 99.0
	b._wave()
	run(s, 1.0)
	ok(p.hp == p.max_hp - Tuning.BOSS_WAVE_DMG, "Sóng xung kích quét qua thì mất máu, đúng một lần")
	p.hp = p.max_hp
	p.grace = 0.0
	p.flags = Sim.F_ROLL
	b._wave()
	run(s, 1.0)
	p.flags = 0
	ok(p.hp == p.max_hp, "Lăn xuyên qua sóng thì an toàn")
	Skills._shield(s, s.ps[0], p.pos + Vector2(0, -30), -PI / 2)
	b._wave()
	run(s, 1.0)
	ok(p.hp == p.max_hp, "Nấp sau khiên của Fort thì sóng không trúng")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.pos = Vector2(400, 200)
	for st in 2:
		b.stage = st + 1
		var turned := 0
		var moved := 0
		for i in 60:
			p.pos = Vector2(620, 200)
			b.dir = Vector2.RIGHT
			b.t = 0.95
			b._take_aim(s, p.pos)
			while b.t > 0.0:
				p.pos.y += 92.0 / 60.0
				p.going = Vector2(0, 92)
				var was := b.dir.angle()
				b._follow(s, 1.0 / 60.0)
				b.t -= 1.0 / 60.0
				moved += 1 if b.t < Tuning.BOSS_LOCK[b._team] - 0.05 and not is_equal_approx(b.dir.angle(), was) else 0
			turned += 1 if b.dir.angle() > (p.pos + Vector2(0, 25) - b.pos).angle() else 0
		if st == 0:
			ok(b.dir == Vector2.RIGHT, "Giai đoạn 1 luôn lao thẳng, để dụ được vào cột")
		else:
			ok(turned > 24 and turned < 58, "Từ giai đoạn 2: vệt báo bám theo và hơn nửa số cú lao đón đầu (%d/60)" % turned)
			ok(moved == 0, "Sau khi nháy trắng thì hướng lao không đổi nữa")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.stage = 3
	b.open = 1.0
	b.armor = 0.0
	b.pos = Vector2(520, 250)
	p.pos = Vector2(550, 250)
	b._slam_cd = 0.0
	b._chain_cd = 0.0
	ev.clear()
	for i in 60 * 5:
		p.hp = 100
		s.step(1.0 / 60.0)
		if heard("btired") > 0:
			break
	ok(heard("bslam") == 3 and b.state == Brute.DAZED and b.t > Tuning.BOSS_TIRED - 0.2, "Giai đoạn 3: đập 3 cú liền rồi mệt 2 giây")
	s = fight()
	far(s, 1)
	b = s.boss
	p = s.ps[1]
	b.stage = 3
	b.open = 1.0
	b.pos = Vector2(400, 250)
	b.dir = Vector2.RIGHT
	b._burnt = b.pos
	b.state = Brute.CHARGE
	b.t = 0.6
	run(s, 0.5)
	ok(s.acid.size() >= 4 and s.acid[0][2], "Giai đoạn 3: cú lao để lại vệt lửa")
	b.state = Brute.DAZED
	b.t = 99.0
	p.pos = s.acid[1][1]
	p.grace = 0.0
	run(s, 1.1)
	ok(p.hp < p.max_hp, "Đứng trong lửa thì mất máu")
	run(s, Tuning.FIRE_TIME)
	ok(s.acid.is_empty(), "Lửa tắt sau 5 giây")
	s = fight()
	b = s.boss
	b.stage = 2
	s.ps[2].pos = s.arena.spots_of(Arena.LEVER)[0] + Vector2(-14, 0)
	b.pos = Vector2(520, 500)
	ok(not b._crouch(s), "Có người chờ ở cần kéo thì Boss không nhảy phá")

	_unstuck()

## Hóa điên mà người chơi nấp sau vật cản: Boss không được húc mãi một chỗ.
func _unstuck() -> void:
	Dev.a["god"] = "1"
	var most := 0
	var rushes := 0
	var far_from := 0
	for at: Vector2 in fight(1).arena.spots_of(Arena.POLE_AT) + [Vector2(416, 112), Vector2(608, 112), Vector2(160, 336), Vector2(864, 336)]:
		for side: Vector2 in [Vector2(0, 90), Vector2(110, 0), Vector2(-110, 0), Vector2(70, 80)]:
			var s := fight(1)
			var b := s.boss
			b.stage = 3
			b.open = 1.0
			b.armor = 0.0
			b._charge_cd = 0.0
			b.pos = s.arena.roomy(at + side)
			s.ps[0].pos = s.arena.roomy(at - side)
			ev.clear()
			var last := Vector2.INF
			var same := 0
			var was := b.state
			for i in 60 * 40:
				var n0 := heard("bcrash")
				s.step(1.0 / 60.0)
				rushes += 1 if b.state == Brute.CHARGE and was != Brute.CHARGE else 0
				was = b.state
				if heard("bcrash") > n0:
					same = same + 1 if last.distance_to(b.pos) < 30.0 else 1
					last = b.pos
					most = maxi(most, same)
			far_from += 1 if b.pos.distance_to(s.ps[0].pos) > 160.0 else 0
	ok(most <= 1, "Hóa điên: không đâm hai lần liền vào cùng một chỗ")
	ok(far_from == 0, "Hóa điên: vật cản nào nó cũng vòng qua được để tới người chơi")
	var o := fight()
	far(o, 1)
	o.boss.stage = 3
	o.boss.open = 1.0
	o.boss.pos = Vector2(350, 420)
	o.ps[1].pos = Vector2(620, 420)
	o.boss._charge_cd = 0.0
	run(o, 0.2)
	ok(o.boss.state == Brute.AIM, "Đường trống thì hóa điên vẫn lao như thường")
	Dev.a.erase("god")

func _money() -> void:
	var s := make(4)
	var z := zed(s, Vector2(700, 305))
	s.harm(z, 999, 0, 0.0, z.pos)
	ok(s.ps.all(func(p: Sim.P) -> bool: return is_equal_approx(p.pc, 5 * Tuning.PC_SHARE[3])), "Hạ zombie: cả đội nhận PC như nhau")
	s.ps[1].work = 12.0
	s.ps[2].work = 500.0
	clear(s)
	ok(s.bank.tf == Tuning.TF_ROUND[0], "Xong tầng: quỹ đội nhận TF")
	ok(int(s.ps[1].pc) == int(12 + 5 * Tuning.PC_SHARE[3]) and int(s.ps[2].pc) == int(5 * Tuning.PC_SHARE[3]) + Tuning.BONUS_MAX, "Thưởng đóng góp cộng riêng từng người, có trần")
	ok(s.ps[1].work == 0.0, "Điểm đóng góp tính lại từ đầu mỗi tầng")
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
	s.phase = Sim.REST
	f.pc = 100
	k.pc = 100
	s.act(0, ["buy", Bank.MEDKIT])
	s.act(1, ["buy", Bank.MEDKIT])
	ok(f.medkits == 2 and f.pc == 60 and k.pc == 68, "Mua Medkit bằng PC, Kenza trả ít hơn 20%")
	s.act(0, ["buy", Bank.ARMOR])
	s.act(0, ["buy", Bank.NADE])
	ok(f.vest == Tuning.VEST_MAX and f.nades == 0 and f.pc == 5, "Không đủ PC thì không mua được")
	f.grace = 0.0
	s.phase = Sim.PLAY
	s._hurt(f, 60)
	s.phase = Sim.REST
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
	for junk: Array in [[], ["buy"], ["buy", 99], ["buy", -1], ["vote", 7], ["vote", "x"], ["nade", 1, 2], ["hack", 1], ["needle", 5], ["needle"], ["crane"], ["press", 1]]:
		s.act(0, junk)
	ok(true, "Yêu cầu sai định dạng bị bỏ qua")
	s._checkpoint(2)
	var r := Sim.new()
	r.setup(Net.roster, s.check)
	ok(r.bank.tf == 130 and r.bank.upg[0] == 1 and int(r.ps[1].pc) == int(k.pc) and r.ps[1].medkits == 2, "Tiền và nâng cấp được lưu")
	SaveGame.write(true, s.check)
	var d := SaveGame.read(true)
	ok(d.tf == 130 and d.upg == [1, 0, 0, 0] and d.players[1].pc == int(k.pc), "Đọc lại đúng từ file")
	var t := FileAccess.get_file_as_string(SaveGame.path(true)).replace("\"v\": 3", "\"v\": 1").replace("\"tf\"", "\"xx\"")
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
	ok(s.drops.size() == 2, "Có người sắp hết đạn: 2 hộp đạn xuất hiện")
	run(s, 15)
	ok(s.drops.size() == 2, "Chưa ai nhặt thì không thả thêm")

func _solo() -> void:
	var one := at_round(1, 3)
	var four := at_round(4, 3)
	ok(one.alive_cap < four.alive_cap * 0.55 and one.hold < four.hold, "Một người: ít zombie và giữ máy ngắn hơn")
	one._hit_gen(100)
	four._hit_gen(100)
	ok(one.gen.hp > four.gen.hp, "Một người: máy phát điện bền hơn")
	var k := [0, 0]
	for i in 3000:
		k[0] += 1 if one._pick_kind() == 2 else 0
		k[1] += 1 if four._pick_kind() == 2 else 0
	ok(k[0] < k[1] * 0.8, "Một người: ít zombie nổ hơn")
