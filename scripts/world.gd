class_name World
extends Node3D
## Kho hàng: dựng từ đúng bản đồ tầng 1 của game 2D, mỗi ô là 1 mét. Va chạm và tia đạn tính thẳng trên lưới ô.
const TOP := 7.0        # trần cao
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
var _flow := PackedInt32Array()
var _goal := -1

func _init() -> void:
	cell = FileAccess.get_file_as_string("res://map.txt").split("\n")
	w = cell[0].length()
	d = cell.size()
	high.resize(w * d)
	for z in d:
		for x in w:
			high[z * w + x] = {"#": TOP, "B": BOX, "c": 1.0, "r": 0.95, "b": 0.95, "f": 1.7}.get(cell[z][x], 0.0)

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
func _shell() -> void:
	for cz in range(0, d, CH):
		for cx in range(0, w, CH):
			var f := Geo.begin()
			var a := Vector3(cx, 0, cz)
			var sx := minf(CH, w - cx)
			var sz := minf(CH, d - cz)
			Geo.quad(f, a + Vector3(0, 0, sz), Vector3(sx, 0, 0), Vector3(0, 0, -sz), Vector2(a.x, a.z) / 5.0, Vector2(a.x + sx, a.z + sz) / 5.0)
			Geo.done(f, Geo.mat("floor", 1.0), self, false)
			var c := Geo.begin()
			Geo.quad(c, a + Vector3(0, TOP, 0), Vector3(sx, 0, 0), Vector3(0, 0, sz), Vector2(a.x, a.z) / 4.0, Vector2(a.x + sx, a.z + sz) / 4.0)
			Geo.done(c, Geo.mat("door", 0.9, 0.2, Vector3.ONE, Color(0.35, 0.35, 0.38)), self, false)
	var m := Geo.mat("wall", 0.92)
	for k in range(1, w - 1, CH):
		var l := minf(CH, w - 1 - k)
		for s in 2:
			var st := Geo.begin()
			if s == 0:
				Geo.quad(st, Vector3(k, 0, 1), Vector3(l, 0, 0), Vector3(0, TOP, 0), Vector2(k / 5.0, 0), Vector2((k + l) / 5.0, 1))
			else:
				Geo.quad(st, Vector3(k + l, 0, d - 1), Vector3(-l, 0, 0), Vector3(0, TOP, 0), Vector2(k / 5.0, 0), Vector2((k + l) / 5.0, 1))
			Geo.done(st, m, self, false)
	for k in range(1, d - 1, CH):
		var l := minf(CH, d - 1 - k)
		for s in 2:
			var st := Geo.begin()
			if s == 0:
				Geo.quad(st, Vector3(1, 0, k + l), Vector3(0, 0, -l), Vector3(0, TOP, 0), Vector2(k / 5.0, 0), Vector2((k + l) / 5.0, 1))
			else:
				Geo.quad(st, Vector3(w - 1, 0, k), Vector3(0, 0, l), Vector3(0, TOP, 0), Vector2(k / 5.0, 0), Vector2((k + l) / 5.0, 1))
			Geo.done(st, m, self, false)
	# dầm trần và ống
	var b := Geo.begin()
	for x in range(6, w, 8):
		Geo.block(b, Transform3D(Basis(), Vector3(x, TOP - 0.25, d * 0.5)), Vector3(0.25, 0.5, d - 2), 0.02)
	for z: float in [1.4, d - 1.4]:
		Geo.tube(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w * 0.5, 4.6, z)), 0.14, 0.14, w - 2, 8, false)
		Geo.tube(b, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(w * 0.5, 4.95, z)), 0.07, 0.07, w - 2, 8, false)
	Geo.done(b, Geo.mat("steel", 0.7, 0.4, Vector3.ONE * 0.4), self, false)

func _box(o: Vector3, l: float, dp: float, kind: String, flip: bool) -> void:
	var side := Geo.mat(kind, 0.7, 0.25)
	var st := Geo.begin()
	var y := Vector3(0, BOX - 0.02, 0)
	var u := l / 4.0
	Geo.quad(st, o + Vector3(0, 0, dp), Vector3(l, 0, 0), y, Vector2(0, 0), Vector2(u, 1))
	Geo.quad(st, o + Vector3(l, 0, 0), Vector3(-l, 0, 0), y, Vector2(0, 0), Vector2(u, 1))
	Geo.quad(st, o + y + Vector3(0, 0, dp), Vector3(l, 0, 0), Vector3(0, 0, -dp), Vector2(0, 0.1), Vector2(u, 0.7))
	var bk := o + (Vector3(0, 0, 0) if flip else Vector3(l, 0, dp))
	Geo.quad(st, bk, Vector3(0, 0, dp) if flip else Vector3(0, 0, -dp), y, Vector2(0.03, 0), Vector2(0.5, 1))
	Geo.done(st, side, self)
	var dr := Geo.begin()
	var fr := o + (Vector3(l, 0, dp) if flip else Vector3.ZERO)
	Geo.quad(dr, fr, Vector3(0, 0, -dp) if flip else Vector3(0, 0, dp), y, Vector2.ZERO, Vector2.ONE)
	var tint: Color = {"c_blue": Color(0.4, 0.62, 0.75), "c_red": Color(0.75, 0.36, 0.28), "c_green": Color(0.45, 0.62, 0.45), "c_sand": Color(0.8, 0.68, 0.45)}[kind]
	Geo.done(dr, Geo.mat("door", 0.7, 0.25, Vector3.ONE, tint), self)

func _boxes(rng: RandomNumberGenerator) -> void:
	var kinds := ["c_blue", "c_red", "c_green", "c_sand"]
	for z in range(1, d - 1):
		for x in range(1, w - 1):
			if cell[z][x] != "B" or cell[z - 1][x] == "B" or (x > 0 and cell[z][x - 1] == "B" and (x - _row_start(x, z)) % 4 != 0):
				continue
			_box(Vector3(x + 0.03, 0, z + 0.04), 3.94, 1.92, kinds[rng.randi() % 4], rng.randf() < 0.5)
			if rng.randf() < 0.55:   # chồng tầng hai, lệch một chút
				_box(Vector3(x + rng.randf_range(-0.05, 0.12), BOX, z + rng.randf_range(-0.02, 0.1)), 3.94, 1.92, kinds[rng.randi() % 4], rng.randf() < 0.5)
				for zz in 2:
					for xx in 4:
						high[(z + zz) * w + x + xx] = BOX * 2.0

func _row_start(x: int, z: int) -> int:
	while x > 0 and cell[z][x - 1] == "B":
		x -= 1
	return x

func _props(rng: RandomNumberGenerator) -> void:
	for z in d:
		for x in w:
			var k := cell[z][x]
			var at := Vector3(x + 0.5, 0, z + 0.5)
			if k == "c":
				var b := BoxMesh.new()
				b.size = Vector3(0.96, 0.98, 0.96)
				_mesh(b, Geo.mat("wood", 0.85, 0.0, Vector3(3, 2, 1)), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)), at + Vector3(0, 0.49, 0)))
				if rng.randf() < 0.6:
					var s := BoxMesh.new()
					s.size = Vector3.ONE * 0.62
					_mesh(s, Geo.mat("wood", 0.85, 0.0, Vector3(3, 2, 1)), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)), at + Vector3(0, 1.29, 0)))
			elif k in ["r", "b"]:
				for q in 2:
					var c := CylinderMesh.new()
					c.top_radius = 0.29
					c.bottom_radius = 0.29
					c.height = 0.92
					c.radial_segments = 20
					_mesh(c, Geo.mat("barrel", 0.6, 0.3, Vector3(2, 1, 1), Color.WHITE if k == "r" else Color(0.45, 0.6, 0.75)), Transform3D(Basis(Vector3.UP, rng.randf() * 6.0), at + Vector3(-0.2 + q * 0.42, 0.46, -0.16 + q * 0.3)))
			elif k == "f":
				_breaker(at, breakers.size())
	# rác trên sàn: ván gãy, ống, mảnh vụn
	var st := Geo.begin()
	var wd := Geo.begin()
	for n in 170:
		var p := Vector3(rng.randf_range(1.3, w - 1.3), 0, rng.randf_range(1.3, d - 1.3))
		if high[i(int(p.x), int(p.z))] > 0.0:
			continue
		var bs := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
		if n % 3 == 0:
			Geo.block(wd, Transform3D(bs, p + Vector3(0, 0.02, 0)), Vector3(0.11, 0.03, rng.randf_range(0.3, 1.1)), 0.004)
		elif n % 3 == 1:
			Geo.tube(st, Transform3D(bs, p + Vector3(0, 0.025, 0)), 0.02, 0.02, rng.randf_range(0.3, 1.2), 6)
		else:
			Geo.block(st, Transform3D(bs, p + Vector3(0, 0.03, 0)), Vector3(rng.randf_range(0.05, 0.16), 0.06, rng.randf_range(0.05, 0.14)), 0.01)
	Geo.done(st, Geo.mat("steel", 0.8, 0.3), self)
	Geo.done(wd, Geo.mat("stock", 0.9), self)

func _mesh(m: Mesh, mt: Material, xf: Transform3D) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = mt
	o.transform = xf
	add_child(o)
	return o

func _breaker(at: Vector3, n: int) -> void:
	var to := Vector3(0, 0, 1)
	for v: Vector3 in [Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)]:
		if not solid(at.x + v.x, at.z + v.z) and at.distance_to(Vector3(w * 0.5, 0, d * 0.5)) > (at + v).distance_to(Vector3(w * 0.5, 0, d * 0.5)):
			to = v
	var nd := Node3D.new()
	nd.transform = Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), at)
	add_child(nd)
	var st := Geo.begin()
	Geo.block(st, Transform3D(Basis(), Vector3(0, 0.85, 0)), Vector3(0.86, 1.7, 0.6), 0.02)
	Geo.block(st, Transform3D(Basis(), Vector3(0, 1.1, 0.31)), Vector3(0.6, 0.8, 0.05), 0.015)
	Geo.done(st, Geo.mat("door", 0.6, 0.4, Vector3.ONE * 0.5, Color(0.85, 0.75, 0.3)), nd)
	var lv := Node3D.new()
	lv.position = Vector3(0, 1.1, 0.35)
	lv.rotation.x = -0.7
	nd.add_child(lv)
	var s2 := Geo.begin()
	Geo.tube(s2, Transform3D(Basis(), Vector3(0, 0, 0.16)), 0.018, 0.018, 0.32, 8)
	Geo.block(s2, Transform3D(Basis(), Vector3(0, 0, 0.34)), Vector3(0.16, 0.05, 0.05), 0.01)
	Geo.done(s2, Geo.mat("barrel", 0.5, 0.2), lv)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.12, 0.08)
	l.light_energy = 0.9
	l.omni_range = 3.4
	l.position = Vector3(0, 1.85, 0.4)
	nd.add_child(l)
	var bulb := SphereMesh.new()
	bulb.radius = 0.05
	bulb.height = 0.1
	var bm := StandardMaterial3D.new()
	bm.emission_enabled = true
	bm.emission = l.light_color
	bm.emission_energy_multiplier = 3.0
	var o := MeshInstance3D.new()
	o.mesh = bulb
	o.material_override = bm
	o.position = Vector3(0, 1.75, 0.2)
	nd.add_child(o)
	breakers.append({"at": at, "front": at + to * 1.1, "lever": lv, "light": l, "mat": bm, "on": false, "k": 0.0})

func _lamps(rng: RandomNumberGenerator) -> void:
	var bodies := Geo.begin()
	var n := 0
	for z in [2.5, 7.5, 12.5, 17.5, 22.5, 27.5, 34.0]:
		for x in range(5 + (n % 2) * 5, w - 2, 10):
			var at := Vector3(x, 5.2, z)
			Geo.block(bodies, Transform3D(Basis(), at + Vector3(0, 0.08, 0)), Vector3(1.3, 0.1, 0.24), 0.02)
			Geo.tube(bodies, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(0.5, 0.9, 0)), 0.01, 0.01, 1.7, 4, false)
			Geo.tube(bodies, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(-0.5, 0.9, 0)), 0.01, 0.01, 1.7, 4, false)
			var bx := BoxMesh.new()
			bx.size = Vector3(1.15, 0.05, 0.12)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.3, 0.3, 0.28)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.86, 0.62)
			m.emission_energy_multiplier = 0.0
			_mesh(bx, m, Transform3D(Basis(), at))
			var l := SpotLight3D.new()
			l.position = at + Vector3(0, -0.05, 0)
			l.rotation.x = -PI * 0.5
			l.spot_angle = 62.0
			l.spot_range = 8.5
			l.spot_attenuation = 0.8
			l.light_color = Color(1.0, 0.82, 0.58)
			l.light_energy = 0.0
			l.visible = false
			add_child(l)
			var alive := rng.randf()
			lamps.append({"l": l, "m": m, "at": at, "on": alive < 0.14, "flick": 1.0 if alive < 0.1 else rng.randf_range(0.0, 0.5), "dead": alive > 0.74, "t": rng.randf() * 9.0, "e": 0.0})
		n += 1
	Geo.done(bodies, Geo.mat("steel", 0.7, 0.3), self, false)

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
		var near: bool = a.at.distance_to(eye) < 34.0
		a.l.visible = e > 0.02 and near
		a.l.light_energy = e * 3.2
		a.m.emission_energy_multiplier = e * 2.6
	for b: Dictionary in breakers:
		if not b.on:
			b.light.light_energy = 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() * 0.003))
		b.lever.rotation.x = lerpf(b.lever.rotation.x, 0.75 if b.on else -0.7 + b.k * 0.6, minf(1.0, dt * 9.0))

func power(at: Vector3, r: float) -> void:
	for a: Dictionary in lamps:
		if a.at.distance_to(at) < r:
			a.on = true

func _lift() -> void:
	var c := Vector3(lift.get_center().x, 0, lift.get_center().y)
	var st := Geo.begin()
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
	Geo.done(st, Geo.mat("steel", 0.6, 0.5, Vector3.ONE * 0.6), self)
	lift_light.position = Vector3(c.x, 2.9, c.z)
	lift_light.light_color = Color(1, 0.15, 0.1)
	lift_light.light_energy = 0.8
	lift_light.omni_range = 6.0
	add_child(lift_light)
