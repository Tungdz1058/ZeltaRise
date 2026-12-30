class_name Film3
extends Node3D
## Máy quay và diễn viên cho các cảnh dựng ngay trong sân: lúc Boss xuất hiện, lúc cả đội nói chuyện, lúc chuyển giai đoạn.
## Mọi mốc thời gian lấy từ BossIntro, MireIntro và MireView, ở đây chỉ dựng lại bằng hình khối.
var v3: View3
var game: Game
var _t := 0.0
var _boss: Big
var _herd: Array = []
var _prey: Node3D
var _plate: Node3D
var _lamps: Array[OmniLight3D] = []
var _was := false
var _key := ""
var _shade: MeshInstance3D
var look := INF             # cả đội quay mặt về hướng này trong cảnh cắt

func step(dt: float) -> bool:
	_t += dt
	var on := false
	look = INF
	var it: Node2D = game.intro if is_instance_valid(game.intro) else null
	if it and not it.over():
		on = _boss_scene(it, dt) if it is BossIntro else _mire_scene(it, dt)
	elif game.mire and game.mire.showing():
		on = _shift()
	elif game.story and game.story._pic == "":
		on = _talk(dt)
	if not on and _was:
		_clear()
	_was = on
	return on

func _clear() -> void:
	if _boss:
		_boss.queue_free()
		_boss = null
	for h: Array in _herd:
		h[0].queue_free()
	_herd.clear()
	for n: Node3D in [_prey, _plate, _shade]:
		if n:
			n.queue_free()
	_prey = null
	_plate = null
	_shade = null
	for l in _lamps:
		l.queue_free()
	_lamps.clear()
	_key = ""

## Đặt máy: từ đâu, nhìn đâu. Cùng một góc máy thì lướt, khác góc thì cắt.
func _cam(key: String, from: Vector3, to: Vector3, fov := 50.0) -> bool:
	var c := v3.cam
	var s: float = v3.shake * 0.010 * Settings.v.shake / 100.0
	from += Vector3(sin(_t * 0.7), sin(_t * 0.9 + 1.0), cos(_t * 0.6)) * 0.02
	var b := Basis.looking_at(to - from, Vector3.UP)
	b = b * Basis.from_euler(Vector3(randf_range(-1, 1) * s, randf_range(-1, 1) * s, randf_range(-1, 1) * s))
	c.global_transform = Transform3D(b, from)
	c.fov = fov
	_key = key
	return true

## Góc máy đối thoại: đứng trước mặt nhóm, hơi thấp, trôi rất chậm.
func _talk(_dt: float) -> bool:
	var mid := Vector2.ZERO
	var n := 0
	for a: Actor in game.actors.values():
		if a.on and a.state == Sim.NORMAL and a.position.distance_to(game.pos) < 90.0:
			mid += a.position
			n += 1
	mid = mid / n if n > 0 else game.pos
	var at := v3.at3(mid, 1.35)
	var best := 0.0
	var far := -1.0
	for i in 12:
		var a := i * TAU / 12.0 + 0.3
		var r := v3.land.ray(at, Vector3(cos(a), 0.05, sin(a)), 6.0)
		var l: float = 6.0 if r.is_empty() else r.t
		l -= absf(angle_difference(a, game.aim)) * 0.6
		if l > far:
			far = l
			best = a
	var d := Vector3(cos(best + sin(_t * 0.13) * 0.18), 0.06, sin(best + sin(_t * 0.13) * 0.18))
	look = best
	return _cam("talk", at + d * clampf(far - 0.4, 1.6, 2.5 + n * 0.35), at + Vector3(0, 0.02, 0), 48.0)

# ---------- The Furnace Warden ----------
func _boss_scene(it: BossIntro, dt: float) -> bool:
	var T := Kit.v3(it._team, 0.0)
	var D := Kit.v3(BossIntro.DOOR, 0.0)
	var B := Kit.v3(game.arena.boss_at, 0.0)
	var k := clampf(it._t / it._long, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	look = -PI / 2
	_cast(it, dt)
	_glow(it)
	match it._n:
		1:
			return _cam("1", D + Vector3(0.4, 1.4 + e, 9.0 + 8.0 * e), D + Vector3(0, 2.6, 0), 46)
		2, 3:
			return _cam("2", T + Vector3(1.6, 1.55, -3.6), T + Vector3(0.1, 1.30, 0), 48)
		4:
			return _cam("4", T + Vector3(0.3, 2.3, 3.0 - 0.6 * e), T + Vector3(0, 1.3, -14), 56)
		5, 7:
			return _cam("5", T + Vector3(-1.3, 1.5, -2.9), T + Vector3(0.1, 1.42, 0), 42)
		6:
			return _cam("6", T + Vector3(-1.6, 1.25, 2.4), T + Vector3(0.6, 1.1, -9), 58)
		8, 9:
			return _cam("8", T + Vector3(0.9, 1.45, -2.8 + 0.4 * e), T + Vector3(0, 1.45, 0), 40)
		10:
			if it._t < 1.0 and not it._short:
				return _cam("10a", T + Vector3(-1.2, 1.5, -3.0), T + Vector3(0, 1.4, 0), 46)
			return _cam("10b", D + Vector3(-1.0, 1.3, 11.0), D + Vector3(0, 2.4, 0), 48)
		11:
			return _cam("11", D + Vector3(0.8, 0.7, 10.0 - 1.4 * e), D + Vector3(0, 2.3, 0), 46)
		12:
			return _cam("12", B + Vector3(2.4, 0.45, 5.4 - 0.6 * e), B + Vector3(0, 2.7, 0), 52)
		13:
			return _cam("13", B + Vector3(-3.6, 1.7, 4.6), B + Vector3(-0.8, 2.4, 0), 50)
		14:
			return _cam("14", B + Vector3(0.5, 1.0 + 1.6 * e, 5.0 - 2.0 * e), B + Vector3(0, 0.8 + 2.9 * e, 0), 46)
		15, 16:
			return _cam("15", B + Vector3(0.3, 1.1, 5.6), B + Vector3(0, 3.1, 0), 52)
		17:
			return _cam("17", T + Vector3(1.1, 1.5, -2.7), T + Vector3(0, 1.42, 0), 42)
	return _cam("18", T + Vector3(0.4, 1.7, -4.6), T + Vector3(0, 1.3, 1.5), 52)

func _runner(i: int) -> Node3D:
	var m: Array = Mob.FOLK[i % 5]
	var r := Rig.make(m[0], m[1])
	add_child(r)
	var ap: AnimationPlayer = r.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("run")
	ap.speed_scale = 1.35
	ap.advance(randf() * 2.0)
	return r

func _cast(it: BossIntro, dt: float) -> void:
	if _herd.is_empty() and it._n in [5, 6] and not it._short:
		for i in mini(10, it._herd.size()):
			var r := _runner(i)
			_herd.append([r, r.find_children("*", "AnimationPlayer", true, false)[0], Vector2.INF])
	for i in _herd.size():
		var s: Sprite2D = it._herd[i][0]
		var r: Node3D = _herd[i][0]
		r.visible = s.visible
		if s.visible:
			var p := s.position
			var was: Vector2 = _herd[i][2]
			r.position = Kit.v3(p)
			if was != Vector2.INF and was.distance_to(p) > 0.1:
				r.rotation.y = lerp_angle(r.rotation.y, atan2(p.x - was.x, p.y - was.y), 0.3)
			_herd[i][2] = p
			_herd[i][1].advance(dt)
	if it._n >= 10 and _boss == null:
		_boss = Big.new()
		add_child(_boss)
		_boss.setup(v3, it._boss)
	if _boss:
		_boss.still = it._boss.still
		_boss.tick(dt)
		_boss.yaw = 0.0
	if it._prey.visible and _prey == null:
		_prey = _runner(1)
	if _prey:
		_prey.visible = it._prey.visible
		if _prey.visible:
			var up := clampf((it._t - 0.8) / 0.3, 0.0, 1.0)
			var h := _boss.sk.global_transform * _boss.sk.get_bone_global_pose(_boss.bone["LeftHand"]).origin if _boss else Vector3.ZERO
			_prey.position = Kit.v3(it._prey.position - Vector2(0, 12)).lerp(h - Vector3(0, 1.5, 0), up)
			_prey.rotation.y = PI * 0.5 if up <= 0.0 else sin(_t * 22.0) * 0.2
			(_prey.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).advance(dt * (1.0 if up <= 0.0 else 1.8))
			if it._t > 1.2 and randf() < 0.6:
				v3.fx3.fire(_prey.position + Vector3(randf_range(-0.2, 0.2), randf_range(0.4, 1.5), 0), Vector3(0, 1.0, 0), 0.5, 0.8, 0.35)
	if it._plate.visible and _plate == null:
		_plate = Node3D.new()
		add_child(_plate)
		var st := Geo.begin()
		st.set_color(Color(0.6, 0, 0))
		Geo.block(st, Transform3D(), Vector3(1.9, 2.3, 0.14), 0.03)
		for y in 3:
			Geo.block(st, Transform3D(Basis(), Vector3(0, -0.8 + y * 0.8, 0.09)), Vector3(1.7, 0.14, 0.08), 0.02)
		Geo.done(st, Kit.metal(Color(0.30, 0.17, 0.10), 0.7), _plate)
	if _plate:
		_plate.visible = it._plate.visible
		var kk := clampf((it._t - 0.12) / 0.62, 0.0, 1.0) if it._n == 10 else 1.0
		_plate.position = Kit.v3(BossIntro.DOOR, 2.0).lerp(Kit.v3(it._team, 0.0) + Vector3(5.2, 1.1, 3.6), kk) + Vector3(0, sin(kk * PI) * 2.0, 0)
		_plate.rotation = Vector3(kk * 7.0, kk * 3.0, 0.4)

## Đèn riêng của cảnh: bê nguyên các đèn 2D sang.
func _glow(it: Node2D) -> void:
	var list: Array = it.get_children().filter(func(n: Node) -> bool: return n is PointLight2D)
	while _lamps.size() < list.size():
		var l := OmniLight3D.new()
		l.light_volumetric_fog_energy = 1.0
		add_child(l)
		_lamps.append(l)
	for i in list.size():
		var p: PointLight2D = list[i]
		_lamps[i].position = Kit.v3(p.position, 2.7)
		_lamps[i].light_color = p.color
		_lamps[i].light_energy = p.energy * 3.2
		_lamps[i].omni_range = clampf(p.texture_scale * 5.0, 5.0, 18.0)
		_lamps[i].visible = p.energy > 0.02

# ---------- The Mireborn ----------
func _mire_scene(it: MireIntro, _dt: float) -> bool:
	var T := v3.at3(it._team, 0.0)
	var H := Kit.v3(MireIntro.HOME, 0.0)
	var k := clampf(it._t / it._long, 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, k)
	var road := it._n < 8 or it._n > 20
	look = 0.0 if road else -PI / 2
	_glow(it)
	if it._n in [6, 7] and _shade == null:     # cái bóng khổng lồ lướt dưới mặt nước
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		_shade = Kit.mesh(self, s, Kit.flat(Color(0.0, 0.01, 0.008, 0.82), 0.0, 0.3), Transform3D(), false)
	if _shade:
		_shade.visible = it._n == 6 and it._t > 1.2 or it._n == 7
		var u := (it._t - 1.2) / 2.6 if it._n == 6 else 1.0 + it._t * 0.25
		_shade.position = T + Vector3(lerpf(-10, 26, u), -0.04, lerpf(-6.0, 7.4, u))
		_shade.scale = Vector3(7.0, 0.05, 3.0)
	match it._n:
		1:
			return _cam("1", T + Vector3(-3.2 + 2.0 * e, 2.2 + 0.8 * e, 1.6), T + Vector3(12, 0.8, 0), 58)
		2, 3, 4, 7, 21, 23:
			return _cam("t", T + Vector3(3.0, 1.45, 0.9), T + Vector3(0, 1.32, 0), 46)
		5:
			return _cam("5", T + Vector3(3.8, 3.0, 3.6), T + Vector3(0, 0.6, 0), 52)
		6:
			return _cam("6", T + Vector3(-3.4, 4.6, 5.0), T + Vector3(7, -0.4, -1.0), 60)
		22:
			return _cam("22", T + Vector3(-2.6, 1.3, 1.9), T + Vector3(7.4, 1.4, 0.2), 58)
		8:
			return _cam("8", H + Vector3(0.5, 0.9, 12.5), H + Vector3(0, 3.2, 0), 62)
		9, 10:
			return _cam("9", H + Vector3(-2.6, 1.5, 11.0 - e), H + Vector3(0, 4.4, 0), 58)
		11, 15:
			return _cam("11", T + Vector3(0.9, 1.5, -2.8), T + Vector3(0, 1.4, 0), 44)
		12:
			return _cam("12", H + Vector3(0, 3.6, 9.0 - 3.2 * e), H + Vector3(0, 5.2, 0), 46)
		13, 14:
			return _cam("13", H + Vector3(0.4, 1.0, 10.5), H + Vector3(0, 4.8, 0), 62)
	return _cam("x", T + Vector3(0.9, 1.5, -2.8), T + Vector3(0, 1.4, 0), 46)

## Chuyển giai đoạn và lúc nó vỡ tung.
func _shift() -> bool:
	var m := game.mire
	var A := v3.at3(m.at, 0.0)
	look = (m.at - game.pos).angle()
	if m._burst >= 0.0:
		return _cam("b", A + Vector3(1.5, 1.6, 13.0), A + Vector3(0, 4.0, 0), 56 if m._burst < 2.1 else 68)
	var I := Kit.v3(Arena.ISLE, 0.0)
	if m.part == Mire.DRY_UP:
		if m._show < 1.7:
			return _cam("d1", I + Vector3(4.5, 2.2, 7.5), I + Vector3(0, 1.6, 0), 52)
		if m._show < 3.2:
			var R := Kit.v3(Arena.RUBBLE, 0.0)
			return _cam("d2", R + Vector3(10.0, 3.2, 7.0), R + Vector3(0, 1.0, 0), 50)
		return _cam("d3", I + Vector3(0, 7.0, 14.0), I, 60)
	return _cam("s", A + Vector3(-3.0, 2.0, 12.5), A + Vector3(0, 3.8, 0), 58)
