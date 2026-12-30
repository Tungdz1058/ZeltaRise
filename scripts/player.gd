class_name Player
extends Node3D
## Người chơi góc nhìn thứ nhất.
const WALK := 3.3
const RUNS := 5.3
const EYE := 1.64
var main: Node3D
var world: World
var cam := Camera3D.new()
var gun := Gun.new()
var torch := SpotLight3D.new()
var spill := SpotLight3D.new()
var bounce := OmniLight3D.new()
var torch_on := true
var yaw := PI
var pitch := 0.0
var vel := Vector3.ZERO
var hp := 100.0
var sta := 100.0
var kits := 3
var mags := [30, 8]
var ammo := [120, 24]
var cool := 0.0
var load_t := 0.0
var load_n := 0.0
var heal := 0.0
var dash := 0.0
var dash_dir := Vector3.ZERO
var dash_cd := 0.0
var shake := 0.0
var punch := Vector2.ZERO
var spread := 0.0
var _turn := Vector2.ZERO
var _step := 0.0
var _foot := 0
var _breath := 0.0
var _bob := 0.0
var _roll := 0.0
var _tq := Quaternion.IDENTITY
var _empty := 0.0
var _trig := false
var _sh := 0
var crouch := 0.0
var dead_t := 0.0
var inp := {"move": Vector2.ZERO, "fire": false, "aim": false, "run": false, "crouch": false}

func _ready() -> void:
	cam.fov = 76
	cam.near = 0.03
	cam.far = 90
	add_child(cam)
	cam.add_child(gun)
	world.add_child(torch)
	world.add_child(spill)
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
	torch.shadow_enabled = true
	torch.shadow_bias = 0.03
	torch.shadow_normal_bias = 0.6
	torch.shadow_blur = 1.0
	world.add_child(bounce)          # ánh sáng dội lại từ chỗ đèn chiếu vào
	bounce.omni_range = 7.0
	bounce.omni_attenuation = 1.2
	bounce.light_specular = 0.0
	bounce.light_volumetric_fog_energy = 0.0
	for l: Light3D in [torch, spill]:
		l.light_cull_mask = 0xFFFFF ^ 4
	spill.spot_range = 13.0
	spill.spot_angle = 52.0
	spill.spot_attenuation = 1.0
	spill.light_energy = 0.5
	spill.light_specular = 0.2
	spill.light_volumetric_fog_energy = 0.0
	spill.light_color = Color(0.85, 0.9, 1.0)

func eye() -> Vector3:
	return position + Vector3(0, EYE - crouch * 0.6, 0)

func look(d: Vector2) -> void:
	yaw -= d.x
	pitch = clampf(pitch - d.y, -1.45, 1.45)
	_turn += d

func hurt(n: float, from: Vector3, kick := 2.0) -> void:
	if hp <= 0 or main.over or Dev.has("god"):
		return
	if dash > 0.05:
		return
	hp -= n * main.PAINS[main.lv]
	heal = 0.0
	shake = maxf(shake, kick * 0.5)
	punch += Vector2(randf_range(-0.05, 0.05), 0.04) * kick * 0.6
	_roll += randf_range(-0.05, 0.05) * kick
	main.hud.pain(from)
	Snd.ui("hurt_fort%d" % (randi() % 4), -2.0)
	Snd.ui("hit%d" % (randi() % 3), 0.0, 0.8)
	if hp <= 0:
		hp = 0
		main.lose()

func tick(dt: float) -> void:
	if hp <= 0:
		dead_t += dt
		var k := minf(1.0, dead_t * 1.6)
		cam.position = Vector3(0, lerpf(EYE, 0.22, k * k), 0)
		cam.rotation = Vector3(pitch * (1.0 - k), yaw, k * 1.25)
		gun.position.y -= dt * 1.5
		_light(dt)
		return
	var mv: Vector2 = inp.move.limit_length(1.0)
	var b := Basis(Vector3.UP, yaw)
	var want := b * Vector3(mv.x, 0, mv.y)
	var sprint: bool = inp.run and mv.y < -0.3 and sta > 0.0 and load_t <= 0.0 and not inp.aim and heal <= 0.0 and not inp.fire
	crouch = lerpf(crouch, 1.0 if inp.crouch and not sprint else 0.0, minf(1.0, dt * 10.0))
	var sp := RUNS if sprint else WALK * (0.55 if inp.aim else 0.5 if crouch > 0.5 else 1.0) * (0.45 if heal > 0.0 else 1.0)
	sta = clampf(sta + (-17.0 if sprint else 15.0 if dash_cd <= 0.0 else 0.0) * dt, 0.0, 100.0)
	vel = vel.lerp(want * sp, minf(1.0, dt * 11.0))
	dash -= dt
	dash_cd -= dt
	var v := vel
	if dash > 0.0:
		v = dash_dir * 10.5 * (0.35 + dash / 0.26 * 0.65)
	position = world.slide(position, v * dt, 0.32)
	var pace := Vector2(vel.x, vel.z).length()
	_step -= pace * dt
	if _step <= 0.0 and pace > 0.6:
		_step = 1.75 if sprint else 1.35
		_foot = (_foot + 1) % 6
		Snd.ui("step%d" % _foot, -24.0 if crouch > 0.5 else -15.0 if not sprint else -10.0, randf_range(0.88, 1.06))
		if sprint:
			main.noise(position, 9.0)
	_bob += dt * pace * 1.95
	_guns(dt)
	_heal(dt)
	shake = maxf(0.0, shake - dt * 5.0)
	punch = punch.lerp(Vector2.ZERO, minf(1.0, dt * 9.0))
	_roll = lerpf(_roll, -mv.x * 0.014, minf(1.0, dt * 7.0))
	var amp: float = clampf(pace / 4.0, 0.0, 1.4) * Opt.v.bob
	cam.position = Vector3(0, EYE - crouch * 0.6 - absf(sin(_bob)) * 0.034 * amp - maxf(0.0, dash) * 0.7, 0)
	cam.rotation = Vector3(pitch + punch.y + randf_range(-1, 1) * shake * 0.012, yaw + punch.x + randf_range(-1, 1) * shake * 0.012, _roll + cos(_bob) * 0.004 * amp)
	cam.fov = lerpf(cam.fov, Opt.v.fov * (0.72 if inp.aim and load_t <= 0.0 else 1.07 if sprint else 1.0), minf(1.0, dt * 10.0))
	gun.step(dt, pace if dash <= 0.0 else 0.0, _turn, load_n if load_t > 0.0 else 0.0, sprint, inp.aim, _roll)
	_turn = Vector2.ZERO
	_light(dt)
	_breath -= dt
	if _breath <= 0.0 and (sta < 25.0 or hp < 35.0):
		_breath = 5.0
		Snd.ui("breath", -8.0)
	if hp < 35.0 and not Snd.heart.playing:
		pass

func _light(dt: float) -> void:
	var g := cam.global_transform
	_tq = _tq.slerp(g.basis.get_rotation_quaternion(), minf(1.0, dt * 16.0))
	torch.global_transform = Transform3D(Basis(_tq), g.origin + g.basis * Vector3(0.16, -0.12, -0.05))
	spill.global_transform = Transform3D(Basis(_tq), g.origin + g.basis * Vector3(0.1, 0.05, 0.1))
	# Chiếu gần thì đèn dịu bớt, không thì mặt zombie trắng xóa.
	var r := world.ray(g.origin, -g.basis.z)
	var near: float = 14.0 if r.is_empty() else r.t
	for z: Zed in main.zeds:
		var v := z.position + Vector3(0, 1.1, 0) - g.origin
		var l := v.length()
		if l < near and v.dot(-g.basis.z) > l * 0.88:
			near = l
	torch.light_energy = lerpf(torch.light_energy, lerpf(0.75, 12.0, pow(clampf((near - 0.9) / 11.0, 0.0, 1.0), 1.1)), minf(1.0, dt * 7.0))
	var hit := g.origin - g.basis.z * minf(near, 14.0)
	bounce.global_position = bounce.global_position.lerp(hit + g.basis.z * 0.7 + Vector3(0, 0.25, 0), minf(1.0, dt * 14.0))
	bounce.light_energy = 0.5 * clampf(1.6 - near / 12.0, 0.15, 1.0)
	bounce.light_color = Color(0.92, 0.88, 0.80)
	bounce.visible = torch_on
	torch.visible = torch_on
	spill.visible = torch_on

func try_dash() -> void:
	if dash_cd > 0.0 or sta < 24.0 or hp <= 0:
		return
	sta -= 24.0
	dash = 0.26
	dash_cd = 0.6
	var m: Vector2 = inp.move
	dash_dir = Basis(Vector3.UP, yaw) * Vector3(m.x, 0, m.y).normalized() if m.length() > 0.1 else Basis(Vector3.UP, yaw) * Vector3(0, 0, 1)
	_roll += -m.x * 0.09
	heal = 0.0
	Snd.ui("dash", -6.0)

func reload() -> void:
	var g := gun.gi
	if load_t > 0.0 or mags[g] >= Gun.MAG[g] or ammo[g] <= 0 or hp <= 0:
		return
	load_t = Gun.LOADS[g]
	load_n = 0.0
	heal = 0.0
	if g == 0:
		Snd.ui("reload", -3.0)

func swap(k: int) -> void:
	if k == gun.gi or k < 0 or k > 1:
		return
	load_t = 0.0
	gun.pick(k)
	cool = 0.32
	Snd.ui("swap", -6.0)

func use_kit() -> void:
	if kits > 0 and hp < 100.0 and hp > 0 and heal <= 0.0:
		heal = 1.8
		load_t = 0.0
		Snd.ui("revive", -10.0)

func _heal(dt: float) -> void:
	if heal > 0.0:
		heal -= dt
		if heal <= 0.0:
			kits -= 1
			hp = minf(100.0, hp + 55.0)
			Snd.ui("pickup", -6.0)

func _guns(dt: float) -> void:
	var g := gun.gi
	cool -= dt
	_empty -= dt
	spread = lerpf(spread, 0.0, minf(1.0, dt * 6.0))
	if load_t > 0.0:
		load_t -= dt
		load_n = 1.0 - load_t / Gun.LOADS[g]
		if load_t <= 0.0:
			if g == 0:
				var n: int = mini(Gun.MAG[0] - mags[0], ammo[0])
				mags[0] += n
				ammo[0] -= n
			else:
				mags[1] += 1
				ammo[1] -= 1
				Snd.ui("shell%d" % (randi() % 4), -5.0)
				if mags[1] < Gun.MAG[1] and ammo[1] > 0 and not inp.fire:
					load_t = Gun.LOADS[1]
		elif g == 0 or not inp.fire or mags[1] == 0:
			return
		else:
			load_t = 0.0
	if not inp.fire:
		_trig = false
		return
	if heal > 0.0 or cool > 0.0 or g == 1 and _trig:
		return
	if mags[g] <= 0:
		if _empty <= 0.0 and not _trig:
			Snd.ui("empty", -4.0)
			_empty = 0.3
		_trig = true
		reload()
		return
	_trig = true
	mags[g] -= 1
	cool = Gun.RATE[g]
	gun.fire()
	var k: Vector2 = Gun.KICK[g] * (0.62 if inp.aim else 1.0) * Opt.v.kick
	pitch = clampf(pitch + deg_to_rad(k.x) * randf_range(0.8, 1.2), -1.45, 1.45)
	yaw += deg_to_rad(k.y) * randf_range(-1, 1)
	punch.y += deg_to_rad(k.x) * 0.9
	shake = maxf(shake, 0.35 if g == 0 else 2.6)
	if g == 1:   # Shotgun giật cả người lùi nửa bước
		vel += Basis(Vector3.UP, yaw) * Vector3(0, 0, 1.7)
		get_tree().create_timer(0.26).timeout.connect(func() -> void:
			if hp > 0 and gun.gi == 1:
				Snd.gun("pump", -7.0))
	_sh = (_sh + 1 + randi() % 2) % (5 if g == 0 else 3)
	Snd.gun("ak%d" % _sh if g == 0 else "sg%d" % _sh, -3.5 if g == 0 else 2.0, randf_range(0.985, 1.015))
	main.noise(position, 17.0)
	var base := cam.global_transform
	var n := 1 if g == 0 else 10
	var cone := (0.004 if inp.aim else 0.016 + spread * 0.022 + Vector2(vel.x, vel.z).length() * 0.0035) if g == 0 else (0.030 if inp.aim else 0.044)
	for i in n:
		var a := randf() * TAU
		var r := sqrt(randf()) * cone
		main.bullet(base.origin, (base.basis * Vector3(cos(a) * r, sin(a) * r, -1.0)).normalized(), g, i == 0)
	spread = minf(1.0, spread + (0.16 if g == 0 else 0.6))
