class_name Geo
## Hàm dựng khối dùng chung.
static var _mats := {}
static var uvk := 5.0

static func tex(n: String) -> Texture2D:
	return load("res://tex/%s.png" % n)

static func mat(n: String, rough := 0.85, metal := 0.0, scale := Vector3.ONE, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s%s%s%s%s" % [n, rough, metal, scale, tint]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(n)
	m.albedo_color = tint
	if ResourceLoader.exists("res://tex/%s_n.png" % n):
		m.normal_enabled = true
		m.normal_texture = tex(n + "_n")
		m.normal_scale = 1.0
	m.roughness = rough
	if ResourceLoader.exists("res://tex/%s_r.png" % n):
		m.roughness_texture = tex(n + "_r")
		m.roughness = 1.0
	m.metallic = metal
	m.uv1_scale = scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m

## Một mặt chữ nhật: gốc o, hai cạnh a và b, uv từ u0 tới u1.
static func quad(st: SurfaceTool, o: Vector3, a: Vector3, b: Vector3, u0: Vector2, u1: Vector2) -> void:
	var n := a.cross(b).normalized()
	var p := [o, o + a, o + a + b, o + b]
	var u := [Vector2(u0.x, u1.y), Vector2(u1.x, u1.y), Vector2(u1.x, u0.y), Vector2(u0.x, u0.y)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		st.set_normal(n)
		st.set_tangent(Plane(a.normalized(), 1.0))
		st.set_uv(u[i])
		st.add_vertex(p[i])

## Khối vát cạnh để bắt sáng, dùng cho súng.
static func block(st: SurfaceTool, xf: Transform3D, size: Vector3, bev := 0.004) -> void:
	var h := size * 0.5
	bev = minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	for ax in 3:
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var a := Vector3.ZERO
			var b := Vector3.ZERO
			a[(ax + 1) % 3] = h[(ax + 1) % 3] - bev
			b[(ax + 2) % 3] = h[(ax + 2) % 3] - bev
			_poly(st, xf, [n * h[ax] - a - b, n * h[ax] + a - b, n * h[ax] + a + b, n * h[ax] - a + b], n)
	for ax in 3:   # 12 cạnh vát
		var i1 := (ax + 1) % 3
		var i2 := (ax + 2) % 3
		for s1: float in [-1.0, 1.0]:
			for s2: float in [-1.0, 1.0]:
				var l := Vector3.ZERO
				l[ax] = h[ax] - bev
				var p1 := Vector3.ZERO
				p1[i1] = s1 * h[i1]
				p1[i2] = s2 * (h[i2] - bev)
				var p2 := Vector3.ZERO
				p2[i1] = s1 * (h[i1] - bev)
				p2[i2] = s2 * h[i2]
				var n := Vector3.ZERO
				n[i1] = s1
				n[i2] = s2
				_poly(st, xf, [p1 - l, p1 + l, p2 + l, p2 - l], n.normalized())

	for sx: float in [-1.0, 1.0]:   # 8 góc
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var q := Vector3(sx, sy, sz)
				var i := h - Vector3.ONE * bev
				_poly(st, xf, [q * Vector3(h.x, i.y, i.z), q * Vector3(i.x, h.y, i.z), q * Vector3(i.x, i.y, h.z)], q.normalized())

static func _poly(st: SurfaceTool, xf: Transform3D, p: Array, n: Vector3) -> void:
	var face: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	var order: Array = [0, 1, 2, 0, 2, 3] if face.dot(n) < 0.0 else [0, 2, 1, 0, 3, 2]
	if p.size() == 3:
		order = order.slice(0, 3)
	for i: int in order:
		var v: Vector3 = p[i]
		st.set_normal((xf.basis * n).normalized())
		st.set_tangent(Plane((xf.basis * (Vector3.BACK if absf(n.z) < 0.7 else Vector3.RIGHT)).normalized(), 1.0))
		st.set_uv(Vector2(v.z + v.x * 0.5, v.y + v.x * 0.5) * uvk)
		st.add_vertex(xf * v)

## Ống tròn dọc trục z.
static func tube(st: SurfaceTool, xf: Transform3D, r0: float, r1: float, length: float, seg := 12, cap := true) -> void:
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(cos(a0), sin(a0), 0)
		var d1 := Vector3(cos(a1), sin(a1), 0)
		var z0 := Vector3(0, 0, length * 0.5)
		var pts := [d0 * r0 + z0, d1 * r0 + z0, d1 * r1 - z0, d0 * r1 - z0]
		var ns := [d0, d1, d1, d0]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal((xf.basis * ns[k]).normalized())
			st.set_tangent(Plane((xf.basis * Vector3.BACK).normalized(), 1.0))
			st.set_uv(Vector2(pts[k].z * uvk, float(i + (1 if k in [1, 2] else 0)) / seg * 2.0))
			st.add_vertex(xf * pts[k])
		if cap:
			for s: float in [1.0, -1.0]:
				var r := r0 if s > 0 else r1
				var tri := [Vector3.ZERO, d0 * r, d1 * r] if s < 0 else [Vector3.ZERO, d1 * r, d0 * r]
				for v: Vector3 in tri:
					st.set_normal((xf.basis * Vector3(0, 0, s)).normalized())
					st.set_tangent(Plane((xf.basis * Vector3.RIGHT).normalized(), 1.0))
					st.set_uv(Vector2(v.x, v.y) * 5.0)
					st.add_vertex(xf * (v + z0 * s))

static func done(st: SurfaceTool, m: Material, parent: Node3D, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st
