class_name Swamp
extends Node2D
## Phần nhìn và điều khiển riêng của khu vực 2 trên từng máy: bùn, nước, khí độc, lửa, thùng dầu, thuyền, ổ, cửa lớn.
## Host quyết định mọi chuyện; ở đây chỉ vẽ lại theo các số trong Sim.aux() và theo sự kiện.
const LOADS := {6: "bình lọc", 8: "thùng dầu", 9: "đèn lọc khí"}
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
	_level = 1.0 if ar.flood else 0.0
	_bx = ar.gen_at.x
	var im := Image.create(Arena.W, Arena.H, false, Image.FORMAT_RGB8)
	for i in Arena.W * Arena.H:
		im.set_pixel(i % Arena.W, i / Arena.W, Color(1, 0, 0) if ar.mire[i] == Arena.MUD else Color(0, 1, 0) if ar.mire[i] == Arena.WATER else Color.BLACK)
	_mire = _quad(ImageTexture.create_from_image(im), "mire", -9)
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
		_boat = _pic("boat", 3, ar.gen_at, Vector2(0, -2))
		_boat.z_index = -3
	for at in ar.nests:
		_nests.append(_pic("nest", 3, at + Vector2(0, 8), Vector2(0, -20)))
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

func _quad(tex: Texture2D, shader: String, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.scale = Vector2(Arena.W * Arena.T, Arena.H * Arena.T) / tex.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shader/%s.gdshader" % shader)
	s.material = m
	s.z_index = z
	add_child(s)
	return s

func _pic(file: String, frames: int, at: Vector2, off: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/img/%s.png" % file)
	s.hframes = frames
	s.offset = off
	s.position = at
	game.world.add_child(s)
	return s

func _prop(id: int, kind: int, at: Vector2) -> void:
	if props.has(id):
		return
	var s := _pic("oil" if kind == Hazard.BARREL else "pod", 1 if kind == Hazard.BARREL else 2, at + Vector2(0, 6), Vector2(0, -11))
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
		ar.flood = play and a[0] & 16 != 0
		if play:
			var dock := a[0] & 15
			for k in 3:
				ar.hatch(k, k > dock - 1 or k == dock - 1 and a[0] & 32 == 0)
		_boat.position = ar.gen_at + Vector2(0, 2.0 + sin(_t * 2.0) * 1.2 * _level)
		_boat.frame = 2 if game.phase == Sim.LOST else 1 if game.gen.frac < 0.45 else 0
	elif game.round_no == 6 and game.phase != Sim.REST:
		var here := (a[0] >> 4) - 1
		for k in 3:
			ar.hatch(k, play and k == here and events[k] == Marsh.SHUT and a[7] > 0)
	_level = move_toward(_level, 1.0 if ar.flood else 0.0, dt / 2.2)
	for k in _gates.size():
		_gates[k].goal = 1.0 if ar.hatches[k][1] else 0.0
	for k in _nests.size():
		_nests[k].frame = 2 if a[k] == 255 and play or game.phase != Sim.PLAY else 1 if a[3] & (1 << k) else 0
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
		if o[0] == Hazard.POD:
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
			c.append(Vector4(at.x, at.y, Tuning.BURST_RADIUS, 1.0))
	if ar.murk:
		_fog = move_toward(_fog, 1.0 if play and game.aux[4] & 15 < Tuning.PYLONS else 0.0, get_process_delta_time() * 0.5)
		var e := ar.entry.get_center()
		c.append(Vector4(e.x, e.y, 90.0, 1.0))
		var see := game.pos if game.mine().state != Sim.OUT else game.cam.position
		c.append(Vector4(see.x, see.y, Tuning.FOG_SEE, 0.42))
		var r: float = Tuning.LAMP_RADIUS[clampi(game.online() - 1, 0, 3)]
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
		_fog = 0.0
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
				game.hud.banner("CỔNG ĐÃ MỞ", "Nước sắp lên. Về thuyền hoặc đứng lên bệ đá")
			elif e[2]:
				game.hud.feed("Cửa sập xuống!", UI.RED)
			else:
				game.hud.feed("Cửa đã mở", UI.GREEN)
		"case":
			var solo := game.online() == 1
			game.hud.banner(EVENTS[e[2]], [["Đứng trong vòng sạch cạnh tủ cho tới khi hút hết khí", "Giữ vòng khí sạch cạnh tủ, bắn những con chui ra từ khói"],
				["Cầm cự, cửa sẽ tự nhả", "Người ở ngoài quay tay cầm để mở cửa"], ["Mang bình về máy lọc. Độc lên cao thì đặt xuống", "Ai cầm bình cũng ngấm độc. Ném qua lại cho nhau"],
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
			game.hud.banner("BÌNH LỌC %d BỊ TẮC" % (e[1] + 1), "Máy đứng yên cho tới khi có người gỡ ra")
			Sfx.play("alarm")
		"tide":
			if e[1]:
				Sfx.play("wave", Vector2.INF, 2.0)
				game.hud.feed("Nước đang lên!" if e[3] > 1 else "Thuyền đang rời bến", Color("6fb7e8"))
			else:
				game.hud.banner("NƯỚC CẠN", "Quay %s để mở cổng, đừng để thuyền bị phá" % ("CẢ HAI bánh xe cùng lúc" if game.online() >= Tuning.WHEEL_BOTH else "một bánh xe"))
				Sfx.play("round")
		"tidewarn":
			game.hud.banner("NƯỚC SẮP LÊN", "Đứng lên thuyền, bệ đá hoặc bờ")
			Sfx.play("siren", Vector2.INF, -4.0)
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
			if k >= 0 and not a[0] & 16 and not a[0] & 32 and k / 2 == (a[0] & 15) - 1:
				return "wheel"
			if not a[0] & 16 and game.gen.frac < 0.99 and ar.gen_dist(game.pos) < 1.9:
				return "patch"
	return ""

func pylon() -> int:
	var i := game.near_spot(Arena.PYLON)
	return live.find(i) if i >= 0 else -1

## [chữ, tiến độ, màu] hiện ở giữa dưới màn hình.
func prompt(what: String) -> Array:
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
			return ["%s và đứng yên để quay cửa lên" % use, maxf(0.01, a[1] / 255.0), UI.HOT]
		"unclog":
			return ["%s và đứng yên để gỡ bình tắc" % use, maxf(0.01, a[5] / 255.0), UI.HOT]
		"wheel":
			var k := game.near_spot(Arena.WHEEL) % 2
			var alone: bool = game.online() >= Tuning.WHEEL_BOTH and not a[0] & (128 if k == 0 else 64)
			return ["%s và đứng yên để quay bánh xe%s" % [use, ". Phải có người quay bánh bên kia cùng lúc" if alone else ""], maxf(0.01, a[4 + k] / 255.0), UI.HOT]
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
			return "Rễ quấn kín tủ. Còn %d túi bào tử" % _pods()
		7:
			var frac := game.gen.frac
			h._pointer(ar.gen_at, s, UI.RED if frac < 0.35 else Color("6ff2d0"), "Thuyền")
			h._bar(Rect2(s.x * 0.5 - 150, 78, 300, 12), frac, UI.RED if frac < 0.35 else Color("6ff2d0"))
			var dock := a[0] & 15
			if a[0] & 16:
				var stay := dock < 4 and absf(ar.docks[dock] - ar.gen_at.x) < 2.0
				return "Nước lên, còn %d giây. Đứng trên thuyền, bệ đá hoặc bờ" % a[1] if stay or dock > 1 else "Thuyền đang tới bến đầu tiên. Nước cạn sau %d giây" % a[1]
			if a[0] & 32:
				return "Cổng %d đã mở! Nước lên sau %d giây" % [dock, a[1]]
			var both := game.online() >= Tuning.WHEEL_BOTH
			for k in 2:
				h._pointer(ar.spots_of(Arena.WHEEL)[(dock - 1) * 2 + k], s, Color("ffcf5a"), "Bánh xe")
				h._bar(Rect2(s.x * 0.5 - 150 + k * 154, 96, 146, 7), a[4 + k] / 255.0, Color("ffcf5a"))
			return "Cổng %d/%d: quay %s. Nước lên sau %d giây" % [dock, Tuning.GATES, "cả hai bánh xe cùng lúc" if both else "một bánh xe", a[1]]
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
				return "Đốt ba ổ sinh sản (%d/%d). Đạn thường không ăn thua" % [n, Tuning.NESTS]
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
		match g.round_no:
			6:
				var here := (a[0] >> 4) - 1
				if here >= 0 and sw.events[here] == Marsh.BURST and not a[2] & 8:
					_ring(ar.spots_of(Arena.LOCKER)[here], Tuning.BURST_RADIUS, a[1] / 255.0, CLEAN)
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
		for f: Array in sw.fires:
			var k: float = clampf(f[2], 0.0, 1.0) * clampf(f[3] * 5.0, 0.0, 1.0)
			var n := int(f[1] * 0.75)
			for i in n:
				var a := i * 2.4
				var p: Vector2 = f[0] + Vector2(cos(a), sin(a) * 0.72) * f[1] * 0.92 * sqrt((i + 0.5) / n)
				var u := fmod(t * (1.5 + (i % 5) * 0.16) + i * 0.37, 1.0)
				var q := p - Vector2(sin(t * 6.0 + i) * 2.0, u * 17.0)
				var z := 5.2 * (1.0 - u) * k
				draw_rect(Rect2(q - Vector2(z, z) * 0.5, Vector2(z, z)), Color(1.0, 0.92 - u * 0.75, 0.42 - u * 0.36, 0.9 * k))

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
		draw_rect(_r, Color(0.08, 0.1, 0.08, 0.55))
		if _r.size.y > _r.size.x:  # cổng đập: các thanh thép dựng đứng
			for i in int(_r.size.y / 8.0):
				var y := _r.position.y + 4.0 + i * 8.0
				var h := tall * shut
				draw_rect(Rect2(3, y - h, _r.size.x - 6, h + 4), Color("4a5a52"))
				draw_rect(Rect2(3, y - h, _r.size.x - 6, 2), Color("8aa094"))
				draw_rect(Rect2(3, y - h + 5, 3, maxf(0.0, h - 5)), Color("2f3a34"))
			return
		var h := (tall + 4.0) * shut
		draw_rect(Rect2(0, -h, _r.size.x, h), Color("4c5a54"))
		for i in 5:
			if i * 6.0 < h:
				draw_rect(Rect2(0, -h + i * 6.0, _r.size.x, 1.5), Color("2b352f"))
		if h > 6.0:
			for i in int(_r.size.x / 8.0):
				draw_rect(Rect2(i * 8.0, -5, 8, 4), Color("c29a35") if i % 2 else Color("2f2d31"))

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
		draw_rect(Rect2(o - Vector2(6, 6), Vector2(w * 2 + 12, h + 8)), Color("15131c"))
		draw_rect(Rect2(o - Vector2(4, 4), Vector2(w * 2 + 8, h + 5)), Color("5a665e"))
		draw_rect(Rect2(o - Vector2(4, 4), Vector2(w * 2 + 8, 2)), Color("93a398"))
		draw_rect(Rect2(o, Vector2(w * 2, h)), Color("070a08"))
		if k > 0.0:  # ánh sáng từ phòng bên kia
			draw_rect(Rect2(o + Vector2(w * (1.0 - k), 0), Vector2(w * 2 * k, h)), Color(0.55, 0.85, 0.65, 0.16))
			draw_rect(Rect2(o + Vector2(w * (1.0 - k), h - 6), Vector2(w * 2 * k, 6)), Color(0.55, 0.95, 0.7, 0.3))
		for side in 2:
			var x := o.x - w * 0.86 * k if side == 0 else o.x + w + w * 0.86 * k
			var l := maxf(x, o.x)
			var r := minf(x + w, o.x + w * 2)
			if r <= l:
				continue
			draw_rect(Rect2(l, o.y, r - l, h), Color("44504a"))
			draw_rect(Rect2(l, o.y, r - l, 2), Color("76867d"))
			for y: float in [8.0, 20.0, 31.0]:
				draw_rect(Rect2(l, o.y + y, r - l, 2), Color("2c3630"))
			var edge := r - 3 if side == 0 else l
			draw_rect(Rect2(edge, o.y, 3, h), Color("c29a35"))
		var c := Color("7bffb8") if exit and k > 0.0 else Color("ff5a4a")
		draw_circle(Vector2(0, o.y - 9), 4.0, Color("15131c"))
		draw_circle(Vector2(0, o.y - 9), 3.0, c)
		for i in 3:
			draw_line(Vector2(-w + 9 + i * 26, o.y + h), Vector2(-w + 9 + i * 26, o.y + h - 7 - i * 3), Color("4f6f3a"), 2.0)
