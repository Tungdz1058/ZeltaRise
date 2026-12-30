class_name Fx3
extends Fx
## Bản 3D của lớp hiệu ứng: cùng các hàm với Fx nhưng máu, khói, lửa, đạn, nổ đều dựng trong không gian.
const MARKS := 80
const BITS := 420
const SMOKE := 150
const FIRES := 260
var v3: View3
var root := Node3D.new()
var _marks: Array[Decal] = []
var _mi := 0
var _b: Array = []        # [vị trí, vận tốc, còn sống, cỡ, màu, loại, xoay, trục]
var _p: Array = []        # [vị trí, vận tốc, tuổi, đời, cỡ đầu, cỡ cuối, màu, sáng, xoay]
var _f: Array = []        # lửa ngắn: [vị trí, vận tốc, tuổi, đời, rộng, cao, hạt giống]
var _bm: MultiMesh
var _sm: MultiMesh
var _pm: MultiMesh
var _fm: MultiMesh
var _rings: Array = []
var _lights: Array[OmniLight3D] = []
var _li := 0
var _trail: Array = []    # vệt đạn: [hình, từ, hướng, dài, tuổi, nhanh]
var _tmesh := BoxMesh.new()
var _zap := MeshInstance3D.new()
var _zaps: Array = []
var _balls: Array[MeshInstance3D] = []
var _nmesh: Array[Node3D] = []
var _tick := 0.0
static var _wet: Texture2D
enum { BLOOD, GIB, SPARK, CHIP, CASE }

func _ready() -> void:
	v3.add_child(root)
	if _wet == null:
		var im := Image.create(8, 8, true, Image.FORMAT_RGB8)
		im.fill(Color(1.0, 0.13, 0.0))
		_wet = ImageTexture.create_from_image(im)
	var blob := SphereMesh.new()
	blob.radial_segments = 6
	blob.rings = 3
	blob.radius = 0.5
	blob.height = 1.0
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.3
	m.metallic_specular = 0.6
	_bm = _many(blob, m, BITS)
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.disable_fog = true
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	_sm = _many(cube, s, 160)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var pm := ShaderMaterial.new()
	pm.shader = load("res://scripts/v3/puff.gdshader")
	pm.set_shader_parameter("tex", Geo.tex("smoke"))
	_pm = _many(q, pm, SMOKE, true)
	var fq := QuadMesh.new()
	fq.size = Vector2.ONE
	fq.center_offset = Vector3(0, 0.5, 0)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://scripts/v3/flame.gdshader")
	fm.set_shader_parameter("noise", Geo.tex("noise"))
	_fm = _many(fq, fm, FIRES, true)
	for i in 8:
		var l := OmniLight3D.new()
		l.visible = false
		l.light_volumetric_fog_energy = 1.2
		root.add_child(l)
		_lights.append(l)
	_tmesh.size = Vector3(0.012, 0.012, 1.0)
	_zap.mesh = ImmediateMesh.new()
	_zap.material_override = Kit.flat(Color(0.65, 0.9, 1.0), 6.0)
	_zap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_zap)

func _many(mesh: Mesh, m: Material, n: int, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = n
	mm.visible_instance_count = 0
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(160, 30, 90))
	root.add_child(o)
	return mm

# ---------- Vết trên tường, sàn ----------
func mark(t: String, at: Vector3, n: Vector3, size: float, c := Color.WHITE) -> void:
	var o: Decal
	if _marks.size() < MARKS:
		o = Decal.new()
		o.cull_mask = 1
		o.upper_fade = 0.02
		o.lower_fade = 0.02
		o.normal_fade = 0.25
		o.distance_fade_enabled = true
		o.distance_fade_begin = 15.0
		o.distance_fade_length = 6.0
		root.add_child(o)
		_marks.append(o)
	else:
		o = _marks[_mi]
		_mi = (_mi + 1) % MARKS
	var bl := t.begins_with("blood")
	o.texture_albedo = Geo.tex(t)
	o.texture_normal = Geo.tex(t + "_n") if bl else null
	o.texture_orm = _wet if bl else null
	o.modulate = c
	o.size = Vector3(size, 0.3, size)
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	o.transform = Transform3D(Basis(x, n, x.cross(n)).rotated(n, randf() * TAU), at)

## Xóa vết bắn thử lúc nạp tầng.
func wipe(keep: int) -> void:
	while _marks.size() > keep:
		_marks.pop_back().queue_free()
	_b.clear()
	_p.clear()
	_f.clear()

func bit(kind: int, at: Vector3, vel: Vector3, size: Vector3, c: Color, life := 2.0) -> void:
	if _b.size() >= BITS + 120:
		return
	_b.append([at, vel, life, size, c, kind, randf() * TAU, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), false])

func puff(at: Vector3, vel: Vector3, s0: float, s1: float, life: float, c: Color, bright := 0.0) -> void:
	if _p.size() < SMOKE:
		_p.append([at, vel, 0.0, life, s0, s1, c, bright, randf() * TAU])

func fire(at: Vector3, vel: Vector3, w: float, h: float, life: float) -> void:
	if _f.size() < FIRES - 60:
		_f.append([at, vel, 0.0, life, w, h, randf()])

func blood(at: Vector3, dir: Vector3, big := 1.0) -> void:
	if Settings.v.gore == 0:
		puff(at, dir * 0.8, 0.1, 0.4, 0.3, Color(0.3, 0.28, 0.25, 0.6))
		return
	var c := Color(0.3, 0.01, 0.01)
	puff(at, dir * 1.2, 0.12 * big, 0.55 * big, 0.38, Color(0.20, 0.008, 0.008, 0.85))
	for i in int(6 * big):
		bit(BLOOD, at, (dir * randf_range(1.0, 4.5) + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 2.8), randf_range(-1.6, 1.6))) * big, Vector3.ONE * randf_range(0.008, 0.024) * big, c, 1.6)
	var d := (dir + Vector3(randf_range(-0.15, 0.15), randf_range(-0.45, 0.0), randf_range(-0.15, 0.15))).normalized()
	var r := v3.land.ray(at + dir * 0.15, d, 3.2)
	if not r.is_empty():
		mark("blood%d" % (randi() % 4), at + dir * 0.15 + d * r.t, r.n, randf_range(0.45, 1.0) * big)

func gibs(at: Vector3, dir: Vector3, n: int) -> void:
	if Settings.v.gore == 0:
		return
	for i in n:
		bit(GIB, at, dir * randf_range(0.5, 4.0) + Vector3(randf_range(-2.4, 2.4), randf_range(1.0, 4.2), randf_range(-2.4, 2.4)), Vector3(randf_range(0.02, 0.07), randf_range(0.012, 0.035), randf_range(0.015, 0.05)), [Color(0.3, 0.03, 0.025), Color(0.2, 0.015, 0.015), Color(0.34, 0.12, 0.09)].pick_random(), 9.0)

func wall_hit(at: Vector3, n: Vector3) -> void:
	mark("hole", at, n, randf_range(0.05, 0.085))
	puff(at + n * 0.05, n * 0.7, 0.05, 0.42, 0.6, Color(0.30, 0.28, 0.26, 0.38))
	for i in 5:
		bit(SPARK, at, n * randf_range(1, 4) + Vector3(randf_range(-2, 2), randf_range(-0.5, 3), randf_range(-2, 2)), Vector3.ONE * randf_range(0.005, 0.011), Color(3.0, 1.9, 0.7), 0.35)
	for i in 2:
		bit(CHIP, at, n * randf_range(1, 3) + Vector3(randf_range(-1, 1), randf_range(0, 2), randf_range(-1, 1)), Vector3(0.012, 0.02, 0.014), Color(0.25, 0.23, 0.21), 1.5)

func light(at: Vector3, c: Color, e: float, r: float, time: float) -> void:
	var l := _lights[_li]
	_li = (_li + 1) % _lights.size()
	l.position = at
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.visible = true
	l.set_meta("fall", e / maxf(0.02, time))

# ---------- Cùng tên với bản 2D ----------
func _v(p: Vector2, h := 1.1) -> Vector3:
	return Vector3(p.x / 16.0, h - v3.land.dip(p.x / 16.0, p.y / 16.0), p.y / 16.0)

func shot(p: Vector2, ang: float, g := 0) -> void:   # cảnh cắt gọi thẳng; lúc chơi thì dùng View3.shot
	var d := Vector3(cos(ang), 0.35, sin(ang)).normalized()
	streak(_v(p, 1.45) + d * 0.6, d, 30.0, g)
	light(_v(p, 1.5) + d * 0.7, Color(1.0, 0.72, 0.38), 5.0, 8.0, 0.06)

func ring(p: Vector2, r: float, c: Color, time := 0.6) -> void:
	_rings.append([v3.ground_mark(3.0, p, Vector2(r, r) / 16.0, c), 0.0, time, c])

func zap(a: Vector2, b: Vector2) -> void:
	bolt3(_v(a, 2.6), _v(b, 1.4), 0.6)

func bolt3(a: Vector3, b: Vector3, time: float) -> void:
	_zaps.append([a, b, time, time])
	light(a.lerp(b, 0.5), Color(0.6, 0.85, 1.0), 9.0, 12.0, time)

func boom(p: Vector2) -> void:
	boom3(_v(p, 0.9))

func boom3(at: Vector3, k := 1.0) -> void:
	light(at + Vector3(0, 0.5, 0), Color(1.0, 0.72, 0.36), 16.0 * k, 15.0 * k, 0.4)
	for i in 9:
		var d := Vector3(randf_range(-1, 1), randf_range(0.0, 1.1), randf_range(-1, 1))
		fire(at + d * 0.5 * k - Vector3(0, 0.6, 0), d * 3.2, randf_range(1.0, 1.9) * k, randf_range(1.3, 2.4) * k, randf_range(0.25, 0.5))
	for i in 9:
		var d := Vector3(randf_range(-1, 1), randf_range(0.1, 1.0), randf_range(-1, 1))
		puff(at + d * 0.6 * k, d * 1.8, 0.7 * k, randf_range(2.2, 3.6) * k, randf_range(1.0, 2.2), Color(0.09, 0.085, 0.08, 0.75))
	for i in 26:
		var a := randf() * TAU
		bit(SPARK, at, Vector3(cos(a) * randf_range(3, 11), randf_range(1.0, 8.0), sin(a) * randf_range(3, 11)), Vector3.ONE * randf_range(0.01, 0.025), Color(4.0, 2.2, 0.7), randf_range(0.3, 0.8))
	mark("smoke", Vector3(at.x, -v3.land.dip(at.x, at.z), at.z), Vector3.UP, 3.6 * k, Color(0.02, 0.02, 0.02, 0.9))
	v3.kick(at, 5.0 * k)

## Tia máu, mảnh vụn theo màu mà luật chơi yêu cầu. ang = -PI/2 nghĩa là tung lên trời.
func burst(p: Vector2, ang: float, n: int, c: Color, spd := 90.0) -> void:
	spray(_v(p, 0.9), ang, n, c, spd)

func spray(at: Vector3, ang: float, n: int, c: Color, spd: float) -> void:
	var up := absf(ang + PI / 2) < 0.001
	var d := Vector3(cos(ang), 0.25, sin(ang)) if not up else Vector3(0, 1.0, 0)
	var red := c.r > c.g * 2.2 and c.r > c.b * 2.0 and c.g < 0.35
	var hot := c.r > 0.75 and c.g > 0.35 and c.b < 0.65 or c.b > 0.85
	var wet := c.g > c.r * 1.15 and c.g > c.b
	var k := spd / 26.0
	if red and Settings.v.gore == 0:
		return
	n = mini(n, 60)
	for i in n:
		var w := (d * randf_range(0.3, 1.2) + Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.5), randf_range(-0.5, 0.5))) * k
		if hot:
			bit(SPARK, at, w, Vector3.ONE * randf_range(0.007, 0.018), Color(c.r, c.g, c.b) * 3.0, randf_range(0.25, 0.7))
		elif red:
			bit(BLOOD, at, w, Vector3.ONE * randf_range(0.010, 0.034), Color(0.3, 0.01, 0.01), 1.6)
		else:
			bit(CHIP, at, w, Vector3(randf_range(0.02, 0.07), randf_range(0.01, 0.04), randf_range(0.02, 0.06)) * (0.6 if wet else 1.0), c.darkened(randf_range(0.35, 0.7)), randf_range(0.8, 2.0))
	if not hot:
		for i in mini(4, 1 + n / 8):
			puff(at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), d * k * 0.25, 0.25, 0.7 + k * 0.22, randf_range(0.4, 0.9), Color(0.16, 0.007, 0.007, 0.7) if red else Color(c.darkened(0.6), 0.45))

func glow(p: Vector2, c: Color, size: float, time: float, power := 1.6) -> void:
	light(_v(p, 1.1), c, power * 3.0, clampf(size * 4.0, 3.0, 16.0), time)

func smoke(p: Vector2, n: int, size: float, c := Color(0.32, 0.31, 0.34), spread := 6.0) -> void:
	for i in n:
		puff(_v(p + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), 0.7), Vector3(randf_range(-0.4, 0.4), randf_range(0.5, 1.4), randf_range(-0.4, 0.4)), size * 0.05, size * 0.14, randf_range(0.8, 1.8), Color(c.darkened(0.45), 0.55))

## Vệt đạn bay từ nòng, dừng ở chỗ trúng.
func streak(a: Vector3, d: Vector3, far: float, g: int) -> void:
	if _trail.size() > 40:
		return
	var o := MeshInstance3D.new()
	o.mesh = _tmesh
	o.material_override = Kit.flat(Color(0.7, 0.9, 1.0) if g == Items.SNIPER else Color(1.0, 0.72, 0.36), 7.0)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(o)
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	o.basis = Basis.looking_at(d, up).scaled_local(Vector3(1.4 if g == Items.SNIPER else 0.8, 1.4 if g == Items.SNIPER else 0.8, 3.0 if g == Items.SNIPER else 1.5))
	_trail.append([o, a, d, far, 0.0, 190.0 if g != Items.SHOTGUN else 130.0])
	o.position = a

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	_tick += dt
	_bits_step(dt)
	_smoke_step(dt)
	_fire_step(dt)
	for l in _lights:
		if l.visible:
			l.light_energy -= float(l.get_meta("fall")) * dt
			if l.light_energy <= 0.0:
				l.visible = false
	for r: Array in _rings:
		r[1] += dt / r[2]
		v3.mark_fill(r[0], 1.0 - pow(1.0 - minf(1.0, r[1]), 2.0), Color(r[3], 1.0 - minf(1.0, r[1])))
		if r[1] >= 1.0:
			r[0].queue_free()
	_rings = _rings.filter(func(r: Array) -> bool: return r[1] < 1.0)
	for x: Array in _trail:
		x[4] += dt * x[5]
		var o: MeshInstance3D = x[0]
		if x[4] >= x[3]:
			o.queue_free()
		else:
			o.position = x[1] + x[2] * x[4]
	_trail = _trail.filter(func(x: Array) -> bool: return x[4] < x[3])
	_fly(dt)
	_bolts(dt)

func _bits_step(dt: float) -> void:
	var keep: Array = []
	var n := 0
	var m := 0
	for b: Array in _b:
		b[2] -= dt
		if b[2] <= 0.0:
			continue
		if not b[8]:
			b[1].y -= 9.8 * dt
			var to: Vector3 = b[0] + b[1] * dt
			var low := 0.012
			if v3.land.wet:
				low -= v3.land.dip(to.x, to.z)
			if to.y < low:
				if b[5] == BLOOD:
					if randf() < 0.4:
						mark("blood%d" % (randi() % 4), Vector3(to.x, low - 0.012, to.z), Vector3.UP, randf_range(0.05, 0.22))
					continue
				if b[5] == GIB and absf(b[1].y) > 1.5:
					mark("blood%d" % (randi() % 4), Vector3(to.x, low - 0.012, to.z), Vector3.UP, randf_range(0.12, 0.3))
				if b[5] == CASE and absf(b[1].y) > 1.2:
					v3.sound("brass", to, -8.0)
				to.y = low
				b[1] = Vector3(b[1].x * 0.45, -b[1].y * 0.32, b[1].z * 0.45)
				if b[1].length() < 0.35:
					b[8] = true
			elif v3.land.high[v3.land.i(int(to.x), int(to.z))] > to.y:
				b[1] = Vector3(-b[1].x * 0.3, b[1].y, -b[1].z * 0.3)
				to = b[0]
			b[0] = to
			b[6] += dt * 9.0
		keep.append(b)
		var xf := Transform3D(Basis(b[7], b[6]).scaled_local(b[3] * smoothstep(0.28, 0.55, v3.eye.distance_to(b[0]))), b[0])   # sát mắt thì ẩn, không thì thành cục to che màn hình
		if b[5] == SPARK:
			if m < 160:
				_sm.set_instance_transform(m, xf)
				_sm.set_instance_color(m, b[4])
				m += 1
		elif n < BITS:
			_bm.set_instance_transform(n, xf)
			_bm.set_instance_color(n, b[4])
			n += 1
	_b = keep
	_bm.visible_instance_count = n
	_sm.visible_instance_count = m

func _smoke_step(dt: float) -> void:
	var keep: Array = []
	var n := 0
	for p: Array in _p:
		p[2] += dt
		var k: float = p[2] / p[3]
		if k >= 1.0:
			continue
		p[0] += p[1] * dt * (1.0 - k)
		keep.append(p)
		_pm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * lerpf(p[4], p[5], sqrt(k))), p[0]))
		_pm.set_instance_color(n, Color(p[6], p[6].a * (1.0 - k)))
		_pm.set_instance_custom_data(n, Color(p[8], p[7], 0, 0))
		n += 1
	_p = keep
	_pm.visible_instance_count = n

func _fire_step(dt: float) -> void:
	var keep: Array = []
	var n := 0
	for f: Array in _f:
		f[2] += dt
		var k: float = f[2] / f[3]
		if k >= 1.0:
			continue
		f[0] += f[1] * dt * (1.0 - k)
		keep.append(f)
		if n < FIRES:
			_put_fire(n, f[0], f[4] * (0.5 + k), f[5] * (0.55 + k * 0.7), f[6], 1.0 - k * k)
			n += 1
	_f = keep
	for x: Array in v3.flames():      # đám cháy lâu: [chỗ, rộng, cao, hạt giống, độ mạnh]
		if n >= FIRES:
			break
		_put_fire(n, x[0], x[1], x[2], x[3], x[4])
		n += 1
	_fm.visible_instance_count = n

func _put_fire(n: int, at: Vector3, w: float, h: float, sd: float, k: float) -> void:
	_fm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3(w, h, w)), at))
	_fm.set_instance_color(n, Color.WHITE)
	_fm.set_instance_custom_data(n, Color(sd, k, 0, 0))

## Lựu đạn và cục axit đang bay.
func _fly(dt: float) -> void:
	for n: Array in nades:
		n[3] += dt
	nades = nades.filter(func(n: Array) -> bool: return n[3] < n[2])
	while _nmesh.size() < nades.size():
		_nmesh.append(v3.nade_model(root))
	for i in _nmesh.size():
		_nmesh[i].visible = i < nades.size()
		if i < nades.size():
			var n: Array = nades[i]
			var k: float = n[3] / n[2]
			_nmesh[i].position = _v(n[0], 1.5).lerp(_v(n[1], 0.06), k) + Vector3(0, sin(k * PI) * 1.7, 0)
			_nmesh[i].rotation += Vector3(9.0, 5.0, 2.0) * dt
	for n: Array in globs:
		n[3] += dt
		if n[3] >= n[2]:
			var c: Color = n[4] if n.size() > 4 else Color("a8e83c")
			spray(_v(n[1], 0.1), -PI / 2, 8, c.darkened(0.1), 70.0)
	globs = globs.filter(func(n: Array) -> bool: return n[3] < n[2])
	while _balls.size() < mini(globs.size(), 40):
		var s := SphereMesh.new()
		s.radius = 0.09
		s.height = 0.18
		s.radial_segments = 10
		s.rings = 6
		_balls.append(Kit.mesh(root, s, null, Transform3D(), false))
	for i in _balls.size():
		_balls[i].visible = i < globs.size()
		if i < globs.size():
			var n: Array = globs[i]
			var k: float = n[3] / n[2]
			_balls[i].material_override = Kit.flat(n[4] if n.size() > 4 else Color("a8e83c"), 1.6, 0.1)
			_balls[i].position = _v(n[0], 1.45).lerp(_v(n[1], 0.05), k) + Vector3(0, sin(k * PI) * 1.3, 0)

func _bolts(dt: float) -> void:
	var im: ImmediateMesh = _zap.mesh
	im.clear_surfaces()
	if _zaps.is_empty():
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: Array in _zaps:
		z[2] -= dt
		for q in 3:
			var p: Vector3 = z[0]
			for i in range(1, 11):
				var to: Vector3 = z[0].lerp(z[1], i / 10.0) + (Vector3.ZERO if i == 10 else Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)))
				var s := (to - p).cross(v3.eye - p).normalized() * (0.022 if q == 0 else 0.009)
				for w: Vector3 in [p - s, p + s, to + s, p - s, to + s, to - s]:
					im.surface_add_vertex(w)
				p = to
	im.surface_end()
	_zaps = _zaps.filter(func(z: Array) -> bool: return z[2] > 0.0)
	if _zaps.is_empty():
		im.clear_surfaces()

func _draw() -> void:
	pass
