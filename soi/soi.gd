extends Node3D
## Phòng soi: xếp nhiều tư thế cạnh nhau trên nền xám, chụp một tấm. godot res://soi/soi.tscn -- --what=run --out=/tmp/x.png
var rush := false
func apart(_a: Node) -> Vector3: return Vector3.ZERO
func _ready() -> void:
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.45, 0.47, 0.5)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.7
	add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.9, 0.7, 0)
	l.light_energy = 1.6
	l.shadow_enabled = true
	add_child(l)
	var f := MeshInstance3D.new()
	f.mesh = PlaneMesh.new()
	f.mesh.size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.35, 0.35, 0.35)
	f.material_override = fm
	add_child(f)
	var n := int(Dev.num("n", 6))
	var gap := Dev.num("gap", 2.6)
	var cols := int(Dev.num("cols", 3))
	for i in n:
		var o: Node3D = _make(i, n)
		o.position += Vector3((i % cols) * gap, 0, -(i / cols) * Dev.num("row", 2.2))
		o.rotation.y += deg_to_rad(Dev.num("yaw", 90))
		add_child(o)
		_after(o, i, n)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = Dev.num("size", 4.4)
	add_child(c)
	var mid := Vector3((cols - 1) * gap * 0.5, Dev.num("my", 0.6), 0)
	c.position = mid + Vector3(0, Dev.num("up", 3.5), 9)
	c.look_at(mid + Vector3(0, 0, -((n - 1) / cols) * Dev.num("row", 2.2) * 0.5))
	c.current = true
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Dev.a.get("out", "/tmp/soi.png"))
	get_tree().quit()

func _make(i: int, n: int) -> Node3D:
	var w: String = Dev.a.get("what", "run")
	if w in ["run", "slow", "crouch", "leap", "swipe", "die"]:
		var h := Node3D.new()
		var b := Beast.new()
		h.add_child(b)
		h.set_meta("b", b)
		return h
	if w == "fat":
		var h := Node3D.new()
		var b := Boomer.new()
		h.add_child(b)
		h.set_meta("f", b)
		return h
	var o := Rig.make(0, Dev.a.get("id", "walker"), Color.WHITE)
	return o

func _after(o: Node3D, i: int, n: int) -> void:
	var w: String = Dev.a.get("what", "run")
	var k := float(i) / maxf(1.0, n - 1)
	if o.has_meta("b"):
		var b: Beast = o.get_meta("b")
		b._seed = 3.0
		if w in ["run", "slow"]:
			var v := 4.6 if w == "run" else 0.6
			for q in 120:
				b.pose(1.0 / 60.0, 0, v, 0.0)
			while absf(b.phase - float(i) / n) > 0.03:
				b.pose(1.0 / 240.0, 0, v, 0.0)
		else:
			for q in 60:
				b.pose(1.0 / 60.0, 0, 3.0, 0.0)
			var T: float = {"crouch": 0.75, "leap": 0.55, "swipe": 0.6, "die": 1.2}[w]
			var t := 0.0
			while t < T * maxf(k, 0.05):
				t += 1.0 / 60.0
				b.pose(1.0 / 60.0, {"crouch": 1, "leap": 2, "swipe": 3, "die": 4}[w], 0.0, t)
		return
	if o.has_meta("f"):
		var b: Boomer = o.get_meta("f")
		b.start()
		b.ap.seek(0.0, true)
		b.pose(i * 2.04 / n, 0.75)
		b.swell = [0.0, 0.0, 0.0, 0.3, 0.7, 1.0][i % 6]
		b.pose(0.001, 0.75)
		return
	var ap: AnimationPlayer = o.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play(w)
	ap.advance(0.001)
	ap.seek(ap.current_animation_length * float(i) / n, true)
