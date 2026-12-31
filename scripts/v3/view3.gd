class_name View3
extends Node3D
## Toàn bộ phần nhìn 3D của một trận. Luật chơi, mạng, nhiệm vụ vẫn nằm ở Game và Sim; lớp này đọc trạng thái của Game rồi dựng hình.
const EYE := Tuning.EYE
var game: Game
var reg := false
var land: Land
var fx3: Fx3
var things: Things
var bog: Bog
var lake3: Lake3
var film3: Film3
var env: Environment
var sky: PanoramaSkyMaterial
var moon: DirectionalLight3D
var cam := Camera3D.new()
var gun := Gun.new()
var torch := SpotLight3D.new()
var spill := SpotLight3D.new()
var bounce := OmniLight3D.new()
var torch_on := true
var post := ColorRect.new()
var tags: Tags
var eye := Vector3.ZERO
var gaze := Vector3.FORWARD
var film := false            # đang chiếu cảnh cắt: máy quay rời khỏi mắt người chơi
var yaw := 0.0
var pitch := 0.0
var mobs := {}
var dead: Array[Mob] = []
var crew := {}
var bigs := {}               # tinh anh và Boss
var drops := {}
var gads := {}
var shake := 0.0
var _turn := Vector2.ZERO
var _tq := Quaternion.IDENTITY
var _bob := 0.0
var _roll := 0.0
var _punch := Vector2.ZERO
var _foot := 0.0
var _dip := 0.0              # máy quay nhún khi chạm đất
var _aimk := 0.0
var _held := -1
var _dash := 0.0
var _low := 0.0
var _fall := 0.0
var _live := false
var _warns := {}
var _waves := {}
var _t := 0.0
var _kick := 0.0
var _scale := 1.0
var _pt := 0.0
var _good := 0.0
var _slow := 0.0
var _heal := 0.0
var kit: Node3D

func _ready() -> void:
	reg = game.arena.floor_no >= 6
	land = Land.new()
	land.game = game
	add_child(land)
	_sky()
	gun.chr = Net.roster[Net.my_slot].get("char", 0) if Net.roster[Net.my_slot].size() > 0 else 0
	add_child(cam)
	cam.near = 0.03
	cam.far = 130.0
	cam.current = true
	cam.add_child(gun)
	gun.pick(game.guns[game.gi] if game.guns[game.gi] >= 0 else 0, true)
	_lights()
	fx3 = Fx3.new()
	fx3.v3 = self
	things = Things.new()
	things.v3 = self
	things.game = game
	add_child(things)
	if reg:
		bog = Bog.new()
		bog.v3 = self
		bog.game = game
		add_child(bog)
	if land.no == 10:
		lake3 = Lake3.new()
		lake3.v3 = self
		lake3.game = game
		add_child(lake3)
	film3 = Film3.new()
	film3.v3 = self
	film3.game = game
	add_child(film3)
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/v3/post.gdshader")
	post.material = sm
	cl.add_child(post)
	tags = Tags.new()
	tags.v3 = self
	tags.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(tags)
	yaw = _start_yaw()
	eye = Kit.v3(game.pos, EYE)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Settings.changed.connect(apply)
	apply()
	Sfx.stage = self
	if DisplayServer.get_name() != "headless" and not Dev.has("nowarm"):
		_warm()

## Nạp trước mọi thứ sẽ gặp trong tầng, sau một màn đen, để lúc đang bắn không bị khựng.
func _warm() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 90
	add_child(cl)
	var c := ColorRect.new()
	c.color = Color.BLACK
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cl.add_child(c)
	var l := UI.label("Đang nạp...", 26, UI.DIM)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	c.add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var pen := Node3D.new()
	add_child(pen)
	pen.global_transform = cam.global_transform.translated_local(Vector3(0, -1.4, -4.0))
	var kinds: Array = [0, 0, 0, 0, 0, 0]
	for k in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]:
		kinds.append(k)
	for n in kinds.size():
		var z := Game.ZV.new()
		z.node = Sprite2D.new()
		z.kind = kinds[n]
		z.last = game.pos
		var m := Mob.new()
		pen.add_child(m)
		m.setup(self, z, n)
		m.position = Vector3((n % 6) * 0.7 - 1.8, 0, -float(n / 6))
		z.node.free()
		if n % 4 == 3:
			await get_tree().process_frame
			if not is_inside_tree():
				return
	var f := -cam.global_transform.basis.z
	var at := cam.global_position + f * 3.0
	var was := fx3._marks.size()
	fx3.boom3(at, 0.5)
	fx3.blood(at, -f)
	fx3.gibs(at, -f, 3)
	fx3.wall_hit(at, -f)
	fx3.fire(at, Vector3.UP, 0.3, 0.5, 0.2)
	var held := gun.gi
	for k in 5:
		gun.pick(k, true)
		gun.flash.visible = true
		gun.flash_l.light_energy = 2.0
		await get_tree().process_frame
		if not is_inside_tree():
			return
	gun.pick(held, true)
	gun.flash.visible = false
	gun.flash_l.light_energy = 0.0
	await get_tree().process_frame
	pen.queue_free()
	fx3.wipe(was)
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", 0.0, 0.35)
	tw.tween_callback(cl.queue_free)

func _exit_tree() -> void:
	if Sfx.stage == self:
		Sfx.stage = null
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## Vào tầng thì nhìn về giữa sân chứ không úp mặt vào tường.
func _start_yaw() -> float:
	var mid := Vector2(game.arena.span * 8.0, Arena.H * 8.0)
	if land.no == 5:
		mid = game.arena.boss_at
	elif land.no == 10:
		mid = game.pos + Vector2(100, 0)
	var best := (mid - game.pos).angle()
	var far := -1.0
	for i in 16:      # hướng thoáng nhất, ưu tiên về giữa sân
		var a := i * TAU / 16.0
		var r := land.ray(Kit.v3(game.pos, 1.4), Vector3(cos(a), 0, sin(a)), 30.0)
		var l: float = (30.0 if r.is_empty() else r.t) + 8.0 * cos(angle_difference(a, (mid - game.pos).angle()))
		if l > far:
			far = l
			best = a
	return atan2(-cos(best), -sin(best))

# ---------- Môi trường và ánh sáng ----------
func _sky() -> void:
	var l: Dictionary = land.look
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.006, 0.008) if land.top > 0.0 else l.fog * 0.22
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.50, 0.62) if not reg else Color(0.40, 0.56, 0.44)
	sky = PanoramaSkyMaterial.new()
	sky.panorama = load("res://mat/env.hdr")
	sky.energy_multiplier = 0.05
	var s := Sky.new()
	s.sky_material = sky
	env.sky = s
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.75
	env.tonemap_white = 8.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.25
	env.glow_bloom = 0.0
	env.volumetric_fog_density = l.dens
	env.volumetric_fog_albedo = Color(0.78, 0.84, 0.92) if not reg else Color(0.72, 0.86, 0.70)
	env.volumetric_fog_emission = l.fog
	env.volumetric_fog_emission_energy = 0.10 if land.top > 0.0 else 0.35
	env.volumetric_fog_anisotropy = 0.45
	env.volumetric_fog_length = 42.0 if land.top > 0.0 else 64.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.4
	env.fog_light_color = l.fog * 0.4
	env.fog_density = 0.028 if land.top > 0.0 else 0.014
	env.fog_sky_affect = 1.0
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.6
	env.ssao_power = 1.6
	env.ssao_light_affect = 0.12
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.1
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
	if land.top <= 0.0:
		moon = DirectionalLight3D.new()
		moon.rotation = Vector3(-0.85, 0.7, 0)
		moon.light_color = Color(0.62, 0.76, 1.0) if not reg else Color(0.66, 0.95, 0.80)
		moon.light_energy = 0.34 if land.no != 5 else 0.26
		moon.light_volumetric_fog_energy = 0.25
		moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		moon.directional_shadow_max_distance = 42.0
		add_child(moon)

func _lights() -> void:
	add_child(torch)
	add_child(spill)
	add_child(bounce)
	torch.spot_range = 34.0
	torch.spot_angle = 40.0
	torch.spot_angle_attenuation = 0.3
	torch.spot_attenuation = 0.9
	torch.light_energy = 8.0
	torch.light_specular = 0.45
	torch.light_color = Color(1.0, 0.93, 0.82)
	torch.light_projector = load("res://tex/cookie.png")
	torch.light_size = 0.025
	torch.light_volumetric_fog_energy = 0.4
	torch.shadow_bias = 0.03
	torch.shadow_normal_bias = 0.6
	bounce.omni_range = 7.0
	bounce.omni_attenuation = 1.2
	bounce.light_specular = 0.0
	bounce.light_volumetric_fog_energy = 0.0
	bounce.light_color = Color(0.92, 0.88, 0.80)
	for l: Light3D in [torch, spill]:
		l.light_cull_mask = 0xFFFFF ^ 4
	spill.spot_range = 13.0
	spill.spot_angle = 52.0
	spill.light_energy = 0.5
	spill.light_specular = 0.2
	spill.light_volumetric_fog_energy = 0.0
	spill.light_color = Color(0.85, 0.9, 1.0)

# ---------- Mức đồ họa ----------
static func level() -> int:
	return clampi(int(Dev.num("gfx", Settings.v.gfx)), 0, 3)

func apply() -> void:
	var q := level()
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
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 2048, 4096][q], true)
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 56, 64, 112][q], [40, 48, 64, 96][q])
	RenderingServer.environment_set_volumetric_fog_filter_active(true)
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_HIGH][q], q < 3, 0.5, 2, 50, 300)
	env.volumetric_fog_enabled = q > 0
	env.fog_enabled = q == 0 or land.top <= 0.0
	env.ssao_enabled = q > 0
	env.ssr_enabled = q > 1
	env.ssr_max_steps = 24 if q == 2 else 56
	env.ssil_enabled = q > 2
	env.sdfgi_enabled = q > 2 and land.no != 10
	env.ambient_light_energy = land.look.amb * Settings.v.bright / 100.0
	env.tonemap_exposure = 1.75 * lerpf(1.0, Settings.v.bright / 100.0, 0.6)
	if Dev.has("bright"):
		env.ambient_light_energy = 1.4
	land.shadows = [0, 1, 1, 4][q] if Settings.v.shadow else 0
	land._far_t = 0.0
	torch.shadow_enabled = Settings.v.shadow
	if moon:
		moon.shadow_enabled = Settings.v.shadow and q > 0

func dim(k: float) -> void:
	env.ambient_light_energy = land.look.amb * Settings.v.bright / 100.0 * lerpf(0.35, 1.0, clampf(k, 0.0, 1.0))

## Tự hạ độ phân giải phần 3D khi máy đuối, rồi nâng lại khi dư sức.
func _pace(dt: float) -> void:
	if game.bot or _t < 3.0:
		return
	_pt += dt
	if _pt < 0.8:
		return
	_pt = 0.0
	var vp := get_viewport()
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	var hz := DisplayServer.screen_get_refresh_rate() if Settings.v.vsync else 75.0
	if not hz >= 60.0:
		hz = 60.0
	var goal := 1000.0 / minf(hz, 75.0) * 0.92
	if gpu <= 0.0:
		return
	var top: float = [0.67, 0.85, 1.0, 1.0][level()]
	if Settings.v.dyn:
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
	if not Settings.v.autog or level() == 0:
		return
	_slow = _slow + 0.8 if Engine.get_frames_per_second() < 50.0 and gpu > goal * 1.15 and (_scale < 0.63 or not Settings.v.dyn) else maxf(0.0, _slow - 1.6)
	if _slow > 5.0:
		_slow = -4.0
		Settings.put("gfx", level() - 1)
		game.hud.feed("Đã hạ đồ họa xuống %s cho mượt. Đổi lại trong Esc, Cài đặt" % Settings.GFX[level()], UI.DIM)

# ---------- Hỏi đáp cho các lớp khác ----------
func sink(p: Vector2) -> float:
	return game.arena.sink(p)

func nearest_man(p: Vector2) -> Vector2:
	var best := Vector2.INF
	for a: Actor in game.actors.values():
		if a.state == Sim.NORMAL and a.position.distance_squared_to(p) < best.distance_squared_to(p):
			best = a.position
	return best

func at3(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x / 16.0, h - sink(p), p.y / 16.0)

## Điểm trên màn hình của một chỗ trong sân. Ở sau lưng thì trả về phía mép dưới cho đúng hướng.
func screen(p: Vector2, h := 1.0) -> Vector2:
	var w := at3(p, h)
	var size := get_viewport().get_visible_rect().size
	var l := cam.global_transform.affine_inverse() * w
	if l.z > -0.1:
		var side := Vector2(l.x, absf(l.z) + 0.5).normalized()
		return size * 0.5 + Vector2(side.x, 1.0) * size.length()
	return cam.unproject_position(w)

func shown(w: Vector3) -> bool:
	return not cam.is_position_behind(w)

func kick(at: Vector3, k: float) -> void:
	shake = maxf(shake, k * clampf(1.3 - at.distance_to(eye) / 16.0, 0.0, 1.0))

func sound(n: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	Sfx.at3(n, at, db, pitch)

func pinned() -> bool:
	var me := game.mine()
	return me != null and me.marks & Skills.M_PIN != 0

# ---------- Chuột và hướng nhìn ----------
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = 0.0021 * Settings.v.sens / 100.0 * lerpf(1.0, 0.32 if _scoped() else 0.7, _aimk)
		_look(e.relative * k)
	elif e.is_action_pressed("torch") and _live and not game.puzzle:
		torch_on = not torch_on
		Sfx.play("tick", Vector2.INF, 0.0)

func _look(d: Vector2) -> void:
	yaw -= d.x
	pitch = clampf(pitch - d.y, -1.45, 1.45)
	_turn += d

func aim() -> float:
	return atan2(-cos(yaw), -sin(yaw))

## Đồng đội đang ngồi hay nhảy thì tên và thanh máu theo xuống, theo lên.
func lift(a: Actor) -> float:
	var m: Man = crew.get(a.slot) if "slot" in a else null
	return m.lift() if m else 0.0

## Bật lên và chạm đất.
func hopped() -> void:
	Sfx.at3("step", at3(game.pos, 0.1), Sfx.foot(-17.0), 1.18)

func landed() -> void:
	var wet := reg and game.arena.ground(game.pos) != Arena.DRY
	Sfx.at3("splash" if wet else "step", at3(game.pos, 0.1), Sfx.foot(-20.0 if wet else -14.0), 1.2 if wet else 0.80)
	_foot = 1.2

func rise() -> float:
	return tan(clampf(pitch, -1.4, 1.4))

func move(v: Vector2) -> Vector2:
	return Vector2(v.x * cos(yaw) + v.y * sin(yaw), -v.x * sin(yaw) + v.y * cos(yaw))

## Chỗ dưới đất mà người chơi đang nhìn tới, để ném lựu đạn.
func spot() -> Vector2:
	var r := land.ray(eye, gaze, 26.0)
	var p: Vector3 = eye + gaze * (26.0 if r.is_empty() else float(r.t))
	return Vector2(p.x, p.z) * 16.0

func aiming() -> bool:
	return _live and not game.bot and Input.is_action_pressed("aim") and game.reload_t <= 0.0 and game.guns[game.gi] >= 0

func _scoped() -> bool:
	return game.guns[game.gi] == Items.SNIPER

func scope() -> float:
	return _aimk if _scoped() and not film else 0.0

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_t += dt
	var me := game.mine()
	if me == null:
		return
	_live = game.phase <= Sim.REST and not game.hud.menu_open and game.hud.shop == null and game.story == null and not (game.mire and game.mire.showing())
	if DisplayServer.get_name() != "headless" and not game.bot and not Dev.has("shots"):
		var want := Input.MOUSE_MODE_CAPTURED if _live and get_window().has_focus() else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != want:
			Input.mouse_mode = want
	if game.bot:
		var to := game.aim
		var y := atan2(-cos(to), -sin(to))
		yaw += wrapf(y - yaw, -PI, PI) * minf(1.0, dt * 10.0)
		pitch = lerpf(pitch, atan(game.rise()) if game.zv.size() > 0 else 0.0, minf(1.0, dt * 6.0))
		if Dev.has("yaw"):
			yaw = Dev.num("yaw")
			pitch = Dev.num("pitch")
	_camera(me, dt)
	_hold(me, dt)
	_light(dt)
	_zombies(dt)
	_people(dt)
	_beasts(dt)
	_items(dt)
	_marks()
	land.light_step(dt, eye)
	_pace(dt)
	(post.material as ShaderMaterial).set_shader_parameter("time", _t)

func _camera(me: Actor, dt: float) -> void:
	shake = maxf(maxf(0.0, shake - dt * 9.0), game.shake)
	_punch = _punch.lerp(Vector2.ZERO, minf(1.0, dt * 9.0))
	film = film3.step(dt)
	if film:
		eye = cam.global_position
		gaze = -cam.global_transform.basis.z
		return
	var pos := game.pos
	var a := me
	var third := false
	if me.state == Sim.OUT:
		var alive: Array = game.actors.values().filter(func(x: Actor) -> bool: return x.state != Sim.OUT and x.on)
		if alive.size() > 0:
			a = alive[game.watch % alive.size()]
			pos = a.position
			third = true
	var pace := game.vel.length() / 16.0 if not third else 0.0
	_foot -= pace * dt
	if _foot <= 0.0 and pace > 0.8 and me.state == Sim.NORMAL and game.roll_t <= 0.0 and not game.jumping:
		_foot = 1.55
		var wet := reg and game.arena.ground(pos) != Arena.DRY
		Sfx.at3("splash" if wet else "step", at3(pos, 0.1), Sfx.foot((-25.0 if wet else -20.0) - 9.0 * game.sit_k), randf_range(1.3, 1.6) if wet else randf_range(0.9, 1.08))
	_bob += dt * pace * 1.95
	_dash = lerpf(_dash, 1.0 if game.roll_t > 0.0 else 0.0, minf(1.0, dt * 14.0))
	var down := me.state == Sim.DOWNED
	_fall = move_toward(_fall, 1.0 if down else 0.0, dt * 2.2)
	_low = lerpf(_low, sink(pos), minf(1.0, dt * 8.0))
	var mv := Input.get_vector("left", "right", "up", "down") if _live and not game.bot else Vector2.ZERO
	_roll = lerpf(_roll, -mv.x * 0.014, minf(1.0, dt * 7.0))
	var amp: float = clampf(pace / 4.0, 0.0, 1.2) * Settings.v.bob / 100.0
	if game.jumping:
		amp = 0.0
	_dip = lerpf(_dip, sin(clampf(game.land_t / 0.22, 0.0, 1.0) * PI) * 0.11, minf(1.0, dt * 22.0))
	var h := (game.high() if not down and not third else EYE) - _dip - _low - absf(sin(_bob)) * 0.034 * amp - _dash * 0.62 - smoothstep(0.0, 1.0, _fall) * 1.12
	var s: float = shake * 0.0085 * Settings.v.shake / 100.0
	var rot := Vector3(pitch + _punch.y + randf_range(-1, 1) * s, yaw + _punch.x + randf_range(-1, 1) * s, _roll + cos(_bob) * 0.004 * amp + _fall * 0.32 + _dash * 0.10 * signf(mv.x + 0.001))
	if pinned():
		rot.x = lerpf(rot.x, 0.25, 0.6)
		h -= 0.75
		rot.z += sin(_t * 31.0) * 0.03
	if game.mire and game.mire.mounted():
		var m := lake3.seat()
		cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0) + rot * 0.0), m)
	elif third:
		var back := Basis.from_euler(Vector3(clampf(pitch, -0.9, 0.3), yaw, 0))
		var o := at3(pos, 1.5)
		var d := back * Vector3(0.35, 0.35, 2.6)
		var r := land.ray(o, d.normalized(), d.length())
		cam.global_transform = Transform3D(back, o + d * (1.0 if r.is_empty() else clampf((r.t - 0.25) / d.length(), 0.1, 1.0)))
	else:
		cam.global_transform = Transform3D(Basis.from_euler(rot), Vector3(pos.x / 16.0, h, pos.y / 16.0))
	_aimk = lerpf(_aimk, 1.0 if aiming() else 0.0, minf(1.0, dt * 11.0))
	var zoom: float = [0.74, 0.86, 0.76, 0.26, 0.95][maxi(0, game.guns[game.gi])] if game.guns[game.gi] >= 0 else 1.0
	cam.fov = Settings.v.fov * lerpf(1.0, zoom, _aimk) * (1.0 + _dash * 0.06)
	if Dev.has("fov"):
		cam.fov = Dev.num("fov")
	if Dev.has("soi"):
		_study()
	eye = cam.global_position
	gaze = -cam.global_transform.basis.z
	Sfx.ear = pos

## Soi một vật lúc thử nghiệm: --soi=boss|elite|mob|me|spot|giant|x:z --xa=4 --cao=1.5 --goc=0.5 --nhin=1.2
func _study() -> void:
	var w := Dev.text("soi")
	var at := at3(game.pos)
	var face := 0.0
	if w in ["boss", "elite"]:
		for b: Big in bigs.values():
			at = b.position
			face = b.yaw
	elif w == "mob":
		for m: Mob in mobs.values():
			if Dev.num("loai", m.kind) == m.kind:
				at = m.position
				face = m.yaw
	elif w == "me" and crew.has(Net.my_slot):
		crew[Net.my_slot].visible = true
		face = PI * 0.5 - game.aim
	elif w == "spot":
		at = things.set_[int(Dev.num("so"))].n.position
		face = things.set_[int(Dev.num("so"))].n.rotation.y
	elif w == "giant" and lake3 and lake3.giant:
		at = Kit.v3(lake3.giant._p)
	elif w.contains(":"):
		at = Vector3(float(w.get_slice(":", 0)), 0, float(w.get_slice(":", 1)))
	var a := face + Dev.num("goc")
	var r := Dev.num("xa", 4.0)
	cam.look_at_from_position(at + Vector3(sin(a) * r, Dev.num("cao", 1.5), cos(a) * r), at + Vector3(0, Dev.num("nhin", 1.2), 0))
	cam.fov = Dev.num("fov", 50.0)
	gun.visible = false

## Súng trên tay.
func _hold(me: Actor, dt: float) -> void:
	var g: int = game.guns[game.gi]
	var carry := me.marks & Skills.M_CARRY != 0 and not game.free_hands()
	var show := not film and not Dev.has("soi") and me.state != Sim.OUT and g >= 0 and not carry and not (game.mire and game.mire.mounted()) and not game.healing and game.cast_t <= 0.0 and not pinned() and scope() < 0.75
	if me.state == Sim.DOWNED:
		show = false
	gun.visible = show
	if g >= 0 and g != _held:
		gun.pick(g, _held < 0)
		_held = g
	if gun.visible or _t < 0.5:
		var k := 0.0
		if game.reload_t > 0.0 and g >= 0:
			k = clampf(1.0 - game.reload_t / (Tuning.G_RELOAD[g] * game.slack()), 0.01, 0.99)
		gun.step(dt, 0.0 if game.roll_t > 0.0 else game.vel.length() / 16.0, _turn, k, aiming(), _roll)
	_turn = Vector2.ZERO
	things.hands(me, carry and not film, dt)

func _light(dt: float) -> void:
	var on := torch_on and not film and game.mine().state != Sim.OUT
	torch.visible = on
	spill.visible = on
	bounce.visible = on
	if not on:
		return
	var g := cam.global_transform
	_tq = _tq.slerp(g.basis.get_rotation_quaternion(), minf(1.0, dt * 16.0))
	torch.global_transform = Transform3D(Basis(_tq), g.origin + g.basis * Vector3(0.16, -0.12, -0.05))
	spill.global_transform = Transform3D(Basis(_tq), g.origin + g.basis * Vector3(0.1, 0.05, 0.1))
	var r := land.ray(g.origin, gaze)
	var near: float = 14.0 if r.is_empty() else r.t
	for m: Mob in mobs.values():      # chiếu gần thì đèn dịu bớt, không thì mặt zombie trắng xóa
		var v := m.position + Vector3(0, 1.1, 0) - g.origin
		var l := v.length()
		if l < near and v.dot(gaze) > l * 0.88:
			near = l
	var full := 12.0 if land.look.amb < 0.3 else 8.5
	torch.light_energy = lerpf(torch.light_energy, lerpf(0.75, full, pow(clampf((near - 0.9) / 11.0, 0.0, 1.0), 1.1)), minf(1.0, dt * 7.0))
	var hit := g.origin + gaze * minf(near, 14.0)
	bounce.global_position = bounce.global_position.lerp(hit - gaze * 0.7 + Vector3(0, 0.25, 0), minf(1.0, dt * 14.0))
	bounce.light_energy = 0.5 * clampf(1.6 - near / 12.0, 0.15, 1.0)

# ---------- Zombie ----------
func _zombies(dt: float) -> void:
	for id: int in game.zv:
		if not mobs.has(id):
			var m := Mob.new()
			add_child(m)
			m.setup(self, game.zv[id], id)
			mobs[id] = m
	for id: int in mobs.keys():
		if not game.zv.has(id):
			mobs[id].queue_free()
			mobs.erase(id)
			continue
		mobs[id].tick(dt)
	for m in dead.duplicate():
		m.tick(dt)
		if m.gone > 26.0:
			m.position.y -= dt * 0.25
			if m.gone > 31.0:
				dead.erase(m)
				m.queue_free()

## Gọi trước khi Game bỏ con zombie đi. e là tin "kill" của host.
func killed(id: int, e: Array) -> void:
	if not mobs.has(id):
		return
	var m: Mob = mobs[id]
	mobs.erase(id)
	var h: float = e[5] if e.size() > 5 else 1.0
	var part: int = e[6] if e.size() > 6 else 1
	var at := m.position + Vector3(0, clampf(h, 0.3, 1.7), 0)
	var dir := Vector3(cos(e[3]), 0, sin(e[3]))
	if not m.visible and m.kind == 4:
		m.queue_free()
		return
	fx3.blood(at, dir, 1.3)
	if m.die(e[3], e[4], h, part):
		dead.append(m)
		if dead.size() > [6, 9, 12, 16][level()]:
			dead.pop_front().queue_free()
	else:
		fx3.gibs(at, Vector3.ZERO, 26)
		for i in 5:
			var a := i * TAU / 5.0 + randf()
			var d := Vector3(cos(a), randf_range(-0.6, 0.2), sin(a)).normalized()
			var r := land.ray(at, d, 3.4)
			if not r.is_empty():
				fx3.mark("blood%d" % (randi() % 4), at + d * r.t, r.n, randf_range(0.9, 1.9))
		m.queue_free()

func struck(e: Array) -> void:      # tin "hit": trúng đạn nhưng chưa chết
	var h: float = e[4] if e.size() > 4 else 1.1
	fx3.blood(Vector3(e[2].x / 16.0, h, e[2].y / 16.0), Vector3(cos(e[3]), 0, sin(e[3])), 0.7)

# ---------- Đồng đội ----------
func _people(dt: float) -> void:
	for s: int in game.actors:
		if not crew.has(s):
			var m := Man.new()
			add_child(m)
			m.setup(self, game.actors[s])
			crew[s] = m
	for s: int in crew.keys():
		if not game.actors.has(s) or not is_instance_valid(crew[s].a):
			crew[s].queue_free()
			crew.erase(s)
			continue
		crew[s].tick(dt)

# ---------- Tinh anh và Boss lò ----------
func _beasts(dt: float) -> void:
	for id: int in game.elites:
		if not bigs.has(id):
			var b := Big.new()
			add_child(b)
			b.setup(self, game.elites[id])
			bigs[id] = b
	if game.boss and not bigs.has("boss"):
		var b := Big.new()
		add_child(b)
		b.setup(self, game.boss)
		bigs["boss"] = b
	for id: Variant in bigs.keys():
		var gone: bool = not game.elites.has(id) if id is int else game.boss == null and id is String and id == "boss"
		var b: Big = bigs[id]
		if not is_instance_valid(b.v) or gone:
			b.fall()
			bigs.erase(id)
			continue
		b.tick(dt)

# ---------- Đồ rơi, bẫy, thiết bị ----------
func _items(dt: float) -> void:
	for id: int in game.drops:
		var s: Sprite2D = game.drops[id]
		if not drops.has(id):
			var n := things.drop(s.frame)
			n.position = at3(s.position)
			add_child(n)
			drops[id] = n
		var o: Node3D = drops[id]
		var to := at3(s.position)
		o.position = to if o.position.distance_to(to) > 0.02 else o.position
	for id: int in drops.keys():
		if not game.drops.has(id):
			drops[id].queue_free()
			drops.erase(id)
	for id: int in game.gadgets:
		if not gads.has(id):
			var g := Trap.new()
			g.v3 = self
			g.g = game.gadgets[id]
			add_child(g)
			gads[id] = g
	for id: int in gads.keys():
		if not game.gadgets.has(id) or not is_instance_valid(gads[id].g):
			gads[id].queue_free()
			gads.erase(id)

func load_model(to: Node3D, s := 1.0) -> void:
	things.part(to, game.round_no, s)

func nade_model(to: Node3D) -> Node3D:
	var o: Node3D = load("res://guns/frag.glb").instantiate()
	var h := Node3D.new()
	to.add_child(h)
	h.add_child(o)
	return h

# ---------- Vệt báo trên sàn ----------
static var _plane: PlaneMesh
static var _mk: ShaderMaterial
## size là nửa cạnh (mét). dir là hướng của dải chữ nhật hoặc hình quạt.
func ground_mark(kind: float, p: Vector2, size: Vector2, c: Color, dir := 0.0) -> MeshInstance3D:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2, 2)
		_plane.subdivide_width = 1
		_mk = ShaderMaterial.new()
		_mk.shader = load("res://scripts/v3/mark.gdshader")
		_mk.set_shader_parameter("noise", Geo.tex("noise"))
	var o := MeshInstance3D.new()
	o.mesh = _plane
	o.material_override = _mk
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin = 2.0
	add_child(o)
	o.set_instance_shader_parameter("kind", kind)
	mark_move(o, p, size, dir)
	mark_fill(o, 0.0, c)
	return o

func mark_move(o: MeshInstance3D, p: Vector2, size: Vector2, dir := 0.0) -> void:
	var y := 0.045
	if reg:
		y = maxf(0.06, -sink(p) + 0.05) if game.arena.docks.size() > 0 or game.arena.floats.size() > 0 else 0.06
	o.transform = Transform3D(Basis(Vector3.UP, -dir).scaled_local(Vector3(size.x, 1, size.y)), Vector3(p.x / 16.0, y, p.y / 16.0))
	o.set_instance_shader_parameter("size", size)

func mark_fill(o: MeshInstance3D, k: float, c: Color) -> void:
	o.set_instance_shader_parameter("fill", k)
	o.set_instance_shader_parameter("tint", c)

func _marks() -> void:
	var use: Array = game.warns.list
	while _pool.size() < use.size() + game.warns.waves.size():
		_pool.append(ground_mark(0.0, Vector2.ZERO, Vector2.ONE, Color.WHITE))
	for i in _pool.size():
		var o: MeshInstance3D = _pool[i]
		o.visible = i < use.size() + game.warns.waves.size()
		if not o.visible:
			continue
		if i >= use.size():
			var x: Array = game.warns.waves[i - use.size()]
			o.set_instance_shader_parameter("kind", 3.0)
			mark_move(o, x[0], Vector2(x[1], x[1]) / 16.0 * 1.1)
			mark_fill(o, 0.9, Color(1.0, 0.62, 0.3, 1.0))
			continue
		var w: Array = use[i]
		var k: float = w[4] / w[3]
		var c := Color("ff4a3a") if w[0] < 4 else Color("a8e83c") if w[0] == 4 else Color("e8e4f0") if w[0] == 5 else Color("ffcf4a") if w[0] < 8 else Color("ff8a2a") if w[0] == 11 else Color("ff4a3a")
		if w[6]:
			c = c.lerp(Color.WHITE, 0.65 if fmod(w[4], 0.12) < 0.06 else 0.2)
		c.a = 0.75
		if w[0] == 1 or w[0] == 6:
			o.set_instance_shader_parameter("kind", 1.0)
			mark_move(o, w[1] + w[2] * 0.5, Vector2(w[2].length() * 0.5, 20.0 if w[0] == 1 else 8.0) / 16.0, w[2].angle())
		elif w[0] == 8:
			o.set_instance_shader_parameter("kind", 2.0)
			o.set_instance_shader_parameter("arc", Tuning.REV_SPRAY_ARC)
			mark_move(o, w[1], Vector2.ONE * w[2].length() / 16.0, w[2].angle())
		else:
			o.set_instance_shader_parameter("kind", 0.0)
			mark_move(o, w[1], Vector2.ONE * w[2].x / 16.0)
			if w[0] in [2, 10, 11] and k > 0.35:
				things.falling(w, k)
		mark_fill(o, k, c)
var _pool: Array[MeshInstance3D] = []

## Những đám lửa cháy lâu: vũng lửa của Boss, dầu cháy, zombie bén lửa.
func flames() -> Array:
	var o: Array = []
	for x: Array in game.pools:
		if x[2]:
			_blaze(o, x[0], Tuning.FIRE_RADIUS, clampf(x[1], 0.0, 1.0))
	if game.swamp:
		for f: Array in game.swamp.fires:
			_blaze(o, f[0], f[1], clampf(f[2], 0.0, 1.0) * clampf(f[3] * 5.0, 0.0, 1.0))
	for m: Mob in mobs.values():
		if m.v.burn and m.seen:
			for i in 3:
				o.append([m.position + Vector3(sin(i * 2.1 + m.id) * 0.16, 0.25 + i * 0.42, cos(i * 2.1 + m.id) * 0.16), 0.55, 1.0, fmod(m.id * 0.37 + i * 0.3, 1.0), 0.9])
	things.flames(o)
	if Dev.has("lua"):      # xem thử đám cháy ngay trước mặt
		_blaze(o, game.pos + Vector2(cos(aim()), sin(aim())) * 70.0, 36.0, 1.0)
	return o

func _blaze(o: Array, p: Vector2, r: float, k: float) -> void:
	var n := clampi(int(r * 0.45) + 3, 4, 26)
	for i in n:
		var a := i * 2.4
		var q := p + Vector2(cos(a), sin(a)) * r * 0.92 * sqrt((i + 0.5) / n)
		o.append([at3(q, 0.0), (0.75 + 0.2 * (i % 3)) * k, (1.0 + 0.35 * (i % 4)) * k, fmod(i * 0.37 + p.x * 0.013, 1.0), k])

# ---------- Bắn ----------
func shot(slot: int, p: Vector2, ang: float, g: int, up: float) -> void:
	var mine := slot == Net.my_slot
	var o := at3(p, game.high() if mine else EYE)
	var tip := o
	if mine and not film:
		gun.fire()
		tip = gun.tip()
		var k: Vector2 = [Vector2(0.55, 0.35), Vector2(5.0, 1.4), Vector2(0.36, 0.30), Vector2(4.2, 0.9), Vector2(0.05, 0.05)][g] * (0.62 if _aimk > 0.5 else 1.0)
		if not game.bot:
			pitch = clampf(pitch + deg_to_rad(k.x) * randf_range(0.7, 1.1), -1.45, 1.45)
			yaw += deg_to_rad(k.y) * randf_range(-1, 1)
		_punch.y += deg_to_rad(k.x) * 0.9
		var b := cam.global_transform.basis
		if g != Items.FLAME and g != Items.SNIPER:
			fx3.bit(Fx3.CASE, gun.to_global(Vector3(0.03, 0.03, 0.0)), b * Vector3(randf_range(1.2, 2.0), randf_range(1.2, 2.0), randf_range(-0.2, 0.5)), Vector3(0.006, 0.006, 0.018) if g != Items.SHOTGUN else Vector3(0.012, 0.012, 0.03), Color(0.62, 0.42, 0.14) if g != Items.SHOTGUN else Color(0.5, 0.06, 0.05), 5.0)
			fx3.puff(tip, b * Vector3(0, 0.25, -0.8), 0.05, 0.4, 0.5, Color(0.32, 0.31, 0.30, 0.20))
		if g == Items.SHOTGUN:
			get_tree().create_timer(0.26).timeout.connect(func() -> void: Sfx.play("pump", Vector2.INF, -3.0, 0.02))
		elif g == Items.SNIPER:
			get_tree().create_timer(0.30).timeout.connect(func() -> void: Sfx.play("bolt", Vector2.INF, -3.0, 0.02))
	elif crew.has(slot):
		crew[slot].fire(g)
		tip = crew[slot].tip()
	if g == Items.FLAME:
		var d := Vector3(cos(ang), up, sin(ang)).normalized()
		for i in 3:
			var w := (d + Vector3(randf_range(-0.12, 0.12), randf_range(-0.08, 0.08), randf_range(-0.12, 0.12))) * 17.0
			fx3.fire(tip + d * 0.15 * i, w, 0.55, 0.75, 0.40)
		fx3.puff(tip + d * 3.0, d * 3.0 + Vector3(0, 0.8, 0), 0.4, 1.6, 0.9, Color(0.05, 0.045, 0.04, 0.35))
		return
	var n := 0
	for a in Items.fan(g, ang):
		var d := Vector3(cos(a), up + Items.lift(g, ang, n), sin(a))
		n += 1
		d = d.normalized()
		var r := land.ray(o, d, Tuning.G_REACH[g] / 16.0)
		var far: float = Tuning.G_REACH[g] / 16.0 if r.is_empty() else r.t
		var stop := false
		for m: Mob in mobs.values():        # trúng người nào trước thì tường phía sau không có vết đạn
			var v := m.position + Vector3(0, 1.0, 0) - o
			var t := v.dot(d)
			if t > 0.0 and t < far and (o + d * t).distance_to(m.position + Vector3(0, clampf((o + d * t).y - m.position.y, 0.1, 1.7), 0)) < 0.42 and g != Items.SNIPER:
				far = t
				stop = true
		if not stop and not r.is_empty():
			fx3.wall_hit(o + d * r.t, r.n)
			if n == 1 and randf() < 0.5:
				sound("tink", o + d * r.t, -10.0, 0.85)
		if n % 2 == 1 or g != Items.SHOTGUN:
			fx3.streak(tip, ((o + d * far) - tip).normalized(), far, g)
	if not mine:
		fx3.light(tip, Color(1.0, 0.72, 0.38), 5.0, 8.0, 0.06)
