class_name Gun
extends Node3D
## Súng và hai tay trước mặt. Mọi khối đều dựng bằng mã.
const NAMES := ["Súng trường", "Shotgun"]
const MAG := [30, 6]
const DMG := [26.0, 15.0]
const RATE := [0.105, 0.95]
const LOADS := [2.05, 0.55]
const KICK := [Vector2(0.55, 0.35), Vector2(4.2, 1.0)]
var gi := 0
var body: Array[Node3D] = []
var pump: Node3D
var mag: Node3D
var left: Array[Node3D] = []
var flash: MeshInstance3D
var flash_l := OmniLight3D.new()
var _fl := 0.0
var _rec := 0.0
var _rot := 0.0
var _pump := 0.0
var _swap := 0.0
var _load := 0.0        # đang thay đạn: 0..1
var _bob := 0.0
var _lag := Vector2.ZERO
var aim := 0.0
var _run := 0.0

func _ready() -> void:
	body = [_rifle(), _shotgun()]
	for b in body:
		add_child(b)
	flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.34, 0.34)
	flash.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Geo.tex("flash0")
	m.albedo_color = Color(1.6, 1.4, 1.1)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	flash.material_override = m
	flash.visible = false
	add_child(flash)
	flash_l.light_color = Color(1.0, 0.72, 0.38)
	flash_l.omni_range = 11.0
	flash_l.light_energy = 0.0
	add_child(flash_l)
	pick(0, true)

func _put(st: SurfaceTool, x: float, y: float, z: float, s: Vector3, rx := 0.0, bev := 0.004) -> void:
	Geo.block(st, Transform3D(Basis(Vector3.RIGHT, rx), Vector3(x, y, z)), s, bev)

func _pipe(st: SurfaceTool, x: float, y: float, z: float, r: float, l: float, r1 := -1.0, rx := 0.0) -> void:
	Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, rx), Vector3(x, y, z)), r, r if r1 < 0 else r1, l, 14)

func _steel(t := Color(0.62, 0.64, 0.68)) -> StandardMaterial3D:
	var m: StandardMaterial3D = Geo.mat("steel", 0.45, 0.65, Vector3.ONE, t * 0.5).duplicate()
	m.normal_scale = 0.3
	m.metallic = 0.45
	return m

func _rifle() -> Node3D:
	var o := Node3D.new()
	var a := Geo.begin()
	_put(a, 0, 0.012, 0.02, Vector3(0.044, 0.062, 0.27), 0, 0.006)            # thân
	_put(a, 0, 0.052, 0.03, Vector3(0.04, 0.026, 0.24), 0, 0.01)              # nắp trên
	_pipe(a, 0, 0.022, -0.36, 0.0095, 0.36)                                  # nòng
	_pipe(a, 0, 0.022, -0.555, 0.015, 0.075, 0.013)                          # loa che lửa
	_pipe(a, 0, 0.053, -0.24, 0.0105, 0.2)                                   # ống khí
	_put(a, 0, 0.056, -0.47, Vector3(0.012, 0.05, 0.02), 0, 0.003)            # đầu ruồi
	_put(a, 0, 0.034, -0.47, Vector3(0.026, 0.03, 0.034), 0, 0.004)
	_put(a, 0, 0.072, -0.07, Vector3(0.03, 0.02, 0.05), 0, 0.004)             # khe ngắm
	_put(a, 0.026, 0.036, 0.0, Vector3(0.02, 0.01, 0.016), 0, 0.003)          # tay lên đạn
	_put(a, 0.0235, 0.022, 0.0, Vector3(0.004, 0.022, 0.075), 0, 0.001)
	_put(a, 0, -0.042, 0.055, Vector3(0.008, 0.006, 0.07), 0, 0.002)          # vành cò
	_put(a, 0, -0.03, 0.02, Vector3(0.008, 0.03, 0.006), 0, 0.002)
	_put(a, 0, -0.032, 0.057, Vector3(0.006, 0.024, 0.007), 0.25, 0.002)
	for k in 7:
		_put(a, 0, 0.0675, -0.02 + k * 0.022, Vector3(0.03, 0.006, 0.009), 0, 0.002)
	Geo.done(a, _steel(), o, false)
	var w := Geo.begin()
	_put(w, 0, 0.016, -0.2, Vector3(0.05, 0.046, 0.17), 0, 0.012)             # ốp tay
	_put(w, 0, 0.055, -0.22, Vector3(0.036, 0.026, 0.12), 0, 0.01)
	_put(w, 0, -0.018, 0.27, Vector3(0.034, 0.075, 0.24), 0.16, 0.012)        # báng
	_put(w, 0, -0.045, 0.38, Vector3(0.038, 0.125, 0.03), 0.1, 0.01)
	_put(w, 0, -0.066, 0.112, Vector3(0.032, 0.095, 0.042), -0.35, 0.01)      # tay cầm
	Geo.done(w, Geo.mat("stock", 0.6, 0.0, Vector3.ONE * 0.8, Color(0.5, 0.45, 0.42)), o, false)
	mag = Node3D.new()
	o.add_child(mag)
	var g := Geo.begin()
	for k in 5:
		var an := 0.12 + k * 0.1
		_put(g, 0, -0.035 - k * 0.032, -0.052 - k * k * 0.0036, Vector3(0.026, 0.04, 0.062), -an, 0.005)
	Geo.done(g, _steel(Color(0.42, 0.42, 0.45)), mag, false)
	_hand(o, Vector3(0.004, -0.075, 0.118), Vector3(0.13, -0.24, 0.46), false)
	left.append(_hand(o, Vector3(-0.004, -0.022, -0.19), Vector3(-0.26, -0.28, 0.18), true))
	o.set_meta("tip", Vector3(0, 0.022, -0.62))
	o.set_meta("eye", Vector3(0, 0.098, 0))
	return o

func _shotgun() -> Node3D:
	var o := Node3D.new()
	var a := Geo.begin()
	_put(a, 0, 0.012, 0.04, Vector3(0.044, 0.07, 0.22), 0, 0.012)
	_pipe(a, 0, 0.033, -0.33, 0.0135, 0.54)
	_pipe(a, 0, 0.001, -0.29, 0.0125, 0.44)
	_put(a, 0, 0.016, -0.5, Vector3(0.012, 0.034, 0.02), 0, 0.003)
	_pipe(a, 0, 0.052, -0.585, 0.004, 0.01)
	_put(a, 0.0235, 0.018, 0.02, Vector3(0.004, 0.024, 0.08), 0, 0.001)
	_put(a, 0, -0.04, 0.1, Vector3(0.008, 0.006, 0.07), 0, 0.002)
	_put(a, 0, -0.03, 0.1, Vector3(0.006, 0.024, 0.007), 0.25, 0.002)
	Geo.done(a, _steel(Color(0.5, 0.5, 0.54)), o, false)
	var w := Geo.begin()
	_put(w, 0, -0.03, 0.3, Vector3(0.036, 0.085, 0.26), 0.2, 0.014)
	_put(w, 0, -0.062, 0.42, Vector3(0.04, 0.13, 0.03), 0.12, 0.012)
	_put(w, 0, -0.045, 0.165, Vector3(0.034, 0.07, 0.07), 0.55, 0.012)
	Geo.done(w, Geo.mat("stock", 0.6, 0.0, Vector3.ONE * 0.8, Color(0.42, 0.36, 0.34)), o, false)
	pump = Node3D.new()
	o.add_child(pump)
	var p := Geo.begin()
	_put(p, 0, 0.0, -0.27, Vector3(0.05, 0.046, 0.15), 0, 0.016)
	for k in 6:
		_put(p, 0, 0.0, -0.33 + k * 0.024, Vector3(0.054, 0.05, 0.008), 0, 0.012)
	Geo.done(p, Geo.mat("stock", 0.6, 0.0, Vector3.ONE * 0.8, Color(0.42, 0.38, 0.35)), pump, false)
	_hand(o, Vector3(0.004, -0.058, 0.165), Vector3(0.13, -0.25, 0.48), false)
	left.append(_hand(pump, Vector3(-0.004, -0.036, -0.27), Vector3(-0.26, -0.28, 0.12), true))
	o.set_meta("tip", Vector3(0, 0.033, -0.66))
	o.set_meta("eye", Vector3(0, 0.082, 0))
	return o

## Bàn tay đeo găng nắm quanh súng và cẳng tay áo.
func _hand(o: Node3D, at: Vector3, elbow: Vector3, lefty: bool) -> Node3D:
	var n := Node3D.new()
	o.add_child(n)
	var g := Geo.begin()
	var s := -1.0 if lefty else 1.0
	Geo.block(g, Transform3D(Basis(Vector3.BACK, s * 0.3) * Basis(Vector3.RIGHT, 0.15), at + Vector3(0.02 * s, -0.012, 0.008)), Vector3(0.05, 0.05, 0.088), 0.016)
	for k in 4:
		var z := at.z - 0.036 + k * 0.022
		Geo.tube(g, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, 0.0), Vector3(at.x, at.y - 0.016 - absf(k - 1.5) * 0.002, z)), 0.0105, 0.0105, 0.062, 8)
		Geo.tube(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(at.x - 0.033 * s, at.y + 0.002, z)), 0.0098, 0.009, 0.036, 8)
	Geo.tube(g, Transform3D(Basis(Vector3.UP, 0.25 * s), Vector3(at.x + 0.03 * s, at.y + 0.022, at.z - 0.02)), 0.0095, 0.011, 0.062, 8)
	var wrist := at + Vector3(0.024 * s, -0.022, 0.05)
	var v := elbow - wrist
	var bs := Basis.looking_at(-v.normalized())
	Geo.tube(g, Transform3D(bs, wrist + v.normalized() * 0.03), 0.036, 0.03, 0.09, 12)
	Geo.done(g, Geo.mat("glove", 0.75, 0.0, Vector3.ONE * 0.6), n, false)
	var c := Geo.begin()
	Geo.tube(c, Transform3D(bs, wrist + v.normalized() * 0.25), 0.066, 0.041, 0.36, 14)
	Geo.tube(c, Transform3D(bs, wrist + v.normalized() * 0.078), 0.046, 0.046, 0.026, 14)
	Geo.done(c, Geo.mat("cloth", 0.95, 0.0, Vector3.ONE * 1.4, Color(0.4, 0.42, 0.4)), n, false)
	return n

func pick(k: int, now := false) -> void:
	gi = k
	_swap = 0.0 if now else 1.0
	_load = 0.0
	for i in 2:
		body[i].visible = i == k

func fire() -> void:
	_rec = 1.0
	_rot = randf_range(-1, 1)
	_fl = 0.045 if gi == 0 else 0.07
	var m: StandardMaterial3D = flash.material_override
	m.albedo_texture = Geo.tex("flash%d" % (randi() % 3))
	flash.rotation.z = randf() * TAU
	flash.scale = Vector3.ONE * randf_range(0.8, 1.25) * (1.0 if gi == 0 else 1.6)
	if gi == 1:
		_pump = 1.0

func tip() -> Vector3:
	return body[gi].to_global(body[gi].get_meta("tip"))

func step(dt: float, vel: float, turn: Vector2, load_k: float, sprint: bool, want_aim: bool, roll: float) -> void:
	_load = load_k
	aim = lerpf(aim, 1.0 if want_aim and load_k <= 0.0 and not sprint else 0.0, minf(1.0, dt * 11.0))
	_run = lerpf(_run, 1.0 if sprint else 0.0, minf(1.0, dt * 8.0))
	_rec = lerpf(_rec, 0.0, minf(1.0, dt * (13.0 if gi == 0 else 7.0)))
	_swap = maxf(0.0, _swap - dt * 3.2)
	_fl -= dt
	_pump = maxf(0.0, _pump - dt * 1.5)
	_bob += dt * vel * 1.95
	_lag = _lag.lerp(turn.limit_length(0.06), minf(1.0, dt * 9.0))
	var amp := clampf(vel / 4.0, 0.0, 1.3) * (1.0 - aim * 0.8)
	var hip := Vector3(0.15, -0.172, -0.39)
	var sight: Vector3 = Vector3(0, 0, -0.34) - body[gi].get_meta("eye")
	var at := hip.lerp(sight, aim)
	at += Vector3(cos(_bob) * 0.011, -absf(sin(_bob)) * 0.013, 0) * amp
	at += Vector3(sin(Time.get_ticks_msec() * 0.0013) * 0.0018, sin(Time.get_ticks_msec() * 0.0019) * 0.0022, 0) * (1.0 - aim * 0.6)
	at += Vector3(-_lag.x * 0.5, _lag.y * 0.4, 0) * (1.0 - aim * 0.7)
	at += Vector3(0, _rec * (0.006 if gi == 0 else 0.022), _rec * (0.032 if gi == 0 else 0.085))
	at += Vector3(-0.05, -0.05, 0.05) * _run + Vector3(0, -0.28, 0.05) * _swap
	var r := Vector3(_rec * (0.022 if gi == 0 else 0.13) - _swap * 0.9 + _lag.y * 0.8, -_lag.x * 1.3 + _run * 0.75, _rot * _rec * 0.025 - _lag.x * 0.9)
	r.x -= _run * 0.28
	r.z += roll * 0.5
	if load_k > 0.0:
		var k := sin(clampf(load_k, 0, 1) * PI)
		var u := minf(1.0, k * 2.2)
		at += Vector3(-0.03, -0.05, 0.03) * u
		r += Vector3(0.28, 0.22, -0.55) * u if gi == 0 else Vector3(0.35, 0.3, -0.4) * u
	position = at
	rotation = r
	# băng đạn tháo ra rồi lắp vào, tay trái đi theo
	var out := 0.0
	if gi == 0 and load_k > 0.0:
		out = smoothstep(0.12, 0.3, load_k) - smoothstep(0.5, 0.68, load_k)
	mag.position = Vector3(0, -0.34, 0.05) * out
	left[0].position = Vector3(0.0, -0.06, 0.14) * minf(1.0, sin(clampf(load_k, 0, 1) * PI) * 3.0) + Vector3(0, -0.3, 0.05) * out
	var pk := sin(clampf(1.0 - _pump, 0.0, 1.0) * PI) if _pump > 0.0 and _pump < 0.72 else 0.0
	pump.position.z = pk * 0.085
	left[1].position = Vector3(0.02, -0.1, 0.22) * minf(1.0, sin(clampf(load_k, 0, 1) * PI) * 1.4) if gi == 1 and load_k > 0.0 else Vector3.ZERO
	flash.visible = _fl > 0.0
	flash.position = body[gi].get_meta("tip") + Vector3(0, 0, -0.03)
	flash_l.position = flash.position + Vector3(0, 0.05, -0.2)
	flash_l.light_energy = 5.0 if _fl > 0.0 else 0.0
