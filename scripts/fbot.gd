extends Node
## Người chơi máy để kiểm tra: đi tới cầu dao, bắn con gần nhất, lùi khi bị áp sát.
var main: Node3D
var _f := PackedInt32Array()
var _ft := 0.0
var _react := 0.0
var _side := 1.0
var _log := 0.0

func _physics_process(dt: float) -> void:
	var p: Player = main.player
	if main.state != main.PLAY:
		if main.state == main.END and not Dev.has("shots"):
			get_tree().quit()
		return
	_log -= dt
	if _log <= 0.0 and Dev.has("log"):
		_log = 5.0
		print("%.0f hp=%.0f st=%d zeds=%d awake=%d kills=%d ammo=%s/%s pos=%s fps=%d" % [main.clock, p.hp, main.stage, main.zeds.size(), main.zeds.filter(func(z: Zed) -> bool: return z.st != Zed.IDLE).size(), main.kills, p.mags, p.ammo, p.position.snappedf(0.1), Engine.get_frames_per_second()])
	var tgt: Zed = null
	var bd := 22.0
	for z: Zed in main.zeds:
		var d := z.position.distance_to(p.position)
		if d < bd and (z.st != Zed.IDLE or d < 14.0) and p.world.sees(p.eye(), z.bone("Spine2")):
			bd = d
			tgt = z
	p.inp.fire = false
	p.inp.use = false
	var goal := Vector3.INF
	for b: Dictionary in p.world.breakers:
		if not b.on and (goal == Vector3.INF or b.front.distance_to(p.position) < goal.distance_to(p.position)):
			goal = b.front
	if main.stage == 2:
		goal = Vector3(p.world.lift.get_center().x, 0, p.world.lift.get_center().y)
	elif main.stage == 1:
		goal = Vector3(50, 0, 32)
	if p.ammo[0] < 60:
		for x: Dictionary in main.items:
			if x.k == "ammo" and x.at.distance_to(p.position) < 25.0:
				goal = x.at
	_ft -= dt
	if _ft <= 0.0 and goal != Vector3.INF:
		_ft = 0.4
		_f = p.world.flow_from(p.world.i(int(goal.x), int(goal.z)))
		_side = [-1.0, 1.0].pick_random()
	var mv := Vector3.ZERO
	if goal != Vector3.INF and p.position.distance_to(goal) > 0.7 and _f.size() > 0:
		mv = p.world.way(p.position, _f)
	if tgt:
		_react += dt
		var at := tgt.bone("Head") if bd < 9.0 and p.gun.gi == 0 else tgt.bone("Spine2")
		var v := at - p.eye()
		var meh := Dev.has("meh")
		if meh:   # ngắm run tay, phản ứng chậm như người mới chơi
			at = tgt.bone("Spine2")
			v = at - p.eye() + Vector3(sin(main.clock * 2.3), sin(main.clock * 3.1) * 0.8, cos(main.clock * 1.9)) * (0.12 + bd * 0.035)
		var ty := atan2(-v.x, -v.z)
		var tp := atan2(v.y, Vector2(v.x, v.z).length())
		var dy := wrapf(ty - p.yaw, -PI, PI)
		p.yaw += dy * minf(1.0, dt * (4.5 if meh else 9.0))
		p.pitch += (tp - p.pitch) * minf(1.0, dt * 9.0)
		p.inp.aim = bd > 8.0
		p.inp.fire = absf(dy) < 0.07 and _react > (0.45 if meh else 0.25) and (p.gun.gi == 0 or fmod(main.clock, 1.0) > 0.1)
		p.swap(1 if bd < 5.0 and p.mags[1] > 0 else 0)
		if bd < 3.2:
			mv = -Vector3(v.x, 0, v.z).normalized().rotated(Vector3.UP, 0.5 * _side)
			if bd < 1.7:
				p.try_dash()
		elif bd < 9.0:
			mv *= 0.2
	else:
		_react = 0.0
		p.inp.aim = false
		p.pitch = lerpf(p.pitch, -0.03, dt * 4.0)
		if mv != Vector3.ZERO:
			p.yaw += wrapf(atan2(-mv.x, -mv.z) - p.yaw, -PI, PI) * minf(1.0, dt * 6.0)
		if p.mags[0] < 12 and p.gun.gi == 0:
			p.reload()
		for b: Dictionary in p.world.breakers:
			if not b.on and p.position.distance_to(b.at) < 1.9:
				p.inp.use = true
				mv = Vector3.ZERO
	if p.hp < 50 and p.heal <= 0.0 and (tgt == null or bd > 6.0):
		p.use_kit()
	var l := Basis(Vector3.UP, p.yaw).inverse() * mv
	p.inp.move = Vector2(l.x, l.z)
	p.inp.run = tgt == null and main.stage != 1
