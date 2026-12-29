class_name SwampBot
## Phần nhiệm vụ khu vực 2 của người chơi máy, chỉ để kiểm tra game. Xem bot.gd.
## Trả về chỗ cần tới. Đặt o.stop = true khi đang làm việc, không được đi đâu nữa.

static func plan(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	if b.g.mire:
		return MireBot.plan(b, o, near_d)
	if b._good and near_d > 105.0:
		_burn_boss(b, o)
	_burn_tar(b, o)
	var fog: Array = b.g.swamp.fog
	if fog.size() > 0:   # khói nuốt phòng: vào vòng sạch đã
		return fog[0] + Vector2.from_angle(TAU * Net.my_slot / 4.0 + b._clock * 0.6) * 38.0
	var lure := _lure(b)
	if lure != Vector2.INF:
		return lure
	match b.g.round_no:
		6:
			return _filters(b, o, near_d)
		7:
			return _boat(b, o)
		8:
			return _bog(b, o, near_d)
		9:
			return _station(b, o, near_d)
	return Vector2.INF

static func _aim_at(b: Bot, o: Dictionary, at: Vector2) -> void:
	o.aim = (at - b.g.pos).angle() + b._err * 0.4
	o.shoot = true

## Bắn thùng dầu thì đồng đội phải đứng xa.
static func _keg_at(b: Bot, o: Dictionary, p: Vector2) -> void:
	if b.g.actors.values().all(func(a: Actor) -> bool: return a.me or a.state != Sim.NORMAL or a.position.distance_to(p) > Tuning.BOOM_RADIUS + 12.0):
		_aim_at(b, o, p - Vector2(0, 6))

static func _team(b: Bot) -> Vector2:
	var m := Vector2.ZERO
	var n := 0
	for a: Actor in b.g.actors.values():
		if a.on and a.state == Sim.NORMAL:
			m += a.position
			n += 1
	return m / maxi(1, n)

static func _together(b: Bot, at: Vector2, r: float) -> bool:
	return b.g.actors.values().all(func(a: Actor) -> bool: return not a.on or a.state != Sim.NORMAL or a.position.distance_to(at) < r)

static func _load(b: Bot) -> Vector2:
	var best := Vector2.INF
	for s: Sprite2D in b.g.drops.values():
		if s.frame == 5 and (best == Vector2.INF or s.position.distance_to(b.g.pos) < best.distance_to(b.g.pos)):
			best = s.position
	return best

static func _carrier(b: Bot) -> Actor:
	for a: Actor in b.g.actors.values():
		if a.on and a.marks & Skills.M_CARRY:
			return a
	return null

static func _carriers(b: Bot) -> int:
	return b.g.actors.values().filter(func(a: Actor) -> bool: return a.on and a.marks & Skills.M_CARRY).size()

## Đi vòng quanh một chỗ, mỗi người một phía.
static func _around(b: Bot, at: Vector2, r: float) -> Vector2:
	for k in 8:
		var v := at + Vector2.from_angle(TAU * Net.my_slot / 4.0 + b._clock * 0.5 + k * 0.8) * r
		if not b.g.arena.blocked(v.x, v.y, 6.0) and b.g.arena.sees(b._beside(at), v):
			return v
	return b._beside(at)

static func _filters(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var a := g.aux
	var ar := g.arena
	var sink := ar.spots_of(Arena.PURIFIER)[0]
	var me := g.mine()
	if a[2] >> 4 == Marsh.PURGE:
		if a[4] > 0 and b._mine_to_do(sink):
			o.tap = g.use_target() == "unclog" and (b._calm() or near_d > 44.0 and g.mine().hp > 30) and b.every(0.20)
			o.stop = o.tap
			return b._beside(sink)
		return _around(b, sink, 52.0)
	var here := (a[0] >> 4) - 1
	if here < 0:
		var best := -1
		for k in 3:
			if not a[2] & (1 << k) and (best < 0 or _team(b).distance_to(ar.spots_of(Arena.LOCKER)[k]) < _team(b).distance_to(ar.spots_of(Arena.LOCKER)[best])):
				best = k
		if best < 0:
			return Vector2.INF
		var at := ar.spots_of(Arena.LOCKER)[best]
		if g.use_target() == "locker" and b._mine_to_do(at) and near_d > 52.0 and _together(b, at, 230.0):
			o.tap = b.every(0.33)
			o.stop = o.tap
		return b._beside(at) if b._mine_to_do(at) else _around(b, ar.hatches[best][0].map(func(c: int) -> Vector2: return ar.cell_pos(c))[1] + Vector2(0, 24 if best == 0 else -24), 22.0)
	if a[2] & 8:
		if me.marks & Skills.M_CARRY:
			if g.swamp.events[here] == Marsh.LEAK and me.tox > 0.68 or g.online() == 1 and near_d < 85.0 and g.aux[7] >= 0:
				o.tap = b.every(0.42)
				o.stop = o.tap
			return b._beside(sink)
		var at := _load(b)
		if g.online() == 1 and near_d < 120.0:  # một mình thì dọn quanh rồi mới ôm
			return Vector2.INF
		if at != Vector2.INF and (b._mine_to_do(at) and me.tox < 0.45 or b._rank(at) == 1 and me.tox < 0.2):
			o.tap = g.use_target() == "part" and b.every(0.25)
			o.stop = o.tap
			return at
		var c := _carrier(b)
		return c.position + (sink - c.position).limit_length(45.0) if c else Vector2.INF
	var at := ar.spots_of(Arena.LOCKER)[here]
	match g.swamp.events[here]:
		Marsh.BURST:
			return _around(b, at, minf(34.0, a[5] - 16.0))
		Marsh.SHUT:
			var inside := Rect2(Vector2(ar.rooms[here].position) * 16.0, Vector2(ar.rooms[here].size) * 16.0).has_point(g.pos)
			var crank := ar.spots_of(Arena.CRANK)[here]
			if not inside:
				o.tap = g.use_target() == "crank" and b._calm() and b.every(0.20) and b._mine_to_do(crank)
				o.stop = o.tap
				return b._beside(crank) if b._mine_to_do(crank) else _around(b, crank, 40.0)
			return Vector2.INF
		Marsh.ROOT:
			var pod := Vector2.INF
			for x: Array in g.swamp.props.values():
				if x[0] == Hazard.POD and ar.sees(g.pos, x[1].position) and (pod == Vector2.INF or x[1].position.distance_to(g.pos) < pod.distance_to(g.pos)):
					pod = x[1].position
			if pod != Vector2.INF and near_d > 75.0 and (g.online() == 1 or not b._mine_to_do(at)):
				_aim_at(b, o, pod + Vector2(0, -6))
			elif g.use_target() == "root" and b._calm() and b._mine_to_do(at) and (g.online() > 1 or g.swamp._pods() == 0):
				o.use = true
				o.stop = true
			return b._beside(at)
	return b._beside(at)

## Kẻ Bọc Nhựa: bắn thùng dầu khi nó tới sát, hoặc phun lửa, ném lựu đạn lửa.
static func _burn_tar(b: Bot, o: Dictionary) -> void:
	var g := b.g
	for v: Game.ZV in g.zv.values():
		if v.kind != 10 or v.burn or not g.arena.sees(g.pos, v.node.position):
			continue
		var at := v.node.position
		var d := at.distance_to(g.pos)
		for x: Array in g.swamp.props.values():
			var p: Vector2 = x[1].position
			if x[0] == Hazard.BARREL and p.distance_to(at) < 40.0 and p.distance_to(g.pos) > 62.0 and p.distance_to(g.pos) < b._range() and g.arena.sees(g.pos, p):
				return _keg_at(b, o, p)
		if Items.FLAME in g.guns and d < 80.0:
			o.gun = g.guns.find(Items.FLAME)
			_aim_at(b, o, at)
		elif g.my_bank()[2] > 0 and absf(d - 120.0) < 20.0 and b._t % 60 < 3 and b._mine_to_do(at):
			o.aim = (at - g.pos).angle()
			o.nade = true

## Dụ Kẻ Bọc Nhựa đi ngang thùng dầu: đứng ở phía bên kia thùng.
static func _lure(b: Bot) -> Vector2:
	var g := b.g
	if g.mine().marks & Skills.M_CARRY or fmod(b._clock, 24.0) > 12.0:   # dụ mãi không xong thì làm việc khác
		return Vector2.INF
	for v: Game.ZV in g.zv.values():
		var at := v.node.position
		if v.kind != 10 or v.burn or at.distance_to(g.pos) > 150.0 or not b._mine_to_do(at):
			continue
		var best := Vector2.INF
		for x: Array in g.swamp.props.values():
			var p: Vector2 = x[1].position
			if x[0] != Hazard.BARREL or b._lamp != Vector2.INF and b._lamp.distance_to(p) > 40.0 or p.distance_to(g.pos) > 230.0 or absf(angle_difference((p - g.pos).angle(), (at - g.pos).angle())) < 0.9 or best != Vector2.INF and p.distance_to(at) > best.distance_to(at):
				continue
			best = p
		if best == Vector2.INF:
			continue
		for k: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
			var to := best + (best - at).normalized().rotated(k) * 78.0
			if not g.arena.blocked(to.x, to.y, 6.0) and g.arena.sees(best, to):
				return to
	return Vector2.INF

static func _boat(b: Bot, o: Dictionary) -> Vector2:
	var g := b.g
	var a := g.aux
	var ar := g.arena
	var post := ar.gen_at + Vector2.from_angle(TAU * Net.my_slot / 4.0 + 0.6 + sin(b._clock * 0.4) * 0.6) * Vector2(34, 15)
	if a[6] == Marsh.PLUG and b._mine_to_do(ar.gen_at):
		o.use = g.use_target() == "plug" and b._calm()
		o.stop = o.use
		return post
	if a[6] == Marsh.GATE:
		var dock := a[0] & 15
		var at: Array = [ar.spots_of(Arena.WHEEL)[(dock - 1) * 2], ar.spots_of(Arena.WHEEL)[(dock - 1) * 2 + 1]]
		var k := 0 if at[0].distance_to(g.pos) < at[1].distance_to(g.pos) else 1
		var mine := b._mine_to_do(at[0]) or b._mine_to_do(at[1])
		if dock == 1 and g.online() >= Tuning.WHEEL_BOTH:
			var first := _nearest(b, at[0])
			var second := -1
			var d := 1e9
			for x: Actor in g.actors.values():
				if x.on and x.state == Sim.NORMAL and x.slot != first and x.position.distance_to(at[1]) < d:
					d = x.position.distance_to(at[1])
					second = x.slot
			mine = Net.my_slot in [first, second]
			k = 0 if Net.my_slot == first else 1
		elif g.online() > 1:   # người gần nhất ra một bệ, còn lại giữ thuyền
			mine = _nearest(b, at[0]) == Net.my_slot
			k = 0
		if mine and (g.gen.frac > 0.25 or g.online() > 1):
			o.tap = g.use_target() == "wheel" and b._calm() and b.every(0.20)
			o.stop = o.tap
			return b._beside(at[k])
	if g.use_target() == "patch" and g.gen.frac < 0.85 and b._calm() and b._mine_to_do(ar.gen_at):
		o.use = true
		o.stop = true
	return post

static func _nearest(b: Bot, at: Vector2) -> int:
	var best := -1
	var d := 1e9
	for x: Actor in b.g.actors.values():
		if x.on and x.state == Sim.NORMAL and x.position.distance_to(at) < d:
			d = x.position.distance_to(at)
			best = x.slot
	return best

static func _nest(b: Bot) -> int:
	var c := _carrier(b)
	var from := c.position if c else _team(b)
	var best := -1
	for k in 3:
		if b.g.aux[k] == 255:
			continue
		var d := from.distance_to(b.g.arena.nests[k]) - b.g.aux[k] * 3.0  # đang đốt dở thì làm cho xong
		if best < 0 or d < from.distance_to(b.g.arena.nests[best]) - b.g.aux[best] * 3.0:
			best = k
	return best

static func _bog(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var ar := g.arena
	var k := _nest(b)
	if k < 0:
		if me_carries(b):   # hết ổ thì bỏ thùng xuống mà đánh
			o.tap = b.every(0.33)
			o.stop = o.tap
		return Vector2.INF
	var at := ar.nests[k]
	var me := g.mine()
	if me.marks & Skills.M_CARRY:
		if near_d < (95.0 if g.online() == 1 else 62.0) and at.distance_to(g.pos) > 60.0 or _carriers(b) > 1 and _carrier(b) != me:  # ôm thùng thì không bắn được: đặt xuống dọn quái đã
			o.tap = b.every(0.33)
			o.stop = o.tap
		return at + Vector2(0, 30)
	if g.aux[5] & (1 << k):   # ổ khép vỏ: bắn mắt nhầy
		var eye := Vector2.INF
		for x: Array in g.swamp.props.values():
			var p: Vector2 = x[1].position
			if x[0] == Hazard.EYE and p.distance_to(at) < 60.0 and (eye == Vector2.INF or p.distance_to(g.pos) < eye.distance_to(g.pos)):
				eye = p
		if eye != Vector2.INF:
			if ar.sees(g.pos, eye) and eye.distance_to(g.pos) < b._range() * 0.8 and near_d > 50.0:
				_aim_at(b, o, eye - Vector2(0, 6))
			return at + (eye - at).normalized() * 105.0
	if Items.FLAME in g.guns and g.mags[g.guns.find(Items.FLAME)] + g.spare(Items.FLAME) > 5 and at.distance_to(g.pos) < 130.0:
		if at.distance_to(g.pos) < 80.0 and near_d > 60.0:
			o.gun = g.guns.find(Items.FLAME)
			_aim_at(b, o, at)
		return at + (g.pos - at).normalized() * 62.0
	if g.my_bank()[2] > 0 and absf(at.distance_to(g.pos) - 120.0) < 16.0 and ar.sees(g.pos, at) and b._t % 90 < 3 and not g.aux[3] & (1 << k):
		o.aim = (at - g.pos).angle()
		o.nade = true
		return at + (g.pos - at).normalized() * 120.0
	for x: Array in g.swamp.props.values():
		var p: Vector2 = x[1].position - Vector2(0, 6)
		if x[0] == Hazard.BARREL and p.distance_to(at) < 40.0:
			if p.distance_to(g.pos) < 72.0:
				return g.pos + (g.pos - p).normalized() * 60.0
			if ar.sees(g.pos, p) and p.distance_to(g.pos) < b._range() and near_d > 60.0:
				if not g.aux[3] & (1 << k) or b._t % 400 < 60:  # đang cháy thì để dành thùng này
					_keg_at(b, o, p + Vector2(0, 6))
			return p + (g.pos - p).normalized() * 100.0
	var keg := _load(b)
	if keg != Vector2.INF and _carrier(b) == null and b._mine_to_do(keg):
		if near_d < (85.0 if g.online() == 1 else 100.0):  # dọn quanh rồi mới ôm
			return keg if keg.distance_to(g.pos) > 90.0 else Vector2.INF
		o.tap = g.use_target() == "part" and b.every(0.25) and near_d > 50.0
		o.stop = o.tap
		return keg
	var c := _carrier(b)
	if c:
		return c.position + (at - c.position).limit_length(40.0)
	return at + (g.pos - at).normalized() * 105.0

static func _station(b: Bot, o: Dictionary, near_d: float) -> Vector2:
	var g := b.g
	var ar := g.arena
	if g.aux[4] & 15 >= Tuning.PYLONS:
		return Vector2.INF
	var c := _carrier(b)
	var from := c.position if c else g.pos
	var best := -1
	for k in g.swamp.live.size():
		if g.aux[k] < 255 and (best < 0 or from.distance_to(ar.spots_of(Arena.PYLON)[g.swamp.live[k]]) - g.aux[k] * 3 < from.distance_to(ar.spots_of(Arena.PYLON)[g.swamp.live[best]]) - g.aux[best] * 3):
			best = k
	if best < 0:
		return Vector2.INF
	var at := ar.spots_of(Arena.PYLON)[g.swamp.live[best]]
	if c == null:
		var lamp := _load(b)
		if lamp != Vector2.INF and g.online() > 1 and near_d < 92.0:   # đèn đang ở dưới đất: quây quanh nó mà bắn cho sạch đã
			return _around(b, lamp, 30.0)
		if lamp != Vector2.INF and b._mine_to_do(lamp):
			o.tap = g.use_target() == "part" and b.every(0.25)
			o.stop = o.tap
			return lamp
		if lamp != Vector2.INF:
			return _around(b, lamp, 30.0)
	elif c.me and g.online() > 1 and near_d < 78.0 and g.use_target() == "putdown":   # ôm đèn thì không bắn được: đặt xuống đánh rồi đi tiếp
		o.tap = b.every(0.33)
		o.stop = o.tap
	var there := c == null or c.position.distance_to(at) < 75.0
	if c and not c.me and not there:
		return c.position + (at - c.position).limit_length(28.0) + Vector2.from_angle(Net.my_slot * 2.1) * 22.0
	for x: Array in g.swamp.props.values():   # trụ thứ hai: bắn hết túi bào tử đã
		if x[0] == Hazard.POD and x[1].position.distance_to(g.pos) < 160.0 and near_d > 60.0 and ar.sees(g.pos, x[1].position) and not (me_carries(b) and not g.free_hands()):
			_aim_at(b, o, x[1].position - Vector2(0, 6))
			return b._beside(at)
	match g.use_target():
		"wires":
			o.tap = b._mine_to_do(at) and near_d > 60.0 and b.every(0.25)
			o.stop = o.tap
		"turn":
			o.use = b._rank(at) < (2 if g.online() >= Tuning.HAND_BOTH else 1) and b._calm()
			o.stop = o.use
	var task: int = g.swamp.tasks[best]
	if task == Marsh.STAND or b._rank(at) > (1 if task == Marsh.HAND else 0):
		return _around(b, at, 34.0)
	return b._beside(at)

static func me_carries(b: Bot) -> bool:
	return b.g.mine().marks & Skills.M_CARRY != 0

## Đốt Kẻ Tái Sinh: lựu đạn lửa, súng phun lửa, hoặc thùng dầu nó đang đứng cạnh.
static func _burn_boss(b: Bot, o: Dictionary) -> void:
	var g := b.g
	for w: EliteView in g.elites.values():
		if not w is ReviverView or not (w.slimy or w.state == Reviver.LIE) or not g.arena.sees(g.pos, w.position):
			continue
		var d := w.position.distance_to(g.pos)
		for x: Array in g.swamp.props.values():
			if x[0] == Hazard.BARREL and x[1].position.distance_to(w.position) < 48.0 and x[1].position.distance_to(g.pos) > 80.0 and x[1].position.distance_to(g.pos) < b._range() and g.arena.sees(g.pos, x[1].position):
				return _keg_at(b, o, x[1].position)
		if Items.FLAME in g.guns and d < 85.0:
			o.gun = g.guns.find(Items.FLAME)
			_aim_at(b, o, w.position)
		elif g.my_bank()[2] > 0 and absf(d - 120.0) < 22.0 and b._t % 60 < 3 and b._mine_to_do(w.position):
			o.aim = (w.position - g.pos).angle()
			o.nade = true
