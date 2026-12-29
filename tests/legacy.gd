extends "res://tests/rules.gd"
## Bản 1.0: bản vẽ, RP, nghiên cứu, nâng cấp nhân vật, két, phần thưởng sau Boss, file tiến trình.

func new_legacy() -> Legacy:
	Net.legacy = Legacy.new()
	Net.open_all = false
	return Net.legacy

func room(k: int) -> Sim:
	var s := make(k)
	s.phase = Sim.REST
	return s

func _ready() -> void:
	_locks()
	_votes()
	_floors()
	_safe()
	_elite()
	_train()
	_effects()
	_boss()
	_sandbox()
	_files()
	_money()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func rich(p: Sim.P) -> void:
	p.pc = 1000.0
	for m in 3:
		p.bag[m] = 40

func _locks() -> void:
	var l := new_legacy()
	var s := room(1)
	var p := s.ps[0]
	rich(p)
	for r: int in [1, 2, 3, 9, 10]:
		s.act(0, ["craft", r])
	ok(p.guns == [0, -1] and p.bag[Items.MINE] == 0 and not p.heavy and p.pc == 1000.0, "Chưa có bản vẽ thì không chế được, không mất tiền")
	p.bag[Items.AMMO] = 0
	s.act(0, ["craft", 8])
	s.act(0, ["craft", 4])
	s.act(0, ["craft", 11])
	ok(p.bag[Items.SPIKE] == 1 and p.packs == 1 and p.pack == 1, "Bẫy gai, đạn, balo cấp 1 có sẵn")
	s.act(0, ["craft", 11])
	ok(p.pack == 1, "Balo cấp 2 cần bản vẽ")
	rich(p)
	l.learn(Legacy.PACK2)
	l.learn(Legacy.SHOTGUN)
	s.act(0, ["craft", 11])
	s.act(0, ["craft", 1])
	ok(p.pack == 2 and p.guns[1] == 1, "Có bản vẽ thì chế được")
	ok(Legacy.print_of(0, 0) == -1 and Legacy.print_of(11, 0) == -1 and Legacy.print_of(11, 2) == Legacy.PACK3 and Legacy.print_of(3, 0) == Legacy.SNIPER, "Công thức ứng với đúng bản vẽ")

func _votes() -> void:
	var l := new_legacy()
	var s := room(4)
	s.act(0, ["study", 0])
	s.act(1, ["study", 1])
	s.act(2, ["study", 0])
	ok(not l.gift, "2/4 phiếu chưa đủ chọn súng miễn phí")
	s.act(1, ["study", 0])
	ok(l.gift and l.found() == 1 and l.prints[0] == 1 and l.rp == 0, "3/4 phiếu: có bản vẽ Shotgun miễn phí")
	for i in 4:
		s.act(i, ["study", 1])
	ok(l.found() == 1, "Chỉ được chọn miễn phí một lần")
	l.rp = 100
	for i in 3:
		s.act(i, ["study", 21])
	ok(l.prints[1] == 1 and l.rp == 40, "Đủ phiếu thì mua bản vẽ bằng RP")
	for i in 3:
		s.act(i, ["study", 11])
	ok(l.lab[1] == 0 and l.rp == 40, "Thiếu RP thì không mua được")
	l.rp = 50
	s.act(3, ["study", 11])
	ok(l.lab[1] == 1 and l.rp == 0, "Có đủ RP rồi bỏ thêm phiếu thì mua")
	s.phase = Sim.PLAY
	l.rp = 500
	for i in 4:
		s.act(i, ["study", 10])
	ok(l.lab[0] == 0, "Trong trận không nghiên cứu được")
	for k: int in [-5, 3, 9, 13, 27, 999]:
		s.phase = Sim.REST
		s.act(0, ["study", k])
	ok(l.rp == 500, "Phiếu sai mã bị bỏ qua")
	l = new_legacy()
	s = room(2)
	s.act(0, ["study", 0])
	s.act(1, ["study", 2])
	l.settle()
	ok(l.gift and l.found() == 1, "Hai người bất đồng: thang máy chạy thì vẫn có một bản vẽ")
	l = new_legacy()
	s = room(2)
	s.act(0, ["study", 0])
	s.set_connected(1, false)
	l.settle()
	l = new_legacy()
	s = room(2)
	l.settle()
	ok(not l.gift, "Không ai bầu thì giữ lại quyền chọn")

func _floors() -> void:
	var l := new_legacy()
	var s := make(3)
	clear(s)
	ok(s.phase == Sim.CLEAR and l.rp == Tuning.RP_FLOOR[0] and s.ps.all(func(p: Sim.P) -> bool: return l.who[p.slot].xp == 10), "Xong tầng: cả đội được RP, mỗi người được kinh nghiệm")
	Net.roster[0].vote = 2
	s = make(1)
	s.diff = 2
	l.rp = 0
	clear(s)
	ok(l.rp == 18, "Ác mộng được nhiều RP hơn")
	Net.roster[0].vote = 0
	l.rp = 77
	l.learn(3)
	s = make(1)
	hit(s, s.ps[0])
	s.ps[0].medkits = 0
	s._check_wipe()
	ok(s.phase == Sim.WIPE and l.rp == 77 and l.prints[3] == 1, "Cả đội gục vẫn giữ RP và bản vẽ")
	l.new_run()
	ok(l.rp == 77 and l.haul == 0, "Chơi mới vẫn giữ, chỉ tính lại phần thu của lần này")

func drops_of(s: Sim, kind: int) -> Array:
	return s.drops.keys().filter(func(id: int) -> bool: return s.drops[id][0] == kind)

func open_safe(s: Sim) -> void:
	var id: int = drops_of(s, Sim.D_SAFE)[0]
	s.ps[0].pos = s.drops[id][1]
	s.ps[0].flags = Sim.F_USE
	for i in 60 * 6:
		s.ps[0].grace = 1.0
		s.zs.clear()
		s.step(1.0 / 60.0)
	s.ps[0].flags = 0

func _safe() -> void:
	for f in range(1, 5):
		var many := 0
		for i in 12:
			new_legacy()
			var s := Sim.new()
			s.setup(Net.roster, {"next": f}, true)
			many += 1 if drops_of(s, Sim.D_SAFE).size() == 1 and drops_of(s, Sim.D_DOC).size() == 1 and drops_of(s, Sim.D_CRATE).size() >= 3 else 0
		ok(many == 12, "Tầng %d luôn có 1 két, 1 tài liệu và đủ thùng đồ (%d/12)" % [f, many])
	var l := new_legacy()
	Net.roster = [Net.roster[0], {}, {}, {}]
	var s := Sim.new()
	s.setup(Net.roster, {"next": 1}, true)
	s.job.plain = true
	s.to_spawn = 5
	s._spawn_t = 9999.0
	var id: int = drops_of(s, Sim.D_SAFE)[0]
	var p := s.ps[0]
	p.pos = s.drops[id][1]
	p.flags = Sim.F_USE
	run(s, 1.0)
	var half := s.safe_k
	p.flags = 0
	run(s, 1.0)
	ok(half > 0.2 and half < 0.3 and s.safe_k == half, "Bỏ dở thì két giữ nguyên tiến độ")
	p.flags = Sim.F_USE | Sim.F_MOVE
	run(s, 1.0)
	ok(s.safe_k == half, "Đang di chuyển thì không mở được")
	open_safe(s)
	ok(l.prints[Tuning.SAFE_POOL[0][0]] == 1 and drops_of(s, Sim.D_SAFE).is_empty(), "Mở két tầng 1 được bản vẽ Tiểu liên")
	var again := Sim.new()
	again.setup(Net.roster, s.check, true)
	ok(drops_of(again, Sim.D_SAFE).is_empty() and drops_of(again, Sim.D_DOC).size() == 1, "Vào lại tầng đó thì két không mọc lại")
	var doc: int = drops_of(again, Sim.D_DOC)[0]
	var was := l.rp
	again.ps[0].pos = again.drops[doc][1]
	run(again, 0.3)
	ok(l.rp == was + Tuning.RP_DOC and again.looted == Sim.L_SAFE + Sim.L_DOC, "Chạm vào tài liệu thì được RP")
	for f in range(1, 5):
		l.prints.fill(1)
		was = l.rp
		l.crack(f, 0)
		ok(l.rp == was + Tuning.RP_SPARE, "Két tầng %d: đã đủ bản vẽ thì cho RP" % f)
	l.prints.fill(0)
	var times := 0
	while l.found() < Legacy.PRINTS - 1 and times < 20:  # bản vẽ súng phun lửa chỉ có ở khu vực 2
		l.crack(times % 4 + 1, 0)
		times += 1
	ok(Tuning.SAFE_POOL[5][0] == Legacy.FLAMER and Tuning.SAFE_POOL[4].is_empty(), "Két ở phòng 1 khu vực 2 giữ bản vẽ súng phun lửa")
	ok(times == 12, "Ba lần đi hết khu vực là đủ bản vẽ từ két (%d két)" % times)
	s = Sim.new()
	s.setup(Net.roster, {"next": 2}, true)
	s.phase = Sim.CLEAR
	id = drops_of(s, Sim.D_SAFE)[0]
	s.ps[0].pos = s.drops[id][1]
	s.ps[0].flags = Sim.F_USE
	run(s, 1.0)
	ok(s.safe_k > 0.0, "Xong tầng rồi vẫn mở được két")

func _elite() -> void:
	var l := new_legacy()
	var s := make(1)
	for i in 2:
		s.elite_down(s.spawn_elite())
	ok(drops_of(s, Sim.D_SAMPLE).size() + drops_of(s, Sim.D_PRINT).size() == 1, "Mỗi tầng chỉ một tinh anh cho mẫu vật")
	l.sample(0, false)
	ok(l.rp == Tuning.RP_SAMPLE, "Mẫu vật đổi ra RP")
	l.sample(0, true)
	ok(l.found() == 1, "Bản vẽ tinh anh rơi là bản còn thiếu")

func _train() -> void:
	var l := new_legacy()
	ok(Legacy.points(9) == 0 and Legacy.points(10) == 1 and Legacy.points(65) == 4 and Legacy.points(99999) == 10, "Kinh nghiệm đổi ra điểm, tối đa 10")
	ok(Legacy.to_next(0) == 10 and Legacy.to_next(12) == 8 and Legacy.to_next(99999) == 0, "Còn thiếu bao nhiêu kinh nghiệm")
	var s := room(1)
	var p := s.ps[0]
	s.act(0, ["train", 0])
	ok(p.max_hp == 140, "Không có điểm thì không nâng được")
	l.who[0].xp = 9999
	for i in 5:
		s.act(0, ["train", 0])
	ok(l.lv(0, 0, 0) == 3 and p.max_hp == roundi(140 * 1.12) and p.hp == p.max_hp, "Nâng máu tối đa 3 cấp, đang đầy máu thì vẫn đầy")
	for i in 20:
		s.act(0, ["train", 1 + i % 5])
	ok(l.spare(0, 0) == 0 and l.who[0].skill[0].reduce(func(a: int, b: int) -> int: return a + b, 0) == 10, "Không tiêu quá số điểm")
	s.act(0, ["train", 99])
	s.act(0, ["train", -7])
	s.act(0, ["train", -1])
	ok(l.spare(0, 0) == 10 and p.max_hp == 140 and p.hp == 140, "Lấy lại hết điểm, máu về như cũ")
	s.act(0, ["train", 0])
	ok(l.spare(0, 1) == 10, "Nhân vật khác có phần điểm riêng")
	s.phase = Sim.PLAY
	s.act(0, ["train", 0])
	ok(l.lv(0, 0, 0) == 1, "Trong trận không nâng được")
	var power := 1.12 * (1.0 + Tuning.LAB_GUN * 3) - 1.0
	ok(power < 0.23, "Nâng hết cũng chỉ mạnh thêm vừa phải (%d%%)" % roundi(power * 100))

func _effects() -> void:
	var l := new_legacy()
	var s := make(4)
	var base := [Skills.wait(s.ps[0]), Skills.wait(s.ps[1]), Skills.span(s.ps[2]), Skills.wait(s.ps[3])]
	var gun := s.bank.gun()
	for i in 4:
		l.who[i].skill[i] = [3, 3, 3, 3, 3, 3]
	ok(Skills.wait(s.ps[0]) < base[0] and Skills.wait(s.ps[1]) < base[1] and Skills.span(s.ps[2]) > base[2] and Skills.wait(s.ps[3]) < base[3], "Nâng cấp kỹ năng của cả bốn nhân vật có tác dụng")
	Skills.use(s, 0, s.ps[0].pos, 0.0)
	ok(absf(s.gs[-1].hp_max - Tuning.SHIELD_HP * 1.3) < 0.1, "Khiên dày hơn")
	ok(is_equal_approx(Skills.meter(s.ps[0]), 0.0), "Ô kỹ năng tính theo thời gian hồi mới")
	ok(l.carry(3, 3) > Tuning.CARRY_KG[3] and l.stamina(3, 3) > Tuning.CHAR_STAMINA[3], "Sức mang và thể lực tăng")
	hit(s, s.ps[1])
	s.ps[2].flags = Sim.F_USE
	s.ps[2].medkits = 1
	s.ps[2].pos = s.ps[1].pos
	run(s, Tuning.REVIVE_TIME * 0.82)
	ok(s.ps[1].state == Sim.NORMAL, "Cứu nhanh hơn")
	l.lab = [3, 3, 3]
	ok(is_equal_approx(s.bank.gun(), gun * 1.09), "Nghiên cứu vũ khí: đạn mạnh hơn 9%")
	ok(s.bank.revive_hp() == Tuning.REVIVE_HP + 24, "Nghiên cứu sinh tồn: được cứu dậy nhiều máu hơn")
	ok(Items.cost(1, 0, 0)[0] == 85 and Items.cost(1, 1, 0)[0] == 68, "Nghiên cứu kỹ thuật: chế tạo rẻ hơn, cộng dồn với Kenza")
	var p := s.ps[3]
	p.vest = 0
	p.hp = 80
	p.grace = 0.0
	s._hurt(p, 50)
	ok(p.hp == 80 - roundi(50 * 0.91), "Nghiên cứu sinh tồn: bớt sát thương")

func _boss() -> void:
	var l := new_legacy()
	Net.roster = [Net.roster[0], Net.roster[1], {}, {}]
	var s := Sim.new()
	s.setup(Net.roster, {"next": 5}, true)
	s.bank.tf = 300
	s.drop(Sim.D_SAMPLE, Vector2(200, 200))
	s.boss_down()
	ok(s.phase == Sim.WIN and l.wins == 1 and l.rp == Tuning.RP_SAMPLE + 40 + Tuning.TF_RP_MAX, "Hạ Boss: RP, mẫu vật chưa nhặt, và TF đổi có trần")
	ok(s.bank.tf == 0 and l.who[0].xp == 25, "TF dùng hết, được 25 kinh nghiệm")
	var was := l.rp
	s.act(0, ["reward", 7])
	s.act(0, ["reward", 0])
	s.act(0, ["reward", 0])
	s.act(0, ["reward", 1])
	ok(l.rp == was + Tuning.REWARD_RP[1] and l.who[0].xp == 25, "Mỗi người chỉ chọn một phần thưởng")
	l.offer[1] = 1
	s.act(1, ["reward", 2])
	ok(l.who[1].kit == 1, "Gói đồ được giữ cho lần chơi sau")
	l.new_run()
	s = Sim.new()
	s.setup(Net.roster)
	ok(s.ps[1].vest == Tuning.VEST_MAX and s.ps[1].nades == 2 and s.ps[0].vest == 0 and l.who[1].kit == -1, "Lần chơi mới: nhận gói đồ một lần")
	var next := Sim.new()
	next.setup(Net.roster, s.snapshot_for(1), true, s.check)
	ok(next.ps[1].vest == Tuning.VEST_MAX and next.ps[1].nades == 2, "Sang tầng 1 vẫn còn, không nhân đôi")
	s.phase = Sim.WIN
	l.took = {0: -1}
	l.offer = {0: 0}
	was = l.who[0].xp
	l.new_run()
	ok(l.who[0].xp == was + Tuning.REWARD_XP, "Quên chọn thì nhận kinh nghiệm")
	l.who[0].kit = 0
	s = Sim.new()
	s.setup(Net.roster)
	ok(s.ps[0].pc == Tuning.START_PC + Tuning.KIT_PC, "Vốn khởi đầu cộng vào tiền")

func _sandbox() -> void:
	var l := new_legacy()
	Net.open_all = true
	var s := room(1)
	rich(s.ps[0])
	s.act(0, ["craft", 3])
	ok(s.ps[0].guns[1] == 3, "Mở hết công thức: chế được ngay")
	s.act(0, ["study", 0])
	l.add_rp(50, "")
	l.add_xp(s, 50)
	l.learn(2)
	l.crack(1, 0)
	ok(l.rp == 0 and l.found() == 0 and l.who[0].xp == 0 and not l.gift, "Ván thử nghiệm không cho RP, bản vẽ, kinh nghiệm")
	ok(drops_of(s, Sim.D_SAFE).is_empty() and s.snapshot_for(2).sandbox, "Ván thử nghiệm không có két, và file lưu nhớ điều đó")
	Net.open_all = false
	var back := Sim.new()
	back.setup(Net.roster, s.snapshot_for(2))
	ok(l.open_all, "Chơi tiếp ván thử nghiệm thì vẫn là thử nghiệm")
	s = make(1)
	ok(not l.open_all, "Ván mới trở lại bình thường")

func _files() -> void:
	Dev.a.profile = "_test_legacy"
	Net.saving = true
	for alone: bool in [true, false]:
		Legacy.wipe(alone)
	var l := Legacy.open(true)
	ok(l.rp == 0 and l.found() == 0 and l.stored, "Chưa có file thì bắt đầu mới")
	l.seat(0, "abc", "Tùng")
	l.who[0].xp = 60
	l.who[0].skill[2][4] = 2
	l.rp = 45
	l.prints[2] = 1
	l.gift = true
	l.save()
	var r := Legacy.open(true)
	r.seat(1, "abc", "Tùng")
	ok(r.rp == 45 and r.prints[2] == 1 and r.gift and r.who[1].xp == 60 and r.lv(1, 2, 4) == 2, "Ghi rồi đọc lại đủ tiến trình, nhận ra người chơi ở ô khác")
	ok(Legacy.open(false).rp == 0, "Tiến trình chơi nhóm tách riêng chơi một mình")
	l.rp = 50
	l.save()
	var f := FileAccess.open(Legacy.path(true), FileAccess.WRITE)
	f.store_string("{hỏng")
	f.close()
	ok(Legacy.open(true).rp == 45, "File chính hỏng thì dùng bản dự phòng")
	f = FileAccess.open(Legacy.path(true), FileAccess.WRITE)
	f.store_string(JSON.stringify({"v": 1, "rp": -5, "prints": [1, 9, "x"], "lab": [9, 9, 9], "people": {"a": {"xp": 10, "skill": [[3, 3, 3, 3, 3, 3], 1, 2, 3]}, "b": 5}}))
	f.close()
	r = Legacy.open(true)
	ok(r.rp == 0 and r.found() == 0 and r.lab == [3, 3, 3] and r.people.size() == 1 and r.people.a.skill[0] == [0, 0, 0, 0, 0, 0], "File bị sửa bậy: giá trị được đưa về mức hợp lệ")
	Net.legacy = r
	var v := r.view()
	var m := Legacy.new()
	m.mirror(v)
	ok(m.view().prints == v.prints and m.rp == r.rp, "Máy khách dựng lại được bản sao")
	for i in 60:
		r.seat(0, "p%d" % i, "x")
	ok(r.people.size() <= Legacy.PEOPLE_MAX, "File không phình mãi")
	for alone: bool in [true, false]:
		Legacy.wipe(alone)
	Dev.a.erase("profile")
	Net.saving = false

func _money() -> void:
	new_legacy()
	var paid := []
	for k: int in [1, 4]:
		var s := make(k)
		paid.append(s.pay_left)
	ok(paid[0] == roundi(Tuning.PAID[0] * Tuning.PAY_FACTOR[0] * 1.6) and paid[1] == 60, "Một mình có nhiều zombie được trả tiền hơn, đội 4 người giữ nguyên (%s)" % str(paid))
