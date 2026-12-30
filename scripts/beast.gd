class_name Beast
extends Node3D
## Kẻ Vồ: mô hình có xương riêng nên mọi động tác tính bằng mã. Bốn chân bám đất, thân uốn theo nhịp phi.
const K := 2.15                       # phóng to so với mô hình gốc
const ARMS := [[20, 21, 22, 23, 24, 25], [52, 53, 54, 55, 56]]
const LEGS := [[13, 14, 15, 16, 17, 18], [76, 77, 78, 79, 80, 81]]
const SPINE := [6, 7, 8, 9, 10, 11]
var sk: Skeleton3D
var arm: Node3D
var a := Transform3D()                # xương -> không gian mô hình
var ai := Transform3D()
var id := {}
var g0 := {}                          # vị trí nghỉ của từng xương trong không gian mô hình
var chains: Array = []                # {b: [chỉ số], p: [vị trí nghỉ], foot, off, front}
var phase := randf()
var body := Transform3D()
var head_at := Transform3D()
var _dead := 0.0
var _seed := randf() * 9.0
var _sw := 0
var flinch := Vector2.ZERO
var _cur: Array = []
static var _mt: StandardMaterial3D
static var _eye: StandardMaterial3D

func _init() -> void:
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
		var c: Array = (ARMS + LEGS)[s]
		var pts := PackedVector3Array()
		for k: int in c:
			pts.append(g0[k].origin)
		chains.append({"b": c, "p": pts, "front": s < 2, "off": [0.0, 0.14, 0.52, 0.64][s]})
		_cur.append(pts[pts.size() - 1])
	if _mt == null:
		_mt = StandardMaterial3D.new()
		_mt.albedo_texture = load("res://mat/leaper_c.png")
		_mt.albedo_color = Color(0.80, 0.70, 0.66)
		_mt.normal_enabled = true
		_mt.normal_texture = load("res://mat/leaper_n.png")
		_mt.normal_scale = 1.3
		_mt.roughness = 0.34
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
			m.set_surface_override_material(s, _eye if nm.begins_with("Material") else _mt if nm.begins_with("tripo") else m.mesh.surface_get_material(s))

func _g(k: int) -> Transform3D:
	return a * sk.get_bone_global_pose(id[k])

func _put(k: int, t: Transform3D) -> void:
	sk.set_bone_global_pose(id[k], ai * t)

## st: 0 đi/chạy, 1 thu mình, 2 đang bay, 3 vồ, 4 chết
func pose(dt: float, st: int, speed: float, t: float) -> void:
	var stride := 1.0 if speed < 1.2 else 1.9
	phase = fposmod(phase + dt * speed / stride, 1.0)
	var go := clampf(speed / 3.5, 0.0, 1.0) if st == 0 else 0.0
	var now := Time.get_ticks_msec() * 0.001 + _seed
	flinch = flinch.lerp(Vector2.ZERO, minf(1.0, dt * 7.0))
	var up := sin(phase * TAU) * 0.035 * go + sin(now * 1.9) * 0.004
	var pit := cos(phase * TAU) * 0.13 * go
	var fwd := 0.0
	var roll := sin(now * 0.7) * 0.03 + flinch.y * 0.35
	match st:
		1:
			var k := minf(1.0, t / 0.3)
			up = -0.10 * k + sin(now * 47.0) * 0.003
			pit = -0.16 * k
			fwd = -0.09 * k
		2:
			var k := clampf(t / 0.55, 0.0, 1.0)
			pit = lerpf(0.42, -0.35, k)
			up = 0.05
		3:
			up = 0.09 * sin(minf(t * 2.6, 1.0) * PI)
			pit = 0.40 * sin(minf(t * 2.2, 1.0) * PI)
		4:
			_dead = minf(1.0, _dead + dt * 2.1)
			var k := _dead * _dead * (3.0 - 2.0 * _dead)
			up = -0.235 * k
			roll = 1.25 * k * (1.0 if _seed > 4.5 else -1.0)
			pit = -0.10 * k
	var piv := Vector3(0.02, 0.30, 0.0)
	var bs := Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, pit + flinch.x * 0.3)
	var want := Transform3D(bs, piv + Vector3(fwd, up, 0) - bs * piv)
	body = body.interpolate_with(want, minf(1.0, dt * (18.0 if st != 4 else 30.0)))
	for k: int in [5, 50]:
		_put(k, body * g0[k])
	# đầu quay riêng, lắc lư và giật
	var tw := Basis(Vector3.UP, sin(now * 0.9) * 0.22 * (1.0 - go) + sin(now * 13.0) * 0.03) * Basis(Vector3.RIGHT, sin(now * 1.3) * 0.25) * Basis(Vector3.BACK, 0.10 - pit * 0.8 + (0.3 if st == 1 else 0.0))
	if st == 4:
		tw = Basis(Vector3.BACK, -0.35 * _dead)
	var np: Vector3 = g0[0].origin
	head_at = body * Transform3D(tw, np - tw * np)
	_put(0, head_at * g0[0])
	for k: int in g0:
		if k < 0:
			_put(k, head_at * g0[k])
	# xương sống uốn theo nhịp
	var flex := sin(phase * TAU + 0.6) * 0.085 * go + (0.05 if st == 1 else -0.07 if st == 2 else 0.0)
	for q in SPINE.size():
		var k: int = SPINE[q]
		var g := _g(k)
		g.basis = Basis(body.basis * Vector3.BACK, flex) * Basis(body.basis * Vector3.UP, sin(now * 1.1 + q * 0.5) * 0.012) * g.basis
		_put(k, g)
	for s in 4:
		_limb(s, dt, st, go, speed, t, now)

func _limb(s: int, dt: float, st: int, go: float, speed: float, t: float, now: float) -> void:
	var c: Dictionary = chains[s]
	var p: PackedVector3Array = c.p.duplicate()
	var n := p.size()
	var side := signf(p[n - 1].z)
	var home := p[n - 1]
	var to := home
	var f: float = fposmod(phase + c.off, 1.0)
	var reach := 0.30 * go + 0.07 * minf(1.0, speed)
	if st == 0:
		if f < 0.42:                       # chân đang bám đất, trượt lùi
			to.x += lerpf(reach, -reach, f / 0.42) * 0.9
		else:
			var q := (f - 0.42) / 0.58
			to.x += lerpf(-reach, reach, q * q * (3.0 - 2.0 * q)) * 0.9
			to.y += sin(q * PI) * (0.05 + 0.13 * go) * minf(1.0, speed * 1.5)
		if speed < 0.1:
			to.y = home.y
	elif st == 2:
		to = body * home + (Vector3(0.10, 0.12, -side * 0.05) if c.front else Vector3(-0.12, 0.05, 0))
	elif st == 3:
		if c.front and s == _sw:
			var q := clampf(t / 0.42, 0.0, 1.0)
			to += Vector3(lerpf(-0.10, 0.34, q), sin(q * PI) * 0.42 + 0.06, -side * 0.16 * q)
		elif c.front:
			to += Vector3(0.05, 0.02, 0)
	elif st == 4:
		var fl := body * home
		to = Vector3(fl.x, clampf(fl.y, 0.02, 0.26), fl.z)
		to += Vector3(0.05 * (1 if c.front else -1), 0, 0.04 * side) * _dead
	_cur[s] = _cur[s].lerp(to, minf(1.0, dt * (26.0 if st == 0 else 16.0)))
	to = _cur[s]
	var len0 := PackedFloat32Array()
	for i in n - 1:
		len0.append(p[i].distance_to(p[i + 1]))
	var base := _g(c.b[0])
	var off := base.origin - p[0]
	for i in n:
		p[i] += off * (1.0 - float(i) / (n - 1))
	for it in 7:
		p[n - 1] = to
		for i in range(n - 2, -1, -1):
			p[i] = p[i + 1] + (p[i] - p[i + 1]).normalized() * len0[i]
		p[0] = base.origin
		for i in range(1, n):
			p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * len0[i - 1]
			if p[i].y < 0.0:
				p[i].y = 0.0
	for i in n:
		var g: Transform3D = g0[c.b[i]]
		var r := body.basis if i == n - 1 and st != 0 else Basis()
		if i < n - 1:
			var d0: Vector3 = (c.p[i + 1] - c.p[i]).normalized()
			var d1 := (p[i + 1] - p[i]).normalized()
			r = Basis(Quaternion(d0, d1)) if d0.dot(d1) > -0.999 else Basis()
		elif st == 0 and f >= 0.42:       # nhấc lên thì cổ tay cụp xuống
			r = Basis(Vector3.BACK, -sin((f - 0.42) / 0.58 * PI) * 0.7 * go)
		_put(c.b[i], Transform3D(r * g.basis, p[i]))

func swing() -> void:
	_sw = 1 - _sw

## Các đoạn để tính trúng đạn, theo tọa độ thế giới: [đầu, cuối, bán kính, phần]
func segs() -> Array:
	var w := global_transform
	var h := head_at * Vector3(0.405, 0.335, 0.0)
	var o := [[w * h, w * (head_at * Vector3(0.36, 0.31, 0.0)), 0.17, 0]]
	o.append([w * _g(7).origin, w * _g(11).origin, 0.20, 1])
	for c: Dictionary in chains:
		var m: int = c.b.size() / 2
		o.append([w * _g(c.b[0]).origin, w * _g(c.b[m]).origin, 0.10, 2 if c.front else 3])
		o.append([w * _g(c.b[m]).origin, w * _g(c.b[-1]).origin, 0.08, 2 if c.front else 3])
	return o

func spot(n: String) -> Vector3:
	if n in ["Head", "HeadTop_End", "Neck"]:
		return global_transform * (head_at * Vector3(0.40, 0.33, 0.0))
	return global_transform * _g(9).origin
