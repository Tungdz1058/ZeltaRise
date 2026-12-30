class_name Kit
## Vật liệu và đồ vật dùng chung cho mọi tầng.
const T := 16.0                 # 16 đơn vị của luật chơi là 1 mét

static func v3(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x / T, h, p.y / T)

static func pic(n: String) -> Texture2D:
	return load("res://mat/%s.jpg" % n)

static func shader(f: String, set: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/v3/%s.gdshader" % f)
	for k: String in set:
		m.set_shader_parameter(k, set[k])
	m.set_shader_parameter("noise", load("res://tex/noise.png"))
	if f == "metal":
		m.set_shader_parameter("labels", load("res://tex/labels.png"))
	return m

static func sets(a: String, n: String) -> Dictionary:
	return {a + "_c": pic(n + "_diff"), a + "_n": pic(n + "_nor_gl"), a + "_m": pic(n + "_arm")}

static func metal(tint: Color, rust := 0.5) -> ShaderMaterial:
	var key := "metal%s%s" % [tint, rust]
	if not Geo._mats.has(key):
		var d := sets("p", "green_metal_rust")
		d.merge(sets("r", "rusty_metal_04" if rust < 0.45 else "rust_coarse_01"))
		d.tint = tint
		d.rust = rust
		Geo._mats[key] = shader("metal", d)
	return Geo._mats[key]

static func pbr(n: String, k: float, tint := Color.WHITE, metallic := 0.0, tri := false) -> StandardMaterial3D:
	var key := "pbr%s%s%s%s" % [n, k, tint, tri]
	if not Geo._mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = pic(n + "_diff")
		m.albedo_color = tint
		m.normal_enabled = true
		m.normal_texture = pic(n + "_nor_gl")
		m.roughness_texture = pic(n + "_arm")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = metallic
		m.ao_enabled = true
		m.ao_texture = pic(n + "_arm")
		m.uv1_scale = Vector3.ONE * k
		m.uv1_triplanar = tri
		m.uv1_world_triplanar = tri
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Geo._mats[key] = m
	return Geo._mats[key]

## Màu trơn, tự sáng nếu glow > 0.
static func flat(c: Color, glow := 0.0, rough := 0.6, metallic := 0.0) -> StandardMaterial3D:
	var key := "flat%s%s%s%s" % [c, glow, rough, metallic]
	if not Geo._mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metallic
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		Geo._mats[key] = m
	return Geo._mats[key]

static var _scn := {}
static func scene(n: String) -> Node3D:
	if not _scn.has(n):
		_scn[n] = load("res://lite/%s.scn" % n)
	return _scn[n].instantiate()

## Đặt một món đồ thật vào `to`. only: chỉ giữ các mảnh có tên chứa chuỗi này. mid: dời tâm mảnh về gốc.
static func prop(to: Node3D, n: String, xf := Transform3D(), only := "", mid := Vector3.ZERO, far := 48.0) -> Node3D:
	var o := scene(n)
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if only != "" and not String(m.name).contains(only):
			m.free()
			continue
		m.visibility_range_end = far
	var h := Node3D.new()
	h.transform = xf
	to.add_child(h)
	h.add_child(o)
	o.position = -mid
	return h

## Nhiều bản sao của một món, vẽ một lượt cho nhẹ. at: chỗ đặt.
static func many(to: Node3D, n: String, part: String, at: Array[Transform3D], off := Vector3.ZERO, shadow := true, far := 0.0) -> void:
	if at.is_empty():
		return
	var o := scene(n)
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if part != "" and not String(m.name).ends_with(part):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m.mesh
		mm.instance_count = at.size()
		var local := m.transform
		var q := m.get_parent()
		while q is Node3D and q != o:
			local = (q as Node3D).transform * local
			q = q.get_parent()
		for i in at.size():
			mm.set_instance_transform(i, at[i] * Transform3D(Basis(), off) * local)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m.material_override
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			mi.visibility_range_end = far
		to.add_child(mi)
	o.free()

static func mesh(to: Node3D, m: Mesh, mt: Material, xf := Transform3D(), shadow := true) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mt
	o.transform = xf
	if not shadow:
		o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(o)
	return o

static func yaw(a: float, p: Vector3, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), p)

static func omni(to: Node3D, at: Vector3, c: Color, e: float, r: float, fog := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.light_volumetric_fog_energy = fog
	l.light_size = 0.05
	l.position = at
	l.distance_fade_enabled = true
	l.distance_fade_begin = 26.0
	l.distance_fade_length = 6.0
	to.add_child(l)
	return l
