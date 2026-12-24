class_name Bot
## Người chơi máy, chỉ dùng để kiểm tra game (tham số --bot). Không có trong trận thật.
var g: Game
var _flow := PackedInt32Array()
var _t := 0
var _dodge := 0

func think() -> Dictionary:
	_t += 1
	_dodge -= 1
	var o := {"move": Vector2.ZERO, "aim": g.aim, "shoot": false, "dodge": false, "reload": false, "use": false, "skill": false}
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
	if near and bd < 240.0 and not Dev.has("idle"):
		o.aim = (near.node.position - g.pos).angle() + randf_range(-0.06, 0.06)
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
			if g.use_target() == "fix" and g.gen.frac < 0.85 and bd > 60.0:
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
