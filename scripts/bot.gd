class_name Bot
## Người chơi máy, chỉ dùng để kiểm tra game (tham số --bot). Không có trong trận thật.
var g: Game
var _flow := PackedInt32Array()
var _t := 0
var _dodge := 0
# --human: ngắm lệch, đổi mục tiêu chậm, chỉ bắn khi đủ gần, để đo độ khó sát với người thật hơn
var _human := Dev.has("human")
var _clumsy := maxf(1.0, Dev.num("human", 1.0))
var _seen: Game.ZV
var _lock := 0.0
var _err := 0.0

func think() -> Dictionary:
	_t += 1
	_dodge -= 1
	var o := {"move": Vector2.ZERO, "aim": g.aim, "shoot": false, "dodge": false, "reload": false, "use": false, "skill": false, "nade": false}
	if g.phase == Sim.REST and _t % 40 == 0:
		_shop()
	var me := g.mine()
	var near: Game.ZV = null
	var bd := 1e9
	var push := Vector2.ZERO
	for v: Game.ZV in g.zv.values():
		var d := v.node.position.distance_to(g.pos)
		if d < 60.0:
			push += (g.pos - v.node.position) / maxf(d, 1) * (60.0 - d) / 30.0
		if d < bd and g.arena.sees(g.pos, v.node.position):
			bd = d
			near = v
	if _human:
		if near != _seen:
			_seen = near
			_lock = 0.32
		_lock -= g.get_process_delta_time()
		_err = lerpf(_err, randf_range(-0.5, 0.5) * _clumsy, 0.06)
		if near and (_lock > 0.0 or bd > 205.0):
			near = null
	if g.boss and g.phase == Sim.PLAY and not Dev.has("idle"):
		return _fight(o, bd, push)
	if near and bd < 240.0 and not Dev.has("idle"):
		o.aim = (near.node.position - g.pos).angle() + (_err if _human else randf_range(-0.06, 0.06))
		o.shoot = true
	if bd < 95.0 and me.ready_skill() and not Dev.has("idle") and _t % 30 == 0:
		o.skill = true
	if me.state == Sim.DOWNED:
		o.use = true
		return o
	var goal := Vector2.INF
	for a: Actor in g.actors.values():
		if a != me and a.state == Sim.DOWNED and a.on and me.medkits > 0:
			goal = a.position
	if goal != Vector2.INF and goal.distance_to(g.pos) < 20.0:
		o.use = true
		return o
	if goal == Vector2.INF:
		for s: Sprite2D in g.drops.values():
			if s.position.distance_to(g.pos) < 160.0 and not (s.frame == 2 and me.marks & Skills.M_CORE):
				goal = s.position
		if g.use_target() == "core":
			o.use = true
			return o
		if g.defending():
			goal = Arena.GEN + Vector2.from_angle(TAU * Net.my_slot / 4.0 + 0.6) * Vector2(44, 28)
			if g.use_target() == "fix" and g.gen.frac < (0.7 if _human else 0.85) and bd > (80.0 if _human else 60.0):
				o.use = true
				return o
	if goal == Vector2.INF:
		goal = g.arena.lamps[(int(_t / 700.0) + Net.my_slot) % 5]
	if _t % 20 == 1 or _flow.is_empty():
		_flow = g.arena.flow([goal])
	var step := g.arena.next_step(_flow, g.pos) - g.pos
	if step.length() > 3.0:
		o.move = step.normalized()
	if push.length() > 0.4:
		o.move = (o.move * 0.5 + push).normalized()
		if bd < 20.0 and _dodge <= 0:
			o.dodge = true
			_dodge = 80
	return o

func _shop() -> void:
	var me := g.mine()
	var b := g.my_bank()
	var order := [Bank.MEDKIT, Bank.ARMOR, Bank.NADE] if me.medkits < 2 else [Bank.ARMOR, Bank.NADE, Bank.MEDKIT]
	for i: int in order:
		if b[0] >= Bank.cost(me.chr, i) and not Bank.full(i, me.medkits, b[1], b[2]):
			return Net.act(["buy", i])
	for u in 3:
		var lv: int = g.bank.upg[u]
		if lv < Tuning.UPG_COST[u].size() and g.bank.tf >= Tuning.UPG_COST[u][lv]:
			if not Net.my_slot in g.bank.votes[u]:
				Net.act(["vote", u])
			return
	if g.rest < Tuning.REST_TIME - 8 and not Net.my_slot in g.bank.ready:
		Net.act(["ready"])

## Đánh Boss: giữ khoảng cách, tránh vùng báo đòn, bắn zombie đứng sát trước.
func _fight(o: Dictionary, near_d: float, push: Vector2) -> Dictionary:
	var me := g.mine()
	var to := g.boss.position - g.pos
	var d := to.length()
	if me.state == Sim.DOWNED:
		o.use = true
		return o
	var tgt := to
	if near_d < 70.0:
		for v: Game.ZV in g.zv.values():
			if v.node.position.distance_to(g.pos) <= near_d + 1.0:
				tgt = v.node.position - g.pos
	_err = lerpf(_err, randf_range(-0.4, 0.4) * _clumsy, 0.06)
	o.aim = tgt.angle() + (_err * 0.6 if _human else 0.0)
	o.shoot = d < 330.0 and (near_d < 70.0 or g.arena.sees(g.pos, g.boss.position))
	o.nade = g.my_bank()[2] > 0 and d < 150.0 and d > 80.0 and _t % 50 == 0
	o.skill = me.ready_skill() and d < 170.0 and _t % 30 == 0
	for a: Actor in g.actors.values():
		if a != me and a.state == Sim.DOWNED and a.on and me.medkits > 0 and near_d > 40.0:
			if a.position.distance_to(g.pos) < 20.0:
				o.use = true
				return o
			if _t % 20 == 1 or _flow.is_empty():
				_flow = g.arena.flow([a.position])
			o.move = (g.arena.next_step(_flow, g.pos) - g.pos).normalized()
			return o
	var mv := Vector2.ZERO
	if g.mag + g.reserve <= Tuning.LOW_AMMO:
		if _t % 20 == 1 or _flow.is_empty():
			_flow = g.arena.flow([Arena.SUPPLY])
		mv += (g.arena.next_step(_flow, g.pos) - g.pos).normalized() * 1.5
	elif d < 120.0:
		mv -= to.normalized()
	elif d > 210.0 or not o.shoot:
		if _t % 20 == 1 or _flow.is_empty():
			_flow = g.arena.flow([g.boss.position])
		mv += (g.arena.next_step(_flow, g.pos) - g.pos).normalized()
	mv += to.normalized().orthogonal() * (0.5 if int(_t / 200.0) % 2 else -0.5)
	for w: Array in g.warns.list:
		if w[4] < (0.35 if _human else 0.15):
			continue
		if w[0] == 1:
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
	o.move = (mv + push * 0.8).limit_length(1.0)
	return o
