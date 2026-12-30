class_name MisterV
## Mister V: áo đuôi tôm đỏ, nơ đen, mặt nạ sứ cười. k là vẻ mặt.
static func body(k := 0) -> Node3D:
	var o := Rig.make("suit", "suit", Color.WHITE, true)
	var s: Skeleton3D = o.find_children("*", "Skeleton3D", true, false)[0]
	var at := Man._pin(s, "Head")
	var st := Geo.begin()
	var nu := 22
	var nv := 26
	var pt := func(i: int, j: int) -> Vector3:
		var u := lerpf(-1.18, 1.18, float(i) / nu)
		var w := float(j) / nv
		var y := lerpf(0.175, -0.062, w)
		var c := 1.0 - 0.30 * pow(maxf(0.0, w - 0.55) / 0.45, 1.7) - 0.10 * pow(maxf(0.0, 0.25 - w) / 0.25, 2.0)
		var nose := exp(-pow(u / 0.16, 2.0)) * exp(-pow((w - 0.52) / 0.11, 2.0)) * 0.014
		return Vector3(sin(u) * 0.086 * c, y, cos(u) * (0.112 * (0.90 + 0.10 * c)) + 0.012 + nose)
	for i in nu:
		for j in nv:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_uv(Vector2(float(i + q[0]) / nu, float(j + q[1]) / nv))
				st.add_vertex(pt.call(i + q[0], j + q[1]))
	st.index()
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://mat/matna%d.png" % k)
	m.roughness = 0.22
	m.metallic_specular = 0.6
	m.clearcoat_enabled = true
	m.clearcoat = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission = Color(1.0, 0.75, 0.3) if k == 0 else Color(1.0, 0.25, 0.1)
	m.emission_texture = load("res://mat/matna%d_e.png" % k)
	m.emission_energy_multiplier = 4.0
	Geo.done(st, m, at).layers = 2
	var nk := Man._pin(s, "Neck")       # nơ
	var b := Geo.begin()
	for x: float in [-1.0, 1.0]:
		Geo.tube(b, Transform3D(Basis(Vector3.UP, PI * 0.5 * x), Vector3(x * 0.040, -0.028, 0.100)), 0.026, 0.009, 0.060, 4)
	Geo.block(b, Transform3D(Basis(), Vector3(0, -0.028, 0.102)), Vector3(0.022, 0.026, 0.022), 0.006)
	Geo.done(b, Kit.flat(Color(0.012, 0.012, 0.015), 0.0, 0.35), nk).layers = 2
	return o
