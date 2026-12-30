extends "res://tests/swamp.gd"
## Kiểm tra trận The Mireborn: bốn giai đoạn, thanh Nổi điên, cứu người bị loại. Chạy: godot --headless --path . res://tests/mire.tscn

func _ready() -> void:
	Dev.a["profile"] = "_test"
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_ground()
	_rescue()
	_road()
	_attention()
	_anger()
	_cannon()
	_shells()
	_drain()
	_lakebed()
	_pack()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

## Trận Boss ở đầu giai đoạn k, không có quái và đòn lẻ xen vào.
func fight(players: int, k := 0) -> Sim:
	var s := floor_at(players, 10)
	var m: Mire = s.job
	for i in k:
		m.dealt[i] = m.pool(s, i)
	if k > 0:
		m.part = k - 1
		m._enter(s, false)
		m.show_t = 0.0
	calm(s)
	ev.clear()
	return s

func calm(s: Sim) -> void:
	var m: Mire = s.job
	m._mob_t = 9999.0
	m._hand_cd = 9999.0
	m._swipe_cd = 9999.0
	s.haz._leak_t = 9999.0
	s.haz._lurk_t = 9999.0
	for p in s.ps:
		p.grace = 0.0

func put(s: Sim, i: int, at: Vector2) -> void:
	s.ps[i].pos = at
	s.ps[i].was = at

func fresh(s: Sim) -> void:
	for p in s.ps:
		p.hp = p.max_hp
		p.state = Sim.NORMAL
		p.tox = 0.0
		p.grace = 0.0
		p.flags = 0

func _ground() -> void:
	var a := Arena.new(10)
	var from := a.starts[0]
	var f := a.flow([from])
	ok(f[a.cell(Arena.ISLE + Vector2(0, 60))] >= 9999, "Cổng còn đóng thì chưa lên đảo được")
	ok(a.spots_of(Arena.RELIC).size() == 3 and a.spots_of(Arena.COIL).size() == 2 and a.cans.size() == 2, "Đường có ba di vật, hai trụ điện, hai bình nhiên liệu")
	for kind in [Arena.RELIC, Arena.COIL]:
		for v in a.spots_of(kind):
			ok_quiet([Vector2(0, 20), Vector2(20, 0), Vector2(-20, 0), Vector2(0, -20)].any(func(d: Vector2) -> bool: return f[a.cell(v + d)] < 9999), "Tới gần được đồ trên đường")
	a.hatch(0, false)
	f = a.flow([from])
	ok(f[a.cell(Arena.ISLE + Vector2(0, 60))] < 9999, "Mở cổng thì lên đảo được")
	a.lake(Arena.ISLAND)
	f = a.flow([Arena.ISLE + Vector2(0, 60)])
	for v in a.spots_of(Arena.MOUNT) + a.spots_of(Arena.CANNON):
		ok_quiet([Vector2(0, 32), Vector2(32, 0), Vector2(-32, 0), Vector2(0, -32), Vector2(0, 16), Vector2(16, 0), Vector2(-16, 0)].any(func(d: Vector2) -> bool: return f[a.cell(v + d)] < 9999), "Tới gần được chỗ lắp %s" % v)
	for i in 4:
		var v := Mire._seat_at(i)
		ok(not a.blocked(v.x, v.y, 7.0) and not a.blocked(v.x, v.y + 10.0, 7.0) and f[a.cell(v)] < 9999, "Người %d lên đảo không bị kẹt trong bệ máy" % (i + 1))
	a.lake(Arena.BANKS)
	a.open_rubble()
	f = a.flow([Arena.ISLE + Vector2(0, 60)])
	ok(f[a.cell(Arena.RUBBLE)] < 9999 and f[a.cell(a.spots_of(Arena.DRAIN)[0] + Vector2(0, 24))] < 9999 or f[a.cell(a.spots_of(Arena.DRAIN)[0] + Vector2(-24, 0))] < 9999, "Giai đoạn 3: tới được đống đổ và trụ van")
	a.lake(Arena.BED)
	ok(not a.flood and a.bed and a.ground(Mire.SPOTS[0]) != Arena.WATER, "Giai đoạn 4: hồ cạn, đi được khắp lòng hồ")
	a.free()

func _rescue() -> void:
	var s := fight(2, 3)
	var p := s.ps[0]
	var q := s.ps[1]
	put(s, 0, Arena.ISLE + Vector2(0, 80))
	put(s, 1, Arena.ISLE + Vector2(12, 80))
	q.state = Sim.OUT
	q.hp = 0
	p.medkits = 0
	p.flags = Sim.F_USE
	(s.job as Mire).act_t = 9999.0
	run(s, 9)
	ok(q.state == Sim.OUT, "Không có Medkit thì không kéo người bị loại dậy được")
	p.medkits = 1
	run(s, 6)
	ok(q.state == Sim.OUT and q.prog > 0.6, "Kéo người bị loại dậy mất 8 giây")
	run(s, 2.2)
	ok(q.state == Sim.NORMAL and p.medkits == 0, "Đủ 8 giây và 1 Medkit thì người bị loại đứng dậy")
	s = fight(3, 1)
	s.ps[1].state = Sim.DOWNED
	s.ps[1].bleed = 20.0
	s.ps[1].hp = 0
	s.ps[2].state = Sim.OUT
	var m: Mire = s.job
	m._enter(s)
	var b := s.ps[1].bleed
	run(s, 2)
	ok(s.ps[1].state == Sim.DOWNED and s.ps[2].state == Sim.OUT and s.ps[1].bleed == b, "Sang giai đoạn mới: không ai tự sống dậy, đồng hồ của người gục dừng lại")
	ok(s.ps[1].pos.distance_to(Arena.ISLE) < 160.0 or s.arena.ground(s.ps[1].pos) == Arena.DRY, "Người gục không nằm lại dưới nước")
	fresh(s)
	m.show_t = 0.0
	calm(s)
	var g := fight(2, 1)
	var k: Mire = g.job
	k.mounts = [1.0, 1.0, 0.0, 0.0]
	k.rev = 2
	g.ps[1].state = Sim.OUT
	g.ps[0].flags = Sim.F_USE
	put(g, 0, g.arena.spots_of(Arena.MOUNT)[2] + Vector2(0, 16))
	run(g, 2)
	ok(k.mounts[2] > 0.1 and k.mounts[3] > 0.1, "Còn một người đứng được thì việc hai người vẫn làm được một mình")
	for x in s.ps:
		x.state = Sim.OUT
	s.ps[0].state = Sim.NORMAL
	s.ps[0].core = false
	s._hurt(s.ps[0], 9999)
	run(s, 0.1)
	ok(s.phase == Sim.WIPE, "Cả đội gục hết thì thua")
	var o := s.again()
	var back := Sim.new()
	back.setup(Net.roster, o)
	ok(o.next == 10 and back.phase == Sim.REST and back.round_no == 9, "Chơi lại thì về phòng nghỉ trước trận")
	back.setup(Net.roster, o, true)
	ok(back.job is Mire and (back.job as Mire).part == Mire.ROAD and (back.job as Mire).life(back) == 1.0, "Rồi đánh lại từ giai đoạn 1, Boss đầy máu")

func _road() -> void:
	var s := fight(2)
	var m: Mire = s.job
	var c := s.arena.spots_of(Arena.COIL)[0]
	put(s, 0, c + Vector2(0, 90))
	put(s, 1, c + Vector2(60, 90))
	m.blow(s, c + Vector2(0, 90), 0.2, Tuning.MB_SLAM_R, 26, 0, 0)
	run(s, 0.4)
	ok(m.dive <= 0.0 and s.ps[0].hp < s.ps[0].max_hp and s.ps[0].state == Sim.NORMAL, "Tay đập trúng người thì mất máu, không chết ngay")
	run(s, 1.5)
	fresh(s)
	s.spawn(c + Vector2(20, 20))
	m.blow(s, c + Vector2(0, 20), 0.2, Tuning.MB_SLAM_R, 26, 0, 0)
	put(s, 0, c + Vector2(0, 150))
	run(s, 0.4)
	ok(m.dive > 10.0 and m.coils[0] > 0.0 and heard("mzap") == 1, "Dụ tay đập vào trụ điện: Boss phải lặn")
	ok(s.zs.is_empty(), "Điện giật chết quái quanh trụ")
	var left := m.dive
	m.blow(s, c, 0.1, Tuning.MB_SLAM_R, 26, 0, 1)
	run(s, 0.3)
	ok(m.dive < left, "Trụ đang nạp điện thì không giật được nữa")
	var r := s.arena.spots_of(Arena.RELIC)
	put(s, 0, r[0] + Vector2(0, 18))
	for i in 4:
		s.ps[0].shocked = -99
		m.puzzle(s, s.ps[0], true, true)
	ok(m.steps[0] == 1, "Bốn nhịp quay tay đúng thì xong một phần ba di vật")
	m.puzzle(s, s.ps[0], false, true)
	ok(m.steps[0] == 1, "Di vật quay tay không nhận mini game khác")
	put(s, 0, r[1] + Vector2(0, 18))
	run(s, 1)
	put(s, 0, r[1] + Vector2(0, 18))
	m.puzzle(s, s.ps[0], false, true)
	put(s, 0, r[2] + Vector2(0, 18))
	run(s, 1)
	put(s, 0, r[2] + Vector2(0, 18))
	m.wire(s, s.ps[0], true)
	ok(m.steps == [1, 1, 1], "Ba di vật là ba mini game khác nhau %s" % [m.steps])
	m.dive = 0.05
	fresh(s)
	put(s, 0, s.arena.isles[0].get_center())
	put(s, 1, c + Vector2(0, 90))
	run(s, 0.2)
	for land: Rect2 in s.arena.isles:   # bị hất về đường ở đâu cũng không kẹt
		for x in range(int(land.position.x), int(land.end.x), 8):
			m._move(s, s.ps[1], Vector2(x, 336.0 if land.position.y < 320.0 else 400.0))
			var q := s.ps[1].pos
			ok_quiet(not s.arena.blocked(q.x, q.y, 7.0), "Kẹt khi bị hất về %s" % q)
	put(s, 1, c + Vector2(0, 90))
	ok(s.ps[0].hp < s.ps[0].max_hp and s.ps[0].state == Sim.NORMAL and s.ps[1].hp == s.ps[1].max_hp and m.isle(s, s.ps[0].pos) < 0, "Boss trở lại: ai còn trên bệ bị hất về đường, mất một phần máu")
	m.steps = [3, 3, 0]
	calm(s)
	run(s, 0.2)
	ok(m.rev == 1 and s.elites.size() == 1, "Xong hai di vật thì Kẻ Tái Sinh ra")
	m.steps = [3, 3, 3]
	m.cans = 3
	run(s, 0.2)
	ok(not m._gate, "Kẻ Tái Sinh còn sống thì cổng chưa mở")
	s.elites.clear()
	m.elite_dead(s, Vector2.ZERO)
	m.cans = 1
	run(s, 0.2)
	ok(not m._gate, "Thiếu một bình nhiên liệu thì cổng chưa mở")
	m.cans = 3
	run(s, 0.2)
	ok(m._gate and heard("mgate") == 1, "Đủ ba di vật và hai bình nhiên liệu thì cổng mở")
	for i in 2:
		put(s, i, Vector2(Arena.SEAL + 80.0, 360.0 + 10 * i))
	run(s, 0.2)
	ok(m.part == Mire.GUN and s.arena.tide == Arena.ISLAND, "Cả đội qua cổng thì sang giai đoạn 2")

func _attention() -> void:
	var s := fight(3, 1)
	var m: Mire = s.job
	var seen := {}
	s.ps[2].duty = 99.0
	for i in 300:
		s.ps[2].duty = 99.0
		var k := m.target(s).slot
		seen[k] = seen.get(k, 0) + 1
	ok(seen.get(2, 0) > 130, "Boss ưu tiên người đang làm mini game %s" % seen)
	m._heat[0] = 999.0
	m._attention(s, 0.01)
	ok(m.pull_t > 3.0 and m.target(s) == s.ps[0] and m.target(s) == s.ps[0], "Bắn nhiều thì kéo được sự chú ý")
	run(s, 4.2)
	m._heat[0] = 999.0
	m._attention(s, 0.01)
	ok(m.pull_t <= 0.0, "Chỉ kéo được một lúc, phải chờ mới kéo tiếp được")

func _anger() -> void:
	var s := fight(2, 3)
	var m: Mire = s.job
	m.act_t = 9999.0
	m.rev = 2
	var at := Arena.ISLE + Vector2(0, 90)
	put(s, 0, at)
	put(s, 1, at + Vector2(200, 0))
	m.blow(s, at, 0.5, 40.0, 10)
	run(s, 0.3)
	put(s, 0, at + Vector2(90, 0))
	run(s, 0.4)
	ok(is_equal_approx(m.rage, Tuning.RAGE_LEFT), "Kịp rời vùng báo đỏ thì Boss tức thêm %s" % m.rage)
	m.rage = 20.0
	put(s, 0, at)
	m.blow(s, at, 0.2, 40.0, 10)
	run(s, 0.4)
	ok(is_equal_approx(m.rage, 10.0), "Đánh trúng thì nó nguôi bớt")
	m.rage = 0.0
	fresh(s)
	put(s, 1, at + Vector2(5, 0))
	for p in s.ps:
		p.flags = Sim.F_ROLL
	var b := m.blow(s, at, 0.1, 40.0, 10)
	b.t = 0.01
	m._blows(s, 0.02)
	ok(m.rage <= Tuning.RAGE_CAP + 0.01 and m.rage >= Tuning.RAGE_ROLL, "Mỗi đòn chỉ cộng tối đa 15 cho cả đội %s" % m.rage)
	fresh(s)
	m.rage = 100.0
	put(s, 0, Arena.ISLE + Vector2(150, 90))
	put(s, 1, Arena.ISLE + Vector2(-150, 90))
	Dev.a["god"] = "1"
	run(s, 0.2)
	ok(m.fury > 0.0 and heard("mrage") == 1, "Thanh đầy thì Boss nổi điên")
	run(s, Tuning.MB_QUAKES * Tuning.MB_QUAKE_GAP + 0.5)
	ok(m.act == Mire.TIRED and heard("mspent") == 1, "Nổi điên xong thì kiệt sức")
	for i in 3:
		m.rage = 100.0
		run(s, 14)
	ok(m.raged == Tuning.RAGE_MAX, "Mỗi giai đoạn nổi điên tối đa hai lần")
	Dev.a.erase("god")

## Người thứ k đứng giữ đồng hồ who[k], những người khác đứng giữa đảo.
func _gauge(s: Sim, who: Array, ticks := 1200) -> void:
	var m: Mire = s.job
	for i in ticks:
		if m.sub != Mire.BUILD:
			break
		calm(s)
		s.zs.clear()
		for k in s.ps.size():
			put(s, k, s.arena.spots_of(Arena.MOUNT)[who[k]] + Vector2(0, 16) if k < who.size() else Arena.ISLE + Vector2(0, 90))
			s.ps[k].flags = Sim.F_USE if k < who.size() else 0
		s.step(1.0 / 60.0)

func _cannon() -> void:
	var s := fight(2, 1)
	var m: Mire = s.job
	var at := s.arena.spots_of(Arena.MOUNT)
	put(s, 0, at[0] + Vector2(0, 16))
	put(s, 1, Arena.ISLE + Vector2(0, 90))
	s.ps[0].flags = Sim.F_USE
	for i in 900:
		if m.mounts[0] >= 1.0:
			break
		calm(s)
		s.zs.clear()
		put(s, 0, at[0] + Vector2(0, 16))
		s.step(1.0 / 60.0)
	ok(m.mounts[0] >= 1.0 and heard("mfit") == 1, "Hàn xong bệ súng")
	s.ps[0].flags = 0
	put(s, 0, at[1] + Vector2(0, 16))
	for i in 2:
		run(s, 1)
		put(s, 0, at[1] + Vector2(0, 16))
		m.puzzle(s, s.ps[0], false, true)
	ok(m.mounts[1] >= 1.0, "Nối ống xong thì lắp được món thứ hai")
	s.zs.clear()
	run(s, 0.1)
	ok(m.rev == 1 and m.locked(s) and s.elites.size() == 1, "Xong hai món thì Kẻ Tái Sinh chặn món thứ ba")
	s.elites.clear()
	m.elite_dead(s, Vector2.ZERO)
	ok(not m.locked(s) and heard("mopen") == 1, "Hạ xong thì lắp tiếp được")
	s.ps[0].flags = Sim.F_USE
	calm(s)
	put(s, 0, at[2] + Vector2(0, 16))
	_gauge(s, [3])
	ok(m.sub == Mire.FIRE, "Đội 2 người: một người giữ một đồng hồ, cái nào cũng được, là lắp xong %s" % [m.mounts])
	var t := fight(3, 1)
	var w: Mire = t.job
	w.mounts = [1.0, 1.0, 0.0, 0.0]
	w.rev = 2
	_gauge(t, [2], 180)
	ok(w.mounts[2] == 0.0 and w.aux(t)[6] == 1, "Từ 3 người: một người giữ đồng hồ thì chưa đủ")
	_gauge(t, [2, 3])
	ok(w.sub == Mire.FIRE, "Từ 3 người: hai người giữ hai đồng hồ cùng lúc thì lắp xong %s" % [w.mounts])
	calm(s)
	for p in s.ps:
		p.flags = 0
	run(s, 0.2)
	ok(s.drops.values().filter(func(d: Array) -> bool: return d[0] == 5).size() == 2, "Bình nhiên liệu ở hai đầu đảo")
	s.ps[1].carry = true
	put(s, 1, Arena.ISLE + Vector2(0, 40))
	run(s, 0.1)
	ok(m.ammo == 3 and not s.ps[1].carry, "Nạp một bình được ba phát")
	put(s, 0, s.arena.spots_of(Arena.CANNON)[0] + Vector2(0, 22))
	m.ride(s, s.ps[0])
	ok(m.rider == 0, "Ngồi vào súng pháo")
	var spots := {}
	for r in 3:
		for i in 1200:
			if m.act == Mire.UP:
				break
			calm(s)
			s.step(1.0 / 60.0)
		spots[m.spot_i] = true
		m.gang = (m.at - Vector2(0, 46) - Mire.PIVOT).angle()
		s.ps[0].aim = m.gang
		m.reload = 0.0
		m.jam = 0.0
		m.ammo = maxi(m.ammo, 1)
		m.fire(s, s.ps[0])
		run(s, 0.9)
		if r == 0:
			ok(m.hits == 1 and heard("mbang") == 1, "Phát pháo trúng thì tính một lần")
	ok(m.sub == Mire.ASHORE and m.soft > 8.0 and m.takes() == 1.0, "Ba phát trúng: Boss gục lên bờ, bắn ăn trọn máu")
	ok(spots.size() > 1, "Boss trồi lên ở nhiều chỗ %s" % [spots.keys()])
	var d: float = m.dealt[1]
	m.soft = 0.0
	ok(m.takes() < 0.2, "Còn lớp nhầy thì đạn gần như không thủng")
	m.soft = 1.0
	m.wound(s, 50.0, 0)
	ok(m.dealt[1] >= d + 49.0, "Lúc choáng mất máu thật")

func _shells() -> void:
	var s := fight(2, 1)
	var m: Mire = s.job
	m.rev = 2
	m.sub = Mire.FIRE
	m._call_turtles(s)
	ok(m.turtles.size() == 3, "Hai người chơi có ba con rùa: %d" % m.turtles.size())
	ok(m.turtles.all(func(t: Mire.Turtle) -> bool: return s.arena.ground(t.pos) == Arena.WATER), "Rùa ở dưới nước")
	for t in m.turtles.duplicate():
		m._hit_turtle(s, t, 9999.0)
	ok(s.arena.floats.size() == 3 and heard("mflip") == 3, "Hạ rùa thì mai lật ngửa thành bè")
	ok(s.arena.ground(m.turtles[0].pos) != Arena.WATER, "Đứng được trên mai")
	put(s, 0, m.turtles[0].pos)
	put(s, 1, Arena.ISLE + Vector2(0, 80))
	for i in 1800:
		if m.sub == Mire.BROKEN:
			break
		calm(s)
		put(s, 0, m.turtles[0].pos)
		s.zs.clear()
		s.ps[1].tox = minf(s.ps[1].tox, 0.9)
		s.step(1.0 / 60.0)
	ok(s.ps[0].hp == s.ps[0].max_hp, "Đứng trên mai thì cú quét không trúng %d" % s.ps[0].hp)
	ok(s.ps[1].hp < s.ps[1].max_hp and heard("mwet") >= 1, "Đứng trên đảo thì trúng độc rất nặng")
	ok(m.sub == Mire.BROKEN and m.lap == 2, "Quét xong thì súng hỏng, phải sửa")
	fresh(s)
	put(s, 0, s.arena.spots_of(Arena.CANNON)[0] + Vector2(0, 22))
	run(s, 0.6)
	put(s, 0, s.arena.spots_of(Arena.CANNON)[0] + Vector2(0, 22))
	m.puzzle(s, s.ps[0], false, true)
	ok(m.sub == Mire.FIRE and heard("mfixed") == 1, "Sửa xong thì bắn tiếp được")
	m._call_turtles(s)
	m.turtles[0].st = Mire.FLIP
	m._floats(s)
	for i in 2:
		put(s, i, m.turtles[0].pos)
	run(s, 1)
	var two: float = 1.0 - m.turtles[0].left
	m.turtles[0].left = 1.0
	put(s, 1, Arena.ISLE + Vector2(0, 80))
	put(s, 0, m.turtles[0].pos)
	run(s, 1)
	ok(two > (1.0 - m.turtles[0].left) * 2.0, "Hai người đứng chung thì mai chìm nhanh hơn")
	m._swept(s)
	ok(m.part == Mire.DRY_UP and heard("mcrush") == 1, "Quét lần hai: súng bị bóp nát, sang giai đoạn 3")
	s = fight(1, 1)
	m = s.job
	m._call_turtles(s)
	ok(m.turtles.size() == 2, "Một người chơi có hai con rùa")

func _drain() -> void:
	var s := fight(2, 2)
	var m: Mire = s.job
	put(s, 0, Vector2(1200, 360))
	put(s, 1, Vector2(1240, 380))
	m._swipe_cd = 0.0
	run(s, 8)
	ok(heard("mswipe") == 0, "Hơn mười giây đầu Boss chưa quét tay")
	m.clock = 20.0
	run(s, 0.1)
	ok(m.sub == Mire.RUBBLE, "Sau đó mới có việc phá tường")
	var w := m.wall
	for i in w:
		m.swipe = 0
		m._swipe_cd = 9999.0
		put(s, 0, Vector2(1200, Arena.RUBBLE.y - 20.0))
		put(s, 1, Vector2(1200, Arena.RUBBLE.y - 10.0))
		m._start_swipe(s)
		run(s, 4)
		fresh(s)
	ok(m.sub == Mire.CARRY, "Dụ tay quét trúng tường đủ số lần thì tường vỡ (cần %d)" % w)
	ok(w >= 2, "Phải dụ ít nhất hai lần")
	m.swipe = 0
	calm(s)
	m.rev = 2
	for i in 2:
		put(s, i, m.shaft + Vector2(-10 + 20 * i, 0))
		m.lift(s, s.ps[i])
	ok(m.team.size() == 2, "Hai người cùng khiêng được")
	m.blow(s, s.ps[0].pos, 0.05, 20.0, 10)
	put(s, 1, s.ps[0].pos + Vector2(40, 0))
	run(s, 0.2)
	ok(m.team.size() == 1 and not s.ps[0].carry, "Đang khiêng mà trúng đòn thì tuột tay")
	fresh(s)
	var to := s.arena.spots_of(Arena.DRAIN)[0]
	m.shaft = to + Vector2(0, 40)
	put(s, 1, to + Vector2(0, 36))
	run(s, 0.1)
	ok(m.sub == Mire.TURN and heard("mseat") == 1, "Mang tới nơi thì lắp vào")
	put(s, 1, to + Vector2(-90, 0))
	for i in 12:
		if m.sub == Mire.TURN:
			put(s, 0, to + Vector2(-14, 20))
			s.ps[0].shocked = -99
			m.puzzle(s, s.ps[0], true, true)
	ok(m.sub == Mire.RUN and heard("mdrain") == 1, "Đội 2 người: một người quay đúng nhịp thì nước rút")
	var t := fight(3, 2)
	var v: Mire = t.job
	v.sub = Mire.TURN
	put(t, 0, to + Vector2(-14, 20))
	v.puzzle(t, t.ps[0], true, true)
	var one := v.wind
	put(t, 1, to + Vector2(14, 20))
	v.puzzle(t, t.ps[1], true, true)
	ok(one > 0.0 and v.wind - one > one * 2.0, "Từ 3 người: hai người cùng quay thì mới nhanh")
	calm(s)
	m.swipe = 0
	m._valve_cd = 9999.0
	for k in 2:
		put(s, k, Vector2(1240, 380 + 20 * k))
	var a := m.takes()
	run(s, s.by_team(Tuning.MB_DRAIN) * 0.6)
	ok(m.takes() > a, "Nước rút tới đâu lớp nhầy mỏng tới đó")
	m.blow(s, to, 0.05, 50.0, 10, 0, 0, "valve")
	run(s, 0.2)
	var k0 := m.drain
	run(s, 2)
	ok(m.halted and m.drain == k0, "Tay đập trúng van thì nước ngừng rút")
	put(s, 0, to + Vector2(0, 20))
	s.ps[0].flags = Sim.F_USE
	run(s, 2.2)
	ok(not m.halted, "Giữ phím ở van để mở lại")
	s.ps[0].flags = 0
	for i in 6000:
		if m.part != Mire.DRY_UP:
			break
		calm(s)
		m._valve_cd = 999.0
		s.step(1.0 / 60.0)
	ok(m.part == Mire.BED and s.arena.bed and m.show_t > 3.0, "Cạn hồ thì sang giai đoạn 4")

func _lakebed() -> void:
	var s := fight(2, 3)
	var m: Mire = s.job
	m.rev = 2
	m.raged = 1
	for i in 2:
		put(s, i, m.at + Vector2(-60 + 120 * i, 150))
	run(s, 0.1)
	ok(m.takes() == 1.0, "Hồ cạn thì bắn ăn trọn máu")
	m.dealt[3] = m.last_pool(s) * 0.76
	m._calls = 1
	m.dealt[3] = 0.0
	m.wound(s, 1e6, 0)
	ok(m.life(s) > 0.09, "Bắn dồn cỡ nào cũng phải qua bão độc trước")
	run(s, 0.1)
	ok(m.sub == Mire.STORM and heard("mstorm") == 1, "Còn 25%% máu thì bão độc nổi lên")
	fresh(s)
	put(s, 0, m.safe_next)
	put(s, 1, m.safe_next)
	run(s, m._lead + 0.1)
	ok(s.ps[0].hp == s.ps[0].max_hp, "Có thời gian chạy tới vòng sạch trước khi bão tới")
	put(s, 1, m.safe + Vector2(0, 200) if m.safe.y < 400.0 else m.safe - Vector2(0, 200))
	run(s, 0.1)
	ok(s.ps[1].hp == s.ps[1].max_hp - Tuning.MB_VENOM and s.ps[0].hp == s.ps[0].max_hp, "Chạm độc tím là mất 20 máu ngay, người trong vòng thì không")
	run(s, 1)
	ok(s.ps[1].hp <= s.ps[1].max_hp - Tuning.MB_VENOM * 1.5 and s.ps[1].state == Sim.NORMAL, "Đứng lại thì mất thêm từng nhịp")
	var hp := m.life(s)
	m.wound(s, 500.0, 0)
	ok(m.life(s) == hp, "Trong bão thì không bắn chết được Boss")
	var spots := {}
	for i in 1500:
		if m.sub != Mire.STORM:
			break
		if m.safe != Vector2.ZERO:
			spots[m.safe] = true
		for k in 2:
			put(s, k, m.safe if m.safe != Vector2.ZERO else m.safe_next)
			s.ps[k].hp = 100
		s.step(1.0 / 60.0)
	ok(m.sub == Mire.FIGHT and spots.size() >= 3, "Vòng sạch đổi chỗ ít nhất ba lần rồi bão tan: %d" % spots.size())
	m.wound(s, 1e6, 0)
	fresh(s)
	run(s, 0.1)
	ok(m.sub == Mire.DYING and s.phase == Sim.PLAY and heard("mlast") == 1, "Hết máu thì gục xuống, chờ phát cuối")
	var b := Sim.B.new()
	b.pos = m.at - Vector2(0, 40)
	b.slot = 0
	b.vel = Vector2(100, 0)
	m.shot(s, b)
	ok(m.sub == Mire.DYING, "Đạn bắn dồn lúc nó vừa gục chưa tính là phát cuối")
	run(s, Tuning.MB_KNOCK + 0.1)
	m.shot(s, b)
	ok(m.sub == Mire.BLOWN and heard("mburst") == 1, "Bắn phát cuối thì nổ tung")
	run(s, 6)
	ok(s.phase == Sim.WIN, "Rồi thắng trận")
	s = fight(2, 3)
	m = s.job
	m.raged = 1
	m.rev = 2
	m.stormed = true
	m.wound(s, 1e6, 0)
	Dev.a["god"] = "1"
	run(s, Tuning.MB_LAST + 6.0)
	Dev.a.erase("god")
	ok(s.phase == Sim.WIN, "Không ai bắn phát cuối thì nó tự nổ")

func _pack() -> void:
	for k in 4:
		var s := fight(4, k)
		Net.sim = s
		ok_quiet(s.job.pack().size() < 400, "Gói trạng thái gọn: %d" % s.job.pack().size())
		Dev.a["god"] = "1"
		run(s, 20)
		ok_quiet(s.job.pack().size() < 400 and s.phase == Sim.PLAY, "Chạy 20 giây ở giai đoạn %d không lỗi" % (k + 1))
		Dev.a.erase("god")
	ok(true, "Gói trạng thái gọn ở cả bốn giai đoạn")
	var whole := 0.0
	for x: float in Tuning.MB_SHARE:
		whole += x
	ok(is_equal_approx(whole, 1.0), "Bốn giai đoạn cộng lại đủ thanh máu")
