class_name Big
extends Node3D
## Kẻ Bọc Giáp, Kẻ Tái Sinh và The Furnace Warden. Hình người phóng to, đắp thêm giáp, ống, lõi lò bằng khối dựng sẵn.
enum { ARMOR, REVIVER, WARDEN }
var v3: View3
var v: Node2D
var kind := ARMOR
var rig: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var bone := {}
var yaw := 0.0
var speed := 0.0
var t := 0.0
var st := -1
var size := 1.45
var plates: Array = []         # giáp: rơi hết khi nổi điên
var hot: Array = []            # mảnh nóng đỏ
var core: MeshInstance3D
var core_l: OmniLight3D
var doll: Doll
var still := false
var _mats: Array[ShaderMaterial] = []
var _last := Vector2.INF
var _flinch := 0.0
var _step := 0.0
var _slime := 0.0
var _meshes: Array[MeshInstance3D] = []
var _links: Array[MeshInstance3D] = []
var _heat: StandardMaterial3D
var _smoke := 0.0
var hatch: Array = []

func setup(view: View3, who: Node2D) -> void:
	v3 = view
	v = who
	kind = WARDEN if who is BruteView or who == null else REVIVER if who is ReviverView else ARMOR
	size = [1.42, 1.62, 2.25][kind]
	rig = Rig.make(["riot2", "bare", "bare"][kind], ["giap", "mire", "warden"][kind])
	add_child(rig)
	rig.scale = Vector3.ONE * size
	sk = rig.find_children("*", "Skeleton3D", true, false)[0]
	ap = rig.find_children("*", "AnimationPlayer", true, false)[0]
	for b in sk.get_bone_count():
		bone[Rig.short(sk.get_bone_name(b))] = b
	for m: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
		m.set_instance_shader_parameter("gore", 0.25)
	ap.play("walk")
	_heat = StandardMaterial3D.new()
	_heat.albedo_color = Color(0.25, 0.05, 0.02)
	_heat.roughness = 0.6
	_heat.emission_enabled = true
	_heat.emission = Color(1.0, 0.25, 0.05)
	_heat.emission_energy_multiplier = 0.0
	match kind:
		ARMOR:
			_armor()
		REVIVER:
			_roots()
		WARDEN:
			_furnace()
	if who:
		_place(0.0)

func _on(n: String) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = sk.get_bone_name(bone[n])
	sk.add_child(at)
	return at

## Tấm giáp cong liền khối bọc quanh thân: r là bán kính dưới và trên, từ góc a tới b, mép có gờ và hàng đinh tán.
func _shell(to: Node3D, y0: float, y1: float, r0: float, r1: float, a: float, b: float, c: Color, rust := 0.55, z := 0.0, thick := 0.02, bulge := 0.0) -> MeshInstance3D:
	var g := Geo.begin()
	Geo.uvk = 4.0
	g.set_color(Color(0.5, 0, 0))
	var nu := maxi(6, int(absf(b - a) * 7.0))
	var nv := 7
	var f := func(i: float, j: float, o: float) -> Vector3:
		var u := lerpf(a, b, i / nu)
		var w := j / nv
		var r := lerpf(r0, r1, w) + sin(w * PI) * bulge + o
		return Vector3(sin(u) * r, lerpf(y0, y1, w), cos(u) * r + z)
	for i in nu:
		for j in nv:
			for side in 2:
				var o := thick * 0.5 if side == 0 else -thick * 0.5
				var q: Array = [f.call(i, j, o), f.call(i + 1, j, o), f.call(i + 1, j + 1, o), f.call(i, j + 1, o)]
				var n: Array = []
				for k in 4:
					var e: Vector3 = q[k] - Vector3(0, q[k].y, z)
					n.append((e.normalized() + Vector3(0, (r0 - r1) / maxf(0.01, absf(y1 - y0)) * 0.6 + (0.5 - (j + [0, 0, 1, 1][k]) / float(nv)) * -bulge * 8.0, 0)).normalized() * (1.0 if side == 0 else -1.0))
				var ix: Array = [0, 2, 1, 0, 3, 2] if side == 0 else [0, 1, 2, 0, 2, 3]
				for k: int in ix:
					g.set_normal(n[k])
					g.set_tangent(Plane(Vector3.UP.cross(n[k]).normalized(), 1.0))
					g.set_uv(Vector2((i + [0, 1, 1, 0][k]) * absf(b - a) / nu * r0, (j + [0, 0, 1, 1][k]) * absf(y1 - y0) / nv) * 5.0)
					g.add_vertex(q[k])
	g.set_color(Color(0.8, 0, 0))
	for w: float in [0.0, float(nv)]:      # gờ trên, gờ dưới
		for i in nu:
			Things.rod(g, f.call(i, w, 0.0), f.call(i + 1, w, 0.0), thick * 0.75, 6)
	if absf(b - a) < 6.0:
		for i: float in [0.0, float(nu)]:
			for j in nv:
				Things.rod(g, f.call(i, j, 0.0), f.call(i, j + 1, 0.0), thick * 0.75, 6)
	for i in range(1, nu, 2):
		for j: float in [0.7, nv - 0.7]:
			var p: Vector3 = f.call(i, j, thick * 0.6)
			Things.rod(g, p, p + (p - Vector3(0, p.y, z)).normalized() * thick * 0.35, thick * 0.42, 6)
	Geo.uvk = 5.0
	var m := Geo.done(g, Kit.metal(c, rust), to)
	m.layers = 2
	return m

func _armor() -> void:
	var c := Color(0.23, 0.25, 0.28)
	var chest := _on("Spine2")
	plates.append(_shell(chest, -0.20, 0.13, 0.172, 0.192, -1.35, 1.35, c, 0.55, 0.035, 0.020, 0.022))
	plates.append(_shell(chest, -0.04, 0.08, 0.222, 0.218, -0.8, 0.8, c.darkened(0.25), 0.6, 0.035, 0.020, 0.006))
	var belly := _on("Spine")
	plates.append(_shell(belly, -0.08, 0.12, 0.165, 0.172, -1.4, 1.4, c.darkened(0.15), 0.6, 0.025, 0.018, 0.008))
	for s: String in ["Left", "Right"]:
		var sg := 1.0 if s == "Left" else -1.0
		var sh := _on(s + "Arm")
		for k in 3:      # ba lớp giáp vai xếp như vảy
			plates.append(_shell(sh, -0.06 + k * 0.055, 0.05 + k * 0.06, 0.112 - k * 0.012, 0.085 - k * 0.012, -PI, PI, c.lightened(0.03 * k), 0.55, 0.0, 0.014, 0.012))
		var g := Geo.begin()
		g.set_color(Color(0.6, 0, 0))
		for k in 3:      # gai hàn trên vai
			Geo.tube(g, Transform3D(Basis(Vector3.UP, PI * 0.5 * sg) * Basis(Vector3.RIGHT, 0.4), Vector3(0.13 * sg, 0.02 + k * 0.05, 0.05 - k * 0.05)), 0.002, 0.014, 0.12, 9, false)
		var m := Geo.done(g, Kit.metal(c, 0.55), sh)
		m.layers = 2
		plates.append(m)
		var fa := _on(s + "ForeArm")
		plates.append(_shell(fa, 0.02, 0.24, 0.065, 0.058, -PI, PI, c.darkened(0.1), 0.6, 0.0, 0.016))
		var lg := _on(s + "Leg")
		plates.append(_shell(lg, 0.02, 0.32, 0.085, 0.07, -1.6, 1.6, c.darkened(0.2), 0.62, 0.0, 0.018))
	var hd := _on("Head")       # mặt nạ hàn
	plates.append(_shell(hd, -0.045, 0.185, 0.100, 0.112, -1.6, 1.6, c.lightened(0.05), 0.55, 0.020, 0.012, 0.010))
	var g2 := Geo.begin()
	Geo.block(g2, Transform3D(Basis(), Vector3(0, 0.085, 0.138)), Vector3(0.125, 0.018, 0.012), 0.003)
	var eye := Geo.done(g2, Kit.flat(Color(1.0, 0.22, 0.06), 5.0), hd, false)
	eye.layers = 2
	core_l = Kit.omni(self, Vector3(0, 1.8, 0.6), Color(1.0, 0.35, 0.15), 0.8, 4.0, 1.0)
	# lưng hở thịt: chỗ bắn được
	var bk := _on("Spine2")
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.26
	core = Kit.mesh(bk, s, Kit.flat(Color(0.85, 0.12, 0.06), 0.8, 0.15), Transform3D(Basis().scaled(Vector3(1.1, 1.2, 0.45)), Vector3(0, -0.02, -0.135)), false)
	core.layers = 2

func _roots() -> void:
	var m := Kit.pbr("bark_brown_02", 1.0, Color(0.42, 0.44, 0.26), 0.0, false)
	for x: Array in [["Spine2", 9, 0.17], ["Spine", 6, 0.15], ["LeftArm", 4, 0.06], ["RightArm", 4, 0.06], ["LeftForeArm", 4, 0.05], ["RightForeArm", 5, 0.05], ["LeftUpLeg", 4, 0.08], ["RightUpLeg", 4, 0.08], ["Head", 5, 0.09]]:
		var at := _on(x[0])
		var g := Geo.begin()
		for i in int(x[1]):
			var a: float = i * 2.4 + x[2] * 40.0
			var p := Vector3(cos(a) * x[2], randf_range(-0.12, 0.10), sin(a) * x[2])
			var d := Vector3(cos(a) * 0.6, 0.9 if i % 3 else -0.5, sin(a) * 0.6)
			var r := 0.020
			for k in 6:
				d = (d + Vector3(sin(a * 3.0 + k), cos(k * 1.7 + a), sin(k * 2.3)) * 0.55).normalized()
				var q := p + d * 0.055
				Things.rod(g, p, q, r, 6)
				p = q
				r *= 0.80
		Geo.done(g, m, at).layers = 2
	core_l = Kit.omni(self, Vector3(0, 1.9, 0.6), Color(0.35, 1.0, 0.45), 0.9, 5.0, 1.0)

func _furnace() -> void:
	var c := Color(0.20, 0.13, 0.10)
	# thân to bè, tay quá khổ
	for x: Array in [["LeftArm", 1.22], ["RightArm", 1.22], ["LeftForeArm", 1.10], ["RightForeArm", 1.10], ["LeftHand", 1.18], ["RightHand", 1.18], ["Head", 0.86], ["Spine1", 1.10]]:
		_mold[x[0]] = x[1]
	var chest := _on("Spine2")
	plates.append(_shell(chest, -0.20, 0.13, 0.155, 0.182, -1.55, -0.62, c, 0.7, 0.03, 0.022, 0.02))
	plates.append(_shell(chest, -0.20, 0.13, 0.155, 0.182, 0.62, 1.55, c, 0.7, 0.03, 0.022, 0.02))
	for s: float in [-1.0, 1.0]:       # hai cánh cửa lò trên ngực
		var h := Node3D.new()
		h.position = Vector3(s * 0.118, -0.03, 0.180)
		chest.add_child(h)
		var g := Geo.begin()
		g.set_color(Color(0.6, 0, 0))
		Geo.block(g, Transform3D(Basis(), Vector3(-s * 0.055, 0, 0)), Vector3(0.112, 0.30, 0.03), 0.006)
		for k in 3:
			Geo.block(g, Transform3D(Basis(), Vector3(-s * 0.055, -0.10 + k * 0.10, 0.02)), Vector3(0.10, 0.02, 0.014), 0.003)
		Geo.done(g, Kit.metal(c.lightened(0.06), 0.65), h).layers = 2
		hatch.append([h, s])
	var sp := SphereMesh.new()
	sp.radius = 0.12
	sp.height = 0.24
	core = Kit.mesh(chest, sp, Kit.flat(Color(1.0, 0.45, 0.10), 6.0), Transform3D(Basis().scaled(Vector3(0.95, 1.15, 0.5)), Vector3(0, -0.03, 0.150)), false)
	core.layers = 2
	core_l = Kit.omni(self, Vector3(0, 2.9, 1.2), Color(1.0, 0.42, 0.12), 3.0, 13.0, 2.0)
	var g3 := Geo.begin()       # ống khói trên lưng
	g3.set_color(Color(0.7, 0, 0))
	for x: float in [-0.13, 0.13]:
		Geo.tube(g3, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.25) , Vector3(x, 0.12, -0.24)), 0.052, 0.062, 0.52, 16)
		Geo.tube(g3, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.25), Vector3(x, 0.34, -0.30)), 0.068, 0.068, 0.05, 16)
	Geo.block(g3, Transform3D(Basis(), Vector3(0, -0.02, -0.20)), Vector3(0.34, 0.34, 0.12), 0.03)
	Geo.done(g3, Kit.metal(Color(0.16, 0.12, 0.11), 0.7), chest).layers = 2
	for s: String in ["Left", "Right"]:
		var sg := 1.0 if s == "Left" else -1.0
		var sh := _on(s + "Arm")
		for k in 3:
			plates.append(_shell(sh, -0.07 + k * 0.060, 0.05 + k * 0.065, 0.125 - k * 0.013, 0.095 - k * 0.013, -PI, PI, c.lightened(0.02 * k), 0.72, 0.0, 0.016, 0.014))
		var fa := _on(s + "ForeArm")
		plates.append(_shell(fa, 0.03, 0.23, 0.060, 0.072, -PI, PI, c.darkened(0.1), 0.72, 0.0, 0.016, 0.008))
		var hd := _on(s + "Hand")       # nắm đấm thép nung đỏ
		var g4 := Geo.begin()
		for k in 4:      # đốt ngón thép
			Geo.block(g4, Transform3D(Basis(), Vector3(-0.036 + k * 0.024, 0.105, 0.012)), Vector3(0.021, 0.055, 0.036), 0.007)
		Geo.block(g4, Transform3D(Basis(), Vector3(0, 0.055, 0.010)), Vector3(0.095, 0.060, 0.044), 0.014)
		var f := Geo.done(g4, _heat, hd)
		f.layers = 2
		hot.append(f)
		var lg := _on(s + "Leg")
		plates.append(_shell(lg, 0.02, 0.34, 0.082, 0.068, -1.9, 1.9, c.darkened(0.2), 0.72, 0.0, 0.016, 0.010))
	var hd2 := _on("Head")
	plates.append(_shell(hd2, 0.10, 0.235, 0.112, 0.070, -PI, PI, c.lightened(0.04), 0.7, 0.012, 0.014, 0.022))
	plates.append(_shell(hd2, -0.05, 0.075, 0.098, 0.112, -1.3, 1.3, c.darkened(0.1), 0.7, 0.018, 0.014, 0.006))
	var g5 := Geo.begin()
	for x: float in [-0.04, 0.04]:
		Geo.block(g5, Transform3D(Basis(Vector3.BACK, x * 6.0), Vector3(x, 0.088, 0.112)), Vector3(0.042, 0.013, 0.012), 0.003)
	Geo.done(g5, Kit.flat(Color(1.0, 0.65, 0.18), 7.0), hd2, false).layers = 2

var _mold := {}

func _place(dt: float) -> void:
	var p: Vector2 = v.position
	if _last == Vector2.INF:
		_last = p
	var d := (p - _last) / 16.0
	_last = p
	if dt > 0.0 and d.length() < 3.0:
		speed = lerpf(speed, minf(d.length() / dt, 16.0), minf(1.0, dt * 8.0))
	var to := yaw
	if kind == WARDEN:
		var b: BruteView = v
		if b.state in [Brute.AIM, Brute.CHARGE]:
			to = PI * 0.5 - b.ang
		elif d.length() > 0.006:
			to = atan2(d.x, d.y)
		elif not still:
			var foe := v3.nearest_man(p)
			if foe != Vector2.INF:
				to = atan2(foe.x - p.x, foe.y - p.y)
	else:
		to = PI * 0.5 - (v as EliteView).face
	yaw += wrapf(to - yaw, -PI, PI) * minf(1.0, dt * 6.0)
	var h := 0.0
	if kind == WARDEN and (v as BruteView)._air > 0.0:
		var b: BruteView = v
		h = sin(clampf(b._air / b._air_n, 0.0, 1.0) * PI) * 6.0
	elif kind == REVIVER and v.state == Reviver.JUMP:
		h = 1.3
	position = Vector3(p.x / 16.0, h - v3.sink(p), p.y / 16.0)
	rotation.y = yaw

func tick(dt: float) -> void:
	t += dt
	visible = v.visible
	_place(dt)
	var s: int = v.state
	if s != st:
		st = s
		t = 0.0
		_begin()
	var f: float = v._flash
	if f > 0.95:
		_flinch = 0.6
	_flinch = lerpf(_flinch, 0.0, minf(1.0, dt * 8.0))
	_step -= dt * speed
	if _step <= 0.0 and speed > 0.4:
		_step = 1.7 if kind != WARDEN else 2.3
		v3.sound("slam" if kind == WARDEN else "tread", position, -9.0 if kind == WARDEN else 0.0, 0.8 if kind == WARDEN else 0.5)
		if kind == WARDEN:
			v3.kick(position, 1.6)
	_pose(dt)
	_dress(dt)
	_chain()

func _begin() -> void:
	if kind == WARDEN:
		match st:
			Brute.SLAM:
				ap.play("attack2", 0.2)
				ap.seek(0.1, true)
			Brute.ROAR:
				ap.play("scream", 0.2)
			Brute.CROUCH:
				ap.play("idle", 0.2)
		return
	match st:
		Elite.SLAM, Elite.KICK, Elite.SPIN:
			ap.play("attack2" if st == Elite.SLAM else "attack", 0.15)
			ap.seek(0.15, true)
		Elite.HOWL, Reviver.SPRAY, Reviver.ROOTS:
			ap.play("scream", 0.15)
		Elite.HOOK, Elite.AIM:
			ap.play("attack", 0.15)
			ap.seek(0.3, true)

func _pose(dt: float) -> void:
	var w := String(ap.current_animation)
	var sp := 1.0
	var bend := Vector3.ZERO
	var walk := st == 0
	if kind == WARDEN:
		match st:
			Brute.SLAM:
				sp = 1.15
			Brute.ROAR:
				sp = 0.9
			Brute.AIM:
				w = "idle"
				bend.x = 0.55
			Brute.CHARGE:
				w = "run"
				sp = 1.25
				bend.x = 0.45
			Brute.DAZED:
				w = "idle"
				bend = Vector3(0.75, 0, sin(t * 2.0) * 0.12)
			Brute.CROUCH:
				w = "idle"
				bend.x = 0.7
			Brute.AIR:
				w = "idle"
				bend.x = 0.3
	else:
		match st:
			Elite.SLAM, Elite.KICK:
				sp = 1.3
			Elite.SPIN:
				sp = 1.0
				rig.rotation.y += dt * 13.0
			Elite.HOWL, Reviver.SPRAY:
				sp = 1.0
			Elite.RUSH:
				w = "run2"
				sp = 1.4
				bend.x = 0.35
			Elite.AIM:
				sp = 0.12
				bend.x = 0.3
			Elite.HOOK, Elite.REEL:
				sp = 0.10
			Elite.DAZED, Reviver.GETUP:
				w = "idle"
				bend = Vector3(0.7, 0, sin(t * 3.0) * 0.12)
			Reviver.LIE:
				w = "death"
				sp = 2.2
	if st != Elite.SPIN or kind == WARDEN:
		rig.rotation.y = lerp_angle(rig.rotation.y, 0.0, minf(1.0, dt * 10.0))
	if walk:
		w = "idle" if speed < 0.15 or still else "walk" if speed < 1.6 * size * 0.7 else "run"
		sp = clampf(speed / (0.36 * size), 0.5, 4.0) if w == "walk" else clampf(speed / (3.3 * size) * 1.4, 0.6, 1.8) if w == "run" else 0.8
	if w != ap.current_animation and w != "" and not (w == "death" and ap.assigned_animation == "death"):
		ap.play(w, 0.25)
	ap.speed_scale = sp
	ap.advance(dt)
	bend.x += _flinch * -0.25
	for n: String in ["Spine", "Spine1"]:
		sk.set_bone_pose_rotation(bone[n], sk.get_bone_pose_rotation(bone[n]) * Quaternion.from_euler(bend * 0.5))
	if st in [Elite.HOOK, Elite.REEL] and kind != WARDEN:       # tay phải vươn thẳng ra giữ xích
		_reach(dt)
	for n: String in _mold:
		sk.set_bone_pose_scale(bone[n], Vector3.ONE * _mold[n])

func _reach(_dt: float) -> void:
	var b: int = bone["RightArm"]
	var g := sk.get_bone_global_pose(b)
	var k := sk.get_bone_global_pose(bone["RightForeArm"]).origin
	var q := Quaternion((k - g.origin).normalized(), Vector3(0, 0.05, 1).normalized())
	var pg := sk.get_bone_global_pose(sk.get_bone_parent(b))
	sk.set_bone_pose_rotation(b, (pg.basis.orthonormalized().inverse() * (Basis(q) * g.basis.orthonormalized())).get_rotation_quaternion())
	sk.set_bone_pose_rotation(bone["RightForeArm"], Quaternion.IDENTITY)

func _dress(dt: float) -> void:
	match kind:
		ARMOR:
			var e: EliteView = v
			for p: MeshInstance3D in plates:
				if p.visible and e.rage and not e.red:
					v3.fx3.spray(p.global_position, -PI / 2, 4, Color("98a1aa"), 120.0)
				p.visible = not e.rage or e.red
			core_l.light_energy = 2.6 if e.red else 1.6 if e.rage else 0.7
			core_l.light_color = Color(1.0, 0.25, 0.08) if e.red or e.rage else Color(1.0, 0.45, 0.25)
			for m in _meshes:
				m.set_instance_shader_parameter("state", Vector4(0, 0.0, 1.0 if e.rage or e.red else 0.0, 0))
			if e.red != _was_red:
				_was_red = e.red
				for p: MeshInstance3D in plates:
					p.material_overlay = _over() if e.red else null
		REVIVER:
			var e: ReviverView = v
			_slime = move_toward(_slime, 1.0 if e.slimy else 0.0, dt * 0.8)
			var lie := e.state == Reviver.LIE
			for m in _meshes:
				m.set_instance_shader_parameter("state", Vector4(0.6 if lie else 0.0, 0, 0.0 if e.slimy else 1.0, _slime * 1.6))
			core_l.light_color = Color(0.35, 1.0, 0.45) if e.slimy else Color(1.0, 0.4, 0.15)
			core_l.light_energy = 0.9 + 0.3 * sin(t * 5.0)
		WARDEN:
			var b: BruteView = v
			for x: Array in hatch:
				x[0].rotation.y = lerpf(x[0].rotation.y, x[1] * (1.9 if b.open else 0.12 * (1.0 - b.armor)), minf(1.0, dt * 6.0))
			core.scale = Vector3(0.95, 1.15, 0.5) * (1.0 + 0.08 * sin(t * 9.0)) * (1.15 if b.open else 1.0)
			core_l.light_energy = (6.5 if b.open else 2.0 + 0.8 * b.stage) + 0.6 * sin(t * 13.0)
			_heat.emission_energy_multiplier = lerpf(_heat.emission_energy_multiplier, 2.6 if b.state in [Brute.SLAM, Brute.CHARGE, Brute.AIM] else 0.25 + b.stage * 0.25, minf(1.0, dt * 4.0))
			for p: MeshInstance3D in plates:
				p.visible = b.stage < 3
			for m in _meshes:
				m.set_instance_shader_parameter("state", Vector4(0, 0, 1.0 if b.stage == 3 else 0.0, 0))
			_smoke -= dt
			if _smoke <= 0.0 and visible:
				_smoke = 0.16
				var w := sk.global_transform * sk.get_bone_global_pose(bone["Spine2"])
				for x: float in [-0.13, 0.13]:
					v3.fx3.puff(w * Vector3(x, 0.42, -0.32), Vector3(0, 1.3, 0), 0.3, 1.5, 1.6, Color(0.05, 0.045, 0.045, 0.55))
				if b.stage == 3 or b.open:
					v3.fx3.fire(w * Vector3(randf_range(-0.2, 0.2), 0.3, -0.25), Vector3(0, 1.8, 0), 0.6, 1.0, 0.35)

var _was_red := false
static var _ov: StandardMaterial3D
static func _over() -> StandardMaterial3D:
	if _ov == null:
		_ov = StandardMaterial3D.new()
		_ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ov.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ov.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ov.albedo_color = Color(1.0, 0.20, 0.03, 0.75)
	return _ov

## Xích của Kẻ Bọc Giáp, sợi rễ của Kẻ Tái Sinh.
func _chain() -> void:
	var tip := Vector3.INF
	if v is EliteView:
		var e: EliteView = v
		if is_instance_valid(e.prey) and e.state == Elite.REEL:
			tip = v3.at3(e.prey.position, 1.1)
		elif e._fly > 0.0:
			tip = v3.at3(e.position + e._dir * Tuning.HOOK_SPEED * (e._fly_n - e._fly), 1.1)
	var n := 0
	if tip != Vector3.INF:
		var a := sk.global_transform * sk.get_bone_global_pose(bone["RightHand"]).origin
		n = clampi(int(a.distance_to(tip) / 0.13), 1, 90)
		while _links.size() < n:
			var c := CapsuleMesh.new()
			c.radius = 0.026 if kind == ARMOR else 0.045
			c.height = 0.17
			c.radial_segments = 8
			c.rings = 2
			_links.append(Kit.mesh(v3, c, Kit.metal(Color(0.45, 0.46, 0.48), 0.4) if kind == ARMOR else Kit.pbr("bark_brown_02", 1.0, Color(0.35, 0.5, 0.25))))
		var d := (tip - a).normalized()
		var b := Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		for i in n:
			var k := float(i) / n
			_links[i].transform = Transform3D(b * Basis(Vector3.UP, PI * 0.5 * (i % 2)), a.lerp(tip, k) + Vector3(0, -sin(k * PI) * 0.15 + sin(i * 0.8 + t * 20.0) * 0.02, 0))
	for i in _links.size():
		_links[i].visible = i < n

func fall() -> void:
	for l in _links:
		l.queue_free()
	_links.clear()
	if kind == WARDEN:
		v3.fx3.boom3(position + Vector3(0, 2.0, 0), 2.0)
	var d := Doll.new(sk, bone, v3.land, Vector3(sin(yaw), 0, cos(yaw)) * 1.5)
	doll = d
	if core_l:
		core_l.light_energy = 0.0
	set_process(true)

var _acc := 0.0
var _gone := 0.0
func _process(dt: float) -> void:
	if doll == null:
		return
	_gone += dt
	_acc = minf(_acc + dt, 0.05)
	while _acc >= 1.0 / 60.0:
		_acc -= 1.0 / 60.0
		doll.step()
	if _gone > 24.0:
		queue_free()
