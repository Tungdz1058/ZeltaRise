class_name Doll
## Xác đổ theo vật lý: 16 điểm nối nhau bằng khoảng cách cố định, rồi xoay xương theo các điểm đó.
const PT := ["Hips", "Spine2", "Neck", "HeadTop_End", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]
const R := [0.13, 0.14, 0.09, 0.1, 0.09, 0.06, 0.05, 0.09, 0.06, 0.05, 0.1, 0.08, 0.07, 0.1, 0.08, 0.07]
const LINK := [[0, 1], [1, 2], [2, 3], [1, 4], [1, 7], [4, 7], [2, 4], [2, 7], [0, 10], [0, 13], [10, 13], [1, 10], [1, 13], [4, 10], [7, 13], [4, 13], [7, 10], [4, 5], [5, 6], [7, 8], [8, 9], [10, 11], [11, 12], [13, 14], [14, 15]]
const LEAST := [[1, 3, 0.8], [10, 12, 0.35], [13, 15, 0.35], [4, 6, 0.35], [7, 9, 0.35], [11, 14, 0.12], [12, 15, 0.12], [5, 0, 0.18], [8, 0, 0.18], [6, 3, 0.15], [9, 3, 0.15]]   # không gập quá mức này
const AIM := [["Neck", 2, 3], ["LeftArm", 4, 5], ["LeftForeArm", 5, 6], ["RightArm", 7, 8], ["RightForeArm", 8, 9], ["LeftUpLeg", 10, 11], ["LeftLeg", 11, 12], ["RightUpLeg", 13, 14], ["RightLeg", 14, 15]]
var p := PackedVector3Array()
var q := PackedVector3Array()
var len0 := PackedFloat32Array()
var min0 := PackedFloat32Array()
var sk: Skeleton3D
var id := {}
var hip_off := Basis()
var world: Land
var life := 0.0
var still := 0.0
var low := 0.0          # mặt đất chỗ này

func _init(z_sk: Skeleton3D, bones: Dictionary, wd: Land, vel: Vector3) -> void:
	sk = z_sk
	id = bones
	world = wd
	for n: String in PT:
		var v := sk.global_transform * sk.get_bone_global_pose(id[n]).origin if id.has(n) else sk.global_transform * (sk.get_bone_global_pose(id["Head"]) * Vector3(0, 0.18, 0))
		p.append(v)
		q.append(v - vel / 60.0)
	for l: Array in LINK:
		len0.append(p[l[0]].distance_to(p[l[1]]))
	for l: Array in LEAST:
		var full := 0.0
		if l[1] - l[0] == 2:
			full = p[l[0]].distance_to(p[l[0] + 1]) + p[l[0] + 1].distance_to(p[l[1]])
			min0.append(full * l[2])
		else:
			min0.append(l[2])
	hip_off = _frame().inverse() * (sk.global_transform.basis.orthonormalized() * sk.get_bone_global_pose(id["Hips"]).basis.orthonormalized())

func _frame() -> Basis:
	var x := (p[13] - p[10]).normalized()
	var y := (p[1] - p[0]).normalized()
	var z := x.cross(y).normalized()
	return Basis(x, z.cross(x).normalized(), z)

func push(at: Vector3, imp: Vector3, r := 0.5) -> void:
	for i in p.size():
		var k := clampf(1.0 - p[i].distance_to(at) / r, 0.0, 1.0)
		q[i] -= imp * k / 60.0
	still = 0.0

func step() -> bool:
	if still > 0.8 or life > 7.0:
		return false
	life += 1.0 / 60.0
	low = -world.dip(p[0].x, p[0].z)
	var moved := 0.0
	for i in p.size():
		var v := (p[i] - q[i]) * 0.992
		q[i] = p[i]
		p[i] += v + Vector3(0, -9.8 / 3600.0, 0)
		moved = maxf(moved, v.length())
	for it in 7:
		for k in LINK.size():
			_pull(LINK[k][0], LINK[k][1], len0[k], false)
		for k in LEAST.size():
			_pull(LEAST[k][0], LEAST[k][1], min0[k], true)
		for i in p.size():
			if p[i].y < R[i] + low:
				p[i].y = R[i] + low
				var f := 0.35
				q[i].x = lerpf(q[i].x, p[i].x, f)
				q[i].z = lerpf(q[i].z, p[i].z, f)
			var c := world.i(int(p[i].x), int(p[i].z))
			if world.high[c] > p[i].y:
				var a := world.i(int(q[i].x), int(p[i].z))
				var b := world.i(int(p[i].x), int(q[i].z))
				if world.high[a] <= p[i].y:
					p[i].x = q[i].x
				elif world.high[b] <= p[i].y:
					p[i].z = q[i].z
				else:
					p[i].x = q[i].x
					p[i].z = q[i].z
	still = still + 1.0 / 60.0 if moved < 0.004 else 0.0
	pose()
	return true

func _pull(a: int, b: int, l: float, least: bool) -> void:
	var v := p[b] - p[a]
	var d := v.length()
	if d < 1e-5 or least and d >= l:
		return
	var c := v * (0.5 * (d - l) / d)
	p[a] += c
	p[b] -= c

func pose() -> void:
	var inv := sk.global_transform.affine_inverse()
	var ib := inv.basis.orthonormalized()
	var h: int = id["Hips"]
	_set_global(h, ib * (_frame() * hip_off), inv * p[0])
	for a: Array in AIM:
		if not id.has(a[0]):
			continue
		var b: int = id[a[0]]
		var g := sk.get_bone_global_pose(b)
		var kid := -1
		for c in sk.get_bone_children(b):
			kid = c
			break
		if kid < 0:
			continue
		var cur := (sk.get_bone_global_pose(kid).origin - g.origin).normalized()
		var want := (ib * (p[a[2]] - p[a[1]])).normalized()
		if cur.dot(want) < 0.99999 and cur.dot(want) > -0.999:
			_set_global(b, Basis(Quaternion(cur, want)) * g.basis.orthonormalized(), g.origin, false)

func _set_global(b: int, bs: Basis, at: Vector3, move := true) -> void:
	var par := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(par) if par >= 0 else Transform3D()
	sk.set_bone_pose_rotation(b, (pg.basis.orthonormalized().inverse() * bs).get_rotation_quaternion())
	if move:
		sk.set_bone_pose_position(b, pg.affine_inverse() * at)
