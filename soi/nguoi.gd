extends Node3D
## Phòng soi mô hình dưới đèn sáng: --set=dan|dich|boss|dong
func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.30, 0.32, 0.35)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.55
	add_child(e)
	var s := DirectionalLight3D.new()
	s.rotation = Vector3(-0.8, 0.5, 0)
	s.light_energy = 1.5
	s.shadow_enabled = true
	add_child(s)
	var which := Dev.text("set")
	var list: Array = {
		"dan": [["walker", "walker"], ["zcon", "zcon"], ["zold", "zold"], ["zoff", "zoff"], ["zshirt", "zshirt"], ["zgirl", "zgirl"], ["zlady", "zlady"], ["zsol", "zsol"], ["zlab", "zlab"], ["zdoc", "zdoc"], ["zdocf", "zdocf"], ["runner", "runner"]],
		"dich": [["zoff", "zacid"], ["zdoc", "bacid"], ["zgar", "zthief"], ["zlady", "zweb"], ["riot2", "giap"], ["bare", "zrip"], ["zlady", "zhowl"], ["zshirt", "ztar"], ["zsol", "bsol"], ["zgar", "bgar"], ["zcon", "bcon"], ["zfire", "bfire"]],
	}.get(which, [])
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	cam.position = Vector3(0, 1.0, 9.6)
	var clip := Dev.text("clip") if Dev.has("clip") else "walk"
	for i in list.size():
		var r := Rig.make(list[i][0], list[i][1])
		add_child(r)
		r.position = Vector3(-4.1 + (i % 6) * 1.64, 0.95 - (i / 6) * 2.05, 0)
		r.rotation.y = Dev.num("rot")
		var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
		ap.play(clip)
		ap.advance(0.4 + i * 0.2)
	if which == "doi":
		cam.position = Vector3(0, 0.9, 5.4)
		for i in 4:
			var r := Man.body(i)
			add_child(r)
			r.position = Vector3(-1.6 + i * 1.07, 0, 0)
			r.rotation.y = Dev.num("rot")
			var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
			ap.play(("f_" if i == 3 else "m_") + (Dev.text("clip") if Dev.has("clip") else "idle"))
			ap.advance(0.5)
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(Dev.a.out)
	get_tree().quit()
