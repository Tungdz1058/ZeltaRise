class_name Things
extends Node3D
## Đồ dùng được, máy móc nhiệm vụ, đồ rơi dưới đất. Mỗi món đọc trạng thái từ Fixture của Game.
const GOLD := Color("ffcf5a")
const CYAN := Color("7be0ff")
const GREEN := Color("8dffcf")
const RED := Color("ff5a3a")
var v3: View3
var game: Game
var set_: Array = []         # {f, node, lamp, bulb, turn: phần xoay được, ...}
var _t := 0.0
var _ready_ := false
var _pads: Array = []
var _rocks: Array[MeshInstance3D] = []
var _rn := 0
var _gen: Node3D
var _stamps: Array = []
var _big: Node3D
var _crane: Node3D
var _cable: Node3D
var _bars: Array[Node3D] = []
var _notes: Array = []
var _gear: Node3D
var _vents := {}
var _door: Array = []
var _fire_l: OmniLight3D
var _hand_load: Node3D
var _med: Node3D
var _pool_m: Array[MeshInstance3D] = []
var _rings := {}

# ---------- Hàm dựng khối ----------
func _st(rust := 0.4) -> SurfaceTool:
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(rust, 0, 0))
	return st

func _done(st: SurfaceTool, c: Color, to: Node3D, rust := 0.5) -> MeshInstance3D:
	Geo.uvk = 5.0
	return Geo.done(st, Kit.metal(c, rust), to)

static func bx(st: SurfaceTool, at: Vector3, size: Vector3, bev := 0.01, b := Basis()) -> void:
	Geo.block(st, Transform3D(b, at), size, bev)

static func up(st: SurfaceTool, at: Vector3, r0: float, r1: float, h: float, seg := 16) -> void:     # trụ đứng, at là tâm
	Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), r1, r0, h, seg)

static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, seg := 10) -> void:
	var d := b - a
	Geo.tube(st, Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT), (a + b) * 0.5), r, r, d.length(), seg)

static func bulb(to: Node3D, at: Vector3, c: Color, r := 0.03, glow := 5.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return Kit.mesh(to, s, Kit.flat(c, glow), Transform3D(Basis(), at), false)

static func wheel(to: Node3D, at: Vector3, r: float, c: Color, b := Basis()) -> Node3D:      # vô lăng van
	var h := Node3D.new()
	h.transform = Transform3D(b, at)
	to.add_child(h)
	var st := Geo.begin()
	st.set_color(Color(0.4, 0, 0))
	for i in 22:
		var a := TAU * i / 22.0
		var a2 := TAU * (i + 1) / 22.0
		rod(st, Vector3(cos(a), sin(a), 0) * r, Vector3(cos(a2), sin(a2), 0) * r * 1.0, r * 0.075, 8)
	for i in 4:
		var a := TAU * i / 4.0
		rod(st, Vector3.ZERO, Vector3(cos(a), sin(a), 0) * r, r * 0.055, 6)
	Geo.tube(st, Transform3D(), r * 0.16, r * 0.16, r * 0.4, 12)
	Geo.done(st, Kit.metal(c, 0.45), h)
	return h

# ---------- Từng loại đồ ----------
func _start() -> void:
	_ready_ = true
	for f in game.world.get_children():
		if f is Fixture:
			_make(f)
	var ar := game.arena
	if ar.has_gen and ar.docks.is_empty():
		_generator()
	if ar.press != Vector2.ZERO:
		_presses()
	if ar.zone != Vector2.ZERO:
		_yard()
	for b in ar.bars:
		_laser(b)
	for i in ar.notes.size():
		var n := Node3D.new()
		n.position = v3.at3(ar.notes[i], 0.0)
		add_child(n)
		var q := QuadMesh.new()
		q.size = Vector2(0.24, 0.30)
		Kit.mesh(n, q, Kit.flat(Color(0.86, 0.81, 0.64), 0.0, 0.9), Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.02, 0)), false)
		for k in 5:
			var w := QuadMesh.new()
			w.size = Vector2(0.17, 0.014)
			Kit.mesh(n, w, Kit.flat(Color(0.12, 0.09, 0.09), 0.0, 0.9), Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, -PI * 0.5), Basis(Vector3.UP, i * 1.3) * Vector3(0, 0.024, -0.09 + k * 0.045)), false)
		_notes.append(n)
	for v in ar.vents:
		_vent(v)
	for r: Rect2 in ([ar.lift] if v3.land.no != 10 else []):
		_pads.append(v3.ground_mark(1.0, r.get_center(), r.size / 32.0, Color.TRANSPARENT))

func _make(f: Fixture) -> void:
	var n := Node3D.new()
	var p := f.position - Vector2(0, 6)
	n.position = v3.at3(p) if not v3.reg else Vector3(p.x / 16.0, -v3.land.dip(p.x / 16.0, p.y / 16.0), p.y / 16.0)
	add_child(n)
	var d := {"f": f, "n": n, "c": GOLD, "h": 1.5}
	n.rotation.y = _face(p)
	var st := _st()
	match f.kind:
		Arena.SWITCH:
			Kit.prop(n, "power_box_01", Transform3D(), "", Vector3.ZERO)
			_clear(n)
			v3.land._fit("power_box_01", Vector3(0, 0.55, -0.12), Vector3(0.75, 1.1, 0.5), 0.0, n)
			bx(st, Vector3(0, 0.3, -0.15), Vector3(0.7, 0.6, 0.45), 0.02)
			for x: float in [-0.13, 0.13]:
				bx(st, Vector3(x, 1.05, 0.13), Vector3(0.035, 0.36, 0.05), 0.006)
			_done(st, Color(0.26, 0.29, 0.30), n)
			d.turn = _lever(n, Vector3(0, 0.95, 0.17), RED)
			d.bulb = [bulb(n, Vector3(-0.24, 1.42, 0.14), Color("ff4a2a"), 0.04), bulb(n, Vector3(0.24, 1.42, 0.14), Color("5dff8a"), 0.04)]
			d.h = 1.9
		Arena.POLE_AT:      # cột biến áp cao thế
			up(st, Vector3(0, 0.25, 0), 0.42, 0.36, 0.5, 20)
			up(st, Vector3(0, 2.0, 0), 0.11, 0.08, 3.4, 14)
			for k in 7:
				st.set_color(Color(0.1 + 0.6 * (k % 2), 0, 0))
				up(st, Vector3(0, 2.2 + k * 0.17, 0), 0.24 - k * 0.012, 0.19 - k * 0.012, 0.09, 20)
			bx(st, Vector3(0, 3.55, 0), Vector3(1.3, 0.09, 0.09), 0.01)
			_done(st, Color(0.30, 0.33, 0.35), n)
			d.bulb = [bulb(n, Vector3(-0.6, 3.68, 0), Color(0.55, 0.85, 1.0), 0.09, 6.0), bulb(n, Vector3(0.6, 3.68, 0), Color(0.55, 0.85, 1.0), 0.09, 6.0)]
			d.c = Color(0.55, 0.85, 1.0)
			d.h = 4.2
		Arena.POWER:
			v3.land._fit("utility_box_02", Vector3(0, 0, 0), Vector3(0.95, 1.5, 0.8), 0.0, n)
			d.bulb = [bulb(n, Vector3(0.2, 1.56, 0.2), GOLD, 0.05)]
			d.h = 2.0
		Arena.LEVER, Arena.BUTTON:
			bx(st, Vector3(0, 0.45, 0), Vector3(0.34, 0.9, 0.30), 0.02)
			bx(st, Vector3(0, 0.98, 0.03), Vector3(0.44, 0.10, 0.40), 0.02, Basis(Vector3.RIGHT, 0.45))
			_done(st, Color(0.52, 0.38, 0.05), n)
			if f.kind == Arena.LEVER:
				d.turn = _lever(n, Vector3(0, 1.06, 0.06), Color("ffb03c"))
			else:
				var s := CylinderMesh.new()
				s.top_radius = 0.09
				s.bottom_radius = 0.10
				s.height = 0.07
				d.push = Kit.mesh(n, s, Kit.flat(Color(0.9, 0.07, 0.04), 0.9, 0.35), Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 1.06, 0.07)), false)
		Arena.CRAFT, Arena.UPGRADE:
			_bench(n, f.kind == Arena.CRAFT)
			d.c = Color("ffcf8a")
			d.h = 1.9
		Arena.BENCH:
			bx(st, Vector3(0, 0.40, 0), Vector3(0.98, 0.8, 0.92), 0.03)
			st.set_color(Color(0.7, 0, 0))
			bx(st, Vector3(0, 0.84, 0), Vector3(1.05, 0.07, 1.0), 0.01)
			up(st, Vector3(0, 1.02, -0.1), 0.24, 0.20, 0.28, 24)
			bx(st, Vector3(0.38, 1.25, -0.36), Vector3(0.06, 0.8, 0.06), 0.01)
			bx(st, Vector3(0.18, 1.62, -0.36), Vector3(0.44, 0.06, 0.06), 0.01)
			_done(st, Color(0.22, 0.30, 0.34), n)
			d.bulb = [bulb(n, Vector3(0, 1.56, -0.34), CYAN, 0.05)]
			d.c = CYAN
		Arena.PAD, Arena.SCREEN:
			bx(st, Vector3(0, 0.55, -0.1), Vector3(0.42, 1.1, 0.30), 0.02)
			bx(st, Vector3(0, 1.28, -0.02), Vector3(0.52, 0.40, 0.20), 0.02, Basis(Vector3.RIGHT, -0.22))
			_done(st, Color(0.20, 0.23, 0.26), n)
			var q := QuadMesh.new()
			q.size = Vector2(0.40, 0.22)
			Kit.mesh(n, q, Kit.flat(Color(0.12, 0.75, 0.35), 1.4), Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, 1.33, 0.092)), false)
			var kb := BoxMesh.new()
			kb.size = Vector3(0.045, 0.035, 0.02)
			for i in 12:
				Kit.mesh(n, kb, Kit.flat(Color(0.75, 0.62, 0.25), 0.7), Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(-0.075 + (i % 3) * 0.075, 1.07 - (i / 3) * 0.05, 0.10)), false)
			d.c = GOLD if f.kind == Arena.PAD else Color("8dff9f")
		Arena.STATION:
			v3.land._fit("portable_generator", Vector3.ZERO, Vector3(1.0, 1.1, 0.95), 0.0, n)
			bx(st, Vector3(-0.36, 1.35, -0.3), Vector3(0.05, 1.5, 0.05), 0.01)
			bx(st, Vector3(-0.1, 2.08, -0.3), Vector3(0.6, 0.05, 0.05), 0.01)
			_done(st, Color(0.45, 0.36, 0.08), n)
			d.bulb = [bulb(n, Vector3(0.18, 2.0, -0.3), Color("ffe9a0"), 0.08, 8.0)]
			d.lamp = Kit.omni(n, Vector3(0.1, 2.2, 0.1), Color("ffe0a0"), 0.0, 13.0, 1.4)
			d.h = 2.5
		Arena.CAGE:
			for x: float in [-0.45, 0.45]:
				for z: float in [-0.45, 0.45]:
					bx(st, Vector3(x, 0.75, z), Vector3(0.06, 1.5, 0.06), 0.01)
			for y: float in [0.05, 1.47]:
				bx(st, Vector3(0, y, 0), Vector3(0.98, 0.08, 0.98), 0.01)
			for i in 7:
				for s: float in [-0.45, 0.45]:
					rod(st, Vector3(-0.36 + i * 0.12, 0.08, s), Vector3(-0.36 + i * 0.12, 1.45, s), 0.010, 6)
					rod(st, Vector3(s, 0.08, -0.36 + i * 0.12), Vector3(s, 1.45, -0.36 + i * 0.12), 0.010, 6)
			_done(st, Color(0.30, 0.33, 0.36), n)
			d.core = Node3D.new()
			d.core.position.y = 0.75
			n.add_child(d.core)
			part(d.core, 2, 1.0, 0)
			d.c = CYAN
			d.h = 1.9
		Arena.HOLD:
			bx(st, Vector3(0, 0.5, 0), Vector3(0.30, 1.0, 0.30), 0.02)
			bx(st, Vector3(0, 1.03, 0), Vector3(0.40, 0.08, 0.40), 0.01)
			_done(st, Color(0.46, 0.36, 0.08), n)
			d.spin = wheel(n, Vector3(0, 0.86, 0.20), 0.17, Color(0.15, 0.35, 0.5))
			d.bulb = [bulb(n, Vector3(0, 1.12, 0), CYAN, 0.05)]
			d.c = CYAN
		Arena.VALVE:
			up(st, Vector3(0, 0.7, -0.05), 0.13, 0.13, 1.4, 18)
			up(st, Vector3(0, 0.06, -0.05), 0.24, 0.24, 0.12, 18)
			up(st, Vector3(0, 1.36, -0.05), 0.20, 0.20, 0.10, 18)
			Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.95, 0.10)), 0.06, 0.07, 0.30, 12)
			rod(st, Vector3(0, 1.4, -0.05), Vector3(0, 3.0, -0.05), 0.09, 14)
			_done(st, Color(0.42, 0.20, 0.08), n, 0.62)
			d.spin = wheel(n, Vector3(0, 0.95, 0.28), 0.26, Color(0.62, 0.08, 0.05))
			d.bulb = [bulb(n, Vector3(0.16, 1.42, 0.08), RED, 0.05)]
			d.c = RED
		Arena.LOCKER:
			bx(st, Vector3(0, 0.95, -0.12), Vector3(0.92, 1.9, 0.62), 0.02)
			st.set_color(Color(0.75, 0, 0))
			bx(st, Vector3(0, 0.06, -0.10), Vector3(0.96, 0.12, 0.68), 0.01)
			_done(st, Color(0.16, 0.34, 0.30), n)
			var dr := Node3D.new()
			dr.position = Vector3(-0.42, 0.98, 0.20)
			n.add_child(dr)
			var s2 := _st(0.5)
			bx(s2, Vector3(0.42, 0, 0), Vector3(0.84, 1.66, 0.04), 0.01)
			bx(s2, Vector3(0.72, 0, 0.04), Vector3(0.05, 0.22, 0.05), 0.01)
			for i in 4:
				bx(s2, Vector3(0.42, 0.62 - i * 0.05, 0.025), Vector3(0.40, 0.016, 0.01), 0.003)
			_done(s2, Color(0.20, 0.42, 0.36), dr)
			d.door = dr
			d.bulb = [bulb(n, Vector3(0.32, 1.80, 0.24), GREEN, 0.04)]
			d.c = GREEN
			d.h = 2.25
		Arena.CRANK:
			bx(st, Vector3(0, 0.55, 0), Vector3(0.28, 1.1, 0.26), 0.02)
			_done(st, Color(0.40, 0.33, 0.10), n)
			d.spin = Node3D.new()
			d.spin.position = Vector3(0, 0.95, 0.18)
			n.add_child(d.spin)
			var s3 := _st(0.5)
			rod(s3, Vector3.ZERO, Vector3(0, 0.26, 0), 0.022)
			rod(s3, Vector3(0, 0.26, -0.01), Vector3(0, 0.26, 0.16), 0.026)
			_done(s3, Color(0.60, 0.12, 0.06), d.spin)
		Arena.PURIFIER:
			_purifier(n, d)
		Arena.WHEEL:
			bx(st, Vector3(0, 0.40, 0), Vector3(0.44, 0.8, 0.44), 0.03)
			up(st, Vector3(0, 0.95, 0), 0.07, 0.07, 0.4, 14)
			_done(st, Color(0.28, 0.32, 0.26), n)
			d.spin = wheel(n, Vector3(0, 1.16, 0), 0.34, Color(0.60, 0.42, 0.06), Basis(Vector3.RIGHT, -PI * 0.5 + 0.35))
			d.bulb = [bulb(n, Vector3(0.2, 0.84, 0.2), GOLD, 0.045)]
		Arena.PYLON:
			_pylon(n, d)
		_:
			n.queue_free()
			return
	if d.has("lamp") == false:
		d.lamp = Kit.omni(n, Vector3(0, minf(d.h, 1.9), 0.55), d.c, 0.0, 4.5, 1.2)
	set_.append(d)

func _clear(n: Node3D) -> void:
	for c in n.get_children():
		c.free()

## Mặt trước quay ra phía trống.
func _face(p: Vector2) -> float:
	var ar := game.arena
	for v: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
		if ar.is_solid(p.x - v.x * 16.0, p.y - v.y * 16.0) and not ar.is_solid(p.x + v.x * 16.0, p.y + v.y * 16.0):
			return atan2(v.x, v.y)
	return 0.0

func _lever(to: Node3D, at: Vector3, c: Color) -> Node3D:
	var h := Node3D.new()
	h.position = at
	to.add_child(h)
	var st := _st(0.5)
	rod(st, Vector3.ZERO, Vector3(0, 0.30, 0.04), 0.016)
	_done(st, Color(0.3, 0.3, 0.32), h)
	var s := CapsuleMesh.new()
	s.radius = 0.032
	s.height = 0.17
	Kit.mesh(h, s, Kit.flat(c.darkened(0.25), 0.25, 0.5), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.31, 0.045)), false)
	return h

func _bench(n: Node3D, craft: bool) -> void:
	var st := _st()
	for x: float in [-0.78, 0.78]:
		for z: float in [-0.30, 0.30]:
			bx(st, Vector3(x, 0.42, z), Vector3(0.07, 0.84, 0.07), 0.01)
	bx(st, Vector3(0, 0.20, 0), Vector3(1.6, 0.04, 0.62), 0.005)
	bx(st, Vector3(0, 0.88, 0), Vector3(1.75, 0.07, 0.76), 0.01)
	bx(st, Vector3(0, 1.45, -0.36), Vector3(1.70, 1.0, 0.03), 0.005)
	_done(st, Color(0.20, 0.27, 0.32) if craft else Color(0.33, 0.24, 0.12), n)
	var L := v3.land
	if craft:
		L._fit("bench_vice_01", Vector3(-0.55, 0.915, 0.12), Vector3(0.36, 0.34, 0.36), 0.3, n)
		L._fit("metal_toolbox", Vector3(0.45, 0.915, 0.0), Vector3(0.55, 0.30, 0.34), -0.2, n)
		L._fit("crowbar_01", Vector3(-0.05, 0.92, 0.18), Vector3(0.62, 0.08, 0.2), 0.4, n)
		var w := Geo.begin()
		for i in 7:
			Things.rod(w, Vector3(-0.66 + i * 0.2, 1.25, -0.33), Vector3(-0.66 + i * 0.2, 1.55 + 0.12 * (i % 3), -0.33), 0.014, 6)
		Geo.done(w, Kit.metal(Color(0.4, 0.4, 0.42), 0.3), n)
		L._fit("old_military_crate", Vector3(-0.35, 0.22, 0), Vector3(0.7, 0.38, 0.5), 0.0, n, true, "_a")
	else:
		L._fit("ammo_box", Vector3(0.52, 0.915, 0.05), Vector3(0.4, 0.28, 0.3), 0.3, n)
		L._fit("medical_box", Vector3(-0.60, 0.915, 0.0), Vector3(0.42, 0.30, 0.34), 0.1, n)
		var g: Node3D = load("res://guns/ak.glb").instantiate()
		g.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.1, 1.55, -0.31))
		n.add_child(g)
		var g2: Node3D = load("res://guns/spas.glb").instantiate()
		g2.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.35, 1.25, -0.31))
		n.add_child(g2)
		L._fit("wooden_military_crate", Vector3(0.3, 0.22, 0), Vector3(0.8, 0.5, 0.5), 0.0, n)
	var q := BoxMesh.new()
	q.size = Vector3(1.1, 0.03, 0.05)
	Kit.mesh(n, q, Kit.flat(Color(1.0, 0.86, 0.62), 6.0), Transform3D(Basis(), Vector3(0, 1.96, -0.22)), false)
	Kit.omni(n, Vector3(0, 1.8, 0.1), Color(1.0, 0.85, 0.62), 1.6, 3.6, 0.6)

func _purifier(n: Node3D, d: Dictionary) -> void:
	var st := _st()
	bx(st, Vector3(0, 0.30, 0), Vector3(1.0, 0.6, 1.0), 0.03)
	up(st, Vector3(0, 1.35, -0.12), 0.40, 0.40, 1.5, 28)
	up(st, Vector3(0, 2.18, -0.12), 0.40, 0.16, 0.18, 28)
	for y: float in [0.75, 1.35, 1.95]:
		up(st, Vector3(0, y, -0.12), 0.425, 0.425, 0.05, 28)
	rod(st, Vector3(0, 2.2, -0.12), Vector3(0, 3.2, -0.12), 0.08, 14)
	_done(st, Color(0.24, 0.38, 0.36), n)
	d.jars = []
	for i in 3:
		var c := CylinderMesh.new()
		c.top_radius = 0.085
		c.bottom_radius = 0.085
		c.height = 0.40
		d.jars.append(Kit.mesh(n, c, Kit.flat(Color(0.35, 0.9, 1.0), 1.8), Transform3D(Basis(), Vector3(-0.27 + i * 0.27, 0.95, 0.36)), false))
		var s := _st(0.6)
		up(s, Vector3(-0.27 + i * 0.27, 0.72, 0.36), 0.105, 0.105, 0.08, 16)
		up(s, Vector3(-0.27 + i * 0.27, 1.18, 0.36), 0.105, 0.105, 0.08, 16)
		_done(s, Color(0.35, 0.37, 0.38), n)
	d.bulb = [bulb(n, Vector3(0, 1.62, 0.30), GREEN, 0.06)]
	d.c = GREEN
	d.h = 2.6

func _pylon(n: Node3D, d: Dictionary) -> void:
	var st := _st()
	bx(st, Vector3(0, 0.22, 0), Vector3(0.95, 0.44, 0.95), 0.04)
	for x: float in [-0.26, 0.26]:
		for z: float in [-0.26, 0.26]:
			rod(st, Vector3(x, 0.4, z), Vector3(x * 0.45, 3.1, z * 0.45), 0.035)
	for y in 5:
		var k := lerpf(0.26, 0.13, y / 4.0)
		for s: float in [-1.0, 1.0]:
			rod(st, Vector3(-k, 0.7 + y * 0.55, k * s), Vector3(k, 1.0 + y * 0.55, k * s), 0.014, 6)
			rod(st, Vector3(k * s, 0.7 + y * 0.55, -k), Vector3(k * s, 1.0 + y * 0.55, k), 0.014, 6)
	up(st, Vector3(0, 3.2, 0), 0.20, 0.16, 0.22, 18)
	bx(st, Vector3(0, 1.1, 0.30), Vector3(0.42, 0.50, 0.16), 0.02)
	_done(st, Color(0.26, 0.32, 0.30), n)
	d.spin = wheel(n, Vector3(0, 1.08, 0.42), 0.15, Color(0.6, 0.42, 0.06))
	d.bulb = [bulb(n, Vector3(0, 3.42, 0), GOLD, 0.12, 6.0), bulb(n, Vector3(0.14, 1.42, 0.36), GOLD, 0.035)]
	d.lamp = Kit.omni(n, Vector3(0, 3.0, 0.4), GOLD, 0.0, 9.0, 2.0)
	d.h = 2.0

# ---------- Máy lớn ----------
func _generator() -> void:
	_gen = Node3D.new()
	_gen.position = Kit.v3(Arena.GEN)
	add_child(_gen)
	var st := _st()
	bx(st, Vector3(0, 0.18, 0), Vector3(2.9, 0.36, 1.6), 0.04)
	Geo.tube(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.15, 1.02, 0)), 0.62, 0.62, 1.9, 32)
	for i in 6:
		Geo.tube(st, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.95 + i * 0.32, 1.02, 0)), 0.68, 0.68, 0.07, 32)
	bx(st, Vector3(1.12, 0.92, 0), Vector3(0.62, 1.1, 1.1), 0.04)
	up(st, Vector3(-0.6, 2.15, 0.15), 0.13, 0.13, 1.1, 18)
	up(st, Vector3(-0.1, 1.95, -0.2), 0.10, 0.10, 0.7, 18)
	rod(st, Vector3(-0.6, 2.7, 0.15), Vector3(-0.6, v3.land.top, 0.15), 0.10, 14)
	_done(st, Color(0.16, 0.34, 0.36), _gen)
	for i in 3:
		bulb(_gen, Vector3(1.44, 1.25 - i * 0.18, 0.30), [Color("5dff8a"), GOLD, CYAN][i], 0.03)
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.3)
	Kit.mesh(_gen, q, Kit.flat(Color(0.2, 0.9, 0.75), 1.6), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.435, 0.95, -0.1)), false)
	var l := Kit.omni(_gen, Vector3(0.4, 2.2, 0.6), Color("6ff2d0"), 0.0, 9.0, 1.5)
	_gen.set_meta("lamp", l)

func _head(w: float) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	var st := _st(0.45)
	bx(st, Vector3(0, w * 0.22, 0), Vector3(w, w * 0.42, w * 0.86), 0.03)
	st.set_color(Color(0.75, 0, 0))
	bx(st, Vector3(0, w * 0.03, 0), Vector3(w * 0.9, w * 0.10, w * 0.76), 0.01)
	up(st, Vector3(0, w * 0.43 + 3.0, 0), w * 0.13, w * 0.13, 6.0, 18)
	up(st, Vector3(0, w * 0.52, 0), w * 0.22, w * 0.20, w * 0.18, 18)
	_done(st, Color(0.42, 0.31, 0.06), h)
	return h

func _presses() -> void:
	for s in game.arena.stamps:
		var h := _head(1.7)
		_stamps.append([s, h])
		_frame(Kit.v3(s), 1.25)
	_big = _head(3.6)
	_frame(Kit.v3(game.arena.press), 2.35)

func _frame(at: Vector3, w: float) -> void:
	var st := _st(0.5)
	var h := v3.land.top - 0.1
	for x: float in [-w, w]:
		bx(st, at + Vector3(x, h - 1.3, 0), Vector3(0.16, 2.6, 0.22), 0.01)
	bx(st, at + Vector3(0, h - 2.55, 0), Vector3(w * 2.0, 0.24, 0.5), 0.02)
	bx(st, at + Vector3(0, h - 0.25, 0), Vector3(w * 2.0, 0.24, 0.4), 0.02)
	_done(st, Color(0.24, 0.26, 0.28), self)

func _yard() -> void:
	# container treo trên cần cẩu
	_crane = Node3D.new()
	add_child(_crane)
	var L := v3.land
	var n := L.get_child_count()
	L._box(Vector3(-2, 0, -1))
	var c := L.get_child(n)
	L.remove_child(c)
	_crane.add_child(c)
	while L.get_child_count() > n:
		var x := L.get_child(n)
		L.remove_child(x)
		_crane.add_child(x)
	_cable = Node3D.new()
	_crane.add_child(_cable)
	var st := _st(0.4)
	for x: float in [-1.7, 1.7]:
		for z: float in [-0.8, 0.8]:
			rod(st, Vector3(x, 2.6, z), Vector3(0, 4.3, 0), 0.018, 6)
	bx(st, Vector3(0, 4.45, 0), Vector3(0.5, 0.35, 0.4), 0.02)
	rod(st, Vector3(0, 4.6, 0), Vector3(0, 16.0, 0), 0.03, 6)
	_done(st, Color(0.12, 0.12, 0.13), _cable, 0.3)
	# giàn cần cẩu vắt ngang sân
	var g := _st(0.55)
	var z := game.arena.zone.y / 16.0
	for x: float in [7.6, 56.4]:
		for s: float in [-1.6, 1.6]:
			rod(g, Vector3(x, 0, z + s * 1.6), Vector3(x, 12.0, z + s * 0.4), 0.14, 10)
		for y in 5:
			rod(g, Vector3(x, 1.0 + y * 2.2, z - 2.3 + y * 0.35), Vector3(x, 2.6 + y * 2.0, z + 2.2 - y * 0.35), 0.06, 8)
	for s: float in [-0.65, 0.65]:
		bx(g, Vector3(32, 12.0, z + s), Vector3(50, 0.75, 0.16), 0.02)
	for i in 25:
		rod(g, Vector3(8 + i * 2.0, 12.0, z - 0.6), Vector3(9 + i * 2.0, 12.0, z + 0.6), 0.04, 6)
	bx(g, Vector3(32.5, 12.0, z), Vector3(1.8, 0.9, 1.9), 0.04)
	_done(g, Color(0.55, 0.40, 0.05), self)
	# cửa lò
	var at := Vector3(32.5, 0, 5.0)
	var f := _st(0.55)
	for x: float in [-2.6, 2.6]:
		bx(f, at + Vector3(x, 2.6, 0.15), Vector3(1.2, 5.2, 1.1), 0.05)
	bx(f, at + Vector3(0, 5.6, 0.15), Vector3(6.6, 1.2, 1.3), 0.05)
	for x: float in [-3.6, 3.6]:
		up(f, at + Vector3(x, 4.5, -0.2), 0.42, 0.42, 9.0, 20)
	_done(f, Color(0.24, 0.13, 0.09), self, 0.7)
	for s: float in [-1.0, 1.0]:
		var d := _st(0.5)
		bx(d, Vector3(0, 2.5, 0), Vector3(1.98, 5.0, 0.22), 0.03)
		for y in 5:
			bx(d, Vector3(0, 0.6 + y * 0.95, 0.14), Vector3(1.8, 0.14, 0.10), 0.02)
		var m := _done(d, Color(0.30, 0.17, 0.10), self, 0.7)
		_door.append([m, at + Vector3(s * 1.0, 0, 0.25), at + Vector3(s * 2.9, 0, 0.25)])
	var q := QuadMesh.new()
	q.size = Vector2(4.4, 5.0)
	Kit.mesh(self, q, Kit.flat(Color(1.0, 0.33, 0.05), 3.2), Transform3D(Basis(), at + Vector3(0, 2.5, -0.35)), false)
	_fire_l = OmniLight3D.new()
	_fire_l.light_color = Color(1.0, 0.45, 0.14)
	_fire_l.omni_range = 17.0
	_fire_l.light_volumetric_fog_energy = 1.6
	_fire_l.position = at + Vector3(0, 2.4, 1.6)
	add_child(_fire_l)

func _laser(b: Vector2) -> void:
	var n := Node3D.new()
	n.position = Kit.v3(b)
	add_child(n)
	var st := _st(0.4)
	bx(st, Vector3(0, 0.06, 0), Vector3(0.3, 0.12, 1.0), 0.02)
	bx(st, Vector3(0, 2.9, 0), Vector3(0.3, 0.16, 1.0), 0.02)
	_done(st, Color(0.2, 0.2, 0.22), n)
	for i in 4:
		var c := CylinderMesh.new()
		c.top_radius = 0.018
		c.bottom_radius = 0.018
		c.height = 2.8
		c.radial_segments = 6
		Kit.mesh(n, c, Kit.flat(Color(1.0, 0.10, 0.06), 7.0), Transform3D(Basis(), Vector3(0, 1.45, -0.375 + i * 0.25)), false)
	Kit.omni(n, Vector3(0, 1.4, 0), Color(1.0, 0.18, 0.10), 1.1, 4.0, 1.5)
	n.set_meta("p", b)
	_bars.append(n)

func _vent(v: Vector2) -> void:
	var n := Node3D.new()
	n.position = Kit.v3(v)
	add_child(n)
	var st := _st(0.6)
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		rod(st, Vector3(cos(a), 0.03, sin(a)) * Vector3(0.72, 1, 0.72), Vector3(cos(b), 0.03, sin(b)) * Vector3(0.72, 1, 0.72), 0.04, 6)
	for i in 7:
		var x := -0.54 + i * 0.18
		var z := sqrt(maxf(0.0, 0.5 - x * x))
		bx(st, Vector3(x, 0.03, 0), Vector3(0.05, 0.03, z * 2.0), 0.004)
	_done(st, Color(0.3, 0.31, 0.32), n, 0.6)
	var p := CylinderMesh.new()
	p.top_radius = 0.70
	p.bottom_radius = 0.70
	p.height = 0.012
	Kit.mesh(n, p, Kit.flat(Color(0.004, 0.004, 0.005), 0.0, 1.0), Transform3D(Basis(), Vector3(0, 0.008, 0)), false)
	_vents[v] = Kit.omni(n, Vector3(0, 0.4, 0), CYAN, 0.0, 5.0, 3.0)

# ---------- Món phải mang ----------
## round: tầng nào; which: tầng 2 có ba món, 0 lõi điện, 1 bánh răng, 2 bảng mạch.
func part(to: Node3D, rnd: int, s := 1.0, which := -1) -> void:
	var h := Node3D.new()
	h.scale = Vector3.ONE * s
	to.add_child(h)
	var L := v3.land
	match rnd:
		6:
			var st := _st(0.35)
			up(st, Vector3(0, 0, 0), 0.13, 0.13, 0.42, 20)
			for y: float in [-0.22, 0.22]:
				up(st, Vector3(0, y, 0), 0.15, 0.15, 0.05, 20)
			_done(st, Color(0.75, 0.80, 0.78), h)
			var c := CylinderMesh.new()
			c.top_radius = 0.137
			c.bottom_radius = 0.137
			c.height = 0.13
			Kit.mesh(h, c, Kit.flat(Color(GREEN.r * 0.5, GREEN.g * 0.5, GREEN.b * 0.5), 0.5, 0.15), Transform3D(), false)
		8:
			L._fit("Barrel_01", Vector3(0, -0.40, 0), Vector3(0.6, 0.8, 0.6), 0.0, h)
		9:
			L._fit("vintage_oil_lamp", Vector3(0, -0.22, 0), Vector3(0.36, 0.48, 0.36), 0.0, h)
			bulb(h, Vector3(0, -0.02, 0), Color("d8ffe8"), 0.06, 8.0)
			Kit.omni(h, Vector3(0, 0.1, 0), Color("b8ffe0"), 3.0, 11.0, 1.2)
		10:
			if game.mire and game.mire.part == Mire.DRY_UP:
				var st := _st(0.55)
				rod(st, Vector3(-0.9, 0, 0), Vector3(0.9, 0, 0), 0.10, 18)
				for x: float in [-0.7, -0.25, 0.25, 0.7]:
					rod(st, Vector3(x - 0.05, 0, 0), Vector3(x + 0.05, 0, 0), 0.16, 18)
				_done(st, Color(0.55, 0.40, 0.08), h)
			else:
				L._fit("metal_jerrycan", Vector3(0, -0.24, 0), Vector3(0.5, 0.5, 0.4), 0.0, h)
				bulb(h, Vector3(0, 0.28, 0), Color("ff8a5a"), 0.03)
		_:
			if which < 0:
				which = clampi(int(game.aux[5]) - 1, 0, 2)
			if which == 1:
				h.add_child(_cog(0.34))
			elif which == 2:
				var st := _st(0.2)
				bx(st, Vector3.ZERO, Vector3(0.46, 0.32, 0.05), 0.01)
				_done(st, Color(0.06, 0.26, 0.12), h)
				for i in 6:
					bulb(h, Vector3(-0.17 + i * 0.07, 0.09 - (i % 3) * 0.09, 0.035), CYAN if i % 2 else GOLD, 0.014)
			else:
				var st := _st(0.35)
				up(st, Vector3(0, 0, 0), 0.10, 0.10, 0.44, 18)
				for y: float in [-0.21, 0.21]:
					up(st, Vector3(0, y, 0), 0.16, 0.16, 0.07, 18)
				_done(st, Color(0.32, 0.34, 0.38), h)
				var c := CylinderMesh.new()
				c.top_radius = 0.112
				c.bottom_radius = 0.112
				c.height = 0.26
				Kit.mesh(h, c, Kit.flat(CYAN, 4.0), Transform3D(), false)
			Kit.omni(h, Vector3(0, 0.1, 0.2), CYAN, 0.8, 3.0, 1.0)

func _cog(r: float) -> Node3D:
	var st := _st(0.45)
	Geo.tube(st, Transform3D(), r, r, 0.10, 28)
	Geo.tube(st, Transform3D(), r * 0.35, r * 0.35, 0.18, 18)
	for i in 14:
		var a := TAU * i / 14.0
		bx(st, Vector3(cos(a), sin(a), 0) * r * 1.08, Vector3(r * 0.26, r * 0.20, 0.10), 0.01, Basis(Vector3.BACK, a))
	var n := Node3D.new()
	_done(st, Color(0.45, 0.42, 0.36), n)
	return n

# ---------- Đồ rơi ----------
func drop(k: int) -> Node3D:
	var n := Node3D.new()
	var L := v3.land
	var c := Color("e8d9a0")
	var r := 0.30
	match k:
		0:
			L._fit("ammo_box", Vector3.ZERO, Vector3(0.36, 0.26, 0.30), randf() * 6.0, n)
			c = Color("ffcf5a")
		1:
			L._fit("medical_box", Vector3.ZERO, Vector3(0.40, 0.30, 0.34), randf() * 6.0, n)
			c = Color("ff6a5a")
		2:
			bulb(n, Vector3(0, 0.55, 0), Color("ff9a3a"), 0.13, 6.0)
			for i in 3:
				var st := Geo.begin()
				for q in 20:
					var a := TAU * q / 20.0
					var b := TAU * (q + 1) / 20.0
					rod(st, Vector3(cos(a), sin(a), 0) * 0.22, Vector3(cos(b), sin(b), 0) * 0.22, 0.012, 5)
				Geo.done(st, Kit.metal(Color(0.6, 0.45, 0.15), 0.2), n, false).transform = Transform3D(Basis(Vector3.UP, i * 1.05) * Basis(Vector3.RIGHT, 0.6 * i), Vector3(0, 0.55, 0))
			Kit.omni(n, Vector3(0, 0.8, 0), Color("ff9a4a"), 2.0, 5.0, 1.5)
			c = Color("ff9a4a")
			r = 0.5
		3:
			var g := v3.nade_model(n)
			g.position.y = 0.06
			g.rotation.z = 1.2
			c = Color("c8e070")
		4, 6:
			var st := _st(0.4)
			bx(st, Vector3(0, 0.10, 0), Vector3(0.42, 0.14, 0.50), 0.05)
			bx(st, Vector3(0, 0.19, 0), Vector3(0.30, 0.06, 0.34), 0.02)
			_done(st, Color(0.25, 0.32, 0.22), n, 0.2)
			c = Color("8dff9f")
		5:
			var h := Node3D.new()
			h.position.y = 0.42 if game.round_no != 8 else 0.42
			n.add_child(h)
			part(h, game.round_no)
			c = CYAN
			r = 0.6
		7:
			L._fit("rusted_wheel_rim_01", Vector3.ZERO, Vector3(0.34, 0.2, 0.34), 1.0, n)
			L._fit("crowbar_01", Vector3(0.1, 0.03, 0.12), Vector3(0.4, 0.06, 0.2), 0.7, n)
			c = Color("b8c0c8")
		8:
			var st := _st(0.2)
			for i in 3:
				bx(st, Vector3(-0.08 + i * 0.09, 0.04 + 0.02 * i, 0.03 * i), Vector3(0.20, 0.02, 0.14), 0.004, Basis(Vector3.UP, i * 0.7) * Basis(Vector3.RIGHT, 0.2 * i))
			_done(st, Color(0.07, 0.28, 0.14), n, 0.1)
			c = Color("8fd8ff")
		9:
			L._fit("plastic_jerrycan", Vector3.ZERO, Vector3(0.26, 0.34, 0.2), 0.8, n)
			c = Color("d0ff7a")
		10:
			L._fit("wooden_military_crate", Vector3.ZERO, Vector3(0.95, 0.6, 0.65), randf_range(-0.4, 0.4), n)
			c = Color("ffe08a")
			r = 0.75
		11:
			var q := QuadMesh.new()
			q.size = Vector2(0.22, 0.30)
			for i in 3:
				Kit.mesh(n, q, Kit.flat(Color(0.86, 0.82, 0.68), 0.05, 0.9), Transform3D(Basis(Vector3.UP, i * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(i * 0.05, 0.02 + i * 0.006, 0)), false)
			c = Color("fff1c4")
		12:
			var st := _st(0.45)
			bx(st, Vector3(0, 0.42, 0), Vector3(0.78, 0.84, 0.66), 0.03)
			st.set_color(Color(0.75, 0, 0))
			bx(st, Vector3(0, 0.42, 0.34), Vector3(0.62, 0.68, 0.05), 0.02)
			_done(st, Color(0.16, 0.20, 0.24), n)
			wheel(n, Vector3(0.0, 0.45, 0.41), 0.12, Color(0.5, 0.42, 0.2))
			bulb(n, Vector3(0.22, 0.68, 0.38), CYAN, 0.022)
			c = CYAN
			r = 0.75
		13:
			var st := Geo.begin()
			rod(st, Vector3(-0.2, 0.05, 0), Vector3(0.2, 0.05, 0.05), 0.035, 14)
			Geo.done(st, Kit.flat(Color(0.12, 0.35, 0.75), 0.5, 0.8), n)
			c = CYAN
		14:
			var st := Geo.begin()
			rod(st, Vector3(0, 0.02, 0), Vector3(0, 0.28, 0), 0.045, 14)
			Geo.done(st, Kit.flat(Color(0.75, 0.45, 1.0), 2.0, 0.2), n)
			c = Color("d79bff")
		_:
			var s := SphereMesh.new()
			s.radius = 0.22
			s.height = 0.16
			Kit.mesh(n, s, Kit.flat(Color(0.22, 0.55, 0.30), 0.35, 0.08), Transform3D(Basis(), Vector3(0, 0.04, 0)))
			c = Color("5fc48a")
	var ring := v3.ground_mark(0.0, Vector2.ZERO, Vector2(r, r), Color(c, 0.55))
	v3.remove_child(ring)
	n.add_child(ring)
	ring.transform = Transform3D(Basis().scaled(Vector3(r, 1, r)), Vector3(0, 0.05, 0))
	return n

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	_t += dt
	if not _ready_:
		_start()
	var a := game.aux
	for d: Dictionary in set_:
		var f: Fixture = d.f
		if not is_instance_valid(f):
			continue
		var on := f.live()
		d.on = on
		d.lamp.light_color = f._light.color
		var e: float = f._light.energy
		if f.kind == Arena.STATION:
			var st: int = a[1 + f.idx]
			e = 5.0 if st == 2 else (2.0 if fmod(_t, 0.4) < 0.2 else 0.5) if st == 1 else 0.6 if on else 0.0
			d.bulb[0].visible = st == 2 or st == 1 and fmod(_t, 0.4) < 0.2
		else:
			e *= 2.0
			if d.has("bulb") and d.bulb.size() == 1:
				d.bulb[0].visible = on and fmod(_t, 0.9) < 0.6 or e > 0.0 and not on
		d.lamp.light_energy = e
		match f.kind:
			Arena.SWITCH:
				var k: float = a[f.idx] / 255.0 if game.phase == Sim.PLAY else 1.0
				d.turn.rotation.x = lerpf(-0.5, 1.5, k)
				d.bulb[0].visible = k < 1.0
				d.bulb[1].visible = k >= 1.0
			Arena.LEVER:
				d.turn.rotation.x = lerpf(d.turn.rotation.x, -0.5 if on else 0.6, minf(1.0, dt * 4.0))
			Arena.BUTTON:
				d.push.scale.y = 1.0 if on else 0.45
			Arena.POLE_AT:
				for b: MeshInstance3D in d.bulb:
					b.visible = on
				if on and randf() < dt * 1.6:
					v3.fx3.bolt3(d.n.position + Vector3(-0.6, 3.68, 0), d.n.position + Vector3(0.6, 3.68, 0), 0.12)
			Arena.CAGE:
				d.core.visible = on or a[0] == 0 and a[5] == Mission.CAGE + 1
				d.core.rotation.y += dt
			Arena.LOCKER:
				var open: bool = not on and a[2] & (1 << f.idx) != 0 and game.phase == Sim.PLAY
				d.door.rotation.y = lerpf(d.door.rotation.y, -1.9 if open else 0.0, minf(1.0, dt * 5.0))
			Arena.PURIFIER:
				for i in 3:
					var full: bool = a[0] & 15 > i or game.phase != Sim.PLAY
					d.jars[i].visible = full and (a[4] != i + 1 or fmod(_t, 0.4) < 0.2)
		if d.has("spin"):
			var me := game.mine()
			var busy := false
			for m: Actor in game.actors.values():
				busy = busy or m.flags & Sim.F_USE and m.position.distance_to(f.position) < 34.0
			if busy or f.kind == Arena.PYLON and a[game.swamp.live.find(f.idx)] == 255 if f.kind == Arena.PYLON and game.swamp.live.has(f.idx) else busy:
				d.spin.rotate_object_local(Vector3.BACK, dt * 3.0)
	_belts(dt)
	_yard_step(dt)
	_misc(dt)

func _misc(dt: float) -> void:
	var a := game.aux
	var ar := game.arena
	if _gen:
		var l: OmniLight3D = _gen.get_meta("lamp")
		var low := game.gen.on and game.gen.frac < 0.35
		l.light_energy = 0.0 if not game.gen.on else 2.2 + 0.7 * sin(_t * (14.0 if low else 3.0))
		l.light_color = Color("ff7a5a") if low else Color("6ff2d0")
		_gen.position = Kit.v3(Arena.GEN) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * (0.03 * game.gen._shake + (0.004 if game.gen.on else 0.0))
		if (game.gen.broken or game.gen.on and game.gen.frac < 0.5) and randf() < dt * 7.0:
			v3.fx3.puff(_gen.position + Vector3(randf_range(-0.8, 0.8), 1.7, 0), Vector3(0.1, 1.1, 0), 0.4, 1.8, 2.2, Color(0.06, 0.06, 0.065, 0.6))
	for b in _bars:
		b.visible = ar.bars.has(b.get_meta("p"))
	for i in _notes.size():
		var on := false
		if game.phase == Sim.PLAY and a[0] == 0:
			on = a[5] == i + 1 or a[6] == i + 1
		_notes[i].visible = on
	for v: Vector2 in _vents:
		_vents[v].light_energy = 4.0 if game.grates.has(v) and fmod(_t, 0.24) < 0.12 else 0.0
	if game.gear.visible:
		if _gear == null:
			_gear = Node3D.new()
			add_child(_gear)
			_gear.add_child(_cog(0.42))
			_gear.get_child(0).rotation.x = PI * 0.5
			Kit.omni(_gear, Vector3(0, 0.6, 0), CYAN, 1.5, 4.0, 1.0)
		_gear.position = Kit.v3(game.gear.position, 0.14)
		_gear.rotation.y += dt * 2.0
	if _gear:
		_gear.visible = game.gear.visible
	for i in _pads.size():      # lối ra sáng lên khi đi được
		var go := game.phase in [Sim.REST, Sim.CLEAR]
		v3.mark_fill(_pads[i], fmod(_t * 0.7, 1.0) if go else 0.0, Color(0.48, 1.0, 0.72, 0.7) if go else Color(0, 0, 0, 0))
	for d: Dictionary in v3.land.doors:
		d.open = 1.0 if d.out and (game.phase in [Sim.CLEAR, Sim.REST] or game.ride >= 0.0) else 0.0
	_ring_set()
	_acid()
	for r in _rocks:
		r.visible = false
	_rn = 0

func _belts(dt: float) -> void:
	var L := v3.land
	if L.belt_mat:
		var r: float = L.belt_mat.get_shader_parameter("run") if L.belt_mat.get_shader_parameter("run") != null else 0.0
		L.belt_mat.set_shader_parameter("run", fmod(r + dt * Tuning.BELT_SPEED / 16.0 * game.arena.belt_dir + 800.0, 800.0))
	for s: Array in _stamps:
		var t: float = game.stamps._down.get(s[0], 0.7) if game.stamps else 0.7
		s[1].position = Kit.v3(s[0], 3.0 * clampf((t - 0.18) / 0.5, 0.0, 1.0) + 0.02)
	if _big and game.stamps:
		var h := 3.4
		var b: float = game.stamps._big
		if b >= 0.0:
			h = 3.4 * (1.0 - pow(minf(1.0, b / Tuning.PRESS_TIME), 3.0)) if b < Tuning.PRESS_TIME + 0.35 else 3.4 * clampf((b - Tuning.PRESS_TIME - 0.35) / 0.6, 0.0, 1.0)
		_big.position = Kit.v3(game.arena.press, h + 0.02)

func _yard_step(_dt: float) -> void:
	if _crane == null:
		return
	var c := game.crane
	var stage := game.boss.stage if game.boss else 1
	var at := game.arena.zone
	var h := 7.4
	_crane.visible = c.visible and not (stage == 3 and c._drop < 0.0)
	if c._drop >= 0.0:
		at = c._at
		h = 7.4 * (1.0 - pow(minf(1.0, c._drop / Tuning.CRANE_FALL), 2.0))
		_crane.visible = c._drop < 1.9
	else:
		h += 6.0 * game.aux[2] / 255.0
	_cable.visible = c._drop < 0.0
	_crane.position = Kit.v3(at, h) + Vector3(sin(_t * 0.7) * 0.10, 0, cos(_t * 0.5) * 0.06) * (1.0 if c._drop < 0.0 else 0.0)
	var k := 1.0 if game.furnace and game.furnace.open else 0.0
	for d: Array in _door:
		d[0].position = d[0].position.lerp((d[1] as Vector3).lerp(d[2], k), 0.12) if d[0].position != Vector3.ZERO else d[1]
	_fire_l.light_energy = (7.0 + sin(_t * 9.0) + sin(_t * 23.0) * 0.6) * (k * 0.85 + 0.15 * (game.furnace.pulse if game.furnace else 1.0))

## Vòng khởi động, vùng máy dập, ô dưới cần cẩu.
func _ring_set() -> void:
	var a := game.aux
	var ar := game.arena
	if ar.dark:
		var st := ar.spots_of(Arena.STATION)
		for i in 2:
			_ring("st%d" % i, st[i], Tuning.WARM_RING, a[3 + i] / 255.0, Color(1.0, 0.82, 0.4, 0.8), a[1 + i] == 1)
	if ar.press != Vector2.ZERO:
		var hot := a[0] >= 2
		_ring("press", ar.press, Tuning.PRESS_ZONE, 0.0, Color(1.0, 0.45, 0.25, 0.55 + 0.25 * sin(_t * 6.0)) if hot else Color(0.6, 0.5, 0.25, 0.25), true)
	if ar.zone != Vector2.ZERO:
		var stage := game.boss.stage if game.boss else 1
		var z := Color(1.0, 0.8, 0.3, 0.55 + 0.25 * sin(_t * 6.0)) if stage == 2 else Color(0.6, 0.5, 0.3, 0.20)
		if stage == 2 and game.boss_in_zone() and a[0] & 8:
			z = Color(0.45, 1.0, 0.7, 0.9)
		_ring("zone", ar.zone, Tuning.ZONE_RADIUS, 0.0, z, stage < 3)

func _ring(key: String, p: Vector2, r: float, k: float, c: Color, on: bool) -> void:
	if not _rings.has(key):
		_rings[key] = v3.ground_mark(0.0, p, Vector2(r, r) / 16.0, c)
	var o: MeshInstance3D = _rings[key]
	o.visible = on
	if on:
		v3.mark_move(o, p, Vector2(r, r) / 16.0)
		v3.mark_fill(o, k, c)

## Vũng axit.
func _acid() -> void:
	var n := 0
	for x: Array in game.pools:
		if x[2] or x[1] > Tuning.ACID_TIME:
			continue
		if n >= _pool_m.size():
			_pool_m.append(v3.ground_mark(0.0, Vector2.ZERO, Vector2.ONE, Color.WHITE))
		var o := _pool_m[n]
		n += 1
		o.visible = true
		v3.mark_move(o, x[0], Vector2.ONE * Tuning.ACID_RADIUS / 16.0)
		v3.mark_fill(o, 1.0, Color(0.55, 0.95, 0.15, 0.9 * clampf(x[1], 0.0, 1.0)))
		if randf() < 0.12:
			v3.fx3.puff(v3.at3(x[0] + Vector2(randf_range(-20, 20), randf_range(-20, 20)), 0.1), Vector3(0, 0.6, 0), 0.15, 0.6, 1.0, Color(0.25, 0.42, 0.05, 0.4))
	for i in range(n, _pool_m.size()):
		_pool_m[i].visible = false

func flames(o: Array) -> void:
	if _fire_l and game.furnace and game.furnace.open:
		for i in 9:
			o.append([Vector3(30.7 + i * 0.45, 0.0, 5.0), 1.0, 1.6 + 1.3 * absf(sin(i * 2.3)), i * 0.11, 0.9])

## Đá, than hồng đang rơi xuống chỗ báo trước.
func falling(w: Array, k: float) -> void:
	if _rn >= _rocks.size():
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 0.9
		s.radial_segments = 9
		s.rings = 5
		_rocks.append(Kit.mesh(self, s, null))
	var o := _rocks[_rn]
	_rn += 1
	o.visible = true
	var coal: bool = w[0] in [10, 11]
	o.material_override = Kit.flat(Color(1.0, 0.36, 0.08), 3.0, 0.8) if coal else Kit.pbr("concrete_floor_damaged_01", 1.0, Color(0.7, 0.7, 0.7))
	o.scale = Vector3.ONE * (0.8 if w[0] == 10 else 0.5 if coal else 1.3)
	o.position = v3.at3(w[1], 0.4 + (1.0 - (k - 0.35) / 0.65) * 11.0)
	o.rotation += Vector3(0.1, 0.07, 0.0)
	if coal and randf() < 0.5:
		v3.fx3.fire(o.position, Vector3(0, 1.0, 0), 0.6, 0.9, 0.3)

# ---------- Tay không cầm súng: mang đồ, băng bó ----------
func hands(me: Actor, carry: bool, dt: float) -> void:
	if carry and _hand_load == null:
		_hand_load = Node3D.new()
		v3.cam.add_child(_hand_load)
		part(_hand_load, game.round_no, 0.72 if game.round_no == 6 else 1.0)
		_layer(_hand_load)
	elif not carry and _hand_load:
		_hand_load.queue_free()
		_hand_load = null
	if _hand_load:
		_hand_load.position = Vector3(0.0, -0.46 if game.round_no != 8 else -0.62, -0.78 if game.round_no != 8 else -0.95) + Vector3(cos(v3._bob) * 0.012, -absf(sin(v3._bob)) * 0.014, 0)
	var heal := game.healing and not v3.film
	if heal and _med == null:
		_med = Node3D.new()
		v3.cam.add_child(_med)
		v3.land._fit("medical_box", Vector3(0, -0.12, 0), Vector3(0.34, 0.24, 0.26), 0.3, _med)
		_layer(_med)
	if _med:
		_med.visible = heal
		_med.position = Vector3(0.05, -0.26 + 0.02 * sin(_t * 9.0), -0.55)

func _layer(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.layers = 4       # đèn pin không rọi vào đồ trên tay
		m.extra_cull_margin = 2.0

## Dấu nhắc nổi: chỗ nào đang dùng được.
func icons(t: Tags) -> void:
	if game.phase > Sim.REST:
		return
	for d: Dictionary in set_:
		if not d.get("on", false) or d.f.kind == Arena.POLE_AT or d.f.kind == Arena.PYLON and not game.swamp.near(d.f.position):
			continue
		var w: Vector3 = d.n.position + Vector3(0, d.h + 0.12 * sin(_t * 4.0) * 0.4, 0)
		var far := w.distance_to(v3.eye)
		if far > 26.0 or not v3.shown(w) or far > 6.0 and not v3.land.sees(v3.eye, w):
			continue
		var p := v3.cam.unproject_position(w)
		if not t.get_rect().grow(60).has_point(p):
			continue
		var k := clampf(12.0 / far, 0.6, 1.6)
		var c := Color(1.0, 0.88, 0.48, clampf(1.5 - far / 26.0, 0.3, 0.95))
		t.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -7) * k, p + Vector2(9, -7) * k, p + Vector2(0, 5) * k]), Color(0, 0, 0, c.a * 0.5))
		t.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -6) * k, p + Vector2(7, -6) * k, p + Vector2(0, 3) * k]), c)
		if d.f.kind == Arena.SWITCH and game.phase == Sim.PLAY and game.aux[d.f.idx] > 0:
			t._bar(p + Vector2(0, 8), 60, game.aux[d.f.idx] / 255.0, Color("7bd88f"))
