extends Node3D
## Chụp lại toàn bộ tranh truyện từ mô hình 3D: --out=thư mục [--only=city,cell]. Mỗi tranh là một hàm t_ten.
const CIV := ["lcon", "lold", "loff", "lshirt", "lgirl", "llady", "ldoc", "llab"]
var land := Land.new()
var w: Node3D
var cam: Camera3D
var env: Environment
var rng := RandomNumberGenerator.new()
var win: StandardMaterial3D

func _ready() -> void:
	var only: PackedStringArray = Dev.text("only").split(",") if Dev.has("only") else PackedStringArray()
	for m: Dictionary in get_method_list():
		var n: String = m.name
		if not n.begins_with("t_") or not only.is_empty() and not n.trim_prefix("t_") in only:
			continue
		w = Node3D.new()
		add_child(w)
		rng.seed = hash(n)
		seed(hash(n))
		cam = Camera3D.new()
		cam.fov = 40
		cam.near = 0.05
		w.add_child(cam)
		var e := WorldEnvironment.new()
		env = Environment.new()
		e.environment = env
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.004, 0.005, 0.007)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.6, 0.7, 0.9)
		env.ambient_light_energy = 0.10
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.fog_enabled = true
		env.fog_light_color = Color(0.02, 0.025, 0.03)
		env.fog_density = 0.02
		env.glow_enabled = true
		env.glow_intensity = 0.5
		w.add_child(e)
		call(n)
		cam.current = true
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Dev.a.out, n.trim_prefix("t_")])
		w.free()
	print("XONG TRANH")
	get_tree().quit()

# ---------- Đồ nghề ----------
## Nhìn từ a tới b, đẩy chủ thể lên phần trên của tranh vì khung chữ nằm ở dưới.
func look(a: Vector3, b: Vector3, fov := 40.0, up := 0.20) -> void:
	cam.fov = fov
	cam.look_at_from_position(a, b - Vector3(0, a.distance_to(b) * tan(deg_to_rad(fov * 0.5)) * up, 0))

func mood(fog: Color, dens: float, amb: Color, k: float, sky := Color(-1, 0, 0)) -> void:
	env.fog_light_color = fog
	env.fog_density = dens
	env.ambient_light_color = amb
	env.ambient_light_energy = k
	env.background_color = fog if sky.r < 0.0 else sky

func spot(a: Vector3, b: Vector3, c: Color, e: float, ang := 32.0, r := 0.0) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.spot_angle = ang
	l.spot_range = r if r > 0.0 else a.distance_to(b) * 2.2
	l.shadow_enabled = true
	l.shadow_blur = 1.6
	w.add_child(l)
	l.look_at_from_position(a, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	return l

func omni(p: Vector3, c: Color, e: float, r := 6.0, sh := false) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.shadow_enabled = sh
	l.position = p
	w.add_child(l)

func sun(rot: Vector3, c: Color, e: float) -> void:
	var l := DirectionalLight3D.new()
	l.rotation = rot
	l.light_color = c
	l.light_energy = e
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 60.0
	w.add_child(l)

func box(p: Vector3, s: Vector3, m: Material, yaw := 0.0, to: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return Kit.mesh(to if to else w, b, m, Transform3D(Basis(Vector3.UP, yaw), p))

func ball(p: Vector3, s: Vector3, m: Material, to: Node3D = null) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = 0.5
	b.height = 1.0
	return Kit.mesh(to if to else w, b, m, Transform3D(Basis().scaled(s), p))

func cyl(a: Vector3, b: Vector3, r: float, m: Material, to: Node3D = null) -> void:
	var st := Geo.begin()
	st.set_color(Color(0.5, 0, 0))
	Things.rod(st, a, b, r, 24)
	Geo.done(st, m, to if to else w)

func tri(n: String, k: float, t := Color.WHITE) -> StandardMaterial3D:
	return Kit.pbr(n, k, t, 0.0, true)

func prop(n: String, p: Vector3, s: Vector3, a := 0.0) -> Node3D:
	return land._fit(n, p, s, a, w)

func say(t: String, p: Vector3, size: float, c: Color, to: Node3D = null, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://assets/font/ui.ttf")
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = p
	l.rotation = rot
	(to if to else w).add_child(l)
	return l

# ---------- Người ----------
func _aim(sk: Skeleton3D, bone: Dictionary, a: String, b: String, d: Vector3) -> void:
	var i: int = bone[a]
	var g := sk.get_bone_global_pose(i)
	var cur := (sk.get_bone_global_pose(bone[b]).origin - g.origin).normalized()
	var nb := Basis(Quaternion(cur, d.normalized())) * g.basis.orthonormalized()
	var pr := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(pr).basis.orthonormalized() if pr >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (pb.inverse() * nb).get_rotation_quaternion())

## id: 0..3 là đội, 4 là Mister V, còn lại là tên mẫu người.
func man(id: Variant, p: Vector3, yaw := 0.0, pose := "idle", seat := 0.45, tint := Color.WHITE) -> Node3D:
	var r: Node3D
	var girl := false
	if id is int:
		r = MisterV.body(id - 4) if id >= 4 else Man.body(id)
		girl = id == 3
	else:
		var real := {"lcon": "zcon", "lold": "zold", "loff": "zoff", "lshirt": "zshirt", "lgirl": "zgirl", "llady": "zlady", "lsol": "zsol", "ldoc": "zdoc", "llab": "zlab"}
		r = Rig.make(real[id], id, tint, true)
		girl = id in ["lgirl", "llady"]
	var h := Node3D.new()
	w.add_child(h)
	h.add_child(r)
	h.position = p
	h.rotation.y = yaw
	var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
	var clip := ("f_" if girl else "m_") + (pose if pose in ["walk", "run", "limp"] else "idle")
	ap.play(clip)
	ap.seek(rng.randf() * ap.get_animation(clip).length, true)
	var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
	var bone := {}
	for b in sk.get_bone_count():
		bone[Rig.short(sk.get_bone_name(b))] = b
	var hip: float = sk.get_bone_global_pose(bone["Hips"]).origin.y
	var go := func(a: String, b: String, d: Vector3) -> void: _aim(sk, bone, a, b, d)
	match pose:
		"sit", "sitlow", "bound":
			h.position.y += seat + 0.10 - hip
			for x: Array in [["Left", 1.0], ["Right", -1.0]]:
				var low := pose == "sitlow"
				go.call(x[0] + "UpLeg", x[0] + "Leg", Vector3(x[1] * 0.18, 0.62 if low else -0.04, 1))
				go.call(x[0] + "Leg", x[0] + "Foot", Vector3(0, -1, 0.35 if low else 0.06))
				if pose == "bound":
					go.call(x[0] + "Arm", x[0] + "ForeArm", Vector3(x[1] * 0.25, -1, -0.35))
					go.call(x[0] + "ForeArm", x[0] + "Hand", Vector3(-x[1] * 0.5, -0.5, -0.6))
				else:
					go.call(x[0] + "Arm", x[0] + "ForeArm", Vector3(x[1] * 0.22, -0.85, 0.42))
					go.call(x[0] + "ForeArm", x[0] + "Hand", Vector3(-x[1] * 0.28, -0.12 if not low else 0.15, 1))
			go.call("Spine", "Spine1", Vector3(0, 1, 0.16))
		"kneel":
			h.position.y += 0.52 - hip
			go.call("LeftUpLeg", "LeftLeg", Vector3(0.14, 0.02, 1))
			go.call("LeftLeg", "LeftFoot", Vector3(0, -1, 0.0))
			go.call("RightUpLeg", "RightLeg", Vector3(-0.05, -1, 0.12))
			go.call("RightLeg", "RightFoot", Vector3(0, -0.08, -1))
			go.call("Spine", "Spine1", Vector3(0, 1, 0.45))
			for x: Array in [["Left", 1.0], ["Right", -1.0]]:
				go.call(x[0] + "Arm", x[0] + "ForeArm", Vector3(x[1] * 0.15, -0.8, 0.6))
				go.call(x[0] + "ForeArm", x[0] + "Hand", Vector3(-x[1] * 0.2, -0.35, 1))
		"aim":
			go.call("RightArm", "RightForeArm", Vector3(-0.42, -0.9, 0.05))
			go.call("RightForeArm", "RightHand", Vector3(0.40, 0.55, 0.8))
			go.call("LeftArm", "LeftForeArm", Vector3(0.05, -0.55, 0.85))
			go.call("LeftForeArm", "LeftHand", Vector3(-0.30, 0.45, 1))
			var hd := sk.get_bone_global_pose(bone["RightHand"]).origin
			var g: Node3D = load("res://guns/ak.glb").instantiate()
			h.add_child(g)
			g.transform = Transform3D(Basis(Vector3.UP, PI), hd + Vector3(0.0, 0.05, 0.10))
			for x: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
				x.visible = true
		"reach":
			go.call("RightArm", "RightForeArm", Vector3(-0.2, 0.15, 1))
			go.call("RightForeArm", "RightHand", Vector3(0.05, 0.30, 1))
		"point":
			go.call("RightArm", "RightForeArm", Vector3(-0.15, -0.05, 1))
			go.call("RightForeArm", "RightHand", Vector3(0.0, 0.05, 1))
		"carry":
			for x: Array in [["Left", 1.0], ["Right", -1.0]]:
				go.call(x[0] + "Arm", x[0] + "ForeArm", Vector3(x[1] * 0.12, -0.75, 0.6))
				go.call(x[0] + "ForeArm", x[0] + "Hand", Vector3(-x[1] * 0.10, 0.12, 1))
		"up":
			for x: Array in [["Left", 1.0], ["Right", -1.0]]:
				go.call(x[0] + "Arm", x[0] + "ForeArm", Vector3(x[1] * 0.7, 0.75, 0.2))
				go.call(x[0] + "ForeArm", x[0] + "Hand", Vector3(x[1] * 0.15, 1, 0.1))
		"grab":
			go.call("RightArm", "RightForeArm", Vector3(-0.15, 1, 0.15))
			go.call("RightForeArm", "RightHand", Vector3(0.05, 1, -0.05))
		"finger":
			go.call("RightArm", "RightForeArm", Vector3(-0.55, -0.75, 0.25))
			go.call("RightForeArm", "RightHand", Vector3(-0.05, 1, 0.45))
		"lie":
			r.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, seat + 0.13, 0.9))
			for x: Array in [["Left", 1.0], ["Right", -1.0]]:
				go.call(x[0] + "Arm", x[0] + "ForeArm", Vector3(x[1] * 0.35, -1, 0.1))
				go.call(x[0] + "ForeArm", x[0] + "Hand", Vector3(-x[1] * 0.2, -1, 0.3))
	for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1
	return h

func dead(k: int, p: Vector3, yaw: float, clip := "", s := 1.0) -> void:
	var l: Array = [["walker", "walker"], ["zcon", "zcon"], ["zold", "zold"], ["zoff", "zoff"], ["zshirt", "zshirt"], ["zgirl", "zgirl"], ["zlady", "zlady"], ["zsol", "zsol"], ["runner", "runner"], ["zdoc", "zdoc"], ["bare", "zrip"], ["riot2", "giap"]][k % 12]
	var r := Rig.make(l[0], l[1])
	w.add_child(r)
	r.position = p
	r.rotation.y = yaw
	r.scale = Vector3.ONE * s
	var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
	var c: String = clip if clip != "" and ap.has_animation(clip) else ["walk", "run", "walk", "idle"][k % 4]
	ap.play(c)
	ap.seek(rng.randf() * ap.get_animation(c).length, true)
	for m: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1

# ---------- Bối cảnh ----------
func ground(n: String, k: float, t := Color.WHITE, y := 0.0) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(160, 160)
	Kit.mesh(w, p, tri(n, k, t), Transform3D(Basis(), Vector3(0, y, 0)))

func room(wall: String, k: float, t: Color, floor_n: String, ft: Color, sx := 9.0, sz := 6.0, h := 3.4) -> void:
	ground(floor_n, 0.4, ft)
	box(Vector3(0, h * 0.5, -sz * 0.5 - 0.1), Vector3(sx + 0.4, h, 0.2), tri(wall, k, t))
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * (sx * 0.5 + 0.1), h * 0.5, 0), Vector3(0.2, h, sz + 6.0), tri(wall, k, t))
	box(Vector3(0, h + 0.1, 0), Vector3(sx + 0.4, 0.2, sz + 6.0), tri("concrete_layers_02", 0.4, t * 0.7))

## Nhà cao tầng có ô cửa sổ sáng; ruin: gãy nham nhở phía trên.
func tower(p: Vector3, s: Vector3, lit: float, wall: Color, glow: Color, ruin := false) -> void:
	var im := Image.create(64, 128, false, Image.FORMAT_RGB8)
	var em := Image.create(64, 128, false, Image.FORMAT_RGB8)
	im.fill(wall)
	em.fill(Color.BLACK)
	for y in 16:
		for x in 8:
			var on := rng.randf() < lit
			var c := glow * rng.randf_range(0.35, 1.0) if on else wall * 0.25
			im.fill_rect(Rect2i(x * 8 + 2, y * 8 + 2, 4, 5), c)
			if on:
				em.fill_rect(Rect2i(x * 8 + 2, y * 8 + 2, 4, 5), c)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.emission_enabled = lit > 0.0
	m.emission_texture = ImageTexture.create_from_image(em)
	m.emission_energy_multiplier = 1.4
	m.uv1_scale = Vector3(3.0 * roundf(maxf(1.0, s.x / 8.0)), 2.0 * roundf(maxf(1.0, s.y / 16.0)), 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.9
	box(p + Vector3(0, s.y * 0.5, 0), s, m)
	if ruin:
		for i in 7:
			var q := Vector3(rng.randf_range(0.10, 0.34) * s.x, rng.randf_range(0.04, 0.24) * s.y, s.z * rng.randf_range(0.3, 0.9))
			box(p + Vector3(rng.randf_range(-0.5, 0.5) * (s.x - q.x), s.y + q.y * 0.4, 0), q, m)
		for i in 4:
			var a := p + Vector3(rng.randf_range(-0.4, 0.4) * s.x, s.y, 0)
			cyl(a, a + Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(1.5, 4.0), 0), 0.08, Kit.flat(Color(0.02, 0.02, 0.02)))

func skyline(z: float, n: int, lit: float, wall: Color, glow: Color, ruin: bool, hi := 34.0, wide := 90.0) -> void:
	for i in n:
		var x := -wide + 2.0 * wide * (i + rng.randf_range(0.1, 0.9)) / n
		var h := rng.randf_range(0.35, 1.0) * hi * (1.0 - 0.35 * absf(x) / wide)
		tower(Vector3(x, 0, z - rng.randf_range(0, 22)), Vector3(rng.randf_range(7, 15), h, 9), lit, wall, glow, ruin)

func sky(top: Color, low: Color, h := 0.45) -> void:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, top)
	g.gradient.set_color(1, low)
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, h * 2.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_texture = g
	var q := QuadMesh.new()
	q.size = Vector2(420, 130)
	Kit.mesh(w, q, m, Transform3D(Basis(), Vector3(0, 45, -120)), false)

func puffs(n: int, area: AABB, size: float, c: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Geo.tex("smoke0") if ResourceLoader.exists("res://tex/smoke0.png") else _soft()
	m.albedo_color = c
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	for i in n:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size * rng.randf_range(0.6, 1.5)
		Kit.mesh(w, q, m, Transform3D(Basis(), area.position + area.size * Vector3(rng.randf(), rng.randf(), rng.randf())), false)

func _soft() -> Texture2D:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color.WHITE)
	g.gradient.set_color(1, Color(1, 1, 1, 0))
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	return g

## Lửa: nhiều lưỡi lửa dựng đứng.
func fire(p: Vector3, wide: float, h: float, n: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/v3/flame.gdshader")
	m.set_shader_parameter("noise", load("res://tex/noise.png"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	for i in n:
		var s := rng.randf_range(0.6, 1.1)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(h * 0.7 * s, h * s, 1)), p + Vector3(rng.randf_range(-0.5, 0.5) * wide, h * s * 0.5, rng.randf_range(-0.4, 0.4))))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(rng.randf(), 1.0, 0, 0))
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = m
	w.add_child(o)
	omni(p + Vector3(0, h * 0.5, 0.8), Color(1.0, 0.45, 0.12), 6.0, h * 5.0)

func water(c: Color, y := 0.0) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.12
	m.metallic_specular = 0.8
	m.normal_enabled = true
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 7.0
	nt.noise = FastNoiseLite.new()
	nt.noise.frequency = 0.02
	nt.generate_mipmaps = true
	var im := (nt.noise as FastNoiseLite).get_seamless_image(512, 512)
	im.bump_map_to_normal_map(6.0)
	im.generate_mipmaps()
	m.normal_texture = ImageTexture.create_from_image(im)
	m.uv1_scale = Vector3(60, 26, 1)
	var p := PlaneMesh.new()
	p.size = Vector2(240, 240)
	Kit.mesh(w, p, m, Transform3D(Basis(), Vector3(0, y, -60)))

func trees(n: int, z0: float, z1: float, wide: float, h := 7.0, gap := 0.0) -> void:
	var m := Kit.flat(Color(0.035, 0.032, 0.025), 0.0, 0.95)
	for i in n:
		var x := rng.randf_range(gap, wide) * (1.0 if rng.randf() < 0.5 else -1.0)
		var p := Vector3(x, -0.3, rng.randf_range(z0, z1))
		var st := Geo.begin()
		_twig(st, p, Vector3(rng.randf_range(-0.15, 0.15), 1, 0), h * rng.randf_range(0.25, 0.42), 0.16, 0)
		Geo.done(st, m, w)

func _twig(st: SurfaceTool, p: Vector3, d: Vector3, l: float, r: float, k: int) -> void:
	var q := p + d.normalized() * l
	Things.rod(st, p, q, r, 6)
	if k < 5:
		for i in 2 if k > 0 else 3:
			_twig(st, q, d + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.25, 0.5), rng.randf_range(-0.6, 0.6)), l * rng.randf_range(0.55, 0.8), r * 0.62, k + 1)

## Màn hình của Mister V: hốc màn nhung đỏ có khung thép.
func screen(p: Vector3, s: Vector2, face := -1, pose := "idle") -> void:
	var m := Kit.metal(Color(0.16, 0.17, 0.18), 0.5)
	for x: float in [-1.0, 1.0]:
		box(p + Vector3(x * (s.x * 0.5 + 0.06), 0, 0.05), Vector3(0.14, s.y + 0.26, 0.22), m)
		box(p + Vector3(0, x * (s.y * 0.5 + 0.06), 0.05), Vector3(s.x + 0.26, 0.14, 0.22), m)
	if face < 0:
		box(p + Vector3(0, 0, -0.02), Vector3(s.x, s.y, 0.04), Kit.flat(Color(0.012, 0.016, 0.022), 0.0, 0.08))
		return
	var v := SubViewport.new()
	v.size = Vector2i(int(700 * s.x / s.y), 700)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	w.add_child(v)
	show_v(v, face, pose)
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.albedo_texture = v.get_texture()
	t.disable_fog = true
	var q := QuadMesh.new()
	q.size = s
	Kit.mesh(w, q, t, Transform3D(Basis(), p + Vector3(0, 0, 0.03)), false)
	omni(p + Vector3(0, 0, 1.2), Color(1.0, 0.16, 0.12), 2.6, 7.0)

func show_v(v: Node, face: int, pose: String) -> void:
	var keep := w
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.03, 0.0, 0.0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(1.0, 0.5, 0.45)
	e.environment.ambient_light_energy = 0.12
	v.add_child(e)
	w = Node3D.new()
	v.add_child(w)
	curtain(Vector3(0, 1.4, -0.7), 5.0, 3.6)
	man(4 + face, Vector3.ZERO, 0.08, pose)
	spot(Vector3(-0.9, 2.6, 1.8), Vector3(0, 1.45, 0), Color(1.0, 0.86, 0.72), 4.0, 34.0)
	omni(Vector3(1.1, 1.5, -0.2), Color(1.0, 0.2, 0.12), 1.6, 3.0)
	var c := Camera3D.new()
	c.fov = 30
	w.add_child(c)
	c.look_at_from_position(Vector3(0, 1.62, 1.62), Vector3(0, 1.50, 0))
	c.current = true
	w = keep

func curtain(p: Vector3, wide: float, h: float, c := Color(0.36, 0.012, 0.014)) -> void:
	var st := Geo.begin()
	var n := int(wide * 16)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	m.metallic_specular = 0.3
	for i in n:
		var x0 := -wide * 0.5 + wide * i / n
		var x1 := x0 + wide / n
		Geo.quad(st, p + Vector3(x0, -h * 0.5, 0.09 * sin(x0 * 21.0) + 0.05 * sin(x0 * 8.0)), Vector3(x1 - x0, 0, 0.09 * (sin(x1 * 21.0) - sin(x0 * 21.0)) + 0.05 * (sin(x1 * 8.0) - sin(x0 * 8.0))), Vector3(0, h, 0), Vector2.ZERO, Vector2.ONE)
	st.generate_normals()
	Geo.done(st, m, w)

func bars(p: Vector3, wide: float, h: float) -> void:
	var m := Kit.metal(Color(0.22, 0.24, 0.25), 0.6)
	for i in int(wide / 0.16) + 1:
		cyl(p + Vector3(-wide * 0.5 + i * 0.16, 0, 0), p + Vector3(-wide * 0.5 + i * 0.16, h, 0), 0.022, m)
	for y: float in [0.25, 0.95]:
		cyl(p + Vector3(-wide * 0.5, h * y, 0), p + Vector3(wide * 0.5, h * y, 0), 0.03, m)

func lamp(p: Vector3, c: Color, e: float, b := Vector3.ZERO, ang := 40.0) -> void:
	box(p, Vector3(0.7, 0.06, 0.16), Kit.metal(Color(0.12, 0.12, 0.13), 0.4))
	box(p - Vector3(0, 0.04, 0), Vector3(0.6, 0.03, 0.10), Kit.flat(c, 3.0))
	spot(p - Vector3(0, 0.08, 0), b if b != Vector3.ZERO else p - Vector3(0, 3, 0), c, e, ang, 9.0)

func table(p: Vector3, s: Vector3, m: Material) -> void:
	box(p + Vector3(0, s.y - 0.03, 0), Vector3(s.x, 0.06, s.z), m)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(p + Vector3(x * (s.x * 0.5 - 0.06), s.y * 0.5 - 0.03, z * (s.z * 0.5 - 0.06)), Vector3(0.07, s.y - 0.06, 0.07), m)

func wood() -> Material:
	return tri("wood_planks_dirt", 0.8, Color(0.55, 0.42, 0.30))

func bench(p: Vector3, l := 1.6) -> void:
	table(p, Vector3(l, 0.45, 0.42), wood())

# ---------- Buồng giam và phòng nghỉ ----------
func cell(v := -1, pose := "idle", dim := 1.0) -> void:
	mood(Color(0.012, 0.015, 0.02), 0.03, Color(0.6, 0.72, 0.95), 0.32 * dim)
	room("damaged_concrete_floor", 0.35, Color(0.62, 0.66, 0.70), "concrete_floor_damaged_01", Color(0.55, 0.55, 0.55), 9.0, 5.0, 3.6)
	screen(Vector3(0, 2.15, -2.42), Vector2(2.5, 1.55), v, pose)
	box(Vector3(-3.1, 1.35, -2.45), Vector3(1.9, 2.5, 0.08), tri("worn_shutter", 0.5, Color(0.5, 0.55, 0.6)))
	box(Vector3(3.2, 1.4, -2.48), Vector3(1.7, 2.7, 0.02), Kit.flat(Color(0.002, 0.002, 0.003)))
	bars(Vector3(3.2, 0.05, -2.35), 1.7, 2.7)
	cyl(Vector3(-4.6, 3.35, -2.3), Vector3(4.6, 3.35, -2.3), 0.07, Kit.metal(Color(0.3, 0.2, 0.12), 0.8))
	if dim > 0.5:
		lamp(Vector3(-0.6, 3.45, -0.6), Color(0.85, 0.93, 1.0) if v < 0 else Color(1.0, 0.72, 0.62), 5.0 if v < 0 else 2.2, Vector3(0, 0, -0.4), 62.0)
	look(Vector3(0.3, 1.55, 5.0), Vector3(0, 1.45, -1.6), 46, 0.10)

func t_cell() -> void:
	cell()
	bench(Vector3(0.7, 0, -0.9), 2.0)
	man(2, Vector3(0.7 + 0.9, 0, -0.9), PI * 0.5 + PI, "lie", 0.45)
	man(0, Vector3(-2.2, 0, -1.6), 0.5, "sitlow", 0.0)
	man(3, Vector3(2.3, 0, -1.2), -1.1)
	man(1, Vector3(3.3, 0, -0.6), -1.5)

func t_dark() -> void:
	cell(-1, "idle", 0.25)
	env.ambient_light_energy = 0.22
	omni(Vector3(3.0, 1.6, -0.6), Color(0.35, 0.5, 1.0), 2.4, 8.0)
	bench(Vector3(0.7, 0, -0.9), 2.0)
	man(0, Vector3(-2.0, 0, -1.4), 0.6, "sitlow", 0.0)
	man(2, Vector3(0.5, 0, -0.9), 0.1, "sit")
	man(3, Vector3(2.0, 0, -1.4), -0.5)

func t_rest() -> void:
	cell()
	bench(Vector3(-2.0, 0, -1.0), 2.0)
	bench(Vector3(1.4, 0, -1.0), 1.4)
	man(0, Vector3(-2.5, 0, -1.0), 0.3, "sit")
	man(3, Vector3(-1.5, 0, -1.0), -0.2, "sit")
	man(2, Vector3(1.4, 0, -1.0), -0.3, "sit")
	man(1, Vector3(3.0, 0, -0.9), -0.9)

func _four_watch() -> void:
	man(0, Vector3(-1.9, 0, 0.7), PI + 0.45)
	man(2, Vector3(-1.0, 0, 0.2), PI + 0.2)
	man(3, Vector3(1.1, 0, 0.3), PI - 0.2)
	man(1, Vector3(2.0, 0, 0.8), PI - 0.45)

func t_tv() -> void:
	cell(0, "finger")
	_four_watch()

func t_tv2() -> void:
	cell(2)
	_four_watch()

func _pills() -> void:
	table(Vector3(0, 0, -0.9), Vector3(1.5, 0.8, 0.6), Kit.metal(Color(0.5, 0.52, 0.55), 0.2))
	for i in 4:
		cyl(Vector3(-0.45 + i * 0.3, 0.80, -0.75), Vector3(-0.45 + i * 0.3, 0.86, -0.75), 0.09, Kit.flat(Color(0.8, 0.82, 0.85), 0.0, 0.2, 0.6))
		ball(Vector3(-0.45 + i * 0.3, 0.88, -0.75), Vector3(0.09, 0.05, 0.05), Kit.flat(Color(0.75, 0.35, 1.0), 2.0))
	spot(Vector3(0, 3.3, -0.7), Vector3(0, 0.8, -0.8), Color(0.92, 0.88, 1.0), 6.0, 14.0)

func t_pill() -> void:
	cell(0, "finger")
	_pills()
	_four_watch()

func t_pill2() -> void:
	cell(1)
	_pills()
	_four_watch()

func t_guard() -> void:
	cell(1)
	man("lsol", Vector3(2.5, 0, -0.9), -1.6, "aim")
	man("lsol", Vector3(3.3, 0, -0.2), -1.7, "aim")
	man(1, Vector3(1.1, 0, -0.5), 1.5, "kneel")
	man(0, Vector3(-2.6, 0, 0.3), 1.7)
	man(2, Vector3(-1.7, 0, 0.0), 1.6)
	man(3, Vector3(-0.9, 0, 0.4), 1.7)

func t_lift() -> void:
	mood(Color(0.012, 0.015, 0.02), 0.03, Color(0.6, 0.72, 0.95), 0.10)
	room("worn_corrugated_iron", 0.5, Color(0.55, 0.6, 0.66), "metal_grate_rusty", Color(0.6, 0.6, 0.6), 7.0, 3.6, 3.2)
	cyl(Vector3(-3.4, 1.05, -1.6), Vector3(3.4, 1.05, -1.6), 0.05, Kit.metal(Color(0.6, 0.35, 0.08), 0.5))
	box(Vector3(2.0, 2.3, -1.75), Vector3(0.8, 0.45, 0.05), Kit.flat(Color(0.02, 0.10, 0.05), 0.4))
	say("TẦNG  ▲", Vector3(2.0, 2.3, -1.71), 0.16, Color(0.3, 1.0, 0.5)).shaded = false
	lamp(Vector3(0, 3.1, -0.4), Color(0.9, 0.95, 1.0), 6.0, Vector3(0, 0, -0.4), 60.0)
	man(0, Vector3(-2.0, 0, -0.9), 0.3)
	man(2, Vector3(-0.8, 0, -1.1), 0.1)
	man(3, Vector3(0.5, 0, -1.0), -0.2)
	man(1, Vector3(1.8, 0, -0.9), -0.4)
	look(Vector3(-0.4, 1.5, 3.9), Vector3(0, 1.25, -1.2), 42)

func t_cam() -> void:
	mood(Color(0.03, 0.006, 0.008), 0.03, Color(1.0, 0.45, 0.5), 0.35)
	room("worn_corrugated_iron", 0.5, Color(0.55, 0.45, 0.48), "metal_grate_rusty", Color(0.6, 0.5, 0.5), 7.0, 3.6, 3.4)
	var c := Vector3(0, 2.75, -1.4)
	box(c + Vector3(0, 0.25, -0.1), Vector3(0.10, 0.5, 0.10), Kit.metal(Color(0.2, 0.2, 0.2), 0.4))
	box(c, Vector3(0.34, 0.26, 0.6), Kit.metal(Color(0.35, 0.36, 0.38), 0.3))
	cyl(c + Vector3(0, 0, 0.28), c + Vector3(0, 0, 0.42), 0.10, Kit.flat(Color(0.01, 0.01, 0.01), 0.0, 0.1))
	ball(c + Vector3(0, 0, 0.42), Vector3(0.14, 0.14, 0.06), Kit.flat(Color(1.0, 0.05, 0.03), 3.0))
	spot(c + Vector3(0, -0.1, 0.5), Vector3(0, 0, 0.2), Color(1.0, 0.10, 0.10), 14.0, 40.0)
	man(0, Vector3(-1.9, 0, -0.5), 0.6)
	man(3, Vector3(-0.7, 0, -0.2), 0.3)
	man(2, Vector3(0.8, 0, -0.2), -0.3)
	man(1, Vector3(1.9, 0, -0.5), -0.6)
	look(Vector3(0.3, 1.1, 3.9), Vector3(0, 1.7, -1.2), 46, 0.05)

# ---------- Thế giới ----------
func _waste(sky_low: Color) -> void:
	mood(sky_low * 0.30, 0.011, sky_low, 0.30)
	sky(Color(0.05, 0.02, 0.05), sky_low, 0.40)
	ground("mud_cracked_dry_riverbed_002", 0.22, Color(0.45, 0.36, 0.32))
	skyline(-55, 14, 0.0, Color(0.16, 0.12, 0.13), Color.BLACK, true, 36)
	skyline(-34, 8, 0.0, Color(0.10, 0.08, 0.085), Color.BLACK, true, 20)
	sun(Vector3(-0.32, 2.7, 0), sky_low * 1.6 + Color(0.4, 0.2, 0.1), 1.6)

func t_city() -> void:
	_waste(Color(0.95, 0.36, 0.14))
	for i in 7:
		prop("covered_car", Vector3(rng.randf_range(-11, 11), 0, rng.randf_range(-16, -2)), Vector3(2.0, 1.5, 4.4), rng.randf() * TAU)
	for i in 5:
		prop("street_lamp_02", Vector3(-9 + i * 5.0, 0, -12 - i), Vector3(1.4, 5.5, 1.4), rng.randf() * TAU).rotation.z = rng.randf_range(-0.25, 0.25)
	puffs(16, AABB(Vector3(-26, 0, -34), Vector3(52, 5, 16)), 15.0, Color(1.0, 0.45, 0.22, 0.10))
	look(Vector3(0, 2.1, 8), Vector3(0, 5.0, -20), 48, 0.0)

func t_rise() -> void:
	_waste(Color(0.90, 0.48, 0.34))
	for i in 9:
		dead([0, 1, 2, 3, 4, 5, 6, 8, 9][i], Vector3(-5.6 + i * 1.4, 0, rng.randf_range(-4.5, -0.6)), rng.randf_range(-0.6, 0.6), "walk")
	puffs(12, AABB(Vector3(-26, 0, -30), Vector3(52, 4, 12)), 14.0, Color(1.0, 0.5, 0.35, 0.10))
	look(Vector3(0, 1.0, 4.2), Vector3(0, 1.8, -6), 46, 0.08)

func t_horde() -> void:
	_waste(Color(0.95, 0.12, 0.05))
	for i in 46:
		dead(i, Vector3(rng.randf_range(-1, 1) * (2.5 + i * 0.14), 0, -1.5 - i * 0.24), rng.randf_range(-0.4, 0.4), "run" if i % 3 else "walk")
	dead(10, Vector3(-3.4, 0, -4.5), 0.3, "walk", 1.6)
	dead(11, Vector3(3.6, 0, -5.0), -0.3, "walk", 1.6)
	omni(Vector3(0, 3, 1), Color(1.0, 0.25, 0.1), 3.0, 12.0)
	puffs(12, AABB(Vector3(-20, 0, -26), Vector3(40, 5, 10)), 13.0, Color(1.0, 0.2, 0.1, 0.12))
	look(Vector3(0, 1.5, 3.6), Vector3(0, 1.5, -5), 48, 0.06)

func _camp() -> void:
	mood(Color(0.014, 0.017, 0.028), 0.02, Color(0.55, 0.65, 1.0), 0.40)
	ground("concrete_floor_damaged_01", 0.3, Color(0.5, 0.5, 0.55))
	box(Vector3(0, 6, -9), Vector3(60, 12, 1), tri("concrete_layers_02", 0.22, Color(0.55, 0.58, 0.66)))
	for x: float in [-7.0, 0.0, 7.0]:
		lamp(Vector3(x, 7.4, -8.0), Color(1.0, 0.88, 0.70), 22.0, Vector3(x, 0, -4.5), 42.0)
		(w.get_child(w.get_child_count() - 1) as SpotLight3D).spot_range = 16.0

func _crowd(n: int, x0: float, x1: float, z: float, yaw: float) -> void:
	for i in n:
		man(CIV[i % 8], Vector3(lerpf(x0, x1, (i + rng.randf_range(0.2, 0.8)) / n), 0, z + rng.randf_range(-0.9, 0.9)), yaw + rng.randf_range(-0.4, 0.4), "walk" if i % 3 == 0 else "idle")

func t_wall() -> void:
	_camp()
	_crowd(9, -3.6, 3.8, -2.0, PI)
	look(Vector3(0, 1.0, 5.6), Vector3(0, 3.2, -6), 50, 0.02)

func t_gate() -> void:
	_camp()
	box(Vector3(0, 2.6, -8.3), Vector3(5.6, 5.2, 0.3), tri("worn_shutter", 0.28, Color(0.85, 0.45, 0.35)))
	box(Vector3(0, 5.6, -8.2), Vector3(6.8, 0.9, 0.5), Kit.flat(Color(0.42, 0.02, 0.02), 0.5))
	say("MERIDIAN", Vector3(0, 5.6, -7.93), 0.9, Color(1.0, 0.75, 0.25)).shaded = false
	_crowd(9, -5.4, -0.6, -3.5, 1.9)
	for i in 3:
		man("lsol", Vector3(2.2 + i * 1.3, 0, -3.6 + 0.3 * i), -1.3 - 0.2 * i, "aim")
	prop("wooden_military_crate", Vector3(4.6, 0, -1.9), Vector3(1.4, 0.8, 0.9), 0.3)
	look(Vector3(0.2, 1.3, 4.4), Vector3(0, 2.6, -6), 50, 0.04)

func t_poster() -> void:
	mood(Color(0.014, 0.015, 0.022), 0.03, Color(0.7, 0.7, 1.0), 0.10)
	ground("concrete_floor_damaged_01", 0.3, Color(0.5, 0.5, 0.5))
	box(Vector3(0, 4, -3), Vector3(30, 8, 0.4), tri("worn_brick_wall", 0.35, Color(0.6, 0.6, 0.65)))
	for i in 3:
		var x := (i - 1) * 2.9
		var k := 1.35 if i == 1 else 0.9
		var c := Vector3(x, 2.5 if i == 1 else 2.35, -2.78)
		box(c, Vector3(1.35, 1.95, 0.012) * k, Kit.flat(Color(0.42, 0.025, 0.02), 0.08, 0.9))
		say("ⵀ" if false else "Φ", c + Vector3(0, 0.30 * k, 0.03), 1.05 * k, Color(1.0, 0.72, 0.18))
		say("MERIDIAN", c + Vector3(0, -0.42 * k, 0.03), 0.27 * k, Color(1.0, 0.80, 0.35))
		say("MUÔN NĂM", c + Vector3(0, -0.68 * k, 0.03), 0.20 * k, Color(1.0, 0.80, 0.35))
	spot(Vector3(0, 5.2, 0.6), Vector3(0, 2.4, -2.8), Color(1.0, 0.86, 0.65), 9.0, 40.0)
	man("loff", Vector3(-0.9, 0, -0.9), PI + 0.2)
	man("lgirl", Vector3(0.1, 0, -1.1), PI)
	man("llady", Vector3(0.9, 0, -0.8), PI - 0.2)
	look(Vector3(0.5, 1.5, 4.2), Vector3(0, 2.15, -2.8), 44, 0.05)

func t_seals() -> void:
	mood(Color(0.01, 0.012, 0.02), 0.025, Color(0.6, 0.7, 1.0), 0.3)
	ground("concrete_floor_damaged_01", 0.3, Color(0.4, 0.4, 0.45))
	for i in 4:
		var wd := 2.0 + (3 - i) * 2.4
		box(Vector3(0, 0.55 + i * 1.1, -4 - i * 1.0), Vector3(wd, 1.1, 1.2), tri("concrete_layers_02", 0.4, Color(0.7, 0.72, 0.8) if i < 3 else Color(1.5, 1.2, 0.5)))
		var n: int = [9, 7, 5, 3][i]
		for q in n:
			man(["lshirt", "lsol", "ldoc", "loff"][i] if q % 2 else ["lcon", "lsol", "llab", "loff"][i], Vector3((q - (n - 1) * 0.5) * (wd - 0.8) / n * 1.08, 1.1 + i * 1.1, -4 - i * 1.0), rng.randf_range(-0.2, 0.2))
	spot(Vector3(0, 10, -4.5), Vector3(0, 4.4, -7), Color(1.0, 0.86, 0.50), 16.0, 20.0)
	spot(Vector3(-5, 7, 3), Vector3(0, 1.5, -5), Color(0.5, 0.65, 1.0), 4.0, 40.0)
	look(Vector3(0, 2.2, 5.0), Vector3(0, 3.5, -6), 46, 0.12)

func t_throne() -> void:
	mood(Color(0.02, 0.003, 0.004), 0.02, Color(1.0, 0.4, 0.35), 0.10)
	ground("dirty_carpet", 0.4, Color(0.6, 0.1, 0.1))
	curtain(Vector3(0, 3, -6), 16, 7)
	var t := StandardMaterial3D.new()
	t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if FileAccess.file_exists(Dev.a.out + "/horde.png"):
		t.albedo_texture = ImageTexture.create_from_image(Image.load_from_file(Dev.a.out + "/horde.png"))
	t.albedo_color = Color(1.1, 0.95, 0.9)
	var q := QuadMesh.new()
	q.size = Vector2(6.0, 3.0)
	Kit.mesh(w, q, t, Transform3D(Basis(), Vector3(0, 2.9, -5.6)), false)
	for y: float in [-1.0, 1.0]:
		box(Vector3(0, 2.9 + y * 1.55, -5.6), Vector3(6.3, 0.14, 0.2), Kit.metal(Color(0.6, 0.42, 0.12), 0.2))
		box(Vector3(y * 3.08, 2.9, -5.6), Vector3(0.14, 3.2, 0.2), Kit.metal(Color(0.6, 0.42, 0.12), 0.2))
	omni(Vector3(0, 2.6, -4.2), Color(1.0, 0.30, 0.2), 3.5, 7.0)
	for i in 4:
		var x := -2.7 + i * 1.8
		box(Vector3(x, 0.75, -0.5), Vector3(0.95, 1.5, 0.2), tri("fabric_leather_02", 2.0, Color(0.6, 0.05, 0.05)))
		man("loff" if i % 2 else "lold", Vector3(x, 0.10, -0.9), PI, "sit")
	look(Vector3(0, 1.7, 3.2), Vector3(0, 2.1, -5), 46, 0.06)

func _arena(c: Color) -> void:
	mood(c * 0.03, 0.02, c, 0.10)
	ground("mud_cracked_dry_riverbed_002", 0.3, Color(0.6, 0.5, 0.42))
	box(Vector3(0, 1.4, -14), Vector3(60, 2.8, 1), tri("worn_corrugated_iron", 0.35, Color(0.7, 0.7, 0.75)))
	var m := Kit.flat(Color(0.05, 0.05, 0.07), 0.0, 0.9)
	for r in 9:
		for i in 70:
			var p := Vector3(-18 + i * 0.52 + rng.randf() * 0.2, 3.1 + r * 0.55, -15 - r * 0.9)
			ball(p, Vector3(0.30, 0.36, 0.3), m)
			box(p - Vector3(0, 0.42, 0), Vector3(0.44, 0.5, 0.26), m)
	for i in 40:
		ball(Vector3(rng.randf_range(-17, 17), rng.randf_range(3, 8), rng.randf_range(-22, -15)), Vector3.ONE * 0.10, Kit.flat(Color(0.9, 0.95, 1.0), 4.0))

func beam(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = Color(c.r * c.a, c.g * c.a, c.b * c.a, 1.0)
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = 0.08
	mesh.height = a.distance_to(b)
	mesh.cap_top = false
	mesh.cap_bottom = false
	var d := (b - a).normalized()
	var x := d.cross(Vector3.FORWARD).normalized()
	Kit.mesh(w, mesh, m, Transform3D(Basis(x, d, x.cross(d)), (a + b) * 0.5), false)

func t_arena() -> void:
	_arena(Color(0.75, 0.8, 1.0))
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		spot(Vector3(x * 1.3, 9, -9), Vector3(x * 0.25, 0, -2.6), Color(1.0, 0.92, 0.8), 9.0, 14.0)
		beam(Vector3(x * 1.3, 9, -9), Vector3(x * 0.25, 0, -2.6), 1.7, Color(1.0, 0.95, 0.85, 0.022))
	man(0, Vector3(-1.5, 0, -2.5), PI + 0.1)
	man(2, Vector3(-0.5, 0, -2.8), PI)
	man(3, Vector3(0.5, 0, -2.8), PI)
	man(1, Vector3(1.5, 0, -2.5), PI - 0.1)
	look(Vector3(0, 0.9, 2.2), Vector3(0, 2.6, -9), 50, 0.02)

func t_party() -> void:
	_arena(Color(0.7, 1.0, 0.75))
	box(Vector3(0, 0.3, -3.6), Vector3(9, 0.6, 4), tri("old_planks_02", 0.5, Color(0.9, 0.55, 0.4)))
	box(Vector3(0, 4.7, -12.5), Vector3(6.4, 1.7, 0.2), Kit.flat(Color(0.30, 0.02, 0.02), 0.6))
	say("VÔ ĐỊCH", Vector3(0, 4.7, -12.36), 1.35, Color(1.0, 0.8, 0.3)).shaded = false
	for i in 4:
		var x := -2.4 + i * 1.6
		man([0, 2, 3, 1][i], Vector3(x, 0.6, -3.2), -x * 0.08, "carry")
		box(Vector3(x, 0.6 + 1.05, -2.72), Vector3(0.36, 0.48, 0.02), Kit.flat(Color(0.9, 0.87, 0.78), 0.0, 0.9))
	for x: float in [-5.0, 5.0]:
		spot(Vector3(x, 8, 1), Vector3(x * 0.2, 0.8, -3.4), Color(1.0, 0.9, 0.75), 10.0, 20.0)
	var cs := [Color(0.9, 0.2, 0.15), Color(1.0, 0.8, 0.2), Color(0.2, 0.7, 0.6), Color(0.9, 0.9, 0.9)]
	for i in 170:
		var b := box(Vector3(rng.randf_range(-6, 6), rng.randf_range(0.7, 6), rng.randf_range(-8, 0)), Vector3(0.07, 0.10, 0.006), Kit.flat(cs[i % 4], 0.25))
		b.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
	look(Vector3(0, 1.6, 2.6), Vector3(0, 2.2, -5), 48, 0.08)

# ---------- Hồi ức ----------
func _wooden(sx := 8.0, sz := 5.0) -> void:
	mood(Color(0.016, 0.011, 0.007), 0.03, Color(1.0, 0.8, 0.6), 0.09)
	room("old_planks_02", 0.45, Color(0.62, 0.48, 0.36), "wood_planks_dirt", Color(0.5, 0.4, 0.32), sx, sz, 3.3)

func _street() -> void:
	mood(Color(0.022, 0.018, 0.014), 0.016, Color(1.0, 0.85, 0.7), 0.10)
	ground("concrete_floor_damaged_01", 0.3, Color(0.45, 0.42, 0.4))
	for x: float in [-1.0, 1.0]:
		for i in 3:
			tower(Vector3(x * (8.0 + i * 0.4), 0, -6 - i * 8), Vector3(7, rng.randf_range(9, 15), 7.4), 0.35, Color(0.20, 0.16, 0.13), Color(1.0, 0.72, 0.36))

func t_cart() -> void:
	_street()
	env.background_color = Color(0.62, 0.27, 0.12)
	env.fog_light_color = Color(0.30, 0.15, 0.08)
	sky(Color(0.35, 0.14, 0.10), Color(1.0, 0.55, 0.25), 0.4)
	var c := Vector3(0, 0, -2.6)
	box(c + Vector3(0, 0.95, 0), Vector3(2.1, 0.55, 0.95), tri("old_planks_02", 0.8, Color(0.9, 0.6, 0.4)))
	for x: float in [-0.95, 0.95]:
		cyl(c + Vector3(x, 1.2, -0.35), c + Vector3(x, 2.3, -0.35), 0.03, wood())
		cyl(c + Vector3(x, 1.2, 0.35), c + Vector3(x, 2.2, 0.35), 0.03, wood())
	for i in 9:
		box(c + Vector3(-1.08 + i * 0.27, 2.33, 0), Vector3(0.265, 0.05, 1.3), Kit.flat(Color(0.75, 0.10, 0.07) if i % 2 else Color(0.85, 0.78, 0.62), 0.0, 0.9)).rotation.x = 0.12
	for x: float in [-0.7, 0.7]:
		prop("old_tyre", c + Vector3(x, 0.0, 0.52), Vector3(0.7, 0.7, 0.7)).rotation.x = 0.0
	for i in 9:
		ball(c + Vector3(-0.75 + i * 0.19, 1.28, 0.2 + 0.1 * (i % 2)), Vector3(0.18, 0.13, 0.14), Kit.flat(Color(0.75, 0.48, 0.20)))
	omni(c + Vector3(0, 2.0, 0.6), Color(1.0, 0.75, 0.4), 3.0, 6.0, true)
	man(0, Vector3(-1.75, 0, -2.2), 1.2, "reach")
	man("lgirl", Vector3(1.8, 0, -2.0), -1.3, "carry")
	look(Vector3(0.4, 1.4, 3.0), Vector3(0, 1.5, -2.6), 42)

func t_fort() -> void:
	_street()
	mood(Color(0.016, 0.020, 0.028), 0.03, Color(0.65, 0.75, 1.0), 0.35)
	prop("covered_car", Vector3(2.9, 0, -3.6), Vector3(2.0, 1.6, 4.4), 1.2)
	man("lgirl", Vector3(-2.6, 0, -1.6), 1.2, "reach")
	man("lsol", Vector3(-0.7, 0, -2.2), 1.3, "aim")
	man(0, Vector3(0.7, 0, -2.0), -1.4, "kneel")
	man("lsol", Vector3(1.5, 0, -2.5), -1.6, "aim")
	spot(Vector3(3.6, 1.2, -1.4), Vector3(-2, 0.8, -2), Color(1.0, 0.9, 0.7), 9.0, 34.0)
	spot(Vector3(-4, 6, -5), Vector3(0, 0, -2), Color(0.6, 0.75, 1.0), 6.0, 40.0)
	rain()
	look(Vector3(0, 1.3, 2.9), Vector3(0, 1.4, -2.4), 46, 0.12)

func rain() -> void:
	var st := Geo.begin()
	for i in 420:
		var p := Vector3(rng.randf_range(-6, 6), rng.randf_range(0, 6), rng.randf_range(-9, 1.5))
		Things.rod(st, p, p + Vector3(0.04, -0.42, 0), 0.0022, 3)
	Geo.done(st, Kit.flat(Color(0.5, 0.6, 0.75, 0.22), 0.2), w, false)

func _crates(p: Vector3, n: int) -> void:
	for i in n:
		prop("wooden_crate_02", p + Vector3((i % 2) * 0.98, (i / 2) * 0.86, rng.randf_range(-0.1, 0.1)), Vector3(0.95, 0.86, 0.95), rng.randf_range(-0.12, 0.12))

func t_haul() -> void:
	_wooden()
	_crates(Vector3(-3.4, 0, -1.6), 5)
	_crates(Vector3(2.4, 0, -1.7), 4)
	spot(Vector3(0, 3.2, -0.8), Vector3(0, 0, -0.9), Color(1.0, 0.78, 0.5), 9.0, 34.0)
	man(0, Vector3(-0.2, 0, -1.0), 1.2, "sitlow", 0.0)
	man("lsol", Vector3(-1.7, 0, -1.3), 1.4, "aim")
	man("lcon", Vector3(0.8, 0, -1.3), -0.9, "carry")
	prop("wooden_crate_02", Vector3(0.45, 0.9, -0.95), Vector3(0.45, 0.4, 0.45), 0.4)
	man("lshirt", Vector3(2.0, 0, -0.6), -1.4, "walk")
	look(Vector3(0.3, 1.4, 3.6), Vector3(0, 1.15, -1.4), 42)

func _bar() -> void:
	_wooden(9.0, 5.0)
	box(Vector3(-2.4, 0.55, -1.7), Vector3(3.4, 1.1, 0.6), tri("wood_planks_dirt", 0.7, Color(0.7, 0.45, 0.3)))
	box(Vector3(-2.4, 1.12, -1.7), Vector3(3.6, 0.06, 0.75), tri("wood_planks_dirt", 0.7, Color(0.9, 0.6, 0.4)))
	for r in 3:
		box(Vector3(-2.4, 1.45 + r * 0.48, -2.35), Vector3(3.2, 0.04, 0.22), wood())
		for i in 15:
			var p := Vector3(-3.9 + i * 0.21, 1.47 + r * 0.48, -2.35)
			var c: Color = [Color(0.05, 0.16, 0.08), Color(0.22, 0.10, 0.03), Color(0.12, 0.13, 0.15)][rng.randi() % 3]
			cyl(p, p + Vector3(0, 0.20, 0), 0.042, Kit.flat(c, 0.05, 0.06))
			cyl(p + Vector3(0, 0.2, 0), p + Vector3(0, 0.30, 0), 0.016, Kit.flat(c, 0.05, 0.06))
	for x: float in [-2.4, 0.6, 2.6]:
		cyl(Vector3(x, 3.3, -1.0), Vector3(x, 2.5, -1.0), 0.01, Kit.flat(Color(0.02, 0.02, 0.02)))
		ball(Vector3(x, 2.42, -1.0), Vector3(0.12, 0.14, 0.12), Kit.flat(Color(1.0, 0.72, 0.38), 4.0))
		omni(Vector3(x, 2.35, -1.0), Color(1.0, 0.62, 0.30), 1.9, 4.5, true)
	table(Vector3(2.9, 0, -1.3), Vector3(0.9, 0.72, 0.9), wood())
	look(Vector3(0.2, 1.45, 4.0), Vector3(0.1, 1.35, -1.6), 43)

func t_bar1() -> void:
	_bar()
	table(Vector3(0.7, 0, -1.0), Vector3(1.0, 0.72, 0.8), wood())
	cyl(Vector3(0.7, 0.72, -1.0), Vector3(0.7, 0.98, -1.0), 0.04, Kit.flat(Color(0.22, 0.10, 0.03), 0.05, 0.06))
	chair(Vector3(-0.05, 0, -1.1), PI * 0.5)
	chair(Vector3(1.45, 0, -1.1), -PI * 0.5)
	chair(Vector3(3.2, 0, -0.45), PI)
	man(2, Vector3(0.0, 0, -1.1), PI * 0.5, "sit")
	man("lgirl", Vector3(1.4, 0, -1.1), -PI * 0.5, "sit")
	man("lold", Vector3(-2.4, 0, -2.1), 0.2)
	man("lshirt", Vector3(3.2, 0, -0.5), PI + 0.2, "sit")

func t_bar2() -> void:
	_bar()
	man("loff", Vector3(0.8, 0, -0.8), 1.4, "reach")
	man("lgirl", Vector3(1.7, 0, -0.9), -1.3, "up")
	man(2, Vector3(-0.5, 0, -1.2), 1.3)
	man("lold", Vector3(-2.4, 0, -2.1), 0.5)
	man("lshirt", Vector3(3.3, 0, -0.7), -1.7, "sit")

func t_bar3() -> void:
	_bar()
	man(2, Vector3(-0.2, 0, -1.0), 1.4, "point")
	man("loff", Vector3(1.0, 0, -0.1), 1.2, "lie", 0.0)
	man("lgirl", Vector3(2.4, 0, -1.4), -1.4)
	ball(Vector3(1.6, 0.012, 0.1), Vector3(0.9, 0.01, 0.6), Kit.flat(Color(0.10, 0.004, 0.004), 0.0, 0.08))

func _desk(c: Color) -> void:
	mood(Color(0.01, 0.01, 0.012), 0.02, c, 0.12)
	var p := PlaneMesh.new()
	p.size = Vector2(6, 6)
	Kit.mesh(w, p, tri("wood_planks_dirt", 1.6, Color(0.42, 0.32, 0.26)), Transform3D())
	spot(Vector3(-0.8, 1.9, 0.2), Vector3(0, 0, 0), Color(1.0, 0.90, 0.76), 1.5, 40.0)

func paper(at: Vector3, s: Vector2, yaw: float, c: Color, m: Material = null) -> Node3D:
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5), at)
	w.add_child(n)
	box(Vector3.ZERO, Vector3(s.x, s.y, 0.004), m if m else Kit.flat(c, 0.0, 0.92), 0.0, n)
	return n

func photo(n: Node3D, p: Vector3, s: Vector2, who: int) -> void:
	var a := AtlasTexture.new()
	a.atlas = ImageTexture.create_from_image(Image.load_from_file("res://assets/img/hd/faces.png"))
	var im := Image.load_from_file("res://assets/img/hd/faces.png").get_region(Rect2i(0, who * 204, 204, 204))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.albedo_color = Color(0.9, 0.85, 0.78)
	m.roughness = 0.35
	var q := QuadMesh.new()
	q.size = s
	Kit.mesh(n, q, m, Transform3D(Basis(), p), false)

## Bàn tay đi găng thò vào khung hình.
func hand(p: Vector3, yaw: float, tint: Color, pitch := 0.0) -> void:
	var m := Kit.flat(Color(tint.r * 0.4, tint.g * 0.4, tint.b * 0.4), 0.0, 0.62)     # găng tay da
	var h := Node3D.new()
	h.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), p)
	w.add_child(h)
	var st := Geo.begin()
	st.set_color(Color(0.3, 0, 0))
	Things.rod(st, Vector3(0, 0.03, 0.10), Vector3(0, 0.07, 0.75), 0.048, 20)
	Geo.done(st, tri("denim_fabric_03", 4.0, tint * 1.2), h)
	ball(Vector3(0, 0.03, 0.02), Vector3(0.095, 0.045, 0.13), m, h)
	var g := Geo.begin()
	for i in 4:
		var x := -0.034 + i * 0.023
		Things.rod(g, Vector3(x, 0.035, -0.03), Vector3(x * 1.25, 0.036, -0.085 - 0.012 * (1.5 - absf(i - 1.5))), 0.0105, 12)
		Things.rod(g, Vector3(x * 1.25, 0.036, -0.085 - 0.012 * (1.5 - absf(i - 1.5))), Vector3(x * 1.3, 0.012, -0.125 - 0.012 * (1.5 - absf(i - 1.5))), 0.0095, 12)
	Things.rod(g, Vector3(0.04, 0.03, 0.03), Vector3(0.075, 0.02, -0.03), 0.012, 12)
	Geo.done(g, m, h)

func top(d := 1.15, fov := 38.0, at := Vector3.ZERO) -> void:
	look(at + Vector3(0, d * 0.88, d * 0.50), at, fov, 0.22)

func t_file() -> void:
	_desk(Color(1.0, 0.85, 0.7))
	var n := paper(Vector3(0, 0.01, 0), Vector2(0.78, 0.54), 0.08, Color(0.72, 0.65, 0.48))
	photo(n, Vector3(-0.26, 0.12, 0.004), Vector2(0.19, 0.22), 2)
	for i in 6:
		box(Vector3(0.12, 0.21 - i * 0.038, 0.003), Vector3(0.44 - 0.07 * (i % 3), 0.007, 0.001), Kit.flat(Color(0.18, 0.15, 0.13)), 0.0, n)
	say("HỦY", Vector3(-0.20, -0.14, 0.006), 0.15, Color(0.62, 0.05, 0.04), n)
	box(Vector3(-0.20, -0.145, 0.008), Vector3(0.24, 0.012, 0.001), Kit.flat(Color(0.62, 0.05, 0.04)), 0.0, n)
	say("GIỮ", Vector3(0.12, -0.14, 0.006), 0.17, Color(0.08, 0.30, 0.16), n)
	hand(Vector3(0.36, 0.02, 0.16), 0.75, Color(0.55, 0.40, 0.32))
	top()

func t_dossier() -> void:
	_desk(Color(0.6, 0.7, 1.0))
	for i in 4:
		var n := paper(Vector3(-0.51 + i * 0.34, 0.01 + i * 0.001, 0.02 * (i % 2)), Vector2(0.30, 0.42), [0.10, -0.05, 0.04, -0.09][i], Color(0.66, 0.55, 0.34))
		box(Vector3(0, -0.005, 0.003), Vector3(0.265, 0.37, 0.003), Kit.flat(Color(0.75, 0.72, 0.64), 0.0, 0.9), 0.0, n)
		photo(n, Vector3(0, 0.085, 0.008), Vector2(0.17, 0.17), [0, 1, 2, 3][i])
		for q in 3:
			box(Vector3(0, -0.035 - q * 0.024, 0.006), Vector3(0.21 - 0.03 * q, 0.006, 0.001), Kit.flat(Color(0.18, 0.15, 0.13)), 0.0, n)
		say("MẪU %d" % (i + 1), Vector3(0, -0.145, 0.008), 0.055, Color(0.62, 0.05, 0.04), n)
	hand(Vector3(0.66, 0.02, 0.20), 0.5, Color(0.10, 0.10, 0.11))
	top(1.12, 44)

func t_box() -> void:
	_desk(Color(0.7, 1.0, 0.8))
	var n := paper(Vector3(0, 0.01, 0), Vector2(0.62, 0.62), -0.08, Color(0.82, 0.80, 0.74))
	box(Vector3(0, 0.05, 0.003), Vector3(0.54, 0.44, 0.002), Kit.flat(Color(0.20, 0.15, 0.09), 0.0, 0.3), 0.0, n)
	var b := Node3D.new()
	n.add_child(b)
	b.position = Vector3(0, 0.04, 0.03)
	b.rotation = Vector3(0.5, 0.5, 0.1)
	box(Vector3.ZERO, Vector3(0.24, 0.09, 0.14), Kit.flat(Color(0.80, 0.82, 0.80), 0.0, 0.3), 0.0, b)
	box(Vector3(0.0, 0.0, 0.071), Vector3(0.035, 0.035, 0.004), Kit.flat(Color(0.1, 0.7, 0.55), 1.0), 0.0, b)
	say("Chìa khóa", Vector3(0, -0.24, 0.006), 0.095, Color(0.10, 0.10, 0.14), n)
	hand(Vector3(0.30, 0.02, 0.10), 0.7, Color(0.62, 0.50, 0.12))
	top(1.12)

func t_shard() -> void:
	_desk(Color(0.6, 0.75, 1.0))
	var m := Kit.metal(Color(0.62, 0.64, 0.66), 0.4)
	var c := CylinderMesh.new()
	c.top_radius = 0.26
	c.bottom_radius = 0.26
	c.height = 0.02
	c.radial_segments = 7
	Kit.mesh(w, c, m, Transform3D(Basis(Vector3.UP, 0.2).scaled(Vector3(1.25, 1, 0.85)), Vector3(0, 0.12, 0)))
	say("08", Vector3(0, 0.133, 0), 0.26, Color(0.06, 0.08, 0.12), null, Vector3(-PI * 0.5, 0.06, 0))
	hand(Vector3(-0.30, 0.10, 0.14), -0.6, Color(0.10, 0.32, 0.34))
	hand(Vector3(0.30, 0.10, 0.14), 0.6, Color(0.10, 0.32, 0.34))
	top(1.05)

func t_ring() -> void:
	_desk(Color(0.7, 1.0, 0.8))
	ground("mud_forest", 1.4, Color(0.6, 0.65, 0.5), 0.004)
	var st := Geo.begin()
	st.set_color(Color(0.4, 0, 0))
	for i in 60:
		var a := TAU * i / 60.0
		var b := TAU * (i + 1) / 60.0
		Things.rod(st, Vector3(cos(a) * 0.27, 0.05, sin(a) * 0.21), Vector3(cos(b) * 0.27, 0.05, sin(b) * 0.21), 0.028, 10)
	Geo.done(st, Kit.metal(Color(0.62, 0.64, 0.66), 0.35), w)
	var n := paper(Vector3(0, 0.085, 0.215), Vector2(0.30, 0.075), 0.0, Color(0.7, 0.7, 0.7), Kit.metal(Color(0.7, 0.7, 0.68), 0.1))
	say("LEON - MÙA 6", Vector3(0, 0, 0.006), 0.052, Color(0.05, 0.06, 0.06), n)
	for i in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.42, 0.95)
		ball(Vector3(cos(a) * r, 0.02, sin(a) * r * 0.8 - 0.05), Vector3(rng.randf_range(0.05, 0.13), 0.05, rng.randf_range(0.05, 0.11)), tri("mossy_rock", 3.0, [Color(0.9, 0.6, 0.5), Color(0.6, 0.75, 0.5)][i % 2]))
	hand(Vector3(0.36, 0.05, 0.24), 0.7, Color(0.55, 0.40, 0.32))
	top(1.05)

func t_tape() -> void:
	mood(Color(0.008, 0.014, 0.01), 0.03, Color(0.6, 1.0, 0.75), 0.12)
	var b := Vector3(0, 0, 0)
	ground("metal_plate", 1.0, Color(0.4, 0.5, 0.45), -0.30)
	box(Vector3(0, 0.6, -0.9), Vector3(6, 3, 0.1), tri("concrete_moss", 0.8, Color(0.5, 0.6, 0.5)))
	box(b, Vector3(0.95, 0.6, 0.28), Kit.metal(Color(0.24, 0.30, 0.27), 0.45))
	for x: float in [-0.22, 0.22]:
		cyl(b + Vector3(x, 0.10, 0.14), b + Vector3(x, 0.10, 0.17), 0.155, Kit.flat(Color(0.10, 0.06, 0.03), 0.0, 0.3))
		cyl(b + Vector3(x, 0.10, 0.17), b + Vector3(x, 0.10, 0.18), 0.06, Kit.metal(Color(0.6, 0.6, 0.58), 0.1))
		for i in 3:
			box(b + Vector3(x, 0.10, 0.182), Vector3(0.10, 0.012, 0.006), Kit.flat(Color(0.05, 0.05, 0.05))).rotation.z = i * PI / 3.0
	for i in 5:
		box(b + Vector3(-0.32 + i * 0.16, -0.17, 0.16), Vector3(0.12, 0.07, 0.06), Kit.flat(Color(0.55, 0.08, 0.05) if i == 2 else Color(0.45, 0.46, 0.40), 0.0, 0.5))
	say("07-43", b + Vector3(-0.33, -0.255, 0.145), 0.06, Color(0.75, 0.75, 0.55))
	ball(b + Vector3(0.40, 0.25, 0.145), Vector3(0.03, 0.03, 0.02), Kit.flat(Color(1.0, 0.15, 0.08), 5.0))
	spot(Vector3(-0.8, 1.3, 1.1), Vector3.ZERO, Color(0.85, 1.0, 0.85), 5.0, 34.0)
	look(Vector3(0.12, 0.12, 1.75), Vector3(0, 0.02, 0), 38, 0.22)

func t_filter() -> void:
	mood(Color(0.008, 0.014, 0.01), 0.03, Color(0.6, 1.0, 0.75), 0.12)
	box(Vector3(0, 0.6, -0.5), Vector3(8, 4, 0.1), tri("concrete_moss", 0.6, Color(0.5, 0.6, 0.5)))
	ground("metal_plate", 0.6, Color(0.4, 0.5, 0.45), -0.75)
	box(Vector3(0, 0.05, -0.35), Vector3(2.5, 1.25, 0.1), Kit.flat(Color(0.004, 0.006, 0.005)))
	for y: float in [-0.6, 0.72]:
		box(Vector3(0, y, -0.05), Vector3(2.6, 0.13, 0.6), Kit.metal(Color(0.24, 0.32, 0.28), 0.5))
	for i in 4:
		var x := -0.9 + i * 0.6
		var st := Geo.begin()
		st.set_color(Color(0.35, 0, 0))
		Things.up(st, Vector3(x, 0.05, 0), 0.22, 0.22, 1.1, 30)
		for q in 9:
			Things.up(st, Vector3(x, -0.40 + q * 0.11, 0), 0.24, 0.24, 0.045, 30)
		Geo.done(st, Kit.metal(Color(0.34, 0.42, 0.38), 0.3), w)
	spot(Vector3(-1.4, 1.8, 2.0), Vector3(0, 0, 0), Color(0.80, 1.0, 0.85), 7.0, 34.0)
	look(Vector3(0.25, 0.35, 3.1), Vector3(0, 0.05, 0), 38, 0.22)

func _monitor(c: Color) -> void:
	mood(c * 0.012, 0.03, c, 0.10)
	box(Vector3(0, 0.4, -0.4), Vector3(8, 5, 0.1), tri("concrete_layers_02", 0.5, Color(0.45, 0.48, 0.5)))
	var m := Kit.metal(Color(0.24, 0.30, 0.30), 0.5)
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * 1.13, 0.1, 0), Vector3(0.16, 1.5, 0.3), m)
		box(Vector3(0, 0.1 + x * 0.70, 0), Vector3(2.4, 0.16, 0.3), m)
	spot(Vector3(-1.4, 1.9, 1.8), Vector3(0, 0, 0), Color(0.9, 0.95, 1.0), 2.6, 36.0)
	look(Vector3(0.1, 0.25, 2.75), Vector3(0, 0.1, 0), 40, 0.20)

func t_pulse() -> void:
	_monitor(Color(0.35, 0.8, 1.0))
	box(Vector3(0, 0.1, -0.05), Vector3(2.12, 1.26, 0.05), Kit.flat(Color(0.008, 0.035, 0.05), 0.5, 0.1))
	for r in 4:
		var c: Color = [Color(1.0, 0.75, 0.3), Color(0.3, 0.8, 1.0), Color(1.0, 0.35, 0.35), Color(1.0, 0.9, 0.4)][r]
		var st := Geo.begin()
		var p := Vector3(-1.02, 0.52 - r * 0.28, 0.0)
		for i in 120:
			var x := -1.02 + (i + 1) * 0.017
			var u := fposmod(x * 1.7 + r * 0.31, 0.62)
			var y := 0.09 * exp(-pow((u - 0.30) / 0.018, 2.0)) - 0.04 * exp(-pow((u - 0.34) / 0.016, 2.0)) + 0.016 * exp(-pow((u - 0.47) / 0.04, 2.0))
			var q := Vector3(x, 0.52 - r * 0.28 + y, 0.0)
			Things.rod(st, p, q, 0.0045, 5)
			p = q
		Geo.done(st, Kit.flat(c, 2.4), w, false)
	_tag()

func _tag() -> void:
	box(Vector3(0, -0.72, 0.17), Vector3(0.72, 0.17, 0.01), Kit.flat(Color(0.78, 0.74, 0.62), 0.0, 0.9)).rotation.z = 0.03
	say("NHÓM 04", Vector3(0, -0.72, 0.18), 0.13, Color(0.10, 0.10, 0.12), null, Vector3(0, 0, 0.03))

func t_pulsev() -> void:
	_monitor(Color(1.0, 0.35, 0.3))
	w.get_child(w.get_child_count() - 1)
	screen(Vector3(0, 0.1, 0.0), Vector2(2.1, 1.24), 2)
	_tag()

func t_eter() -> void:
	_monitor(Color(0.35, 1.0, 0.6))
	box(Vector3(0, 0.1, -0.05), Vector3(2.12, 1.26, 0.05), Kit.flat(Color(0.006, 0.05, 0.022), 0.6, 0.08))
	var st := Geo.begin()
	var p := Vector3(0.35, 0.72, 0.0)
	for i in 14:
		var q := p + Vector3(rng.randf_range(0.0, 0.08), -0.05, 0)
		Things.rod(st, p, q, 0.004, 4)
		if i % 3 == 0:
			Things.rod(st, q, q + Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.15, 0.15), 0), 0.003, 4)
		p = q
	Geo.done(st, Kit.flat(Color(0.5, 0.9, 0.7), 0.2), w, false)

func t_carve() -> void:
	mood(Color(0.01, 0.012, 0.015), 0.02, Color(0.7, 0.8, 1.0), 0.45)
	box(Vector3(0, 1.5, -1), Vector3(12, 8, 0.2), tri("damaged_concrete_floor", 0.45, Color(0.42, 0.44, 0.47)))
	spot(Vector3(-2.4, 3.6, 2.0), Vector3(0, 1.6, -1), Color(0.8, 0.88, 1.0), 4.0, 40.0)
	look(Vector3(0, 1.6, 3.2), Vector3(0, 1.6, -1), 42, 0.0)

func t_control() -> void:
	mood(Color(0.008, 0.014, 0.02), 0.03, Color(0.45, 0.75, 1.0), 0.10)
	room("factory_wall", 0.4, Color(0.4, 0.45, 0.5), "dirty_tiles", Color(0.4, 0.42, 0.45), 9.0, 5.0, 3.6)
	for i in 10:
		var p := Vector3(-2.2 + (i % 5) * 1.1, 2.75 - (i / 5) * 0.75, -2.35)
		box(p, Vector3(1.02, 0.68, 0.16), Kit.metal(Color(0.12, 0.13, 0.14), 0.3))
		box(p + Vector3(0, 0, 0.082), Vector3(0.92, 0.58, 0.01), Kit.flat(Color(0.05, 0.22, 0.30) if i != 7 else Color(0.10, 0.55, 0.65), 0.7, 0.1))
	omni(Vector3(0, 2.2, -1.2), Color(0.35, 0.8, 1.0), 2.4, 6.0)
	box(Vector3(0, 0.45, -1.6), Vector3(5.4, 0.9, 0.7), Kit.metal(Color(0.22, 0.30, 0.34), 0.4))
	for i in 44:
		box(Vector3(-2.5 + (i % 22) * 0.235, 0.92, -1.75 + (i / 22) * 0.18), Vector3(0.07, 0.03, 0.05), Kit.flat([Color(1.0, 0.3, 0.2), Color(0.3, 1.0, 0.6), Color(1.0, 0.8, 0.3), Color(0.3, 0.7, 1.0)][rng.randi() % 4], 1.6 if rng.randf() < 0.6 else 0.05))
	box(Vector3(0, 0.95, -0.6), Vector3(0.62, 1.0, 0.14), tri("fabric_leather_02", 2.0, Color(0.7, 0.06, 0.06)))
	box(Vector3(0, 0.48, -0.85), Vector3(0.6, 0.12, 0.6), tri("fabric_leather_02", 2.0, Color(0.7, 0.06, 0.06)))
	cyl(Vector3(0, 0, -0.85), Vector3(0, 0.45, -0.85), 0.05, Kit.metal(Color(0.3, 0.3, 0.32), 0.2))
	spot(Vector3(0.2, 3.4, 0.4), Vector3(0, 0.5, -0.7), Color(0.9, 0.95, 1.0), 4.0, 26.0)
	man(0, Vector3(-2.4, 0, -0.1), PI + 0.9)
	man(1, Vector3(-1.5, 0, 0.3), PI + 0.6)
	man(2, Vector3(1.6, 0, 0.3), PI - 0.6)
	man(3, Vector3(2.5, 0, -0.1), PI - 0.9)
	for i in 14:
		paper(Vector3(rng.randf_range(-3, 3), 0.01 + i * 0.001, rng.randf_range(-0.8, 1.5)), Vector2(0.21, 0.29), rng.randf() * TAU, Color(0.7, 0.68, 0.6))
	look(Vector3(0.2, 1.6, 4.2), Vector3(0, 1.6, -1.9), 45, 0.12)

func t_cable() -> void:
	mood(Color(0.008, 0.014, 0.02), 0.03, Color(0.5, 0.8, 1.0), 0.10)
	room("factory_wall", 0.4, Color(0.45, 0.5, 0.55), "concrete_floor_damaged_01", Color(0.45, 0.45, 0.5), 9.0, 5.0, 4.0)
	prop("utility_box_01", Vector3(-1.9, 0, -1.7), Vector3(2.6, 2.8, 1.4))
	prop("power_box_01", Vector3(-0.1, 0, -2.0), Vector3(1.2, 2.2, 0.8))
	for i in 7:
		var st := Geo.begin()
		st.set_color(Color(0.3, 0, 0))
		var p := Vector3(-0.9, 1.4 - i * 0.12, -1.3)
		for q in 24:
			var u := (q + 1) / 24.0
			var b := Vector3(-0.9 + u * (2.4 + i * 0.12), maxf(0.03, lerpf(1.4 - i * 0.12, 0.04, minf(1.0, u * 2.2)) - sin(minf(1.0, u * 2.2) * PI) * 0.25), -1.3 + u * 0.8 + sin(u * 9.0 + i) * 0.08)
			Things.rod(st, p, b, 0.026, 8)
			p = b
		Geo.done(st, Kit.flat([Color(0.03, 0.03, 0.035), Color(0.35, 0.05, 0.03), Color(0.4, 0.3, 0.04)][i % 3], 0.0, 0.5), w)
	man(1, Vector3(1.7, 0, -0.5), -1.3, "kneel")
	man(3, Vector3(2.7, 0, -0.9), -1.1)
	ball(Vector3(1.25, 0.12, -0.55), Vector3.ONE * 0.05, Kit.flat(Color(0.5, 0.85, 1.0), 6.0))
	omni(Vector3(1.2, 0.35, -0.4), Color(0.4, 0.75, 1.0), 3.0, 3.5)
	lamp(Vector3(-1.4, 3.8, -0.8), Color(0.75, 0.9, 1.0), 6.0, Vector3(-1.2, 0, -1.2), 46.0)
	look(Vector3(0.5, 1.4, 3.6), Vector3(0.1, 1.2, -1.4), 44)

func t_fire() -> void:
	mood(Color(0.09, 0.015, 0.005), 0.012, Color(1.0, 0.4, 0.2), 0.10)
	sky(Color(0.05, 0.005, 0.005), Color(0.75, 0.10, 0.03), 0.42)
	ground("mud_cracked_dry_riverbed_002", 0.3, Color(0.4, 0.3, 0.28))
	skyline(-50, 12, 0.0, Color(0.06, 0.03, 0.03), Color.BLACK, true, 26)
	var m := Kit.flat(Color(0.02, 0.014, 0.012), 0.0, 0.95)
	for x: float in [-2.0, -0.7, 0.7, 2.0]:
		for z: float in [-7.0, -4.5]:
			box(Vector3(x + 1.2, 1.4, z), Vector3(0.18, 2.8, 0.18), m)
	box(Vector3(1.2, 2.8, -5.8), Vector3(4.6, 0.2, 3.0), m).rotation.z = 0.07
	box(Vector3(1.2, 1.2, -7.0), Vector3(4.2, 2.4, 0.1), m)
	fire(Vector3(1.2, 0, -4.6), 4.0, 3.2, 12)
	fire(Vector3(1.2, 2.6, -5.8), 4.0, 3.2, 10)
	man(1, Vector3(-1.5, 0, -0.6), PI - 0.5)
	puffs(9, AABB(Vector3(-2, 5, -9), Vector3(7, 5, 2)), 5.0, Color(0.05, 0.02, 0.02, 0.45))
	look(Vector3(-0.7, 1.4, 3.4), Vector3(0.2, 2.0, -4), 48, 0.05)

func _hut() -> void:
	_wooden(7.5, 4.6)
	box(Vector3(2.4, 1.9, -2.3), Vector3(1.0, 1.0, 0.06), Kit.flat(Color(0.06, 0.10, 0.18), 0.6))
	for d: Vector3 in [Vector3(1.0, 0.05, 0.1), Vector3(0.05, 1.0, 0.1)]:
		box(Vector3(2.4, 1.9, -2.27), d, wood())
	box(Vector3(-2.6, 1.05, -2.28), Vector3(1.0, 2.1, 0.08), tri("wood_planks_dirt", 0.8, Color(0.42, 0.3, 0.22)))
	look(Vector3(0.2, 1.35, 3.4), Vector3(0, 1.1, -1.4), 42)

func chair(p: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	w.add_child(n)
	box(Vector3(0, 0.45, 0), Vector3(0.42, 0.05, 0.42), wood(), 0.0, n)
	box(Vector3(0, 0.80, -0.19), Vector3(0.42, 0.55, 0.04), wood(), 0.0, n)
	for x: float in [-0.18, 0.18]:
		for z: float in [-0.18, 0.18]:
			box(Vector3(x, 0.22, z), Vector3(0.045, 0.45, 0.045), wood(), 0.0, n)

func t_mend() -> void:
	_hut()
	table(Vector3(0, 0, -0.9), Vector3(1.5, 0.74, 0.8), wood())
	for x: float in [-0.12, 0.10]:
		var st := Geo.begin()
		st.set_color(Color(0.3, 0, 0))
		Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.78, -0.7)), 0.07, 0.07, 0.05, 20)
		Geo.done(st, Kit.metal(Color(0.4, 0.35, 0.2), 0.2), w)
	cyl(Vector3(0.35, 0.74, -0.95), Vector3(0.35, 0.92, -0.95), 0.025, Kit.flat(Color(0.8, 0.75, 0.6)))
	ball(Vector3(0.35, 0.96, -0.95), Vector3(0.03, 0.07, 0.03), Kit.flat(Color(1.0, 0.7, 0.3), 6.0))
	omni(Vector3(0.35, 1.15, -0.8), Color(1.0, 0.62, 0.3), 2.4, 4.5, true)
	chair(Vector3(-1.1, 0, -0.9), PI * 0.5)
	chair(Vector3(1.1, 0, -0.9), -PI * 0.5)
	man("lgirl", Vector3(-1.05, 0, -0.9), PI * 0.5, "sit")
	man(1, Vector3(1.05, 0, -0.9), -PI * 0.5, "sit")

func t_hide() -> void:
	_hut()
	omni(Vector3(0, 2.4, -0.6), Color(1.0, 0.62, 0.35), 2.0, 5.5, true)
	man("lsol", Vector3(-2.3, 0, -1.0), 1.2, "aim")
	man("lsol", Vector3(-1.4, 0, -1.4), 1.3, "aim")
	chair(Vector3(0.1, 0, -1.3), -0.4)
	man("lgirl", Vector3(1.0, 0, -1.2), -1.4, "up")
	box(Vector3(2.5, 0.5, -1.2), Vector3(0.9, 1.0, 0.7), wood())
	man(1, Vector3(2.4, 0, -0.45), -1.7, "sitlow", 0.0)

func t_kenza() -> void:
	_hut()
	table(Vector3(-0.7, 0, -1.1), Vector3(1.5, 0.74, 0.8), wood())
	cyl(Vector3(-0.6, 0.74, -1.1), Vector3(-0.6, 0.84, -1.1), 0.025, Kit.flat(Color(0.8, 0.75, 0.6)))
	ball(Vector3(-0.6, 0.88, -1.1), Vector3(0.03, 0.07, 0.03), Kit.flat(Color(1.0, 0.7, 0.3), 6.0))
	omni(Vector3(-0.6, 1.05, -0.95), Color(1.0, 0.62, 0.3), 1.8, 4.5, true)
	chair(Vector3(0.7, 0, -1.2), -1.2)
	man(1, Vector3(2.1, 0, -1.2), -0.6, "sitlow", 0.0)

func _depot(gap: float) -> void:
	mood(Color(0.012, 0.010, 0.010), 0.03, Color(0.8, 0.8, 1.0), 0.30)
	room("old_planks_02", 0.4, Color(0.42, 0.36, 0.32), "concrete_floor_damaged_01", Color(0.4, 0.38, 0.36), 9.0, 6.0, 5.0)
	box(Vector3(0, 2.2, -2.95), Vector3(3.6, 4.4, 0.04), Kit.flat(Color(0.55, 0.70, 1.0), 2.4))
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * (0.95 + gap * 0.5), 2.2, -2.8), Vector3(1.9, 4.4, 0.14), tri("wood_planks_dirt", 0.5, Color(0.42, 0.32, 0.25)))
		for y: float in [0.6, 2.2, 3.8]:
			box(Vector3(x * (0.95 + gap * 0.5), y, -2.7), Vector3(1.9, 0.16, 0.06), wood())
	spot(Vector3(0, 2.4, -3.6), Vector3(0, 0, 1.5), Color(0.6, 0.75, 1.0), 20.0, 40.0, 12.0)
	var l := spot(Vector3(0, 2.0, -2.4), Vector3(0, 0, 1.2), Color(0.6, 0.75, 1.0), 10.0, 16.0, 8.0)
	l.shadow_enabled = true
	look(Vector3(0.2, 1.4, 5.0), Vector3(0, 2.0, -2.4), 46, 0.06)

func t_kho() -> void:
	_depot(0.28)
	man(3, Vector3(0, 0, -1.6), PI + 0.1)
	for i in 6:
		man(CIV[i], Vector3([-3.4, -2.6, -1.9, 1.9, 2.7, 3.5][i], 0, -0.9 + 0.3 * (i % 2)), 0.6 if i < 3 else -0.6, "sitlow", 0.0)

func t_kho2() -> void:
	_depot(0.10)
	box(Vector3(0, 1.9, -2.58), Vector3(1.5, 0.12, 0.10), Kit.metal(Color(0.4, 0.4, 0.42), 0.4))
	box(Vector3(0, 1.75, -2.5), Vector3(0.24, 0.30, 0.10), Kit.metal(Color(0.65, 0.48, 0.12), 0.3))
	man(3, Vector3(0, 0, -1.4), PI, "reach")
	_crates(Vector3(-3.3, 0, -1.8), 3)
	_crates(Vector3(2.4, 0, -1.8), 3)
	omni(Vector3(0.6, 2.2, 0.8), Color(0.7, 0.8, 1.0), 1.0, 5.0)

func _night() -> void:
	mood(Color(0.012, 0.018, 0.04), 0.010, Color(0.45, 0.6, 1.0), 0.16)
	sky(Color(0.004, 0.006, 0.02), Color(0.03, 0.05, 0.13), 0.5)
	skyline(-45, 16, 0.22, Color(0.03, 0.04, 0.07), Color(1.0, 0.8, 0.45), false, 30)
	sun(Vector3(-0.7, 0.7, 0), Color(0.55, 0.7, 1.0), 0.7)

func t_renna() -> void:
	_night()
	ball(Vector3(26, 38, -110), Vector3(8, 8, 1), Kit.flat(Color(0.95, 0.93, 0.82), 1.4))
	box(Vector3(-3.5, 1.5, -2.5), Vector3(8.0, 3.0, 4.0), tri("worn_brick_wall", 0.4, Color(0.5, 0.52, 0.6)))
	box(Vector3(-3.5, 3.05, -2.5), Vector3(8.2, 0.14, 4.2), tri("concrete_layers_02", 0.4, Color(0.5, 0.52, 0.6)))
	ground("concrete_floor_damaged_01", 0.3, Color(0.3, 0.32, 0.4))
	man(3, Vector3(0.45, 3.12, -1.3), 1.0, "sit", 0.0)
	for i in 5:
		man(["lsol", "lsol", "loff", "lcon", "lsol"][i], Vector3(2.4 + i * 0.95, 0, -4.4 - 0.5 * (i % 2)), -0.5, "walk")
	prop("covered_car", Vector3(4.2, 0, -7.2), Vector3(2.2, 1.7, 4.6), 0.4)
	spot(Vector3(5, 5.5, -3.2), Vector3(4, 0, -5), Color(1.0, 0.85, 0.55), 10.0, 40.0)
	omni(Vector3(0.9, 4.2, 0.2), Color(0.6, 0.75, 1.0), 1.0, 4.0)
	look(Vector3(1.8, 3.6, 4.6), Vector3(1.6, 2.9, -3), 46, 0.10)

func t_chase() -> void:
	_night()
	box(Vector3(-5.0, 1.5, -3), Vector3(6.0, 3.0, 4), tri("concrete_layers_02", 0.4, Color(0.5, 0.55, 0.65)))
	box(Vector3(5.4, 1.5, -3), Vector3(6.0, 3.0, 4), tri("concrete_layers_02", 0.4, Color(0.5, 0.55, 0.65)))
	for i in 3:
		man("lsol", Vector3(-5.2 + i * 1.0, 3.0, -2.6), 1.5, "aim" if i == 2 else "run")
	man(3, Vector3(0.6, 3.5, -2.6), 1.5, "run")
	spot(Vector3(-2.7, 4.6, -2.0), Vector3(1.4, 4.2, -2.6), Color(0.75, 0.85, 1.0), 16.0, 20.0, 12.0)
	beam(Vector3(-2.7, 4.5, -2.4), Vector3(4.5, 4.6, -2.6), 1.7, Color(0.6, 0.75, 1.0, 0.05))
	for i in 9:
		dead(i, Vector3(-1.4 + i * 0.36, 0.2, -3.2 + 0.7 * (i % 3)), rng.randf() * TAU, "scream" if i % 2 else "walk")
	omni(Vector3(0.3, 1.8, -1.4), Color(0.4, 0.6, 1.0), 1.2, 4.0)
	look(Vector3(0.2, 2.9, 5.6), Vector3(0, 3.0, -2.6), 46, 0.14)

func t_truck() -> void:
	mood(Color(0.010, 0.014, 0.024), 0.016, Color(0.5, 0.65, 1.0), 0.55)
	sky(Color(0.004, 0.006, 0.02), Color(0.02, 0.035, 0.08), 0.5)
	ball(Vector3(-34, 40, -110), Vector3(9, 9, 1), Kit.flat(Color(0.95, 0.93, 0.82), 1.4))
	ground("concrete_floor_damaged_01", 0.3, Color(0.3, 0.32, 0.36))
	trees(26, -22, -9, 26, 13.0)
	var m := Kit.metal(Color(0.24, 0.28, 0.20), 0.55)
	box(Vector3(-0.8, 1.05, -3), Vector3(6.4, 0.18, 2.3), m)
	box(Vector3(-0.8, 2.35, -4.1), Vector3(6.4, 2.5, 0.08), tri("worn_corrugated_iron", 0.5, Color(0.5, 0.52, 0.4)))
	box(Vector3(-0.8, 3.6, -3), Vector3(6.4, 0.08, 2.3), m)
	box(Vector3(-4.0, 2.35, -3), Vector3(0.08, 2.5, 2.3), m)
	for x: float in [-3.95, -1.85, 0.25, 2.35]:
		box(Vector3(x, 2.35, -1.88), Vector3(0.09, 2.5, 0.09), m)
	box(Vector3(-0.8, 1.45, -1.88), Vector3(6.4, 0.10, 0.08), m)
	box(Vector3(3.5, 1.75, -3), Vector3(1.7, 1.9, 2.2), Kit.metal(Color(0.10, 0.26, 0.28), 0.5))
	box(Vector3(3.6, 2.2, -1.88), Vector3(0.9, 0.7, 0.04), Kit.flat(Color(0.10, 0.18, 0.22), 0.1, 0.05))
	for x: float in [-2.9, 0.6, 3.6]:
		cyl(Vector3(x, 0.5, -2.1), Vector3(x, 0.5, -1.75), 0.5, Kit.flat(Color(0.02, 0.02, 0.022), 0.0, 0.85))
		cyl(Vector3(x, 0.5, -1.76), Vector3(x, 0.5, -1.72), 0.24, Kit.metal(Color(0.3, 0.3, 0.3), 0.6))
	for i in 4:
		man([0, 2, 3, 1][i], Vector3(-3.2 + i * 1.55, 1.14, -3.4), 0.3 - i * 0.18, "sit")
	omni(Vector3(-0.8, 3.2, -2.6), Color(1.0, 0.75, 0.45), 2.4, 5.0, true)
	spot(Vector3(4.5, 1.1, -2.6), Vector3(11, 0.3, -2), Color(1.0, 0.92, 0.7), 14.0, 26.0)
	ball(Vector3(4.38, 1.1, -2.2), Vector3(0.1, 0.26, 0.26), Kit.flat(Color(1.0, 0.92, 0.7), 5.0))
	look(Vector3(-0.4, 1.8, 4.6), Vector3(0, 1.9, -3), 46, 0.10)

func t_mask() -> void:
	mood(Color(0.01, 0.012, 0.018), 0.03, Color(0.6, 0.7, 1.0), 0.10)
	for i in 5:
		var p := Vector3(-2.6 + i * 1.3, 2.35, -2.6)
		box(p, Vector3(1.1, 0.72, 0.1), Kit.metal(Color(0.12, 0.13, 0.14), 0.3))
		box(p + Vector3(0, 0, 0.055), Vector3(0.98, 0.60, 0.01), Kit.flat(Color(0.05, 0.20, 0.28), 0.6, 0.1))
	var h := man("lold", Vector3(0, 0, 0), -0.1, "finger")
	for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		pass
	var mv := MisterV.body(0)
	w.add_child(mv)
	var mask: MeshInstance3D = mv.find_children("*", "BoneAttachment3D", true, false)[0].get_child(0)
	var t := mask.mesh
	var mt := mask.material_override if mask.material_override else mask.get_active_material(0)
	mv.visible = false
	Kit.mesh(w, t, mt, Transform3D(Basis(Vector3.UP, 0.15) * Basis(Vector3.BACK, -0.12), Vector3(-0.42, 1.52, 0.32)))
	spot(Vector3(0.9, 2.5, 1.7), Vector3(0, 1.6, 0), Color(1.0, 0.86, 0.7), 2.0, 30.0)
	omni(Vector3(-1.2, 1.8, -0.8), Color(0.3, 0.7, 1.0), 2.0, 3.5)
	look(Vector3(-0.15, 1.62, 1.85), Vector3(-0.15, 1.58, 0), 36, 0.22)

func t_warden() -> void:
	mood(Color(0.05, 0.012, 0.004), 0.03, Color(1.0, 0.5, 0.3), 0.09)
	room("worn_corrugated_iron", 0.4, Color(0.45, 0.42, 0.40), "concrete_floor_damaged_01", Color(0.4, 0.36, 0.34), 14.0, 8.0, 7.0)
	box(Vector3(0, 2.6, -3.9), Vector3(4.4, 5.2, 0.05), Kit.flat(Color(0.85, 0.20, 0.03), 0.9))
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * 2.6, 2.7, -3.6), Vector3(0.9, 5.6, 0.8), Kit.metal(Color(0.35, 0.15, 0.10), 0.6))
	box(Vector3(0, 5.6, -3.6), Vector3(6.1, 0.9, 0.8), Kit.metal(Color(0.35, 0.15, 0.10), 0.6))
	warden(Vector3(0, 0, -2.0), 0.0)
	fire(Vector3(-2.4, 0, -1.8), 1.0, 1.7, 4)
	fire(Vector3(2.4, 0, -1.8), 1.0, 1.7, 4)
	omni(Vector3(0, 3.4, -3.0), Color(1.0, 0.45, 0.12), 7.0, 9.0)
	look(Vector3(0, 0.9, 4.6), Vector3(0, 2.3, -2.6), 48, 0.06)

# ---------- Đầm lầy ----------
func _bog(c := Color(0.45, 0.85, 0.25), dens := 0.02) -> void:
	mood(c * 0.10, dens, c, 0.12)
	sky(Color(0.01, 0.02, 0.008), c * 0.55, 0.42)
	water(Color(0.022, 0.034, 0.014))
	skyline(-70, 13, 0.05, Color(0.03, 0.04, 0.025), Color(0.8, 1.0, 0.4), true, 24)
	trees(20, -30, -9, 24, 9.0, 3.0)
	sun(Vector3(-0.35, 2.6, 0), c * 0.9 + Color(0.3, 0.3, 0.2), 0.9)
	puffs(10, AABB(Vector3(-22, 0, -30), Vector3(44, 2, 18)), 13.0, Color(c, 0.07))

func pipe(p: Vector3, r: float, l: float, side: float) -> void:
	var m := Kit.metal(Color(0.22, 0.28, 0.14), 0.75)
	cyl(p, p + Vector3(side * l, 0, 0), r, m)
	for i in 4:
		cyl(p + Vector3(side * (0.1 + i * l / 4.0), 0, 0), p + Vector3(side * (0.35 + i * l / 4.0), 0, 0), r * 1.10, m)
	cyl(p - Vector3(side * 0.012, 0, 0), p - Vector3(side * 0.02, 0, 0), r * 0.86, Kit.flat(Color(0.002, 0.003, 0.002)))
	box(p + Vector3(-side * 0.35, -p.y * 0.5 - r * 0.3, 0), Vector3(0.10, p.y, r * 1.1), Kit.flat(Color(0.20, 0.30, 0.12, 0.75), 0.05, 0.1))

func pier(z0: float, z1: float) -> void:
	var m := tri("old_planks_02", 0.8, Color(0.5, 0.48, 0.38))
	for i in int((z1 - z0) / 0.24):
		box(Vector3(rng.randf_range(-0.03, 0.03), 0.18, z0 + i * 0.24), Vector3(4.4, 0.05, 0.22), m)
	for z in range(int(z0), int(z1), 2):
		for x: float in [-2.1, 2.1]:
			cyl(Vector3(x, -0.4, z), Vector3(x, 0.55, z), 0.08, m)

func _backs(y := 0.2, z := -0.4) -> void:
	man(0, Vector3(-1.5, y, z), PI + 0.15)
	man(2, Vector3(-0.5, y, z - 0.2), PI + 0.05)
	man(3, Vector3(0.5, y, z - 0.2), PI - 0.05)
	man(1, Vector3(1.5, y, z), PI - 0.15)

func t_swamp() -> void:
	_bog()
	pier(-1.6, 6.0)
	pipe(Vector3(4.6, 2.6, -9), 1.5, 14, 1.0)
	pipe(Vector3(-5.2, 2.0, -12), 1.1, 14, -1.0)
	_backs()
	omni(Vector3(0, 2.6, 1.4), Color(0.8, 1.0, 0.6), 1.2, 5.0)
	look(Vector3(0, 1.8, 4.6), Vector3(0, 2.0, -6), 48, 0.08)

func t_hand() -> void:
	_bog()
	pipe(Vector3(3.4, 2.1, -6), 1.2, 10, 1.0)
	man("lcon", Vector3(-0.8, -1.76, -1.2), 0.3, "grab")
	for i in 12:
		box(Vector3(rng.randf_range(-3, 2.2), 0.02, rng.randf_range(-3.4, 0.5)), Vector3(0.6, 0.04, 0.14), tri("old_planks_02", 1.0, Color(0.6, 0.5, 0.35)), rng.randf() * TAU)
	spot(Vector3(-2.2, 2.6, 1.6), Vector3(-0.8, 0.3, -1.2), Color(0.9, 1.0, 0.7), 7.0, 24.0)
	look(Vector3(-0.2, 0.75, 1.9), Vector3(-0.4, 0.62, -1.6), 44, 0.12)

func t_deep() -> void:
	_bog(Color(0.25, 0.85, 0.40), 0.035)
	pier(-1.6, 6.0)
	_backs()
	omni(Vector3(0, 2.6, 1.4), Color(0.7, 1.0, 0.7), 1.0, 5.0)
	omni(Vector3(0, 0.5, -11), Color(0.3, 1.0, 0.4), 5.0, 10.0)
	look(Vector3(0, 1.8, 4.4), Vector3(0, 1.6, -7), 48, 0.10)

func t_mireborn() -> void:
	_bog(Color(0.25, 0.85, 0.40), 0.022)
	pier(-1.6, 6.0)
	_backs()
	var g := Giant.new()
	w.add_child(g)
	g.up = 1.0
	g.dry = false
	g.eye_to = Vector2(0, 0)
	g.place(Vector2(0, -8.5 * 16), 0.0)
	g.mouth = 1.0
	for i in 80:
		g.tick(0.05)
	spot(Vector3(-6, 7, 0), Vector3(0, 3, -8.5), Color(0.7, 1.0, 0.75), 16.0, 34.0, 22.0)
	omni(Vector3(3, 3, -11), Color(0.3, 1.0, 0.4), 8.0, 10.0)
	look(Vector3(0, 2.7, 5.4), Vector3(0, 3.1, -7), 44, 0.10)

func _wet_room() -> void:
	mood(Color(0.008, 0.016, 0.010), 0.03, Color(0.6, 1.0, 0.7), 0.26)
	room("concrete_moss", 0.4, Color(0.55, 0.65, 0.55), "concrete_floor_damaged_01", Color(0.42, 0.46, 0.40), 9.0, 5.0, 3.6)
	cyl(Vector3(-4.6, 3.3, -2.2), Vector3(4.6, 3.3, -2.2), 0.09, Kit.metal(Color(0.25, 0.28, 0.18), 0.8))

func t_rest2() -> void:
	_wet_room()
	box(Vector3(0, 2.2, -2.42), Vector3(2.9, 1.4, 0.04), Kit.flat(Color(0.06, 0.42, 0.20), 0.9, 0.1))
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * 1.5, 2.2, -2.35), Vector3(0.12, 1.6, 0.2), Kit.metal(Color(0.2, 0.25, 0.2), 0.6))
		box(Vector3(0, 2.2 + x * 0.75, -2.35), Vector3(3.1, 0.12, 0.2), Kit.metal(Color(0.2, 0.25, 0.2), 0.6))
	omni(Vector3(0, 2.1, -1.2), Color(0.3, 1.0, 0.5), 2.2, 6.0)
	lamp(Vector3(-0.4, 3.4, 0.2), Color(0.9, 1.0, 0.85), 4.0, Vector3(0, 0, -0.4), 60.0)
	bench(Vector3(-1.8, 0, -0.9), 2.0)
	bench(Vector3(1.3, 0, -0.9), 1.4)
	man(0, Vector3(-2.3, 0, -0.9), 0.3, "sit")
	man(3, Vector3(-1.3, 0, -0.9), -0.2, "sit")
	man(2, Vector3(1.3, 0, -0.9), -0.3, "sit")
	man(1, Vector3(2.9, 0, -0.8), -0.9)
	look(Vector3(0.3, 1.5, 4.4), Vector3(0, 1.35, -1.6), 45, 0.12)

func t_door() -> void:
	_wet_room()
	for x: float in [-1.0, 1.0]:
		box(Vector3(x * 0.78, 1.5, -2.35), Vector3(1.5, 3.0, 0.2), tri("green_metal_rust", 0.6, Color(0.7, 0.8, 0.7)))
		for y: float in [0.5, 1.5, 2.5]:
			box(Vector3(x * 0.78, y, -2.22), Vector3(1.3, 0.75, 0.08), Kit.metal(Color(0.26, 0.32, 0.26), 0.7))
		box(Vector3(x * 1.75, 1.6, -2.3), Vector3(0.4, 3.3, 0.4), Kit.metal(Color(0.35, 0.28, 0.06), 0.6))
	ball(Vector3(0, 3.2, -2.1), Vector3.ONE * 0.18, Kit.flat(Color(1.0, 0.2, 0.08), 4.0))
	omni(Vector3(0, 3.0, -1.6), Color(1.0, 0.25, 0.1), 1.6, 4.0)
	lamp(Vector3(1.2, 3.4, 0.0), Color(0.9, 1.0, 0.85), 4.5, Vector3(0, 0, -0.8), 56.0)
	man(0, Vector3(-2.7, 0, -0.9), 1.0)
	man(2, Vector3(-1.4, 0, -0.6), 0.7, "sitlow", 0.0)
	man(3, Vector3(0.5, 0, -0.8), -0.2, "sitlow", 0.0)
	man(1, Vector3(1.7, 0, -0.9), -0.8, "kneel")
	look(Vector3(0.2, 1.4, 4.0), Vector3(0, 1.45, -1.6), 46, 0.10)

func t_knock() -> void:
	_wet_room()
	lamp(Vector3(0, 3.4, -0.4), Color(0.9, 1.0, 0.85), 5.0, Vector3(-0.2, 0, -0.6), 40.0)
	man(3, Vector3(-0.3, 0, -0.7), 0.8, "kneel")
	man(0, Vector3(-2.3, 0, -0.8), 1.2)
	man(1, Vector3(1.8, 0, -0.8), -1.2)
	man(2, Vector3(2.8, 0, -0.5), -1.3)
	for r: float in [0.5, 0.85, 1.25]:
		var st := Geo.begin()
		for i in 60:
			var a := TAU * i / 60.0
			var b := TAU * (i + 1) / 60.0
			Things.rod(st, Vector3(0.2 + cos(a) * r, 0.01, -0.3 + sin(a) * r), Vector3(0.2 + cos(b) * r, 0.01, -0.3 + sin(b) * r), 0.007, 4)
		Geo.done(st, Kit.flat(Color(0.4, 1.0, 0.6), 1.2), w, false)
	look(Vector3(0.2, 1.7, 3.8), Vector3(0, 0.95, -0.8), 44)

func _chamber() -> void:
	_wet_room()
	env.ambient_light_energy = 0.40
	for i in 4:
		var x := -3.0 + i * 2.0
		bars(Vector3(x, 0.9, -2.35), 1.1, 1.5)
		box(Vector3(x, 1.65, -2.45), Vector3(1.2, 1.6, 0.02), Kit.flat(Color(0.002, 0.003, 0.002)))
		var st := Geo.begin()
		for q in 30:
			var a := TAU * q / 30.0
			var b := TAU * (q + 1) / 30.0
			Things.rod(st, Vector3(x + cos(a) * 0.22, 2.95 + sin(a) * 0.22, -2.36), Vector3(x + cos(b) * 0.22, 2.95 + sin(b) * 0.22, -2.36), 0.035, 8)
		Geo.done(st, Kit.flat([Color(0.3, 0.3, 0.1), Color(0.5, 0.5, 0.12), Color(1.0, 0.75, 0.2), Color(1.0, 0.25, 0.1)][i], [0.1, 0.3, 1.5, 3.0][i]), w, false)

func t_lake() -> void:
	_chamber()
	water(Color(0.05, 0.06, 0.015), 0.12)
	box(Vector3(-3.2, 0.5, -0.9), Vector3(2.6, 1.0, 1.8), tri("concrete_moss", 0.5, Color(0.6, 0.65, 0.55)))
	man(0, Vector3(-3.7, 1.0, -0.8), 1.4, "reach")
	man(2, Vector3(-2.9, 1.0, -1.2), 1.4)
	man(1, Vector3(-2.3, 1.0, -0.6), 1.4)
	man(3, Vector3(1.1, -0.6, -0.8), -1.3, "up")
	lamp(Vector3(0.8, 3.4, -0.4), Color(1.0, 1.0, 0.75), 6.0, Vector3(1.0, 0, -0.8), 34.0)
	omni(Vector3(3.0, 2.7, -1.4), Color(1.0, 0.35, 0.12), 1.4, 4.0)
	look(Vector3(0.1, 1.7, 4.4), Vector3(-0.4, 1.4, -1.4), 46, 0.10)

func t_pull() -> void:
	_chamber()
	water(Color(0.05, 0.06, 0.015), 0.02)
	man(1, Vector3(-0.6, 0, -0.8), 1.4, "reach")
	man(3, Vector3(0.5, 0, -0.7), -1.4, "kneel")
	man(0, Vector3(-1.7, 0, -1.0), 1.3, "point")
	lamp(Vector3(-0.2, 3.4, -0.4), Color(1.0, 1.0, 0.8), 6.0, Vector3(0, 0, -0.8), 36.0)
	look(Vector3(0.2, 1.4, 3.6), Vector3(0, 1.1, -1.2), 44, 0.14)

func _tank(full: bool) -> void:
	_wet_room()
	for i in 3:
		var x := (i - 1) * 3.0
		var on := full and i == 1
		if on:
			cyl(Vector3(x, 0.35, -1.6), Vector3(x, 3.0, -1.6), 0.95, Kit.flat(Color(0.05, 0.55, 0.28, 0.42), 0.55, 0.05))
			var b := Rig.make("bare", "mire")
			w.add_child(b)
			b.position = Vector3(x, 0.45, -1.6)
			b.scale = Vector3.ONE * 1.15
			b.rotation.y = 0.2
			var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
			ap.play("idle")
			ap.seek(0.7, true)
			for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
				m.layers = 1
			omni(Vector3(x, 2.6, -0.3), Color(0.35, 1.0, 0.55), 4.0, 6.0)
			for q in 26:
				ball(Vector3(x + rng.randf_range(-0.8, 0.8), rng.randf_range(0.5, 2.9), -0.75 + rng.randf_range(-0.1, 0.1)), Vector3.ONE * rng.randf_range(0.02, 0.06), Kit.flat(Color(0.8, 1.0, 0.9), 0.6))
		else:
			box(Vector3(x, 1.7, -2.1), Vector3(1.8, 2.6, 0.02), Kit.flat(Color(0.002, 0.004, 0.003), 0.0, 0.1))
			for q in 5:
				var g := box(Vector3(x + rng.randf_range(-0.8, 0.8), rng.randf_range(0.4, 1.0), -1.0), Vector3(0.22, 0.5, 0.012), Kit.flat(Color(0.3, 0.6, 0.45, 0.35), 0.05, 0.05), rng.randf_range(-0.6, 0.6))
				g.rotation.z = rng.randf_range(-0.5, 0.5)
		for y: float in [0.17, 3.15]:
			cyl(Vector3(x, y - 0.17, -1.6), Vector3(x, y + 0.17, -1.6), 1.08, Kit.metal(Color(0.24, 0.32, 0.28), 0.55))
	if full:
		say("LẠNH", Vector3(0, 1.35, -0.55), 0.62, Color(0.85, 1.0, 0.92)).shaded = false
	man(0, Vector3(-2.6, 0, 0.2), PI - 0.9)
	man(1, Vector3(-1.8, 0, 0.6), PI - 0.6)
	man(2, Vector3(1.9, 0, 0.6), PI + 0.6)
	man(3, Vector3(2.7, 0, 0.2), PI + 0.9)
	lamp(Vector3(0, 3.5, 0.8), Color(0.85, 1.0, 0.9), 2.4, Vector3(0, 0, 0.0), 60.0)
	look(Vector3(0.1, 1.5, 4.8), Vector3(0, 1.7, -1.6), 46, 0.08)

func t_tank() -> void:
	_tank(true)

func t_tank0() -> void:
	_tank(false)

func warden(p: Vector3, yaw: float) -> void:
	var b := Big.new()
	b.set_process(false)
	w.add_child(b)
	b.setup(null, null)
	b.position = p
	b.rotation.y = yaw
	b.ap.play("scream" if b.ap.has_animation("scream") else "idle")
	b.ap.seek(0.9, true)
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		m.layers = 1

# ---------- Màn hình chính ----------
func t_menu() -> void:
	mood(Color(0.10, 0.025, 0.010), 0.014, Color(1.0, 0.5, 0.3), 0.10)
	sky(Color(0.03, 0.008, 0.008), Color(0.85, 0.24, 0.06), 0.42)
	ground("concrete_floor_damaged_01", 0.25, Color(0.45, 0.38, 0.35))
	skyline(-52, 14, 0.02, Color(0.06, 0.04, 0.04), Color(1.0, 0.5, 0.2), true, 34)
	sun(Vector3(-0.22, 2.8, 0), Color(1.0, 0.42, 0.16), 1.6)
	for i in 34:
		dead(i, Vector3(3.0 + rng.randf_range(-1, 1) * (2.0 + i * 0.22), 0, -9.0 - i * 0.40), rng.randf_range(-0.4, 0.4), "walk" if i % 3 else "run")
	warden(Vector3(3.3, 0, -6.2), -0.25)
	w.get_child(w.get_child_count() - 1).scale = Vector3.ONE * 1.25
	spot(Vector3(0.5, 3.5, 0.5), Vector3(3.3, 2.4, -6.2), Color(1.0, 0.7, 0.45), 9.0, 26.0)
	fire(Vector3(-2.5, 0, -11), 3.0, 4.0, 6)
	fire(Vector3(9.5, 0, -13), 4.0, 5.0, 6)
	man(0, Vector3(0.55, 0, -1.4), PI - 0.45, "aim")
	man(2, Vector3(1.35, 0, -0.8), PI - 0.3, "aim")
	man(3, Vector3(3.55, 0, -1.0), PI + 0.15, "aim")
	man(1, Vector3(4.5, 0, -1.6), PI + 0.3, "aim")
	puffs(14, AABB(Vector3(-18, 0, -30), Vector3(40, 6, 16)), 12.0, Color(1.0, 0.35, 0.12, 0.09))
	omni(Vector3(3, 3, 2.2), Color(1.0, 0.7, 0.5), 0.8, 7.0)
	look(Vector3(0.9, 1.35, 4.4), Vector3(1.4, 2.0, -6), 46, 0.0)

func t_menu2() -> void:
	_bog(Color(0.30, 0.85, 0.35), 0.020)
	pier(-1.6, 7.0)
	var g := Giant.new()
	w.add_child(g)
	g.up = 1.0
	g.eye_to = Vector2(20, 0)
	g.place(Vector2(3.1 * 16, -8.0 * 16), 0.0)
	g.mouth = 1.0
	for i in 80:
		g.tick(0.05)
	spot(Vector3(-5, 7, 0), Vector3(3.6, 3.4, -9), Color(0.75, 1.0, 0.8), 18.0, 34.0, 22.0)
	omni(Vector3(6.5, 3, -11.5), Color(0.3, 1.0, 0.4), 8.0, 10.0)
	man(0, Vector3(-0.1, 0.2, 0.6), PI - 0.35, "aim")
	man(2, Vector3(0.65, 0.2, 0.9), PI - 0.25, "aim")
	man(3, Vector3(2.35, 0.2, 1.1), PI + 0.05, "aim")
	man(1, Vector3(3.0, 0.2, 0.7), PI + 0.2, "aim")
	look(Vector3(0.2, 2.1, 5.6), Vector3(1.0, 2.9, -7), 44, 0.0)
