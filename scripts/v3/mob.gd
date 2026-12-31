class_name Mob
extends Node3D
## Hình 3D của một zombie. Host quyết định nó đứng đâu và làm gì, ở đây chỉ dựng dáng cho khớp.
enum { RIG, BEAST, FAT }
## Mỗi loại: [mô hình, bộ ảnh, màu]. Loại 0 có nhiều mẫu người để đàn không giống nhau.
const FOLK := [["walker", "walker"], ["zcon", "zcon"], ["zold", "zold"], ["zoff", "zoff"], ["zshirt", "zshirt"], ["zgirl", "zgirl"], ["zlady", "zlady"], ["zsol", "zsol"], ["zlab", "zlab"], ["zdoc", "zdoc"], ["zdocf", "zdocf"]]
const FOLK_AT := [[0, 1, 2, 3, 4], [0, 1, 2, 4, 5, 6], [0, 1, 3, 4, 5, 7], [0, 1, 3, 4, 7, 8], [0, 2, 5, 6, 8, 9, 10], [0, 1, 4, 7, 3]]
const MUDDY := [["zsol", "bsol"], ["zgar", "bgar"], ["zcon", "bcon"], ["zfire", "bfire"], ["walker", "walker"]]
const ONE := {1: ["runner", "runner"], 3: ["zoff", "zacid"], 5: ["zgar", "zthief"], 6: ["zlady", "zweb"], 7: ["riot2", "giap"], 8: ["bare", "zrip"], 9: ["zlady", "zhowl"], 10: ["zshirt", "ztar"]}
const PACE := {"walk": 0.42, "run": 3.3}      # tốc độ gốc của động tác, m/giây
var v3: View3
var v: Game.ZV
var id := 0
var kind := 0
var sort := RIG
var rig: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var beast: Beast
var fat: Boomer
var bone := {}
var yaw := randf() * TAU
var speed := 0.0
var t := 0.0
var st := -1
var up := 0.0                # đã trồi khỏi mặt đất bao nhiêu
var seen := true
var doll: Doll
var dead := false
var gone := 0.0
var headless := false
var flinch := Vector2.ZERO
var _last := Vector2.INF
var _see_t := randf() * 0.1
var _skip := 0.0
var _jerk := 0.0
var _tw := 0.0
var _lean := randf_range(-1.0, 1.0)
var _step := 0.0
var _slip := Vector3.ZERO
var _air := 0.0
var _state := Vector4.ZERO
var _limp := {}              # xương nào bị đứt
var _meshes: Array[MeshInstance3D] = []
var pack: Node3D             # đồ đeo thêm: món của Kẻ Tha Đồ, gai...
var glow: OmniLight3D

func setup(view: View3, who: Game.ZV, i: int) -> void:
	v3 = view
	v = who
	id = i
	kind = v.kind
	var reg := v3.reg
	if kind == 4:
		sort = BEAST
		beast = Beast.new(reg)
		add_child(beast)
		beast.pose(0.02, 0, 0.0, 0.0)
	elif kind == 2:
		sort = FAT
		fat = Boomer.new(reg)
		add_child(fat)
		fat.start()
		fat.pose(0.02, 0.5)
	else:
		var m: Array = ONE.get(kind, [])
		if reg and kind == 3:
			m = ["zdoc", "bacid"]
		elif reg and kind == 7:
			m = ["zsol", "bsol"]
		elif kind == 0:
			m = MUDDY[id % MUDDY.size()] if reg else FOLK[FOLK_AT[v3.land.no % 6][id % FOLK_AT[v3.land.no % 6].size()]]
		var dye: Color = [Color(1, 1, 1), Color(0.86, 0.90, 0.96), Color(0.96, 0.90, 0.82), Color(0.80, 0.84, 0.80)][(id / 7) % 4]
		if kind == 1 and reg:
			dye = Color(0.62, 0.72, 0.50)
		if reg and m[0] == "walker":
			dye = Color(0.62, 0.66, 0.48)
		rig = Rig.make(m[0], m[1], dye if kind < 2 else Color.WHITE)
		add_child(rig)
		sk = rig.find_children("*", "Skeleton3D", true, false)[0]
		ap = rig.find_children("*", "AnimationPlayer", true, false)[0]
		for b in sk.get_bone_count():
			bone[Rig.short(sk.get_bone_name(b))] = b
		rig.scale = Vector3.ONE * randf_range(0.95, 1.05) * {6: 1.05, 8: 1.06, 9: 1.08, 10: 1.05}.get(kind, 1.0)
		ap.play("walk")
		ap.advance(randf() * 4.0)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
	if kind == 7 and reg:
		_state.w = 1.0
	if kind == 5:
		pack = Node3D.new()
		var at := BoneAttachment3D.new()
		at.bone_name = sk.get_bone_name(bone["Spine2"])
		sk.add_child(at)
		at.add_child(pack)
		pack.position = Vector3(0, 0.05, -0.22)
		v3.load_model(pack, 0.75)
		glow = Kit.omni(self, Vector3(0, 1.5, 0), Color("7be0ff"), 1.6, 5.0, 2.0)
	elif kind == 3:
		glow = Kit.omni(self, Vector3(0, 1.45, 0.25), Color(0.55, 1.0, 0.2), 0.5, 2.6, 1.0)
	elif kind == 9:
		glow = Kit.omni(self, Vector3(0, 1.6, 0.25), Color(1.0, 0.25, 0.15), 0.0, 4.0, 1.0)
	up = 0.0 if v.state == Sim.RISE else 1.0
	_place(0.0)

func at(n: String) -> Vector3:
	if beast:
		return beast.spot(n)
	if fat:
		return fat.spot(n)
	return sk.global_transform * sk.get_bone_global_pose(bone.get(n, bone["Head"])).origin

func head() -> Vector3:
	return at("Head")

func _place(dt: float) -> void:
	var p := v.node.position
	if _last == Vector2.INF:
		_last = p
	var d := (p - _last) / 16.0
	_last = p
	if dt > 0.0 and d.length() < 2.0:
		var sp := d.length() / dt
		speed = lerpf(speed, minf(sp, 14.0), minf(1.0, dt * 9.0))
		if d.length() > 0.004:
			_turn(atan2(d.x, d.y), dt * 8.0)
	if v.state == Sim.WINDUP or v.state == Sim.RECOVER and speed < 1.0:
		var foe := v3.nearest_man(p)
		if foe != Vector2.INF:
			_turn(atan2(foe.x - p.x, foe.y - p.y), dt * 7.0)
	var rise := v.state == Sim.RISE
	up = move_toward(up, 0.45 if rise else 1.0, dt * (0.9 if rise else 2.2))
	var low := v3.sink(p)
	position = Vector3(p.x / 16.0, -low - (1.0 - smoothstep(0.0, 1.0, up)) * 1.75 + _air, p.y / 16.0)
	rotation.y = yaw

func _turn(to: float, k: float) -> void:
	yaw += wrapf(to - yaw, -PI, PI) * minf(1.0, k)

func tick(dt: float) -> void:
	if dead:
		_rot(dt)
		return
	t += dt
	if v.state != st:
		st = v.state
		t = 0.0
		_begin()
	var fast := sort == BEAST and speed > 6.5
	_air = lerpf(_air, 0.0, minf(1.0, dt * 9.0)) if not fast else minf(0.9, _air + dt * 4.5)
	_place(dt)
	if v.stun:
		position += Vector3(randf_range(-0.012, 0.012), 0, randf_range(-0.012, 0.012))
	_state = Vector4(move_toward(_state.x, 1.0 if v.burn else 0.0, dt * 2.5), move_toward(_state.y, 1.0 if v.stun else 0.0, dt * 5.0), move_toward(_state.z, 1.0 if v.mad or v.haste > 0.0 else 0.0, dt * 3.0), move_toward(_state.w, 1.0 if kind == 7 and v3.reg and v.look != 8 else 0.0, dt * 1.5))
	if v.flash > 0.95:
		flinch = Vector2(-0.4, randf_range(-0.35, 0.35))
	_see_t -= dt
	if _see_t <= 0.0:
		_see_t = 0.1
		seen = _look()
		visible = seen and not (kind == 4 and v3.reg and v.state == Sim.RISE)
		for m in _meshes:
			m.set_instance_shader_parameter("state", _state)
	_voice(dt)
	_pose(dt)

func _begin() -> void:
	match st:
		Sim.WINDUP:
			if sort == RIG:
				if kind == 9:
					ap.play("scream", 0.15)
					ap.seek(0.3, true)
				elif kind in [3, 6]:
					ap.play("scream", 0.15)
					ap.seek(0.55, true)
				else:
					ap.play("attack" if randf() < 0.5 else "attack2", 0.12)
					ap.seek(0.32, true)
			elif sort == BEAST:
				beast.swing()
			elif sort == FAT:
				v3.sound("fuse_fat", position + Vector3(0, 1.3, 0), 2.0)
		Sim.RECOVER:
			pass

## Người chơi có thể nhìn thấy con này không.
func _look() -> bool:
	var e := v3.eye
	var far := e.distance_to(position)
	if far < 6.0 or v3.film:
		return true
	if (position - e).dot(v3.gaze) < -2.0:
		return false
	var o := (position - e).cross(Vector3.UP).normalized()
	for a: Array in [[0.0, 1.5], [1.1, 1.2], [-1.1, 1.2], [0.0, 0.3], [2.0, 1.0], [-2.0, 1.0]]:
		var q: Vector3 = position + o * a[0]
		if v3.land.solid(q.x, q.z) or v3.land.sees(e, Vector3(q.x, position.y + a[1], q.z)):
			return true
	return false

func _voice(dt: float) -> void:
	_step -= dt * speed
	if _step <= 0.0 and speed > 0.4:
		_step = 0.8 if kind in [0, 2] else 1.5
		if v3.eye.distance_to(position) < 14.0:
			v3.sound("tread", position, Sfx.foot(-18.0 if kind == 0 else -13.0), 0.62 if kind != 2 else 0.42)

func _pose(dt: float) -> void:
	_skip += dt
	var to := position - v3.eye
	var far := to.length()
	var away := v3.gaze.dot(to) < 0.15 * far
	if _skip < (0.25 if not seen else 0.12 if away and far > 3.0 or far > 28.0 else 0.05 if far > 17.0 else 0.03 if far > 9.0 else 0.0):
		return
	var d := _skip
	_skip = 0.0
	flinch = flinch.lerp(Vector2.ZERO, minf(1.0, d * 7.0))
	if fat:
		fat.swell = clampf(t / Tuning.Z_WINDUP[2], 0.0, 1.0) if st == Sim.WINDUP else 0.0
		fat.flinch = flinch
		fat.pose(d, speed)
		return
	if beast:
		beast.flinch = flinch
		beast.pose(d, 1 if st == Sim.WINDUP and speed < 5.0 else 2 if speed > 6.5 else 3 if st == Sim.RECOVER and speed < 1.0 else 0, minf(speed, 6.0), t if st == Sim.WINDUP or st == Sim.RECOVER else fmod(t, 1.0))
		return
	var a := ap.current_animation
	var w := a
	var sp := 1.0
	match st:
		Sim.WINDUP:
			sp = {9: 1.5, 3: 1.4, 6: 1.4}.get(kind, 1.95 if kind == 0 else 2.2)
		Sim.RECOVER:
			sp = 1.5
			if t > 0.35:
				w = "idle"
		Sim.RISE:
			w = "crawl" if up < 0.75 else "idle"
		_:
			w = "run" if speed > 2.6 else "walk" if speed > 0.12 else "idle"
			if v.stun:
				w = "idle"
			var go: String = "run2" if kind in [1, 8, 5] and w == "run" else w
			sp = clampf(speed / 3.3, 0.6, 1.8) if w == "run" else clampf(speed / (0.36 * rig.scale.y), 0.6, 5.4) if w == "walk" else 1.0
			w = go
			if w == "walk" and speed > 1.5:   # đi nhanh mà chưa phải chạy: dùng động tác chạy chậm lại cho khỏi líu chân
				w = "run"
				sp = clampf(speed / 2.6, 0.55, 1.0)
	if a != w or a == "":
		ap.play(w, 0.22)
	ap.speed_scale = sp
	ap.advance(d)
	_tw -= d
	if _tw <= 0.0:
		_tw = randf_range(0.2, 2.2)
		_jerk = randf_range(-0.5, 0.5)
	_jerk = lerpf(_jerk, 0.0, minf(1.0, d * 9.0))
	var wild := 1.0 + _state.z * 1.5 + _state.y * 2.0
	_twist("Head", Vector3(_jerk * 0.4, _jerk * 0.3, _jerk) * wild + Vector3(sin(t * 0.9 + _lean * 5.0) * 0.08, 0, _lean * 0.22))
	_twist("Spine1", Vector3(flinch.x, flinch.y, 0))
	if kind == 3 or kind == 6:
		sk.set_bone_pose_scale(bone["Spine1"], Vector3.ONE * (1.0 + (0.16 * sin(minf(1.0, t / 0.6) * PI) if st == Sim.WINDUP else 0.0)))
	if kind == 9 and glow:
		glow.light_energy = 2.5 if st == Sim.WINDUP else 0.0

func _twist(n: String, e: Vector3) -> void:
	if bone.has(n):
		sk.set_bone_pose_rotation(bone[n], sk.get_bone_pose_rotation(bone[n]) * Quaternion.from_euler(e))

func cut(n: String) -> void:
	if bone.has(n):
		sk.set_bone_pose_scale(bone[n], Vector3.ONE * 0.001)

## Chết: đổ theo hướng bị bắn. how là vết thương, xem Gore. Trả về false nếu không còn xác.
func die(ang: float, how: int, h: float, part: int) -> bool:
	dead = true
	t = 0.0
	var dir := Vector3(cos(ang), 0, sin(ang))
	var blast := how == Gore.BLAST
	var power := {Gore.NEAR: 2.4, Gore.BLAST: 3.4, Gore.SNIPE: 1.7, Gore.FAR: 1.2, Gore.FIRE: 0.2}.get(how, 0.8) as float
	visible = true
	if fat:
		return false
	var go := Vector3(sin(yaw), 0, cos(yaw)) * minf(speed, 5.0)
	if beast:
		_slip = go + dir * 2.6 * power
		return true
	var gore: int = Settings.v.gore
	if gore > 0:
		if part == 0 and how != Gore.FIRE and (gore > 1 or how == Gore.SNIPE):
			headless = true
			cut("Head")
			var n := at("Neck")
			v3.fx3.gibs(n + Vector3(0, 0.15, 0), dir, 10)
			v3.fx3.blood(n + Vector3(0, 0.1, 0), dir + Vector3(0, 0.6, 0), 1.7)
			v3.sound("break", n, 0.0, 0.85)
		if (blast or how == Gore.NEAR and randf() < 0.6) and gore > 1:
			for q: String in ["LeftArm", "RightArm", "LeftLeg", "RightLeg"]:
				if randf() < (0.55 if blast else 0.3):
					var w := at(q)
					cut(q)
					v3.fx3.gibs(w, dir + Vector3(0, 0.5, 0), 5)
	doll = Doll.new(sk, bone, v3.land, go)
	var hit := position + Vector3(0, clampf(h, 0.2, 1.7), 0) - dir * 0.15
	if blast:
		hit = position + Vector3(0, 0.6, 0)
	doll.push(hit, dir * (2.2 + 2.0 * power) + Vector3(0, (0.5 if not blast else 1.3) * power, 0), 0.75 if not blast else 1.6)
	if glow:
		glow.queue_free()
		glow = null
	if _state.w > 0.5:
		_state.w = 0.4
	return true

var _acc := 0.0
func _rot(dt: float) -> void:
	gone += dt
	if doll:
		_acc = minf(_acc + dt, 0.05)
		while _acc >= 1.0 / 60.0:
			_acc -= 1.0 / 60.0
			doll.step()
	elif beast and t < 3.0:
		t += dt
		_slip = _slip.lerp(Vector3.ZERO, minf(1.0, dt * 4.0))
		var to := position + _slip * dt
		if not v3.land.solid(to.x, to.z):
			position = to
		position.y = maxf(-v3.land.dip(position.x, position.z), position.y - dt * 4.0)
		beast.pose(dt, 4, 0.0, t)
	if gone > 1.0 and _state.x > 0.0:
		_state.x = maxf(0.0, _state.x - dt * 0.3)
		for m in _meshes:
			m.set_instance_shader_parameter("state", _state)
