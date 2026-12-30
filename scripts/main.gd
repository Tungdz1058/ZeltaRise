extends Node3D
## Bản thử FPS: một mình trong Kho hàng, bật ba cầu dao, cầm cự rồi vào thang máy.
enum { MENU, PLAY, PAUSE, END }
const ALIVE := [8, 13, 20]          # Dễ, Thường, Khó
const CROWD := [0.5, 0.75, 1.0]
const PAINS := [0.4, 0.65, 1.0]
var lv := 1
const CORPSES := 12
var state := MENU
var over := false
var world: World
var player: Player
var fx: Fx
var hud: Hud
var zeds: Array[Zed] = []
var dead: Array[Zed] = []
var rush := false
var kills := 0
var heads := 0
var clock := 0.0
var post: ColorRect
var env: Environment
var ui: CanvasLayer
var panel: Control
var items: Array = []        # {n, k, at}
var _queue := 0
var _qt := 0.0
var _wait := 0.0             # thang máy còn bao lâu
var stage := 0               # 0: tìm cầu dao, 1: chờ thang, 2: thang tới
var _far := 9.0
var _shout := 0.0
var _amb := 5.0
var _slow := 1.0
var won := false
var bot: Node

func _ready() -> void:
	Opt.load_all()
	process_mode = PROCESS_MODE_ALWAYS
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.46, 0.62)
	env.ambient_light_energy = 0.10
	var pan := PanoramaSkyMaterial.new()      # chỉ dùng cho phản chiếu trên kim loại và vũng nước
	pan.panorama = load("res://mat/env.hdr")
	pan.energy_multiplier = 0.05
	var sky := Sky.new()
	sky.sky_material = pan
	env.sky = sky
	if Dev.has("bright"):
		env.ambient_light_energy = 1.2
		pan.energy_multiplier = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.75
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.25
	env.volumetric_fog_density = 0.028
	env.volumetric_fog_albedo = Color(0.78, 0.84, 0.92)
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 38.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.4
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.6
	env.ssao_power = 1.6
	env.ssao_light_affect = 0.12
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.1
	env.ssr_max_steps = 56
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.4
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 0.9
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 0.94
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cl := CanvasLayer.new()
	cl.layer = 1
	add_child(cl)
	post = ColorRect.new()
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/post.gdshader")
	post.material = sm
	cl.add_child(post)
	ui = CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	hud = Hud.new()
	hud.main = self
	ui.add_child(hud)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_build()
	_apply()
	if Dev.has("go") or Dev.has("gal") or Dev.has("bot"):
		begin()
	else:
		_menu()
		_warm()
	if Dev.has("opts"):
		_opts()
	if Dev.has("keys"):
		add_child(load("res://scripts/keys.gd").new())
	if Dev.has("shots"):
		_shots()

func _build() -> void:
	seed(int(Dev.num("seed", randi() % 99999)))
	for n in [world, player, fx]:
		if n:
			n.queue_free()
	zeds.clear()
	dead.clear()
	items.clear()
	world = World.new()
	add_child(world)
	fx = Fx.new()
	fx.world = world
	add_child(fx)
	player = Player.new()
	player.main = self
	player.world = world
	player.position = world.start
	add_child(player)
	player.cam.current = true
	_apply()
	lv = int(Dev.num("diff", Opt.v.diff))
	over = false
	won = false
	rush = false
	stage = 0
	kills = 0
	heads = 0
	clock = 0.0
	_queue = 0
	_slow = 1.0
	world.update_flow(player.position)
	for b in world.breakers.size():   # mỗi cầu dao có vài con lảng vảng gần đó
		var at: Vector3 = world.breakers[b].front
		for k in 2:
			_near(at, 3.0, 9.0, 0)
	for k in 9:
		var p := world.far_cell(player.position, 13.0, 60.0)
		if p != Vector3.INF:
			spawn(p, 0)
	for k in 3:   # vài con đang quỳ gặm xác
		var p := world.far_cell(player.position, 11.0, 45.0)
		if p != Vector3.INF:
			spawn(p, 0, true)
			for q in 4:
				fx.mark("blood%d" % (randi() % 4), p + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)), Vector3.UP, randf_range(0.6, 1.5))
	for k in 26:
		var p := world.far_cell(Vector3(-99, 0, 0), 0.0, 999.0)
		if p != Vector3.INF:
			fx.mark("blood%d" % (randi() % 4), p, Vector3.UP, randf_range(0.5, 1.7))
	for x: Array in [["ammo", 7], ["shell", 5], ["kit", 3]]:
		for k in x[1]:
			var p := world.far_cell(player.position, 6.0, 70.0)
			if p != Vector3.INF:
				_item(x[0], p)

## Cho máy vẽ thử mọi loại zombie, tia lửa, khói, máu sau tấm màn đen, để lúc đánh nhau không bị khựng vì nạp lần đầu.
func _warm() -> void:
	var c := ColorRect.new()
	c.color = Color.BLACK
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var l := Label.new()
	l.text = "Đang nạp..."
	l.add_theme_font_override("font", hud.font)
	l.add_theme_font_size_override("font_size", 30)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	c.add_child(l)
	ui.add_child(c)
	var f := -player.cam.global_transform.basis.z
	var at := player.position + Vector3(f.x, 0, f.z).normalized() * 3.0
	var tmp: Array[Zed] = []
	var old := fx._marks.size()
	for k in 4:
		var z := spawn(at + Vector3(k * 0.7 - 1.0, 0, 0), k)
		zeds.erase(z)
		tmp.append(z)
	fx.boom(at + Vector3(0, 1.2, 0))
	fx.blood(at + Vector3(0, 1.2, 0), Vector3(0, -1, 0), 1.0)
	fx.wall_hit(at, Vector3.UP, "B")
	fx.wall_hit(at, Vector3.UP, "c")
	fx.bit("shell", at, Vector3.UP, Vector3.ONE * 0.01, Color(0.85, 0.62, 0.25))
	for n in ["ak0", "sg0", "pump", "blast", "fuse_fat", "slime", "gurgle", "screech", "howler", "siren"]:
		Snd.get_s(n)
	for k in 16:
		if k == 8:
			player.gun.pick(1, true)
		player.gun.flash.visible = true
		player.gun.flash_l.light_energy = 3.0
		fx.step(0.004)
		await get_tree().process_frame
	player.gun.pick(0, true)
	player.gun.flash.visible = false
	player.gun.flash_l.light_energy = 0.0
	for z in tmp:
		z.queue_free()
	fx.wipe(old)
	c.queue_free()

func _near(at: Vector3, a: float, b: float, kind: int) -> void:
	for k in 30:
		var p := at + Vector3(randf_range(-b, b), 0, randf_range(-b, b))
		if p.distance_to(at) > a and p.x > 1.5 and p.z > 1.5 and p.x < world.w - 1.5 and p.z < world.d - 1.5 and not world.hit_circle(p.x, p.z, 0.4) and p.distance_to(player.position) > 10.0:
			spawn(p, kind)
			return

func _item(k: String, p: Vector3) -> void:
	var o := Node3D.new()
	o.position = p
	o.rotation.y = randf() * TAU
	world.add_child(o)
	if k == "kit":
		var h := world.prop("medical_box", Transform3D(Basis(), Vector3.ZERO))
		h.reparent(o, false)
	else:
		var h := world.prop("ammo_box", Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3.ZERO))
		h.reparent(o, false)
		if k == "shell":
			for i in 5:
				var c := Geo.begin()
				Geo.tube(c, Transform3D(Basis(Vector3.UP, 0.4 + i * 1.1), Vector3(0.13 + 0.03 * (i % 3), 0.0105 + (0.019 if i == 4 else 0.0), -0.08 + 0.05 * i)), 0.0105, 0.0105, 0.062, 14)
				Geo.done(c, _shell_mat(), o)
	var gl := OmniLight3D.new()      # quầng sáng nhỏ để khỏi bỏ sót trong bóng tối
	gl.light_color = Color(0.5, 1.0, 0.6) if k == "kit" else Color(1.0, 0.75, 0.35) if k == "ammo" else Color(1.0, 0.35, 0.25)
	gl.light_energy = 0.22
	gl.omni_range = 1.5
	gl.position.y = 0.5
	gl.light_specular = 0.0
	o.add_child(gl)
	items.append({"n": o, "k": k, "at": p})

var _shm: StandardMaterial3D
func _shell_mat() -> StandardMaterial3D:
	if _shm == null:
		_shm = StandardMaterial3D.new()
		_shm.albedo_color = Color(0.42, 0.02, 0.015)
		_shm.roughness = 0.35
	return _shm

func spawn(p: Vector3, kind: int, eater := false) -> Zed:
	var z := Zed.new()
	z.kind = kind
	z.eater = eater
	z.world = world
	z.main = self
	z.position = p
	world.add_child(z)
	z.rotation.y = z.yaw
	zeds.append(z)
	return z

func can_scream() -> bool:
	if _shout > 0.0:
		return false
	_shout = 5.0
	return true

func noise(at: Vector3, r: float) -> void:
	for z in zeds:
		if z.st == Zed.IDLE and z.position.distance_to(at) < r * (1.0 if world.sees(z.position + Vector3(0, 1.5, 0), at + Vector3(0, 1.5, 0)) else 0.62):
			z.wake()

func apart(a: Zed) -> Vector3:
	var o := Vector3.ZERO
	for z in zeds:
		if z != a:
			var v := a.position - z.position
			v.y = 0
			var l := v.length()
			if l < 0.75 and l > 0.001:
				o += v / l * (0.75 - l)
	return o * 2.0

func bullet(o: Vector3, dir: Vector3, g: int, first: bool) -> void:
	var r := world.ray(o, dir)
	var far: float = r.t if not r.is_empty() else 90.0
	var best := {}
	var who: Zed = null
	for z in zeds + dead:
		var h := z.hit_ray(o, dir, far)
		if not h.is_empty() and (best.is_empty() or h.t < best.t):
			best = h
			who = z
	if who:
		var fall: float = 1.0 if g == 0 else clampf(1.35 - best.t / 18.0, 0.15, 1.0)
		var n: float = Gun.DMG[g] * fall * [3.6, 1.0, 0.7, 0.75][best.part]
		var alive := who.st != Zed.DEAD
		if who.damage(n, best.part, best.at, dir, 0.7 if g == 0 else 1.7 * fall):
			_killed(who, best.part, dir)
		fx.blood(best.at, dir, 0.8 if g == 0 else 0.6)
		if alive:
			hud.mark = 1.0
			hud.mark_head = best.part == 0
		if first or randf() < 0.3:
			Snd.at("hit%d" % (randi() % 3), best.at, 0.0)
	elif not r.is_empty():
		fx.wall_hit(o + dir * far, r.n, r.k)
		if first and randf() < 0.6:
			Snd.at("tink", o + dir * far, -8.0, 0.8)
	if first:
		var b := player.cam.global_transform.basis
		var at := player.gun.to_global(Vector3(0.03, 0.03, 0.0))
		if g == 0:
			fx.bit("shell", at, b * Vector3(randf_range(1.2, 2.0), randf_range(1.2, 2.0), randf_range(-0.2, 0.5)), Vector3(0.004, 0.008, 0.004), Color(0.85, 0.62, 0.25), 5.0)
		else:
			fx.bit("shell", at, b * Vector3(1.4, 1.2, 0.2), Vector3(0.009, 0.015, 0.009), Color(0.7, 0.1, 0.08), 6.0)
		fx.puff("smoke", player.gun.tip(), b * Vector3(0, 0.25, -0.8), 0.05, 0.4, 0.5, Color(0.6, 0.58, 0.55, 0.22))

## Zombie nổ tung: làm đau người chơi và mọi zombie đứng gần.
const BLAST := 3.4
func burst(z: Zed) -> void:
	if not is_instance_valid(z) or z.is_queued_for_deletion():
		return
	zeds.erase(z)
	z.queue_free()
	var at := z.position + Vector3(0, 1.0, 0)
	fx.boom(at)
	Snd.at("blast", at, 10.0)
	Snd.at("slime", at, 6.0, 0.7)
	var l := at.distance_to(player.position + Vector3(0, 1.0, 0))
	player.shake = maxf(player.shake, 4.5 * clampf(1.4 - l / 9.0, 0.0, 1.0))
	if l < BLAST and world.sees(at, player.eye()):
		player.hurt(58.0 * clampf(1.15 - l / BLAST, 0.2, 1.0), z.position, 6.0)
	noise(z.position, 24.0)
	for o in zeds.duplicate():
		var v: Vector3 = o.position + Vector3(0, 1.0, 0) - at
		var d := v.length()
		if d < BLAST + 0.4 and world.sees(at, at + v):
			var dir := (v + Vector3(0, 0.35, 0)).normalized()
			if o.damage(240.0 * clampf(1.1 - d / BLAST, 0.15, 1.0), -1, o.position + Vector3(0, 0.9, 0), dir, 3.4):
				_killed(o, -1, dir)
	for o in dead:
		if o.doll and o.position.distance_to(z.position) < BLAST:
			o.doll.push(o.position + Vector3(0, 0.2, 0), (o.position - z.position).normalized() * 3.0 + Vector3(0, 2.0, 0), 1.2)

func _killed(z: Zed, part: int, dir: Vector3) -> void:
	kills += 1
	if z.kind == 3:
		if part == 0:
			heads += 1
		return
	z.visible = true
	zeds.erase(z)
	dead.append(z)
	if part == 0:
		heads += 1
	if z.headless:
		var h := z.bone("Neck")
		fx.gibs(h + Vector3(0, 0.15, 0), dir, 12)
		fx.blood(h + Vector3(0, 0.1, 0), dir + Vector3(0, 0.6, 0), 1.7)
		Snd.at("break", h, 3.0, 0.8)
	if randf() < (0.16 if z.kind == 0 else 0.3):
		_item(["ammo", "ammo", "shell", "shell", "kit"].pick_random(), z.position)
	if dead.size() > CORPSES:
		var old: Zed = dead.pop_front()
		old.queue_free()

func begin() -> void:
	state = PLAY
	if panel:
		panel.queue_free()
		panel = null
	get_tree().paused = false
	if not Dev.has("bot"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.say("KHO HÀNG", "Bật 3 cầu dao để gọi thang máy. Chúng nghe được tiếng súng.", 5.0)
	if Dev.has("bot") or Dev.has("gal"):
		bot = load("res://scripts/gal.gd" if Dev.has("gal") else "res://scripts/fbot.gd").new()
		bot.main = self
		add_child(bot)

func goal() -> String:
	var n := world.breakers.filter(func(b: Dictionary) -> bool: return b.on).size()
	if over:
		return ""
	match stage:
		0:
			return "Bật cầu dao: %d/3 (tìm đèn đỏ nhấp nháy)" % n
		1:
			return "Cầm cự tới khi thang máy xuống: %d giây" % ceili(_wait)
	return "Thang máy tới rồi! Chạy tới đèn xanh ở góc kho"

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if state == PLAY or state == END:
		if _slow < 1.0:
			_slow = minf(1.0, _slow + dt * 0.5)
		_tick(dt)
	var m: ShaderMaterial = post.material
	m.set_shader_parameter("time", fmod(Time.get_ticks_msec() * 0.001, 100.0))
	m.set_shader_parameter("hurt", hud.hurt)
	m.set_shader_parameter("low", clampf((35.0 - player.hp) / 35.0, 0.0, 1.0) if state == PLAY else 0.0)

func _tick(dt: float) -> void:
	if state == PLAY:
		clock += dt
		_pace(dt)
		if bot == null:
			_keys()
		_shout -= dt
	player.tick(dt)
	world.update_flow(player.position)
	for z in zeds.duplicate():
		z.tick(dt)
	for z in dead:
		z.tick(dt)
	fx.step(dt)
	world.light_step(dt, player.position)
	if state == PLAY:
		_jobs(dt)
		_waves(dt)
		_mood(dt)

## Giữ khung hình mượt: máy nặng thì vẽ cảnh 3D nhỏ lại một chút rồi phóng lên, máy rảnh thì trả về đủ nét.
## Đã nhỏ hết cỡ mà vẫn chậm thì mới hạ một mức đồ họa.
var _scale := 1.0
var _pt := 0.0
var _good := 0.0
var _slow_t := 0.0
func _pace(dt: float) -> void:
	if bot or clock < 3.0:
		return
	_pt += dt
	if _pt < 0.8:
		return
	var fps := Engine.get_frames_per_second()
	var vp := get_viewport()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	var hz := DisplayServer.screen_get_refresh_rate() if Opt.v.vsync else 75.0
	if not hz >= 60.0:      # có máy trả về giá trị không dùng được
		hz = 60.0
	var goal := 1000.0 / minf(hz, 75.0) * 0.92
	if Dev.has("log"):
		print("fps %.0f gpu %.1f ms scale %.2f" % [fps, gpu, _scale])
	var top: float = [0.67, 0.85, 1.0, 1.0][int(Opt.v.gfx)]
	_pt = 0.0
	if gpu <= 0.0:
		return
	if Opt.v.dyn:
		var want := _scale
		if gpu > goal:
			want = _scale * sqrt(goal / gpu)
			_good = 0.0
		elif gpu < goal * 0.72:
			_good += 0.8
			if _good > 4.0:
				want = _scale + 0.08
				_good = 0.0
		want = clampf(snappedf(want, 0.04), 0.58, top)
		if absf(want - _scale) > 0.03:
			_scale = want
			vp.scaling_3d_scale = _scale
			if Dev.has("log"):
				print("gpu %.1f ms, do phan giai 3D %.2f" % [gpu, _scale])
	if not Opt.v.auto or int(Opt.v.gfx) == 0:
		return
	_slow_t = _slow_t + 0.8 if fps < 50.0 and (gpu > goal * 1.15) and (_scale < 0.63 or not Opt.v.dyn) else maxf(0.0, _slow_t - 1.6)
	if _slow_t > 5.0:
		_slow_t = -4.0
		Opt.v.gfx = int(Opt.v.gfx) - 1
		_apply()
		Opt.save()
		hud.say("", "Đã hạ mức đồ họa xuống %s cho mượt. Đổi lại trong Esc." % LEVELS[int(Opt.v.gfx)], 4.0)

func _keys() -> void:
	var p := player
	var k := func(c: Key) -> float: return 1.0 if Input.is_physical_key_pressed(c) else 0.0
	p.inp.move = Vector2(k.call(KEY_D) - k.call(KEY_A), k.call(KEY_S) - k.call(KEY_W))
	p.inp.run = Input.is_physical_key_pressed(KEY_SHIFT)
	p.inp.crouch = Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C)
	p.inp.fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	p.inp.aim = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	p.inp["use"] = Input.is_physical_key_pressed(KEY_E)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		Opt.v.full = not Opt.v.full
		_apply()
		Opt.save()
	if state == PLAY and bot == null:
		if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			player.look(e.relative * 0.0022 * Opt.v.sens * (0.65 if player.inp.aim else 1.0))
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			player.swap(1 - player.gun.gi)
		elif e is InputEventKey and e.pressed and not e.echo:
			match e.physical_keycode:
				KEY_ESCAPE:
					pause()
				KEY_R:
					player.reload()
				KEY_1:
					player.swap(0)
				KEY_2:
					player.swap(1)
				KEY_Q:
					player.swap(1 - player.gun.gi)
				KEY_SPACE:
					player.try_dash()
				KEY_H:
					player.use_kit()
				KEY_F:
					player.torch_on = not player.torch_on
					Snd.ui("blip", -14.0, 0.6)
				KEY_F3:
					Opt.v.fps = not Opt.v.fps
					Opt.save()
				KEY_F2:
					Opt.v.retro = (int(Opt.v.retro) + 1) % 3
					_apply()
					Opt.save()
					hud.say("", "Kiểu hình: %s" % ["Nét", "Vỡ hạt nhẹ", "PS1"][Opt.v.retro], 1.5)
	elif state == PAUSE and e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE:
		resume()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == PLAY and bot == null and is_inside_tree():
		pause()

func _jobs(dt: float) -> void:
	hud.prompt = ""
	hud.prog = 0.0
	var use: bool = player.inp.get("use", false)
	for b: Dictionary in world.breakers:
		if b.on:
			continue
		if player.position.distance_to(b.at) < 2.0:
			hud.prompt = "Giữ E để gạt cầu dao"
			if use:
				b.k = minf(1.0, b.k + dt / 2.2)
				if fmod(b.k, 0.25) < 0.012:
					Snd.at("clang", b.at, -8.0, 1.3)
			else:
				b.k = maxf(0.0, b.k - dt * 0.6)
			hud.prog = b.k
			if b.k >= 1.0:
				_switch(b)
		else:
			b.k = 0.0
	for x: Dictionary in items.duplicate():
		if player.position.distance_to(x.at) < 1.15:
			if x.k == "kit" and player.kits < 4:
				player.kits += 1
				hud.say("", "Nhặt Medkit", 1.4)
			elif x.k == "ammo" and player.ammo[0] < 300:
				player.ammo[0] = mini(300, player.ammo[0] + 60)
				hud.say("", "+60 đạn súng trường", 1.4)
			elif x.k == "shell" and player.ammo[1] < 64:
				player.ammo[1] = mini(64, player.ammo[1] + 14)
				hud.say("", "+14 đạn Shotgun", 1.4)
			else:
				continue
			Snd.ui("pickup", -4.0)
			x.n.queue_free()
			items.erase(x)
	if stage == 1:
		_wait -= dt
		if _wait <= 0.0:
			stage = 2
			world.lift_light.light_color = Color(0.2, 1.0, 0.35)
			world.lift_light.light_energy = 3.5
			world.lift_light.omni_range = 13.0
			Snd.at("lift", world.lift_light.position, 8.0)
			hud.say("THANG MÁY TỚI RỒI", "Chạy tới đèn xanh!", 4.0)
	elif stage == 2 and world.lift.has_point(Vector2(player.position.x, player.position.z)):
		_win()

func _switch(b: Dictionary) -> void:
	b.on = true
	b.light.light_color = Color(0.2, 1.0, 0.3)
	b.light.light_energy = 0.9
	b.mat.emission = Color(0.2, 1.0, 0.3)
	Snd.at("power", b.at, 4.0)
	Snd.at("clang", b.at, 2.0, 0.7)
	world.power(b.at, 15.0)
	var n := world.breakers.filter(func(x: Dictionary) -> bool: return x.on).size()
	player.shake = 1.2
	if n < 3:
		_queue += roundi((4 + n * 4) * CROWD[lv])
		_qt = 1.5
		hud.say("CẦU DAO %d/3" % n, ["", "Tiếng động kéo chúng tới...", "Chúng tới đông hơn rồi!"][n], 3.5)
		_boomer()
		if n == 1:
			hud.say("CẦU DAO 1/3", "Có con bụng phồng đang tới. Bắn nổ nó khi còn ở xa!", 4.5)
		if n == 2:
			_leaper()
		noise(b.at, 26.0)
	else:
		stage = 1
		rush = true
		_wait = Dev.num("wait", 45.0)
		_queue += roundi(10 * CROWD[lv])
		_qt = 1.0
		hud.say("CÒI HÚ!", "Cả kho đã tỉnh. Cầm cự tới khi thang máy xuống!", 5.0)
		Snd.ui("siren", -4.0)
		for z in zeds:
			z.wake()
		_leaper()

func _boomer() -> void:
	if zeds.filter(func(z: Zed) -> bool: return z.kind == 3).size() >= [1, 2, 3][lv]:
		return
	var p := world.far_cell(player.position, 13.0, 30.0)
	if p != Vector3.INF:
		spawn(p, 3).st = Zed.CHASE
		Snd.at("gurgle", p + Vector3(0, 1.2, 0), 6.0, 0.75)

func _leaper() -> void:
	var p := world.far_cell(player.position, 14.0, 34.0)
	if p != Vector3.INF:
		var z := spawn(p, 2)
		z.st = Zed.CHASE
		z._cd = 3.0
		Snd.at("howler", p, 4.0, 0.8)

func _waves(dt: float) -> void:
	_qt -= dt
	if stage >= 1 and _queue < 4 and zeds.size() < ALIVE[lv] / 2 + 1:
		_queue += 4
		if randf() < 0.16 and zeds.filter(func(z: Zed) -> bool: return z.kind == 2).is_empty():
			_leaper()
	if _queue > 0 and _qt <= 0.0 and zeds.size() < ALIVE[lv]:
		_qt = randf_range(0.5, 1.4) if stage == 0 else randf_range(0.35, 0.9) / CROWD[lv]
		var p := world.far_cell(player.position, 13.0, 30.0)
		if p != Vector3.INF:
			_queue -= 1
			if randf() < [0.04, 0.08, 0.10][lv]:
				_boomer()
			var z := spawn(p, 1 if randf() < (0.35 if stage == 0 else 0.45) else 0)
			z.st = Zed.CHASE
	if stage == 0 and zeds.size() < 7 and clock > 40.0 and fmod(clock, 12.0) < dt:
		var p := world.far_cell(player.position, 18.0, 45.0)
		if p != Vector3.INF:
			spawn(p, 1 if randf() < 0.25 else 0)

func _mood(dt: float) -> void:
	var near := 0.0
	for z in zeds:
		if z.st != Zed.IDLE:
			near += clampf(1.0 - z.position.distance_to(player.position) / 20.0, 0.0, 1.0)
	Snd.heat = clampf((near - 1.2) / 5.0 + (0.45 if rush else 0.0), 0.0, 1.0) * Opt.v.music
	_amb -= dt
	if _amb <= 0.0:
		_amb = randf_range(9.0, 22.0)
		var a := randf() * TAU
		Snd.at(["far0", "far1", "far2", "far3", "far5", "drip", "hum", "clang"].pick_random(), player.position + Vector3(cos(a) * 15, 2.5, sin(a) * 15), -8.0, randf_range(0.7, 1.0))
	if player.hp < 35.0:
		_far -= dt
		if _far <= 0.0:
			_far = 0.85
			Snd.ui("heart", -4.0)

func lose() -> void:
	over = true
	Snd.ui("down_m", 0.0)
	Snd.ui("lose", -4.0)
	Snd.heat = 0.0
	_finish("BẠN ĐÃ CHẾT", 2.6)

func _win() -> void:
	over = true
	won = true
	Snd.ui("lift", 2.0)
	Snd.heat = 0.0
	_finish("THOÁT RỒI", 1.2)

func _finish(t: String, wait: float) -> void:
	state = END
	print("KET %s giay=%.0f ha=%d dau=%d mau=%.0f" % ["thang" if won else "thua", clock, kills, heads, player.hp])
	if bot:
		return
	await get_tree().create_timer(wait).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _box(t)
	_lab(v, "Thời gian %d:%02d     Hạ %d con     Bắn trúng đầu %d" % [int(clock) / 60, int(clock) % 60, kills, heads], 22)
	_btn(v, "Chơi lại", func() -> void: _restart())
	_btn(v, "Thoát", func() -> void: get_tree().quit())

func _restart() -> void:
	_build()
	begin()

# ---------- Bảng ----------
const LEVELS := ["Thấp", "Vừa", "Cao", "Rất cao"]
func _apply() -> void:
	(post.material as ShaderMaterial).set_shader_parameter("px", float(Opt.v.retro))
	(post.material as ShaderMaterial).set_shader_parameter("gamma", Opt.v.gamma)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, Opt.v.vol)))
	var q := int(Dev.num("gfx", Opt.v.gfx))
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	vp.mesh_lod_threshold = [5.0, 3.0, 2.0, 1.0][q]
	vp.use_occlusion_culling = true
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	_scale = [0.67, 0.85, 1.0, 1.0][q]
	vp.scaling_3d_scale = _scale
	vp.fsr_sharpness = 0.35
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][q]
	vp.positional_shadow_atlas_size = [2048, 2048, 4096, 8192][q]
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 56, 64, 112][q], [40, 48, 64, 96][q])
	RenderingServer.environment_set_volumetric_fog_filter_active(true)
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_HIGH][q], q < 3, 0.5, 2, 50, 300)
	env.volumetric_fog_enabled = q > 0
	env.fog_enabled = q == 0
	env.fog_light_color = Color(0.03, 0.04, 0.05)
	env.fog_density = 0.03
	env.ssao_enabled = q > 0
	env.ssr_enabled = q > 1
	env.ssr_max_steps = 24 if q == 2 else 56
	env.ssil_enabled = q > 2
	env.sdfgi_enabled = q > 2
	Engine.max_fps = [60, 90, 120, 144, 0][int(Opt.v.cap)]
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Opt.v.vsync else DisplayServer.VSYNC_DISABLED)
	if world:
		world.shadows = [0, 1, 1, 4][q]
		world._far_t = 0.0
	if player:
		player.torch.shadow_enabled = Opt.v.shadow
	if DisplayServer.get_name() != "headless" and not Dev.has("shots"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if Opt.v.full else DisplayServer.WINDOW_MODE_WINDOWED)

func _box(t: String) -> VBoxContainer:
	if panel:
		panel.queue_free()
	panel = ColorRect.new()
	(panel as ColorRect).color = Color(0.01, 0.01, 0.015, 0.62)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(panel)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(cc)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(620, 0)
	v.add_theme_constant_override("separation", 10)
	cc.add_child(v)
	var l := _lab(v, t, 54)
	l.add_theme_color_override("font_color", Color(0.86, 0.22, 0.14))
	return v

func _lab(v: Control, t: String, s: int) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", hud.font)
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", Color(0.9, 0.87, 0.8))
	v.add_child(l)
	return l

func _btn(v: Control, t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", hud.font)
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(0, 46)
	b.pressed.connect(func() -> void:
		Snd.ui("blip", -8.0)
		f.call())
	v.add_child(b)
	return b

func _bar(v: Control, t: String, k: String, a: float, b: float, st := 0.05) -> void:
	var h := HBoxContainer.new()
	v.add_child(h)
	var l := _lab(h, "%s: %.2f" % [t, Opt.v[k]], 19)
	l.custom_minimum_size = Vector2(270, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = st
	s.value = Opt.v[k]
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(x: float) -> void:
		Opt.v[k] = x
		l.text = "%s: %.2f" % [t, x]
		_apply()
		Opt.save())
	h.add_child(s)

func _opts() -> void:
	var v := _box("CÀI ĐẶT")
	_bar(v, "Độ nhạy chuột", "sens", 0.1, 4.0)
	_bar(v, "Góc nhìn", "fov", 60.0, 100.0, 1.0)
	_bar(v, "Độ sáng", "gamma", 0.7, 1.8)
	_bar(v, "Độ giật súng", "kick", 0.0, 2.0)
	_bar(v, "Lắc khi chạy", "bob", 0.0, 1.5)
	_bar(v, "Âm lượng", "vol", 0.0, 1.0)
	_bar(v, "Nhạc", "music", 0.0, 1.0)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	_flip(g, "Mức đồ họa", "gfx", LEVELS)
	_flip(g, "Tự giữ khung hình mượt", "dyn", ["Tắt", "Bật"])
	_flip(g, "Kiểu hình", "retro", ["Nét", "Vỡ hạt nhẹ", "PS1"])
	_flip(g, "Khung hình tối đa", "cap", ["60", "90", "120", "144", "Không giới hạn"])
	_flip(g, "Đồng bộ dọc", "vsync", ["Tắt", "Bật"])
	_flip(g, "Bóng đổ đèn pin", "shadow", ["Tắt", "Bật"])
	_flip(g, "Hiện số khung hình", "fps", ["Tắt", "Bật"])
	_btn(v, "Quay lại", func() -> void: _menu() if state == MENU else pause())

func _flip(g: Control, t: String, k: String, names: Array) -> void:
	var b := _btn(g, "%s: %s" % [t, names[int(Opt.v[k])]], func() -> void: pass)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(306, 38)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func() -> void:
		var n := (int(Opt.v[k]) + 1) % names.size()
		Opt.v[k] = n if typeof(Opt.v[k]) != TYPE_BOOL else n == 1
		if k == "gfx":
			Opt.v.auto = false
		b.text = "%s: %s" % [t, names[int(Opt.v[k])]]
		_apply()
		Opt.save())

func _menu() -> void:
	state = MENU
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _box("ZELTARISE FPS")
	_lab(v, "Bản thử 3: một mình trong Kho hàng", 22)
	_btn(v, "Bắt đầu", begin)
	_btn(v, "Độ khó: %s" % ["Dễ", "Thường", "Khó"][int(Opt.v.diff)], func() -> void:
		Opt.v.diff = (int(Opt.v.diff) + 1) % 3
		lv = Opt.v.diff
		Opt.save()
		_menu())
	_btn(v, "Cài đặt", _opts)
	_btn(v, "Thoát", func() -> void: get_tree().quit())
	_lab(v, "WASD đi    Shift chạy    Cách lướt né    Ctrl cúi    Chuột trái bắn    Chuột phải ngắm\nR thay đạn    1, 2 hoặc con lăn đổi súng    F đèn pin    H Medkit    E gạt cầu dao    Esc cài đặt", 18)
	var c := _lab(v, "Súng: quick_loop (CC BY 4.0). Zombie chạy nhanh: David Glynch. Zombie nổ: THEKICK34 (CC BY 4.0). Đồ vật và bề mặt: Poly Haven, ambientCG. Động tác: Mixamo.", 14)
	c.modulate.a = 0.55

func pause() -> void:
	state = PAUSE
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _box("TẠM DỪNG")
	_btn(v, "Tiếp tục", resume)
	_btn(v, "Cài đặt", _opts)
	_btn(v, "Chơi lại từ đầu", func() -> void: _restart())
	_btn(v, "Thoát", func() -> void: get_tree().quit())

func resume() -> void:
	state = PLAY
	if panel:
		panel.queue_free()
		panel = null
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _shots() -> void:
	RenderingServer.render_loop_enabled = false
	for t in String(Dev.a.get("at", "5")).split(","):
		get_tree().create_timer(float(t)).timeout.connect(func() -> void:
			RenderingServer.render_loop_enabled = true
			for i in int(Dev.num("fr", 4)):
				var t0 := Time.get_ticks_msec()
				await RenderingServer.frame_post_draw
				print("khung %d ms, ve %d, tam giac %dk, vat %d" % [Time.get_ticks_msec() - t0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [Dev.a.shots, t])
			RenderingServer.render_loop_enabled = false)
	get_tree().create_timer(Dev.num("quit", 30)).timeout.connect(get_tree().quit)
