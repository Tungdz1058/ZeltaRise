class_name Land
extends Node3D
## Dựng một tầng 3D từ đúng bản đồ ô của luật chơi (Arena). Mỗi ô là 1 mét.
const W := Arena.W
const H := Arena.H
const BOX := 2.6
const CH := 8
## Kiểu từng tầng: trần cao (0 là ngoài trời), tường, sàn, màu đèn, sương, ánh sáng nền.
const LOOK := [
	{"top": 3.6, "wall": ["painted_concrete", "concrete_layers_02"], "floor": ["garage_floor", "damaged_concrete_floor"], "lamp": Color(1.0, 0.82, 0.58), "fog": Color(0.10, 0.10, 0.11), "dens": 0.010, "amb": 0.34, "e": 6.0},
	{"top": 8.0, "wall": ["painted_concrete", "concrete_layers_02"], "floor": ["garage_floor", "concrete_floor_damaged_01"], "lamp": Color(1.0, 0.80, 0.55), "fog": Color(0.10, 0.12, 0.15), "dens": 0.030, "amb": 0.16, "e": 7.5},
	{"top": 7.0, "wall": ["factory_wall", "factory_brick"], "floor": ["hangar_concrete_floor", "damaged_concrete_floor"], "lamp": Color(1.0, 0.86, 0.62), "fog": Color(0.14, 0.12, 0.10), "dens": 0.026, "amb": 0.18, "e": 8.0},
	{"top": 6.0, "wall": ["factory_brick", "concrete_layers_02"], "floor": ["metal_plate", "hangar_concrete_floor"], "lamp": Color(1.0, 0.74, 0.46), "fog": Color(0.15, 0.10, 0.07), "dens": 0.028, "amb": 0.17, "e": 7.5},
	{"top": 3.4, "wall": ["worn_brick_wall", "mossy_brick"], "floor": ["concrete_floor_damaged_01", "damaged_concrete_floor"], "lamp": Color(0.75, 0.95, 0.85), "fog": Color(0.05, 0.07, 0.08), "dens": 0.045, "amb": 0.05, "e": 5.0},
	{"top": 0.0, "wall": ["factory_brick", "factory_wall"], "floor": ["hangar_concrete_floor", "damaged_concrete_floor"], "lamp": Color(0.75, 0.86, 1.0), "fog": Color(0.13, 0.09, 0.08), "dens": 0.018, "amb": 0.30, "e": 9.0},
	{"top": 0.0, "wall": ["concrete_moss", "mossy_brick"], "floor": ["damaged_concrete_floor", "brown_mud_leaves_01"], "lamp": Color(0.86, 1.0, 0.70), "fog": Color(0.10, 0.14, 0.09), "dens": 0.026, "amb": 0.34, "e": 8.0},
	{"top": 0.0, "wall": ["concrete_moss", "mossy_brick"], "floor": ["damaged_concrete_floor", "mud_forest"], "lamp": Color(0.80, 1.0, 0.85), "fog": Color(0.08, 0.15, 0.12), "dens": 0.028, "amb": 0.34, "e": 8.0},
	{"top": 0.0, "wall": ["mossy_rock", "mossy_rock"], "floor": ["brown_mud_leaves_01", "mud_forest"], "lamp": Color(1.0, 0.86, 0.62), "fog": Color(0.12, 0.14, 0.09), "dens": 0.030, "amb": 0.36, "e": 7.0},
	{"top": 4.2, "wall": ["square_tiled_wall", "concrete_moss"], "floor": ["worn_tile_floor", "mud_forest"], "lamp": Color(0.78, 1.0, 0.90), "fog": Color(0.10, 0.14, 0.13), "dens": 0.075, "amb": 0.16, "e": 7.0},
	{"top": 0.0, "wall": ["mossy_rock", "mossy_rock"], "floor": ["brown_mud_leaves_01", "mud_cracked_dry_riverbed_002"], "lamp": Color(0.62, 1.0, 0.85), "fog": Color(0.07, 0.15, 0.13), "dens": 0.016, "amb": 0.42, "e": 9.0},
	{"top": 3.6, "wall": ["concrete_moss", "mossy_brick"], "floor": ["damaged_concrete_floor", "mud_forest"], "lamp": Color(0.90, 1.0, 0.74), "fog": Color(0.09, 0.12, 0.08), "dens": 0.012, "amb": 0.34, "e": 6.0},
]
var game: Game
var ar: Arena
var no := 1
var look: Dictionary
var top := 8.0
var rise := 6.0                  # tường cao bao nhiêu
var w := W
var d := H
var high := PackedFloat32Array()  # vật cao bao nhiêu ở từng ô, cho đạn và xác
var lamps: Array = []
var shadows := 1
var rng := RandomNumberGenerator.new()
var _far_t := 0.0
var wet := false                 # khu vực 2: có bùn nước
var water: MeshInstance3D
var water_y := -0.10
var ground: MeshInstance3D
var doors: Array = []            # cửa thang máy, cửa lớn, cửa sập
var moons: Array[SpotLight3D] = []

func _ready() -> void:
	ar = game.arena
	no = ar.floor_no
	look = LOOK[no]
	top = look.top
	rise = top if top > 0.0 else [0, 0, 0, 0, 0, 7.0, 5.0, 6.0, 5.0, 0, 7.0][no]
	rng.seed = 67 + no * 13
	wet = no >= 6
	high.resize(W * H)
	refresh()
	_walls()
	if wet:
		_bog()
	else:
		_floor()
	if top > 0.0:
		_ceiling()
	_boxes()
	_things()
	_litter()
	_lamps()
	_lifts()
	if no in [2]:
		_belts()

## Đọc lại lưới ô: gọi khi cửa mở, tường vỡ.
func refresh() -> void:
	for i in W * H:
		var h := ar.tall((i % W + 0.5) * 16.0, (i / W + 0.5) * 16.0)
		high[i] = minf(h, 9.0)
	for b: Array in ar.boxes:
		if _two(b):
			for y in 2:
				for x in 4:
					high[(b[1] + y) * W + b[0] + x] = BOX * 2.0

func i(x: int, z: int) -> int:
	return clampi(z, 0, H - 1) * W + clampi(x, 0, W - 1)

func solid(x: float, z: float) -> bool:
	return high[i(int(x), int(z))] > 0.0

func dip(x: float, z: float) -> float:
	return ar.dip(x, z)

## Tia bắn vào tường, thùng, sàn, trần. Trả về {t, n}.
func ray(o: Vector3, dir: Vector3, far := 90.0) -> Dictionary:
	var best := far
	var n := -dir
	var hit := false
	if dir.y < -0.0001 and -o.y / dir.y < best:
		best = -o.y / dir.y
		n = Vector3.UP
		hit = true
	if top > 0.0 and dir.y > 0.0001 and (top - o.y) / dir.y < best:
		best = (top - o.y) / dir.y
		n = Vector3.DOWN
		hit = true
	var x := int(o.x)
	var z := int(o.z)
	var sx := 1 if dir.x > 0 else -1
	var sz := 1 if dir.z > 0 else -1
	var tx := INF if absf(dir.x) < 1e-6 else ((x + (1 if sx > 0 else 0)) - o.x) / dir.x
	var tz := INF if absf(dir.z) < 1e-6 else ((z + (1 if sz > 0 else 0)) - o.z) / dir.z
	var ddx := INF if absf(dir.x) < 1e-6 else absf(1.0 / dir.x)
	var ddz := INF if absf(dir.z) < 1e-6 else absf(1.0 / dir.z)
	var t := 0.0
	var side := 0
	for k in 240:
		if x < 0 or z < 0 or x >= W or z >= H or t > best:
			break
		var h := high[z * W + x]
		if h > 0.0:
			var y := o.y + dir.y * t
			if y < h and t > 0.0:
				return {"t": t, "n": Vector3(-sx, 0, 0) if side == 0 else Vector3(0, 0, -sz)}
			var out := minf(tx, tz)
			if y >= h and o.y + dir.y * out < h:
				return {"t": (h - o.y) / dir.y, "n": Vector3.UP}
		if tx < tz:
			t = tx
			tx += ddx
			x += sx
			side = 0
		else:
			t = tz
			tz += ddz
			z += sz
			side = 1
	return {"t": best, "n": n} if hit else {}

func sees(a: Vector3, b: Vector3) -> bool:
	var v := b - a
	var r := ray(a, v.normalized(), v.length())
	return r.is_empty() or r.t >= v.length() - 0.05

func _g(x: int, z: int) -> int:
	return ar.grid[z * W + x] if x >= 0 and z >= 0 and x < W and z < H else Arena.VOID

# ---------- Vỏ ----------
func _wall_mat() -> Material:
	if no in [8, 10]:
		return Kit.pbr("mossy_rock", 0.22, Color(0.55, 0.58, 0.5), 0.0, true)
	var wd := Kit.sets("a", look.wall[0])
	wd.merge(Kit.sets("b", look.wall[1]))
	wd["leak"] = load("res://mat/Leaking003_1K-JPG_Opacity.jpg")
	wd["paint"] = [0.35, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0][no]
	wd["band"] = [1.2, 1.75, 2.2, 1.6, 1.3, 2.6, 1.2, 1.0, 1.0, 2.1, 1.0, 1.2][no]
	wd["roof"] = rise
	wd["moss"] = 0.5 if no >= 6 else 0.0
	return Kit.shader("wall", wd)

## Tường: mỗi mép ô tường quay ra chỗ trống là một mặt phẳng, gộp các mép liền nhau.
func _walls() -> void:
	var m := _wall_mat()
	var cap := Kit.pbr("concrete_floor_damaged_01", 0.4, Color(0.4, 0.4, 0.4))
	var chunk := {}
	var tops := {}
	var span := ar.span
	for s: Array in [[0, 1], [0, -1], [1, 0], [-1, 0]]:   # hướng mặt tường quay ra
		var dx: int = s[0]
		var dz: int = s[1]
		for a in (H if dz != 0 else span):
			var b := 0
			var lim: int = span if dz != 0 else H
			while b < lim:
				var x := b if dz != 0 else a
				var z := a if dz != 0 else b
				if not _edge(x, z, dx, dz):
					b += 1
					continue
				var e := b
				while e < lim and e - b < CH and _edge(e if dz != 0 else a, a if dz != 0 else e, dx, dz):
					e += 1
				var key := "%d_%d" % [x / 16, z / 16]
				if not chunk.has(key):
					chunk[key] = Geo.begin()
				var l := float(e - b)
				var st: SurfaceTool = chunk[key]
				var o: Vector3
				var along: Vector3
				if dz > 0:
					o = Vector3(b, 0, a + 1)
					along = Vector3(l, 0, 0)
				elif dz < 0:
					o = Vector3(e, 0, a)
					along = Vector3(-l, 0, 0)
				elif dx > 0:
					o = Vector3(a + 1, 0, e)
					along = Vector3(0, 0, -l)
				else:
					o = Vector3(a, 0, b)
					along = Vector3(0, 0, l)
				if no in [8, 10]:
					_rock(st, o, along)
				else:
					Geo.quad(st, o + Vector3(0, -1.2 if wet else 0.0, 0), along, Vector3(0, rise + (1.2 if wet else 0.0), 0), Vector2(0, 0), Vector2(l, rise))
				if e - b >= 3:
					_occ(o + along * 0.5 + Vector3(0, rise * 0.5, 0), Vector3(l if dz != 0 else 0.1, rise, 0.1 if dz != 0 else l))
				b = e
	for k: String in chunk:
		if no in [8, 10]:
			(chunk[k] as SurfaceTool).generate_normals()
		Geo.done(chunk[k], m, self, true)
	if top <= 0.0 and not no in [8, 10]:   # mặt trên của tường ngoài trời
		var st := Geo.begin()
		for z in H:
			var x := 0
			while x < span:
				if _g(x, z) != Arena.WALL:
					x += 1
					continue
				var e := x
				while e < span and _g(e, z) == Arena.WALL:
					e += 1
				Geo.quad(st, Vector3(x, rise, z + 1), Vector3(e - x, 0, 0), Vector3(0, 0, -1), Vector2(x, z), Vector2(e, z + 1))
				x = e
		Geo.done(st, cap, self, false)

func _edge(x: int, z: int, dx: int, dz: int) -> bool:
	if _g(x, z) != Arena.WALL:
		return false
	var n := _g(x + dx, z + dz)
	return n != Arena.WALL and n != Arena.VOID and x + dx < ar.span

## Vách đá, rễ cây: mặt gồ ghề thay cho tường phẳng.
func _rock(st: SurfaceTool, o: Vector3, along: Vector3) -> void:
	var n := maxi(1, int(along.length() / 0.5))
	var rows := 9
	var out := along.normalized().cross(Vector3.UP)
	var pt := func(i: int, j: int) -> Vector3:
		var p := o + along * (float(i) / n) + Vector3(0, -1.2 + (rise + 1.2) * j / rows, 0)
		var q := p * 0.55
		var k := sin(q.x * 2.1 + q.y * 1.3) * cos(q.z * 1.9 - q.y * 0.9) * 0.5 + sin(q.x * 4.3 + q.z * 5.1 + q.y * 3.7) * 0.25
		var lean := 0.10 * j / rows
		return p - out * (0.25 + k * 0.45 + lean * 6.0) + Vector3(0, k * 0.5 if j == rows else 0.0, 0)
	st.set_smooth_group(0)
	for i in n:
		for j in rows:
			for v: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var p: Vector3 = pt.call(i + v[0], j + v[1])
				st.set_uv(Vector2(p.x + p.z, p.y))
				st.add_vertex(p)

func _occ(at: Vector3, size: Vector3) -> void:
	var oc := OccluderInstance3D.new()
	var bo := BoxOccluder3D.new()
	bo.size = size
	oc.occluder = bo
	oc.position = at
	add_child(oc)

func _floor() -> void:
	var fd := Kit.sets("a", look.floor[0])
	fd.merge(Kit.sets("b", look.floor[1]))
	fd["lines"] = 1.0 if no == 1 else 0.0
	fd["damp_k"] = [0.3, 1.0, 0.75, 0.6, 1.25, 1.1][no]
	var fm := Kit.shader("floor", fd)
	for cz in range(0, H, CH):
		for cx in range(0, ar.span, CH):
			var st := Geo.begin()
			var any := false
			for z in range(cz, mini(H, cz + CH)):
				var x := cx
				while x < cx + CH and x < ar.span:
					if _g(x, z) in [Arena.VOID, Arena.WALL]:
						x += 1
						continue
					var e := x
					while e < cx + CH and e < ar.span and not _g(e, z) in [Arena.VOID, Arena.WALL]:
						e += 1
					Geo.quad(st, Vector3(x, 0, z + 1), Vector3(e - x, 0, 0), Vector3(0, 0, -1), Vector2(x, z), Vector2(e, z + 1))
					any = true
					x = e
			if any:
				Geo.done(st, fm, self, false)

func _ceiling() -> void:
	var cm: Material = Kit.pbr("worn_corrugated_iron", 0.33, Color(0.42, 0.42, 0.44), 0.2) if no in [1, 2, 3] else Kit.pbr("concrete_layers_02", 0.3, Color(0.42, 0.42, 0.42))
	for cz in range(0, H, CH):
		for cx in range(0, ar.span, CH):
			var st := Geo.begin()
			Geo.quad(st, Vector3(cx, top, cz), Vector3(CH, 0, 0), Vector3(0, 0, CH), Vector2(cx, cz), Vector2(cx + CH, cz + CH))
			Geo.done(st, cm, self, false)
	var b := Geo.begin()
	Geo.uvk = 1.0
	b.set_color(Color(0.45, 0, 0))
	var iron := top > 5.0
	for x in range(6, ar.span, 8 if iron else 5):    # dầm trần
		if iron:
			Geo.block(b, Transform3D(Basis(), Vector3(x, top - 0.35, H * 0.5)), Vector3(0.05, 0.62, H - 2), 0.004)
			for y: float in [top - 0.05, top - 0.66]:
				Geo.block(b, Transform3D(Basis(), Vector3(x, y, H * 0.5)), Vector3(0.28, 0.035, H - 2), 0.004)
		else:
			Geo.block(b, Transform3D(Basis(), Vector3(x, top - 0.12, H * 0.5)), Vector3(0.3, 0.24, H - 2), 0.02)
	if iron:
		for z in range(4, H - 1, 4):
			Geo.block(b, Transform3D(Basis(), Vector3(ar.span * 0.5, top - 0.12, z)), Vector3(ar.span - 2, 0.12, 0.09), 0.004)
	Geo.done(b, Kit.metal(Color(0.23, 0.25, 0.27), 0.62), self, iron)
	Geo.uvk = 5.0
	var du: Array[Transform3D] = []      # ống gió
	var pp: Array[Transform3D] = []
	if iron:
		for z: float in ([18.1, 30.0] if no != 3 else [14.0]):
			for n in 28:
				du.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.0 + n * 1.8, top - 1.25, z)))
	else:
		for z: float in [6.6, 17.4, 21.6, 33.2]:
			for n in int((ar.span - 6) / 1.95):
				pp.append(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(3.0 + n * 1.95, top - 0.42, z)))
	Kit.many(self, "modular_airduct_rectangular_01", "tripple_01", du, Vector3(1.0, 0, 0.15), false)
	Kit.many(self, "modular_industrial_pipes_01", "pipe02", pp, Vector3(0.6, 0, 0), false)

# ---------- Bùn và nước (khu vực 2) ----------
func _bog() -> void:
	_ground()
	if ar.mire.has(Arena.WATER) or no == 10:
		water = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(ar.span + 60, H + 60) if top <= 0.0 else Vector2(ar.span, H)
		pm.subdivide_width = 60
		pm.subdivide_depth = 40
		water.mesh = pm
		water.material_override = Kit.shader("water", {})
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water.position = Vector3(ar.span * 0.5, water_y, H * 0.5)
		add_child(water)

func _ground() -> void:
	if ground:
		ground.queue_free()
	var fd := Kit.sets("a", look.floor[0])
	fd.merge(Kit.sets("b", look.floor[1]))
	fd.merge(Kit.sets("c", "brown_mud"))
	fd["hard"] = [0, 0, 0, 0, 0, 0, 0.85, 0.7, 0.0, 1.0, 0.25, 1.0][no]
	var st := Geo.begin()
	var x0 := 0 if top > 0.0 else -14
	var x1 := ar.span + (0 if top > 0.0 else 14)
	var z0 := 0 if top > 0.0 else -14
	var z1 := H + (0 if top > 0.0 else 14)
	var step := 0.5
	var nx := int((x1 - x0) / step) + 1
	var nz := int((z1 - z0) / step) + 1
	for z in nz:
		for x in nx:
			var p := Vector3(x0 + x * step, 0, z0 + z * step)
			var out := p.x < 1 or p.z < 1 or p.x > ar.span - 1 or p.z > H - 1
			var dp := dip(p.x, p.z) if not out else 0.0
			var lump := sin(p.x * 1.7 + p.z * 0.6) * 0.025 + sin(p.x * 0.7 - p.z * 1.9) * 0.03 + sin(p.x * 3.9 + p.z * 4.7) * 0.012
			p.y = -dp + lump * clampf(dp * 6.0 + (0.25 if no != 8 else 0.7), 0.0, 1.0)
			st.set_color(Color(clampf(dp / 0.12, 0.0, 1.0), clampf((dp - 0.2) / 0.4, 0.0, 1.0), 0))
			st.set_uv(Vector2(p.x, p.z))
			st.add_vertex(p)
	for z in nz - 1:
		for x in nx - 1:
			var a := z * nx + x
			for q: int in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	ground = Geo.done(st, Kit.shader("mud", fd), self, false)

# ---------- Container ----------
func _face(st: SurfaceTool, p: Array[Vector3], uv: Array[Vector2], c: Array[float]) -> void:
	var n := (p[1] - p[0]).cross(p[3] - p[0]).normalized()
	var t := (p[1] - p[0]).normalized()
	for i: int in [0, 2, 1, 0, 3, 2]:
		st.set_normal(n)
		st.set_tangent(Plane(t, 1.0))
		st.set_color(Color(c[i], 0, 0))
		st.set_uv(uv[i])
		st.add_vertex(p[i])

## Tấm tôn gân dập: từ o đi theo a (dài) và b (cao), gân lõm vào theo hướng ngược mặt.
func _ribs(st: SurfaceTool, o: Vector3, a: Vector3, b: Vector3, pitch := 0.262, deep := 0.036) -> void:
	var la := a.length()
	var lb := b.length()
	var ua := a / la
	var ub := b / lb
	var n := ua.cross(ub).normalized()
	var cnt := roundi(la / pitch)
	var pt := la / cnt
	var rows := [0.0, 0.10, 0.38, 0.86, 1.0]
	var cs := [0.95, 0.42, 0.12, 0.14, 0.72]
	for i in cnt:
		var x := i * pt
		var seg := [[0.0, 0.0], [pt * 0.36, 0.0], [pt * 0.5, deep], [pt * 0.86, deep], [pt, 0.0]]
		for s in 4:
			var p0: Vector3 = o + ua * (x + seg[s][0]) - n * seg[s][1]
			var p1: Vector3 = o + ua * (x + seg[s + 1][0]) - n * seg[s + 1][1]
			var u0: float = x + seg[s][0]
			var u1: float = x + seg[s + 1][0]
			for r in 4:
				var y0: float = rows[r] * lb
				var y1: float = rows[r + 1] * lb
				_face(st, [p0 + ub * y0, p1 + ub * y0, p1 + ub * y1, p0 + ub * y1], [Vector2(u0, -y0), Vector2(u1, -y0), Vector2(u1, -y1), Vector2(u0, -y1)], [cs[r], cs[r], cs[r + 1], cs[r + 1]])

static var _can: Mesh
var _shade := BoxMesh.new()
func _can_mesh() -> Mesh:
	if _can:
		return _can
	var st := Geo.begin()
	var L := 3.94
	var W := 1.92
	var H := BOX - 0.015
	var e := 0.05
	_ribs(st, Vector3(0.1, 0.14, W - e), Vector3(L - 0.2, 0, 0), Vector3(0, H - 0.24, 0))
	_ribs(st, Vector3(L - 0.1, 0.14, e), Vector3(-L + 0.2, 0, 0), Vector3(0, H - 0.24, 0))
	_ribs(st, Vector3(e, 0.14, 0.1), Vector3(0, 0, W - 0.2), Vector3(0, H - 0.24, 0))
	_ribs(st, Vector3(0.06, H - 0.03, W - 0.05), Vector3(L - 0.12, 0, 0), Vector3(0, 0, -W + 0.1), 0.33, 0.018)
	Geo.uvk = 1.0
	st.set_color(Color(0.62, 0, 0))
	for x: float in [0.055, L - 0.055]:   # bốn cột và tám góc đúc
		for z: float in [0.055, W - 0.055]:
			Geo.block(st, Transform3D(Basis(), Vector3(x, H * 0.5, z)), Vector3(0.11, H, 0.11), 0.012)
			for y: float in [0.06, H - 0.055]:
				Geo.block(st, Transform3D(Basis(), Vector3(x + (0.012 if x < 1 else -0.012), y, z + (0.012 if z < 1 else -0.012))), Vector3(0.165, 0.125, 0.165), 0.014)
	for z: float in [0.045, W - 0.045]:
		Geo.block(st, Transform3D(Basis(), Vector3(L * 0.5, 0.075, z)), Vector3(L - 0.2, 0.15, 0.07), 0.008)
		Geo.block(st, Transform3D(Basis(), Vector3(L * 0.5, H - 0.05, z)), Vector3(L - 0.2, 0.08, 0.07), 0.008)
	for y: float in [0.075, H - 0.055]:
		for x: float in [0.045, L - 0.05]:
			Geo.block(st, Transform3D(Basis(), Vector3(x, y, W * 0.5)), Vector3(0.08, 0.13, W - 0.2), 0.008)
	# hai cánh cửa ở đầu +x
	st.set_color(Color(0.22, 0, 0))
	for s in 2:
		var z0 := 0.115 + s * (W * 0.5 - 0.115)
		var dw := W * 0.5 - 0.12
		Geo.block(st, Transform3D(Basis(), Vector3(L - 0.075, H * 0.5, z0 + dw * 0.5)), Vector3(0.05, H - 0.27, dw), 0.006)
		st.set_color(Color(0.4, 0, 0))
		for q in 4:
			Geo.block(st, Transform3D(Basis(), Vector3(L - 0.046, 0.4 + q * 0.6, z0 + dw * 0.5)), Vector3(0.02, 0.17, dw - 0.10), 0.008)
		st.set_color(Color(0.66, 0, 0))
		for q in 2:
			var z := z0 + dw * (0.26 + q * 0.48)
			Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(L - 0.012, H * 0.5, z)), 0.017, 0.017, H - 0.16, 10)
			for y: float in [0.17, 0.8, 1.35, 1.9, H - 0.17]:
				Geo.block(st, Transform3D(Basis(), Vector3(L - 0.018, y, z)), Vector3(0.05, 0.06, 0.085), 0.008)
			Geo.block(st, Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(L + 0.004, 1.06, z + 0.13)), Vector3(0.014, 0.035, 0.30), 0.005)
		for q in 4:
			Geo.block(st, Transform3D(Basis(), Vector3(L - 0.04, 0.35 + q * 0.62, 0.125 if s == 0 else W - 0.125)), Vector3(0.05, 0.13, 0.05), 0.012)
		st.set_color(Color(0.22, 0, 0))
	Geo.uvk = 5.0
	var im := ImporterMesh.new()      # có bản thưa để vẽ ở xa
	st.index()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(25.0, 60.0, [])
	_can = im.get_mesh()
	return _can

const PAINT := [Color(0.16, 0.33, 0.50), Color(0.55, 0.13, 0.08), Color(0.14, 0.34, 0.22), Color(0.66, 0.43, 0.16), Color(0.42, 0.43, 0.42), Color(0.60, 0.26, 0.06)]
func _box(o: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _can_mesh()
	var c := rng.randi() % PAINT.size()
	mi.material_override = Kit.metal(PAINT[c], [0.36, 0.5, 0.66][rng.randi() % 3])
	mi.set_instance_shader_parameter("seed", rng.randf() * 9.0)
	var flip := rng.randf() < 0.5
	mi.transform = Transform3D(Basis(Vector3.UP, PI), o + Vector3(3.94, 0, 1.92)) if flip else Transform3D(Basis(), o)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var sh := MeshInstance3D.new()     # đổ bóng bằng một khối hộp trơn, nhẹ hơn nhiều so với vẽ lại từng gân tôn
	sh.mesh = _shade
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sh.position = o + Vector3(1.97, BOX * 0.5, 0.96)
	add_child(sh)
	if rng.randf() < 0.75:   # tên hãng in trên hông, ăn theo gân tôn
		mi.set_instance_shader_parameter("label", float(c % 4))

func _two(b: Array) -> bool:
	return (b[0] * 7 + b[1] * 13) % 9 < (5 if top > 5.5 or top <= 0.0 else 0) and no != 5

func _boxes() -> void:
	_shade.size = Vector3(3.80, BOX - 0.10, 1.78)
	for b: Array in ar.boxes:
		var x: int = b[0]
		var z: int = b[1]
		_box(Vector3(x + 0.03, 0, z + 0.04))
		var two := _two(b)
		if two:
			_box(Vector3(x + rng.randf_range(-0.05, 0.10), BOX, z + rng.randf_range(-0.02, 0.08)))
		_occ(Vector3(x + 2.0, BOX * (0.98 if two else 0.48), z + 1.0), Vector3(3.7, BOX * (1.96 if two else 0.96), 1.7))

# ---------- Thùng, máy, đồ vặt ----------
func _things() -> void:
	var done := {}
	for z in H:
		for x in ar.span:
			var g := _g(x, z)
			var c := z * W + x
			if done.has(c) or not g in [Arena.CRATE, Arena.RED, Arena.BLUE, Arena.MACHINE]:
				continue
			var at := Vector3(x + 0.5, 0, z + 0.5)
			if wet:
				at.y = -dip(at.x, at.z)
			var k := (x * 7 + z * 13) % 12
			match g:
				Arena.CRATE:
					if no == 8:
						_stump(at, k)
						continue
					_crate(at, k)
				Arena.RED, Arena.BLUE:
					var nm := "Barrel_01" if g == Arena.RED else "barrel_03"
					Kit.prop(self, nm, Kit.yaw(rng.randf() * 6.0, at + Vector3(-0.2, 0, -0.2)))
					Kit.prop(self, "Barrel_01" if k % 5 == 0 else nm, Kit.yaw(rng.randf() * 6.0, at + Vector3(0.25, 0, 0.24)))
					if k % 3 == 0:
						Kit.prop(self, "plastic_jerrycan" if k % 2 else "metal_jerrycan", Kit.yaw(rng.randf() * 6.0, at + Vector3(-0.22, 0, 0.26)), "", Vector3.ZERO, 26.0)
				Arena.MACHINE:
					var n := 1
					while _g(x + n, z) == Arena.MACHINE and n < 4:
						n += 1
					for q in n:
						done[c + q] = true
					_machine(at, n, k, z)

func _crate(at: Vector3, k: int) -> void:
	match k % 4:
		0:
			for y in 2:
				for q in 2:
					Kit.prop(self, "wooden_crate_02", Kit.yaw(rng.randf_range(-0.05, 0.05) + PI * (q % 2), at + Vector3(-0.235 + q * 0.47, y * 0.43, rng.randf_range(-0.02, 0.02)), 0.86))
			Kit.prop(self, "cardboard_box_01", Kit.yaw(rng.randf() * 6.0, at + Vector3(0.05, 0.84, 0.1)))
		1:
			for y in 3:
				for q in 4:
					if y < 2 or rng.randf() < 0.6:
						Kit.prop(self, "cardboard_box_01", Kit.yaw(PI * float(rng.randi() % 2) + rng.randf_range(-0.09, 0.09), at + Vector3(-0.23 + (q % 2) * 0.46, y * 0.335, -0.25 + (q / 2) * 0.5), 0.98))
		2:
			for y in 2:
				for q in 2:
					Kit.prop(self, "old_military_crate", Kit.yaw(PI * 0.5 + rng.randf_range(-0.05, 0.05), at + Vector3(-0.24 + q * 0.48, y * 0.36, 0), 1.2), "_a", Vector3(-0.5, 0, 0))
			Kit.prop(self, "ammo_box", Kit.yaw(1.1, at + Vector3(0.1, 0.72, 0.12), 1.3))
		3:
			_fit("wooden_military_crate", at, Vector3(0.95, 0.95, 0.9), rng.randf_range(-0.08, 0.08))

## Đặt một món cho vừa khít cỡ mong muốn, dù mô hình gốc to nhỏ thế nào.
func _fit(n: String, at: Vector3, size: Vector3, a := 0.0, to: Node3D = null, even := true, only := "") -> Node3D:
	var o := Kit.scene(n)
	var bb := AABB()
	var first := true
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if only != "" and not String(m.name).contains(only):
			m.free()
			continue
		var t := m.transform
		var q := m.get_parent()
		while q is Node3D and q != o:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		var b := t * m.mesh.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
		m.visibility_range_end = 50.0
	var s := size / bb.size
	if even:
		s = Vector3.ONE * minf(s.x, minf(s.y, s.z))
	var h := Node3D.new()
	h.transform = Transform3D(Basis(Vector3.UP, a), at)
	(to if to else self).add_child(h)
	var g := Node3D.new()
	g.scale = s
	h.add_child(g)
	g.add_child(o)
	o.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	return h

func _machine(at: Vector3, n: int, k: int, z: int) -> void:
	var mid := at + Vector3((n - 1) * 0.5, 0, 0)
	if no == 9 or no == 11 and n == 1:     # phòng nghiên cứu: tủ máy, bàn
		if n >= 2:
			_fit("metal_office_desk", mid, Vector3(n * 0.95, 0.85, 0.95), 0.0, null, false)
			_console(mid + Vector3(-0.3, 0.86, 0), Color(0.3, 1.0, 0.7))
		else:
			_fit("steel_frame_shelves_01", mid, Vector3(0.95, 1.35, 0.9))
		return
	if no in [0, 11]:
		_fit("metal_tool_chest", mid, Vector3(n * 0.95, 1.3, 0.9))
		return
	if n >= 3:
		_press_line(mid, n)
	elif n == 2:
		match k % 3:
			0:
				_fit("old_military_compressor", mid, Vector3(1.95, 1.4, 0.95))
			1:
				_fit("portable_generator", mid, Vector3(1.8, 1.3, 0.95))
			2:
				_press_line(mid, 2)
	else:
		match k % 4:
			0:
				_fit("drill_press_01", mid, Vector3(0.8, 1.6, 0.9), PI * float(z % 2))
			1:
				_fit("metal_tool_chest", mid, Vector3(0.95, 1.2, 0.9))
			2:
				_fit("exterior_aircon_unit", mid, Vector3(0.95, 1.1, 0.95))
			3:
				_fit("portable_welding_cart", mid, Vector3(0.9, 1.3, 0.9), rng.randf() * 6.0)

## Cỗ máy tự dựng: thân thép, bảng đèn, ống dẫn. Dài n ô.
func _press_line(mid: Vector3, n: int) -> void:
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(0.35, 0, 0))
	var l := n * 0.97
	Geo.block(st, Transform3D(Basis(), mid + Vector3(0, 0.42, 0)), Vector3(l, 0.84, 0.86), 0.02)
	Geo.block(st, Transform3D(Basis(), mid + Vector3(-l * 0.18, 1.06, -0.05)), Vector3(l * 0.55, 0.46, 0.62), 0.03)
	st.set_color(Color(0.7, 0, 0))
	for q in 2:
		Geo.tube(st, Transform3D(Basis(Vector3.UP, PI * 0.5), mid + Vector3(l * 0.28, 1.0 + q * 0.17, -0.16 + q * 0.3)), 0.055, 0.055, l * 0.42, 12)
	Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), mid + Vector3(l * 0.38, 1.05, 0.1)), 0.14, 0.14, 0.44, 18)
	for x in n * 2:
		Geo.block(st, Transform3D(Basis(), mid + Vector3(-l * 0.5 + 0.25 + x * 0.48, 0.42, 0.44)), Vector3(0.40, 0.62, 0.03), 0.008)
	Geo.uvk = 5.0
	Geo.done(st, Kit.metal([Color(0.20, 0.30, 0.26), Color(0.42, 0.30, 0.10), Color(0.26, 0.29, 0.33)][int(mid.x + mid.z) % 3], 0.5), self)
	_console(mid + Vector3(-l * 0.2, 0.95, 0.27), [Color(1.0, 0.5, 0.15), Color(0.35, 1.0, 0.5), Color(1.0, 0.2, 0.12)][int(mid.x) % 3])

## Mặt đồng hồ và đèn báo nhỏ.
func _console(at: Vector3, c: Color) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, 0.02)
	for q in 4:
		Kit.mesh(self, b, Kit.flat(c if q % 2 == 0 else c.darkened(0.7), 2.5 if q % 2 == 0 else 0.3), Transform3D(Basis(), at + Vector3(-0.18 + q * 0.12, 0.12, 0.02)), false)

func _stump(at: Vector3, k: int) -> void:
	var a: Array = [["tree_stump_01", Vector3(1.2, 1.1, 1.2)], ["tree_stump_02", Vector3(1.25, 1.0, 1.25)], ["root_cluster_01", Vector3(1.6, 1.2, 1.6)], ["dead_tree_trunk", Vector3(3.2, 1.3, 1.4)]][k % 4]
	_fit(a[0], at + Vector3(0, -0.06, 0), a[1], rng.randf() * 6.0)

func _litter() -> void:
	var safe := no in [0, 11]
	var picks: Array = [["trashbag", 0.8], ["cement_bag", 0.9], ["old_tyre", 1.0], ["metal_jerrycan", 0.9], ["cardboard_box_01", 0.9], ["plastic_crate_02", 1.0], ["propane_tank", 0.8], ["trashbag", 0.95], ["cardboard_box_01", 1.0]]
	for n in (150 if not safe else 36) if no != 8 else 0:
		var p := Vector3(rng.randf_range(2, ar.span - 2), 0, rng.randf_range(2, H - 2))
		var c := i(int(p.x), int(p.z))
		if ar.grid[c] != Arena.FLOOR or ar.belt[c] != 0 or ar.lift.grow(16).has_point(Vector2(p.x, p.z) * 16.0) or ar.entry.grow(16).has_point(Vector2(p.x, p.z) * 16.0) or wet and ar.mire[c] != Arena.DRY:
			continue
		var side := Vector3.ZERO
		for v: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			if _g(int(p.x + v.x * 0.75), int(p.z + v.z * 0.75)) in [Arena.WALL, Arena.BOX]:
				side = v
		if side == Vector3.ZERO:
			continue
		if side.x != 0.0:
			p.x = floorf(p.x) + (0.72 if side.x > 0 else 0.28)
		else:
			p.z = floorf(p.z) + (0.72 if side.z > 0 else 0.28)
		if ar.spots.any(func(s: Array) -> bool: return Kit.v3(s[1]).distance_to(p) < 1.6):
			continue
		var it: Array = picks[rng.randi() % picks.size()]
		if it[0] == "old_tyre":
			Kit.prop(self, it[0], Transform3D(Basis(Vector3.UP, rng.randf() * 6.0) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0.08, 0)), "", Vector3.ZERO, 26.0)
		else:
			Kit.prop(self, it[0], Kit.yaw(rng.randf() * 6.0, p, it[1]), "", Vector3.ZERO, 26.0)
	if safe:
		return
	var st := Geo.begin()
	var wd := Geo.begin()
	for n in 260:
		var p := Vector3(rng.randf_range(2, ar.span - 2), 0, rng.randf_range(2, H - 2))
		if _g(int(p.x), int(p.z)) != Arena.FLOOR or ar.belt[i(int(p.x), int(p.z))] != 0 or wet and ar.mire[i(int(p.x), int(p.z))] != Arena.DRY:
			continue
		var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
		if n % 3 == 0:
			Geo.block(wd, Transform3D(bs, p + Vector3(0, 0.014, 0)), Vector3(0.09, 0.022, rng.randf_range(0.2, 0.9)), 0.003)
		else:
			Geo.block(st, Transform3D(bs, p + Vector3(0, 0.015, 0)), Vector3(rng.randf_range(0.03, 0.12), 0.03, rng.randf_range(0.03, 0.11)), 0.008)
	Geo.done(st, Kit.pbr("concrete_floor_damaged_01", 0.4, Color(0.8, 0.8, 0.8)), self)
	Geo.done(wd, Geo.mat("stock", 0.9), self)

# ---------- Đèn ----------
func _lamps() -> void:
	var pp: Array[Transform3D] = []
	var rods := Geo.begin()
	var up := top if top > 0.0 else 0.0
	var hang := minf(top - 0.5, 4.6) if top > 0.0 else 4.8
	var n := 0
	for a: Array in ar.lamps:
		var p := Kit.v3(a[0])
		var small: bool = a[3] < 1.0        # đèn báo nhỏ ở cầu dao, bàn máy: chỉ là ánh sáng màu thấp
		if small:
			Kit.omni(self, p + Vector3(0, 1.8, 0.4), a[2], a[1] * 3.0, 4.5, 1.5)
			continue
		var at := Vector3(p.x, hang, p.z)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.5, 0.5, 0.47)
		m.emission_enabled = true
		m.emission = look.lamp
		var bx := CapsuleMesh.new()
		bx.radius = 0.024
		bx.height = 0.96
		if top > 0.0:
			pp.append(Transform3D(Basis(), at + Vector3(0, 0.73, 0)))
			if up - at.y > 0.8:
				for q: float in [-0.36, 0.36]:
					Geo.tube(rods, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(at.x + q, (at.y + 0.73 + up) * 0.5, at.z)), 0.006, 0.006, up - at.y - 0.73, 6, false)
			for q: float in [-0.055, 0.055]:
				Kit.mesh(self, bx, m, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(0, 0.035, q)), false)
		else:
			_mast(p, hang, m)
		var l := SpotLight3D.new()
		l.position = at + Vector3(0, -0.02, 0)
		l.rotation.x = -PI * 0.5
		l.spot_angle = 64.0
		l.spot_angle_attenuation = 0.7
		l.spot_range = maxf(8.0, hang + 5.0)
		l.spot_attenuation = 1.0
		l.light_color = (a[2] as Color).lerp(look.lamp, 0.65)
		l.light_size = 0.12
		l.shadow_bias = 0.05
		l.shadow_blur = 1.5
		l.light_volumetric_fog_energy = 1.4
		add_child(l)
		lamps.append({"l": l, "m": m, "at": at, "e": 0.0, "src": ar.lamps.find(a), "flick": rng.randf(), "t": rng.randf() * 9.0, "k": clampf(a[1] / 0.45, 0.5, 1.4)})
		n += 1
	Geo.done(rods, Geo.mat("steel", 0.7, 0.3), self, false)
	Kit.many(self, "caged_hanging_light", "", pp)
	if top > 0.0 and no in [1, 2]:      # mái tôn thủng: ánh trăng rọi thành cột
		for a: Array in [[15.5, 13.2, 0.10], [36.0, 8.4, -0.12], [50.5, 22.8, 0.08], [24.0, 28.5, -0.08], [6.0, 33.0, 0.05]]:
			var l := SpotLight3D.new()
			l.position = Vector3(a[0], top + 2.5, a[1])
			l.rotation = Vector3(-PI * 0.5 + a[2], 0, a[2])
			l.spot_angle = 13.0
			l.spot_angle_attenuation = 0.4
			l.spot_range = top + 5.5
			l.spot_attenuation = 0.35
			l.light_color = Color(0.55, 0.72, 1.0)
			l.light_energy = 5.0
			l.light_volumetric_fog_energy = 3.0
			add_child(l)
			moons.append(l)
			var q := QuadMesh.new()
			q.size = Vector2(1.7, 1.3)
			Kit.mesh(self, q, Kit.flat(Color(0.16, 0.22, 0.34), 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(a[0], top - 0.01, a[1])), false)

## Đèn ngoài trời: cột đứng ở chỗ không ai đi qua (trong tường, trên container, dưới nước), tay đèn vươn ra. Không có chỗ thì treo trên dây cáp.
func _mast(p: Vector3, h: float, m: Material) -> void:
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(0.5, 0, 0))
	var foot := Vector3.INF
	for r in 9:
		for k in 16:
			var a := k * TAU / 16.0
			var q := p + Vector3(cos(a), 0, sin(a)) * (r * 0.5)
			var c := i(int(q.x), int(q.z))
			if ar.grid[c] in [Arena.WALL, Arena.MACHINE, Arena.CRATE] or wet and ar.mire[c] == Arena.WATER and ar.grid[c] == Arena.FLOOR and not ar.floats.size() > 0 and no != 7:
				foot = q
				break
		if foot != Vector3.INF:
			break
	if foot != Vector3.INF:
		var g := ar.grid[i(int(foot.x), int(foot.z))]
		var base := -dip(foot.x, foot.z) - 0.4 if g != Arena.WALL else rise - 0.6
		var top_h := maxf(h, base + 1.2) if g == Arena.WALL else h
		Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(foot.x, (top_h + base) * 0.5, foot.z)), 0.045, 0.06, top_h - base, 10)
		Things.rod(st, Vector3(foot.x, top_h, foot.z), Vector3(p.x, h + 0.12, p.z), 0.028, 8)
	else:
		for x: float in [-1.0, 1.0]:
			Things.rod(st, Vector3(p.x, h + 0.12, p.z), Vector3(p.x + x * 9.0, h + 1.2, p.z + 2.0 * x), 0.010, 5)
			Things.rod(st, Vector3(p.x + x * 9.0, h + 1.2, p.z + 2.0 * x), Vector3(p.x + x * 30.0, h + 6.0, p.z + 7.0 * x), 0.010, 5)
	Geo.block(st, Transform3D(Basis(), Vector3(p.x, h + 0.05, p.z)), Vector3(0.42, 0.10, 0.26), 0.02)
	Geo.uvk = 5.0
	Geo.done(st, Kit.metal(Color(0.24, 0.27, 0.27), 0.6), self)
	var b := BoxMesh.new()
	b.size = Vector3(0.34, 0.03, 0.2)
	Kit.mesh(self, b, m, Transform3D(Basis(), Vector3(p.x, h - 0.012, p.z)), false)

## Đèn chập chờn, tắt hẳn khi tầng tối.
func light_step(dt: float, eye: Vector3) -> void:
	var on := 1.0
	if ar.dark:      # tầng hầm: trạm điện chạy thì đèn quanh đó sáng lại
		on = 1.0
	for a: Dictionary in lamps:
		a.t += dt
		var e := 1.0
		if is_instance_valid(game.intro) and a.src < game.lights.size():      # cảnh cắt đang tắt bật đèn của sân
			var q: Array = game.lights[a.src]
			a.e = clampf(q[0].energy / maxf(0.01, q[1]), 0.0, 1.6)
			a.l.visible = a.e > 0.02
			a.l.light_energy = a.e * look.e * a.k
			a.m.emission_energy_multiplier = a.e * 9.0
			continue
		var f: float = a.flick
		if f > 0.78:
			e = 1.0 if sin(a.t * 23.0) + sin(a.t * 7.3) * 1.2 + sin(a.t * 1.7) * 1.1 > 0.0 else 0.06
		elif fmod(a.t, 9.0 + f * 12.0) < 0.35:
			e = 0.25 if fmod(a.t, 0.12) < 0.06 else 0.9
		if absf(e - a.e) > 0.5 and a.at.distance_to(eye) < 9.0 and randf() < 0.3:
			Sfx.play("tink", Vector2(a.at.x, a.at.z) * 16.0, -14.0)
		a.e = e * on
		a.l.visible = a.e > 0.02 and a.at.distance_to(eye) < 30.0
		a.l.light_energy = a.e * look.e * a.k
		a.m.emission_energy_multiplier = a.e * 9.0
	_far_t -= dt
	if _far_t <= 0.0:   # chỉ vài đèn gần nhất đổ bóng cho nhẹ máy
		_far_t = 0.35
		var near_l := lamps.filter(func(x: Dictionary) -> bool: return x.l.visible)
		near_l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.at.distance_squared_to(eye) < y.at.distance_squared_to(eye))
		for q in near_l.size():
			near_l[q].l.shadow_enabled = q < shadows
	for q: Dictionary in doors:
		q.k = move_toward(q.k, q.open, dt * 0.9)
		for x: Array in q.leaf:
			x[0].position = (x[1] as Vector3).lerp(x[2], smoothstep(0.0, 1.0, q.k))

# ---------- Thang máy và cửa lớn ----------
func _lifts() -> void:
	for r: Rect2 in ([ar.entry, ar.lift] if ar.entry != ar.lift else [ar.lift]):
		if r.size == Vector2.ZERO or no == 10:
			continue
		var c := Kit.v3(r.get_center())
		if wet:
			_gate(r, r == ar.lift)
			continue
		var st := Geo.begin()
		Geo.uvk = 1.0
		st.set_color(Color(0.4, 0, 0))
		Geo.block(st, Transform3D(Basis(), c + Vector3(0, 0.02, 0)), Vector3(3.96, 0.05, 2.96), 0.012)
		for x: float in [-1.96, 1.96]:
			for z: float in [-1.46, 1.46]:
				Geo.block(st, Transform3D(Basis(), c + Vector3(x, 1.35, z)), Vector3(0.10, 2.7, 0.10), 0.01)
			Geo.block(st, Transform3D(Basis(), c + Vector3(x, 2.66, 0)), Vector3(0.10, 0.12, 2.9), 0.01)
		for z: float in [-1.46, 1.46]:
			Geo.block(st, Transform3D(Basis(), c + Vector3(0, 2.66, z)), Vector3(3.9, 0.12, 0.10), 0.01)
		Geo.done(st, Kit.metal(Color(0.50, 0.40, 0.08), 0.42), self)
		var g := Geo.begin()          # lồng thép hai bên
		for x: float in [-1.96, 1.96]:
			for q in 13:
				Geo.tube(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(x, 1.35, -1.35 + q * 0.225)), 0.009, 0.009, 2.5, 6, false)
			for y: float in [0.5, 1.1, 1.7, 2.3]:
				Geo.tube(g, Transform3D(Basis(), c + Vector3(x, y, 0)), 0.009, 0.009, 2.8, 6, false)
		Geo.uvk = 5.0
		Geo.done(g, Geo.mat("steel", 0.6, 0.5), self)
		var fl := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(3.86, 2.86)
		fl.mesh = pm
		fl.material_override = Kit.pbr("metal_plate", 1.0, Color(0.7, 0.7, 0.7), 0.5)
		fl.position = c + Vector3(0, 0.05, 0)
		add_child(fl)

## Cửa lớn ở khu vực 2: khung bê tông, hai cánh thép trượt sang hai bên.
func _gate(r: Rect2, out: bool) -> void:
	var c := Kit.v3(Vector2(r.get_center().x, r.position.y))
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(0.35, 0, 0))
	for x: float in [-2.2, 2.2]:
		Geo.block(st, Transform3D(Basis(), c + Vector3(x, 1.8, 0.1)), Vector3(0.5, 3.8, 0.7), 0.03)
	Geo.block(st, Transform3D(Basis(), c + Vector3(0, 3.6, 0.1)), Vector3(4.9, 0.5, 0.75), 0.03)
	Geo.done(st, Kit.metal(Color(0.34, 0.30, 0.12), 0.6), self)
	var leaf := []
	for s: float in [-1.0, 1.0]:
		var q := Geo.begin()
		q.set_color(Color(0.3, 0, 0))
		Geo.block(q, Transform3D(Basis(), Vector3(0, 1.7, 0)), Vector3(1.98, 3.4, 0.14), 0.02)
		q.set_color(Color(0.7, 0, 0))
		for y in 4:
			Geo.block(q, Transform3D(Basis(), Vector3(0, 0.4 + y * 0.85, 0.09)), Vector3(1.8, 0.10, 0.06), 0.01)
		Geo.block(q, Transform3D(Basis(Vector3.BACK, 0.7 * s), Vector3(0, 1.7, 0.09)), Vector3(0.12, 3.0, 0.05), 0.01)
		var m := Geo.done(q, Kit.metal(Color(0.28, 0.33, 0.28), 0.62), self)
		var shut := c + Vector3(s * 1.0, 0, 0.12)
		m.position = shut
		leaf.append([m, shut, shut + Vector3(s * 1.85, 0, 0.0)])
	Geo.uvk = 5.0
	doors.append({"leaf": leaf, "k": 0.0, "open": 0.0, "out": out})

# ---------- Băng chuyền (tầng 2) ----------
var belt_mat: ShaderMaterial
func _belts() -> void:
	belt_mat = Kit.shader("belt", Kit.sets("a", "metal_grate_rusty"))
	var rail := Geo.begin()
	Geo.uvk = 1.0
	rail.set_color(Color(0.5, 0, 0))
	for z in H:
		var x := 0
		while x < ar.span:
			var k := ar.belt[z * W + x]
			if k == 0 or ar.belt[(z - 1) * W + x] != 0:
				x += 1
				continue
			var e := x
			while e < ar.span and ar.belt[z * W + e] == k:
				e += 1
			var st := Geo.begin()
			Geo.quad(st, Vector3(x, 0.035, z + 2), Vector3(e - x, 0, 0), Vector3(0, 0, -2), Vector2(x * k, 0), Vector2(e * k, 2))
			var mi := Geo.done(st, belt_mat, self, false)
			mi.set_instance_shader_parameter("dir", float(k))
			for q: float in [z + 0.02, z + 1.98]:
				Geo.block(rail, Transform3D(Basis(), Vector3((x + e) * 0.5, 0.03, q)), Vector3(e - x, 0.075, 0.07), 0.01)
			x = e
	Geo.done(rail, Kit.metal(Color(0.55, 0.42, 0.06), 0.45), self)
	Geo.uvk = 5.0

func _mesh(m: Mesh, mt: Material, xf: Transform3D) -> MeshInstance3D:
	return Kit.mesh(self, m, mt, xf)
