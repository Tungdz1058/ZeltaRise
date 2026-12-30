extends Node3D
## Chụp biểu tượng súng, đồ rơi và đồ trong túi từ chính mô hình 3D: --out=thư mục.
const ITEM := ["ammo", "med", "core", "frag", "vest", "part", "card", "scrap", "chip", "chem", "", "note", "", "plan", "vial", "slime"]
const BAG := ["scrap", "chip", "chem", "ammo", "shell", "smg", "snip", "med", "frag", "spike", "mine", "vest", "pack", "pack2", "suit", "spore", "slime", "oil", "fire"]
var land := Land.new()
var got := {}

func _ready() -> void:
	var th := Image.create(256, 128, true, Image.FORMAT_RGBA8)
	for i in 2:
		th.blit_rect(await _icon(["gen", "case"][i]), Rect2i(0, 0, 128, 128), Vector2i(i * 128, 0))
	th.save_png(Dev.a.out + "/them.png")
	if Dev.has("them"):
		get_tree().quit()
		return
	var gs := Image.create(1800, 960, true, Image.FORMAT_RGBA8)
	for g in 5:
		for f in 8:
			var im: Image = await _shot(Vector2i(720, 240), func(v: Node3D) -> void: _gun(v, g, f), 0.2, Vector3(1, 0.06, 0.0), true)
			im.resize(360, 120, Image.INTERPOLATE_LANCZOS)
			gs.blit_rect(im, Rect2i(0, 0, 360, 120), Vector2i(g * 360, f * 120))
	gs.save_png(Dev.a.out + "/guns.png")
	for reg in 5:
		var sh := Image.create(2048, 128, true, Image.FORMAT_RGBA8)
		for i in 16:
			var n: String = ITEM[i]
			if reg > 0:
				n = {"frag": "fire", "part": ["part", "filter", "oil", "lamp", "oil"][reg], "chem": "spore"}.get(n, n)
			elif n == "slime":
				n = ""
			if n != "":
				sh.blit_rect(await _icon(n), Rect2i(0, 0, 128, 128), Vector2i(i * 128, 0))
		sh.save_png(Dev.a.out + "/items%s.png" % ["", "6", "7", "8", "9"][reg])
	var bg := Image.create(BAG.size() * 128, 128, true, Image.FORMAT_RGBA8)
	for i in BAG.size():
		bg.blit_rect(await _icon(BAG[i]), Rect2i(0, 0, 128, 128), Vector2i(i * 128, 0))
	bg.save_png(Dev.a.out + "/bag.png")
	get_tree().quit()

func _icon(n: String) -> Image:
	if not got.has(n):
		var im: Image = await _shot(Vector2i(256, 256), func(v: Node3D) -> void: _thing(v, n), 1.0, Vector3(0.55, 0.62, 1.0), false)
		im.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		got[n] = im
	return got[n]

func _shot(size: Vector2i, put: Callable, _k: float, from: Vector3, gun: bool) -> Image:
	var v := SubViewport.new()
	v.size = size
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_8X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_CLEAR_COLOR
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.75, 0.82, 0.95)
	e.environment.ambient_light_energy = 0.55
	v.add_child(e)
	for l: Array in [[Vector3(-0.9, 0.7, 0), Color(1.0, 0.94, 0.86), 1.9], [Vector3(-0.3, 2.6, 0), Color(0.6, 0.8, 1.0), 1.3], [Vector3(-0.1, -1.2, 0), Color.WHITE, 0.5]]:
		var s := DirectionalLight3D.new()
		s.rotation = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		v.add_child(s)
	var n := Node3D.new()
	v.add_child(n)
	put.call(n)
	var bb := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not m.visible or m.mesh == null:
			continue
		var b := m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.near = 0.01
	v.add_child(c)
	c.look_at_from_position(bb.get_center() + from.normalized() * 4.0, bb.get_center())
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for i in 8:
		var q := c.global_transform.affine_inverse() * bb.get_endpoint(i)
		lo = lo.min(Vector2(q.x, q.y))
		hi = hi.max(Vector2(q.x, q.y))
	var w := hi - lo
	c.size = maxf(w.y, w.x * size.y / size.x) * (1.06 if gun else 0.95)
	c.current = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	v.queue_free()
	return im

func _gun(n: Node3D, g: int, f: int) -> void:
	var at: Dictionary = [
		{"grip": Vector3(0, -0.015, -0.17), "mag": Vector3(0, -0.13, -0.02), "pad": Vector3(0, -0.018, 0.352)},
		{"grip": Vector3(0, 0.065, -0.52), "mag": Vector3(0, 0.09, -0.70), "pad": Vector3(0, 0.10, 0.165)},
		{"grip": Vector3(0, 0.05, -0.22), "mag": Vector3(0, -0.13, -0.11), "pad": Vector3(0, 0.05, 0.285)},
		{"grip": Vector3(0, -0.030, -0.20), "mag": Vector3(0, -0.06, 0.0), "pad": Vector3(0, -0.02, 0.44)},
		{"grip": Vector3(0, -0.02, -0.33), "mag": Vector3.ZERO, "pad": Vector3(0, -0.012, 0.43)}][g]
	if g < 4:
		var o := Gun._load(["ak", "spas", "mp5", "sniper"][g])
		n.add_child(o)
		for k: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
			k.layers = 1
	else:
		var gg := Gun.new()
		var t := gg._torch()
		for i in range(t.get_child_count() - 1, 3, -1):
			t.get_child(i).free()
		n.add_child(t)
		for k: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			k.layers = 1
	var gold := Kit.flat(Color(0.95, 0.42, 0.08), 0.25, 0.5)
	if f & 1 and g in [0, 2, 3]:
		var mg: MeshInstance3D = n.find_children("mag", "MeshInstance3D", true, false)[0]
		mg.material_override = gold
	elif f & 1 and g == 1:
		var b := BoxMesh.new()
		b.size = [Vector3(0.03, 0.16, 0.07), Vector3(0.03, 0.03, 0.16), Vector3(0.03, 0.17, 0.05), Vector3(0.04, 0.09, 0.09)][g]
		Kit.mesh(n, b, gold, Transform3D(Basis(Vector3.RIGHT, 0.25 if g in [0, 2] else 0.0), at.mag))
	if f & 2:
		var b := BoxMesh.new()
		b.size = Vector3(0.032, 0.11, 0.036)
		Kit.mesh(n, b, gold, Transform3D(Basis(Vector3.RIGHT, -0.12), at.grip + Vector3(0, -0.03, 0)))
	if f & 4:
		var b := BoxMesh.new()
		b.size = Vector3(0.045, 0.13, 0.04)
		Kit.mesh(n, b, gold, Transform3D(Basis(), at.pad))

func _st(c := 0.3) -> SurfaceTool:
	var st := Geo.begin()
	st.set_color(Color(c, 0, 0))
	return st

func _shells(n: Node3D, k: int, r: float, h: float, body: Color, tip: Color, pointy: bool) -> void:
	for i in k:
		var x := (i - (k - 1) * 0.5) * r * 2.3
		var a := _st()
		Things.up(a, Vector3(x, h * 0.36, 0), r, r, h * 0.72, 20)
		Geo.done(a, Kit.flat(body, 0.0, 0.3, 0.7 if pointy else 0.0), n)
		var b := _st()
		if pointy:
			Things.up(b, Vector3(x, h * 0.86, 0), r * 0.12, r * 0.8, h * 0.28, 20)
		else:
			Things.up(b, Vector3(x, h * 0.10, 0), r * 1.06, r * 1.06, h * 0.2, 20)
		Geo.done(b, Kit.flat(tip, 0.0, 0.3, 0.8), n)

func _vest(n: Node3D, c: Color, hood: bool) -> void:
	var m := Gun._cloth("fabric_leather_02", 5.0, c)
	var st := _st()
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.30, 0)), Vector3(0.46, 0.52, 0.16), 0.05)
	for x: float in [-0.17, 0.17]:
		Geo.block(st, Transform3D(Basis(Vector3.BACK, -x), Vector3(x, 0.60, 0)), Vector3(0.10, 0.18, 0.15), 0.03)
	Geo.done(st, m, n)
	var p := _st()
	for x: float in [-0.14, 0.0, 0.14]:
		Geo.block(p, Transform3D(Basis(), Vector3(x, 0.15, 0.09)), Vector3(0.115, 0.17, 0.06), 0.015)
	Geo.block(p, Transform3D(Basis(), Vector3(0, 0.40, 0.085)), Vector3(0.34, 0.17, 0.04), 0.015)
	Geo.done(p, Gun._cloth("fabric_leather_02", 5.0, c * 0.7), n)
	if hood:
		land._fit("old_gas_mask", Vector3(0, 0.50, 0.10), Vector3(0.34, 0.34, 0.3), 0.0, n)

func _pack(n: Node3D, c: Color, big: bool) -> void:
	var m := Gun._cloth("fabric_leather_02", 5.0, c)
	var st := _st()
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.30, 0)), Vector3(0.40, 0.56, 0.22), 0.06)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.56, 0.02)), Vector3(0.42, 0.14, 0.27), 0.05)
	Geo.done(st, m, n)
	var p := _st()
	Geo.block(p, Transform3D(Basis(), Vector3(0, 0.17, 0.13)), Vector3(0.28, 0.24, 0.10), 0.03)
	for x: float in [-0.10, 0.10]:
		Geo.block(p, Transform3D(Basis(), Vector3(x, 0.44, 0.12)), Vector3(0.035, 0.30, 0.03), 0.006)
	if big:
		for x: float in [-0.25, 0.25]:
			Geo.block(p, Transform3D(Basis(), Vector3(x, 0.24, 0)), Vector3(0.10, 0.30, 0.16), 0.03)
		Things.rod(p, Vector3(-0.24, 0.69, 0), Vector3(0.24, 0.69, 0), 0.06, 20)
	Geo.done(p, Gun._cloth("fabric_leather_02", 5.0, c * 0.62), n)

func _thing(n: Node3D, k: String) -> void:
	match k:
		"ammo": _shells(n, 4, 0.05, 0.42, Color(0.62, 0.42, 0.14), Color(0.72, 0.36, 0.18), true)
		"smg": _shells(n, 5, 0.05, 0.24, Color(0.62, 0.42, 0.14), Color(0.72, 0.36, 0.18), true)
		"snip": _shells(n, 2, 0.055, 0.60, Color(0.62, 0.42, 0.14), Color(0.72, 0.36, 0.18), true)
		"shell": _shells(n, 4, 0.06, 0.30, Color(0.62, 0.05, 0.04), Color(0.85, 0.62, 0.25), false)
		"gen": land._fit("portable_generator", Vector3.ZERO, Vector3(0.6, 0.5, 0.5), 0.0, n)
		"case": land._fit("metal_toolbox", Vector3.ZERO, Vector3(0.6, 0.5, 0.5), 0.0, n)
		"med": land._fit("medical_box", Vector3.ZERO, Vector3(0.5, 0.4, 0.4), 0.0, n)
		"frag", "fire":
			var o: Node3D = load("res://guns/frag.glb").instantiate()
			n.add_child(o)
			if k == "fire":
				for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
					for i in m.mesh.get_surface_count():
						var s: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate()
						s.albedo_color = Color(1.5, 0.35, 0.22)
						m.set_surface_override_material(i, s)
		"core":
			var b := SphereMesh.new()
			b.radius = 0.15
			b.height = 0.30
			Kit.mesh(n, b, Kit.flat(Color(1.0, 0.36, 0.06), 0.7))
			for i in 3:
				var st := _st()
				for q in 40:
					var a := TAU * q / 40.0
					var c := TAU * (q + 1) / 40.0
					Things.rod(st, Vector3(cos(a), sin(a), 0) * 0.26, Vector3(cos(c), sin(c), 0) * 0.26, 0.024, 10)
				Geo.done(st, Kit.metal(Color(0.6, 0.45, 0.15), 0.2), n).transform = Transform3D(Basis(Vector3.UP, i * 1.05) * Basis(Vector3.RIGHT, 0.6 * i))
		"vest": _vest(n, Color(0.22, 0.30, 0.42), false)
		"suit": _vest(n, Color(0.75, 0.52, 0.12), true)
		"pack": _pack(n, Color(0.42, 0.28, 0.16), false)
		"pack2": _pack(n, Color(0.20, 0.27, 0.38), true)
		"part":
			var st := _st()
			Geo.tube(st, Transform3D(), 0.24, 0.24, 0.09, 40)
			for i in 12:
				var a := TAU * i / 12.0
				Geo.block(st, Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * 0.27), Vector3(0.08, 0.075, 0.09), 0.01)
			Geo.done(st, Kit.metal(Color(0.42, 0.45, 0.48), 0.25), n)
			var h := _st()
			Geo.tube(h, Transform3D(), 0.09, 0.09, 0.13, 24)
			Geo.done(h, Kit.flat(Color("2fb8c8"), 0.4), n)
		"filter":
			var st := _st()
			for y: float in [0.03, 0.47]:
				Things.up(st, Vector3(0, y, 0), 0.17, 0.17, 0.07, 28)
			Geo.done(st, Kit.metal(Color(0.5, 0.55, 0.55), 0.2), n)
			var c := _st()
			Things.up(c, Vector3(0, 0.25, 0), 0.145, 0.145, 0.38, 28)
			Geo.done(c, Kit.flat(Color(0.25, 0.55, 0.50), 0.15, 0.1), n)
		"oil": land._fit("metal_jerrycan", Vector3.ZERO, Vector3(0.5, 0.5, 0.4), 0.0, n)
		"lamp": land._fit("vintage_oil_lamp", Vector3.ZERO, Vector3(0.4, 0.5, 0.4), 0.0, n)
		"card":
			var st := _st()
			Geo.block(st, Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3.ZERO), Vector3(0.5, 0.32, 0.02), 0.01)
			Geo.done(st, Kit.flat(Color(0.10, 0.50, 0.32), 0.05, 0.35), n)
			var g := _st()
			Geo.block(g, Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(-0.13, 0.012, 0.012)), Vector3(0.13, 0.16, 0.014), 0.004)
			for i in 3:
				Geo.block(g, Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0.10, 0.075 - i * 0.05, 0.062 - i * 0.034)), Vector3(0.20 - i * 0.03, 0.02, 0.014), 0.003)
			Geo.done(g, Kit.flat(Color(0.90, 0.72, 0.30), 0.0, 0.3, 0.8), n)
		"scrap":
			land._fit("rusted_wheel_rim_01", Vector3(0.10, 0, 0), Vector3(0.36, 0.2, 0.36), 1.0, n)
			var st := _st(0.7)
			Things.rod(st, Vector3(-0.32, 0.08, 0.20), Vector3(0.14, 0.24, 0.14), 0.035, 16)
			Geo.block(st, Transform3D(Basis(Vector3(1, 1, 0).normalized(), 0.7), Vector3(-0.12, 0.05, 0.10)), Vector3(0.24, 0.02, 0.18), 0.004)
			Geo.done(st, Kit.metal(Color(0.45, 0.46, 0.48), 0.6), n)
		"chip", "plan":
			var c := k == "chip"
			var st := _st()
			Geo.block(st, Transform3D(Basis(Vector3.RIGHT, -0.5)), Vector3(0.42, 0.36 if c else 0.5, 0.024), 0.008)
			Geo.done(st, Kit.flat(Color(0.05, 0.28, 0.13) if c else Color(0.10, 0.24, 0.52), 0.05, 0.4), n)
			var b := Basis(Vector3.RIGHT, -0.5)
			var g := _st()
			if c:
				for i in 7:
					for s: float in [-1.0, 1.0]:
						Geo.block(g, Transform3D(b, b * Vector3(-0.16 + i * 0.053, 0.16 * s, 0.014)), Vector3(0.022, 0.05, 0.012), 0.002)
			else:
				for i in 5:
					Geo.block(g, Transform3D(b, b * Vector3(0, -0.18 + i * 0.09, 0.014)), Vector3(0.34, 0.006, 0.006), 0.001)
					Geo.block(g, Transform3D(b, b * Vector3(-0.15 + i * 0.075, 0, 0.014)), Vector3(0.006, 0.42, 0.006), 0.001)
			Geo.done(g, Kit.flat(Color(0.90, 0.72, 0.30) if c else Color(0.7, 0.88, 1.0), 0.1 if c else 0.5, 0.3, 0.7 if c else 0.0), n)
			var h := _st()
			Geo.block(h, Transform3D(b, b * Vector3(0, 0, 0.03)), Vector3(0.17, 0.17, 0.05), 0.008)
			Geo.done(h, Kit.flat(Color(0.03, 0.035, 0.04) if c else Color("3ff0ff"), 0.0 if c else 0.15, 0.35), n)
		"chem":
			var st := _st()
			Things.up(st, Vector3(0, 0.12, 0), 0.06, 0.19, 0.24, 28)
			Geo.done(st, Kit.flat(Color(0.45, 0.65, 0.10), 0.15, 0.06), n)
			var g := _st()
			Things.up(g, Vector3(0, 0.30, 0), 0.06, 0.055, 0.14, 24)
			Geo.done(g, Kit.flat(Color(0.75, 0.9, 0.85), 0.0, 0.05), n)
			var t := _st()
			Things.up(t, Vector3(0, 0.40, 0), 0.07, 0.06, 0.08, 20)
			Geo.done(t, Kit.flat(Color(0.42, 0.26, 0.14)), n)
		"note":
			for i in 3:
				var st := _st()
				Geo.block(st, Transform3D(Basis(Vector3.BACK, 0.14 * (i - 1)) * Basis(Vector3.RIGHT, -0.45), Vector3(0.02 * i, 0, 0.03 * i)), Vector3(0.34, 0.48, 0.008), 0.002)
				Geo.done(st, Kit.flat(Color(0.62, 0.57, 0.44) * (0.75 + 0.12 * i), 0.0, 0.9), n)
			var g := _st()
			for i in 6:
				var b := Basis(Vector3.BACK, 0.14) * Basis(Vector3.RIGHT, -0.45)
				Geo.block(g, Transform3D(b, Vector3(0.04, 0, 0.06) + b * Vector3(-0.01 * (i % 2), 0.17 - i * 0.055, 0.008)), Vector3(0.25 - 0.04 * (i % 3), 0.012, 0.004), 0.001)
			Geo.done(g, Kit.flat(Color(0.18, 0.15, 0.13), 0.0, 0.9), n)
		"vial":
			var st := _st()
			for y: float in [0.03, 0.55]:
				Things.up(st, Vector3(0, y, 0), 0.10, 0.10, 0.08, 24)
			Geo.done(st, Kit.metal(Color(0.5, 0.5, 0.55), 0.1), n)
			var c := _st()
			Things.up(c, Vector3(0, 0.29, 0), 0.075, 0.075, 0.46, 24)
			Geo.done(c, Kit.flat(Color(0.35, 0.12, 0.65), 0.35, 0.08), n)
		"slime", "spore":
			var r := RandomNumberGenerator.new()
			r.seed = 5
			var m := Kit.flat(Color(0.10, 0.34, 0.14) if k == "slime" else Color(0.36, 0.20, 0.26), 0.08, 0.10)
			for i in 9 if k == "slime" else 7:
				var s := SphereMesh.new()
				s.radius = r.randf_range(0.07, 0.15)
				s.height = s.radius * (1.4 if k == "slime" else 2.0)
				Kit.mesh(n, s, m, Transform3D(Basis(), Vector3(r.randf_range(-0.18, 0.18), r.randf_range(0.02, 0.12 if k == "slime" else 0.24), r.randf_range(-0.12, 0.12))))
			if k == "spore":
				for i in 5:
					var s := SphereMesh.new()
					s.radius = 0.055
					s.height = 0.11
					Kit.mesh(n, s, Kit.flat(Color(0.6, 0.72, 0.12), 0.4), Transform3D(Basis(), Vector3(r.randf_range(-0.16, 0.16), r.randf_range(0.12, 0.30), r.randf_range(0.08, 0.18))))
		"spike":
			var st := _st(0.5)
			Geo.block(st, Transform3D(Basis(), Vector3(0, 0.02, 0)), Vector3(0.56, 0.04, 0.32), 0.008)
			for i in 14:
				var p := Vector3(-0.23 + (i % 7) * 0.077, 0.04, -0.08 + 0.16 * (i / 7))
				Things.up(st, p + Vector3(0, 0.12, 0), 0.002, 0.020, 0.24, 8)
			Geo.done(st, Kit.metal(Color(0.5, 0.52, 0.55), 0.45), n)
		"mine":
			var st := _st(0.35)
			Things.up(st, Vector3(0, 0.05, 0), 0.26, 0.24, 0.10, 36)
			Things.up(st, Vector3(0, 0.13, 0), 0.13, 0.12, 0.06, 28)
			Geo.done(st, Kit.metal(Color(0.17, 0.20, 0.12), 0.35), n)
			Things.bulb(n, Vector3(0, 0.18, 0), Color(1.0, 0.18, 0.08), 0.035, 1.2)
