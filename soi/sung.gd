extends Node3D
## Xem riêng súng và tay dưới đèn sáng: hàng trên góc nhìn người chơi, hàng dưới nhìn từ bên trái và bên phải.
func _ready() -> void:
	var g := int(Dev.num("g", 1))
	var vs: Array = []
	for k in 4:
		var c := SubViewportContainer.new()
		c.position = Vector2(640 * (k % 2), 360 * (k / 2))
		add_child(c)
		var v := SubViewport.new()
		v.size = Vector2i(640, 360)
		v.own_world_3d = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		c.add_child(v)
		var e := WorldEnvironment.new()
		e.environment = Environment.new()
		e.environment.background_mode = Environment.BG_COLOR
		e.environment.background_color = Color(0.35, 0.37, 0.4)
		e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.environment.ambient_light_color = Color.WHITE
		e.environment.ambient_light_energy = 0.7
		v.add_child(e)
		var s := DirectionalLight3D.new()
		s.rotation = Vector3(-0.9, -0.5, 0)
		s.light_energy = 1.6
		v.add_child(s)
		var cam := Camera3D.new()
		cam.fov = 76
		cam.near = 0.03
		v.add_child(cam)
		var gun := Gun.new()
		cam.add_child(gun)
		gun.pick(g, true)
		if k >= 2:
			var c2 := Camera3D.new()
			c2.fov = 40
			c2.near = 0.02
			v.add_child(c2)
			c2.look_at_from_position(Vector3(-1.1 if k == 2 else 1.1, 0.25, -0.45), Vector3(0.0, -0.15, -0.35))
			c2.current = true
		vs.append([gun, k])
	for i in 40:
		for x: Array in vs:
			x[0].step(1.0 / 60.0, 0.0, Vector2.ZERO, Dev.num("load", 0.0), false, x[1] == 1, 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(Dev.a.out)
	get_tree().quit()
