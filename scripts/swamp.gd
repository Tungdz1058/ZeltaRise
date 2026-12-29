class_name Swamp
extends Node2D
## Phần nhìn và điều khiển riêng của khu vực 2 trên từng máy: bùn, nước, khí độc, lửa, thùng dầu, thuyền, ổ, cửa lớn.
## Host quyết định mọi chuyện; ở đây chỉ vẽ lại theo các số trong Sim.aux() và theo sự kiện.
const LOADS := {6: "bình lọc", 8: "thùng dầu", 9: "đèn lọc khí", 10: "bình nhiên liệu"}
const EVENTS := ["VỠ ỐNG KHÍ", "SẬP CỬA", "BÌNH BỊ RÒ", "RỄ BÀO TỬ"]
const TASKS := ["Nối dây", "Quay tay", "Đứng giữ"]
const TOXIC := Color("9adf4a")
const CLEAN := Color("8dffcf")
var game: Game
var clouds := {}           # id: [vị trí, bán kính, còn bao lâu, loại, tuổi]
var hisses: Array = []     # chỗ sắp rò khí: [vị trí, còn bao lâu]
var fires: Array = []      # [vị trí, bán kính, còn bao lâu, tuổi, đèn]
var props := {}            # id: [loại, hình]
var events: Array = [0, 0, 0]
var live: Array = []       # phòng 4: ba trụ sửa được
var tasks: Array = [0, 1, 2]
var clogs: Array = [Mini.PIPES, Mini.NEEDLE, Mini.PRESS]
var debt: Array = []       # Nợ nhầy: [đã hạ, cần hạ]
var fog: Array = []        # Khói nuốt phòng: [tâm vòng sạch, còn báo trước, còn bao lâu]
var stabs: Array = []      # rễ vừa đâm lên: [vị trí, bán kính, đã qua]
var sail := 0.0            # thuyền vừa trôi được bao nhiêu, người đứng trên trôi theo
var _bubbles := {}         # Kẻ Vùi Bùn sắp trồi: id: [vị trí, còn bao lâu]
var _t := 0.0
var _level := 0.0          # mực nước đang vẽ
var _fog := 0.0
var _mire: Sprite2D
var _gas := Sprite2D.new()
var _boat: Sprite2D
var _nests: Array[Sprite2D] = []
var _gates: Array = []     # cửa sập và cổng đập: [node, mức đóng]
var _hum := 0.0
var _exit := 0.0           # cửa ra đã mở tới đâu
var _under := Under.new()
var _over := Over.new()
var _bx := 0.0

func _ready() -> void:
	var ar := game.arena
	var d: Dictionary = game.boot.rush_job
	events = d.get("events", events)
	live = d.get("live", live)
	tasks = d.get("tasks", tasks)
	clogs = d.get("clogs", clogs)
	debt = d.get("debt", debt)
	fog = d.get("fog", fog)
	_level = 1.0 if ar.flood else 0.0
	_bx = ar.gen_at.x
	_mire = _quad(ImageTexture.create_from_image(_map()), "mire", -9)
	var dot := Image.create(1, 1, false, Image.FORMAT_RGB8)
	_gas = _quad(ImageTexture.create_from_image(dot), "gas", 3)
	_fog = 1.0 if ar.murk and game.phase == Sim.PLAY else 0.0
	if ar.murk:  # khói dày thì tối và đục hơn khí độc thường
		_gas.material.set_shader_parameter("thin", Color(0.27, 0.36, 0.24))
		_gas.material.set_shader_parameter("thick", Color(0.08, 0.14, 0.1))
	for x: Array in [[_under, -5], [_over, 5]]:
		x[0].sw = self
		x[0].z_index = x[1]
		add_child(x[0])
	if ar.docks.size() > 0:
		_boat = _pic("boat", 3, ar.gen_at, Vector2(0, -6))
		_boat.z_index = -3
	for at in ar.nests:
		_nests.append(_pic("nest", 3, at + Vector2(0, 8), Vector2(0, -27)))
	for h: Array in ar.hatches:
		var g := Gate.new()
		g.setup(h[0])
		g.shut = 1.0 if h[1] else 0.0
		game.world.add_child(g)
		_gates.append(g)
	for r: Rect2 in [ar.entry, ar.lift]:
		if ar.floor_no != 10:
			var b := BigDoor.new()
			b.sw = self
			b.exit = r == ar.lift
			b.position = Vector2(r.get_center().x, r.position.y)
			game.world.add_child(b)
	var v: Dictionary = game.boot.haz
	for c: Array in v.get("clouds", []):
		clouds[c[0]] = [c[1], c[2], c[3], c[5], 1.0]
	for f: Array in v.get("fires", []):
		_fire(f[0], f[1], f[2])
	for o: Array in v.get("props", []):
		_prop(o[0], o[1], o[2])

## Mặt đất vừa đổi giữa trận: tô lại chỗ nào là nước.
func remire() -> void:
	(_mire.texture as ImageTexture).update(_map())

func _map() -> Image:
	var ar := game.arena
	var im := Image.create(Arena.W, Arena.H, false, Image.FORMAT_RGB8)
	for i in Arena.W * Arena.H:
		im.set_pixel(i % Arena.W, i / Arena.W, Color(1, 0, 0) if ar.mire[i] == Arena.MUD else Color(0, 1, 0) if ar.mire[i] == Arena.WATER else Color.BLACK)
	return im

func _quad(tex: Texture2D, shader: String, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.scale = Vector2(Arena.W * Arena.T, Arena.H * Arena.T) / tex.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shader/%s.gdshader" % shader)
	m.set_shader_parameter("area", Vector2(Arena.W, Arena.H) * Arena.T)
	s.material = m
	s.z_index = z
	add_child(s)
	return s

func _pic(file: String, frames: int, at: Vector2, off: Vector2) -> Sprite2D:
	var s := Art.pic(file, frames, 1, off)
	s.position = at
	game.world.add_child(s)
	return s

func _prop(id: int, kind: int, at: Vector2) -> void:
	if props.has(id):
		return
	var s := _pic(["oil", "pod", "eye"][kind], 1 if kind == Hazard.BARREL else 2, at + Vector2(0, 6), Vector2(0, -12) if kind == Hazard.BARREL else Vector2(0, -14))
	var l := PointLight2D.new()
	l.texture = load("res://assets/img/light.png")
	l.texture_scale = 0.32
	l.energy = 0.6
	l.color = Color("ff9a5a") if kind == Hazard.BARREL else TOXIC
	l.position.y = -8
	s.add_child(l)
	props[id] = [kind, s]

func _fire(at: Vector2, r: float, time: float) -> void:
	var l := PointLight2D.new()
	l.texture = load("res://assets/img/light.png")
	l.texture_scale = r / 60.0 + 0.5
	l.color = Color("ff9a4a")
	l.position = at
	add_child(l)
	fires.append([at, r, time, 0.0, l])

func hot(at: Vector2) -> bool:
	return fires.any(func(f: Array) -> bool: return f[0].distance_to(at) < f[1])

# ---------- Mỗi khung hình ----------
func _process(dt: float) -> void:
	_t += dt
	var ar := game.arena
	var a := game.aux
	var play := game.phase == Sim.PLAY
	sail = 0.0
	if game.round_no == 7 and game.phase != Sim.REST:
		var to := a.decode_u16(2) / 16.0 if play or game.phase == Sim.LOST else ar.gen_at.x
		var was := _bx
		_bx = to if absf(to - _bx) > 90.0 else lerpf(_bx, to, minf(1.0, dt * 14.0))
		sail = _bx - was
		ar.gen_at.x = _bx
		ar.flood = play
		ar.supply = ar.gen_at + Vector2(0, 8)
		if play:
			var dock := a[0] & 15
			for k in 3:
				ar.hatch(k, k > dock - 1 or k == dock - 1 and a[6] != Marsh.AWAIT)
		if sail != 0.0:   # đồ và xác nằm trên thuyền trôi theo
			for s: Sprite2D in game.drops.values():
				if ar.gen_dist(s.position) < 1.05:
					s.position.x += sail
			game.gore.drift(sail)
		_boat.position = ar.gen_at + Vector2(0, 2.0 + sin(_t * 2.0) * 1.2 * _level)
		_boat.frame = 2 if game.phase == Sim.LOST else 1 if game.gen.frac < 0.45 else 0
	elif game.round_no == 6 and game.phase != Sim.REST:
		var here := (a[0] >> 4) - 1
		for k in 3:
			ar.hatch(k, play and k == here and events[k] == Marsh.SHUT and a[7] > 0)
	_level = move_toward(_level, game.mire.water() if game.mire else (1.0 - 0.8 * a[7] / 255.0 if a[6] == Marsh.PUMP and play else 1.0) if ar.flood else 0.0, dt / 2.2)
	for k in _gates.size():
		_gates[k].goal = 1.0 if ar.hatches[k][1] else 0.0
	for k in _nests.size():
		_nests[k].frame = 2 if a[k] == 255 and play or game.phase != Sim.PLAY else 1 if a[3] & (1 << k) else 0
		_nests[k].self_modulate = Color(0.62, 0.55, 0.6) if a[5] & (1 << k) and play and a[k] < 255 else Color.WHITE   # đang khép vỏ
		_nests[k].scale = Vector2.ONE * (1.0 + 0.025 * sin(_t * (9.0 if _nests[k].frame == 1 else 3.0) + k)) if _nests[k].frame < 2 else Vector2.ONE
	_exit = move_toward(_exit, 1.0 if game.phase in [Sim.CLEAR, Sim.REST] else 0.0, dt * 1.4)
	for id: int in clouds.keys():
		clouds[id][2] -= dt
		clouds[id][4] += dt
		if clouds[id][2] <= 0.0:
			clouds.erase(id)
	for h: Array in hisses:
		h[1] -= dt
	hisses = hisses.filter(func(h: Array) -> bool: return h[1] > 0.0)
	if fog.size() > 0:
		if fog[1] > 0.0:
			fog[1] -= dt
		else:
			fog[2] -= dt
			if fog[2] <= 0.0:
				fog = []
	for s: Array in stabs:
		s[2] += dt
	stabs = stabs.filter(func(s: Array) -> bool: return s[2] < 0.7)
	for f: Array in fires.duplicate():
		f[2] -= dt
		f[3] += dt
		f[4].energy = clampf(f[2], 0.0, 1.0) * (0.9 + 0.2 * sin(_t * 17.0 + f[0].x))
		if f[2] <= 0.0:
			f[4].queue_free()
			fires.erase(f)
	for id: int in _bubbles.keys():
		_bubbles[id][1] -= dt
		if _bubbles[id][1] <= 0.0:
			_bubbles.erase(id)
	for o: Array in props.values():
		if o[0] != Hazard.BARREL:
			o[1].frame = 1 if fmod(_t, 0.9) < 0.3 else 0
	_shade()
	_sounds(dt)
	_under.queue_redraw()
	_over.queue_redraw()

## Gửi các vòng khí và vòng sạch cho shader.
func _shade() -> void:
	_mire.material.set_shader_parameter("t", _t)
	_mire.material.set_shader_parameter("flood", _level)
	var g := PackedVector4Array()
	var c := PackedVector4Array()
	var a := game.aux
	var ar := game.arena
	var play := game.phase == Sim.PLAY
	for x: Array in clouds.values():
		if g.size() < 11:
			g.append(Vector4(x[0].x, x[0].y, x[1] * (0.35 + 0.65 * minf(1.0, x[4] * 2.0)), minf(1.0, x[2]) * 0.8))
	if play and game.round_no == 6:
		if a[6] > 4:
			var m := ar.lift.get_center()
			g.append(Vector4(m.x, m.y, a[6] * 1.06, 0.95))
		var here := (a[0] >> 4) - 1
		if here >= 0 and events[here] == Marsh.BURST and not a[2] & 8:
			var at := ar.spots_of(Arena.LOCKER)[here]
			g.append(Vector4(at.x, at.y, Tuning.BURST_SMOKE * 1.05, 0.85))
			c.append(Vector4(at.x, at.y, maxf(12.0, a[5]), 1.0))
	if game.mire:   # bão độc tím của The Mireborn: chỉ sạch trong các vòng sáng
		var mv := game.mire
		var storm: bool = mv.part == Mire.BED and mv.sub == Mire.STORM and mv.safe != Vector2.ZERO
		_fog = move_toward(_fog, 0.9 if storm else 0.0, get_process_delta_time() * 1.6)
		var tint: bool = storm or _fog > 0.05
		_gas.material.set_shader_parameter("thin", Color(0.62, 0.3, 0.86) if tint else Color(0.42, 0.72, 0.18))
		_gas.material.set_shader_parameter("thick", Color(0.3, 0.08, 0.46) if tint else Color(0.16, 0.34, 0.12))
		for v: Vector2 in [mv.safe, mv.safe_next]:
			if v != Vector2.ZERO:
				c.append(Vector4(v.x, v.y, Tuning.MB_SAFE_R[clampi(game.online() - 1, 0, 3)] + 6.0, 1.0))
		c.append(Vector4(game.pos.x, game.pos.y, 60.0, 0.3))
	elif fog.size() > 0:   # cả phòng ngập khói, chỉ còn một vòng sạch
		_fog = move_toward(_fog, 0.0 if fog[1] > 0.0 else 0.93, get_process_delta_time() * 0.7)
		c.append(Vector4(fog[0].x, fog[0].y, Tuning.SWALLOW_R[clampi(game.online() - 1, 0, 3)], 1.0))
		var me := game.pos if game.mine().state != Sim.OUT else game.cam.position
		c.append(Vector4(me.x, me.y, Tuning.FOG_SEE, 0.42))
	elif ar.murk:
		_fog = move_toward(_fog, 1.0 if play and game.aux[4] & 15 < Tuning.PYLONS else 0.0, get_process_delta_time() * 0.5)
		var e := ar.entry.get_center()
		c.append(Vector4(e.x, e.y, 90.0, 1.0))
		var see := game.pos if game.mine().state != Sim.OUT else game.cam.position
		c.append(Vector4(see.x, see.y, Tuning.FOG_SEE, 0.42))
		var r: float = Tuning.LAMP_RADIUS[clampi(game.online() - 1, 0, 3)]
		if a[4] & 32:   # trụ đầu: đèn chập chờn, chỗ sạch thật sự là vòng nhỏ
			r *= lerpf(Tuning.FLICKER, 0.82, clampf(sin(_t * 19.0) * sin(_t * 7.3), 0.0, 1.0))
		for w: Actor in game.actors.values():
			if w.marks & Skills.M_CARRY and w.state == Sim.NORMAL:
				c.append(Vector4(w.position.x, w.position.y, r, 1.0))
		for s: Sprite2D in game.drops.values():
			if s.frame == 5:
				c.append(Vector4(s.position.x, s.position.y, r, 1.0))
		for k in 3:
			if a[k] == 255 and live.size() > k:
				var at := ar.spots_of(Arena.PYLON)[live[k]]
				c.append(Vector4(at.x, at.y, Tuning.PYLON_RADIUS, 1.0))
	else:
		_fog = move_toward(_fog, 0.0, get_process_delta_time() * 0.6)
	_gas.visible = _fog > 0.0 or g.size() > 0
	var m: ShaderMaterial = _gas.material
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("base", _fog * 0.97)
	m.set_shader_parameter("gas_n", g.size())
	m.set_shader_parameter("clear_n", mini(12, c.size()))
	g.resize(14)
	c.resize(12)
	m.set_shader_parameter("gas", g)
	m.set_shader_parameter("clear", c)

## Phòng 4: trụ còn sửa được kêu rè, càng gần càng rõ.
func _sounds(dt: float) -> void:
	_hum -= dt
	if _hum > 0.0 or game.phase != Sim.PLAY:
		return
	_hum = 1.15
	if game.round_no == 9:
		for k in live.size():
			if game.aux[k] < 255:
				Sfx.play("hum", game.arena.spots_of(Arena.PYLON)[live[k]], 6.0, 0.02)
	if fires.size() > 0:
		Sfx.play("burn", fires[0][0], -4.0, 0.15)

# ---------- Sự kiện ----------
## Trả về true nếu sự kiện này chỉ của khu vực 2.
func handle(e: Array) -> bool:
	match e[0]:
		"gas":
			clouds[e[1]] = [e[2], e[3], e[4], e[5], 0.0]
			Sfx.play("hiss", e[2], -2.0 if e[5] == Hazard.PUFF else 3.0)
		"ungas":
			if clouds.has(e[1]):
				clouds[e[1]][2] = minf(clouds[e[1]][2], 0.35)
		"leak":
			hisses.append([e[1], Tuning.LEAK_WARN])
			game.warns.add(4, e[1], Vector2(Tuning.LEAK_RADIUS * 0.94, 0), Tuning.LEAK_WARN)
			Sfx.play("hiss", e[1], 5.0)
			if e[1].distance_to(game.pos) < 240.0:
				game.hud.feed("Có tiếng xì! Khí độc sắp phun", TOXIC)
		"flame":
			_fire(e[1], e[2], e[3])
			Sfx.play("burn", e[1], 2.0)
		"prop":
			_prop(e[1], e[2], e[3])
		"unprop":
			if props.has(e[1]):
				var s: Sprite2D = props[e[1]][1]
				game.fx.burst(s.position, -PI / 2, 14, Color("e8704a") if props[e[1]][0] == Hazard.BARREL else TOXIC, 130.0)
				Sfx.play("break", s.position, -4.0)
				s.queue_free()
				props.erase(e[1])
		"prophit":
			if props.has(e[1]):
				Sfx.play("tink", props[e[1]][1].position, -4.0)
				props[e[1]][1].self_modulate = Color(2, 2, 2)
				create_tween().tween_property(props[e[1]][1], "self_modulate", Color.WHITE, 0.15)
		"flash":
			game.fx.ring(e[1], e[2], Color("ffb04a"), 0.35)
			Sfx.play("burn", e[1])
		"cough":
			if e[1] == Net.my_slot:
				game.hud.sick = 1.0
				Sfx.play("cough", Vector2.INF, -6.0, 0.15)
		"bare":
			if game.zv.has(e[1]):
				game.zv[e[1]].look = 8
				game.fx.burst(game.zv[e[1]].node.position, -PI / 2, 14, Color("5fc48a"), 120.0)
		"lurk":
			_bubbles[e[1]] = [e[2], e[3]]
			game.warns.add(4, e[2], Vector2(Tuning.LURK_REACH, 0), e[3])
			Sfx.play("bubble", e[2], 4.0)
		"surface":
			_bubbles.erase(e[1])
			game.fx.burst(e[2], -PI / 2, 20, Color("5a4630"), 150.0)
			Sfx.play("splash", e[2], 2.0)
		"hatch":
			game.shake = maxf(game.shake, 4.0)
			Sfx.play("clang", Vector2.INF, 3.0)
			if game.round_no == 7:
				game.hud.banner("CỔNG ĐÃ MỞ", "Lên thuyền ngay! Đủ người là thuyền chạy")
			elif e[2]:
				game.hud.feed("Cửa sập xuống!", UI.RED)
			else:
				game.hud.feed("Cửa đã mở", UI.GREEN)
		"case":
			var solo := game.online() == 1
			game.hud.banner(EVENTS[e[2]], [["Đứng trong vòng sạch cạnh tủ. Vòng thu nhỏ dần", "Giữ vòng khí sạch cạnh tủ. Vòng thu nhỏ dần, ra ngoài là ngấm độc ngay"],
				["Zombie ở cả hai bên cửa. Cầm cự, cửa sẽ tự nhả", "Zombie ở cả hai bên cửa. Người ở ngoài quay tay cầm theo nhịp"], ["Mang bình về máy lọc. Độc lên cao thì đặt xuống mà nghỉ", "Cầm bình ngấm độc rất nhanh, sau lưng để lại khói. Phải chuyền nhau"],
				["Bắn hết túi bào tử, rồi cắt rễ", "Một người cắt rễ, những người khác bắn túi bào tử"]][e[2]][0 if solo else 1])
			Sfx.play("alarm")
			game.shake = 4.0
		"cased":
			game.hud.feed("Lấy được bình lọc rồi. Mang về máy lọc khí", UI.GREEN)
			Sfx.play("power")
		"purge":
			game.hud.banner("MÁY LỌC ĐANG CHẠY", "Giữ máy %d giây. Bình tắc thì gỡ ngay" % int(Tuning.PURGE_TIME))
			Sfx.play("power")
		"clog":
			game.hud.banner("BÌNH LỌC %d BỊ TẮC" % (e[1] + 1), ["Xoay ống cho thông dòng", "Canh kim", "Giữ áp suất"][{Mini.PIPES: 0, Mini.NEEDLE: 1, Mini.PRESS: 2}.get(clogs[clampi(e[1], 0, 2)], 0)] + ". Làm sai thì khói tràn vào lại")
			Sfx.play("alarm")
		"leg":
			match e[1]:
				Marsh.SAIL:
					game.hud.feed("Thuyền đang chạy. Zombie sẽ trèo lên từ mọi phía", Color("6fb7e8"))
					Sfx.play("wave", Vector2.INF, 2.0)
					Sfx.play("lift", Vector2.INF, -6.0)
				Marsh.GATE:
					game.hud.banner("CỔNG %d" % e[2], [["Ra bệ van giữ kim ở vùng xanh. Người còn lại giữ thuyền", "Hai người giữ hai kim cùng lúc, người còn lại giữ thuyền"][1 if game.online() >= Tuning.WHEEL_BOTH else 0], "Một người ra bệ van xoay ống dẫn nước", "Một người ra bệ van nhớ thứ tự đèn"][clampi(e[2] - 1, 0, 2)])
					Sfx.play("clang")
				Marsh.PLUG:
					game.hud.banner("CUỐI HỒ", "Cửa ra nằm dưới nước. Nối máy bơm trên thuyền để rút nước")
					Sfx.play("round")
				Marsh.PUMP:
					game.hud.banner("MÁY BƠM ĐANG CHẠY", "Giữ thuyền %d giây, phải có người đứng trên thuyền" % int(Tuning.PUMP_TIME))
					Sfx.play("power")
		"gateopen":
			Sfx.play("power")
		"siphon":
			Sfx.play("wave", Vector2.INF, 4.0)
			game.hud.feed("Nước đã rút, cửa ra lộ rồi", UI.GREEN)
		"climb":
			if game.zv.has(e[1]):
				game.fx.burst(game.zv[e[1]].node.position, -PI / 2, 8, Color("6a8f6a"), 90.0)
				Sfx.play("splash", game.zv[e[1]].node.position, -4.0)
		"cranked":
			Sfx.play("repair" if e[1] else "wrong", e[2], 0.0 if e[1] else -6.0)
		"nestshut":
			game.hud.banner("Ổ KHÉP VỎ", "Bắn vỡ các mắt nhầy quanh nó rồi mới đốt tiếp được")
			game.fx.ring(game.arena.nests[e[1]], 60.0, Color("9adf4a"), 0.6)
			Sfx.play("slime", game.arena.nests[e[1]], 5.0)
		"nestopen":
			game.hud.feed("Vỏ ổ mở lại rồi, đốt tiếp đi!", UI.GREEN)
			Sfx.play("break", game.arena.nests[e[1]])
		"eroot":
			stabs.append([e[1], e[2], 0.0])
			game.fx.burst(e[1], -PI / 2, 14, Color("5a4630"), 170.0)
			game.shake = maxf(game.shake, 3.0 * (1.0 - minf(1.0, game.pos.distance_to(e[1]) / 200.0)))
			Sfx.play("break", e[1], -2.0, 0.2)
		"rooted":
			game.hud.banner("RỄ QUẤN KÍN TRỤ", "Bắn hết túi bào tử thì mới sửa nhanh được")
			Sfx.play("slime", Vector2.INF, 2.0)
		"stalk":
			game.hud.banner("CÓ THỨ GÌ ĐÓ TRONG KHÓI", "Nó đang rình. Chưa giết được đâu, lo sửa trụ đi")
		"hunt":
			game.hud.banner("KẺ TÁI SINH LAO TỚI", "Đủ ba trụ rồi, giờ thì giết được nó. Đốt lớp nhầy trước")
			Sfx.play("roar", Vector2.INF, 2.0)
		"tar":
			game.hud.feed("Kẻ Bọc Nhựa! Đạn không ăn thua, dụ nó lại gần thùng dầu rồi đốt", Color("d8a050"))
			Sfx.play("gurgle", Vector2.INF, 2.0)
		"swallow":
			fog = [e[1], e[2], e[3]] if e[3] > 0.0 else []
			if e[3] > 0.0:
				game.hud.banner("KHÓI SẮP NUỐT CẢ PHÒNG", "Chạy vào vòng sạch trong %d giây!" % int(e[2]))
				Sfx.play("siren", Vector2.INF, -4.0)
				Sfx.play("hiss", Vector2.INF, 4.0)
			else:
				game.hud.feed("Khói đã tan", UI.GREEN)
		"swallowed":
			game.hud.feed("Chúng tới từ bốn phía! Đừng ra khỏi vòng", UI.RED)
			Sfx.play("roar", Vector2.INF, -4.0)
		"debt":
			debt = [e[1], e[2]]
		"paid":
			debt = []
			game.hud.banner("NỢ NHẦY", "Con mẹ tới đòi. Lớp nhầy chặn hết đạn, phải đốt trước")
			Sfx.play("roar", Vector2.INF, 2.0)
		"nestcry":
			game.fx.ring(game.arena.nests[e[1]], 260.0, Color("ff7a4a"), 1.0)
			game.shake = maxf(game.shake, 4.0)
			Sfx.play("roar", game.arena.nests[e[1]], 2.0, 0.3)
		"nestdead":
			game.fx.boom(game.arena.nests[e[1]])
			game.hud.banner("Ổ ĐÃ CHÁY RỤI", "Còn %d ổ" % (Tuning.NESTS - e[2]) if e[2] < Tuning.NESTS else "Có thứ gì đó đang trồi lên...")
			game.shake = 7.0
			Sfx.play("break")
		"nesthit":
			Sfx.play("tink", game.arena.nests[e[1]], -4.0)
		"birth":
			game.fx.burst(game.arena.nests[e[1]] + Vector2(0, 14), PI / 2, 12, Color("5fc48a"), 90.0)
		"clearair":
			game.hud.banner("KHÓI ĐANG TAN", "Có tiếng chân nặng đang tới gần")
			Sfx.play("sweep")
		"esoft":
			game.fx.burst(e[2], -PI / 2, 20, Color("5fc48a"), 140.0)
			game.hud.feed("Lớp nhầy chảy ra! Bắn đi", UI.GREEN)
			Sfx.play("burn", e[2])
		"elie":
			game.hud.banner("NÓ ĐANG LIỀN LẠI", "Đốt nó trước khi nó đứng dậy!")
			Sfx.play("slam", e[2])
			if game.elites.has(e[1]):
				game.elites[e[1]].rise = e[3]
				game.elites[e[1]].rise_n = e[3]
		"eback":
			game.hud.feed("Kẻ Tái Sinh đã đứng dậy!", UI.RED)
			game._quake(e[2], 46.0)
			Sfx.play("roar", e[2], 2.0)
		"espray":
			for i in 22:
				var v: Vector2 = e[3].rotated(randf_range(-1, 1) * Tuning.REV_SPRAY_ARC) * randf_range(0.35, 1.0)
				game.fx.globs.append([e[2], e[2] + v, 0.18 + v.length() / 700.0, 0.0, Color("5fc48a")])
			Sfx.play("spit", e[2], 4.0)
		"ecry":
			game.fx.ring(e[2], 150.0, Color("9adf4a"), 0.8)
			Sfx.play("roar", e[2], 0.0, 0.2)
		"emark":
			for w: Array in game.warns.list:
				if w[5] == e[1] and not w[6]:
					if w[0] == 9:
						w[1] = e[2]
					elif w[0] == 8:
						w[2] = e[2] - w[1]
		_:
			return false
	return true

# ---------- Điều khiển ----------
## Việc phím dùng sẽ làm lúc này.
func target() -> String:
	var a := game.aux
	var ar := game.arena
	var me := game.mine()
	var carry := me.marks & Skills.M_CARRY != 0
	if game.phase != Sim.PLAY:
		return ""
	if game.mire:
		return game.mire.target()
	if game.round_no == 9:
		var k := pylon()
		if k >= 0 and a[k] < 255:
			return ["wires", "turn", "stand"][tasks[k]]
	if carry:
		return "putdown"
	for s: Sprite2D in game.drops.values():
		if s.frame == 5 and s.position.distance_to(game.pos) < Tuning.USE_RANGE:
			return "part"
	match game.round_no:
		6:
			var here := (a[0] >> 4) - 1
			var k := game.near_spot(Arena.LOCKER)
			if k >= 0 and here < 0 and not a[2] & (1 << k) and a[2] >> 4 == 0:
				return "locker"
			if k >= 0 and k == here and events[k] == Marsh.ROOT and not a[2] & 8:
				return "root"
			if here >= 0 and events[here] == Marsh.SHUT and a[7] > 0 and game.near_spot(Arena.CRANK) == here:
				return "crank"
			if a[4] > 0 and game.near_spot(Arena.PURIFIER) >= 0:
				return "unclog"
		7:
			var k := game.near_spot(Arena.WHEEL)
			if k >= 0 and a[6] == Marsh.GATE and k / 2 == (a[0] & 15) - 1:
				return "wheel"
			if ar.gen_dist(game.pos) < 0.95:
				if a[6] == Marsh.PLUG:
					return "plug"
				if game.gen.frac < 0.99 and not me.gash:
					return "patch"
	return ""

func pylon() -> int:
	var i := game.near_spot(Arena.PYLON)
	return live.find(i) if i >= 0 else -1

## [chữ, tiến độ, màu] hiện ở giữa dưới màn hình.
func prompt(what: String) -> Array:
	if game.mire:
		return game.mire.prompt(what)
	var a := game.aux
	var use := game.hud._use_text()
	var key := Settings.key_name("use")
	var it: String = LOADS.get(game.round_no, "đồ")
	match what:
		"part":
			return ["Bấm %s để %s %s%s" % [key, "cầm" if game.round_no != 8 else "vác", it, "" if game.free_hands() else ". Khi mang thì không bắn được"], 0.0, UI.TEXT]
		"putdown":
			return [{6: "Mang về máy lọc khí, hoặc bấm %s để ném cho đồng đội" % key, 8: "Vác tới sát ổ là tự đặt xuống. Bấm %s để ném, thùng rơi xuống thì bắn cho nổ" % key, 9: "" if game.free_hands() else "Đang giữ đèn. Bấm %s để chuyền cho đồng đội" % key}.get(game.round_no, ""), 0.0, Color("7be0ff")]
		"locker":
			return ["Bấm %s để mở tủ bình lọc. Đợi đồng đội tới đủ hãy mở" % key if game.online() > 1 else "Bấm %s để mở tủ bình lọc" % key, 0.0, UI.HOT]
		"root":
			return ["%s và đứng yên để cắt rễ" % use + (". Còn túi bào tử thì cắt rất chậm" if _pods() > 0 else ""), maxf(0.01, a[1] / 255.0), UI.HOT]
		"crank":
			return ["Bấm %s để quay cửa lên theo nhịp" % key, maxf(0.01, a[1] / 255.0), UI.HOT]
		"unclog":
			return ["Bấm %s để gỡ bình tắc" % key, 0.0, UI.HOT]
		"wheel":
			var both := game.online() >= Tuning.WHEEL_BOTH
			return ["Bấm %s để %s" % [key, ["giữ kim van" + (". Phải có người ở van bên kia cùng lúc" if both else ""), "xoay ống dẫn nước", "bấm lại thứ tự đèn"][clampi((a[0] & 15) - 1, 0, 2)]], 0.0, UI.HOT]
		"plug":
			return ["%s và đứng yên để nối máy bơm" % use, maxf(0.01, a[7] / 255.0), UI.HOT]
		"patch":
			return ["%s và đứng yên để vá thuyền" % use, game.gen.frac, UI.TEXT]
		"turn":
			return ["%s và đứng yên để quay máy%s" % [use, ". Cần hai người cùng quay" if game.online() >= Tuning.HAND_BOTH else ""], maxf(0.01, a[pylon()] / 250.0), UI.HOT]
		"stand":
			return ["Đứng yên trong vòng sáng cho tới khi trụ chạy", maxf(0.01, a[pylon()] / 250.0), UI.HOT]
		"wires":
			return ["Bấm %s để nối dây" % key, 0.0, UI.HOT]
	return ["", 0.0, UI.TEXT]

func near(at: Vector2) -> bool:
	return at.distance_to(game.pos) < 90.0

func _pods() -> int:
	return props.values().filter(func(o: Array) -> bool: return o[0] == Hazard.POD).size()

## Dòng mục tiêu ở trên cùng, kèm mũi tên chỉ đường.
func line(h: Hud, s: Vector2) -> String:
	if game.mire:
		return game.mire.line(h, s)
	var a := game.aux
	var ar := game.arena
	var bar := Rect2(s.x * 0.5 - 150, 78, 300, 8)
	var held := game.actors.values().any(func(t: Actor) -> bool: return t.marks & Skills.M_CARRY != 0)
	match game.round_no:
		6:
			var here := (a[0] >> 4) - 1
			var sink := ar.spots_of(Arena.PURIFIER)[0]
			if a[2] >> 4 == Marsh.PURGE:
				h._pointer(sink, s, CLEAN, "Máy lọc")
				h._bar(bar, 1.0 - a[3] / Tuning.PURGE_TIME, CLEAN)
				return "BÌNH TẮC! Có người gỡ thì máy mới chạy tiếp" if a[4] > 0 else "Giữ máy lọc thêm %d giây, khói ở cửa ra đang rút" % a[3]
			if here < 0:
				for k in 3:
					if not a[2] & (1 << k):
						h._pointer(ar.spots_of(Arena.LOCKER)[k], s, CLEAN, "Tủ")
				return "Tìm bình lọc trong ba nhà kho (%d/%d)" % [a[0] & 15, Tuning.BOTTLES]
			if a[2] & 8:
				if held:
					h._pointer(sink, s, CLEAN, "Máy lọc")
				_point_load(h, s, "Bình lọc")
				return "Mang bình lọc về máy lọc khí (%d/%d)" % [a[0] & 15, Tuning.BOTTLES] + (". Bình rò, đừng cầm lâu" if events[here] == Marsh.LEAK else "")
			var at := ar.spots_of(Arena.LOCKER)[here]
			h._pointer(at, s, CLEAN, "Tủ")
			if a[1] > 0:
				h._bar(bar, a[1] / 255.0, CLEAN)
			if events[here] == Marsh.BURST:
				return "Giữ vòng khí sạch cạnh tủ"
			if events[here] == Marsh.SHUT:
				return "Cửa sập: người ở ngoài quay tay cầm theo nhịp"
			return "Rễ quấn kín tủ. Còn %d túi bào tử" % _pods()
		7:
			var frac := game.gen.frac
			h._pointer(ar.gen_at, s, UI.RED if frac < 0.35 else Color("6ff2d0"), "Thuyền")
			h._bar(Rect2(s.x * 0.5 - 150, 78, 300, 12), frac, UI.RED if frac < 0.35 else Color("6ff2d0"))
			var dock := a[0] & 15
			match a[6]:
				Marsh.AWAIT:
					var out := game.actors.values().filter(func(t: Actor) -> bool: return t.on and t.state != Sim.OUT and ar.gen_dist(t.position) >= 1.0).size()
					return "Lên thuyền! Còn thiếu %d người, thuyền chạy sau %d giây" % [out, a[1]]
				Marsh.SAIL:
					return "Giữ thuyền, đừng rơi xuống nước. Tới %s sau %d giây" % ["cổng %d" % dock if dock <= Tuning.GATES else "cuối hồ", a[1]]
				Marsh.GATE:
					for k in 2:
						h._pointer(ar.spots_of(Arena.WHEEL)[(dock - 1) * 2 + k], s, Color("ffcf5a"), "Bệ van")
						if dock == 1:
							h._bar(Rect2(s.x * 0.5 - 150 + k * 154, 96, 146, 7), a[4 + k] / 255.0, Color("ffcf5a"))
					return "Cổng %d/%d: %s, những người khác giữ thuyền" % [dock, Tuning.GATES, ["hai người ra hai bệ van" if game.online() >= Tuning.WHEEL_BOTH else "ra bệ van giữ kim", "một người ra bệ van xoay ống", "một người ra bệ van nhớ đèn"][clampi(dock - 1, 0, 2)]]
				Marsh.PLUG:
					return "Nối máy bơm trên thuyền để rút nước, cửa ra nằm dưới đáy"
			h._bar(Rect2(s.x * 0.5 - 150, 96, 300, 8), a[7] / 255.0, CLEAN)
			return "Máy bơm đang rút nước: giữ thuyền thêm %d giây" % ceili(Tuning.PUMP_TIME * (1.0 - a[7] / 255.0))
		8:
			var n := a[4] & 15
			if n < Tuning.NESTS:
				var y := 78.0
				for k in 3:
					if a[k] < 255:
						h._pointer(ar.nests[k], s, Color("ff7a4a"), "Ổ %d" % (k + 1))
					if a[k] > 0 and a[k] < 255:
						h._bar(Rect2(s.x * 0.5 - 150, y, 300, 7), a[k] / 250.0, UI.HOT if a[3] & (1 << k) else Color("8a5a4a"))
						y += 12.0
				if not held:
					_point_load(h, s, "Thùng dầu")
				if a[5] > 0:
					return "Ổ đang khép vỏ: bắn vỡ mắt nhầy quanh nó"
				return "Đốt ba ổ sinh sản (%d/%d). Phải đứng gần thì nó mới cháy" % [n, Tuning.NESTS]
			return "Kẻ Tái Sinh: đốt cho chảy lớp nhầy rồi bắn" if a[4] & 16 else "Mặt đất đang rung..."
		9:
			var n := a[4] & 15
			if n < Tuning.PYLONS:
				if not held:
					_point_load(h, s, "Đèn lọc")
				var y := 78.0
				for k in live.size():
					if a[k] < 255 and a[k] > 0:
						h._bar(Rect2(s.x * 0.5 - 150, y, 300, 7), a[k] / 250.0, Color("ffcf5a"))
						h._pointer(ar.spots_of(Arena.PYLON)[live[k]], s, Color("ffcf5a"), "Trụ")
						y += 12.0
					elif a[5] and a[k] == 0:
						h._pointer(ar.spots_of(Arena.PYLON)[live[k]], s, Color("6fb7e8"), "Tiếng rè")
						break
				return "Tìm trụ điện còn sửa được theo tiếng rè (%d/%d)" % [n, Tuning.PYLONS]
			return "Hạ Kẻ Tái Sinh. Đốt cho chảy lớp nhầy rồi bắn" if a[4] & 16 else "Khói đang tan. Chuẩn bị!"
	return ""

func _point_load(h: Hud, s: Vector2, name: String) -> void:
	for d: Sprite2D in game.drops.values():
		if d.frame == 5:
			h._pointer(d.position, s, Color("7be0ff"), name)

# ---------- Vẽ sát mặt đất ----------
class Under extends Node2D:
	var sw: Swamp
	func _draw() -> void:
		var g := sw.game
		var ar := g.arena
		var a := g.aux
		var t := sw._t
		var play := g.phase == Sim.PLAY
		for f: Array in sw.fires:  # nền cháy
			draw_set_transform(f[0], 0.0, Vector2(1.0, 0.72))
			draw_circle(Vector2.ZERO, f[1], Color(0.5, 0.14, 0.04, 0.5 * clampf(f[2], 0, 1)))
			draw_circle(Vector2.ZERO, f[1] * 0.7, Color(0.95, 0.4, 0.1, 0.28 * clampf(f[2], 0, 1)))
			draw_set_transform(Vector2.ZERO)
		for h: Array in sw.hisses:
			for i in 4:
				var k := fmod(t * 2.2 + i * 0.25, 1.0)
				draw_circle(h[0] + Vector2(sin(i * 9.0 + t * 3.0) * 6.0, -k * 26.0), 2.0 + k * 5.0, Color(0.6, 0.87, 0.29, 0.5 * (1.0 - k)))
		for v: Game.ZV in g.zv.values():  # Kẻ Vùi Bùn đang nằm: chỉ thấy bọt sủi
			if v.kind == 4 and v.state == Sim.RISE:
				_foam(v.node.position, t + v.phase, 0.55)
		for b: Array in sw._bubbles.values():
			_foam(b[0], t * 2.6, 1.0)
		if not play:
			return
		if sw.fog.size() > 0:
			_ring(sw.fog[0], Tuning.SWALLOW_R[clampi(g.online() - 1, 0, 3)], sw.fog[2] / Tuning.SWALLOW_TIME, CLEAN if sw.fog[1] <= 0.0 or fmod(t, 0.4) < 0.2 else Color.WHITE)
		match g.round_no:
			6:
				var here := (a[0] >> 4) - 1
				if here >= 0 and sw.events[here] == Marsh.BURST and not a[2] & 8:
					_ring(ar.spots_of(Arena.LOCKER)[here], a[5], a[1] / 255.0, CLEAN)
			9:
				for k in sw.live.size():
					var at := ar.spots_of(Arena.PYLON)[sw.live[k]]
					if a[k] == 255:
						draw_arc(at, Tuning.PYLON_RADIUS, 0, TAU, 60, Color(CLEAN, 0.25), 1.5)
					else:  # dây cáp trên sàn dẫn tới trụ còn sống
						for i in 3:
							var d := Vector2.from_angle(sw.live[k] * 1.7 + i * 2.1)
							var p := at + d * 12.0
							for n in 7:
								var q := p + d.rotated(sin(n * 1.3 + i) * 0.5) * 15.0
								draw_line(p, q, Color("23281f"), 3.0)
								draw_line(p, q, Color(1.0, 0.8, 0.35, 0.35 + 0.35 * sin(t * 5.0 - n)), 1.0)
								p = q
						if sw.tasks[k] == Marsh.STAND and a[k] > 0:
							_ring(at, Tuning.WARM_RING, a[k] / 250.0, Color("ffcf5a"))
	func _ring(at: Vector2, r: float, k: float, c: Color) -> void:
		draw_circle(at, r, Color(c, 0.09))
		draw_arc(at, r, 0, TAU, 56, Color(c, 0.45), 1.5)
		draw_arc(at, r, -PI / 2, -PI / 2 + TAU * k, 56, Color(c, 0.95), 4.0)
	func _foam(at: Vector2, t: float, k: float) -> void:
		draw_set_transform(at, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, 11.0, Color(0.1, 0.07, 0.04, 0.6 * k))
		draw_set_transform(Vector2.ZERO)
		for i in 6:
			var u := fmod(t * 1.1 + i * 0.173, 1.0)
			var p := at + Vector2(sin(i * 2.4) * 8.0, cos(i * 3.1) * 4.0 - u * 3.0)
			draw_circle(p, 1.0 + u * 2.6, Color(0.62, 0.5, 0.32, k * (1.0 - u * 0.4)))
			draw_circle(p - Vector2(0.6, 0.6), 0.6 + u, Color(0.92, 0.85, 0.62, k * (1.0 - u)))

## Ngọn lửa, vẽ trên người và zombie.
class Over extends Node2D:
	var sw: Swamp
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
	func _draw() -> void:
		var t := sw._t
		for s: Array in sw.stabs:   # rễ trồi lên rồi rút xuống
			var u: float = s[2] / 0.7
			var tall: float = sin(minf(1.0, u * 1.5) * PI * 0.5) * (1.0 - maxf(0.0, u - 0.6) / 0.4)
			for i in 7:
				var a: float = TAU * i / 7.0 + s[0].x
				var foot: Vector2 = s[0] + Vector2(cos(a), sin(a) * 0.6) * float(s[1]) * (0.62 if i % 2 else 0.25)
				var top: Vector2 = foot + Vector2(cos(a) * 7.0, -(24.0 + 9.0 * (i % 3)) * tall)
				var w := 4.5 - 0.5 * (i % 3)
				draw_colored_polygon(PackedVector2Array([foot - Vector2(w + 1, 0), top + Vector2(0, -2), foot + Vector2(w + 1, 0)]), Color("0c0a08"))
				draw_colored_polygon(PackedVector2Array([foot - Vector2(w, 0), top, foot + Vector2(w * 0.2, 0)]), Color("7a5a3a"))
				draw_colored_polygon(PackedVector2Array([foot + Vector2(w * 0.2, 0), top, foot + Vector2(w, 0)]), Color("42301f"))
		for v: Game.ZV in sw.game.zv.values():
			if v.burn and v.node.visible:   # đang bén lửa
				Fx.flame(self, v.node.position + Vector2(-4, 2), Vector2(15, 24), t + v.phase)
				Fx.flame(self, v.node.position + Vector2(5, 0), Vector2(12, 19), t * 1.2 + v.phase + 1.0)
			elif v.kind == 10:   # dấu lửa: con này phải đốt
				var y := -58.0 + sin(t * 4.0) * 1.5
				draw_circle(v.node.position + Vector2(0, y), 7.5, Color(0.05, 0.04, 0.05, 0.85))
				Fx.flame(self, v.node.position + Vector2(0, y + 6), Vector2(9, 13), t)
		for f: Array in sw.fires:
			var k: float = clampf(f[2], 0.0, 1.0) * clampf(f[3] * 5.0, 0.0, 1.0)
			var n := int(f[1] * 0.42) + 3
			for i in n:
				var a := i * 2.4
				var p: Vector2 = f[0] + Vector2(cos(a), sin(a) * 0.72) * f[1] * 0.92 * sqrt((i + 0.5) / n)
				Fx.flame(self, p + Vector2(0, 5), Vector2(22, 32) * (0.62 + 0.13 * (i % 4)) * k, t + i * 0.31)

## Cửa sập của nhà kho, cổng của con đập.
class Gate extends Node2D:
	var shut := 0.0
	var goal := 0.0
	var _r := Rect2()
	func setup(list: Array) -> void:
		var a := Vector2(1e9, 1e9)
		var b := Vector2.ZERO
		for c: int in list:
			var p := Vector2(c % Arena.W, c / Arena.W) * Arena.T
			a = a.min(p)
			b = b.max(p + Vector2(Arena.T, Arena.T))
		position = Vector2(a.x, b.y)
		_r = Rect2(Vector2(0, a.y - b.y), b - a)
	func _process(dt: float) -> void:
		shut = move_toward(shut, goal, dt * (5.0 if goal > shut else 1.2))
		queue_redraw()
	func _draw() -> void:
		var tall := 26.0
		if _r.size.y > _r.size.x and shut <= 0.02:   # cổng đập đã hạ xuống đáy: thuyền chạy ngang qua
			return
		draw_rect(_r, Color(0.08, 0.1, 0.08, 0.55))
		if _r.size.y > _r.size.x:  # cổng đập: các thanh thép dựng đứng
			for i in int(_r.size.y / 8.0):
				var y := _r.position.y + 4.0 + i * 8.0
				var h := tall * shut
				draw_texture_rect_region(Art.tex("piston"), Rect2(2, y - h, _r.size.x - 4, h + 4), Rect2(0, 0, 12, minf(32.0, h + 4)), Color(1.3, 1.4, 1.3))
				draw_rect(Rect2(2, y - h, _r.size.x - 4, 1.4), Color("a8bcb0"))
			return
		var h := (tall + 4.0) * shut
		if h > 0.0:
			draw_texture_rect_region(Art.tex("gate"), Rect2(0, -h, _r.size.x, h), Rect2(0, 32.0 - minf(32.0, h), minf(64.0, _r.size.x), minf(32.0, h)), Color(1.3, 1.3, 1.3))

## Cửa lớn nối các phòng.
class BigDoor extends Node2D:
	var sw: Swamp
	var exit := false
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var w := 36.0
		var h := 40.0
		var k := sw._exit if exit else 0.0
		if exit and sw.game.ride >= 0.0:
			k = 1.0
		var o := Vector2(-w, -h - 2)
		draw_texture_rect(Art.tex("door_frame"), Rect2(o - Vector2(6, 7), Vector2(w * 2 + 12, 50)), false, Color(1.3, 1.3, 1.3))
		if k > 0.0:  # ánh sáng từ phòng bên kia
			draw_rect(Rect2(o + Vector2(w * (1.0 - k), 0), Vector2(w * 2 * k, h)), Color(0.55, 0.85, 0.65, 0.16))
			draw_rect(Rect2(o + Vector2(w * (1.0 - k), h - 6), Vector2(w * 2 * k, 6)), Color(0.55, 0.95, 0.7, 0.3))
		for side in 2:
			var x := o.x - w * 0.86 * k if side == 0 else o.x + w + w * 0.86 * k
			var l := maxf(x, o.x)
			var r := minf(x + w, o.x + w * 2)
			if r <= l:
				continue
			var part := r - l
			draw_texture_rect_region(Art.tex("door_leaf"), Rect2(l, o.y, part if side == 0 else -part, h), Rect2(36.0 - part, 0, part, 40), Color(1.35, 1.35, 1.35))
		var c := Color("7bffb8") if exit and k > 0.0 else Color("ff5a4a")
		draw_circle(Vector2(0, o.y - 9), 4.0, Color("15131c"))
		draw_circle(Vector2(0, o.y - 9), 3.0, c)
		draw_circle(Vector2(-1, o.y - 10), 1.2, Color(1, 1, 1, 0.8))
