class_name Fx
extends Node3D
## Máu, tia lửa, khói, vết đạn, vỏ đạn.
const MARKS := 80
var _marks: Array[Decal] = []
static var _wet: Texture2D
var _mi := 0
var _bits: Array = []      # {n, v, t, spin, kind}
var _puffs: Array = []
var world: World
var _mats := {}
var _quad := QuadMesh.new()
var _cube := BoxMesh.new()
var _blob := SphereMesh.new()
var _shell := CylinderMesh.new()

func _ready() -> void:
	if _wet == null:   # máu ướt: bóng, không kim loại
		var im := Image.create(8, 8, true, Image.FORMAT_RGB8)
		im.fill(Color(1.0, 0.13, 0.0))
		_wet = ImageTexture.create_from_image(im)
	_quad.size = Vector2.ONE
	_cube.size = Vector3.ONE
	_blob.radial_segments = 7
	_blob.rings = 3
	_blob.radius = 0.5
	_blob.height = 1.0
	_shell.top_radius = 0.5
	_shell.bottom_radius = 0.5
	_shell.height = 2.4
	_shell.radial_segments = 8

func _m(t: String, c := Color.WHITE, lit := true, add := false, bill := false) -> StandardMaterial3D:
	var k := "%s%s%s%s" % [t, c, lit, bill]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = Geo.tex(t) if t != "" else null
		m.albedo_color = c
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if t != "" else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.roughness = 0.25 if t.begins_with("blood") or t == "" else 0.9
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
		if add:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.disable_fog = true
		if bill:
			m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[k] = m
	return _mats[k]

func mark(t: String, at: Vector3, n: Vector3, size: float) -> void:
	var o: Decal
	if _marks.size() < MARKS:
		o = Decal.new()
		o.cull_mask = 1
		o.upper_fade = 0.02
		o.lower_fade = 0.02
		o.normal_fade = 0.25
		o.distance_fade_enabled = true
		o.distance_fade_begin = 15.0
		o.distance_fade_length = 6.0
		add_child(o)
		_marks.append(o)
	else:
		o = _marks[_mi]
		_mi = (_mi + 1) % MARKS
	o.texture_albedo = Geo.tex(t)
	o.texture_normal = Geo.tex(t + "_n") if t.begins_with("blood") else null
	o.texture_orm = _wet if t.begins_with("blood") else null
	o.modulate = Color.WHITE
	o.size = Vector3(size, 0.22, size)
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	o.global_transform = Transform3D(Basis(x, n, x.cross(n)).rotated(n, randf() * TAU), at)

func bit(kind: String, at: Vector3, v: Vector3, size: Vector3, c: Color, life := 2.0) -> void:
	var o := MeshInstance3D.new()
	o.mesh = _shell if kind == "shell" else _blob if kind in ["gib", "blood"] else _cube
	var m := _m("", c, kind != "spark")
	if kind == "shell":
		m.metallic = 0.7
		m.roughness = 0.35
	o.material_override = m
	o.scale = size
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	o.global_position = at
	_bits.append({"n": o, "v": v, "t": life, "spin": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), "k": kind, "rest": false})

func puff(t: String, at: Vector3, v: Vector3, s0: float, s1: float, life: float, c: Color, add := false) -> void:
	var o := MeshInstance3D.new()
	o.mesh = _quad
	var m: StandardMaterial3D = _m(t, c, false, add, true).duplicate()
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	o.global_position = at
	o.rotation.z = randf() * TAU
	_puffs.append({"n": o, "m": m, "v": v, "t": 0.0, "l": life, "a": s0, "b": s1, "c": c})

func blood(at: Vector3, dir: Vector3, big := 1.0) -> void:
	puff("smoke", at, dir * 1.2, 0.12 * big, 0.55 * big, 0.38, Color(0.32, 0.015, 0.015, 0.85))
	for i in int(5 * big):
		var v := (dir * randf_range(1.0, 4.5) + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 2.8), randf_range(-1.6, 1.6))) * big
		bit("blood", at, v, Vector3.ONE * randf_range(0.008, 0.024) * big, Color(0.3, 0.01, 0.01), 1.6)
	var r := world.ray(at + dir * 0.15, (dir + Vector3(randf_range(-0.15, 0.15), randf_range(-0.35, 0.05), randf_range(-0.15, 0.15))).normalized(), 3.2)
	if not r.is_empty():
		var d := (dir + Vector3(0, -0.1, 0)).normalized()
		mark("blood%d" % (randi() % 4), at + dir * 0.15 + d * r.t, r.n, randf_range(0.45, 1.0) * big)

## Xóa mọi vết và mảnh vụn đang có.
func wipe(keep := 0) -> void:
	for m: Decal in _marks.slice(keep):
		m.queue_free()
	_marks.resize(keep)
	_mi = 0
	for b: Dictionary in _bits + _puffs:
		b.n.queue_free()
	_bits.clear()
	_puffs.clear()

func boom(at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.42)
	l.light_energy = 9.0
	l.omni_range = 11.0
	l.light_volumetric_fog_energy = 1.2
	add_child(l)
	l.global_position = at
	create_tween().tween_property(l, "light_energy", 0.0, 0.22).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.3).timeout.connect(l.queue_free)
	for i in 5:
		puff("smoke", at + Vector3(randf_range(-0.4, 0.4), randf_range(-0.4, 0.5), randf_range(-0.4, 0.4)), Vector3(randf_range(-2, 2), randf_range(0.2, 1.6), randf_range(-2, 2)), 0.5, randf_range(2.0, 3.0), randf_range(0.7, 1.3), Color(0.34, 0.03, 0.02, 0.6) if i < 3 else Color(0.34, 0.32, 0.12, 0.42))
	for i in 2:
		puff("flash%d" % i, at, Vector3.ZERO, 0.6, 2.6, 0.13, Color(3.0, 2.1, 0.9), true)
	gibs(at, Vector3.ZERO, 26)
	for i in 14:
		var a := randf() * TAU
		bit("blood", at, Vector3(cos(a) * randf_range(2, 7), randf_range(0.5, 5.0), sin(a) * randf_range(2, 7)), Vector3.ONE * randf_range(0.02, 0.05), Color(0.3, 0.01, 0.01), 1.8)
	mark("blood0", Vector3(at.x, 0, at.z), Vector3.UP, 3.4)
	for i in 7:
		var a := i * TAU / 7.0 + randf()
		var d := Vector3(cos(a), randf_range(-0.5, 0.25), sin(a)).normalized()
		var r := world.ray(at, d, 3.4)
		if not r.is_empty():
			mark("blood%d" % (randi() % 4), at + d * r.t, r.n, randf_range(0.9, 1.9))

func gibs(at: Vector3, dir: Vector3, n: int) -> void:
	for i in n:
		var v := dir * randf_range(0.5, 4.0) + Vector3(randf_range(-2.4, 2.4), randf_range(1.0, 4.2), randf_range(-2.4, 2.4))
		bit("gib", at, v, Vector3(randf_range(0.02, 0.07), randf_range(0.012, 0.035), randf_range(0.015, 0.05)), [Color(0.3, 0.03, 0.025), Color(0.2, 0.015, 0.015), Color(0.34, 0.12, 0.09)].pick_random(), 9.0)

func wall_hit(at: Vector3, n: Vector3, k: String) -> void:
	mark("hole", at, n, randf_range(0.05, 0.085))
	puff("smoke", at + n * 0.05, n * 0.7, 0.05, 0.42, 0.6, Color(0.55, 0.52, 0.48, 0.38))
	if k in ["B", "r", "b", "f", "."]:
		for i in 5:
			bit("spark", at, n * randf_range(1, 4) + Vector3(randf_range(-2, 2), randf_range(-0.5, 3), randf_range(-2, 2)), Vector3.ONE * randf_range(0.005, 0.011), Color(1.0, 0.75, 0.35), 0.35)
	else:
		for i in 3:
			bit("chip", at, n * randf_range(1, 3) + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), Vector3(0.012, 0.03, 0.008), Color(0.35, 0.24, 0.14), 1.5)

func step(dt: float) -> void:
	for b: Dictionary in _bits.duplicate():
		b.t -= dt
		var o: MeshInstance3D = b.n
		if b.t <= 0.0:
			o.queue_free()
			_bits.erase(b)
			continue
		if b.rest:
			continue
		b.v.y -= 9.8 * dt
		var to: Vector3 = o.position + b.v * dt
		if to.y < 0.015:
			if b.k == "blood":
				if randf() < 0.5:
					mark("blood%d" % (randi() % 4), Vector3(to.x, 0, to.z), Vector3.UP, randf_range(0.05, 0.22))
				b.t = 0.0
				continue
			if b.k == "gib" and absf(b.v.y) > 1.5:
				mark("blood%d" % (randi() % 4), Vector3(to.x, 0, to.z), Vector3.UP, randf_range(0.12, 0.3))
			if b.k == "shell" and absf(b.v.y) > 1.2:
				Snd.at("tink", to, -20.0, 1.5)
			to.y = 0.015
			b.v = Vector3(b.v.x * 0.45, -b.v.y * 0.32, b.v.z * 0.45)
			b.spin *= 0.4
			if b.v.length() < 0.35:
				b.rest = true
		elif world.solid(to.x, to.z) and world.high[world.i(int(to.x), int(to.z))] > to.y:
			b.v = Vector3(-b.v.x * 0.3, b.v.y, -b.v.z * 0.3)
			to = o.position
		o.position = to
		o.rotation += b.spin * dt
		o.scale = o.scale
	for p: Dictionary in _puffs.duplicate():
		p.t += dt
		var k: float = p.t / p.l
		if k >= 1.0:
			p.n.queue_free()
			_puffs.erase(p)
			continue
		p.n.position += p.v * dt * (1.0 - k)
		p.n.scale = Vector3.ONE * lerpf(p.a, p.b, sqrt(k))
		p.m.albedo_color = Color(p.c, p.c.a * (1.0 - k))
