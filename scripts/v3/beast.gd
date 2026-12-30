class_name Beast
extends Node3D
## Kẻ Vồ: mô hình có xương riêng nên mọi động tác tính bằng mã. Bốn chân bám đất, thân uốn theo nhịp phi.
const K := 2.15                       # phóng to so với mô hình gốc
## Mỗi chi là hai khúc cứng nối nhau ở khớp: [khúc trên], [khúc dưới], đầu chi.
const LIMB := [[[21], [22, 23, 24], 25], [[53], [54, 55], 56], [[13, 14, 15], [16, 17], 18], [[76, 77, 78], [79, 80], 81]]
const HOME := [Vector3(0.315, 0.036, -0.175), Vector3(0.315, 0.05, 0.175), Vector3(-0.27, 0.066, -0.125), Vector3(-0.27, 0.066, 0.125)]
const REACH := 0.145
const GALLOP := [0.0, 0.13, 0.52, 0.65]
const WALK := [0.0, 0.5, 0.75, 0.25]
const SPINE := [6, 7, 8, 9, 10, 11]
var sk: Skeleton3D
var arm: Node3D
var a := Transform3D()                # xương -> không gian mô hình
var ai := Transform3D()
var id := {}
var g0 := {}                          # vị trí nghỉ của từng xương trong không gian mô hình
var limbs: Array = []
var phase := randf()
var body := Transform3D()
var head_at := Transform3D()
var _dead := 0.0
var _seed := randf() * 9.0
var _sw := 0
var flinch := Vector2.ZERO
var _cur: Array = []
static var _mts := {}
static var _eye: StandardMaterial3D

func _init(mud := false) -> void:
	var o: Node3D = load("res://models/leaper.glb").instantiate()
	add_child(o)
	scale = Vector3.ONE * K
	rotation.y = -PI * 0.5
	position.y = 0.012 * K
	sk = o.find_children("*", "Skeleton3D", true, false)[0]
	arm = sk.get_parent()
	a = arm.transform * sk.transform
	ai = a.affine_inverse()
	for b in sk.get_bone_count():
		var n := sk.get_bone_name(b)
		var k := 0
		if n.begins_with("Bone_") or n.begins_with("Bone."):
			k = int(n.substr(5))
		elif n != "Bone":
			k = -1 - b
		id[k] = b
		g0[k] = a * sk.get_bone_global_rest(b)
	for s in 4:
		var c: Array = LIMB[s]
		var pb: Vector3 = g0[c[0][0]].origin
		var pe: Vector3 = g0[c[1][0]].origin
		var pt: Vector3 = g0[c[2]].origin
		var u := (pt - pb).normalized()
		var off := (pe - pb) - u * (pe - pb).dot(u)
		var n := off.normalized().cross(u).normalized()
		limbs.append({"b": pb, "e": pe, "t": pt, "l1": pb.distance_to(pe), "l2": pe.distance_to(pt), "bu": _frame(pe - pb, n).inverse(), "bl": _frame(pt - pe, n).inverse(), "pole": off.normalized(), "front": s < 2, "side": signf(pt.z)})
		_cur.append(HOME[s])
	if not _mts.has(mud):
		var _mt := StandardMaterial3D.new()
		_mts[mud] = _mt
		_mt.albedo_texture = load("res://mat/leaper_c.png")
		_mt.albedo_color = Color(0.42, 0.40, 0.27) if mud else Color(0.80, 0.70, 0.66)
		_mt.normal_enabled = true
		_mt.normal_texture = load("res://mat/leaper_n.png")
		_mt.normal_scale = 1.3
		_mt.roughness = 0.22 if mud else 0.34
		_mt.metallic_specular = 0.6
		_mt.rim_enabled = true
		_mt.rim = 0.25
		_mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		_eye = StandardMaterial3D.new()
		_eye.albedo_color = Color(1, 0.8, 0.5)
		_eye.emission_enabled = true
		_eye.emission = Color(1.0, 0.45, 0.12)
		_eye.emission_energy_multiplier = 5.0
	for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		m.layers = 2
		m.extra_cull_margin = 1.0
		for s in m.mesh.get_surface_count():
			var nm := String(m.mesh.surface_get_material(s).resource_name)
			m.set_surface_override_material(s, _eye if nm.begins_with("Material") else _mts[mud] if nm.begins_with("tripo") else m.mesh.surface_get_material(s))

func _g(k: int) -> Transform3D:
	return a * sk.get_bone_global_pose(id[k])

func _put(k: int, t: Transform3D) -> void:
	sk.set_bone_global_pose(id[k], ai * t)

static func _frame(d: Vector3, n: Vector3) -> Basis:
	var x := d.normalized()
	var z := (n - x * n.dot(x)).normalized()
	return Basis(x, z.cross(x), z)

## st: 0 đi/chạy, 1 thu mình, 2 đang bay, 3 vồ, 4 chết
func pose(dt: float, st: int, speed: float, t: float) -> void:
	var duty := lerpf(0.62, 0.40, clampf((speed - 0.8) / 2.5, 0.0, 1.0))
	phase = fposmod(phase + dt * speed * duty / (2.0 * REACH * K), 1.0)   # chân bám đất trôi lùi đúng bằng tốc độ, không trượt
	var go := clampf(speed / 3.5, 0.0, 1.0) if st == 0 else 0.0
	var now := Time.get_ticks_msec() * 0.001 + _seed
	flinch = flinch.lerp(Vector2.ZERO, minf(1.0, dt * 7.0))
	var up := -0.035 + sin(phase * TAU) * 0.018 * go + sin(now * 1.9) * 0.003
	var pit := cos(phase * TAU) * 0.07 * go
	var fwd := 0.0
	var roll := sin(now * 0.7) * 0.02 + flinch.y * 0.25
	match st:
		1:
			var k := minf(1.0, t / 0.3)
			up = -0.035 - 0.06 * k + sin(now * 47.0) * 0.002
			pit = -0.10 * k
			fwd = -0.06 * k
		2:
			var k := clampf(t / 0.55, 0.0, 1.0)
			pit = lerpf(0.34, -0.22, k)
			up = 0.02
		3:
			up = 0.05 * sin(minf(t * 2.6, 1.0) * PI)
			pit = 0.30 * sin(minf(t * 2.2, 1.0) * PI)
		4:
			_dead = minf(1.0, _dead + dt * 2.6)
			var k := _dead * _dead * (3.0 - 2.0 * _dead)
			up = lerpf(-0.03, -0.195, k)
			roll = 0.30 * k * (1.0 if _seed > 4.5 else -1.0)
			pit = -0.05 * k
	var piv := Vector3(-0.08, 0.28, 0.0)
	var bs := Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, pit + flinch.x * 0.2)
	var want := Transform3D(bs, piv + Vector3(fwd, up, 0) - bs * piv)
	body = body.interpolate_with(want, minf(1.0, dt * (18.0 if st != 4 else 30.0)))
	for k: int in [5, 50]:
		_put(k, body * g0[k])
	# đầu quay riêng, lắc lư và giật nhẹ
	var calm := 1.0 if st != 4 else 0.0
	var tw := Basis(Vector3.UP, (sin(now * 0.9) * 0.14 * (1.0 - go) + sin(now * 13.0) * 0.02) * calm) * Basis(Vector3.RIGHT, sin(now * 1.3) * 0.12 * calm) * Basis(Vector3.BACK, 0.06 - pit * 0.8 + (0.2 if st == 1 else 0.0) if st != 4 else -0.25 * _dead)
	var np: Vector3 = g0[0].origin
	head_at = body * Transform3D(tw, np - tw * np)
	_put(0, head_at * g0[0])
	for k: int in g0:
		if k < 0:
			_put(k, head_at * g0[k])
	# xương sống chỉ võng nhẹ theo nhịp, tổng cộng vài độ
	var flex := sin(phase * TAU + 0.6) * 0.020 * go + (0.018 if st == 1 else -0.02 if st == 2 else 0.0)
	var q := body
	for k: int in SPINE:
		var j: Vector3 = q * g0[k].origin
		var r := Basis(q.basis * Vector3.BACK, flex)
		q = Transform3D(r * q.basis, j - r * q.basis * g0[k].origin)
		_put(k, q * g0[k])
	for s in 4:
		_limb(s, dt, st, go, duty, t, body if s < 2 else q)

func _limb(s: int, dt: float, st: int, go: float, duty: float, t: float, root: Transform3D) -> void:
	var c: Dictionary = limbs[s]
	var home: Vector3 = HOME[s]
	var side: float = c.side
	var to := home
	var lift := 0.0
	var f := fposmod(phase + (GALLOP[s] if go > 0.45 else WALK[s]), 1.0)
	match st:
		0:
			if f < duty:                       # bám đất, trôi lùi đều
				to.x += lerpf(REACH, -REACH, f / duty)
			else:
				var k := (f - duty) / (1.0 - duty)
				lift = sin(k * PI)
				to.x += lerpf(-REACH, REACH, k * k * (3.0 - 2.0 * k))
				to.y += lift * lerpf(0.05, 0.12, go)
		2:
			to = root * (Vector3(0.47, 0.33, side * 0.09) if c.front else Vector3(-0.50, 0.17, side * 0.10))
			lift = 1.0
		3:
			if c.front and s == _sw:
				var k := clampf(t / 0.42, 0.0, 1.0)
				to = root * Vector3(lerpf(0.24, 0.46, k), lerpf(0.44, 0.22, k * k), side * lerpf(0.24, 0.0, k))
				lift = 0.6
			elif c.front:
				to.x += 0.04
		4:
			to = root * (Vector3(0.40, 0.0, side * 0.24) if c.front else Vector3(-0.42, 0.0, side * 0.20))
			to.y = 0.03
	_cur[s] = _cur[s].lerp(to, minf(1.0, dt * (45.0 if st == 0 else 16.0)))
	var a: Vector3 = root * c.b
	var v: Vector3 = _cur[s] - a
	var ln := clampf(v.length(), absf(c.l1 - c.l2) + 0.02, c.l1 + c.l2 - 0.006)
	var u := v.normalized()
	var pole: Vector3 = (root.basis * Vector3(-0.35, 0.30, side * 0.9) if c.front else root.basis * Vector3(0.95, 0.12, side * 0.35)) if st != 4 else Vector3(0.2, 0.7, side * 0.8)
	pole = (pole - u * pole.dot(u)).normalized()
	var x: float = (c.l1 * c.l1 - c.l2 * c.l2 + ln * ln) / (2.0 * ln)
	var h := sqrt(maxf(0.0, c.l1 * c.l1 - x * x))
	var e := a + u * x + pole * h
	var w := a + u * ln
	var n := pole.cross(u).normalized()
	var ru: Basis = _frame(e - a, n) * c.bu
	var rl: Basis = _frame(w - e, n) * c.bl
	for k: int in LIMB[s][0]:
		_put(k, Transform3D(ru * g0[k].basis, a + ru * (g0[k].origin - c.b)))
	for k: int in LIMB[s][1]:
		_put(k, Transform3D(rl * g0[k].basis, e + rl * (g0[k].origin - c.e)))
	var end: int = LIMB[s][2]
	var re := Basis()
	if c.front:       # bàn tay úp xuống đất, nhấc lên thì cụp cổ tay
		re = Basis(Vector3.BACK, -lift * 0.7) if st != 2 else rl
	else:             # bàn chân chống mũi xuống đất
		re = Basis(Vector3.BACK, lerpf(2.25, 1.7, lift)) if st != 2 else rl
	if st == 4:
		re = rl
	_put(end, Transform3D(re * g0[end].basis, w))

func swing() -> void:
	_sw = 1 - _sw

## Các đoạn để tính trúng đạn, theo tọa độ thế giới: [đầu, cuối, bán kính, phần]
func segs() -> Array:
	var w := global_transform
	var h := head_at * Vector3(0.405, 0.335, 0.0)
	var o := [[w * h, w * (head_at * Vector3(0.36, 0.31, 0.0)), 0.17, 0]]
	o.append([w * _g(7).origin, w * _g(11).origin, 0.20, 1])
	for c: Array in LIMB:
		var part := 2 if c[2] in [25, 56] else 3
		o.append([w * _g(c[0][0]).origin, w * _g(c[1][0]).origin, 0.10, part])
		o.append([w * _g(c[1][0]).origin, w * _g(c[2]).origin, 0.08, part])
	return o

func spot(n: String) -> Vector3:
	if n in ["Head", "HeadTop_End", "Neck"]:
		return global_transform * (head_at * Vector3(0.40, 0.33, 0.0))
	return global_transform * _g(9).origin
