class_name Giant
extends Node3D
## The Mireborn: thân người khổng lồ phủ bùn rễ, một con mắt người giữa ngực, hai cánh tay dài uốn cong tính trong shader.
const SIZE := 5.2
var v3: View3
var up := 0.0               # đã trồi lên bao nhiêu
var bare := 0.0
var fury := 0.0
var flash := 0.0
var sick := false
var mouth := 0.0
var lid := 1.0
var dry := false
var raise := false
var eye_to := Vector2.ZERO
var _p := Vector2.INF
var _t := 0.0
var _rig: Node3D
var _sk: Skeleton3D
var _ap: AnimationPlayer
var _bone := {}
var _mat: ShaderMaterial       # thịt của tay, bướu, viền mắt
var _skin: ShaderMaterial
var _slime := 1.0
var _eye: Node3D
var _iris: Node3D
var _lids: Array = []
var _arm: Array = []           # {tube, hand, on, at, high, road}
var _big := {}
var _body: Node3D
var _yaw := 0.0
var _light: OmniLight3D
static var _tube: ArrayMesh

func _ready() -> void:
	_mat = _flesh()
	_body = Node3D.new()
	add_child(_body)
	_rig = Rig.make("bare", "mire")
	_body.add_child(_rig)
	_rig.scale = Vector3.ONE * SIZE
	_sk = _rig.find_children("*", "Skeleton3D", true, false)[0]
	_ap = _rig.find_children("*", "AnimationPlayer", true, false)[0]
	for b in _sk.get_bone_count():
		_bone[Rig.short(_sk.get_bone_name(b))] = b
	for mi: MeshInstance3D in _rig.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 12.0
		mi.set_instance_shader_parameter("gore", 0.3)
		for i in mi.mesh.get_surface_count():
			var sm := mi.get_active_material(i)
			if sm is ShaderMaterial:
				sm = sm.duplicate()
				sm.set_shader_parameter("mud", 1.0)
				sm.set_shader_parameter("mud_c", Kit.pic("roots_diff"))
				sm.set_shader_parameter("mud_n", Kit.pic("roots_nor_gl"))
				mi.set_surface_override_material(i, sm)
		mi.set_instance_shader_parameter("state", Vector4(0, 0, 0, 1.0))
	_ap.play("idle")
	_lumps()
	_eyeball()
	for i in 2:
		_arm.append(_limb(1.0))
	_big = _limb(1.25)
	_light = Kit.omni(self, Vector3.ZERO, Color(0.80, 1.0, 0.86), 0.0, 22.0, 1.5)

func _flesh() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/v3/flesh.gdshader")
	m.set_shader_parameter("noise", Geo.tex("noise"))
	m.set_shader_parameter("skin_c", Kit.pic("roots_diff"))
	m.set_shader_parameter("skin_n", Kit.pic("roots_nor_gl"))
	m.set_shader_parameter("base", Color(0.30, 0.15, 0.11))
	m.set_shader_parameter("vein", Color(0.30, 0.70, 0.25))
	m.set_shader_parameter("k", 0.42)
	m.set_shader_parameter("fine", 0.85)
	m.set_shader_parameter("swell", 0.12)
	return m

func _on(n: String) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = _sk.get_bone_name(_bone[n])
	_sk.add_child(at)
	return at

## Bướu bùn, rễ cây và xác cây đâm ra khắp người.
func _lumps() -> void:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 22
	s.rings = 12
	for x: Array in [["Spine2", 0.0, 0.10, -0.16, 0.62, 0.50, 0.40], ["Spine2", 0.17, 0.14, -0.05, 0.34, 0.30, 0.34], ["Spine2", -0.17, 0.12, -0.05, 0.36, 0.34, 0.34], ["Spine1", 0.0, -0.05, 0.02, 0.44, 0.40, 0.36], ["Hips", 0.0, 0.02, 0.0, 0.62, 0.42, 0.56], ["LeftUpLeg", 0.0, 0.12, 0.0, 0.34, 0.6, 0.34], ["RightUpLeg", 0.0, 0.12, 0.0, 0.34, 0.6, 0.34], ["LeftArm", 0.0, 0.05, 0.0, 0.24, 0.30, 0.24], ["RightArm", 0.0, 0.05, 0.0, 0.24, 0.30, 0.24], ["Head", 0.0, 0.16, -0.05, 0.26, 0.20, 0.26]]:
		var at := _on(x[0])
		var o := Kit.mesh(at, s, _mat, Transform3D(Basis().scaled(Vector3(x[4], x[5], x[6])), Vector3(x[1], x[2], x[3])))
		o.extra_cull_margin = 8.0
	var bark := Kit.pbr("bark_brown_02", 3.0, Color(0.40, 0.40, 0.26))
	for x: Array in [["Spine2", 16, 0.24], ["Head", 9, 0.10], ["Spine1", 8, 0.20], ["LeftArm", 6, 0.10], ["RightArm", 6, 0.10], ["LeftForeArm", 4, 0.06], ["RightForeArm", 4, 0.06]]:
		var at := _on(x[0])
		var g := Geo.begin()
		for i in int(x[1]):
			var a: float = i * 2.4 + x[2] * 40.0
			var p := Vector3(cos(a) * x[2] * 0.8, 0.05 + 0.10 * sin(i * 1.7), sin(a) * x[2] * 0.8 - 0.05)
			var d := Vector3(cos(a) * 0.7, 0.8, sin(a) * 0.7 - 0.3).normalized()
			var r := 0.020
			for k in 7:
				d = (d + Vector3(sin(a * 3.0 + k * 1.3), cos(k * 1.7 + a) * 0.6, sin(k * 2.3 + a)) * 0.45).normalized()
				var q := p + d * 0.055
				Things.rod(g, p, q, r, 7)
				p = q
				r *= 0.80
		Geo.done(g, bark, at).layers = 2

func _eyeball() -> void:
	var at := _on("Spine2")
	_eye = Node3D.new()
	_eye.position = Vector3(0, -0.06, 0.155)
	at.add_child(_eye)
	var s := SphereMesh.new()
	s.radius = 0.105
	s.height = 0.21
	s.radial_segments = 36
	s.rings = 20
	var w := Kit.flat(Color(0.86, 0.82, 0.72), 0.12, 0.05)
	Kit.mesh(_eye, s, w)
	_iris = Node3D.new()
	_eye.add_child(_iris)
	for x: Array in [[0.052, Color(0.30, 0.42, 0.22), 0.5, 0.0955], [0.044, Color(0.55, 0.62, 0.25), 0.9, 0.0995], [0.024, Color(0.0, 0.0, 0.0), 0.0, 0.1025]]:
		var c := SphereMesh.new()
		c.radius = x[0]
		c.height = x[0] * 0.5
		Kit.mesh(_iris, c, Kit.flat(x[1], x[2], 0.04), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, x[3] - 0.004)), false)
	var g := Geo.begin()      # mạch máu
	for i in 14:
		var a := i * TAU / 14.0
		var p := Vector3(cos(a), sin(a), 0.35).normalized() * 0.1055
		for k in 5:
			var q := (p + Vector3(-sin(a + k), cos(a * 2.0 + k), 0) * 0.008 + Vector3(-cos(a), -sin(a), 0.4) * 0.010).normalized() * 0.1055
			Things.rod(g, p, q, 0.0011, 4)
			p = q
	Geo.done(g, Kit.flat(Color(0.55, 0.02, 0.02), 0.3), _eye, false)
	for sd: float in [1.0, -1.0]:      # hai mí thịt
		var h := Node3D.new()
		_eye.add_child(h)
		var r := SphereMesh.new()
		r.radius = 0.122
		r.height = 0.244
		r.is_hemisphere = true
		r.height = 0.122
		r.radial_segments = 30
		r.rings = 10
		Kit.mesh(h, r, _mat, Transform3D(Basis(Vector3.RIGHT, 0.0 if sd > 0.0 else PI), Vector3.ZERO))
		_lids.append([h, sd])
	var ring := Geo.begin()
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		Things.rod(ring, Vector3(cos(a) * 0.135, sin(a) * 0.115, 0.0), Vector3(cos(b) * 0.135, sin(b) * 0.115, 0.0), 0.034, 9)
	Geo.done(ring, _mat, _eye)

func _limb(k: float) -> Dictionary:
	if _tube == null:
		var st := Geo.begin()
		var nz := 46
		var ns := 16
		for i in nz:
			for j in ns:
				for q: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
					var a: float = TAU * (j + q[1]) / ns
					st.set_normal(Vector3(cos(a), sin(a), 0))
					st.add_vertex(Vector3(cos(a), sin(a), float(i + q[0]) / nz))
		st.index()
		_tube = st.commit()
	var m := _flesh()
	m.set_shader_parameter("bend", 1.0)
	var t := Kit.mesh(self, _tube, m)
	t.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	var h := Node3D.new()
	add_child(h)
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	Kit.mesh(h, s, m_hand(), Transform3D(Basis().scaled(Vector3(2.3, 1.1, 2.4) * k), Vector3(0, 0.55, 0)))
	var ends: Array = []
	var g := Geo.begin()        # năm ngón có móng
	for i in 5:
		var a: float = -0.85 + i * 0.42 if i > 0 else -1.75
		var d := Vector3(sin(a), 0.35, cos(a))
		var p := Vector3(sin(a) * 0.85, 0.65, cos(a) * 0.95) * k
		var r := 0.30 * k * (0.9 if i in [0, 4] else 1.0)
		for j in 6:
			d = (d + Vector3(0, -0.36, 0)).normalized()
			var q := p + d * 0.40 * k
			q.y = maxf(q.y, 0.14)
			Things.rod(g, p, q, r, 12)
			p = q
			r *= 0.86
		ends.append([p, d])
	Geo.done(g, m_hand(), h)
	var c := Geo.begin()
	for x: Array in ends:
		var p: Vector3 = x[0]
		var d: Vector3 = Vector3(x[1].x, 0.10, x[1].z).normalized()
		p -= d * 0.16 * k
		var r := 0.105 * k
		for j in 6:      # móng cong, nhọn dần, cắm từ trong đầu ngón
			var q := p + d * 0.13 * k
			Things.rod(c, p, q, r, 10)
			p = q
			d = (d + Vector3(0, -0.22, 0)).normalized()
			r *= 0.74
	Geo.done(c, Kit.flat(Color(0.13, 0.11, 0.07), 0.0, 0.35), h)
	return {"tube": t, "m": m, "hand": h, "on": false, "at": Vector2.ZERO, "high": 0.0, "road": false, "k": k}

func m_hand() -> ShaderMaterial:
	return _mat

## Chỗ đứng: đổi chỗ xa thì nhảy hẳn, gần thì trượt.
func place(p: Vector2, dt: float) -> void:
	_p = p if _p == Vector2.INF or _p.distance_to(p) > 60.0 else _p.lerp(p, minf(1.0, dt * 12.0))

func hand(i: int, on: bool, at: Vector2, high: float, road: bool) -> void:
	var a: Dictionary = _arm[i]
	a.on = on
	a.at = at
	a.high = high
	a.road = road

func sweep(on: bool, at: Vector2, high: float) -> void:
	_big.on = on
	_big.at = at
	_big.high = high

func _shoulder(i: int) -> Vector3:
	var b: int = _bone["LeftArm" if i == 0 else "RightArm"]
	return _sk.global_transform * _sk.get_bone_global_pose(b).origin

func tick(dt: float) -> void:
	_t += dt
	var on := up > 0.02
	_body.visible = on
	_light.visible = on
	_slime = move_toward(_slime, 1.0 - bare, dt * 0.7)
	for m: ShaderMaterial in [_mat, _arm[0].m, _arm[1].m, _big.m]:
		m.set_shader_parameter("slime", 0.15 + 0.85 * _slime)
		m.set_shader_parameter("base", Color(0.24, 0.17, 0.10).lerp(Color(0.20, 0.065, 0.048), 1.0 - _slime))
		m.set_shader_parameter("hit", flash)
		m.set_shader_parameter("fury", fury * (0.7 + 0.3 * sin(_t * 14.0)))
		m.set_shader_parameter("beat", 2.4 if fury > 0.0 else 0.5 if sick else 1.0)
	if on:
		var base := Kit.v3(_p)
		var tall := 8.6
		var water := -0.25 if dry else -3.1       # ở hồ thì ngập tới hông
		var shake := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.06 if fury > 0.0 or sick else 0.0)
		_body.position = base + Vector3(sin(_t * 0.9) * 0.15, water - (1.0 - up) * tall, 0) + shake
		var to := Kit.v3(eye_to) - base
		_yaw = lerp_angle(_yaw, atan2(to.x, to.z), minf(1.0, dt * 2.0))
		_body.rotation = Vector3(0.10 + (0.32 if sick else 0.0) + 0.03 * sin(_t * 1.3), clampf(wrapf(_yaw, -PI, PI), -3.2, 3.2), 0.03 * sin(_t * 0.8))
		_light.position = _body.position + Vector3(0, 7.0, 0) + Vector3(sin(_yaw), 0, cos(_yaw)) * 4.0
		_light.light_energy = 1.7 * up
		_light.light_color = Color(1.0, 0.45, 0.3) if fury > 0.0 else Color(0.80, 1.0, 0.86)
		var clip := "scream" if mouth > 0.5 else "idle"
		if _ap.current_animation != clip:
			_ap.play(clip, 0.4)
		_ap.speed_scale = 0.55 if clip == "idle" else 0.5
		_ap.advance(dt)
		for i in 2:
			var s: String = ["LeftArm", "RightArm"][i]
			var off: bool = _arm[i].on or _big.on and i == 0 or raise
			_sk.set_bone_pose_scale(_bone[["LeftForeArm", "RightForeArm"][i]], Vector3.ONE * (0.01 if off else 1.25))
			_sk.set_bone_pose_scale(_bone[s], Vector3.ONE * 1.25)
		_sk.set_bone_pose_scale(_bone["Head"], Vector3.ONE * 0.78)
		var e := (_eye.global_transform.affine_inverse() * (Kit.v3(eye_to, 1.4))).normalized()
		var lk := Vector3(clampf(e.x, -0.45, 0.45), clampf(e.y, -0.42, 0.35), 1.0)
		_iris.basis = _iris.basis.slerp(Basis.looking_at(-lk, Vector3.UP), minf(1.0, dt * 6.0))
		for l: Array in _lids:
			var open := lerpf(0.02, 0.95, lid) - (0.8 if fmod(_t, 4.3) < 0.12 else 0.0) * lid
			l[0].rotation.x = -l[1] * open
	for i in 2:
		_reach(_arm[i], _shoulder(i) if on else Vector3.INF, i)
	_reach(_big, _shoulder(0) if on else Vector3.INF, 0)

func _reach(a: Dictionary, from: Vector3, i: int) -> void:
	var show: bool = a.on or raise and a != _big and from != Vector3.INF
	a.tube.visible = show
	a.hand.visible = show
	if not show:
		return
	var h := Kit.v3(a.at, a.high - v3.sink(a.at))
	if raise and not a.on:      # giơ hai tay lên trời
		h = from + Vector3(-3.2 if i == 0 else 3.2, 6.5 + sin(_t * 9.0 + i) * 0.2, 0.5)
	if a.road or from == Vector3.INF:      # trên con đường: tay vươn từ dưới nước lên
		from = Vector3(h.x + 1.6, -1.6, 17.0 if h.z > 18.0 else h.z - 5.0)
	var wrist: Vector3 = h + Vector3(0, 0.9 * a.k, 0)
	var d := wrist - from
	var mid := (from + wrist) * 0.5 + Vector3(0, 3.0 + d.length() * 0.22, 0)
	if a == _big:
		mid = (from + wrist) * 0.5 + Vector3(0, -0.6, 0)
	a.m.set_shader_parameter("p0", from)
	a.m.set_shader_parameter("p1", mid)
	a.m.set_shader_parameter("p2", wrist)
	a.m.set_shader_parameter("r0", 1.15 * a.k)
	a.m.set_shader_parameter("r1", 0.72 * a.k)
	var y := atan2(d.x, d.z)
	a.hand.transform = Transform3D(Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, 0.0 if not raise or a.on else -2.4), h)
