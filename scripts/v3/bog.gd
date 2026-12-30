class_name Bog
extends Node3D
## Khu vực 2: khí độc, thuyền, ổ sinh sản, thùng dầu, cửa sập, rễ, cây cối quanh đầm. Đọc trạng thái từ Swamp.
var v3: View3
var game: Game
var sw: Swamp
var _t := 0.0
var _map: SubViewport
var _spr: Sprite2D
var _veil: MeshInstance3D
var _boat: Node3D
var _boat_l: OmniLight3D
var _nests: Array = []
var _gates: Array = []
var _props := {}
var _pool: Array[MeshInstance3D] = []
var _roots: Array[MeshInstance3D] = []
var _n := 0

func _begin() -> void:
	sw = game.swamp
	_gas()
	_trees()
	var ar := game.arena
	if ar.docks.size() > 0:
		_raft()
	for at in ar.nests:
		_nest(at)
	for i in ar.hatches.size():
		_gate(ar.hatches[i][0])
	if v3.land.no == 9:
		for k in sw.live.size():
			_cable(ar.spots_of(Arena.PYLON)[sw.live[k]], sw.live[k])

## Bản đồ khí vẽ bằng chính shader 2D ở khung phụ, rồi phủ lên cả không gian.
func _gas() -> void:
	_map = SubViewport.new()
	_map.size = Vector2i(448, 176)
	_map.transparent_bg = true
	_map.disable_3d = true
	_map.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_map)
	_spr = Sprite2D.new()
	_spr.texture = sw._gas.texture
	_spr.centered = false
	_spr.material = sw._gas.material
	_spr.scale = Vector2(448, 176)
	_map.add_child(_spr)
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/v3/gas.gdshader")
	m.set_shader_parameter("map", _map.get_texture())
	m.set_shader_parameter("noise", Geo.tex("noise"))
	m.render_priority = 10
	_veil = Kit.mesh(self, q, m, Transform3D(), false)
	_veil.custom_aabb = AABB(Vector3(-500, -500, -500), Vector3(1000, 1000, 1000))
	_veil.ignore_occlusion_culling = true

func _trees() -> void:
	var L := v3.land
	if L.top > 0.0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = 91 + L.no
	var w := game.arena.span
	var near: Array[Transform3D] = []
	var stag: Array[Transform3D] = []
	var bush: Array[Transform3D] = []
	for i in 70 if L.no != 10 else 110:
		var side := r.randi() % 4
		var p := Vector3(r.randf_range(-12, w + 12), -0.3, -r.randf_range(1.0, 12.0))
		if side == 1:
			p.z = Arena.H + r.randf_range(0.0, 11.0)
		elif side == 2:
			p = Vector3(-r.randf_range(1.0, 12.0), -0.3, r.randf_range(-8, Arena.H + 8))
		elif side == 3:
			p = Vector3(w + r.randf_range(0.5, 12.0), -0.3, r.randf_range(-8, Arena.H + 8))
		p.y = L.rise - 0.6 if L.no in [8, 10] else 0.0
		var k := r.randf_range(0.8, 1.5)
		(near if i % 3 else stag).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * k), p))
	for k in 4:
		var some: Array[Transform3D] = []
		for i in range(k, near.size(), 4):
			some.append(near[i])
		for i in range(k, stag.size(), 4):
			some.append(stag[i])
		_wood(k, some)
	var grass: Array[Transform3D] = []
	var fern: Array[Transform3D] = []
	var weed: Array[Transform3D] = []
	var dead: Array[Transform3D] = []
	for i in 900 if L.no != 10 else 700:      # cỏ, dương xỉ mọc sát mép tường, mép nước
		var p := Vector3(r.randf_range(2, w - 2), 0, r.randf_range(2, Arena.H - 2))
		var c := L.i(int(p.x), int(p.z))
		if game.arena.grid[c] != Arena.FLOOR:
			continue
		var m := game.arena.mire[c]
		var edge := false
		for o: int in [1, -1, Arena.W, -Arena.W]:
			edge = edge or game.arena.grid[c + o] == Arena.WALL or game.arena.mire[c + o] != m
		if not edge and r.randf() > (0.35 if L.no == 8 else 0.06) or L.no == 10 and p.z > 19.0 and p.z < 27.0 and p.x < 60.0:
			continue
		if game.arena.lift.grow(20).has_point(Vector2(p.x, p.z) * 16.0) or game.arena.entry.grow(20).has_point(Vector2(p.x, p.z) * 16.0):
			continue
		p.y = -L.dip(p.x, p.z) - 0.02
		if m == Arena.WATER:
			continue
		var t := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.35)), p)
		[grass, grass, grass, fern, fern, weed, dead][r.randi() % 7].append(t)
	_plant("grass_medium_02", grass, 0.55)
	_plant("fern_02", fern, 0.6)
	_plant("weed_plant_02", weed, 0.42)
	_plant("dry_branches_medium_01", dead, 0.35)

## Cây chết: thân vặn, cành trơ trụi, rễ xòe. Bốn dáng, mỗi dáng một lượt vẽ.
func _wood(k: int, at: Array[Transform3D]) -> void:
	if at.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 40 + k
	var st := Geo.begin()
	_branch(st, r, Vector3(0, -0.4, 0), Vector3(r.randf_range(-0.12, 0.12), 1, r.randf_range(-0.12, 0.12)).normalized(), r.randf_range(0.26, 0.40), 0, 8)
	for i in 6:
		var a := i * TAU / 6.0 + r.randf()
		var p := Vector3(cos(a) * 0.2, 0.35, sin(a) * 0.2)
		var d := Vector3(cos(a), -0.15, sin(a))
		var w := 0.13
		for q in 4:
			d = (d + Vector3(r.randf_range(-0.4, 0.4), -0.22, r.randf_range(-0.4, 0.4))).normalized()
			Geo.tube(st, Transform3D(Basis.looking_at(d, Vector3.UP), p + d * 0.22), w, w * 0.7, 0.5, 6, false)
			p += d * 0.44
			w *= 0.7
	st.index()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = Kit.pbr("bark_brown_02", 0.8, Color(0.40, 0.40, 0.34))
	add_child(o)

func _branch(st: SurfaceTool, r: RandomNumberGenerator, p: Vector3, d: Vector3, w: float, depth: int, left: int) -> void:
	var l := 1.05 if depth == 0 else 0.62
	for i in left:
		var e := (d + Vector3(r.randf_range(-0.30, 0.30), r.randf_range(-0.04, 0.16), r.randf_range(-0.30, 0.30)) * (1.0 if depth == 0 else 1.5)).normalized()
		var q := p + e * l
		Geo.tube(st, Transform3D(Basis.looking_at(e, Vector3.UP if absf(e.y) < 0.95 else Vector3.RIGHT), (p + q) * 0.5), w * 0.84, w, l * 1.06, 8 if depth == 0 else 5, false)
		p = q
		d = e
		w *= 0.84
		if depth < 2 and i > (1 if depth == 0 else 0) and r.randf() < 0.85:
			var a := r.randf() * TAU
			_branch(st, r, p, (d * 0.45 + Vector3(cos(a), r.randf_range(0.0, 0.5), sin(a))).normalized(), w * 0.62, depth + 1, 5 - depth)

func _plant(n: String, at: Array[Transform3D], tall: float) -> void:
	if at.is_empty():
		return
	var o := Kit.scene(n)
	var bb := AABB()
	var first := true
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		var b := m.transform * m.mesh.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	o.free()
	var s := tall / maxf(0.01, bb.size.y)
	var parts := {}      # chia theo ô vuông để phần khuất và phần xa không phải vẽ
	var z := 12.0 if tall < 2.0 else 24.0
	for t in at:
		var key := Vector2i(floori(t.origin.x / z), floori(t.origin.z / z))
		if not parts.has(key):
			var l: Array[Transform3D] = []
			parts[key] = l
		parts[key].append(Transform3D(t.basis * s, t.origin))
	for key: Vector2i in parts:
		Kit.many(self, n, "", parts[key], Vector3(-bb.get_center().x, -bb.position.y, -bb.get_center().z), tall > 2.0, 24.0 if tall < 2.0 else 0.0)

# ---------- Thuyền ----------
func _raft() -> void:
	_boat = Node3D.new()
	add_child(_boat)
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(0.55, 0, 0))
	for z: float in [-1.15, 1.15]:      # hai phao thép
		Geo.tube(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -0.10, z)), 0.42, 0.42, 6.0, 22)
		Geo.tube(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.25, -0.10, z)), 0.40, 0.12, 0.55, 22)
		Geo.tube(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(3.25, -0.10, z)), 0.40, 0.12, 0.55, 22)
	for x in 7:
		Geo.block(st, Transform3D(Basis(), Vector3(-2.85 + x * 0.95, 0.20, 0)), Vector3(0.12, 0.12, 3.1), 0.01)
	st.set_color(Color(0.35, 0, 0))
	for z: float in [-1.62, 1.62]:      # lan can thấp
		for x in 5:
			Things.rod(st, Vector3(-2.8 + x * 1.4, 0.3, z), Vector3(-2.8 + x * 1.4, 0.92, z), 0.025, 8)
		Things.rod(st, Vector3(-2.8, 0.92, z), Vector3(2.8, 0.92, z), 0.028, 8)
		Things.rod(st, Vector3(-2.8, 0.62, z), Vector3(2.8, 0.62, z), 0.018, 8)
	Geo.block(st, Transform3D(Basis(), Vector3(-2.35, 0.68, 0.0)), Vector3(0.75, 0.75, 0.9), 0.05)
	Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-2.45, 1.35, 0.2)), 0.07, 0.07, 0.75, 14)
	Things.rod(st, Vector3(2.7, 0.3, 0.0), Vector3(2.7, 2.5, 0.0), 0.04, 10)
	Things.rod(st, Vector3(2.7, 2.5, 0.0), Vector3(2.3, 2.6, 0.0), 0.03, 8)
	Geo.uvk = 5.0
	Geo.done(st, Kit.metal(Color(0.36, 0.30, 0.14), 0.62), _boat)
	var wd := Geo.begin()
	for i in 15:
		Geo.block(wd, Transform3D(Basis(Vector3.UP, randf_range(-0.01, 0.01)), Vector3(-2.95 + i * 0.42, 0.30, 0)), Vector3(0.395, 0.055, 3.25), 0.008)
	Geo.done(wd, Kit.pbr("old_planks_02", 0.35, Color(0.62, 0.58, 0.50), 0.0, true), _boat)
	v3.land._fit("lifebuoy", Vector3(2.1, 0.45, 1.70), Vector3(0.7, 0.7, 0.2), 0.0, _boat)
	v3.land._fit("Barrel_01", Vector3(-2.3, 0.33, -1.1), Vector3(0.6, 0.85, 0.6), 0.0, _boat)
	v3.land._fit("hanging_industrial_lamp", Vector3(2.3, 2.15, 0), Vector3(0.35, 0.45, 0.35), 0.0, _boat)
	_boat_l = Kit.omni(_boat, Vector3(2.2, 2.05, 0), Color(1.0, 0.86, 0.6), 3.0, 9.0, 1.5)

func _gate(cells: Array) -> void:
	var a := Vector2(1e9, 1e9)
	var b := Vector2.ZERO
	for c: int in cells:
		var p := Vector2(c % Arena.W, c / Arena.W)
		a = a.min(p)
		b = b.max(p + Vector2.ONE)
	var n := Node3D.new()
	add_child(n)
	var size := b - a
	n.position = Vector3((a.x + b.x) * 0.5, 0, (a.y + b.y) * 0.5)
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(0.45, 0, 0))
	var dam := size.y > size.x
	var h := 3.2 if not dam else 4.0
	var across := size.y if dam else size.x
	var turn := Basis(Vector3.UP, PI * 0.5) if dam else Basis()
	Geo.block(st, Transform3D(turn, Vector3(0, h * 0.5 - 0.6, 0)), Vector3(across, h, 0.20 if not dam else 0.5), 0.03)
	st.set_color(Color(0.75, 0, 0))
	for i in int(h / 0.45):
		for s: float in [-1.0, 1.0]:
			Geo.block(st, Transform3D(turn, turn * Vector3(0, -0.4 + i * 0.45, s * (0.12 if not dam else 0.28))), Vector3(across * 0.98, 0.10, 0.06), 0.01)
	Geo.uvk = 5.0
	var m := Geo.done(st, Kit.metal(Color(0.24, 0.34, 0.30), 0.66), n)
	_gates.append([m, h])

func _nest(at: Vector2) -> void:
	var n := Node3D.new()
	n.position = v3.at3(at)
	add_child(n)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/v3/flesh.gdshader")
	m.set_shader_parameter("noise", Geo.tex("noise"))
	m.set_shader_parameter("skin_c", Kit.pic("mossy_rock_diff"))
	m.set_shader_parameter("skin_n", Kit.pic("mossy_rock_nor_gl"))
	m.set_shader_parameter("base", Color(0.34, 0.17, 0.13))
	m.set_shader_parameter("vein", Color(0.42, 0.62, 0.16))
	var g := Node3D.new()
	n.add_child(g)
	var egg := SphereMesh.new()
	egg.radius = 0.5
	egg.height = 1.0
	egg.radial_segments = 28
	egg.rings = 14
	for x: Array in [[0.0, 0.75, 0.0, 1.9, 2.5], [0.75, 0.38, 0.35, 1.0, 1.25], [-0.72, 0.42, 0.28, 1.1, 1.35], [0.25, 0.32, 0.85, 0.85, 0.95], [-0.35, 0.34, -0.72, 0.95, 1.1], [0.62, 0.30, -0.55, 0.8, 0.95]]:
		Kit.mesh(g, egg, m, Transform3D(Basis().scaled(Vector3(x[3], x[4], x[3])), Vector3(x[0], x[1], x[2])))
	v3.land._fit("root_cluster_02", Vector3(0, -0.15, 0), Vector3(3.6, 0.9, 3.6), 0.6, n)
	var shell := Node3D.new()
	n.add_child(shell)
	var st := Geo.begin()
	for i in 9:      # các tấm vỏ khép lại
		var a := i * TAU / 9.0
		for k in 4:
			var y := 0.25 + k * 0.62
			var r := 1.25 * cos((y - 0.6) * 0.62)
			Geo.block(st, Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, (y - 0.6) * 0.5), Vector3(cos(a) * r, y, sin(a) * r)), Vector3(0.80, 0.68, 0.10), 0.04)
	Geo.done(st, Kit.pbr("bark_brown_02", 0.6, Color(0.45, 0.36, 0.24), 0.0, true), shell)
	var l := Kit.omni(n, Vector3(0, 1.4, 1.3), Color(0.6, 1.0, 0.3), 1.6, 7.0, 1.6)
	_nests.append({"n": n, "g": g, "m": m, "shell": shell, "l": l, "k": 0.0})

func _cable(at: Vector2, k: int) -> void:
	var st := Geo.begin()
	for i in 3:
		var d := Vector2.from_angle(k * 1.7 + i * 2.1)
		var p := at + d * 12.0
		for n in 7:
			var q := p + d.rotated(sin(n * 1.3 + i) * 0.5) * 15.0
			if not game.arena.is_solid(q.x, q.y):
				Things.rod(st, v3.at3(p, 0.03), v3.at3(q, 0.03), 0.028, 6)
			p = q
	Geo.done(st, Kit.flat(Color(0.02, 0.02, 0.018), 0.0, 0.6), self)

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	_t += dt
	if game.swamp == null or not game.swamp.is_node_ready():
		return
	if sw == null:
		_begin()
	_n = 0
	var ar := game.arena
	_veil.visible = sw._gas.visible
	if _veil.visible:
		var m: ShaderMaterial = _veil.material_override
		var storm := game.mire != null
		m.set_shader_parameter("tall", 4.5 if ar.murk or sw._fog > 0.1 else 2.3)
		m.set_shader_parameter("power", 0.42 if ar.murk else 0.75 if storm else 0.60)
		m.set_shader_parameter("light", 0.20 if ar.murk else 0.55 if storm else 0.38)
	if v3.land.water:
		var lv := sw._level
		v3.land.water.position.y = lerpf(-0.72, -0.10, lv)
		v3.land.water.visible = lv > 0.02 or ar.flood
	if _boat:
		_boat.position = Kit.v3(ar.gen_at, 0.02 + sin(_t * 1.3) * 0.02 * sw._level)
		_boat.rotation = Vector3(sin(_t * 1.1) * 0.010, 0, sin(_t * 0.8) * 0.008)
		if game.gen.frac < 0.5 and randf() < dt * 6.0:
			v3.fx3.puff(_boat.position + Vector3(-2.4, 1.6, 0), Vector3(0, 1.0, 0), 0.3, 1.4, 1.8, Color(0.06, 0.06, 0.06, 0.6))
		if sw.sail != 0.0 and randf() < dt * 14.0:      # bọt nước sau đuôi
			v3.fx3.puff(_boat.position + Vector3(-3.3, 0.0, randf_range(-1.2, 1.2)), Vector3(-0.8, 0.3, 0), 0.2, 0.9, 0.8, Color(0.35, 0.42, 0.30, 0.4))
	for k in _gates.size():
		var g: Array = _gates[k]
		var s: float = sw._gates[k].shut if k < sw._gates.size() else 0.0
		g[0].position.y = -(1.0 - s) * (g[1] + 0.3)
		g[0].visible = s > 0.01
	_nest_step(dt)
	_prop_step()
	for h: Array in sw.hisses:
		if randf() < 0.6:
			v3.fx3.puff(v3.at3(h[0], 0.1), Vector3(randf_range(-0.4, 0.4), 3.0, randf_range(-0.4, 0.4)), 0.12, 0.9, 0.7, Color(0.30, 0.45, 0.10, 0.6))
	for m: Mob in v3.mobs.values():
		if m.kind == 4 and m.v.state == Sim.RISE:
			_foam(m.v.node.position, 0.25)
	for b: Array in sw._bubbles.values():
		_foam(b[0], 0.9)
	_stab_step()
	_ring_step()
	for i in range(_n, _pool.size()):
		_pool[i].visible = false

func _foam(p: Vector2, k: float) -> void:
	if randf() < k * 0.5:
		var at := v3.at3(p + Vector2(randf_range(-10, 10), randf_range(-10, 10)), 0.05)
		v3.fx3.bit(Fx3.CHIP, at, Vector3(randf_range(-0.6, 0.6), randf_range(0.8, 2.4) * (0.5 + k), randf_range(-0.6, 0.6)), Vector3.ONE * randf_range(0.03, 0.07), Color(0.16, 0.13, 0.07), 0.8)
		if randf() < 0.3:
			v3.fx3.puff(at, Vector3(0, 0.5, 0), 0.15, 0.5, 0.6, Color(0.20, 0.18, 0.10, 0.45))

func _nest_step(dt: float) -> void:
	var a := game.aux
	var play := game.phase == Sim.PLAY
	for k in _nests.size():
		var n: Dictionary = _nests[k]
		var dead: bool = a[k] == 255 and play or not play
		var burn: bool = a[3] & (1 << k) != 0 and play and not dead
		var shut: bool = a[5] & (1 << k) != 0 and play and a[k] < 255
		n.k = move_toward(n.k, 1.0 if shut else 0.0, dt * 1.6)
		n.shell.scale = Vector3.ONE * lerpf(0.05, 1.0, n.k)
		n.shell.visible = n.k > 0.02
		n.m.set_shader_parameter("burnt", 1.0 if dead else a[k] / 255.0 * 0.7)
		n.m.set_shader_parameter("beat", 0.0 if dead else 1.0 if not burn else 2.4)
		n.g.scale = Vector3(1, 0.42, 1) if dead else Vector3.ONE * (1.0 + 0.02 * sin(_t * (9.0 if burn else 3.0) + k))
		n.l.visible = not dead
		n.l.light_color = Color(1.0, 0.5, 0.15) if burn else Color(0.6, 1.0, 0.3)
		n.l.light_energy = 3.5 if burn else 1.4 + 0.4 * sin(_t * 3.0 + k)
		if burn and randf() < 0.7:
			v3.fx3.fire(n.n.position + Vector3(randf_range(-0.9, 0.9), randf_range(0.1, 1.7), randf_range(-0.9, 0.9)), Vector3(0, 1.5, 0), 0.7, 1.2, 0.4)

func _prop_step() -> void:
	for id: int in sw.props:
		if not _props.has(id):
			_props[id] = _prop(sw.props[id][0], sw.props[id][1].position)
	for id: int in _props.keys():
		if not sw.props.has(id):
			_props[id].queue_free()
			_props.erase(id)
			continue
		var o: Node3D = _props[id]
		if o.has_meta("pulse"):
			o.get_child(0).scale = Vector3.ONE * (1.0 + 0.06 * sin(_t * 4.0 + id))

func _prop(kind: int, p: Vector2) -> Node3D:
	var n := Node3D.new()
	n.position = v3.at3(p - Vector2(0, 6))
	add_child(n)
	match kind:
		Hazard.BARREL:
			v3.land._fit("Barrel_01", Vector3.ZERO, Vector3(0.65, 0.95, 0.65), randf() * 6.0, n)
			Kit.omni(n, Vector3(0, 1.1, 0), Color(1.0, 0.45, 0.2), 0.5, 2.6, 0.8)
		Hazard.POD:
			var g := Node3D.new()
			n.add_child(g)
			var s := SphereMesh.new()
			s.radius = 0.24
			s.height = 0.52
			for i in 4:
				var a := i * 1.7
				Kit.mesh(g, s, Kit.flat(Color(0.30, 0.55, 0.12), 0.45, 0.12), Transform3D(Basis().scaled(Vector3.ONE * (1.0 - i * 0.16)), Vector3(cos(a) * 0.17 * mini(i, 1), 0.26 + i * 0.10, sin(a) * 0.17 * mini(i, 1))))
			n.set_meta("pulse", true)
			Kit.omni(n, Vector3(0, 0.6, 0), Swamp.TOXIC, 1.0, 3.5, 1.5)
		_:
			var g := Node3D.new()
			n.add_child(g)
			var s := SphereMesh.new()
			s.radius = 0.26
			s.height = 0.52
			g.position.y = 0.95
			Kit.mesh(g, s, Kit.flat(Color(0.75, 0.72, 0.60), 0.15, 0.06))
			var ir := SphereMesh.new()
			ir.radius = 0.15
			ir.height = 0.30
			var to := (game.pos - p).normalized()
			Kit.mesh(g, ir, Kit.flat(Color(1.0, 0.35, 0.05), 2.0, 0.1), Transform3D(Basis(), Vector3(to.x, 0.1, to.y) * 0.145), false)
			var st := Geo.begin()
			Things.rod(st, Vector3(0, 0, 0), Vector3(0.05, 0.75, 0), 0.07, 10)
			Geo.done(st, Kit.pbr("bark_brown_02", 1.0, Color(0.4, 0.5, 0.25)), n)
			n.set_meta("pulse", true)
	return n

## Rễ đâm lên từ dưới đất.
func _stab_step() -> void:
	var need := sw.stabs.size() * 7
	while _roots.size() < need:
		var st := Geo.begin()
		var p := Vector3.ZERO
		var r := 0.10
		for k in 6:
			var q := p + Vector3(sin(k * 1.3) * 0.05, 0.30, cos(k * 1.9) * 0.05)
			Things.rod(st, p, q, r, 8)
			p = q
			r *= 0.72
		_roots.append(Geo.done(st, Kit.pbr("bark_brown_02", 1.0, Color(0.50, 0.42, 0.28)), self))
	for i in _roots.size():
		_roots[i].visible = i < need
		if i >= need:
			continue
		var s: Array = sw.stabs[i / 7]
		var j := i % 7
		var u: float = s[2] / 0.7
		var tall: float = sin(minf(1.0, u * 1.5) * PI * 0.5) * (1.0 - maxf(0.0, u - 0.6) / 0.4)
		var a: float = TAU * j / 7.0 + s[0].x
		var foot: Vector2 = s[0] + Vector2(cos(a), sin(a)) * float(s[1]) * (0.62 if j % 2 else 0.25)
		_roots[i].transform = Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), -0.35) * Basis(Vector3.UP, a), v3.at3(foot, -1.9 * (1.0 - tall)))

func _ring(p: Vector2, r: float, k: float, c: Color) -> void:
	if _n >= _pool.size():
		_pool.append(v3.ground_mark(0.0, p, Vector2.ONE, c))
	var o := _pool[_n]
	_n += 1
	o.visible = true
	v3.mark_move(o, p, Vector2.ONE * r / 16.0)
	v3.mark_fill(o, k, c)

func _ring_step() -> void:
	if game.phase != Sim.PLAY:
		return
	var a := game.aux
	var ar := game.arena
	var clean := Color(0.55, 1.0, 0.81, 0.75)
	if sw.fog.size() > 0:
		_ring(sw.fog[0], Tuning.SWALLOW_R[clampi(game.online() - 1, 0, 3)], sw.fog[2] / Tuning.SWALLOW_TIME, clean if sw.fog[1] <= 0.0 or fmod(_t, 0.4) < 0.2 else Color.WHITE)
	match game.round_no:
		6:
			var here := (a[0] >> 4) - 1
			if here >= 0 and sw.events[here] == Marsh.BURST and not a[2] & 8:
				_ring(ar.spots_of(Arena.LOCKER)[here], a[5], a[1] / 255.0, clean)
		9:
			for k in sw.live.size():
				var at := ar.spots_of(Arena.PYLON)[sw.live[k]]
				if a[k] == 255:
					_ring(at, Tuning.PYLON_RADIUS, 0.0, Color(clean, 0.22))
				elif sw.tasks[k] == Marsh.STAND and a[k] > 0:
					_ring(at, Tuning.WARM_RING, a[k] / 250.0, Color(1.0, 0.82, 0.4, 0.8))
