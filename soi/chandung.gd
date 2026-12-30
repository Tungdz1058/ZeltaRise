extends Node3D
## Chụp chân dung bốn nhân vật và Mister V thành một ảnh: 3 cột vẻ mặt, 5 hàng.
const Z := 408
func _ready() -> void:
	var out := Image.create(Z * 3, Z * 5, false, Image.FORMAT_RGB8)
	for who in 5:
		for k in 3:
			var v := SubViewport.new()
			v.size = Vector2i(Z, Z)
			v.own_world_3d = true
			v.msaa_3d = Viewport.MSAA_8X
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(v)
			_stage(v, who, k)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			out.blit_rect(im, Rect2i(0, 0, Z, Z), Vector2i(k * Z, who * Z))
			v.queue_free()
	out.resize(612, 1020, Image.INTERPOLATE_LANCZOS)
	out.save_png(Dev.a.out)
	get_tree().quit()

func _stage(v: SubViewport, who: int, k: int) -> void:
	var tone: Color = [Color(0.30, 0.16, 0.06), Color(0.05, 0.22, 0.24), Color(0.26, 0.05, 0.06), Color(0.16, 0.20, 0.06), Color(0.30, 0.02, 0.03)][who]
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = tone * 0.22
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.55, 0.62, 0.75)
	e.environment.ambient_light_energy = 0.10
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.environment.tonemap_exposure = 1.5
	v.add_child(e)
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.4)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, tone * 0.75)
	gt.gradient.set_color(1, tone * 0.08)
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.42)
	gt.fill_to = Vector2(0.95, 0.9)
	gm.albedo_texture = gt
	_quad(v, q, gm)
	for l: Array in [[Vector3(-0.8, 2.3, 1.1), Color(1.0, 0.88, 0.72), 3.2], [Vector3(1.0, 1.9, -0.5), Color(0.5, 0.7, 1.0) if who != 4 else Color(1.0, 0.25, 0.2), 3.0], [Vector3(0.9, 1.2, 1.0), Color(1.0, 0.7, 0.5), 0.6]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2] * 0.36
		o.omni_range = 5.0
		o.shadow_enabled = true
		v.add_child(o)
	var r := Man.body(who) if who < 4 else MisterV.body(k)
	v.add_child(r)
	var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("f_idle" if who == 3 else "m_idle")
	ap.advance([0.4, 1.6, 2.7][k])
	r.rotation.y = [0.30, -0.28, 0.05][k]
	var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]
	var h := -1
	for b in sk.get_bone_count():
		if Rig.short(sk.get_bone_name(b)) == "Head":
			h = b
	sk.set_bone_pose_rotation(h, sk.get_bone_pose_rotation(h) * Quaternion.from_euler([Vector3(0.0, -0.10, 0.05), Vector3(0.14, 0.12, -0.06), Vector3(-0.10, 0.0, 0.10)][k]))
	var at := sk.global_transform * sk.get_bone_global_pose(h).origin
	var c := Camera3D.new()
	c.fov = 24
	v.add_child(c)
	c.look_at_from_position(at + Vector3(0.0, 0.05, 1.0), at + Vector3(0, 0.035, 0))
	c.current = true

func _quad(v: SubViewport, q: Mesh, m: Material) -> void:
	var o := MeshInstance3D.new()
	o.mesh = q
	o.material_override = m
	o.position = Vector3(0, 1.6, -0.9)
	v.add_child(o)
