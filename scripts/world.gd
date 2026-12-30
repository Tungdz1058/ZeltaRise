class_name World
extends Node3D
## Kho hàng: dựng từ đúng bản đồ tầng 1 của game 2D, mỗi ô là 1 mét. Va chạm và tia đạn tính thẳng trên lưới ô.
const TOP := 8.0        # trần cao
const BOX := 2.6        # một tầng container
const CH := 6           # chia sàn thành mảng nhỏ để mỗi mảng nhận đủ đèn
var w := 0
var d := 0
var cell := PackedStringArray()
var high := PackedFloat32Array()
var lamps: Array = []         # {l: đèn, m: vật liệu bóng, on, flick, zone}
var breakers: Array[Dictionary] = []
var start := Vector3(4.0, 0, 2.5)
var lift := Rect2(54, 32, 4, 3)
var lift_door: Node3D
var lift_light := OmniLight3D.new()
var moons: Array[SpotLight3D] = []
var floods: Array = []
var _far_t := 0.0
var shadows := 3            # số đèn trần gần nhất được đổ bóng
var _flow := PackedInt32Array()
var _goal := -1

func _init() -> void:
	cell = FileAccess.get_file_as_string("res://map.txt").split("\n")
	w = cell[0].length()
	d = cell.size()
	high.resize(w * d)
	for z in d:
		for x in w:
			high[z * w + x] = {"#": TOP, "B": BOX, "c": 1.0, "r": 0.95, "b": 0.95, "f": 1.7, "s": 1.9}.get(cell[z][x], 0.0)

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	_shell()
	_boxes(rng)
	_props(rng)
	_lamps(rng)
	_lift()

func i(x: int, z: int) -> int:
	return clampi(z, 0, d - 1) * w + clampi(x, 0, w - 1)

func solid(x: float, z: float) -> bool:
	return high[i(int(x), int(z))] > 0.0

func hit_circle(x: float, z: float, r: float) -> bool:
	for a: Array in [[-r, -r], [r, -r], [-r, r], [r, r], [0.0, -r], [0.0, r], [-r, 0.0], [r, 0.0]]:
		var k := 0.74 if a[0] != 0.0 and a[1] != 0.0 else 1.0
		if solid(x + a[0] * k, z + a[1] * k):
			return true
	return false

func slide(p: Vector3, v: Vector3, r: float) -> Vector3:
	var n := maxi(1, ceili(Vector2(v.x, v.z).length() / 0.2))
	for k in n:
		if not hit_circle(p.x + v.x / n, p.z, r):
			p.x += v.x / n
		if not hit_circle(p.x, p.z + v.z / n, r):
			p.z += v.z / n
	return p

## Tia bắn vào tường, thùng, sàn, trần. Trả về {t, n, y}.
func ray(o: Vector3, dir: Vector3, far := 90.0) -> Dictionary:
	var best := far
	var n := -dir
	var hit := false
	if dir.y < -0.0001 and -o.y / dir.y < best:
		best = -o.y / dir.y
		n = Vector3.UP
		hit = true
	if dir.y > 0.0001 and (TOP - o.y) / dir.y < best:
		best = (TOP - o.y) / dir.y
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
	for k in 200:
		if x < 0 or z < 0 or x >= w or z >= d or t > best:
			break
		var h := high[z * w + x]
		if h > 0.0:
			var y := o.y + dir.y * t
			if y < h and t > 0.0:
				return {"t": t, "n": Vector3(-sx, 0, 0) if side == 0 else Vector3(0, 0, -sz), "k": cell[z][x]}
			var out := minf(tx, tz)
			if y >= h and o.y + dir.y * out < h:
				return {"t": (h - o.y) / dir.y, "n": Vector3.UP, "k": cell[z][x]}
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
	return {"t": best, "n": n, "k": "."} if hit else {}

func sees(a: Vector3, b: Vector3) -> bool:
	var v := b - a
	var r := ray(a, v.normalized(), v.length())
	return r.is_empty() or r.t >= v.length() - 0.05

## Bản đồ khoảng cách tới người chơi, zombie cứ đi theo số nhỏ dần.
func update_flow(p: Vector3) -> void:
	var g := i(int(p.x), int(p.z))
	if g == _goal:
		return
	_goal = g
	_flow = flow_from(g)

func flow_from(g: int) -> PackedInt32Array:
	var o := PackedInt32Array()
	o.resize(w * d)
	o.fill(9999)
	o[g] = 0
	var q := PackedInt32Array([g])
	var k := 0
	while k < q.size():
		var c := q[k]
		k += 1
		for s: int in [1, -1, w, -w]:
			if high[c + s] <= 0.0 and o[c + s] == 9999:
				o[c + s] = o[c] + 1
				q.append(c + s)
	return o

func way(p: Vector3, f: PackedInt32Array = _flow) -> Vector3:
	var x := int(p.x)
	var z := int(p.z)
	var best := f[i(x, z)]
	var to := Vector2i(x, z)
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := i(x + dx, z + dz)
			if high[c] > 0.0 or dx != 0 and dz != 0 and (high[i(x + dx, z)] > 0.0 or high[i(x, z + dz)] > 0.0):
				continue
			if f[c] < best:
				best = f[c]
				to = Vector2i(x + dx, z + dz)
	return Vector3(to.x + 0.5 - p.x, 0, to.y + 0.5 - p.z).normalized() if to != Vector2i(x, z) else Vector3.ZERO

func dist(p: Vector3) -> int:
	return _flow[i(int(p.x), int(p.z))] if _flow.size() > 0 else 9999

func far_cell(from: Vector3, near: float, far: float) -> Vector3:
	for k in 80:
		var x := randi_range(1, w - 2)
		var z := randi_range(1, d - 2)
		var p := Vector3(x + 0.5, 0, z + 0.5)
		var l := p.distance_to(from)
		if high[i(x, z)] > 0.0 or l < near or l > far or hit_circle(p.x, p.z, 0.4) or lift.has_point(Vector2(p.x, p.z)):
			continue
		if l < 26.0 and sees(from + Vector3(0, 1.6, 0), p + Vector3(0, 1.4, 0)):
			continue
		return p
	return Vector3.INF

# ---------- Dựng hình ----------
static func pic(n: String) -> Texture2D:
	return load("res://mat/%s.jpg" % n)

static func shader(f: String, set: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % f)
	for k: String in set:
		m.set_shader_parameter(k, set[k])
	m.set_shader_parameter("noise", load("res://tex/noise.png"))
	if f == "metal":
		m.set_shader_parameter("labels", load("res://tex/labels.png"))
	return m

static func _sets(a: String, n: String) -> Dictionary:
	return {a + "_c": pic(n + "_diff"), a + "_n": pic(n + "_nor_gl"), a + "_m": pic(n + "_arm")}

static func metal(tint: Color, rust := 0.5) -> ShaderMaterial:
	var key := "metal%s%s" % [tint, rust]
	if not Geo._mats.has(key):
		var d := _sets("p", "green_metal_rust")
		d.merge(_sets("r", "rusty_metal_04" if rust < 0.45 else "rust_coarse_01"))
		d.tint = tint
		d.rust = rust
		Geo._mats[key] = shader("metal", d)
	return Geo._mats[key]

static func pbr(n: String, k: float, tint := Color.WHITE, metallic := 0.0) -> StandardMaterial3D:
	var key := "pbr%s%s%s" % [n, k, tint]
	if not Geo._mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = pic(n + "_diff")
		m.albedo_color = tint
		m.normal_enabled = true
		m.normal_texture = pic(n + "_nor_gl")
		m.roughness_texture = pic(n + "_arm")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = metallic
		m.ao_enabled = true
		m.ao_texture = pic(n + "_arm")
		m.uv1_scale = Vector3.ONE * k
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Geo._mats[key] = m
	return Geo._mats[key]

func _shell() -> void:
	var fd := _sets("a", "garage_floor")
	fd.merge(_sets("b", "concrete_floor_damaged_01"))
	var fm := shader("floor", fd)
	var wd := _sets("a", "painted_concrete")
	wd.merge(_sets("b", "concrete_layers_02"))
	wd["leak"] = load("res://mat/Leaking003_1K-JPG_Opacity.jpg")
	var wm := shader("wall", wd)
	var cm := pbr("worn_corrugated_iron", 0.33, Color(0.42, 0.42, 0.44), 0.2)
	for cz in range(0, d, CH):
		for cx in range(0, w, CH):
			var f := Geo.begin()
			var a := Vector3(cx, 0, cz)
			var sx := minf(CH, w - cx)
			var sz := minf(CH, d - cz)
			Geo.quad(f, a + Vector3(0, 0, sz), Vector3(sx, 0, 0), Vector3(0, 0, -sz), Vector2(a.x, a.z), Vector2(a.x + sx, a.z + sz))
			Geo.done(f, fm, self, false)
			var c := Geo.begin()
			Geo.quad(c, a + Vector3(0, TOP, 0), Vector3(sx, 0, 0), Vector3(0, 0, sz), Vector2(a.x, a.z), Vector2(a.x + sx, a.z + sz))
			Geo.done(c, cm, self, false)
	for k in range(1, w - 1, CH):
		var l := minf(CH, w - 1 - k)
		for s in 2:
			var st := Geo.begin()
			if s == 0:
				Geo.quad(st, Vector3(k, 0, 1), Vector3(l, 0, 0), Vector3(0, TOP, 0), Vector2(k, 0), Vector2(k + l, TOP))
			else:
				Geo.quad(st, Vector3(k + l, 0, d - 1), Vector3(-l, 0, 0), Vector3(0, TOP, 0), Vector2(k, 0), Vector2(k + l, TOP))
			Geo.done(st, wm, self, false)
	for k in range(1, d - 1, CH):
		var l := minf(CH, d - 1 - k)
		for s in 2:
			var st := Geo.begin()
			if s == 0:
				Geo.quad(st, Vector3(1, 0, k + l), Vector3(0, 0, -l), Vector3(0, TOP, 0), Vector2(k, 0), Vector2(k + l, TOP))
			else:
				Geo.quad(st, Vector3(w - 1, 0, k), Vector3(0, 0, l), Vector3(0, TOP, 0), Vector2(k, 0), Vector2(k + l, TOP))
			Geo.done(st, wm, self, false)
	Geo.uvk = 1.0
	# dầm chữ I, thanh giằng, cột áp tường
	var b := Geo.begin()
	b.set_color(Color(0.45, 0, 0))
	for x in range(6, w, 8):
		Geo.block(b, Transform3D(Basis(), Vector3(x, TOP - 0.35, d * 0.5)), Vector3(0.05, 0.62, d - 2), 0.004)
		for y: float in [TOP - 0.05, TOP - 0.66]:
			Geo.block(b, Transform3D(Basis(), Vector3(x, y, d * 0.5)), Vector3(0.28, 0.035, d - 2), 0.004)
		for z: float in [1.14, d - 1.14]:
			Geo.block(b, Transform3D(Basis(), Vector3(x, TOP * 0.5, z)), Vector3(0.24, TOP, 0.03), 0.004)
			Geo.block(b, Transform3D(Basis(), Vector3(x, TOP * 0.5, z + (0.12 if z < 5 else -0.12))), Vector3(0.24, TOP, 0.03), 0.004)
			Geo.block(b, Transform3D(Basis(), Vector3(x, TOP * 0.5, z)), Vector3(0.03, TOP, 0.22), 0.004)
	for z in range(4, d - 1, 4):
		Geo.block(b, Transform3D(Basis(), Vector3(w * 0.5, TOP - 0.12, z)), Vector3(w - 2, 0.12, 0.09), 0.004)
	Geo.done(b, metal(Color(0.23, 0.25, 0.27), 0.62), self, true)
	Geo.uvk = 5.0
	# ống nước dọc tường
	var pp: Array[Transform3D] = []
	for z: float in [1.32, d - 1.32]:
		for n in int((w - 4) / 1.95):
			pp.append(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(3.0 + n * 1.95, 4.7, z)))
	for x: float in [1.32, w - 1.32]:
		for n in int((d - 4) / 1.95):
			pp.append(Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), Vector3(x, 5.1, 3.0 + n * 1.95)))
	_many("modular_industrial_pipes_01", "pipe02", pp, Vector3(0.6, 0, 0))
	var pv: Array[Transform3D] = []
	for a: Array in [[9.4, 1.25], [27.4, 1.25], [44.6, 1.25], [13.3, d - 1.25], [38.2, d - 1.25]]:
		for q in 5:
			pv.append(Transform3D(Basis(), Vector3(a[0], 0.97 + q * 1.95, a[1])))
	_many("modular_industrial_pipes_01", "pipe02", pv, Vector3(0.6, 0, 0))
	var du: Array[Transform3D] = []
	for n in 28:
		du.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(4.0 + n * 1.8, 6.75, 18.1)))
	_many("modular_airduct_rectangular_01", "tripple_01", du, Vector3(1.0, 0, 0.15))

## Nhiều bản sao của một món, vẽ một lượt cho nhẹ.
func _many(n: String, part: String, at: Array[Transform3D], off := Vector3.ZERO) -> void:
	var o: Node = load("res://lite/%s.scn" % n).instantiate()
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if not String(m.name).ends_with(part):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m.mesh
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i] * Transform3D(Basis(), off) * m.transform)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		add_child(mi)
	o.free()

## Đặt một món đồ thật. only: chỉ giữ các mảnh có tên chứa chuỗi này. mid: dời tâm mảnh về gốc.
func prop(n: String, xf: Transform3D, only := "", mid := Vector3.ZERO, far := 45.0) -> Node3D:
	var o: Node3D = load("res://lite/%s.scn" % n).instantiate()
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if only != "" and not String(m.name).contains(only):
			m.free()
			continue
		m.visibility_range_end = far
	var h := Node3D.new()
	h.transform = xf
	add_child(h)
	h.add_child(o)
	o.position = -mid
	return h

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
func _box(o: Vector3, rng: RandomNumberGenerator) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _can_mesh()
	var c := rng.randi() % PAINT.size()
	mi.material_override = metal(PAINT[c], [0.36, 0.5, 0.66][rng.randi() % 3])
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

func _boxes(rng: RandomNumberGenerator) -> void:
	_shade.size = Vector3(3.80, BOX - 0.10, 1.78)
	for z in range(1, d - 1):
		for x in range(1, w - 1):
			if cell[z][x] != "B" or cell[z - 1][x] == "B" or (x > 0 and cell[z][x - 1] == "B" and (x - _row_start(x, z)) % 4 != 0):
				continue
			_box(Vector3(x + 0.03, 0, z + 0.04), rng)
			var two := false
			if rng.randf() < 0.55:   # chồng tầng hai, lệch một chút
				_box(Vector3(x + rng.randf_range(-0.05, 0.10), BOX, z + rng.randf_range(-0.02, 0.08)), rng)
				for zz in 2:
					for xx in 4:
						high[(z + zz) * w + x + xx] = BOX * 2.0
				two = true
			var oc := OccluderInstance3D.new()     # thứ nằm sau container thì khỏi vẽ
			var bo := BoxOccluder3D.new()
			bo.size = Vector3(3.7, BOX * (1.96 if two else 0.96), 1.7)
			oc.occluder = bo
			oc.position = Vector3(x + 2.0, bo.size.y * 0.5, z + 1.0)
			add_child(oc)

func _row_start(x: int, z: int) -> int:
	while x > 0 and cell[z][x - 1] == "B":
		x -= 1
	return x

func _props(rng: RandomNumberGenerator) -> void:
	var yaw := func(a: float, p: Vector3, s := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), p)
	var kc := 0
	for z in d:
		for x in w:
			var k := cell[z][x]
			var at := Vector3(x + 0.5, 0, z + 0.5)
			if k == "c":
				kc += 1
				match kc % 3:
					0:
						for y in 2:
							for q in 2:
								prop("wooden_crate_02", yaw.call(rng.randf_range(-0.05, 0.05) + PI * (q % 2), at + Vector3(-0.235 + q * 0.47, y * 0.43, rng.randf_range(-0.02, 0.02)), 0.86))
						prop("cardboard_box_01", yaw.call(rng.randf() * 6.0, at + Vector3(0.05, 0.84, 0.1)))
					1:
						for y in 3:
							for q in 4:
								if y < 2 or rng.randf() < 0.6:
									prop("cardboard_box_01", yaw.call(PI * float(rng.randi() % 2) + rng.randf_range(-0.09, 0.09), at + Vector3(-0.23 + (q % 2) * 0.46, y * 0.335, -0.25 + (q / 2) * 0.5), 0.98))
					2:
						for y in 2:
							for q in 2:
								prop("old_military_crate", yaw.call(PI * 0.5 + rng.randf_range(-0.05, 0.05), at + Vector3(-0.24 + q * 0.48, y * 0.36, 0), 1.2), "_a", Vector3(-0.5, 0, 0))
						prop("ammo_box", yaw.call(1.1, at + Vector3(0.1, 0.72, 0.12), 1.3))
			elif k in ["r", "b"]:
				var nm := "Barrel_01" if k == "r" else "barrel_03"
				prop(nm, yaw.call(rng.randf() * 6.0, at + Vector3(-0.2, 0, -0.2)))
				prop("Barrel_01" if rng.randf() < 0.4 else nm, yaw.call(rng.randf() * 6.0, at + Vector3(0.25, 0, 0.24)))
				if rng.randf() < 0.6:
					prop("Barrel_01", Transform3D(Basis(Vector3.UP, rng.randf() * 6.0) * Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0, 0.28, 0.9 if not solid(at.x, at.z + 1.0) else -0.9)))
			elif k == "s":
				prop("worn_metal_rack", yaw.call(0.0 if z < 5 else PI, at + Vector3(0, 0, -0.18 if z < 5 else 0.18)))
				for y: float in [0.08, 0.62, 1.18]:
					for q in 2:
						if rng.randf() < 0.8:
							var it: Array = [["cardboard_box_01", 0.9], ["metal_jerrycan", 0.9], ["plastic_crate_02", 0.85], ["ammo_box", 1.2], ["propane_tank", 0.75], ["industrial_pastic_container", 0.8]][rng.randi() % 6]
							prop(it[0], yaw.call(PI * 0.5 + rng.randf_range(-0.2, 0.2), at + Vector3(-0.21 + q * 0.42, y, -0.18 if z < 5 else 0.18), it[1]), "", Vector3.ZERO, 26.0)
			elif k == "f":
				_breaker(at, breakers.size())
	# đồ vứt lăn lóc sát chân tường và container, không chắn đường
	for n in 210:
		var p := Vector3(rng.randf_range(1.3, w - 1.3), 0, rng.randf_range(1.3, d - 1.3))
		if high[i(int(p.x), int(p.z))] > 0.0 or lift.grow(0.5).has_point(Vector2(p.x, p.z)):
			continue
		var side := Vector3.ZERO
		for v: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			if solid(p.x + v.x * 0.75, p.z + v.z * 0.75):
				side = v
		if side == Vector3.ZERO:
			continue
		if side.x != 0.0:
			p.x = floorf(p.x) + (0.72 if side.x > 0 else 0.28)
		else:
			p.z = floorf(p.z) + (0.72 if side.z > 0 else 0.28)
		var it: Array = [["trashbag", 0.8, 0.0], ["cement_bag", 0.9, 0.0], ["old_tyre", 1.0, 1.0], ["metal_jerrycan", 0.9, 0.0], ["cardboard_box_01", 0.9, 0.0], ["plastic_crate_02", 1.0, 0.0], ["propane_tank", 0.8, 0.0], ["trashbag", 0.95, 0.0], ["cardboard_box_01", 1.0, 0.0]][rng.randi() % 9]
		if it[2] > 0.0:
			prop(it[0], Transform3D(Basis(Vector3.UP, rng.randf() * 6.0) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 0.08, 0)), "", Vector3.ZERO, 26.0)
		else:
			prop(it[0], yaw.call(rng.randf() * 6.0, p, it[1]), "", Vector3.ZERO, 26.0)
	for a: Array in [[6.7, 1.02, 0.0], [31.3, 1.02, 0.0], [22.6, d - 1.02, PI], [47.4, d - 1.02, PI]]:
		prop("korean_fire_extinguisher_01", yaw.call(a[2], Vector3(a[0], 0, a[1] + (0.2 if a[2] == 0.0 else -0.2))))
	prop("portable_generator", yaw.call(0.4, Vector3(1.75, 0, 4.9)))
	prop("hand_truck", yaw.call(2.7, Vector3(5.6, 0, 1.35)))
	prop("overhead_crane", yaw.call(0.0, Vector3(31.0, TOP - 1.35, 13.4)), "", Vector3.ZERO, 90.0)
	# rác vụn
	var st := Geo.begin()
	var wd := Geo.begin()
	for n in 260:
		var p := Vector3(rng.randf_range(1.3, w - 1.3), 0, rng.randf_range(1.3, d - 1.3))
		if high[i(int(p.x), int(p.z))] > 0.0:
			continue
		var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
		if n % 3 == 0:
			Geo.block(wd, Transform3D(bs, p + Vector3(0, 0.014, 0)), Vector3(0.09, 0.022, rng.randf_range(0.2, 0.9)), 0.003)
		elif n % 3 == 1:
			Geo.tube(st, Transform3D(bs, p + Vector3(0, 0.012, 0)), 0.011, 0.011, rng.randf_range(0.2, 0.9), 8)
		else:
			Geo.block(st, Transform3D(bs, p + Vector3(0, 0.015, 0)), Vector3(rng.randf_range(0.03, 0.10), 0.03, rng.randf_range(0.03, 0.09)), 0.008)
	Geo.done(st, pbr("concrete_floor_damaged_01", 0.4, Color(0.8, 0.8, 0.8)), self)
	Geo.done(wd, Geo.mat("stock", 0.9), self)

func _breaker(at: Vector3, n: int) -> void:
	var to := Vector3(0, 0, 1)
	for v: Vector3 in [Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		if not solid(at.x + v.x, at.z + v.z) and at.distance_to(Vector3(w * 0.5, 0, d * 0.5)) > (at + v).distance_to(Vector3(w * 0.5, 0, d * 0.5)):
			to = v
	var bs := Basis(Vector3.UP, atan2(to.x, to.z))
	prop("utility_box_02", Transform3D(bs.scaled(Vector3(1.02, 1.35, 1.02) if to.x == 0.0 else Vector3(1.02, 1.35, 1.02)), at))
	var nd := Node3D.new()
	nd.transform = Transform3D(bs, at)
	add_child(nd)
	var st := Geo.begin()
	Geo.uvk = 2.0
	st.set_color(Color(0.3, 0, 0))
	Geo.block(st, Transform3D(Basis(), Vector3(0, 1.12, 0.24)), Vector3(0.3, 0.42, 0.10), 0.012)
	Geo.done(st, metal(Color(0.5, 0.33, 0.02), 0.3), nd)
	var lv := Node3D.new()
	lv.position = Vector3(0, 1.12, 0.29)
	lv.rotation.x = -0.7
	nd.add_child(lv)
	var s2 := Geo.begin()
	s2.set_color(Color(0.1, 0, 0))
	Geo.tube(s2, Transform3D(Basis(), Vector3(0, 0, 0.13)), 0.014, 0.014, 0.26, 12)
	Geo.block(s2, Transform3D(Basis(), Vector3(0, 0, 0.28)), Vector3(0.15, 0.04, 0.04), 0.012)
	Geo.uvk = 5.0
	Geo.done(s2, metal(Color(0.55, 0.03, 0.02), 0.2), lv)
	prop("industrial_wall_lamp", Transform3D(bs.scaled(Vector3.ONE * 0.62), at + Vector3(0, 1.72, 0) + to * 0.05))
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.07, 0.04)
	l.light_energy = 1.4
	l.omni_range = 5.0
	l.light_volumetric_fog_energy = 2.0
	l.light_size = 0.05
	l.position = Vector3(0, 1.85, 0.42)
	nd.add_child(l)
	var bulb := SphereMesh.new()
	bulb.radius = 0.035
	bulb.height = 0.12
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.1, 0.02, 0.02)
	bm.emission_enabled = true
	bm.emission = l.light_color
	bm.emission_energy_multiplier = 5.0
	var o := MeshInstance3D.new()
	o.mesh = bulb
	o.material_override = bm
	o.position = Vector3(0, 1.72, 0.10)
	nd.add_child(o)
	breakers.append({"at": at, "front": at + to * 1.1, "lever": lv, "light": l, "mat": bm, "on": false, "k": 0.0})

func _lamps(rng: RandomNumberGenerator) -> void:
	var rods := Geo.begin()
	var pp: Array[Transform3D] = []
	var n := 0
	for z in [2.5, 7.5, 12.5, 17.5, 22.5, 27.5, 34.0]:
		for x in range(5 + (n % 2) * 5, w - 2, 10):
			var at := Vector3(x, 5.2, z)
			pp.append(Transform3D(Basis(), at + Vector3(0, 0.73, 0)))
			for q: float in [-0.36, 0.36]:
				Geo.tube(rods, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + q, (5.93 + TOP) * 0.5, z)), 0.006, 0.006, TOP - 5.93, 6, false)
			var bx := CapsuleMesh.new()
			bx.radius = 0.024
			bx.height = 0.96
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.5, 0.5, 0.47)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.83, 0.58)
			m.emission_energy_multiplier = 0.0
			for q: float in [-0.055, 0.055]:
				_mesh(bx, m, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(0, 0.035, q)))
			var l := SpotLight3D.new()
			l.position = at + Vector3(0, -0.02, 0)
			l.rotation.x = -PI * 0.5
			l.spot_angle = 64.0
			l.spot_angle_attenuation = 0.7
			l.spot_range = 11.0
			l.spot_attenuation = 1.1
			l.light_color = Color(1.0, 0.80, 0.55)
			l.light_energy = 0.0
			l.light_size = 0.12
			l.shadow_bias = 0.05
			l.shadow_blur = 1.5
			l.light_volumetric_fog_energy = 1.6
			l.visible = false
			add_child(l)
			var alive := rng.randf()
			lamps.append({"l": l, "m": m, "at": at, "on": alive < 0.2, "flick": 1.0 if alive < 0.09 else rng.randf_range(0.0, 0.5), "dead": alive > 0.74, "t": rng.randf() * 9.0, "e": 0.0})
		n += 1
	Geo.done(rods, Geo.mat("steel", 0.7, 0.3), self, false)
	_many("caged_hanging_light", "", pp)
	# mái tôn thủng: ánh trăng lạnh rọi xuống thành cột
	for a: Array in [[15.5, 13.2, 0.10], [36.0, 8.4, -0.12], [50.5, 22.8, 0.08], [24.0, 28.5, -0.08], [6.0, 23.0, 0.05]]:
		var l := SpotLight3D.new()
		l.position = Vector3(a[0], TOP + 2.5, a[1])
		l.rotation = Vector3(-PI * 0.5 + a[2], 0, a[2])
		l.spot_angle = 13.0
		l.spot_angle_attenuation = 0.4
		l.spot_range = 13.5
		l.spot_attenuation = 0.35
		l.light_color = Color(0.55, 0.72, 1.0)
		l.light_energy = 5.0
		l.light_volumetric_fog_energy = 3.2
		l.light_size = 0.1
		l.shadow_enabled = false
		add_child(l)
		moons.append(l)
		var q := QuadMesh.new()
		q.size = Vector2(1.7, 1.3)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.16, 0.22, 0.34)
		_mesh(q, m, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(a[0], TOP - 0.01, a[1])))
	# đèn công trường còn sáng
	for a: Array in [[2.4, 9.2, 1.2], [57.2, 29.4, -2.2]]:
		var at := Vector3(a[0], 0, a[1])
		var h := prop("flood_lights", Transform3D(Basis(Vector3.UP, a[2]), at), "floor_double_a", Vector3(-2.0, 0, 0.98))
		floods.append(h)
		var l := SpotLight3D.new()
		l.position = Vector3(0, 0.24, 0.16)
		l.rotation = Vector3(0.22, PI, 0)
		l.spot_angle = 50.0
		l.spot_range = 15.0
		l.spot_attenuation = 1.0
		l.light_color = Color(1.0, 0.93, 0.80)
		l.light_energy = 5.0
		l.light_size = 0.12
		l.light_volumetric_fog_energy = 1.4
		l.shadow_enabled = true
		h.add_child(l)

func _mesh(m: Mesh, mt: Material, xf: Transform3D) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mt
	o.transform = xf
	add_child(o)
	return o

## Đèn chập chờn, buồn tắt là tắt.
func light_step(dt: float, eye: Vector3) -> void:
	for a: Dictionary in lamps:
		var e := 0.0
		if a.on and not a.dead:
			a.t += dt
			e = 1.0
			var f: float = a.flick
			if f > 0.55:
				e = 1.0 if sin(a.t * 23.0) + sin(a.t * 7.3) * 1.2 + sin(a.t * 1.7) * 1.1 > 0.2 else 0.06
			elif fmod(a.t, 9.0 + f * 12.0) < 0.35:
				e = 0.25 if fmod(a.t, 0.12) < 0.06 else 0.9
		if absf(e - a.e) > 0.5 and a.at.distance_to(eye) < 9.0 and randf() < 0.3:
			Snd.at("tink", a.at, -16.0, 0.7)
		a.e = e
		var near: bool = a.at.distance_to(eye) < 28.0
		a.l.visible = e > 0.02 and near
		a.l.light_energy = e * 7.5
		a.m.emission_energy_multiplier = e * 9.0
	_far_t -= dt
	if _far_t <= 0.0:   # chỉ vài đèn gần nhất đổ bóng cho nhẹ máy
		_far_t = 0.35
		var near_l := lamps.filter(func(x: Dictionary) -> bool: return x.l.visible)
		near_l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.at.distance_squared_to(eye) < y.at.distance_squared_to(eye))
		for q in near_l.size():
			near_l[q].l.shadow_enabled = q < shadows
		for m in moons:
			m.shadow_enabled = shadows > 3 and Vector2(m.position.x - eye.x, m.position.z - eye.z).length() < 12.0
		for h in floods:
			for l: SpotLight3D in h.find_children("*", "SpotLight3D", true, false):
				l.shadow_enabled = shadows > 0 and h.position.distance_to(eye) < 16.0
				l.visible = h.position.distance_to(eye) < 34.0
	for b: Dictionary in breakers:
		if not b.on:
			b.light.light_energy = 0.5 + 1.6 * absf(sin(Time.get_ticks_msec() * 0.003))
		b.lever.rotation.x = lerpf(b.lever.rotation.x, 0.75 if b.on else -0.7 + b.k * 0.6, minf(1.0, dt * 9.0))

func power(at: Vector3, r: float) -> void:
	for a: Dictionary in lamps:
		if a.at.distance_to(at) < r:
			a.on = true

func _lift() -> void:
	var c := Vector3(lift.get_center().x, 0, lift.get_center().y)
	var st := Geo.begin()
	st.set_color(Color(0.4, 0, 0))
	for x: float in [lift.position.x, lift.end.x]:
		for z: float in [lift.position.y, lift.end.y]:
			Geo.block(st, Transform3D(Basis(), Vector3(x, 1.7, z)), Vector3(0.16, 3.4, 0.16), 0.02)
	for z: float in [lift.position.y, lift.end.y]:
		Geo.block(st, Transform3D(Basis(), Vector3(c.x, 3.35, z)), Vector3(lift.size.x, 0.2, 0.14), 0.02)
	for x: float in [lift.position.x, lift.end.x]:
		Geo.block(st, Transform3D(Basis(), Vector3(x, 3.35, c.z)), Vector3(0.14, 0.2, lift.size.y), 0.02)
	for k in 14:   # lưới ba mặt
		var t := (k + 1) / 15.0
		Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lerpf(lift.position.x, lift.end.x, t), 1.7, lift.end.y)), 0.014, 0.014, 3.3, 5, false)
		Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(lift.end.x, 1.7, lerpf(lift.position.y, lift.end.y, t))), 0.014, 0.014, 3.3, 5, false)
	Geo.block(st, Transform3D(Basis(), Vector3(c.x, 0.03, c.z)), Vector3(lift.size.x, 0.06, lift.size.y), 0.02)
	Geo.done(st, metal(Color(0.42, 0.30, 0.04), 0.45), self)
	var sh := Geo.begin()
	Geo.quad(sh, Vector3(lift.end.x - 0.03, 0.06, lift.position.y), Vector3(0, 0, lift.size.y), Vector3(0, 3.2, 0), Vector2.ZERO, Vector2(1.0, 1.06))
	Geo.done(sh, pbr("worn_shutter", 1.5, Color(0.8, 0.8, 0.8), 0.3), self)
	lift_light.position = Vector3(c.x, 2.9, c.z)
	lift_light.light_color = Color(1, 0.15, 0.1)
	lift_light.light_energy = 0.8
	lift_light.omni_range = 6.0
	add_child(lift_light)
