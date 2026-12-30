class_name Gun
extends Node3D
## Súng và hai tay trước mặt. Mọi khối đều dựng bằng mã.
var gi := 0
var chr := 0                # tay áo theo màu áo nhân vật
var body: Array[Node3D] = []
var pump: Node3D
var mags := {}              # súng nào có băng đạn tháo ra được
var bolt: Node3D
var left: Array[Node3D] = []
var pilot: MeshInstance3D
var glass: Node3D           # khung kính ngắm, để ẩn khi đang nhìn qua kính
var fit := 0                # phụ kiện đang lắp
var _bolt := 0.0
var flash: MeshInstance3D
var flash_l := OmniLight3D.new()
var _fl := 0.0
var _rec := 0.0
var _rot := 0.0
var _pump := 0.0
var _swap := 0.0
var _ld := 0.0        # đang thay đạn: 0..1
var _bob := 0.0
var _lag := Vector2.ZERO
var aim := 0.0

func _ready() -> void:
	body = [_rifle(), _shotgun(), _smg(), _sniper(), _torch()]
	for b in body:
		add_child(b)
		for sk: Skeleton3D in b.find_children("*", "Skeleton3D", true, false):   # đặt lại tư thế khi đã vào cây, không thì tay duỗi thẳng
			for i in sk.get_bone_count():
				sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion(Vector3.UP, 0.0001))
			sk.force_update_all_bone_transforms()
	flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	flash.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_texture = Geo.tex("flash0")
	m.albedo_color = Color(5.0, 4.0, 2.8)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	flash.material_override = m
	flash.visible = false
	add_child(flash)
	flash_l.light_color = Color(1.0, 0.72, 0.38)
	flash_l.omni_range = 13.0
	flash_l.light_volumetric_fog_energy = 0.6
	flash_l.shadow_enabled = false
	flash_l.light_energy = 0.0
	add_child(flash_l)
	var fill := OmniLight3D.new()      # đèn pin không chiếu vào súng, chỉ có chút ánh dội
	fill.light_cull_mask = 4
	fill.light_energy = 0.5
	fill.light_color = Color(0.85, 0.92, 1.0)
	fill.omni_range = 2.0
	fill.position = Vector3(-0.35, 0.45, 0.25)
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)
	pick(0, true)

static func _load(n: String) -> Node3D:
	var o: Node3D = load("res://guns/%s.glb" % n).instantiate()
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		m.layers = 4
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var k: StandardMaterial3D = m.mesh.surface_get_material(i)
			k.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			k.metallic_specular = 0.55
			k.normal_scale = 1.25
	return o

func _part(o: Node3D, n: String) -> Node3D:
	return o.find_children(n, "MeshInstance3D", true, false)[0]

func _rifle() -> Node3D:
	var o := Node3D.new()
	var g := _load("ak")
	o.add_child(g)
	mags[0] = _part(g, "mag")
	# nòng ngắn thay cho ống giảm thanh
	var st := Geo.begin()
	Geo.uvk = 8.0
	Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.0295, -0.395)), 0.0105, 0.0095, 0.05, 20)
	Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.0295, -0.424)), 0.0135, 0.0135, 0.026, 20)
	Geo.uvk = 5.0
	Geo.done(st, _black(), o, false).layers = 4
	var gq := QuadMesh.new()      # kính trong, ám xanh nhẹ
	gq.size = Vector2(0.0205, 0.018)
	var gm := StandardMaterial3D.new()
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.35, 0.65, 0.75, 0.05)
	gm.roughness = 0.05
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gl := MeshInstance3D.new()
	gl.mesh = gq
	gl.material_override = gm
	gl.layers = 4
	gl.position = Vector3(0, 0.0905, -0.0193)
	o.add_child(gl)
	_hand(o, false, Vector3(0.021, -0.038, 0.128), Vector3(0.0, -0.16, -1.0), Vector3(-1.0, 0.0, -0.22), Vector3(0.10, -0.24, 0.55), [0.35, 0.95, 1.05, 1.1])
	left.append(_hand(o, true, Vector3(-0.004, -0.030, -0.135), Vector3(0.50, 0.12, -0.85), Vector3(0.42, 0.90, 0.10), Vector3(-0.42, -0.34, 0.42), [0.85, 0.85, 0.8, 0.75]))
	o.set_meta("tip", Vector3(0, 0.0295, -0.44))
	o.set_meta("eye", Vector3(0, 0.0905, 0))
	return o

func _shotgun() -> Node3D:
	var o := Node3D.new()
	var g := _load("spas")
	o.add_child(g)
	pump = Node3D.new()
	o.add_child(pump)
	var p := _part(g, "pump")
	p.owner = null
	p.get_parent().remove_child(p)
	pump.add_child(p)
	_hand(o, false, Vector3(0.022, -0.006, 0.066), Vector3(0.0, -0.20, -1.0), Vector3(-1.0, 0.0, -0.18), Vector3(0.12, -0.26, 0.55), [0.4, 1.0, 1.1, 1.15])
	left.append(_hand(pump, true, Vector3(-0.004, 0.052, -0.50), Vector3(0.48, 0.10, -0.87), Vector3(0.40, 0.91, 0.08), Vector3(-0.22, -0.62, 0.42), [0.8, 0.8, 0.78, 0.72]))
	o.set_meta("tip", Vector3(0, 0.135, -0.93))
	o.set_meta("eye", Vector3(0, 0.1885, 0))
	return o

## MP5: tay trái nắm tay cầm trước.
func _smg() -> Node3D:
	var o := Node3D.new()
	var g := _load("mp5")
	o.add_child(g)
	mags[2] = _part(g, "mag")
	_hand(o, false, Vector3(0.021, -0.028, 0.040), Vector3(0.0, -0.22, -1.0), Vector3(-1.0, 0.0, -0.22), Vector3(0.10, -0.24, 0.55), [0.35, 0.95, 1.05, 1.1])
	left.append(_hand(o, true, Vector3(-0.022, 0.014, -0.290), Vector3(0.10, -0.18, -1.0), Vector3(1.0, 0.0, -0.10), Vector3(-0.34, -0.42, 0.42), [0.95, 1.05, 1.1, 1.1]))
	o.set_meta("tip", Vector3(0, 0.093, -0.36))
	o.set_meta("eye", Vector3(0, 0.1475, 0))
	return o

func _sniper() -> Node3D:
	var o := Node3D.new()
	var g := _load("sniper")
	o.add_child(g)
	mags[3] = _part(g, "mag")
	bolt = _part(g, "bolt")
	_hand(o, false, Vector3(0.020, -0.052, 0.185), Vector3(0.0, -0.30, -1.0), Vector3(-1.0, 0.0, -0.22), Vector3(0.10, -0.24, 0.55), [0.35, 0.95, 1.05, 1.1])
	left.append(_hand(o, true, Vector3(-0.004, -0.052, -0.165), Vector3(0.50, 0.12, -0.85), Vector3(0.42, 0.90, 0.10), Vector3(-0.42, -0.34, 0.42), [0.85, 0.85, 0.8, 0.75]))
	o.set_meta("tip", Vector3(0, 0.0235, -0.78))
	o.set_meta("eye", Vector3(0, 0.0785, 0))
	return o

## Súng phun lửa tự dựng: bình nhiên liệu dưới thân, ống dẫn, vòi lửa có lớp chắn nhiệt và lửa mồi.
func _torch() -> Node3D:
	var o := Node3D.new()
	var st := Geo.begin()
	Geo.uvk = 4.0
	st.set_color(Color(0.45, 0, 0))
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.02, -0.02)), Vector3(0.044, 0.062, 0.30), 0.010)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.066, -0.04)), Vector3(0.030, 0.020, 0.24), 0.004)
	Geo.block(st, Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, -0.062, 0.085)), Vector3(0.034, 0.105, 0.046), 0.009)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.0, 0.27)), Vector3(0.030, 0.055, 0.26), 0.008)
	Geo.block(st, Transform3D(Basis(), Vector3(0, -0.012, 0.405)), Vector3(0.036, 0.125, 0.026), 0.008)
	st.set_color(Color(0.8, 0, 0))
	Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.026, -0.36)), 0.013, 0.013, 0.42, 16)
	Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.026, -0.575)), 0.022, 0.017, 0.07, 18)
	Geo.tube(st, Transform3D(Basis(), Vector3(0, -0.010, -0.36)), 0.006, 0.006, 0.40, 10)
	Geo.tube(st, Transform3D(Basis(), Vector3(0, -0.006, -0.570)), 0.009, 0.007, 0.03, 10)
	for q in 9:      # lớp chắn nhiệt đục lỗ
		Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.026, -0.235 - q * 0.034)), 0.026, 0.026, 0.011, 18)
	for q: float in [-0.024, 0.024]:
		Geo.block(st, Transform3D(Basis(), Vector3(q, 0.026, -0.37)), Vector3(0.004, 0.010, 0.31), 0.001)
	Geo.done(st, Kit.metal(Color(0.09, 0.095, 0.09), 0.42), o, false).layers = 4
	var t := Geo.begin()      # bình nhiên liệu
	t.set_color(Color(0.35, 0, 0))
	Geo.tube(t, Transform3D(Basis(), Vector3(0, -0.075, -0.115)), 0.044, 0.044, 0.19, 24)
	Geo.tube(t, Transform3D(Basis(), Vector3(0, -0.075, -0.222)), 0.043, 0.022, 0.026, 24)
	Geo.tube(t, Transform3D(Basis(), Vector3(0, -0.075, -0.008)), 0.022, 0.043, 0.026, 24)
	Geo.uvk = 5.0
	Geo.done(t, Kit.metal(Color(0.45, 0.09, 0.05), 0.5), o, false).layers = 4
	var h := Geo.begin()      # dây cao su
	var p := Vector3(0, -0.075, -0.235)
	for q in range(1, 13):
		var k := q / 12.0
		var to := Vector3(-0.035 * sin(k * PI), lerpf(-0.075, -0.010, k), lerpf(-0.235, -0.30, k) - 0.03 * sin(k * PI))
		Geo.tube(h, Transform3D(Basis.looking_at(to - p, Vector3.RIGHT), (p + to) * 0.5), 0.0065, 0.0065, p.distance_to(to) * 1.15, 8, false)
		p = to
	Geo.done(h, _black(), o, false).layers = 4
	pilot = MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.007
	sp.height = 0.026
	pilot.mesh = sp
	pilot.material_override = Kit.flat(Color(0.45, 0.65, 1.0), 6.0)
	pilot.layers = 4
	pilot.position = Vector3(0, -0.004, -0.598)
	o.add_child(pilot)
	_hand(o, false, Vector3(0.021, -0.045, 0.100), Vector3(0.0, -0.20, -1.0), Vector3(-1.0, 0.0, -0.22), Vector3(0.10, -0.24, 0.55), [0.35, 0.95, 1.05, 1.1])
	left.append(_hand(o, true, Vector3(-0.030, -0.095, -0.130), Vector3(0.55, 0.10, -0.80), Vector3(0.72, 0.68, 0.10), Vector3(-0.42, -0.34, 0.42), [0.75, 0.75, 0.72, 0.68]))
	o.set_meta("tip", Vector3(0, 0.026, -0.62))
	o.set_meta("eye", Vector3(0, 0.105, 0))
	return o

static var _blk: StandardMaterial3D
static func _black() -> StandardMaterial3D:
	if _blk == null:
		_blk = StandardMaterial3D.new()
		_blk.albedo_color = Color(0.03, 0.03, 0.032)
		_blk.metallic = 0.85
		_blk.roughness = 0.42
	return _blk

static func _cloth(n: String, k: float, t: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = Kit.pbr(n, k, t).duplicate()
	m.uv1_triplanar = true
	m.normal_scale = 1.4
	m.metallic_specular = 0.3
	return m

static var _nm: StandardMaterial3D
static func _none() -> StandardMaterial3D:
	if _nm == null:
		_nm = StandardMaterial3D.new()
		_nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_nm.albedo_color = Color(0, 0, 0, 0)
		_nm.alpha_scissor_threshold = 0.5
	return _nm

static var _gm: StandardMaterial3D
static func _glove() -> StandardMaterial3D:
	if _gm == null:
		_gm = _cloth("fabric_leather_02", 9.0, Color(0.17, 0.20, 0.25))
		_gm.roughness_texture = null
		_gm.roughness = 0.72
		_gm.metallic_specular = 0.28
	return _gm

## Tay áo vải: ống thuôn từ cổ tay ra sau khuỷu, có gấu áo và nếp nhăn xô lại ở hai đầu.
static var _sl: Mesh
func _sleeve(o: Node3D, wrist: Vector3, back: Vector3, up: Vector3) -> void:
	if _sl == null:
		var st := Geo.begin()
		var L := 0.62
		var nr := 72
		var ns := 36
		var rad := func(t: float, a: float) -> float:
			var z := t * L
			var r := lerpf(0.0365, 0.056, smoothstep(0.0, 0.26, z)) + maxf(0.0, z - 0.26) * 0.055
			if z < 0.028:      # gấu áo dày hơn
				r += 0.0028 * smoothstep(0.0, 0.004, z) * (1.0 - smoothstep(0.022, 0.028, z))
			var w := 0.35 + 0.9 * exp(-pow((z - 0.075) / 0.05, 2.0)) + 1.2 * exp(-pow((z - 0.30) / 0.07, 2.0))
			var f := sin(z * 150.0 + sin(a * 2.0 + 0.6) * 2.3 + sin(a + z * 11.0) * 1.8)
			var g := sin(z * 83.0 - sin(a * 1.0 + 2.0) * 2.7 + sin(a * 3.0) * 0.7)
			r += (maxf(0.0, f) * maxf(0.0, f) * 0.0026 + g * 0.0013) * w * smoothstep(0.028, 0.05, z)
			return r * (1.0 + 0.05 * cos(a * 2.0))
		var pt := func(i: int, j: int) -> Vector3:
			var t := float(i) / nr
			var a := TAU * j / ns
			var r: float = rad.call(t, a)
			return Vector3(cos(a) * r, sin(a) * r * 0.94, t * L)
		var nm := func(i: int, j: int) -> Vector3:
			var di: Vector3 = pt.call(i + 1, j) - pt.call(i - 1, j)
			var dj: Vector3 = pt.call(i, j + 1) - pt.call(i, j - 1)
			return di.cross(dj).normalized()
		for i in nr:
			for j in ns:
				for q: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
					st.set_normal(nm.call(i + q[0], j + q[1]))
					st.add_vertex(pt.call(i + q[0], j + q[1]))
		for j in ns:      # lòng tay áo ở cổ tay, để không nhìn xuyên vào trong
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p: Vector3 = pt.call(0, j + q[0])
				st.set_normal(Vector3(0, 0, -1))
				st.add_vertex(p if q[1] == 0 else Vector3(p.x * 0.7, p.y * 0.7, 0.012))
		_sl = st.commit()
	var z := back.normalized()
	var x := up.cross(z).normalized()
	var mi := MeshInstance3D.new()
	mi.mesh = _sl
	mi.material_override = _cloth("denim_fabric_03", 9.0, [Color(0.22, 0.30, 0.46), Color(0.25, 0.55, 0.52), Color(0.60, 0.16, 0.13), Color(0.72, 0.50, 0.20)][chr])
	mi.layers = 4
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis(x, z.cross(x), z), wrist - z * 0.020)
	o.add_child(mi)

## Bàn tay thật nắm lấy một chỗ. palm: tâm lòng bàn tay, fd: hướng các ngón, pn: hướng lòng bàn tay, el: hướng về khuỷu tay.
func _hand(o: Node3D, lefty: bool, palm: Vector3, fd: Vector3, pn: Vector3, el: Vector3, curl: Array) -> Node3D:
	var hold := Node3D.new()
	o.add_child(hold)
	var r: Node3D = load("res://models/arms.scn").instantiate()
	hold.add_child(r)
	var sk: Skeleton3D = r.get_node("Skeleton3D")
	var s := "Left" if lefty else "Right"
	sk.get_node("Right" if lefty else "Left").free()
	var m: MeshInstance3D = sk.get_node(s)
	m.layers = 4
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 3.0
	m.set_surface_override_material(1, _glove())
	var b := func(n: String) -> int: return sk.find_bone("mixamorig_" + s + n)
	var y := fd.normalized()
	var x := y.cross(pn).normalized()
	var hb := Basis(x, y, x.cross(y))
	var wrist := palm - y * 0.088
	var ln := sk.get_bone_rest(b.call("Hand")).origin.length()
	var fy := -el.normalized()
	var fx := fy.cross(hb.z).normalized()
	var fb := Basis(fx, fy, fx.cross(fy))
	var fore := Transform3D(fb, wrist - fy * ln)
	r.transform = fore * sk.get_bone_global_rest(b.call("ForeArm")).affine_inverse()
	sk.set_bone_pose_rotation(b.call("Hand"), (fb.inverse() * hb).get_rotation_quaternion())
	m.set_surface_override_material(0, _none())      # tay áo của mô hình cứng như ống nhựa, thay bằng tay áo có nếp
	_sleeve(hold, wrist, -fy, hb.z)
	var fg := ["Index", "Middle", "Ring", "Pinky"]
	for f in 4:
		for q in 3:
			var i: int = b.call("Hand%s%d" % [fg[f], q + 1])
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, curl[f] * [0.85, 1.25, 0.9][q]))
	for q in 3:
		var i: int = b.call("HandThumb%d" % (q + 1))
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion.from_euler(Vector3(0.12, 0, -0.22 if lefty else 0.55)))
	return hold

func pick(k: int, now := false) -> void:
	gi = k
	_swap = 0.0 if now else 1.0
	_ld = 0.0
	for i in body.size():
		body[i].visible = i == k

func fire() -> void:
	_rec = 1.0
	_rot = randf_range(-1, 1)
	if gi == 4:
		return
	_fl = [0.045, 0.075, 0.035, 0.085][gi]
	var m: StandardMaterial3D = flash.material_override
	m.albedo_texture = Geo.tex("flash%d" % (randi() % 3))
	flash.rotation.z = randf() * TAU
	flash.scale = Vector3.ONE * randf_range(0.8, 1.25) * [1.0, 1.6, 0.8, 1.7][gi]
	if gi == 1:
		_pump = 1.0
	elif gi == 3:
		_bolt = 1.0

func tip() -> Vector3:
	return body[gi].to_global(body[gi].get_meta("tip"))

const HIP := [Vector3(0.125, -0.150, -0.335), Vector3(0.155, -0.250, -0.235), Vector3(0.115, -0.190, -0.300), Vector3(0.130, -0.155, -0.250), Vector3(0.150, -0.165, -0.270)]
const NEAR := [-0.27, -0.33, -0.22, -0.30, -0.26]
const BACK := [0.032, 0.085, 0.020, 0.095, 0.006]
const LIFT := [0.022, 0.13, 0.015, 0.10, 0.004]
func step(dt: float, vel: float, turn: Vector2, load_k: float, want_aim: bool, roll: float) -> void:
	_ld = load_k
	aim = lerpf(aim, 1.0 if want_aim and load_k <= 0.0 else 0.0, minf(1.0, dt * 11.0))
	_rec = lerpf(_rec, 0.0, minf(1.0, dt * (7.0 if gi in [1, 3] else 13.0)))
	_swap = maxf(0.0, _swap - dt * 3.2)
	_fl -= dt
	_pump = maxf(0.0, _pump - dt * 1.75)
	_bolt = maxf(0.0, _bolt - dt * 0.95)
	_bob += dt * vel * 1.95
	_lag = _lag.lerp(turn.limit_length(0.06), minf(1.0, dt * 9.0))
	var amp := clampf(vel / 4.0, 0.0, 1.3) * (1.0 - aim * 0.8)
	var sight: Vector3 = Vector3(0, 0, NEAR[gi]) - body[gi].get_meta("eye")
	var at: Vector3 = (HIP[gi] as Vector3).lerp(sight, aim)
	at += Vector3(cos(_bob) * 0.011, -absf(sin(_bob)) * 0.013, 0) * amp
	at += Vector3(sin(Time.get_ticks_msec() * 0.0013) * 0.0018, sin(Time.get_ticks_msec() * 0.0019) * 0.0022, 0) * (1.0 - aim * 0.6)
	at += Vector3(-_lag.x * 0.5, _lag.y * 0.4, 0) * (1.0 - aim * 0.7)
	at += Vector3(0, _rec * BACK[gi] * 0.24, _rec * BACK[gi])
	at += Vector3(0, -0.28, 0.05) * _swap
	if gi == 4 and _rec > 0.2:
		at += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0012
	var r := Vector3(_rec * LIFT[gi] - _swap * 0.9 + _lag.y * 0.8, -_lag.x * 1.3, _rot * _rec * 0.025 - _lag.x * 0.9)
	r.z += roll * 0.5
	if load_k > 0.0:
		var k := sin(clampf(load_k, 0, 1) * PI)
		var u := minf(1.0, k * 2.2)
		at += Vector3(-0.03, -0.05, 0.03) * u
		r += Vector3(0.28, 0.22, -0.55) * u if gi != 1 else Vector3(0.35, 0.3, -0.4) * u
	var bk := sin(clampf((1.0 - _bolt - 0.25) / 0.6, 0.0, 1.0) * PI) if gi == 3 and _bolt > 0.0 else 0.0     # kéo khóa nòng súng ngắm
	r.z -= bk * 0.16
	at += Vector3(0.01, -0.02, 0.02) * bk
	position = at
	rotation = r
	# băng đạn tháo ra rồi lắp vào, tay trái đi theo
	var out := smoothstep(0.12, 0.3, load_k) - smoothstep(0.5, 0.68, load_k) if load_k > 0.0 else 0.0
	for k: int in mags:
		var o := out if k == gi else 0.0
		mags[k].position = Vector3(-0.02, -0.34, 0.06) * o
		mags[k].rotation.x = -0.35 * o
	var li: int = gi
	for k in left.size():
		if k != 1:
			left[k].position = Vector3(0.0, -0.06, 0.14) * minf(1.0, sin(clampf(load_k, 0, 1) * PI) * 3.0) + Vector3(0, -0.3, 0.05) * out if k == li and load_k > 0.0 else Vector3.ZERO
	var pk := sin(clampf(1.0 - _pump, 0.0, 1.0) * PI) if _pump > 0.0 and _pump < 0.72 else 0.0
	pump.position.z = pk * 0.085
	bolt.position.z = bk * 0.075
	left[1].position = Vector3(0.02, -0.1, 0.22) * minf(1.0, sin(clampf(load_k, 0, 1) * PI) * 1.4) if gi == 1 and load_k > 0.0 else Vector3.ZERO
	pilot.scale = Vector3.ONE * randf_range(0.7, 1.2)
	flash.visible = _fl > 0.0
	flash.position = body[gi].get_meta("tip") + Vector3(0, 0, -0.03)
	flash_l.position = flash.position + Vector3(0, 0.05, -0.2)
	if gi == 4:
		flash_l.light_color = Color(1.0, 0.5, 0.18)
		flash_l.light_energy = lerpf(flash_l.light_energy, 7.0 * randf_range(0.8, 1.2) if _rec > 0.25 else 0.0, minf(1.0, dt * 14.0))
	else:
		flash_l.light_color = Color(1.0, 0.72, 0.38)
		flash_l.light_energy = [7.0, 13.0, 6.0, 15.0][gi] * clampf(_fl / 0.045, 0.0, 1.0)
