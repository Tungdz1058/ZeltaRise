class_name Man
extends Node3D
## Một người chơi nhìn từ ngoài: đồng đội, và cả mình trong cảnh cắt.
const WHO := ["fort", "kenza", "bucker", "renna"]
const GUNS := ["ak", "spas", "mp5", "sniper", ""]
const GRIP := [[Vector3(0.0, -0.045, 0.125), Vector3(0.0, -0.035, -0.135)], [Vector3(0.0, -0.01, 0.066), Vector3(0.0, 0.045, -0.46)], [Vector3(0.0, -0.035, 0.04), Vector3(0.0, 0.01, -0.29)], [Vector3(0.0, -0.055, 0.185), Vector3(0.0, -0.055, -0.165)], [Vector3(0.0, -0.05, 0.10), Vector3(0.0, -0.09, -0.13)]]
const TIPS := [Vector3(0, 0.03, -0.44), Vector3(0, 0.135, -0.93), Vector3(0, 0.093, -0.36), Vector3(0, 0.024, -0.78), Vector3(0, 0.026, -0.62)]
var v3: View3
var a: Actor
var rig: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var bone := {}
var hold := Node3D.new()
var guns := {}
var load_: Node3D
var lamp := SpotLight3D.new()
var flash := OmniLight3D.new()
var _last := Vector2.INF
var _vel := Vector2.ZERO
var _yaw := 0.0
var _kick := 0.0
var _g := -1
var _state := -1
var _dash := 0.0
var _sit := 0.0
var _air := 0.0              # cao bao nhiêu mét
var _air_v := 0.0
var _flew := false
var _t := randf() * 9.0
var hide_gun := false
var talk := false             # cảnh cắt: đứng yên

func setup(view: View3, actor: Actor) -> void:
	v3 = view
	a = actor
	rig = body(a.chr)
	add_child(rig)
	sk = rig.find_children("*", "Skeleton3D", true, false)[0]
	ap = rig.find_children("*", "AnimationPlayer", true, false)[0]
	for b in sk.get_bone_count():
		bone[Rig.short(sk.get_bone_name(b))] = b
	ap.play(_clip("idle"))
	add_child(hold)
	add_child(lamp)
	lamp.spot_range = 22.0
	lamp.spot_angle = 32.0
	lamp.light_energy = 5.0
	lamp.light_color = Color(1.0, 0.94, 0.84)
	lamp.light_projector = load("res://tex/cookie.png")
	lamp.light_volumetric_fog_energy = 0.5
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 28.0
	add_child(flash)
	flash.light_color = Color(1.0, 0.72, 0.38)
	flash.omni_range = 8.0
	flash.light_energy = 0.0
	_yaw = PI * 0.5 - a.aim

## Người mẫu kèm đồ riêng của từng nhân vật.
static func body(chr: int) -> Node3D:
	var o := Rig.make(WHO[chr], WHO[chr], Color.WHITE, true)
	var s: Skeleton3D = o.find_children("*", "Skeleton3D", true, false)[0]
	var p: AnimationPlayer = o.find_children("*", "AnimationPlayer", true, false)[0]
	if not Rig.lib.has(WHO[chr]):
		Rig.lib[WHO[chr]] = Rig._build(o, s)
	p.add_animation_library("z", Rig.lib[WHO[chr]])
	if chr == Skills.KENZA:      # kính bảo hộ trên trán
		var at := _pin(s, "Head")
		var st := Geo.begin()
		st.set_color(Color(0.3, 0, 0))
		for x: float in [-0.036, 0.036]:
			Geo.tube(st, Transform3D(Basis(Vector3.UP, x * 4.0), Vector3(x, 0.155, 0.098)), 0.030, 0.027, 0.028, 18)
		Geo.done(st, Kit.metal(Color(0.12, 0.12, 0.13), 0.3), at, false).layers = 2
		var gl := Geo.begin()
		for x: float in [-0.036, 0.036]:
			Geo.tube(gl, Transform3D(Basis(Vector3.UP, x * 4.0), Vector3(x + x * 0.05, 0.155, 0.111)), 0.024, 0.024, 0.008, 18)
		Geo.done(gl, Kit.flat(Color(0.20, 0.75, 0.80), 0.35, 0.05, 0.2), at, false).layers = 2
		var bd := Geo.begin()
		for i in 20:
			var u := TAU * i / 20.0
			var w := TAU * (i + 1) / 20.0
			var q0 := Vector3(sin(u) * 0.088, 0.150, cos(u) * 0.104 - 0.006)
			var q1 := Vector3(sin(w) * 0.088, 0.150, cos(w) * 0.104 - 0.006)
			Geo.quad(bd, q0 - Vector3(0, 0.011, 0), q1 - q0, Vector3(0, 0.022, 0), Vector2.ZERO, Vector2.ONE)
		Geo.done(bd, Kit.flat(Color(0.05, 0.05, 0.055), 0.0, 0.85), at, false).layers = 2
	elif chr == Skills.BUCKER:   # băng trắng quấn đầu, dây đạn vắt chéo ngực
		var at := _pin(s, "Head")
		var st := Geo.begin()
		for k in 3:
			for i in 26:
				var u := TAU * i / 26.0
				var w := TAU * (i + 1) / 26.0
				var y := 0.128 + k * 0.014 + 0.006 * sin(k * 2.0)
				var q0 := Vector3(sin(u) * (0.106 + k * 0.001), y + 0.010 * cos(u + k), cos(u) * (0.126 + k * 0.001) - 0.004)
				var q1 := Vector3(sin(w) * (0.106 + k * 0.001), y + 0.010 * cos(w + k), cos(w) * (0.126 + k * 0.001) - 0.004)
				Geo.quad(st, q0 - Vector3(0, 0.012, 0), q1 - q0, Vector3(0, 0.024, 0), Vector2(i * 0.1, 0), Vector2(i * 0.1 + 0.1, 0.1))
		Geo.done(st, Kit.pbr("denim_fabric_03", 1.0, Color(2.4, 2.2, 1.9)), at, false).layers = 2
		var ch := _pin(s, "Spine2")
		var bl := Geo.begin()
		for i in 17:
			var u := i / 16.0
			var x := lerpf(0.13, -0.15, u)
			var y := lerpf(0.13, -0.24, u)
			var z := 0.118 + 0.035 * sin(u * PI) - absf(x) * 0.10
			Geo.tube(bl, Transform3D(Basis(Vector3.BACK, 0.62) * Basis(Vector3.UP, PI * 0.5), Vector3(x, y, z + 0.012)), 0.009, 0.009, 0.052, 8)
		Geo.done(bl, Kit.flat(Color(0.62, 0.10, 0.07), 0.0, 0.45), ch, false).layers = 2
	elif chr == Skills.RENNA:    # khăn quàng đỏ
		var at := _pin(s, "Neck")
		var st := Geo.begin()
		for k in 3:
			for i in 22:
				for j in 8:
					var f := func(ii: int, jj: int) -> Vector3:
						var u := TAU * ii / 22.0
						var v := TAU * jj / 8.0
						var r := 0.030 + 0.006 * sin(u * 3.0 + k * 2.0)
						return Vector3(sin(u) * (0.078 + k * 0.007 + cos(v) * r), 0.018 - k * 0.026 + sin(v) * r * 0.8 + 0.010 * sin(u * 2.0 + k), cos(u) * (0.084 + k * 0.008 + cos(v) * r) + 0.006)
					var q0: Vector3 = f.call(i, j)
					var q1: Vector3 = f.call(i + 1, j)
					var q2: Vector3 = f.call(i + 1, j + 1)
					var q3: Vector3 = f.call(i, j + 1)
					for q: Vector3 in [q0, q2, q1, q0, q3, q2]:
						st.set_uv(Vector2(q.x + q.z, q.y) * 8.0)
						st.add_vertex(q)
		st.index()
		st.generate_normals()
		st.generate_tangents()
		var m := Geo.done(st, Kit.pbr("denim_fabric_03", 1.0, Color(0.95, 0.10, 0.08)), at, true)
		m.layers = 2
	return o

static func _pin(s: Skeleton3D, n: String) -> BoneAttachment3D:
	var at := BoneAttachment3D.new()
	for b in s.get_bone_count():
		if Rig.short(s.get_bone_name(b)) == n:
			at.bone_name = s.get_bone_name(b)
	s.add_child(at)
	return at

func _clip(n: String) -> String:
	return ("f_" if a.chr == Skills.RENNA else "m_") + n

func tip() -> Vector3:
	return hold.to_global(TIPS[clampi(_g, 0, 4)])

func fire(g: int) -> void:
	_kick = 1.0
	flash.light_energy = 6.0 if g != Items.FLAME else 3.0

func _gun_model(g: int) -> Node3D:
	if not guns.has(g):
		var o: Node3D
		if GUNS[g] != "":
			o = load("res://guns/%s.glb" % GUNS[g]).instantiate()
		else:
			o = Node3D.new()
			var st := Geo.begin()
			st.set_color(Color(0.5, 0, 0))
			Geo.block(st, Transform3D(Basis(), Vector3(0, 0.02, 0.0)), Vector3(0.05, 0.07, 0.32), 0.008)
			Geo.tube(st, Transform3D(Basis(), Vector3(0, 0.026, -0.38)), 0.024, 0.02, 0.46, 12)
			Geo.tube(st, Transform3D(Basis(), Vector3(0, -0.075, -0.115)), 0.045, 0.045, 0.22, 14)
			Geo.done(st, Kit.metal(Color(0.35, 0.12, 0.08), 0.55), o)
		hold.add_child(o)
		guns[g] = o
	return guns[g]

func lift() -> float:
	return _air - _sit * 0.45

## Máy của người đó chỉ báo "đang bay"; đường bay thì vẽ lại ở đây cho mượt.
func _hop(dt: float) -> void:
	var up := a.flags & Sim.F_AIR != 0
	if a.me:
		_air = v3.game.air
	else:
		if up and not _flew and _air <= 0.0:
			_air = Tuning.JUMP_SAFE
			_air_v = sqrt(maxf(0.0, Tuning.JUMP_V * Tuning.JUMP_V - 2.0 * Tuning.JUMP_G * Tuning.JUMP_SAFE))
		elif _air > 0.0:
			_air_v -= Tuning.JUMP_G * dt
			_air = maxf(0.0, _air + _air_v * dt)
	_flew = up
	_sit = move_toward(_sit, 1.0 if a.flags & Sim.F_SIT and a.state == Sim.NORMAL else 0.0, dt * 6.0)

## Hạ hông mà bàn chân vẫn đứng yên một chỗ: gập hai đầu gối ra trước. tuck: co chân lên khi đang nhảy.
func _legs(drop: float, tuck: float) -> void:
	for s: String in ["Left", "Right"]:
		var ia: int = bone[s + "UpLeg"]
		var ib: int = bone[s + "Leg"]
		var ih: int = bone[s + "Foot"]
		var ga := sk.get_bone_global_pose(ia)
		var gb := sk.get_bone_global_pose(ib)
		var gh := sk.get_bone_global_pose(ih)
		var l1 := ga.origin.distance_to(gb.origin)
		var l2 := gb.origin.distance_to(gh.origin)
		var side := 1.0 if s == "Left" else -1.0
		var t := gh.origin + Vector3(side * 0.05 * minf(1.0, drop * 2.0), drop + tuck * (1.0 if s == "Left" else 0.6), (0.14 if s == "Left" else -0.16) * minf(1.0, drop * 2.0))
		var v := t - ga.origin
		var ln := clampf(v.length(), absf(l1 - l2) + 0.03, l1 + l2 - 0.004)
		var u := v.normalized()
		var pole := Vector3(side * 0.22, 0.15, 1.0)
		pole = (pole - u * pole.dot(u)).normalized()
		var x := (l1 * l1 - l2 * l2 + ln * ln) / (2.0 * ln)
		var e := ga.origin + u * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x))
		_glob(ia, Basis(Quaternion((gb.origin - ga.origin).normalized(), (e - ga.origin).normalized())) * ga.basis.orthonormalized())
		gb = sk.get_bone_global_pose(ib)
		var now := sk.get_bone_global_pose(ih)
		_glob(ib, Basis(Quaternion((now.origin - gb.origin).normalized(), (ga.origin + u * ln - gb.origin).normalized())) * gb.basis.orthonormalized())
		_glob(ih, gh.basis)

func tick(dt: float) -> void:
	_t += dt
	var p := a.position
	if _last == Vector2.INF:
		_last = p
	var d := (p - _last) / 16.0
	_last = p
	if d.length() < 2.0:
		_vel = _vel.lerp(d / maxf(dt, 0.001), minf(1.0, dt * 10.0))
	var me := a.me and not v3.film and Dev.text("soi") != "me"
	visible = not me and (a.state != Sim.OUT or a.keep) and a.visible or (v3.film or a.me and not me) and a.state != Sim.OUT
	if a.me and not v3.film and a.state == Sim.OUT:
		visible = a.keep
	lamp.visible = visible and a.state == Sim.NORMAL and a.on
	if not visible:
		return
	_hop(dt)
	position = v3.at3(p, _air)
	var speed := _vel.length()
	var stay := talk or speed < 0.35
	var look := PI * 0.5 - (v3.film3.look if v3.film and v3.film3.look != INF else a.aim)
	_dash = lerpf(_dash, 1.0 if a.flags & Sim.F_ROLL else 0.0, minf(1.0, dt * 12.0))
	var back := false
	var turn := 0.0
	if not stay:      # chân hướng theo đường chạy, thân trên vẫn quay về chỗ ngắm
		var go := atan2(_vel.x, _vel.y)
		turn = wrapf(go - look, -PI, PI)
		if absf(turn) > PI * 0.62:
			back = true
			turn = wrapf(turn + PI, -PI, PI)
		turn = clampf(turn, -1.1, 1.1)
	_yaw += wrapf(look + turn - _yaw, -PI, PI) * minf(1.0, dt * 11.0)
	rotation = Vector3(0, _yaw, 0)
	rig.rotation.x = _dash * 0.55
	var drop := 0.45 * smoothstep(0.0, 1.0, _sit) if a.state == Sim.NORMAL else 0.0
	rig.position.y = -_dash * 0.25 - drop
	var w := ""
	var sp := 1.0
	var prone := a.state != Sim.NORMAL or a.marks & Skills.M_PIN != 0
	if a.state == Sim.OUT:
		w = "z/death"
	elif prone:
		w = "z/crawl"
		sp = clampf(speed / 0.46, 0.12, 2.2)
	elif stay:
		w = "m_crouch" if a.flags & (Sim.F_USE | Sim.F_HEAL) and _sit < 0.1 else _clip("idle")
	elif speed < 2.6:
		w = _clip("walk")
		sp = speed / 1.4
	else:
		w = _clip("run")
		sp = clampf(speed / 3.6, 0.7, 1.9)
	if back:
		sp = -sp
	if not ap.has_animation(w):
		w = _clip("idle")
	if ap.current_animation != w and not (w == "z/death" and ap.assigned_animation == w):
		ap.play(w, 0.18)
	ap.speed_scale = sp
	ap.advance(dt)
	_kick = maxf(0.0, _kick - dt * 9.0)
	flash.light_energy = maxf(0.0, flash.light_energy - dt * 90.0)
	var carry := a.marks & Skills.M_CARRY != 0
	hold.visible = not prone and not hide_gun
	if load_ == null and carry:
		load_ = Node3D.new()
		add_child(load_)
		v3.load_model(load_)
	if load_:
		load_.visible = carry and not prone
	if prone:
		return
	if drop > 0.01 or _air > 0.02:
		_legs(drop, 0.24 * smoothstep(0.0, 0.5, _air))
		_lean("Spine", 0.30 * _sit)
	var twist := wrapf(look - _yaw, -PI, PI)
	for n: String in ["Spine", "Spine1", "Spine2"]:
		_spin(n, twist / 3.0)
	var face := Basis(Vector3.UP, twist)
	if carry:
		hold.visible = false
		load_.transform = Transform3D(face, face * Vector3(0, 1.0 + rig.position.y, 0.38))
		_arm("Right", face * Vector3(-0.16, 1.08, 0.36), face)
		_arm("Left", face * Vector3(0.16, 1.08, 0.36), face)
		return
	if hide_gun or a.gun < 0:
		return
	if a.gun != _g:
		_g = a.gun
		_gun_model(_g)
		for k: int in guns:
			guns[k].visible = k == _g
	var ch := sk.transform * sk.get_bone_global_pose(bone["Spine2"]).origin
	var at := Vector3(ch.x, ch.y + 0.13, ch.z) + face * Vector3(-0.115, 0.0, 0.27 if _g != 1 else 0.20)
	at -= face * Vector3(0, -0.01, 0.05) * _kick
	var tilt := 0.0
	if a.flags & Sim.F_RELOAD:
		tilt = 0.5 + sin(_t * 9.0) * 0.12
	elif speed > 3.0 and not a.flags & Sim.F_SHOOT:
		tilt = -0.32
	hold.transform = Transform3D(face * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, tilt - _kick * 0.05), at)
	var g: Array = GRIP[_g]
	_arm("Right", hold.transform * (g[0] + Vector3(0.01, 0.0, 0.05)), face)
	_arm("Left", hold.transform * (g[1] + Vector3(-0.02, -0.03, 0.05)), face)
	lamp.transform = Transform3D(face * Basis(Vector3.UP, PI), at + face * Vector3(0, 0.05, 0.35))
	var dy := Vector3(0, rig.position.y, 0)      # tay tính theo người đứng thẳng, xong mới hạ cả súng xuống cùng thân
	hold.position += dy
	lamp.position += dy
	flash.position = hold.transform * TIPS[_g]

func _spin(n: String, k: float) -> void:
	var b: int = bone[n]
	var g := sk.get_bone_global_pose(b)
	_glob(b, Basis(Vector3.UP, k) * g.basis.orthonormalized())

func _lean(n: String, k: float) -> void:
	var b: int = bone[n]
	_glob(b, Basis(Vector3.RIGHT, k) * sk.get_bone_global_pose(b).basis.orthonormalized())

func _glob(b: int, bs: Basis) -> void:
	var par := sk.get_bone_parent(b)
	var pg := sk.get_bone_global_pose(par) if par >= 0 else Transform3D()
	sk.set_bone_pose_rotation(b, (pg.basis.orthonormalized().inverse() * bs.orthonormalized()).get_rotation_quaternion())

## Đưa bàn tay tới đúng chỗ nắm: hai khúc tay gập theo khuỷu chúc xuống và ra ngoài.
func _arm(s: String, to: Vector3, face: Basis) -> void:
	var t := sk.transform.affine_inverse() * to
	var ia: int = bone[s + "Arm"]
	var ib: int = bone[s + "ForeArm"]
	var ih: int = bone[s + "Hand"]
	var ga := sk.get_bone_global_pose(ia)
	var gb := sk.get_bone_global_pose(ib)
	var gh := sk.get_bone_global_pose(ih)
	var l1 := ga.origin.distance_to(gb.origin)
	var l2 := gb.origin.distance_to(gh.origin)
	var v := t - ga.origin
	var ln := clampf(v.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
	var u := v.normalized()
	var pole := face * Vector3(-0.65 if s == "Right" else 0.55, -1.0, -0.25)
	pole = (pole - u * pole.dot(u)).normalized()
	var x := (l1 * l1 - l2 * l2 + ln * ln) / (2.0 * ln)
	var e := ga.origin + u * x + pole * sqrt(maxf(0.0, l1 * l1 - x * x))
	var w := ga.origin + u * ln
	var q1 := Quaternion((gb.origin - ga.origin).normalized(), (e - ga.origin).normalized())
	_glob(ia, Basis(q1) * ga.basis.orthonormalized())
	gb = sk.get_bone_global_pose(ib)
	gh = sk.get_bone_global_pose(ih)
	var q2 := Quaternion((gh.origin - gb.origin).normalized(), (w - gb.origin).normalized())
	_glob(ib, Basis(q2) * gb.basis.orthonormalized())
