class_name Lake3
extends Node3D
## Trận The Mireborn bằng hình khối: con quái khổng lồ, tay nó, trụ điện, pháo lửa, rùa, máy xả nước.
var v3: View3
var game: Game
var m: MireView
var _t := 0.0
var giant: Giant
var _coil: Array = []
var _relic: Array = []
var _mount: Array = []
var _cannon := {}
var _shell: Array = []
var _cans: Array = []
var _rubble: Array = []
var _shaft: Node3D
var _drain := {}
var _pool: Array[MeshInstance3D] = []
var _n := 0
var _eyes: Array = []
var _ball: Array[MeshInstance3D] = []
var _tide := -9
var _wave: MeshInstance3D
var _sight: Array[MeshInstance3D] = []

func seat() -> Vector3:
	return Kit.v3(Mire.SEAT, 3.0) + Vector3(0, 0, 0.6)

func _st(r := 0.45) -> SurfaceTool:
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(r, 0, 0))
	return st

func _done(st: SurfaceTool, c: Color, to: Node3D, rust := 0.55) -> MeshInstance3D:
	Geo.uvk = 5.0
	return Geo.done(st, Kit.metal(c, rust), to)

func _at(p: Vector2) -> Node3D:
	var n := Node3D.new()
	n.position = Kit.v3(p)
	add_child(n)
	return n

func _begin() -> void:
	m = game.mire
	var ar := game.arena
	giant = Giant.new()
	giant.v3 = v3
	add_child(giant)
	for p in ar.spots_of(Arena.COIL):
		_coil.append(_tesla(_at(p)))
	for i in 3:
		_relic.append(_pedestal(_at(ar.spots_of(Arena.RELIC)[i]), i))
	var kind := [0, 1, 2, 2]
	for i in 4:
		_mount.append(_socket(_at(ar.spots_of(Arena.MOUNT)[i]), kind[i]))
	_make_cannon()
	for i in 5:
		_shell.append(_turtle())
	for v in ar.wrecks:
		v3.land._fit("covered_car", Kit.v3(v - Vector2(0, 16)), Vector3(4.6, 1.9, 2.3), 0.0 if v.x < 500 else PI)
	for r in ar.wires:
		_wire(r)
	for i in 2:
		var n := _at(ar.cans[i])
		v3.land._fit("metal_jerrycan", Vector3.ZERO, Vector3(0.6, 0.6, 0.5), 0.5 + i, n)
		Kit.omni(n, Vector3(0, 0.8, 0), Color(1.0, 0.55, 0.3), 1.2, 3.5, 1.0)
		_cans.append(n)
	_walls()
	_make_drain(_at(ar.spots_of(Arena.DRAIN)[0]))
	for i in 2:
		var s := SphereMesh.new()
		s.radius = 0.32
		s.height = 0.5
		_eyes.append(Kit.mesh(self, s, Kit.flat(Color(1.0, 0.12, 0.05), 6.0), Transform3D(), false))
	var w := BoxMesh.new()
	w.size = Vector3(1.2, 1.7, 23.0)
	_wave = Kit.mesh(self, w, Kit.flat(Color(0.30, 0.75, 0.30, 0.55), 0.5, 0.1), Transform3D(), false)
	for i in 14:
		var b := SphereMesh.new()
		b.radius = 0.035
		b.height = 0.07
		_sight.append(Kit.mesh(self, b, Kit.flat(Color(1.0, 0.8, 0.35), 4.0), Transform3D(), false))
	_isles()

func _isles() -> void:       # gờ đá quanh ba bệ và mép đường
	var st := Geo.begin()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for q: Rect2 in game.arena.isles:
		for i in 46:
			var u := i / 46.0 * 4.0
			var s := int(u)
			var f := u - s
			var p := q.position
			match s:
				0: p += Vector2(q.size.x * f, 0)
				1: p += Vector2(q.size.x, q.size.y * f)
				2: p += Vector2(q.size.x * (1.0 - f), q.size.y)
				3: p += Vector2(0, q.size.y * (1.0 - f))
			Geo.block(st, Transform3D(Basis(Vector3.UP, r.randf() * 6.0) * Basis(Vector3.RIGHT, r.randf_range(-0.3, 0.3)), Kit.v3(p, -0.18)), Vector3(r.randf_range(0.4, 0.9), 0.6, r.randf_range(0.4, 0.8)), 0.08)
	Geo.done(st, Kit.pbr("concrete_moss", 0.5, Color(0.7, 0.75, 0.65), 0.0, true), self)

func _tesla(n: Node3D) -> Dictionary:
	var st := _st()
	Things.up(st, Vector3(0, 0.3, 0), 0.62, 0.52, 0.6, 22)
	Things.up(st, Vector3(0, 1.8, 0), 0.16, 0.13, 2.6, 16)
	st.set_color(Color(0.9, 0, 0))
	for k in 12:
		Things.up(st, Vector3(0, 0.75 + k * 0.17, 0), 0.34 - k * 0.012, 0.34 - k * 0.012, 0.07, 22)
	for i in 26:
		var a := TAU * i / 26.0
		var b := TAU * (i + 1) / 26.0
		Things.rod(st, Vector3(cos(a) * 0.55, 3.15, sin(a) * 0.55), Vector3(cos(b) * 0.55, 3.15, sin(b) * 0.55), 0.13, 10)
	Things.up(st, Vector3(0, 3.35, 0), 0.10, 0.02, 0.6, 12)
	_done(st, Color(0.42, 0.30, 0.16), n, 0.4)
	return {"n": n, "l": Kit.omni(n, Vector3(0, 3.4, 0.6), Color(0.6, 0.9, 1.0), 0.0, 9.0, 2.0)}

func _part(to: Node3D, k: int) -> void:      # nòng phụ, ống dẫn, kim áp suất
	var st := _st(0.35)
	match k:
		0:
			Geo.tube(st, Transform3D(Basis(Vector3.UP, 0.7)), 0.12, 0.10, 1.0, 20)
			Geo.tube(st, Transform3D(Basis(Vector3.UP, 0.7), Vector3(sin(0.7), 0, cos(0.7)) * -0.42), 0.16, 0.16, 0.14, 20)
		1:
			var p := Vector3(-0.4, 0, 0)
			for i in 10:
				var q := Vector3(-0.4 + (i + 1) * 0.08, sin((i + 1) * 0.63) * 0.18, cos(i * 0.9) * 0.08)
				Things.rod(st, p, q, 0.06, 12)
				p = q
		2:
			Geo.tube(st, Transform3D(), 0.24, 0.24, 0.12, 28)
			Things.rod(st, Vector3(0, -0.24, 0), Vector3(0, -0.42, 0), 0.05, 12)
	_done(st, [Color(0.35, 0.37, 0.40), Color(0.50, 0.32, 0.14), Color(0.55, 0.45, 0.16)][k], to, 0.35)
	if k == 2:
		var c := CylinderMesh.new()
		c.top_radius = 0.20
		c.bottom_radius = 0.20
		c.height = 0.02
		Kit.mesh(to, c, Kit.flat(Color(0.92, 0.90, 0.80), 0.4), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.065)), false)
		var h := BoxMesh.new()
		h.size = Vector3(0.018, 0.16, 0.012)
		Kit.mesh(to, h, Kit.flat(Color(0.9, 0.08, 0.05), 0.8), Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0.03, 0.05, 0.08)), false)

func _pedestal(n: Node3D, k: int) -> Dictionary:
	var st := _st(0.4)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(0.9, 0.9, 0.9), 0.05)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.95, 0)), Vector3(1.05, 0.12, 1.05), 0.03)
	for x: float in [-0.42, 0.42]:
		Geo.block(st, Transform3D(Basis(), Vector3(x, 1.2, -0.3)), Vector3(0.08, 0.5, 0.12), 0.01)
	_done(st, Color(0.30, 0.36, 0.32), n)
	var h := Node3D.new()
	h.position.y = 1.35
	n.add_child(h)
	_part(h, k)
	return {"n": n, "h": h, "l": Kit.omni(n, Vector3(0, 1.9, 0.5), Color("7be0ff"), 1.0, 5.0, 1.5)}

func _socket(n: Node3D, k: int) -> Dictionary:
	var st := _st(0.5)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.35, 0)), Vector3(0.8, 0.7, 0.8), 0.05)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.74, 0)), Vector3(0.6, 0.08, 0.6), 0.02)
	_done(st, Color(0.42, 0.34, 0.14), n)
	var h := Node3D.new()
	h.position.y = 1.0
	h.scale = Vector3.ONE * 0.85
	n.add_child(h)
	_part(h, k)
	return {"n": n, "h": h, "l": Kit.omni(n, Vector3(0, 1.6, 0.4), Color("ffcf5a"), 0.0, 4.5, 1.2)}

func _make_cannon() -> void:
	var n := _at(Arena.ISLE)
	n.position.z = Mire.PIVOT.y / 16.0 + 1.4
	var st := _st(0.45)
	Things.up(st, Vector3(0, 0.35, 0), 1.75, 1.55, 0.7, 30)
	Things.up(st, Vector3(0, 1.1, 0), 0.85, 0.75, 0.9, 26)
	for i in 10:
		var a := TAU * i / 10.0
		Things.up(st, Vector3(cos(a) * 1.55, 0.74, sin(a) * 1.55), 0.07, 0.07, 0.10, 8)
	_done(st, Color(0.30, 0.33, 0.24), n)
	var g := Node3D.new()
	g.position.y = 1.9
	n.add_child(g)
	var s2 := _st(0.4)      # súng: trục z âm là hướng bắn
	Geo.block(s2, Transform3D(Basis(), Vector3(0, 0, 0.3)), Vector3(1.0, 0.75, 1.7), 0.06)
	for x: float in [-0.62, 0.62]:
		Geo.block(s2, Transform3D(Basis(), Vector3(x, -0.15, 0.1)), Vector3(0.18, 1.0, 1.0), 0.04)
	Geo.tube(s2, Transform3D(Basis(), Vector3(0, 0.08, -1.7)), 0.20, 0.24, 2.8, 24)
	Geo.tube(s2, Transform3D(Basis(), Vector3(0, 0.08, -3.15)), 0.32, 0.28, 0.5, 24)
	for q in 7:
		Geo.tube(s2, Transform3D(Basis(), Vector3(0, 0.08, -0.8 - q * 0.30)), 0.30, 0.30, 0.10, 24)
	Geo.tube(s2, Transform3D(Basis(), Vector3(-0.33, 0.42, 0.45)), 0.20, 0.20, 1.1, 20)
	Geo.tube(s2, Transform3D(Basis(), Vector3(0.33, 0.42, 0.45)), 0.20, 0.20, 1.1, 20)
	Geo.block(s2, Transform3D(Basis(), Vector3(0, -0.25, 1.6)), Vector3(0.6, 0.12, 0.7), 0.03)
	_done(s2, Color(0.26, 0.30, 0.22), g)
	Things.bulb(g, Vector3(0, 0.08, -3.42), Color(1.0, 0.55, 0.2), 0.08, 5.0)
	_cannon = {"n": n, "g": g, "l": Kit.omni(n, Vector3(0, 3.0, 0), Color(1.0, 0.8, 0.5), 1.2, 7.0, 1.0)}

func _turtle() -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var body := Node3D.new()
	n.add_child(body)
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 2.0
	dome.radial_segments = 26
	dome.rings = 12
	Kit.mesh(body, dome, Kit.pbr("mossy_rock", 0.7, Color(0.62, 0.60, 0.42), 0.0, true), Transform3D(Basis().scaled(Vector3(1.45, 0.72, 1.65)), Vector3(0, 0.05, 0)))
	var st := Geo.begin()       # gờ mai
	for i in 13:
		var a := i * TAU / 13.0
		Geo.block(st, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.5), Vector3(cos(a) * 1.36, 0.06, sin(a) * 1.56)), Vector3(0.34, 0.12, 0.66), 0.04)
	for x: Array in [[0.0, 0.70, 0.0], [0.0, 0.62, 0.72], [0.0, 0.62, -0.72], [0.66, 0.50, 0.36], [-0.66, 0.50, 0.36], [0.66, 0.50, -0.42], [-0.66, 0.50, -0.42]]:
		Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, -x[0] * 0.8), Vector3(x[0], x[1] + 0.02, x[2])), 0.30, 0.20, 0.14, 6)
	Geo.done(st, Kit.pbr("bark_brown_02", 0.7, Color(0.42, 0.40, 0.28), 0.0, true), body)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://scripts/v3/flesh.gdshader")
	fm.set_shader_parameter("noise", Geo.tex("noise"))
	fm.set_shader_parameter("skin_c", Kit.pic("mossy_rock_diff"))
	fm.set_shader_parameter("skin_n", Kit.pic("mossy_rock_nor_gl"))
	fm.set_shader_parameter("base", Color(0.26, 0.24, 0.16))
	fm.set_shader_parameter("swell", 0.02)
	var hd := SphereMesh.new()
	hd.radius = 0.36
	hd.height = 0.62
	Kit.mesh(body, hd, fm, Transform3D(Basis().scaled(Vector3(0.9, 0.9, 1.4)), Vector3(0, 0.10, 1.85)))
	for x: float in [-0.18, 0.18]:
		Things.bulb(body, Vector3(x, 0.26, 2.12), Color(1.0, 0.25, 0.08), 0.06, 5.0)
	for x: Array in [[1.25, 1.0], [-1.25, 1.0], [1.2, -1.1], [-1.2, -1.1]]:
		Kit.mesh(body, hd, fm, Transform3D(Basis(Vector3.UP, x[0] * x[1] * 0.4).scaled(Vector3(1.5, 0.4, 0.9)), Vector3(x[0] * 1.1, -0.05, x[1])))
	return {"n": n, "b": body}

func _wire(r: Rect2) -> void:
	var st := Geo.begin()
	var w := r.size.x / 16.0
	var l := r.size.y / 16.0
	var c := Kit.v3(r.get_center())
	for k in 2:
		var p := Vector3.INF
		for i in 190:
			var u := i / 190.0
			var a := u * TAU * 11.0
			var q := c + Vector3(-w * 0.25 + k * w * 0.5 + cos(a) * 0.34, 0.36 + sin(a) * 0.34, -l * 0.5 + u * l)
			if p != Vector3.INF:
				Things.rod(st, p, q, 0.009, 4)
				if i % 5 == 0:
					Things.rod(st, q + Vector3(0.03, 0.03, 0), q - Vector3(0.03, 0.03, 0), 0.006, 3)
			p = q
	Geo.done(st, Kit.metal(Color(0.30, 0.28, 0.26), 0.7), self)

func _walls() -> void:       # mảng tường đổ đè lên trụ xoay
	var c := Kit.v3(Arena.RUBBLE)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 34:
		var st := Geo.begin()
		var s := Vector3(r.randf_range(0.5, 1.5), r.randf_range(0.3, 0.9), r.randf_range(0.4, 1.2))
		Geo.block(st, Transform3D(), s, 0.07)
		var h := r.randf_range(0.1, 2.6)
		var o := Geo.done(st, Kit.pbr("factory_brick" if i % 3 == 0 else "concrete_moss", 0.5, Color(0.7, 0.7, 0.66), 0.0, true), self)
		o.transform = Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.7, 0.7), r.randf() * 6.0, r.randf_range(-0.7, 0.7))), c + Vector3(r.randf_range(-1.7, 1.7) * (1.2 - h * 0.25), h, r.randf_range(-2.5, 0.0)))
		_rubble.append([o, o.position, Vector3(r.randf_range(-3, 3), r.randf_range(1, 4), r.randf_range(1.5, 5))])
	_shaft = Node3D.new()
	add_child(_shaft)
	var st := _st(0.55)
	Things.rod(st, Vector3(-1.3, 0, 0), Vector3(1.3, 0, 0), 0.13, 20)
	for x: float in [-1.0, -0.4, 0.4, 1.0]:
		Things.rod(st, Vector3(x - 0.07, 0, 0), Vector3(x + 0.07, 0, 0), 0.21, 20)
	_done(st, Color(0.62, 0.45, 0.08), _shaft, 0.45)
	Kit.omni(_shaft, Vector3(0, 0.8, 0.5), Color("ffcf5a"), 1.2, 4.5, 1.0)

func _make_drain(n: Node3D) -> void:
	var st := _st(0.5)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.6, -0.3)), Vector3(2.2, 1.2, 1.4), 0.06)
	Things.up(st, Vector3(-0.6, 1.8, -0.4), 0.38, 0.38, 1.3, 24)
	Things.up(st, Vector3(0.6, 1.6, -0.4), 0.30, 0.30, 0.9, 24)
	Things.rod(st, Vector3(-0.6, 2.4, -0.4), Vector3(-0.6, 4.6, -0.4), 0.16, 16)
	Things.rod(st, Vector3(1.0, 0.7, 0.3), Vector3(3.4, 0.1, 0.8), 0.28, 20)
	_done(st, Color(0.22, 0.34, 0.34), n)
	var w := Things.wheel(n, Vector3(0, 1.0, 0.62), 0.50, Color(0.62, 0.42, 0.06))
	_drain = {"n": n, "w": w, "l": Kit.omni(n, Vector3(0, 2.0, 1.2), Color("ffcf5a"), 1.0, 6.0, 1.2), "b": Things.bulb(n, Vector3(0.6, 2.12, -0.2), Color("5dff8a"), 0.07)}

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	_t += dt
	if game.mire == null or not game.mire.is_node_ready():
		return
	if m == null:
		_begin()
	_n = 0
	var ar := game.arena
	if ar.tide != _tide:      # mực nước đổi: đào lại lòng hồ
		if _tide != -9:
			v3.land._ground()
		_tide = ar.tide
	var play := game.phase == Sim.PLAY
	var it: MireIntro = game.intro if is_instance_valid(game.intro) and game.intro is MireIntro and not game.intro.over() else null
	_giant(it, dt)
	for i in 2:
		var on: bool = m.coils[i] <= 0.0 and m.part == Mire.ROAD
		_coil[i].l.light_energy = (3.5 + 2.0 * randf()) if on else 0.2
		if on and randf() < dt * 7.0:
			var c: Vector3 = _coil[i].n.position + Vector3(0, 3.2, 0)
			v3.fx3.bolt3(c, c + Vector3(randf_range(-1.6, 1.6), randf_range(-1.2, 0.6), randf_range(-1.6, 1.6)), 0.10)
		if on and m.dive <= 0.0 and play:
			_ring(ar.spots_of(Arena.COIL)[i], 40.0, 0.0, Color(0.5, 0.9, 1.0, 0.45 + 0.2 * sin(_t * 5.0)))
	for i in 3:
		var left: bool = m.steps[i] < Tuning.MB_STEPS and m.part == Mire.ROAD
		_relic[i].h.visible = left
		_relic[i].h.rotation.y += dt * 0.6
		_relic[i].l.light_energy = 2.2 if left and m.dive > 0.0 else 0.8 if left else 0.0
	for i in 4:
		var full: float = m.mounts[i] if m.part == Mire.GUN else 1.0
		_mount[i].n.visible = m.part < Mire.DRY_UP
		_mount[i].h.visible = m.part == Mire.GUN and full >= 1.0
		_mount[i].l.light_energy = 1.8 if m.part == Mire.GUN and full < 1.0 else 0.2
	for i in 2:
		_cans[i].visible = m.part == Mire.ROAD and not m.cans & (1 << i)
	_gun_step(dt)
	_shell_step()
	_wall_step(dt)
	var held := m.part == Mire.DRY_UP and m.sub == Mire.CARRY
	_shaft.visible = held
	_shaft.position = v3.at3(m.shaft, 0.95 if m.team > 0 else 0.22)
	var turn: bool = m.part == Mire.DRY_UP and (m.sub == Mire.TURN or m.sub == Mire.RUN and not m.halted)
	if m.sub == Mire.TURN and m.part == Mire.DRY_UP:
		_drain.w.rotation.z = -game.aux[1] / 255.0 * TAU * 6.0
	elif turn:
		_drain.w.rotation.z -= dt * 4.0
	_drain.b.visible = turn or fmod(_t, 0.6) < 0.3
	_drain.l.light_energy = 2.5 if m.part == Mire.DRY_UP and m.sub >= Mire.CARRY else 0.4
	_drain.l.light_color = Color("ff5a4a") if m.halted and m.part == Mire.DRY_UP else Color("ffcf5a")
	if play and it == null:
		_marks()
	else:
		for e: MeshInstance3D in _eyes:
			e.visible = false
		_wave.visible = false
	for i in range(_n, _pool.size()):
		_pool[i].visible = false
	if v3.land.water:
		(v3.land.water.material_override as ShaderMaterial).set_shader_parameter("swirl", Vector3(85.5, 22.5, 1.0 if m.part == Mire.GUN and m.fury else 0.0))
		(v3.land.water.material_override as ShaderMaterial).set_shader_parameter("wave", 0.10 if m._up > 0.05 or it else 0.05)

func _giant(it: MireIntro, dt: float) -> void:
	var g := giant
	if it:
		var road := it._n < 8 or it._n > 20
		g.up = it._up if not road else 0.0
		g.place(MireIntro.HOME, dt)
		g.bare = 0.0
		g.fury = 1.0 if it._n == 13 else 0.0
		g.flash = 0.0
		g.mouth = 1.0 if it._n in [13, 14] else 0.0
		g.lid = clampf(it._t * 3.0, 0.06, 1.0) if it._n == 12 else 1.0 if it._n > 12 and it._n < 20 else 0.0
		var l := it.look()
		g.eye_to = MireIntro.HOME + Vector2(l.x * 9.0, 130)
		for i in 2:
			var h := it._hands[i]
			g.hand(i, h.visible, h.position, 0.0, true)
		g.sweep(false, Vector2.ZERO, 0.0)
		g.tick(dt)
		return
	g.up = m._up if not m._dead and (game.phase == Sim.PLAY or m._burst >= 0.0) else 0.0
	g.place(m.at, dt)
	g.bare = 1.0 if m.takes > 90 and m.part > Mire.ROAD else 0.0
	g.fury = 1.0 if m.fury else 0.0
	g.flash = m._flash
	g.sick = m.act in [Mire.STUN, Mire.TIRED] or m.part == Mire.BED and m.sub == Mire.DYING
	g.mouth = 1.0 if m.act in [Mire.SPIT, Mire.ARMS] else 0.0
	g.lid = 0.05 if g.sick else 1.0
	var who: Actor = game.actors.get(m.puller)
	g.eye_to = who.position if who else game.pos
	g.dry = m.part == Mire.BED
	for i in 2:
		var s := m._hand[i]
		var h: Array = m.hands[i]
		var high := 0.0
		if h[0] == 1 and h[1] <= 0.42:
			high = clampf(h[1] / 0.3, 0.0, 1.0) * 8.0
		elif h[0] == 1:
			high = 8.0
		var on: bool = h[0] > 0 or m._sinks[i][0] > 0.0
		var at: Vector2 = h[2] if h[0] > 0 else m._sinks[i][1]
		if h[0] == 0 and on:
			high = -(0.5 - m._sinks[i][0]) * 5.0
		g.raise = m.act == Mire.ARMS and m.part != Mire.ROAD and m.wash == 0
		g.hand(i, on and game.phase == Sim.PLAY, at, high, m.part == Mire.ROAD)
	if m.part == Mire.DRY_UP and m.swipe >= 2:
		g.sweep(true, m.swipe_at, 0.9)
	elif m.wash > 0:
		g.sweep(true, Vector2(m.wash_x, 560), 0.9)
	else:
		g.sweep(false, Vector2.ZERO, 0.0)
	g.tick(dt)

func _gun_step(dt: float) -> void:
	var ready := m.part == Mire.GUN and m.sub in [Mire.FIRE, Mire.ASHORE, Mire.SHELLS, Mire.SWEEP]
	_cannon.n.visible = true
	var g: Node3D = _cannon.g
	var to := atan2(-cos(m._angle), -sin(m._angle)) if ready else 0.9
	g.rotation.y = lerp_angle(g.rotation.y, to, minf(1.0, dt * 16.0)) if not m.mounted() else to
	g.rotation.x = 0.0 if ready else -0.22 if m.part < Mire.DRY_UP else -0.5
	var rec := clampf((m.reload - 0.5) * 2.0, 0.0, 1.0) if ready else 0.0
	g.position = Vector3(0, 1.9, 0) + Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)) * rec * 0.5
	_cannon.l.light_energy = 1.6 if ready else 0.4
	if (m.part > Mire.GUN or m.part == Mire.GUN and m.sub == Mire.BROKEN) and randf() < dt * 6.0:
		v3.fx3.puff(_cannon.n.position + Vector3(randf_range(-0.5, 0.5), 2.0, 0), Vector3(0, 1.2, 0), 0.4, 1.8, 2.0, Color(0.05, 0.05, 0.05, 0.6))
	var aim := m.mounted()
	for i in _sight.size():
		_sight[i].visible = aim
		if aim:
			var d := Vector2.from_angle(m._angle)
			_sight[i].position = Kit.v3(Mire.PIVOT + d * (80.0 + i * 22.0), 2.0 - i * 0.12)
			_sight[i].material_override = Kit.flat(Color(1.0, 0.8, 0.35) if m.reload <= 0.0 and m.ammo > 0 and m.jam <= 0.0 else Color(1.0, 0.25, 0.2), 4.0)
	while _ball.size() < m._shots.size():
		var s := SphereMesh.new()
		s.radius = 0.3
		s.height = 0.6
		_ball.append(Kit.mesh(self, s, Kit.flat(Color(1.0, 0.75, 0.35), 8.0), Transform3D(), false))
	for i in _ball.size():
		_ball[i].visible = i < m._shots.size()
		if i < m._shots.size():
			var x: Array = m._shots[i]
			var k: float = clampf(x[3] / x[2], 0.0, 1.0)
			_ball[i].position = Kit.v3((x[0] as Vector2).lerp(x[1], k), lerpf(2.0, 0.6, k) + sin(k * PI) * 1.6)
			v3.fx3.fire(_ball[i].position, Vector3.ZERO, 0.8, 0.9, 0.3)

func _shell_step() -> void:
	for i in 5:
		var s: Dictionary = _shell[i]
		var n: Node3D = s.n
		var b: Node3D = s.b
		if m.part == Mire.BED:
			n.visible = i < 4
			if i < 4:
				n.position = v3.at3(Mire.COVERS[i], 0.15)
				n.scale = Vector3(1, 1.7, 1)
				b.rotation = Vector3(0, i * 1.4, 0)
			continue
		n.scale = Vector3.ONE
		n.visible = i < m.turtles.size() and m.turtles[i][1] != Mire.GONE
		if not n.visible:
			continue
		var t: Array = m.turtles[i]
		var to := Kit.v3(t[0], 0.0)
		var flip: bool = t[1] == Mire.FLIP
		if flip:      # lật ngửa thành cái bè: bụng phẳng ở trên, ngang tầm chân người đứng
			b.rotation = Vector3(PI, 0, sin(_t * 1.6 + i) * 0.03)
			to.y = 0.16 - (1.0 - t[2]) * 0.45 + sin(_t * 2.2 + i) * 0.03
		else:
			var d: Vector2 = game.pos - t[0]
			b.rotation = Vector3(0, atan2(d.x, d.y), 0)
			to.y = 0.0 + sin(_t * 2.2 + i) * 0.05
		n.position = to if n.position.distance_to(to) > 4.0 else n.position.lerp(to, 0.3)

func _wall_step(dt: float) -> void:
	var cracked: bool = m.part == Mire.DRY_UP and m.wall < Tuning.MB_WALL[clampi(game.online() - 1, 0, 3)]
	for i in _rubble.size():
		var r: Array = _rubble[i]
		var o: MeshInstance3D = r[0]
		if m._gone:
			if o.position.y > -0.5:
				r[2].y -= 9.8 * dt
				o.position += r[2] * dt
				o.rotation += Vector3(2.0, 1.0, 0.5) * dt
			else:
				o.visible = false
		elif cracked and i % 3 == 0:
			o.position = r[1] + Vector3(0, -0.25, 0.35)

func _ring(p: Vector2, r: float, k: float, c: Color) -> void:
	if _n >= _pool.size():
		_pool.append(v3.ground_mark(0.0, p, Vector2.ONE, c))
	var o := _pool[_n]
	_n += 1
	o.visible = true
	o.set_instance_shader_parameter("kind", 0.0)
	v3.mark_move(o, p, Vector2.ONE * r / 16.0)
	v3.mark_fill(o, k, c)

func _marks() -> void:
	var on := 0
	for b: Array in m._bubbles:       # chỗ sủi bọt, chỗ thật có hai mắt đỏ dưới nước
		_ring(b[0], 74.0 if b[1] else 48.0, 0.0, Color(0.6, 1.0, 0.7, 0.35))
		for k in 3:
			var q: Vector2 = b[0] + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (50.0 if b[1] else 30.0)
			v3.fx3.puff(Kit.v3(q, 0.1), Vector3(0, 1.4 if b[1] else 0.8, 0), 0.25, 1.1 if b[1] else 0.7, 0.6, Color(0.35, 0.50, 0.32, 0.5))
		if b[1]:
			for i in 2:
				_eyes[i].position = Kit.v3(b[0] + Vector2(-16 + 32 * i, 0), 0.12)
			on = 2
	for i in 2:
		_eyes[i].visible = i < on
	for h: Array in m.hands:
		if h[0] == 1:
			_ring(h[2], 26.0, clampf(1.0 - h[1] / 1.2, 0.0, 1.0), Color(1.0, 0.35, 0.25, 0.9))
	if m.part == Mire.ROAD and m.dive > 0.0 and m.dive <= 5.0:
		for r: Rect2 in game.arena.isles:
			_ring(r.get_center(), 60.0, 1.0 - m.dive / 5.0, Color(1.0, 0.35, 0.25, 0.8))
	if m.part == Mire.GUN:
		for t: Array in m.turtles:
			if t[1] == Mire.FLIP:
				_ring(t[0], 30.0, t[2], Color(1.0, 0.82, 0.35, 0.7) if t[2] > 0.3 else Color(1.0, 0.35, 0.3, 0.9))
	if m.part == Mire.BED:
		var r: float = Tuning.MB_SAFE_R[clampi(game.online() - 1, 0, 3)]
		for k in 2:
			var c: Vector2 = [m.safe, m.safe_next][k]
			if c != Vector2.ZERO:
				_ring(c, r, 1.0 if k == 0 else 0.0, Color(1.0, 0.95, 0.66, 0.9 if k == 0 or fmod(_t, 0.3) < 0.15 else 0.35))
	for x: Array in m._tele:      # dải đất sắp bị quét
		if _n >= _pool.size():
			_pool.append(v3.ground_mark(0.0, Vector2.ZERO, Vector2.ONE, Color.WHITE))
		var o := _pool[_n]
		_n += 1
		o.visible = true
		var a := Vector2(Arena.ISLE.x + 20.0 * x[1], x[0])
		var b := Vector2(Arena.COAST[1 if x[1] > 0 else 0], x[0])
		o.set_instance_shader_parameter("kind", 1.0)
		v3.mark_move(o, (a + b) * 0.5, Vector2(absf(b.x - a.x) * 0.5, 40.0) / 16.0, 0.0 if x[1] > 0 else PI)
		v3.mark_fill(o, x[3] / x[2], Color(1.0, 0.32, 0.25, 0.85))
	_wave.visible = m.wash > 0
	if m.wash > 0:
		var d := 1.0 if m.wash == 1 else -1.0
		_wave.position = Vector3(m.wash_x / 16.0 + d * 1.0, 0.5, 24.0)
		for i in 5:
			v3.fx3.puff(Vector3(m.wash_x / 16.0 + d * randf_range(1.0, 2.2), randf_range(0.2, 1.4), randf_range(13.0, 35.0)), Vector3(d * 3.0, 1.6, 0), 0.4, 1.5, 0.6, Color(0.40, 0.62, 0.36, 0.55))
