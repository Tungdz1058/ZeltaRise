class_name MireBot
## Người chơi máy trong trận The Mireborn, chỉ để kiểm tra game. Xem bot.gd.
## Trả về chỗ cần tới. o.stop = true là đang làm việc, đứng yên.

static func _able(b: Bot) -> Array:
	return b.g.actors.values().filter(func(a: Actor) -> bool: return a.on and a.state == Sim.NORMAL)

## Mình đứng thứ mấy trong những người còn đứng.
static func _seat(b: Bot) -> int:
	return _able(b).filter(func(a: Actor) -> bool: return a.slot < Net.my_slot).size()

## Bảng mini game đang mở mà phải bỏ chạy ngay.
static func leave(b: Bot) -> bool:
	var m := b.g.mire
	return m.part == Mire.ROAD and m.dive > 0.0 and m.dive < 3.6 and b.g.arena.isles.any(func(r: Rect2) -> bool: return r.grow(8.0).has_point(b.g.pos)) \
		or m.part == Mire.GUN and m.sub == Mire.SWEEP

static func urgent(b: Bot) -> bool:
	var m := b.g.mire
	return b.g.phase == Sim.PLAY and not m.showing() and (m.part == Mire.GUN and (m.sub == Mire.SWEEP or m.sub == Mire.SHELLS and m.hunt <= 2.5) or m.part == Mire.BED and m.sub == Mire.STORM)

static func plan(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var m := g.mire
	if m.showing():
		o.stop = true
		return Vector2.INF
	SwampBot._burn_tar(b, o)
	var prey := m.prey()
	if prey != Vector2.INF and m.takes > 20 or prey != Vector2.INF and (m.hands[0][0] == 2 or m.hands[1][0] == 2 or m.swipe == 3):
		pass
	else:
		prey = Vector2.INF
	if prey != Vector2.INF and (near_d > 85.0 or m.takes > 90) and prey.distance_to(g.pos) < b._range() and not m.mounted() and not g.mine().marks & Skills.M_CARRY:
		o.gun = b._best_gun(prey.distance_to(g.pos), true)
		o.aim = (prey - g.pos).angle() + b._err * 0.35
		o.shoot = m.takes > 60 or b._t % 200 < 120
		if m.takes > 90 and prey.distance_to(g.pos) < 150.0 and prey.distance_to(g.pos) > 70.0:
			o.nade = g.my_bank()[2] > 0 and b._t % 60 == 0
	var body := _bodies(b, near_d)
	if body != Vector2.INF and body.distance_to(g.pos) < 20.0 and b._calm():
		o.use = true
		o.stop = true
		return Vector2.INF
	if body != Vector2.INF:
		return body
	match m.part:
		Mire.ROAD:
			return _road(b, o, near_d)
		Mire.GUN:
			return _gun(b, o, near_d)
		Mire.DRY_UP:
			return _dry(b, o, near_d)
	return _bed(b, o, near_d)

## Kéo người đã bị loại dậy khi đang vắng quái và còn Medkit.
static func _bodies(b: Bot, near_d: float) -> Vector2:
	var g := b.g
	if g.mine().medkits < 1 or near_d < 60.0 or g.mire.wash > 0 or g.mire.sub == Mire.SWEEP and g.mire.part == Mire.GUN:
		return Vector2.INF
	for a: Actor in g.actors.values():
		if not a.me and a.on and a.state == Sim.OUT and b._mine_to_do(a.position):
			return a.position
	return Vector2.INF

## Tay Boss sắp đập đúng chỗ mình đứng.
static func _slamming(b: Bot) -> bool:
	return b.g.warns.list.any(func(w: Array) -> bool: return not w[0] in [1, 6, 8] and w[2].x < 60.0 and b.g.pos.distance_to(w[1]) < w[2].x + 6.0)

static func _work(b: Bot, o: Dictionary, what: String, calm := true) -> bool:
	if b.g.use_target() == what and not _slamming(b) and (not calm or b._calm()):
		if what in ["mountweld", "rewind"]:
			o.use = true
		else:
			o.tap = b.every(0.25)
		o.stop = true
		return true
	return false

static func _wait(b: Bot, at: Vector2, r: float) -> Vector2:
	var v := at + Vector2.from_angle(TAU * Net.my_slot / 4.0 + b._clock * 0.4) * Vector2(r, r * 0.6)
	return v if not b.g.arena.blocked(v.x, v.y, 6.0) else at + Vector2(0, r * 0.6)

static func _road(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var m := g.mire
	var ar := g.arena
	if m.gate:
		return Vector2(1090 + Net.my_slot * 14, 360 + Net.my_slot * 8)
	var isle := -1
	for i in 3:
		if ar.isles[i].grow(8.0).has_point(g.pos):
			isle = i
	if isle >= 0 and m.dive < 3.4 + 0.4 * (Net.my_slot % 2):   # về đường kịp trước khi nó trở lại
		g.puzzle = null
		return Vector2(g.pos.x, 344.0 if g.pos.y < 320.0 else 392.0)
	for i in 2:
		if not m.cans & (1 << i) and b._mine_to_do(ar.cans[i]) and ar.cans[i].distance_to(g.pos) < 420.0 and near_d > 60.0:
			return ar.cans[i]
	var next := -1
	for i in 3:
		if m.steps[i] < Tuning.MB_STEPS and (next < 0 or m.steps[i] > m.steps[next]):
			next = i
	if next < 0:
		return ar.cans[0] if not m.cans & 1 else ar.cans[1]
	var spot := ar.spots_of(Arena.RELIC)[next]
	if m.dive > 5.0:
		if b._mine_to_do(spot) or isle == next:
			if _work(b, o, "relic", false):
				return Vector2.INF
			return b._beside(spot)
		return Vector2(spot.x - 20 + 26 * Net.my_slot, 344 if spot.y < 320 else 392)
	# dụ tay đập vào trụ: người đầu tiên đứng sát trụ đang sáng, những người khác đứng xa hơn
	var best := -1
	for i in 2:
		if m.coils[i] <= 0.0 and (best < 0 or ar.spots_of(Arena.COIL)[i].distance_to(spot) < ar.spots_of(Arena.COIL)[best].distance_to(spot)):
			best = i
	if best < 0:
		best = 0 if m.coils[0] < m.coils[1] else 1
	var c := ar.spots_of(Arena.COIL)[best]
	if m.dive <= 0.0 and m.coils[best] <= 0.0 and m.rev != 1:
		return c + Vector2(-20 + 13 * _seat(b), 18 if c.y < 360 else -16)
	return _wait(b, Vector2(spot.x, 368), 46.0)

static func _gun(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var m := g.mire
	var ar := g.arena
	var solo := m.alone()
	var one := not m.pair()
	var me := g.mine()
	var at := ar.spots_of(Arena.MOUNT)
	match m.sub:
		Mire.BUILD:
			if m.locked():
				return Vector2.INF if m.rev == 1 else _wait(b, Arena.ISLE + Vector2(0, 40), 60.0)
			for i in 2:
				if m.mounts[i] < 1.0 and b._mine_to_do(at[i]):
					_work(b, o, ["mountweld", "mountpipe"][i])
					return Vector2.INF if o.stop else b._beside(at[i])
			if m.mounts[0] >= 1.0 and m.mounts[1] >= 1.0:
				for i in [2, 3]:
					if one and i == 3 or m.mounts[i] >= 1.0:
						continue
					if solo or b._mine_to_do(at[i]) and not (i == 3 and b._mine_to_do(at[2])) or i == 3 and b._rank(at[2]) > 0 and b._rank(at[3]) == 0:
						_work(b, o, "gauge", near_d < 40.0)
						return Vector2.INF if o.stop else b._beside(at[i])
			return _wait(b, Arena.ISLE + Vector2(0, 30), 66.0)
		Mire.FIRE:
			if m.fury and not m.mounted():
				return Arena.ISLE + Vector2(-30 + 20 * Net.my_slot, 34)
			if m.mounted():
				_aim_gun(b, o)
				if m.ammo == 0 and m.reload <= 0.0 and (solo or b.every(3.0)):
					o.tap = solo and b.every(0.5) and near_d < 200.0 or solo and b.every(0.5)
				if me.hp < 35 and near_d < 60.0 and b.every(0.5):
					o.tap = true
				o.stop = true
				return Vector2.INF
			if me.marks & Skills.M_CARRY:
				return Arena.ISLE + Vector2(0, 34)
			var can := SwampBot._load(b)
			if m.ammo <= (0 if solo else 3) and can != Vector2.INF and SwampBot._carriers(b) == 0 and b._mine_to_do(can):
				if g.use_target() == "part":
					o.tap = b.every(0.25)
					o.stop = o.tap
				return can
			if m.ammo > 0 and m.rider < 0 and b._mine_to_do(Mire.SEAT):
				if g.use_target() == "ride" and near_d > 38.0:
					o.tap = b.every(0.3)
					o.stop = o.tap
				return Mire.SEAT
			return _wait(b, Arena.ISLE + Vector2(0, 36), 70.0)
		Mire.ASHORE:
			return Arena.ISLE + Vector2(-60 + 40 * Net.my_slot, -44)
		Mire.SHELLS, Mire.SWEEP:
			var swim := Vector2.INF
			for t: Array in m.turtles:
				if t[1] == Mire.SWIM and (swim == Vector2.INF or t[0].distance_to(g.pos) < swim.distance_to(g.pos)):
					swim = t[0]
			if swim != Vector2.INF and near_d > 60.0:
				o.aim = (swim - Vector2(0, 6) - g.pos).angle() + b._err * 0.3
				o.shoot = swim.distance_to(g.pos) < b._range()
			if m.sub == Mire.SHELLS and m.hunt > 2.5:
				return Arena.ISLE + (swim - Arena.ISLE).limit_length(100.0) if swim != Vector2.INF else _wait(b, Arena.ISLE, 60.0)
			return _raft(b, o)
	if b._mine_to_do(at[0].lerp(at[1], 0.5)) or b._mine_to_do(Mire.SEAT):
		_work(b, o, "gunfix")
		return Vector2.INF if o.stop else Mire.SEAT
	return _wait(b, Arena.ISLE + Vector2(0, 30), 66.0)

## Mai ở xa phải nhảy qua mai gần nên chỉ chọn khi hết chỗ.
static func _reach(b: Bot, t: Vector2, from: Vector2) -> float:
	var behind: bool = b.g.mire.turtles.any(func(x: Array) -> bool: return x[0] != t and x[0].distance_to(t) < 62.0 and x[0].distance_to(Arena.ISLE) < t.distance_to(Arena.ISLE))
	return from.distance_to(t) + (260.0 if behind else 0.0)

## Mỗi người chọn một mai rùa riêng: xếp theo thứ tự ô chơi để khỏi đứng chung.
static func _raft(b: Bot, o: Dictionary) -> Vector2:
	var g := b.g
	var free: Array = g.mire.turtles.filter(func(t: Array) -> bool: return t[1] == Mire.FLIP)
	if free.is_empty():
		return _wait(b, Arena.ISLE, 60.0)
	var who := _able(b)
	who.sort_custom(func(x: Actor, y: Actor) -> bool: return x.slot < y.slot)
	for a: Actor in who:   # lần lượt mỗi người nhận cái gần mình nhất còn trống
		var best: Array = free[0]
		for t: Array in free:
			if _reach(b, t[0], a.position) < _reach(b, best[0], a.position):
				best = t
		if a.me:
			if best[0].distance_to(g.pos) < 7.0:
				o.stop = true
				o.shoot = false
				return Vector2.INF
			o.raft = true
			return best[0]
		if free.size() > 1:
			free.erase(best)
	return Vector2.INF

static func _aim_gun(b: Bot, o: Dictionary) -> void:
	var m := b.g.mire
	var to := Vector2.INF
	for x: Array in m._bubbles:
		if x[1]:
			to = x[0]
	if m._up > 0.3:
		to = m.at
	if to == Vector2.INF:
		return
	var v := to - Vector2(0, 46) - Mire.PIVOT
	o.aim = v.angle() + b._err * 0.12
	o.shoot = m._up > 0.6 and absf(angle_difference(m._angle, v.angle())) < 0.09 and m.act in [Mire.UP, Mire.SPIT, Mire.TIRED]

## Hai bờ nối với đảo bằng hai dải đất hẹp ở giữa: đi vòng qua đó, đừng lội nước độc.
static func _cross(b: Bot, to: Vector2) -> Vector2:
	if to == Vector2.INF:
		return to
	var p := b.g.pos
	if p.distance_to(to) < 44.0:
		return to
	if to.x >= 1112.0 and to.x < 1240.0 or to.x > 1500.0 and to.x <= 1612.0:   # đích nằm ngay trên dải đất
		var gate := 1085.0 if p.x < 1112.0 else 1256.0 if p.x < 1368.0 else 1484.0 if p.x < 1612.0 else 1640.0
		var there := absf(p.y - 360.0) < 26.0
		return to if there else Vector2(gate, 360)
	var left := to.x < 1112.0
	var right := to.x > 1612.0
	if p.x < 1112.0 and not left and absf(p.y - 360.0) > 14.0:
		return Vector2(1085, 360)
	if p.x < 1240.0 and not left:
		return Vector2(1262, 360)
	if p.x > 1612.0 and not right and absf(p.y - 360.0) > 14.0:
		return Vector2(1640, 360)
	if p.x > 1500.0 and not right:
		return Vector2(1476, 360)
	if left and p.x >= 1112.0 and p.x < 1300.0 and absf(p.y - 360.0) > 14.0 or left and p.x >= 1300.0:
		return Vector2(1256, 362)
	if right and p.x <= 1612.0 and p.x > 1440.0 and absf(p.y - 360.0) > 14.0 or right and p.x <= 1440.0:
		return Vector2(1484, 362)
	return to if not (left and p.x >= 1112.0 or right and p.x <= 1612.0) else Vector2(1085 if left else 1640, 360)

static func _dry(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	return _cross(b, _dry_to(b, o, near_d))

static func _dry_to(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var m := g.mire
	var solo := m.alone()
	var me := g.mine()
	var to := g.arena.spots_of(Arena.DRAIN)[0]
	if m.sub != Mire.CARRY and me.marks & Skills.M_CARRY:
		return to
	match m.sub:
		Mire.QUIET:
			return _wait(b, Arena.ISLE + Vector2(0, 40), 60.0)
		Mire.RUBBLE:
			return Arena.RUBBLE + Vector2(66 + 12 * _seat(b), -26 + 12 * _seat(b))
		Mire.CARRY:
			if me.marks & Skills.M_CARRY:
				if m.rev == 1:   # Kẻ Tái Sinh ra thì bỏ xuống mà đánh
					o.tap = b.every(0.3)
					return Vector2.INF
				if m.team < 2 and not solo:   # một mình ôm trụ thì chậm: sắp bị đập thì bỏ xuống
					o.tap = _slamming(b)
					return g.pos
				return to + Vector2(-14 - 14 * (Net.my_slot % 2), 16)
			if m.team < (1 if solo else 2) and m.rev != 1 and (b._rank(m.shaft) < 2) and (near_d > 50.0 or m.team > 0):
				var pals := _able(b).filter(func(a: Actor) -> bool: return a.position.distance_to(m.shaft) < 46.0).size()
				if g.use_target() == "shaft" and not _slamming(b) and (pals > 1 or solo or m.team > 0):
					o.tap = b.every(0.3)
					o.stop = o.tap
				return m.shaft + Vector2(-10 + 20 * b._rank(m.shaft), 6)
			if m.rev == 1:
				return Vector2.INF
			return m.shaft + Vector2(0, -50 if Net.my_slot % 2 else 50)
		Mire.TURN:
			if b._rank(to) < (2 if m.pair() else 1):
				_work(b, o, "wind", near_d < 44.0)
				return Vector2.INF if o.stop else to + Vector2(-12 + 24 * mini(1, b._rank(to)), 16)
			return Vector2.INF if m.rev == 1 else _wait(b, to + Vector2(-20, 10), 60.0)
	if m.halted and b._mine_to_do(to):
		_work(b, o, "rewind")
		return Vector2.INF if o.stop else to + Vector2(0, 16)
	return to + Vector2(-86 - 20 * Net.my_slot, -40 + 32 * Net.my_slot)

static func _bed(b: Bot, _o: Dictionary, _near_d: float) -> Vector2:
	var g := b.g
	var m := g.mire
	if m.sub == Mire.STORM:
		var r: float = Tuning.MB_SAFE_R[clampi(g.online() - 1, 0, 3)]
		var to := m.safe_next if m.safe_next != Vector2.ZERO else m.safe
		return to + Vector2.from_angle(TAU * Net.my_slot / 4.0) * r * 0.35
	if m.rev == 1:
		return Vector2.INF
	var v := g.pos - m.at
	var far := clampf(b._range() * 0.7, 125.0, 185.0)
	for k in 9:   # vòng quanh nó ở phía còn rộng, đừng để bị dồn vào góc
		for side: float in [1.0, -1.0]:
			var to := m.at + v.normalized().rotated((0.35 + 0.35 * k) * side) * far
			if Rect2(1040, 130, 660, 450).has_point(to):
				return to
	return Arena.ISLE

## Chỗ này nguy hiểm thêm bao nhiêu vì cơ chế của trận.
static func risk(b: Bot, p: Vector2) -> float:
	var g := b.g
	var m := g.mire
	var n := 0.0
	if g.arena.flood and g.arena.ground(p) == Arena.WATER:
		var cross: bool = m.part == Mire.ROAD and g.arena.isles.any(func(r: Rect2) -> bool: return b.goal != Vector2.INF and r.grow(20.0).has_point(b.goal) or r.grow(40.0).has_point(g.pos))
		n += (0.45 if cross else 2.4) if g.arena.ground(g.pos) != Arena.WATER else 0.3 if m.part == Mire.ROAD else 0.7
	if m.swipe == 2 and absf(p.y - m.swipe_at.y) < 44.0 and (p.x - m.swipe_at.x) * m._dir > -10.0 and absf(p.x - m.swipe_at.x) < 90.0:
		n += 0.4
	if m.swipe in [1, 2] and absf(p.y - m.swipe_at.y) < 48.0 and (p.x - (Arena.ISLE.x if m.swipe == 1 else m.swipe_at.x)) * m._dir > -14.0:   # ra khỏi làn sắp bị quét
		n += 1.3 * (1.0 - absf(p.y - m.swipe_at.y) / 90.0)
	if m.part == Mire.BED:
		n += (0.8 if m.sub == Mire.STORM else 2.5) * maxf(0.0, 100.0 - p.distance_to(m.at)) / 100.0
		if m.sub == Mire.STORM:
			var r: float = Tuning.MB_SAFE_R[clampi(g.online() - 1, 0, 3)] - 10.0
			var ok := m.safe != Vector2.ZERO and p.distance_to(m.safe) < r or m.safe_next != Vector2.ZERO and p.distance_to(m.safe_next) < r
			n += 0.0 if ok else 3.0
	return n

## Cánh tay quét ngang sắp tới người: lướt ngược chiều để xuyên qua.
static func swipe_roll(b: Bot) -> Vector2:
	var m := b.g.mire
	if m.swipe != 2 or absf(b.g.pos.y - m.swipe_at.y) > 46.0:
		return Vector2.ZERO
	var gap := (b.g.pos.x - m.swipe_at.x) * m._dir
	return Vector2(-m._dir, 0) if gap > 6.0 and gap < 74.0 else Vector2.ZERO
