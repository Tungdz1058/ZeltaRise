class_name Zed
extends Node3D
enum { IDLE, CHASE, HIT, ATTACK, CROUCH, LEAP, DEAD, SCREAM, FALL, SWELL }
const LEAD := 0.35         # bỏ phần lấy đà của động tác đánh
const HP := [95.0, 70.0, 190.0, 165.0]
const RUN := [1.2, 4.2, 4.6, 1.35]
const DMG := [16, 11, 24, 0]
const FUSE := 0.95          # Zombie nổ phồng lên bao lâu thì nổ
const SEG := [["Head", "HeadTop_End", 0.125, 0], ["Hips", "Neck", 0.19, 1], ["LeftArm", "LeftForeArm", 0.075, 2], ["LeftForeArm", "LeftHand", 0.06, 2], ["RightArm", "RightForeArm", 0.075, 2], ["RightForeArm", "RightHand", 0.06, 2],
	["LeftUpLeg", "LeftLeg", 0.1, 3], ["LeftLeg", "LeftFoot", 0.08, 3], ["RightUpLeg", "RightLeg", 0.1, 3], ["RightLeg", "RightFoot", 0.08, 3]]
var kind := 0
var hp := 90.0
var st := IDLE
var t := 0.0
var world: World
var main: Node3D
var rig: Node3D
var beast: Beast
var fat: Boomer
var body: Node3D            # beast hoặc fat: loại có bộ xương riêng
var seen := true            # người chơi có thể nhìn thấy không, để khỏi vẽ và khỏi cử động thừa
var _see_t := randf() * 0.1
var _acc := 0.0
var _slip := Vector3.ZERO
var _shove := Vector3.ZERO     # bị đạn đẩy lùi
var _burst := 0.0             # sát thương dồn trong một phát
var sk: Skeleton3D
var ap: AnimationPlayer
var id := {}
var yaw := 0.0
var pace := 1.0
var speed := 0.0
var doll: Doll
var struck := false
var _flinch := Vector2.ZERO
var _moan := 0.0
var _step := 0.0
var _seen := 0.0
var _roam := Vector3.ZERO
var _roam_t := 0.0
var _skip := 0.0
var _jerk := 0.0
var _tw := 0.0
var headless := false
var crawler := false      # gãy chân thì bò
var leg := 0.0
var eater := false        # đang quỳ gặm xác
var rest_yaw := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _cd := 0.0
var gone := 0.0
var _strafe := randf_range(-1.0, 1.0)

func _ready() -> void:
	hp = HP[kind]
	yaw = randf() * TAU
	pace = randf_range(0.88, 1.16)
	_moan = randf_range(1.0, 8.0)
	if kind == 2:
		beast = Beast.new()
		add_child(beast)
		body = beast
		beast.pose(0.02, 0, 0.0, 0.0)
		return
	if kind == 3:
		fat = Boomer.new()
		add_child(fat)
		body = fat
		fat.start()
		fat.pose(0.02, 0.5)
		return
	var dye: Array = [[Color(1, 1, 1), Color(0.82, 0.86, 0.95), Color(0.95, 0.88, 0.78), Color(0.72, 0.75, 0.72)], [Color(1, 1, 1), Color(0.86, 0.92, 0.86), Color(1.0, 0.86, 0.80)]][kind]
	rig = Rig.make(kind, ["walker", "runner"][kind], dye.pick_random())
	add_child(rig)
	sk = rig.find_children("*", "Skeleton3D", true, false)[0]
	ap = rig.find_children("*", "AnimationPlayer", true, false)[0]
	for b in sk.get_bone_count():
		id[Rig.short(sk.get_bone_name(b))] = b
	rig.scale = Vector3.ONE * randf_range(0.95, 1.06)
	ap.play("eat" if eater else "walk")
	ap.advance(randf() * 4.0)

func bone(n: String) -> Vector3:
	if body:
		return body.spot(n)
	return sk.global_transform * sk.get_bone_global_pose(id[n]).origin if id.has(n) else sk.global_transform * (sk.get_bone_global_pose(id["Head"]) * Vector3(0, 0.18, 0))

func wake() -> void:
	if st == IDLE:
		st = CHASE
		_moan = 0.0
		t = 0.0
		if kind < 2 and (kind == 1 or randf() < 0.25) and main.can_scream():
			st = SCREAM
			ap.play("scream", 0.2)
			ap.seek(0.3, true)
			Snd.at("screech" if kind else "roar", position + Vector3(0, 1.5, 0), 4.0, 1.0 if kind else 0.8)
			main.noise(position, 13.0)

func fly() -> bool:
	return st == LEAP

func tick(dt: float) -> void:
	if st == DEAD:
		if doll:
			_acc = minf(_acc + dt, 0.05)      # khớp xác luôn tính đúng 60 nhịp mỗi giây dù máy vẽ nhanh hay chậm
			while _acc >= 1.0 / 60.0:
				_acc -= 1.0 / 60.0
				doll.step()
		elif beast and t < 3.0:
			t += dt
			_slip = _slip.lerp(Vector3.ZERO, minf(1.0, dt * 4.0))
			position = world.slide(position, _slip * dt, 0.3)
			position.y = maxf(0.0, position.y - dt * 4.0)
			beast.pose(dt, 4, 0.0, t)
		return
	var pl: Player = main.player
	var v := pl.position - position
	var far := Vector2(v.x, v.z).length()
	t += dt
	_cd -= dt
	_burst = maxf(0.0, _burst - dt * 400.0)
	if _shove.length() > 0.05:
		position = world.slide(position, _shove * dt, 0.3)
		_shove = _shove.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
	_sense(pl, far, dt)
	var want := 0.0
	var dir := Vector3.ZERO
	match st:
		IDLE:
			_roam_t -= dt
			if _roam_t <= 0.0:
				_roam_t = randf_range(2.0, 6.0)
				_roam = Vector3.ZERO if randf() < 0.55 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			if eater:
				_roam = Vector3.ZERO
			dir = _roam
			want = 0.55 if dir != Vector3.ZERO else 0.0
		CHASE:
			var clear := far < 7.0 and world.sees(position + Vector3(0, 0.6, 0), pl.position + Vector3(0, 0.6, 0))
			dir = Vector3(v.x, 0, v.z).normalized() if clear else world.way(position)
			if kind == 1 and clear and far > 2.5:   # con nhanh chạy hơi vòng, khó ngắm hơn
				dir = dir.rotated(Vector3.UP, sin(t * 2.6 + _strafe * 3.0) * 0.45)
			want = 0.75 if crawler else RUN[kind] * pace * (1.5 if main.rush and kind == 0 else 1.0)
			if kind == 2 and not crawler and _cd <= 0.0 and far > 3.0 and far < 9.0 and clear:
				st = CROUCH
				t = 0.0
				Snd.at("screech", position + Vector3(0, 1.4, 0), 5.0, 0.85)
			elif kind == 3:
				if far < 2.3 and pl.hp > 0 and clear:
					st = SWELL
					t = 0.0
					Snd.at("fuse_fat", position + Vector3(0, 1.3, 0), 6.0, 1.0)
			elif far < (1.0 if crawler else 1.25) and pl.hp > 0:
				st = ATTACK
				t = 0.0
				struck = false
				if not crawler and kind != 2:
					ap.play("attack" if randf() < 0.5 else "attack2", 0.12)
					ap.seek(LEAD, true)
				if beast:
					beast.swing()
				Snd.at("snarl" if kind else "groan%d" % (randi() % 6), position + Vector3(0, 1.5, 0), 1.0, randf_range(0.85, 1.1))
		SWELL:
			dir = Vector3(v.x, 0, v.z).normalized()
			want = 0.35
			fat.swell = clampf(t / FUSE, 0.0, 1.0)
			if t >= FUSE:
				st = DEAD
				main.burst(self)
				return
		CROUCH:
			dir = Vector3(v.x, 0, v.z).normalized()
			if t > 0.75:
				st = LEAP
				t = 0.0
				struck = false
				_from = position
				var lead := pl.position + pl.vel * 0.3
				_to = position + (lead - position).limit_length(9.0)
				Snd.at("dash", position, 2.0, 0.8)
		LEAP:
			var k := clampf(t / 0.55, 0.0, 1.0)
			var to := _from.lerp(_to, k)
			position = world.slide(position, Vector3(to.x - position.x, 0, to.z - position.z), 0.3)
			position.y = sin(k * PI) * 1.15
			if not struck and Vector2(pl.position.x - position.x, pl.position.z - position.z).length() < 0.95:
				struck = true
				pl.hurt(DMG[2], position, 7.0)
			if k >= 1.0:
				position.y = 0.0
				st = CHASE
				_cd = randf_range(2.5, 4.5)
				Snd.at("slam", position, 0.0, 1.1)
		HIT:
			if t > 0.32:
				st = CHASE
		SCREAM:
			dir = Vector3(v.x, 0, v.z).normalized()
			if t > 1.35:
				st = CHASE
		FALL:
			if t > 0.7:
				st = CHASE
		ATTACK:
			dir = Vector3(v.x, 0, v.z).normalized()
			want = 0.7 if t < 0.35 else 0.0
			var beat := 0.41
			if not struck and t > beat:
				struck = true
				if far < 1.65 and pl.hp > 0:
					pl.hurt(9 if crawler else DMG[kind], position, 2.5)
			if t > beat + 0.55:
				st = CHASE
	speed = lerpf(speed, want, minf(1.0, dt * 7.0))
	if dir != Vector3.ZERO:
		var ty := atan2(dir.x, dir.z)
		yaw += wrapf(ty - yaw, -PI, PI) * minf(1.0, dt * (3.0 if st == IDLE else 7.0))
	if not st in [LEAP, FALL] and speed > 0.02:
		var mv := (dir if dir != Vector3.ZERO else Vector3(sin(yaw), 0, cos(yaw))) * speed
		mv += main.apart(self) * 1.6
		if Vector2(v.x, v.z).length() < 0.8 and mv.dot(v) > 0.0:
			mv = Vector3.ZERO
		position = world.slide(position, mv * dt, 0.3)
	rotation.y = yaw
	_voice(dt, far)
	_see_t -= dt
	if _see_t <= 0.0:
		_see_t = 0.1
		seen = _look(pl, far)
		visible = seen
	_pose(dt, far)

## Có góc nào từ mắt người chơi tới con này không: thử đầu, chân và hai bên.
func _look(pl: Player, far: float) -> bool:
	if far < 6.0 or position.y > 0.05:
		return true
	var e := pl.eye()
	var o := (position - e).cross(Vector3.UP).normalized()
	for a: Array in [[0.0, 1.5], [1.1, 1.2], [-1.1, 1.2], [0.0, 0.3], [2.0, 1.0], [-2.0, 1.0]]:
		var q: Vector3 = position + o * a[0]
		if world.solid(q.x, q.z):
			continue
		if world.sees(e, Vector3(q.x, a[1], q.z)):
			return true
	return false

func _sense(pl: Player, far: float, dt: float) -> void:
	if st != IDLE or pl.hp <= 0:
		return
	var front := Vector3(sin(yaw), 0, cos(yaw)).dot((pl.position - position).normalized())
	var r := 13.0 if front > 0.2 else 4.0
	if pl.torch_on and front > -0.2:
		r += 5.0
	if far < r and world.sees(position + Vector3(0, 1.6, 0), pl.eye()):
		_seen += dt * (2.5 if far < 5.0 else 1.0)
		if _seen > 0.55:
			wake()
			main.noise(position, 6.0)
	else:
		_seen = maxf(0.0, _seen - dt)

func _voice(dt: float, far: float) -> void:
	_moan -= dt
	if _moan <= 0.0:
		_moan = randf_range(3.0, 7.0) if st != IDLE else randf_range(6.0, 14.0)
		if far < 32.0:
			if kind == 1 and st == CHASE:
				Snd.at("snarl", position + Vector3(0, 1.5, 0), 3.0, randf_range(0.9, 1.15))
			else:
				Snd.at("groan%d" % (randi() % 6), position + Vector3(0, 1.5, 0), 1.0 if st != IDLE else -4.0, [0.85, 1.1, 0.7, 0.62][kind])
			if kind == 3:
				Snd.at("gurgle", position + Vector3(0, 1.2, 0), 2.0, 0.8)
	_step -= dt * speed
	if _step <= 0.0 and speed > 0.4:
		_step = 0.75 if kind in [0, 3] else 1.5
		if far < 16.0:
			Snd.at("knock", position, -20.0 if kind == 0 else -13.0, 0.6 if kind != 3 else 0.42)

func _pose(dt: float, far: float) -> void:
	_skip += dt
	var fwd: Vector3 = -main.player.cam.global_transform.basis.z
	var away: bool = fwd.dot(position - main.player.position) < 0.15 * far      # ngoài khung hình
	if _skip < (0.25 if not seen else 0.12 if away and far > 3.0 or far > 28.0 else 0.05 if far > 17.0 else 0.03 if far > 9.0 else 0.0):
		return
	var d := _skip
	_skip = 0.0
	if fat:
		fat.pose(d, speed)
		return
	if beast:
		beast.pose(d, 1 if st == CROUCH else 2 if st == LEAP else 3 if st == ATTACK else 0, speed, t)
		return
	var a := ap.current_animation
	var w := a
	var sp := 1.0
	if crawler:
		w = "crawl"
		sp = 1.6 if st == ATTACK else clampf(speed / 0.46, 0.15, 2.4)
	elif st == IDLE:
		w = "eat" if eater else "walk" if speed > 0.1 else "idle"
		sp = clampf(speed / 0.36, 0.5, 2.0) if w == "walk" else 1.0
	elif st in [CHASE, HIT]:
		w = "run" if speed > 1.75 else "walk"
		sp = clampf(speed / 3.3, 0.55, 1.6) if w == "run" else clampf(speed / 0.36, 0.0, 3.3)
	elif st == SCREAM:
		sp = 1.7
	elif st == ATTACK:
		sp = 1.7
	if a != w and st not in [SCREAM, ATTACK] or crawler and a != w or a == "":
		ap.play(w, 0.35 if crawler else 0.25)
	ap.speed_scale = sp
	ap.advance(d)
	_flinch = _flinch.lerp(Vector2.ZERO, minf(1.0, d * 7.0))
	_tw -= d
	if _tw <= 0.0:
		_tw = randf_range(0.2, 2.2)
		_jerk = randf_range(-0.5, 0.5)
	_jerk = lerpf(_jerk, 0.0, minf(1.0, d * 9.0))
	_twist("Head", Vector3(_jerk * 0.4, _jerk * 0.3, _jerk) + Vector3(sin(t * 0.9 + _strafe * 5.0) * 0.08, 0, _strafe * 0.22))
	_twist("Spine1", Vector3(_flinch.x, _flinch.y, 0))
	if headless:
		sk.set_bone_pose_scale(id["Head"], Vector3.ONE * 0.001)

func _twist(n: String, e: Vector3) -> void:
	if id.has(n):
		sk.set_bone_pose_rotation(id[n], sk.get_bone_pose_rotation(id[n]) * Quaternion.from_euler(e))

## Tia có trúng không: {t, part, at}
func hit_ray(o: Vector3, dir: Vector3, far: float) -> Dictionary:
	var c := position + Vector3(0, 0.95 if not crawler and kind != 2 else 0.5, 0)
	var tc := (c - o).dot(dir)
	if tc < -1.0 or tc > far + 1.0 or (o + dir * tc).distance_to(c) > 1.35:
		return {}
	var best := {}
	for s: Array in (body.segs() if body else SEG):
		if headless and s[3] == 0:
			continue
		var a: Vector3 = s[0] if body else bone(s[0])
		var b: Vector3 = s[1] if body else bone(s[1])
		var u := b - a
		var w := a - o
		var uu := u.dot(u)
		var ud := u.dot(dir)
		var den := uu - ud * ud
		var k := clampf((ud * w.dot(dir) - u.dot(w)) / den, 0.0, 1.0) if den > 1e-6 else 0.5
		var q := a + u * k
		var tt := (q - o).dot(dir)
		if tt < 0.0 or tt > far:
			continue
		if (o + dir * tt).distance_to(q) < s[2] and (best.is_empty() or s[3] < best.part or tt < best.t - 0.25):
			best = {"t": tt - s[2] * 0.7, "part": s[3], "at": o + dir * (tt - s[2] * 0.7)}
	return best

func damage(n: float, part: int, at: Vector3, dir: Vector3, power := 1.0) -> bool:
	if st == DEAD:
		if doll:
			doll.push(at, dir * 1.9 * power + Vector3(0, 0.3 * power, 0), 0.6)
		return false
	wake()
	hp -= n
	_burst += n
	_shove += Vector3(dir.x, 0, dir.z) * power * (0.35 if kind < 2 else 0.2)
	var side := signf(dir.cross(Vector3.UP).dot(at - position - Vector3(0, 1, 0)))
	if body:
		body.flinch += Vector2(0.5, side) * minf(1.0, n / 40.0)
	_flinch = Vector2(-0.45 if Vector3(sin(yaw), 0, cos(yaw)).dot(dir) < 0 else 0.35, side * 0.4) * minf(1.4, 0.7 + n / 60.0)
	if hp <= 0.0:
		if kind == 3 and part < 0:      # dính vụ nổ của con khác: phồng lên rồi nổ dây chuyền
			hp = 1.0
			st = SWELL
			t = maxf(t if st == SWELL else 0.0, FUSE - 0.22)
			return false
		if kind == 3:
			st = DEAD
			main.burst.call_deferred(self)
			return true
		die(part, at, dir, power, n)
		return true
	if part == 3 and kind < 2 and not crawler:
		leg += n
		if leg > 50.0:   # gãy chân: đổ xuống rồi bò tới
			crawler = true
			eater = false
			st = FALL
			t = 0.0
			speed = 0.0
			Snd.at("break", position, -2.0, 1.2)
			return false
	if crawler or st == SWELL:
		return false
	if _burst > 60.0 and st not in [LEAP, FALL] or part == 3 and randf() < 0.35 and kind < 2:
		st = HIT
		t = 0.0
		speed *= 0.15
	return false

func die(part: int, at: Vector3, dir: Vector3, power: float, n: float) -> void:
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var sp := fwd * speed
	if position.y > 0.05:
		sp += (_to - _from) * 1.1
	st = DEAD
	Snd.at("kill%d" % (randi() % 3), position + Vector3(0, 1.0, 0), 0.0)
	if beast:
		t = 0.0
		_slip = sp + dir * 3.0 * power
		Snd.at("screech", position + Vector3(0, 0.6, 0), 1.0, 0.6)
		return
	if part == 0 and n > 60.0:
		headless = true
		sk.set_bone_pose_scale(id["Head"], Vector3.ONE * 0.001)
	doll = Doll.new(sk, id, world, sp)
	doll.push(at, dir * (2.6 + 2.0 * power) + Vector3(0, 0.5 * power, 0), 0.75)
	if randf() < 0.5:
		Snd.at("groan%d" % (randi() % 6), position + Vector3(0, 1.2, 0), -3.0, 0.7)
