class_name Bot
## Người chơi máy, chỉ dùng để kiểm tra game (tham số --bot). Không có trong trận thật.
var g: Game
var goal := Vector2.ZERO    # chỉ để ghi nhật ký
var _flow := PackedInt32Array()
var _t := 0
var _flow_at := Vector2.INF
var _dodge := 0.0          # đếm theo thời gian trong game, để chạy nhanh vẫn né như thường
var _tap := 0.0
var _seen_notes := {}      # tầng hầm: những chỗ đã tới tìm
var _stay := 360 + randi() % 120   # ở phòng nghỉ bao lâu rồi mới lên thang máy
# --human: ngắm lệch, đổi mục tiêu chậm, chỉ bắn khi đủ gần, để đo độ khó sát với người thật hơn
var _human := Dev.has("human")
var _clumsy := maxf(1.0, Dev.num("human", 1.0))
var _seen: Game.ZV
var _lock := 0.0
var _err := 0.0
# --skilled: chơi như người khá. Có đón đầu, giữ khoảng cách, né theo phản xạ, vòng ra sau tinh anh, nhưng vẫn ngắm lệch và đôi khi né hụt.
var _good := Dev.has("skilled")
var _was := {}             # id zombie: [vị trí, vận tốc]
var _went := Vector2.ZERO
var _steer_t := 0.0
var _clock := 0.0
var _lamp := Vector2.INF   # phòng 4: đèn lọc của đội đang ở đâu
var _dt := 0.0
var _nerve := {}           # đòn đã thấy: có kịp né không

## Máu thấp thì dùng Medkit: bị vây thì lùi ra trước, đã bắt đầu thì làm cho xong.
var _mending := false
var _jam_at := Vector2.INF # kẹt góc: đứng quanh một chỗ từ lúc nào
var _left := {}             # món rơi đã bỏ qua vì không nhặt được
var _jam_t := 0.0
var _flee := 0.0           # còn lùi bao lâu nữa thì thôi, quay lại đánh
func wants_heal(o: Dictionary) -> bool:
	var me := g.mine()
	_flee = maxf(-6.0, _flee - g.get_process_delta_time())
	if not g.can_heal() or g.hooked >= 0 or me_pinned() or o.use or g.puzzle:
		_mending = false
		return false
	var near := 1e9
	var away := Vector2.ZERO
	var foes: Array = g.zv.values().map(func(v: Game.ZV) -> Array: return [v.node.position, 0.0])
	foes.append_array(g.elites.values().map(func(w: EliteView) -> Array: return [w.position, 35.0]))
	if g.boss:
		foes.append([g.boss.position, 45.0])
	for f: Array in foes:
		var d: float = maxf(1.0, f[0].distance_to(g.pos) - f[1])
		near = minf(near, d)
		if d < 150.0:
			away += (g.pos - f[0]).normalized() / d
	if _mending:
		_mending = near > 22.0 and me.hp <= me.max_hp * 0.85
	else:
		var low := me.hp <= maxf(me.max_hp * 0.5, 45.0)
		_mending = low and near > 58.0
		if low and not _mending and _good:  # chạy ra chỗ thoáng, tối đa 5 giây mỗi lần
			if _flee <= -6.0:
				_flee = 5.0
			if _flee > 0.0 and not o.dodge:
				o.move = _steer(away.normalized(), 44.0)
				o.shoot = o.shoot and near < 45.0
	if _mending and away != Vector2.ZERO and not o.dodge and _good:
		o.move = _steer(away.normalized(), 44.0)
	return _mending

## Đúng một lần sau mỗi t giây trong game, dù chạy nhanh hay chậm.
func every(t: float) -> bool:
	return fmod(_clock, t) < _dt

func think() -> Dictionary:
	_t += 1
	var dt := g.get_process_delta_time()
	_dodge -= dt * 120.0
	_tap += dt
	_clock += dt
	_dt = dt
	var mash := _tap > 0.14  # người thật bấm khoảng 7 lần mỗi giây
	if mash:
		_tap = 0.0
	var o := {"move": Vector2.ZERO, "aim": g.aim, "shoot": false, "dodge": false, "reload": false, "use": false, "tap": false, "skill": false, "nade": false, "gun": -1, "trap": -1}
	if me_pinned():
		o.tap = mash
		return o
	if g.hooked >= 0:
		o.tap = mash
		o.shoot = true
		return o
	if g.puzzle:
		if _danger() or g.mire and MireBot.leave(self):  # bỏ dở mini game để chạy, như người thật
			g.puzzle = null
			g._tap_lock = 0.8
		else:
			return _solve(o)
	if g.phase == Sim.REST and _t % 40 == 0:
		_shop()
	if _good:
		_watch(dt)
	var me := g.mine()
	var near: Game.ZV = null
	var bd := 1e9
	var push := Vector2.ZERO
	for v: Game.ZV in g.zv.values():
		var d := v.node.position.distance_to(g.pos)
		if d < 60.0:
			push += (g.pos - v.node.position) / maxf(d, 1) * (60.0 - d) / 30.0
		if _good and d > 70.0:  # ưu tiên con nguy hiểm khi còn kịp
			d -= {2: 45.0, 3: 35.0, 4: 60.0, 6: 30.0, 8: 25.0, 9: 60.0}.get(v.kind, 0.0)
		if v.kind == 10 and g.guns[g.gi] != Items.FLAME:   # chỉ lửa giết được: xem SwampBot
			continue
		if d < bd and g.arena.sees(g.pos, v.node.position):
			bd = d
			near = v
	if _human or _good:
		if near != _seen:  # đang bị vây sát thì đổi mục tiêu ngay, không phải giật mình lại từ đầu
			_lock = maxf(_lock, 0.0) if near and _seen and bd < 80.0 else 0.16 if _good else 0.32
			_seen = near
		_lock -= g.get_process_delta_time()
		_err = lerpf(_err, randf_range(-0.5, 0.5) * (0.75 if _good else _clumsy), 0.06)
		if near and (_lock > 0.0 or bd > minf(205.0, _range() * 0.9)):
			near = null
	for w: EliteView in g.elites.values():
		var d := w.position.distance_to(g.pos)
		if d < 75.0:
			push += (g.pos - w.position) / maxf(d, 1) * (75.0 - d) / 25.0
	if g.boss and g.phase == Sim.PLAY and not Dev.has("idle"):
		return _fight(o, bd, push)
	if g.phase == Sim.PLAY:
		o.gun = _best_gun(bd, false)
		if bd < 110.0 and bd > 50.0 and _t % 90 == 0 and not Dev.has("gun"):
			for i: int in [Items.SPIKE, Items.MINE]:
				if g.my_bag().bag[i] > 0:
					o.trap = i
	if near and bd < minf(240.0, _range()) and not Dev.has("idle"):
		o.aim = (_lead(near) - g.pos).angle() + (_err if _human or _good else randf_range(-0.06, 0.06))
		o.shoot = true
	elif not Dev.has("idle"):  # không có zombie gần thì bắn Kẻ Bọc Giáp, cố nhắm lúc nó quay lưng
		for w: EliteView in g.elites.values():
			if g.round_no == 9 and g.aux[4] & 15 < Tuning.PYLONS and w.position.distance_to(g.pos) > 105.0:   # nó mới rình, bắn chỉ phí đạn
				continue
			if w.position.distance_to(g.pos) < minf(230.0, _range()) and g.arena.sees(g.pos, w.position):
				if _good and not w.rage and not w is ReviverView and absf(angle_difference((w.position - g.pos).angle(), w.face)) > Tuning.ELITE_ARC:
					continue
				o.gun = _best_gun(w.position.distance_to(g.pos), true)
				o.aim = (w.position - g.pos).angle() + (_err * 0.5 if _good else 0.0)
				o.shoot = true
	if bd < 95.0 and me.ready_skill() and not Dev.has("idle") and _t % 30 == 0:
		o.skill = true
	if me.state == Sim.DOWNED:
		o.use = true
		return o
	if g.use_target() == "bandage" and bd > 62.0 and _calm():
		o.use = true
		return o
	goal = Vector2.INF
	for a: Actor in g.actors.values():
		if a != me and a.state == Sim.DOWNED and a.on:
			goal = a.position
	var hurry := g.mire != null and MireBot.urgent(self)   # sắp bị quét, đang bão độc: lo thân đã
	if g.mire and g.mire.part == Mire.GUN and g.mire.mounted() or hurry:
		goal = Vector2.INF
	if goal != Vector2.INF and goal.distance_to(g.pos) < 20.0:
		o.use = true
		return o
	if hurry:
		o.stop = false
		goal = SwampBot.plan(self, o, bd)
		if o.stop:
			return o
	var lamp: Actor = SwampBot._carrier(self) if g.round_no == 9 and g.phase == Sim.PLAY else null
	_lamp = Vector2.INF
	if g.round_no == 9 and g.phase == Sim.PLAY and g.aux[4] & 15 < Tuning.PYLONS:
		_lamp = SwampBot._load(self) if lamp == null else lamp.position if not lamp.me else Vector2.INF
	if goal == Vector2.INF and lamp and not lamp.me and lamp.position.distance_to(g.pos) > 82.0:   # lạc khỏi vòng đèn thì chạy về đã
		goal = lamp.position
	if goal == Vector2.INF and g.low_ammo():  # sắp hết đạn thì đi nhặt, dù ở xa
		for s: Sprite2D in g.drops.values():
			if s.frame == 0 and (_lamp == Vector2.INF or _lamp.distance_to(s.position) < 100.0) and (goal == Vector2.INF or s.position.distance_to(g.pos) < goal.distance_to(g.pos)):
				goal = s.position
	if goal == Vector2.INF:
		for s: Sprite2D in g.drops.values():
			if _left.get(s, 0) > 40:  # đứng ngay trên đó mà không nhặt được: túi đầy
				continue
			if s.position.distance_to(g.pos) < 18.0:
				_left[s] = _left.get(s, 0) + 1
			if g.mire and g.arena.ground(s.position) == Arena.WATER:   # đừng lội nước độc vì một món đồ
				continue
			if s.position.distance_to(g.pos) < (160.0 if g.round_no != 7 else 60.0) and (s.frame < 5 or s.frame >= Sim.D_MAT and s.frame != Sim.D_CRATE and s.frame != Sim.D_SAFE) and not (s.frame == 2 and me.marks & Skills.M_CORE) and (g.swamp == null or g.arena.sees(g.pos, s.position)) and (_lamp == Vector2.INF or _lamp.distance_to(s.position) < 75.0):
				goal = s.position
		for s: Sprite2D in g.drops.values():
			if goal == Vector2.INF and s.frame == Sim.D_CRATE and s.position.distance_to(g.pos) < 200.0 and bd > 70.0 and _handy(s.position):
				goal = s.position
		if g.use_target() == "crate":
			o.tap = _t % 20 == 0
			return o
		for s: Sprite2D in g.drops.values():
			if goal == Vector2.INF and s.frame == Sim.D_SAFE and g.phase == Sim.PLAY and g.round_no != 7 and s.position.distance_to(g.pos) < 230.0 and bd > 90.0 and _handy(s.position) and _mine_to_do(s.position):
				goal = s.position
		if g.use_target() == "safe" and _calm() and bd > 60.0:
			o.use = true
			return o
		if g.use_target() == "core":
			o.use = true
			return o
		if g.phase == Sim.CLEAR or g.phase == Sim.REST and _t > _stay:
			goal = g.arena.lift.position + Vector2(16 + Net.my_slot * 11, 26)
			if goal.distance_to(g.pos) < 7.0:
				return o
		if g.phase == Sim.PLAY and g.round_no == 1 and (bd > (110.0 if _clock < 150.0 else 65.0) or g.left_n == 0):
			var at := g.arena.spots_of(Arena.SWITCH)
			for i in 3:
				var k := (i + Net.my_slot) % 3
				if g.aux[k] < 255:
					goal = _beside(at[k])
			if g.use_target() == "switch" and (not _good or _calm()):
				o.use = true
				return o
		if g.phase == Sim.PLAY and g.round_no == 2:
			goal = _line_goal(o)
			if o.use and g.use_target() == "catch":  # vừa giữ phím vừa đi theo bánh răng
				o.shoot = false
				o.move = (goal - g.pos).limit_length(12.0) / 12.0
				return o
			if o.tap or o.use:
				return o
		if g.phase == Sim.PLAY and g.round_no == 4:
			goal = _cellar_goal(o, bd)
			if o.tap:
				return o
		if goal == Vector2.INF and g.swamp and g.phase == Sim.PLAY:
			o.stop = false
			goal = SwampBot.plan(self, o, bd)
			if o.stop:
				return o
		if goal == Vector2.INF and g.phase == Sim.PLAY and not g.boss:  # đồng đội đang làm nhiệm vụ thì tới gần mà bảo vệ
			for x: Actor in g.actors.values():
				if not x.me and x.on and x.state == Sim.NORMAL and x.flags & Sim.F_DUTY and x.position.distance_to(g.pos) > 75.0:
					goal = x.position
		for k in 2:
			if not g.defending() or g.aux[1] == 0 or g.aux[4 + k] == 0:
				continue
			var v := g.arena.spots_of(Arena.VALVE)[g.aux[4 + k] - 1]
			if _mine_to_do(v):
				o.use = g.use_target() == "valve" and _calm()
				if o.use:
					return o
				goal = _beside(v)
		if g.defending() and goal == Vector2.INF:
			goal = Arena.GEN + Vector2.from_angle(TAU * Net.my_slot / 4.0 + 0.6) * Vector2(44, 28)
			if g.use_target() == "fix" and g.gen.frac < (0.97 if g.aux[3] > 0 else 0.7 if _human else 0.85) and bd > (80.0 if _human else 60.0):
				o.use = true
				o.tap = _t % 30 == 0
				return o
	if goal == Vector2.INF or not _busy(goal):  # vòng ra sau lưng Kẻ Bọc Giáp
		for w: EliteView in g.elites.values():
			var back := w.position - Vector2.from_angle(w.face) * (minf(78.0, _range() * 0.7) if _good else 80.0)
			if w is ReviverView:  # không có lưng: giữ khoảng cách vừa tầm ném lựu đạn lửa
				back = w.position + (g.pos - w.position).rotated(0.35).normalized() * 118.0
			if w.position.distance_to(g.pos) < 260.0 and not g.arena.is_solid(back.x, back.y) and (bd > 60.0 or w.state == Elite.DAZED):
				goal = back
	if goal == Vector2.INF:
		goal = g.arena.lamps[(int(_t / 700.0) + Net.my_slot) % g.arena.lamps.size()][0]
	if _t % 20 == 1 or _flow.is_empty():
		_flow = g.arena.flow([goal])
	var step := g.arena.next_step(_flow, g.pos) - g.pos
	if step.length() > 3.0:
		o.move = step.normalized()
	if push.length() > 0.4 and not (g.mag + g.reserve == 0 and goal != Vector2.INF and _t % 90 < 45):
		o.move = (o.move * 0.5 + push).normalized()
		if bd < 20.0 and _dodge <= 0:
			o.dodge = true
			_dodge = 80
	if _good:
		return _finish(o, bd)
	_avoid(o)
	return o

## Người khá thì bỏ tay ra bắn khi zombie tới gần. Người vụng chỉ bỏ khi sắp gục.
func _calm() -> bool:
	if not _good:
		return g.mine().hp > 45 or not _danger()
	return not _danger() and not g.zv.values().any(func(v: Game.ZV) -> bool: return v.node.position.distance_to(g.pos) < (58.0 if v.kind != 10 else 44.0))

func _watch(dt: float) -> void:
	for id: int in g.zv:
		var at: Vector2 = g.zv[id].node.position
		var o: Array = _was.get(id, [at, Vector2.ZERO])
		_was[id] = [at, o[1].lerp(((at - o[0]) / maxf(dt, 0.001)).limit_length(130.0), 0.12)]
	if _t % 300 == 0:
		_was = _was.duplicate()
		for id: int in _was.keys():
			if not g.zv.has(id):
				_was.erase(id)

## Ngắm đón đầu zombie đang chạy.
func _lead(v: Game.ZV) -> Vector2:
	if not _good:
		return v.node.position
	var id: Variant = g.zv.find_key(v)
	var mv: Vector2 = _was[id][1] if _was.has(id) else Vector2.ZERO
	return v.node.position + mv * (g.pos.distance_to(v.node.position) / Tuning.G_SPEED[g.guns[g.gi]] + 0.03)

## Đứng ở p sau t giây thì nguy hiểm cỡ nào.
func _risk(p: Vector2, t: float) -> float:
	var n := 0.0
	for id: int in g.zv:
		var v: Game.ZV = g.zv[id]
		var r := 85.0 if v.kind == 2 else 62.0
		var mv: Vector2 = _was[id][1] if _was.has(id) else Vector2.ZERO
		var d := p.distance_to(v.node.position + mv * t * 0.7)
		if d < r and v.kind != 5:
			n += 1.4 * pow((r - d) / r, 2.0) + (0.6 if d < 20.0 else 0.0)
	for w: EliteView in g.elites.values():
		n += 2.0 * maxf(0.0, 62.0 - p.distance_to(w.position)) / 62.0
	if g.boss and not g.boss.open:
		n += 2.5 * maxf(0.0, 90.0 - p.distance_to(g.boss.position)) / 90.0
	for w: Array in g.warns.list:
		if w[4] > 0.2 and _hits(w, p, 7.0):
			n += 2.6
	for x: Array in g.pools:
		if p.distance_to(x[0]) < (Tuning.FIRE_RADIUS if x[2] else Tuning.ACID_RADIUS) + 5.0:
			n += 1.6
	if g.mire:
		n += MireBot.risk(self, p)
	if g.swamp:
		for f: Array in g.swamp.fires:
			if p.distance_to(f[0]) < f[1] + 5.0:
				n += 1.8
		for c: Array in g.swamp.clouds.values():
			if p.distance_to(c[0]) < c[1]:
				n += 0.35 + g.mine().tox * 1.4
		if g.round_no == 7 and g.arena.flood and g.arena.ground(p) == Arena.WATER:
			n += 1.5 if g.arena.ground(g.pos) != Arena.WATER else 0.4
		if g.round_no == 7 and g.phase == Sim.PLAY:   # quanh quẩn thuyền và bệ van, đừng chạy ra bờ xa
			var home := p.distance_to(g.arena.gen_at)
			if goal != Vector2.INF:
				home = minf(home, p.distance_to(goal))
			n += maxf(0.0, home - 62.0) / 30.0
		if g.round_no == 9 and _lamp != Vector2.INF:
			n += clampf((p.distance_to(_lamp) - 60.0) / 40.0, 0.0, 1.5)
		if g.swamp.fog.size() > 0 and p.distance_to(g.swamp.fog[0]) > Tuning.SWALLOW_R[clampi(g.online() - 1, 0, 3)] - 8.0:
			n += 1.2
		for x: Array in g.swamp.props.values():
			if x[0] == Hazard.BARREL and p.distance_to(x[1].position) < Tuning.BOOM_RADIUS:
				n += 0.45
		for b: Array in g.swamp._bubbles.values():
			if p.distance_to(b[0]) < 26.0:
				n += 1.5
	return n

func _hits(w: Array, p: Vector2, pad: float) -> bool:
	if w[0] == 10 and not w[6]:   # vùng đỏ còn bám theo: của mình thì chạy không thoát, của người khác thì đừng đứng chung
		return int(w[2].y) != Net.my_slot and p.distance_to(w[1]) < w[2].x + pad
	if w[0] == 1 or w[0] == 6:
		var u: Vector2 = w[2].normalized()
		var a := u.dot(p - w[1])
		return a > -14.0 and a < w[2].length() + 14.0 and absf(u.orthogonal().dot(p - w[1])) < (21.0 if w[0] == 1 else 13.0) + pad
	if w[0] == 8:
		var v: Vector2 = p - w[1]
		return v.length() < w[2].length() + pad and absf(angle_difference(v.angle(), w[2].angle())) < Tuning.REV_SPRAY_ARC + 0.12
	if w[0] == 4 and w[2].x > 60.0:  # khí sắp rò thì đi ra, không cần lăn
		return false
	return p.distance_to(w[1]) < w[2].x + pad

## Chọn hướng đi ít nguy hiểm nhất mà vẫn hướng về chỗ cần tới.
func _steer(want: Vector2, far: float) -> Vector2:
	var best := Vector2.ZERO
	var top := (_risk(g.pos, 0.3) * 1.7 + 0.1) if want.length() < 0.2 else 99.0
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var a := g.pos + d * far * 0.5
		var b := g.pos + d * far
		if g.arena.blocked(a.x, a.y, 5.0):
			continue
		var c := _risk(a, 0.25) + (_risk(b, 0.5) * 0.7 if not g.arena.blocked(b.x, b.y, 5.0) else 0.6) - want.dot(d) * 0.75 - _went.dot(d) * 0.12
		if c < top:
			top = c
			best = d
	return best

func _finish(o: Dictionary, near_d: float) -> Dictionary:
	var want: Vector2 = o.move
	_steer_t -= g.get_process_delta_time()
	if _steer_t <= 0.0:
		_steer_t = 0.06
		_went = _steer(o.move, 44.0)
	if g.pos.distance_to(_jam_at) > 30.0 or o.move.length() < 0.2 or o.use:
		_jam_at = g.pos
		_jam_t = 0.0
	_jam_t += g.get_process_delta_time()
	if _jam_t < 3.0:  # quẩn mãi ở góc bàn thì đi thẳng theo đường tìm được
		o.move = _went
	elif _jam_t > 5.0:
		_jam_t = 0.0
	o.dodge = false
	if _dodge <= 0 and _must_roll():
		_dodge = 70
		var d := _steer(Vector2.ZERO, 58.0)
		o.move = d if d != Vector2.ZERO else o.move
		o.dodge = true
	_hop(o)
	if g.mire:   # lướt xuyên cánh tay, nhảy qua khoảng nước hẹp
		var way := MireBot.swipe_roll(self)
		if way != Vector2.ZERO and _dodge <= 0:
			var key := "swipe%d" % int(g.mire._t / 3.0)
			if not _nerve.has(key):
				_nerve[key] = 0.0 if randf() < 0.85 else INF
			if _nerve[key] == 0.0:
				o.move = way
				o.dodge = true
				_dodge = 70
		elif _dodge <= 0 and want.length() > 0.5 and g.arena.flood and g.stamina > 40.0 and g.arena.ground(g.pos) == Arena.DRY and g.arena.ground(g.pos + want * 14.0) == Arena.WATER and g.arena.ground(g.pos + want * 60.0) == Arena.DRY:
			o.move = want
			o.dodge = true
			_dodge = 70
	var crowd := 0
	for v: Game.ZV in g.zv.values():
		if v.node.position.distance_to(g.pos) < 130.0:
			crowd += 1
	if crowd > 6 and g.my_bank()[2] > 0 and near_d > 45.0 and _t % 40 == 0:
		o.nade = true
	if near_d > 140.0 and g.reload_t <= 0.0 and g.mag < g.full() * 0.5 and not o.shoot:
		o.reload = true
	return o

## Có đòn nào sắp trúng không. Mỗi đòn có một xác suất nhỏ là phản xạ không kịp.
func _must_roll() -> bool:
	if _nerve.size() > 200:
		_nerve.clear()
	var close := 0
	for id: int in g.zv:
		var v: Game.ZV = g.zv[id]
		var d := v.node.position.distance_to(g.pos)
		close += 1 if d < 26.0 else 0
		var key := "z%d" % id
		if v.state != Sim.WINDUP or d > (135.0 if v.kind == 4 else 26.0) or v.kind in [2, 3, 5, 6]:
			_nerve.erase(key)
			continue
		if not _nerve.has(key):
			_nerve[key] = _clock + (randf_range(0.4, 0.62) if v.kind == 4 else randf_range(0.14, 0.24)) if randf() < 0.75 else INF
		if _clock >= _nerve[key]:
			_nerve[key] = INF
			return true
	for w: Array in g.warns.list:
		var left: float = w[3] - w[4]
		if left > 0.26 or not _hits(w, g.pos, 3.0):
			continue
		var key := "w%s%.1f" % [w[1], w[3]]
		if not _nerve.has(key):
			_nerve[key] = 0.0 if randf() < 0.82 else INF
		if _nerve[key] == 0.0:
			_nerve[key] = INF
			return true
	return close >= 3

## Mình đang có việc phải làm, không được bỏ đi đánh tinh anh.
func _busy(goal: Vector2) -> bool:
	return g.mine().marks & Skills.M_CARRY or g.phase != Sim.PLAY or g.round_no == 2 and g.aux[0] >= 1 and _mine_to_do(goal) or g.round_no in [4, 6, 7] or g.swamp and g.elites.is_empty() or g.defending() and g.aux[1] > 0 or g.low_ammo()

## Thứ tự gần một chỗ so với đồng đội: 0 là gần nhất.
func _rank(at: Vector2) -> int:
	var n := 0
	for x: Actor in g.actors.values():
		if not x.me and x.on and x.state == Sim.NORMAL and x.position.distance_to(at) < g.pos.distance_to(at) - 0.5:
			n += 1
	return n

func _danger() -> bool:
	for v: Game.ZV in g.zv.values():
		if v.node.position.distance_to(g.pos) < 42.0:
			return true
	return g.warns.list.any(func(w: Array) -> bool: return not w[0] in [1, 6, 8] and w[2].x < 60.0 and g.pos.distance_to(w[1]) < w[2].x + 6.0)

func me_pinned() -> bool:
	return g.mine().marks & Skills.M_PIN != 0

## Tránh vùng báo đòn và vũng axit.
func _avoid(o: Dictionary) -> void:
	for w: Array in g.warns.list:
		if w[4] < (0.35 if _human else 0.15):
			continue
		if w[0] == 1 or w[0] == 6:
			var side: Vector2 = w[2].orthogonal().normalized()
			var off := side.dot(g.pos - w[1])
			if absf(off) < 30.0 and g.pos.distance_to(w[1]) < 260.0:
				o.move = side * (1.0 if off >= 0.0 else -1.0)
		elif g.pos.distance_to(w[1]) < w[2].x + 8.0:
			o.move = (g.pos - w[1]).normalized() if g.pos != w[1] else Vector2.RIGHT
			o.dodge = _dodge <= 0 and w[4] / w[3] > 0.6
			if o.dodge:
				_dodge = 60
	_hop(o)
	for x: Array in g.pools:
		if x[2] and g.pos.distance_to(x[0]) < Tuning.FIRE_RADIUS + 8.0:
			o.move = (g.pos - x[0]).normalized()
		if not x[2] and x[1] < Tuning.ACID_TIME and g.pos.distance_to(x[0]) < Tuning.ACID_RADIUS + 4.0:
			o.move = (g.pos - x[0]).normalized()

## Lăn xuyên qua sóng xung kích lúc nó tới gần.
func _hop(o: Dictionary) -> void:
	for w: Array in g.warns.waves:
		var gap: float = g.pos.distance_to(w[0]) - w[1]
		if gap > 0.0 and gap < (24.0 if randf() < 0.5 or _good or not _human else 6.0) and _dodge <= 0:
			o.dodge = true
			o.move = (w[0] - g.pos).normalized()
			_dodge = 50

## Tầng 2: mang linh kiện, ghép, rồi dụ Kẻ Bọc Giáp qua máy dập.
func _line_goal(o: Dictionary) -> Vector2:
	var bench := g.arena.spots_of(Arena.BENCH)[0]
	if g.mine().marks & Skills.M_CARRY:
		return _beside(bench)
	if g.aux[0] == 0:
		var best := Vector2.INF
		for s: Sprite2D in g.drops.values():
			if s.frame == 5 and (best == Vector2.INF or s.position.distance_to(g.pos) < best.distance_to(g.pos)):
				best = s.position
		if best != Vector2.INF and _mine_to_do(best):
			o.tap = g.use_target() == "part" and _t % 20 == 0
			return best
		if g.aux[5] == Mission.CAGE + 1:
			var at := g.arena.spots_of(Arena.HOLD)
			for k in 2:
				var mine_one := g.online() <= 2 and _mine_to_do(at[k]) and not g.aux[7] & (1 << k) or g.online() > 2 and _rank(at[0]) == k
				if g.online() > 2 and _rank(at[0]) > 1 and _rank(at[1]) == 0:
					mine_one = k == 1
				if mine_one:
					o.use = g.use_target() == "hold" and g.near_spot(Arena.HOLD) == k and _calm()
					return _beside(at[k])
		elif g.gear.visible:
			var lead := Vector2(signf(g.arena.belt[g.arena.cell(g.gear.position)] * g.arena.belt_dir) * 30.0, 0)
			o.use = g.use_target() == "catch" and _mine_to_do(g.gear.position)
			if _mine_to_do(g.gear.position):
				return g.gear.position + lead
		elif g.aux[5] == Mission.BOARD + 1:
			for v: Game.ZV in g.zv.values():
				if v.kind == 5:
					return v.node.position if _rank(v.node.position) < 2 else g.arena.vents[Net.my_slot * 2]
			for v: Vector2 in g.grates:
				return v
		return Vector2.INF
	if g.aux[0] == 1:
		if not _mine_to_do(bench):
			return Vector2.INF
		if g.use_target() == "weld":
			o.use = _calm()
			return _beside(bench)
		o.tap = g.use_target() == "fit" and _t % 15 == 0
		return _beside(bench)
	if g.aux[0] == 3:
		for s: Sprite2D in g.drops.values():
			if s.frame == 6:
				return s.position
	var b := Vector2.INF
	for w: EliteView in g.elites.values():
		if not w.red:
			continue
		for at: Vector2 in g.arena.spots_of(Arena.BUTTON):  # đứng ở nút xa nó hơn, để nó phải đi ngang qua ô
			if b == Vector2.INF or at.distance_to(w.position) > b.distance_to(w.position):
				b = at
		if w.position.distance_to(g.arena.press) < Tuning.PRESS_ZONE - 6.0 and g.use_target() == "button":
			o.tap = _t % 10 == 0
	if b == Vector2.INF:
		return b
	return _beside(b) if _mine_to_do(b) else Vector2.INF

func _cellar_goal(o: Dictionary, bd: float) -> Vector2:
	if g.aux[0] == 0:
		var all := (1 << (2 if g.aux[6] > 0 else 1)) - 1
		if g.aux[7] & all != all:  # đi từng phòng mà tìm, mỗi người bắt đầu một chỗ
			for k in g.arena.notes.size():
				if g.arena.notes[k].distance_to(g.pos) < 45.0:
					_seen_notes[k] = true
			for i in g.arena.notes.size():
				var k := (i + Net.my_slot * 5 + int(g.code) % 10) % g.arena.notes.size()
				if not _seen_notes.has(k) or g.aux[7] & 4 and (k == g.aux[5] - 1 and not g.aux[7] & 1 or k == g.aux[6] - 1 and not g.aux[7] & 2):
					return g.arena.notes[k]
			_seen_notes.clear()
			return Vector2.INF
		var pad := g.arena.spots_of(Arena.PAD)[0]
		if not _mine_to_do(pad):
			return Vector2.INF
		o.tap = g.use_target() == "pad" and bd > 60.0 and _t % 15 == 0
		return _beside(pad)
	var at := g.arena.spots_of(Arena.STATION)
	for k in 2:
		if g.aux[1 + k] == 1:  # giữ vòng sáng, đi lại trong đó để né
			return _beside(at[k]) + Vector2.from_angle(_t / 60.0) * 34.0 if g.arena.sees(_beside(at[k]), _beside(at[k]) + Vector2.from_angle(_t / 60.0) * 34.0) else _beside(at[k])
	for k in 2:
		if g.aux[1 + k] == 0:
			if not _mine_to_do(at[k]):
				return Vector2.INF
			o.tap = g.use_target() == "wires" and bd > 60.0 and _t % 15 == 0
			return _beside(at[k])
	return Vector2.INF

## Tầm bắn của khẩu đang cầm.
func _range() -> float:
	var k: int = g.guns[g.gi]
	return Tuning.G_SPEED[k] * Tuning.G_LIFE[k] * 0.92

## Khẩu hợp nhất trong hai khẩu đang mang: gần thì shotgun, vừa thì tiểu liên, giáp và lõi thì súng ngắm.
func _best_gun(d: float, tough: bool) -> int:
	if g.reload_t > 0.0 and d > 55.0:  # đang nạp dở thì nạp cho xong
		return -1
	var best := -1
	var top := -1.0
	for k in 2:
		var x: int = g.guns[k]
		if x < 0 or g.mags[k] + g.spare(x) == 0:
			continue
		var v: float = [2.0, 1.2, 1.0, 3.0, 0.4][x] if tough else [2.0, 3.0 if d < 95.0 else 0.5, 2.5 if d < 190.0 else 1.0, 1.0, 2.4 if d < 70.0 else 0.2][x]
		v += 0.9 if k == g.gi else 0.0
		if v > top:
			top = v
			best = k
	return best

func _shop() -> void:
	var me := g.mine()
	var b := g.my_bank()
	var l := Net.legacy
	if l.spare(Net.my_slot, me.chr) > 0:
		for k: int in [0, 4, 5, 1]:
			if l.lv(Net.my_slot, me.chr, k) < Tuning.SK_MAX:
				return Net.act(["train", k])
	for k: int in [0, 11, 28, 10, 32, 12, 21, 22, 23, 29, 30, 31]:  # Shotgun miễn phí, rồi nghiên cứu, rồi bản vẽ
		var c := l.price(k)
		if not l.open_all and c >= 0 and l.rp >= c:
			if not Net.my_slot in l.votes.get(k, []):
				return Net.act(["study", k])
			break
	if not Dev.has("gun") and not Dev.has("plain"):  # có tiền thì chế súng thứ hai trước, rồi balo, bẫy
		var d := g.my_bag()
		var list: Array = [] if g.guns[1] >= 0 else ([12, 1, 2, 3] if g.swamp else [1, 2, 3]).filter(func(r: int) -> bool: return Net.legacy.knows(r, d.pack))
		if list.size() > 1:
			list = [list[(Net.my_slot + g.round_no) % list.size()]]
		if g.guns[1] >= 0 and me.medkits > 1:
			list = ([14, 15, 8] if g.swamp else [8, 9, 4 + g.guns[1]]).filter(func(r: int) -> bool: return Net.legacy.knows(r, d.pack))
		for r: int in list:
			var c := Items.cost(r, me.chr, d.pack)
			var i := Items.made(r)
			var top: int = Tuning.TRAP_MAX if r in [8, 9] else Tuning.NADE_MAX if r == 14 else int(Tuning.G_RESERVE[r - 4] * 0.7) if r > 3 and r < 8 else 1
			var mats := Items.mats()
			if (d.bag[i] < top if i >= 0 else not d.suit) and b[0] >= c[0] and range(mats.size()).all(func(k: int) -> bool: return d.bag[mats[k]] >= c[k + 1]):
				return Net.act(["craft", r])
	var fit: Array = g.my_bag().fit   # phụ kiện cho khẩu chính trước
	for j in 2:
		var x: int = g.guns[j]
		if x < 0 or me.medkits < 1:
			continue
		for k: int in Items.parts(x):
			var c := Items.part_cost(k, me.chr)
			if not fit[x] & 1 << k and l.has(Items.part_print(x, k)) and b[0] >= c[0] and g.my_bag().bag[Items.SCRAP] >= c[1] and g.my_bag().bag[Items.ELEC] >= c[2]:
				return Net.act(["part", x, k])
	var order := [Bank.MEDKIT, Bank.ARMOR, Bank.NADE] if me.medkits < 2 else [Bank.ARMOR, Bank.NADE, Bank.MEDKIT]
	for i: int in order:
		if b[0] >= Bank.cost(me.chr, i) and not Bank.full(i, me.medkits, b[1], b[2], b[3]):
			return Net.act(["buy", i])
	for u in 3:  # không cần nâng kho
		var lv: int = g.bank.upg[u]
		if lv < Tuning.UPG_COST[u].size() and g.bank.tf >= Tuning.UPG_COST[u][lv]:
			if not Net.my_slot in g.bank.votes[u]:
				Net.act(["vote", u])
			return

## Đánh Boss: giữ khoảng cách, tránh vùng báo đòn, bắn zombie đứng sát trước.
func _fight(o: Dictionary, near_d: float, push: Vector2) -> Dictionary:
	var me := g.mine()
	var to := g.boss.position - g.pos
	var d := to.length()
	if me.state == Sim.DOWNED:
		o.use = true
		return o
	if me.gash and g.use_target() == "bandage" and near_d > 75.0 and d > 140.0 and not _danger():
		o.use = true
		return o
	var tgt := to
	if near_d < 70.0:
		for v: Game.ZV in g.zv.values():
			if v.node.position.distance_to(g.pos) <= near_d + 1.0:
				tgt = v.node.position - g.pos
	var foe: EliteView = null  # Boss chưa lộ lõi thì lo Kẻ Bọc Giáp trước
	if _good and not g.boss.open and near_d >= 70.0:
		for w: EliteView in g.elites.values():
			foe = w
			tgt = w.position - g.pos
	_err = lerpf(_err, randf_range(-0.4, 0.4) * (0.75 if _good else _clumsy), 0.06)
	o.gun = _best_gun(near_d, near_d >= 70.0)
	o.aim = tgt.angle() + (_err * 0.6 if _human or _good else 0.0)
	o.shoot = (d < minf(330.0, _range()) or near_d < 70.0) and (near_d < 70.0 or g.arena.sees(g.pos, g.boss.position))
	if foe:
		o.shoot = tgt.length() < minf(260.0, _range()) and g.arena.sees(g.pos, foe.position) \
				and (foe.rage or absf(angle_difference(tgt.angle(), foe.face)) < Tuning.ELITE_ARC)
	elif _good and near_d >= 70.0 and not g.boss.open:
		o.shoot = false  # giáp còn nguyên, để dành đạn
	o.nade = g.my_bank()[2] > 0 and d < 150.0 and d > 80.0 and _t % 50 == 0
	o.skill = me.ready_skill() and d < 170.0 and _t % 30 == 0
	for a: Actor in g.actors.values():
		if a != me and a.state == Sim.DOWNED and a.on and near_d > 40.0 \
				and a.position.distance_to(g.boss.position) > 130.0 and _mine_to_do(a.position):  # Boss còn ở cạnh thì kéo nó đi trước
			if a.position.distance_to(g.pos) < 20.0:
				o.use = true
				return o
			if _t % 20 == 1 or _flow.is_empty():
				_flow = g.arena.flow([a.position])
			o.move = (g.arena.next_step(_flow, g.pos) - g.pos).normalized()
			return o
	var mv := Vector2.ZERO
	var spot := _boss_plan(o, d)
	if spot != Vector2.INF:
		if o.tap or o.use:
			return o
		if spot.distance_to(g.pos) > 5.0:
			mv += _toward(spot) * 1.4
	elif g.low_ammo():
		mv += _toward(g.arena.supply) * 1.5
	elif foe:
		mv += _toward(foe.position - Vector2.from_angle(foe.face) * minf(80.0, _range() * 0.7))
	elif d < 120.0:
		mv -= to.normalized()
	elif d > minf(210.0, _range() * 0.85) or not o.shoot:
		mv += _toward(g.boss.position)
	if spot == Vector2.INF:
		mv += to.normalized().orthogonal() * (0.5 if int(_t / 200.0) % 2 else -0.5)
	for w: Array in g.warns.list:
		if w[4] < (0.35 if _human else 0.15):
			continue
		if w[0] == 1 or w[0] == 6:
			var side: Vector2 = w[2].orthogonal().normalized()
			var off := side.dot(g.pos - w[1])
			if absf(off) < 34.0:
				mv = side * (1.0 if off >= 0.0 else -1.0)
				o.dodge = _dodge <= 0 and w[4] / w[3] > 0.7
		elif g.pos.distance_to(w[1]) < w[2].x + 8.0:
			mv = (g.pos - w[1]).normalized() if g.pos != w[1] else Vector2.RIGHT
			o.dodge = _dodge <= 0 and w[4] / w[3] > 0.6
	if o.dodge:
		_dodge = 60
	for x: Array in g.pools:
		if x[2] and g.pos.distance_to(x[0]) < Tuning.FIRE_RADIUS + 8.0:
			mv = (g.pos - x[0]).normalized()
	o.move = (mv + push * 0.8).limit_length(1.0)
	if _good:
		o.dodge = false
		return _finish(o, near_d)
	_hop(o)
	return o

func _toward(at: Vector2) -> Vector2:
	if _t % 20 == 1 or _flow.is_empty() or at.distance_to(_flow_at) > 24.0:
		_flow_at = at
		_flow = g.arena.flow([at])
	if at.distance_to(g.pos) < 24.0:
		return (at - g.pos).normalized()
	return (g.arena.next_step(_flow, g.pos) - g.pos).normalized()

## Cơ chế Boss: đứng sau cột điện để dụ lao, chơi hộp điện, canh cần cẩu. INF là đánh bình thường.
func _boss_plan(o: Dictionary, d: float) -> Vector2:
	var a := g.aux[0]
	var b := g.boss.position
	if g.boss.stage == 3:
		return Vector2.INF
	if a & 4 and _mine_to_do(g.arena.spots_of(Arena.POWER)[0]):
		o.tap = g.use_target() == "power" and _t % 10 == 0
		return _beside(g.arena.spots_of(Arena.POWER)[0])
	if g.boss.open:
		return Vector2.INF
	if g.boss.stage == 2:
		var best := Vector2.INF
		for l: Vector2 in g.arena.spots_of(Arena.LEVER):  # cần kéo nằm xa Boss hơn, để nó phải đi qua ô
			if best == Vector2.INF or l.distance_to(b) > best.distance_to(b):
				best = l
		o.tap = g.use_target() == "crane" and _t % 12 == 0
		if a & 8 and _mine_to_do(best):
			return best + Vector2(signf(best.x - g.arena.zone.x) * 14.0, 0)
		return Vector2.INF
	var pole := Vector2.INF
	var at := g.arena.spots_of(Arena.POLE_AT)
	for k in 2:
		if a & (1 << k) and (pole == Vector2.INF or at[k].distance_to(g.pos) < pole.distance_to(g.pos)):
			pole = at[k]
	if pole == Vector2.INF or not _mine_to_do(pole) and Net.my_slot > 1:
		return Vector2.INF
	return pole + (pole - b).normalized() * 46.0

## Ô trống cạnh một món đồ, vì bản thân món đồ là ô đặc.
func _beside(at: Vector2) -> Vector2:
	for v: Vector2 in [Vector2(0, 16), Vector2(16, 0), Vector2(-16, 0), Vector2(0, -16)]:
		if not g.arena.is_solid(at.x + v.x, at.y + v.y):
			return at + v
	return at

## Thùng đồ và két ở khu vực 2: chỉ ghé khi thấy ngay trước mắt và tay đang rảnh, không thì cứ quẩn quanh bức tường.
func _handy(at: Vector2) -> bool:
	return g.swamp == null or g.arena.sees(g.pos, at + (g.pos - at).normalized() * 14.0) and not g.mine().marks & Skills.M_CARRY and g.aux[0] >> 4 == 0

## Người gần chỗ đó nhất thì làm.
func _mine_to_do(at: Vector2) -> bool:
	for x: Actor in g.actors.values():
		if not x.me and x.on and x.state == Sim.NORMAL and x.position.distance_to(at) < g.pos.distance_to(at) - 1.0:
			return false
	return true

func _solve(o: Dictionary) -> Dictionary:
	var m := g.puzzle
	if m.kind == Mini.CODE or m.kind == Mini.WIRES:
		if every(0.67) and m.wait <= 0.0:
			var n := int(str(g.code)[m.digits.length() % 4]) if m.kind == Mini.CODE else m.order.find(mini(m.linked, m.order.size() - 1)) + 1
			m.key(n if not _human or randf() > 0.06 * _clumsy else randi_range(1, m.order.size() if m.kind == Mini.WIRES else 9))
	elif m.kind == Mini.PIPES:
		if every(0.57) and m.wait <= 0.0:
			for c: int in Mini.ROUTES[m.route][0]:
				if not m.right(c):
					m.key(c + 1)
					break
	elif m.kind == Mini.SEQ:
		if every(0.67) and m.show >= m.lamps.size() and m.wait <= 0.0 and m.typed < m.lamps.size():
			m.key((m.lamps[m.typed] if randf() > 0.02 else randi() % 4) + 1)
	elif m.kind == Mini.CRANK:
		o.tap = m.off() < 0.05 and m.wait <= 0.0
	elif m.kind == Mini.FIT:
		o.tap = m.off() < Tuning.FIT_WIDTH * (1.5 if _human and randf() < 0.1 else 0.6)
	elif m.kind == Mini.NEEDLE:
		var slip := 0.02 * _clumsy if _human else 0.0
		o.tap = absf(m.x - m.mid + randf_range(-slip, slip)) < m.width * 0.4 or _human and randf() < 0.004 * _clumsy
	else:
		o.use = m.x + m._v * 0.18 < m.mid
	return o
