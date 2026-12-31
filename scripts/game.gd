class_name Game
extends Node2D
## Trận đấu trên từng máy: điều khiển nhân vật của mình, vẽ những gì host báo về.
const DELAY := 110.0  # ms: vẽ trễ một chút để chuyển động mượt khi mạng chập chờn

const STRIDE := [25.0, 38.0, 18.0, 23.0, 36.0, 32.0, 30.0, 24.0, 28.0, 24.0, 20.0]   # một vòng bước của từng loại đi được bao xa

class ZV:
	var node: Sprite2D
	var last := Vector2.ZERO
	var trail: Array = []
	var seen := 0.0
	var state := 0
	var kind := 0
	var look := 0            # hàng trong zombies.png
	var stun := false
	var slow := false
	var flash := 0.0
	var phase := 0.0
	var haste := 0.0         # đang được Kẻ Bọc Giáp thúc
	var mad := false         # vừa nghe Kẻ Tru
	var burn := false

var boot: Dictionary
var v3: View3              # phần nhìn 3D, không có khi chạy không màn hình
var arena: Arena
var world := Node2D.new()
var decals := Fx.Decals.new()
var fx := Fx.new()
var gore := Gore.new()
var cam := Camera2D.new()
var hud := Hud.new()
var gen := GeneratorView.new()
var boss: BruteView
var elites := {}           # id: EliteView
var pools: Array = []      # vũng axit để vẽ: [vị trí, thời gian còn lại]
var code := 0              # tầng hầm: mã hiện ở màn hình
var diff := 0
var warns := BruteView.Warns.new()
var nags: Array = []       # chỗ zombie quấy nhiễu sắp chui lên: [vị trí, thời gian còn lại]
var hype := 0              # khán giả đã đòi thêm quái mấy lần
var pride := 0             # thanh Tự tin của đội
var on_show := false       # màn khán giả đòi đang diễn ra
var told := {}             # câu nào đã được nói ở tầng này: dòng mục tiêu chỉ hiện cách làm sau khi Kenza nói
var story: StoryView       # cảnh truyện đang chiếu
var intro: Node2D          # BossIntro hoặc MireIntro, Boss đang xuất hiện
var furnace: Fixture.Furnace   # tầng 5: cửa lò và cửa thang máy
var lights: Array = []     # đèn của tầng: [đèn, độ sáng gốc]
var _story_t := 0.0        # câu này còn bao lâu thì tự chuyển
var _rolled := 9.0         # lăn xong được bao lâu
var crane := Fixture.Crane.new()
var stamps: Fixture.Stamps
var bank := {"tf": 0, "upg": [0, 0, 0, 0], "votes": [[], [], [], []], "ps": {}, "need": 1, "store": Items.empty()}
var bags := {}             # slot: Gear.describe()
var actors := {}           # slot: Actor
var zv := {}               # id: ZV
var dead := {}             # id zombie vừa chết: bỏ qua gói tin đến muộn
var drops := {}
var gadgets := {}          # id: Gadget
var aux := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])  # xem Sim.aux()
var puzzle: Mini              # mini game đang chơi
var ride := -1.0            # thang máy sắp chạy: còn bao nhiêu giây
var eyes := Eyes.new()
var phase := 0
var round_no := 1
var swamp: Swamp           # chỉ có ở khu vực 2
var mire: MireView         # chỉ có ở trận The Mireborn
var left_n := 0
var rest := 0
var stats: Array = []
var session := 0

# Nhân vật của mình
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var aim := 0.0
var stamina := 100.0
var guns := [Items.RIFLE, -1]
var mags := [0, 0]
var gi := 0                # đang cầm khẩu nào
var gv := 0
var loads := 0             # đã báo bao nhiêu lần nạp đạn
var pend: Array = []       # lần nạp host chưa tính: [số thứ tự, loại súng, số viên]
var swap_t := 0.0
var mag: int:
	get: return mags[gi]
	set(v): mags[gi] = v
var reserve: int:
	get: return spare(guns[gi])
var epoch := 0
var roll_t := 0.0
var air := 0.0             # chân cách đất bao nhiêu mét
var air_v := 0.0
var jumping := false
var land_t := 0.0          # vừa chạm đất, để máy quay nhún
var sit_k := 0.0           # 0 đứng, 1 ngồi
var _sit_on := false
var roll_dir := Vector2.ZERO
var reload_t := 0.0
var _loading := false      # đang nghe tiếng thay băng đạn
var cool := 0.0
var kick := 0.0
var using := false
var healing := false       # đang tự dùng Medkit
var _healed_t := 0.0
var cast_t := 0.0          # đang đặt thiết bị
var skill_lock := 0.0
var shake := 0.0
var bot: Bot
var watch := 0

var _clock := -INF         # chênh lệch đồng hồ với host
var _send_t := 0.0
var _groan := 2.0
var _empty_t := 0.0
var _use_on := false
var _mist := Mist.new()
var _fix_t := 0.0
var _dark := CanvasModulate.new()
var _day := Color.WHITE      # độ sáng thường của tầng này
var web_t := 0.0             # dính tơ: đi chậm, không lăn được
var gear := Sprite2D.new()   # tầng 2: bánh răng trôi trên băng chuyền
var gone_elites := {}
var hooked := -1            # id Kẻ Bọc Giáp đang móc mình
var known := 0               # tầng hầm: mình đã đọc những mảnh giấy nào (bit)
var grates := {}             # tầng 2: miệng ống đang nháy đèn, còn bao nhiêu giây
var _was_ready := true
var _tap_lock := 0.0
var safe_k := 0.0            # két đã mở tới đâu

## Hình vật phẩm: ở khu vực 2 mỗi phòng có một món phải mang riêng.
static func items_file(n: int) -> String:
	return "items%s" % ("" if Items.reg == 0 else {8: "7", 9: "8", 10: "9"}.get(n, "6"))

## Tên món đang phải mang ở tầng này.
func load_name() -> String:
	return Swamp.LOADS.get(round_no, "linh kiện")

## Đèn lọc khí khi chơi một mình: đeo bên hông nên vẫn bắn được.
func free_hands() -> bool:
	return round_no == 9 and online() == 1

func _ready() -> void:
	Items.reg = boot.reg
	if not Net.is_host():
		Net.legacy.mirror(boot.legacy)
	safe_k = boot.safe
	arena = Arena.new(boot.floor)
	arena.belt_dir = boot.belt
	if boot.open:
		arena.open_bars()
	code = boot.code
	diff = boot.diff
	session = boot.session
	phase = boot.phase
	round_no = boot.round
	stats = boot.stats
	pos = boot.pos
	bags = boot.bags
	var own: Dictionary = bags[Net.my_slot]
	guns = own.guns.duplicate()
	mags = own.mags.duplicate()
	gv = own.gv
	loads = own.loads
	gi = boot.gi
	epoch = boot.epoch
	add_child(arena)
	if DisplayServer.get_name() != "headless" and not Dev.has("lean") and not Dev.has("flat") or Dev.has("v3"):
		visible = false      # sân 2D vẫn chạy ngầm để giữ trạng thái, nhưng không vẽ
		v3 = View3.new()
		v3.game = self
		add_child(v3)
		fx = v3.fx3
		decals = Decals3.new()
		(decals as Decals3).v3 = v3
		gore = Gore3.new()
		(gore as Gore3).v3 = v3
		Sfx.hall(arena.floor_no)
	decals.z_index = -5
	add_child(decals)
	gore.game = self
	gore.arena = arena
	gore.z_index = -4
	add_child(gore)
	warns.z_index = -4
	var glow := CanvasItemMaterial.new()  # vệt báo phải thấy rõ cả ở tầng hầm tối
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	warns.material = glow
	add_child(warns)
	for k: String in boot.told:
		told[k] = true
	bank = boot.bank
	world.y_sort_enabled = true
	add_child(world)
	arena.draw_into(world)
	world.add_child(gen)
	gen.visible = arena.has_gen and arena.docks.is_empty()
	var pads := Fixture.Pads.new()
	pads.game = self
	pads.z_index = -6
	add_child(pads)
	if arena.floor_no >= 6:
		swamp = Swamp.new()
		swamp.game = self
		add_child(swamp)
	if arena.floor_no == 10:
		mire = MireView.new()
		mire.game = self
		add_child(mire)
	for i in arena.spots.size() if mire == null else 0:
		var f := Fixture.new()
		f.game = self
		f.setup(i)
		world.add_child(f)
	if arena.zone != Vector2.ZERO:
		crane.game = self
		crane.z_index = 6
		add_child(crane)
	if arena.press != Vector2.ZERO:
		var st := Fixture.Stamps.new()
		st.game = self
		st.z_index = 6
		add_child(st)
		stamps = st
	if arena.zone != Vector2.ZERO:
		furnace = Fixture.Furnace.new()
		furnace.game = self
		furnace.position.y = 85
		world.add_child(furnace)
		var sh := Fixture.Shutter.new()
		sh.game = self
		sh.z_index = -5
		add_child(sh)
	Art.put(gear, items_file(round_no), Sim.D_KINDS)
	gear.frame = 5
	gear.scale = Vector2(1.35, 1.35)
	gear.visible = false
	gear.z_index = -4
	add_child(gear)
	if arena.notes.size() > 0:
		var no := Fixture.Notes.new()
		no.game = self
		no.z_index = -3
		add_child(no)
	if arena.bars.size() > 0:
		var ba := Fixture.Bars.new()
		ba.game = self
		add_child(ba)
	eyes.game = self
	eyes.z_index = 4
	add_child(eyes)
	fx.arena = arena
	fx.game = self
	fx.z_index = 5
	add_child(fx)
	add_child(_dark)
	for l: Array in arena.lamps:
		var p := PointLight2D.new()
		p.texture = load("res://assets/img/light.png")
		p.position = l[0]
		p.energy = l[1] * 1.35
		p.shadow_enabled = Settings.v.shadow
		p.shadow_color = Color(0, 0, 0, 0.6)
		p.color = l[2]
		p.texture_scale = l[3]
		add_child(p)
		lights.append([p, l[1] * 1.35])
	cam.zoom = Vector2(2, 2)
	cam.position = pos
	cam.limit_left = 0
	cam.limit_top = -12
	cam.limit_right = arena.span * Arena.T
	cam.limit_bottom = Arena.H * Arena.T
	add_child(cam)
	cam.make_current()
	_mist.z_index = 4
	_mist.warm = arena.floor_no in [2, 3, 5]
	_mist.green = arena.floor_no >= 6
	add_child(_mist)
	hud.game = self
	add_child(hud)
	Sfx.place(round_no if phase != Sim.REST else 0 if Items.reg == 0 else 11)
	for d: Array in boot.drops:
		_add_drop(d[0], d[1], d[2])
	for d: Array in boot.gadgets:
		_add_gadget(d)
	Net.event.connect(_on_event)
	Net.snapshot.connect(_on_snapshot)
	Net.roster_changed.connect(_sync_actors)
	_sync_actors()
	stamina = max_stamina()
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	if boot.tale.is_empty():
		Sfx.mood("battle" if phase == Sim.PLAY else "calm")
	if Dev.has("bot"):
		bot = Bot.new()
		bot.g = self
	if phase == Sim.PLAY:
		if boot.tale.is_empty():  # đang chiếu cảnh mở tầng thì đợi xong mới hiện tên tầng
			_announce()
	elif phase == Sim.CLEAR:
		hud.banner("%s ĐÃ XONG" % Tuning.spot(round_no).to_upper(), "Mọi người cùng tới cửa lớn" if swamp else "Mọi người cùng lên thang máy")
	elif phase == Sim.REST:
		hud.banner("PHÒNG NGHỈ", "Không tính giờ. Chuẩn bị cho %s: %s" % [Tuning.spot(round_no + 1).to_lower(), Tuning.FLOORS[round_no + 1]])
		if drops.values().any(func(s: Sprite2D) -> bool: return s.frame == 2):
			hud.feed("Có Phoenix Core trong phòng", UI.HOT)
		if Net.is_host() and round_no > 0 and round_no != Tuning.ROUNDS:
			hud.feed("Đã lưu tiến trình", UI.DIM)
	_tale(boot.tale)

func _exit_tree() -> void:
	if crane.get_parent() == null:
		crane.free()

func _announce() -> void:
	if mire:
		return mire.announce()
	if round_no == Tuning.ROUNDS:
		hud.banner("THE FURNACE WARDEN", "Kẻ Cai Quản Lò Nung")
		Sfx.play("roar")
		return
	hud.banner("%s: %s" % [Tuning.spot(round_no).to_upper(), Tuning.FLOORS[round_no].to_upper()], ["", "Bật 3 cầu dao, rồi cầm cự chờ thang máy", "Mang 3 linh kiện về bàn máy", "Bảo vệ máy phát điện cho tới khi nạp đủ điện", "Tìm mã, mở cổng, nối dây 2 trạm điện", "",
		"Lấy 3 bình lọc trong ba nhà kho, rồi giữ máy lọc khí", "Mở 3 cổng đập, đưa thuyền qua hồ", "Đốt 3 ổ sinh sản bằng lửa", "Mang đèn lọc khí đi tìm 3 trụ điện", ""][round_no])
	Sfx.play("round")

var _story := {}           # trạng thái cảnh truyện host báo về
## Host báo cảnh truyện đang ở câu nào. Rỗng là đã xong.
func _tale(v: Dictionary) -> void:
	var was := "%s%d" % [_story.get("scene", ""), _story.get("i", -1)]
	_story = v
	if v.is_empty():
		if story:
			Dev.say("tale end")
			story.queue_free()
			story = null
			Sfx.mood("battle" if phase == Sim.PLAY else "calm")
			if is_instance_valid(intro):
				intro.finish()
				if mire and phase == Sim.PLAY:
					mire.announce()
			elif phase == Sim.PLAY and round_no % Tuning.ROUNDS != 0:
				_announce()
		return
	var l := Tale.lines(v.scene, v.flags)
	if v.i >= l.size():
		return
	if story == null:
		hud.close_shop()
		hud.talk.clear()
		puzzle = null
		story = StoryView.new()
		story.next.connect(func(i: int) -> void: Net.act(["next", i]))
		story.skip.connect(func(i: int) -> void: Net.act(["skip", i]))
		add_child(story)
		Sfx.mood("calm")
	if v.i == 0 or not v.scene in Net.watched:
		var list := [v.scene]
		if Tale.core(v.scene).begins_with("P") and Tale.core(v.scene) != "P0" and v.flags & 1 << int(v.scene.right(1)) - 1:
			list.append(v.scene.replace("P", "D"))
		Net.watch(list)
	if was != "%s%d" % [v.scene, v.i]:
		_story_t = Tale.seconds(l[v.i]) - v.t
		Dev.say("tale %s" % l[v.i][0])
	story.show_line(l, v.i)
	if v.scene in Tale.AUTO and was != "%s%d" % [v.scene, v.i]:
		if not is_instance_valid(intro):
			intro = MireIntro.new() if v.scene.begins_with("2") else BossIntro.new()
			intro.game = self
			add_child(intro)
		intro.go(l[v.i][0], Tale.seconds(l[v.i]), v.t)

func _story_info() -> String:
	var all := online()
	if all < 2:
		return ""
	var t := "Đã đọc %d/%d, tự chuyển sau %d giây      " % [_story.next.size(), all, ceili(_story_t)]
	return t + ("Muốn bỏ qua %d/%d      " % [_story.skip.size(), all / 2 + 1] if _story.skip.size() > 0 else "")

func defending() -> bool:
	return phase == Sim.PLAY and Tuning.DEFEND[round_no - 1]

func _apply_settings() -> void:
	var b: float = Settings.v.bright / 100.0
	_day = Color(0.12 * b, 0.13 * b, 0.19 * b) if arena.dark else Color(0.33 * b, 0.36 * b, 0.48 * b) if Items.reg == 0 else Color(0.33 * b, 0.43 * b, 0.4 * b)
	texture_filter = Art.filter(get_viewport()) as CanvasItem.TextureFilter
	_dark.color = _day
	if DisplayServer.get_name() != "headless":
		var c := Settings.cursor()
		DisplayServer.cursor_set_custom_image(c, DisplayServer.CURSOR_ARROW, c.get_size() * 0.5)

## Cảnh cắt chỉnh độ sáng của sân: k = 1 là sáng như thường.
func dim(k: float, night := Color.BLACK) -> void:
	if v3:
		v3.dim(k)
	_dark.color = (night * (Settings.v.bright / 100.0)).lerp(_day, k)

func max_stamina() -> float:
	return Net.legacy.stamina(Net.my_slot, mine().chr)

func mine() -> Actor:
	return actors.get(Net.my_slot)

func _sync_actors() -> void:
	for i in 4:
		var r: Dictionary = Net.roster[i]
		if r.is_empty():
			if actors.has(i):
				actors[i].queue_free()
				actors.erase(i)
			continue
		if not actors.has(i):
			var a := Actor.new()
			a.slot = i
			a.who = r.name
			a.chr = r.char
			a.me = i == Net.my_slot
			a.torch = arena.dark
			a.load_round = round_no
			a.position = pos if a.me else arena.starts[i]
			actors[i] = a
			world.add_child(a)
		actors[i].on = r.peer != 0

# ---------- Vòng lặp ----------
func _physics_process(dt: float) -> void:
	if Net.is_host() and Net.sim:
		Net.sim.step(dt)

func _process(dt: float) -> void:
	if Dev.has("lean"):  # đo độ khó hàng loạt: không vẽ gì để đỡ tốn máy
		visible = false
		hud.visible = false
	dt = minf(dt, 0.05)
	if mine() == null:
		return
	if Net.is_host() and Net.sim:
		_read_sim()
	else:
		_interpolate(dt)
	for a: Actor in actors.values():
		a.fit = bags[a.slot].fit[a.gun] if bags.has(a.slot) and a.gun >= 0 else 0
		a.drip -= dt
		if a.gash and a.state == Sim.NORMAL and a.drip <= 0.0:   # máu nhỏ giọt theo đường chạy
			a.drip = randf_range(0.12, 0.3)
			decals.add(a.position + Vector2(randf_range(-3, 3), randf_range(-2, 2)), true)
		a.crowd = 0
		for b: Actor in actors.values():
			if a != b and b.visible and a.position.distance_to(b.position) < 120.0:
				a.crowd += 1
	warns.follow(elites, boss)
	for w: Array in warns.list:   # vùng đỏ bám dưới chân cho tới lúc khóa
		if w[0] == 10 and actors.has(int(w[2].y)):
			w[6] = w[3] - w[4] <= Tuning.RAIN_LOCK
			if not w[6]:
				w[1] = actors[int(w[2].y)].position
	for x: Array in nags:
		x[1] -= dt
	nags = nags.filter(func(x: Array) -> bool: return x[1] > 0.0)
	gen.on = defending()
	gen.broken = phase == Sim.LOST
	_control(dt)
	_draw_zombies(dt)
	_camera(dt)
	_show_gear(dt)
	for x: Array in pools:
		x[1] -= dt
	for v: Vector2 in grates.keys():
		grates[v] -= dt
		if grates[v] <= 0.0:
			grates.erase(v)
	_read_notes()
	pools = pools.filter(func(x: Array) -> bool: return x[1] > 0.0)
	if ride >= 0.0:
		ride = maxf(0.0, ride - dt) if missing().is_empty() else -1.0
	_send_t += dt
	if _send_t >= 1.0 / 30.0:
		_send_t = 0.0
		var f := 0
		if roll_t > Tuning.DODGE_TIME * (1.0 - Tuning.DODGE_SAFE):  # chỉ phần đầu cú lăn là không trúng đòn
			f |= Sim.F_ROLL
		if using:
			f |= Sim.F_USE
		if healing:
			f |= Sim.F_HEAL
		if vel.length() > 5.0:
			f |= Sim.F_MOVE
		if cool > 0.0:
			f |= Sim.F_SHOOT
		if reload_t > 0.0:
			f |= Sim.F_RELOAD
		if sit_k > 0.5:
			f |= Sim.F_SIT
		if air > Tuning.JUMP_SAFE:
			f |= Sim.F_AIR
		mine().flags = f | (Sim.F_DUTY if _on_duty() else 0) | (Sim.F_ROLL if roll_t > 0.0 else 0)
		Net.send_state(Sim.pack_state(pos, aim, f, epoch, mags, gi, gv))
	_story_t = maxf(0.0, _story_t - dt)
	if story:
		story.visible = not hud.menu_open
		story.info = _story_info()
		if bot and not (Dev.has("sit") and _story.get("scene", "") in Tale.AUTO) and Engine.get_process_frames() % 20 == 0:
			Net.act(["next" if Dev.has("read") else "skip", _story.get("i", 0)])
	if phase == Sim.PLAY and not told.has("CG-14") and mine().state == Sim.NORMAL and low_ammo():
		told["CG-14"] = true
		hud.talk.push("CG-14")
	_perf(dt)
	_groan -= dt
	if _groan <= 0.0 and zv.size() > 0:
		_groan = randf_range(0.7, 2.6)
		var z: ZV = zv[zv.keys().pick_random()]
		var own: String = (["", "screech", "slime", "gurgle", "slime", "", "", "slime", "", "", "gurgle"] if swamp else ["", "screech", "gurgle", "gurgle", "snarl", "", "chitter", "clang", "snarl", "", ""])[z.kind]
		Sfx.play(own if own != "" and randf() < 0.6 else "groan%d" % (randi() % 6), z.node.position, -5.0 if own != "clang" else -14.0, 0.2)
	var near := 0.0            # đàn càng đông và càng gần thì nhạc càng dồn
	for v: ZV in zv.values():
		var d := v.node.position.distance_to(pos)
		near += 1.0 if d < 150.0 else 0.45 if d < 300.0 else 0.12
	Sfx.heat = clampf(near / 13.0 + elites.size() * 0.45, 0.0, 1.0) if phase == Sim.PLAY else 0.0
	_mist.pos = cam.position

func read_input() -> Dictionary:
	if bot:
		var o := bot.think()
		o.heal = bot.wants_heal(o)
		o.sit = Dev.has("ngoi")          # để chụp hình lúc thử nghiệm
		o.jump = Dev.has("nhay") and Engine.get_process_frames() % 40 == 0
		return o
	var gun := Mire.PIVOT if mire and mire.mounted() else pos + Fx.UP
	var go := Input.get_vector("left", "right", "up", "down")
	return {"move": v3.move(go) if v3 else go, "aim": v3.aim() if v3 else (get_global_mouse_position() - gun).angle(),
		"shoot": Input.is_action_pressed("shoot"), "dodge": Input.is_action_just_pressed("dodge"), "jump": Input.is_action_just_pressed("jump"), "sit": _sit_key(),
		"reload": Input.is_action_just_pressed("reload"), "use": _use_key(), "heal": _heal_key(), "tap": Input.is_action_just_pressed("use"), "skill": Input.is_action_just_pressed("skill"), "nade": Input.is_action_just_pressed("nade"), "gun": _gun_key(), "trap": _trap_key()}

## Muốn cầm khẩu nào: 0, 1, hoặc -1 là không đổi. Đang chơi mini game thì phím số dành cho nó.
var _wheel := false
func _gun_key() -> int:
	var w := _wheel
	_wheel = false
	if puzzle:
		return -1
	return 0 if Input.is_action_just_pressed("gun1") else 1 if Input.is_action_just_pressed("gun2") else 1 - gi if w else -1

func _trap_key() -> int:
	if puzzle:
		return -1
	return Items.SPIKE if Input.is_action_just_pressed("spike") else Items.MINE if Input.is_action_just_pressed("mine") else -1

## Giữ phím, hoặc bấm một lần nếu người chơi bật trong cài đặt.
func _use_key() -> bool:
	if not Settings.v.use_toggle:
		return Input.is_action_pressed("use")
	if Input.is_action_just_pressed("use"):
		_use_on = not _use_on
	var self_heal := mine().state == Sim.DOWNED
	if not self_heal and (use_target() in ["", "shop", "crane", "wait", "part", "putdown", "button", "pressing", "read", "crate", "locker", "stand", "ride", "riding", "shaft", "putshaft", "relic", "mountpipe", "gauge", "gunfix", "wind", "locked"] or use_target() != "catch" and Input.get_vector("left", "right", "up", "down") != Vector2.ZERO):
		_use_on = false
	return _use_on

## Ngồi: giữ phím, hoặc bấm một lần nếu người chơi chọn vậy.
func _sit_key() -> bool:
	if not Settings.v.sit_toggle:
		return Input.is_action_pressed("sit")
	if Input.is_action_just_pressed("sit"):
		_sit_on = not _sit_on
	elif Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("dodge"):
		_sit_on = false
	return _sit_on

## Mắt đang cao bao nhiêu mét so với mặt đất dưới chân.
func high() -> float:
	return Tuning.EYE - Tuning.SIT_DROP * smoothstep(0.0, 1.0, sit_k) + air

## Bay và rơi. Luật va chạm vẫn là mặt phẳng, nên nhảy chỉ để tránh đòn sát đất chứ không leo được.
func _hop(i: Dictionary, dt: float) -> void:
	var ok_: bool = mine().state == Sim.NORMAL and not mine().marks & Skills.M_PIN and hooked < 0 and not (mire and mire.mounted())
	land_t = maxf(0.0, land_t - dt)
	sit_k = move_toward(sit_k, 1.0 if ok_ and i.get("sit", false) and roll_t <= 0.0 and not jumping else 0.0, dt * 6.5)
	if jumping:
		air_v -= Tuning.JUMP_G * dt
		air += air_v * dt
		if air <= 0.0:
			air = 0.0
			jumping = false
			land_t = 0.22
			if v3:
				v3.landed()
	elif i.get("jump", false) and ok_ and not i.use and roll_t <= 0.0 and phase <= Sim.REST:
		if web_t > 0.0 or burden() == 3 or stamina < Tuning.JUMP_COST or mine().marks & Skills.M_CARRY and online() > 1:
			if _empty_t <= 0.0:
				_empty_t = 1.2
				hud.toast("Dính tơ, không nhảy được" if web_t > 0.0 else "Quá tải, không nhảy được. Mở túi (%s) để vứt bớt" % Settings.key_name("bag") if burden() == 3 else "Hết thể lực" if stamina < Tuning.JUMP_COST else "Ôm đồ nặng không nhảy được")
				Sfx.play("empty")
			return
		stamina -= Tuning.JUMP_COST
		jumping = true
		air_v = Tuning.JUMP_V * (0.8 if swamp and arena.ground(pos) != Arena.DRY else 1.0)
		if v3:
			v3.hopped()

## Dùng Medkit cho mình. Theo cùng cài đặt giữ phím hay bấm một lần với phím cứu.
var _heal_on := false
func _heal_key() -> bool:
	if not Settings.v.use_toggle:
		return Input.is_action_pressed("heal")
	if Input.is_action_just_pressed("heal"):
		_heal_on = not _heal_on
	if not can_heal() or Input.is_action_just_pressed("shoot"):
		_heal_on = false
	return _heal_on

func can_heal() -> bool:
	var a := mine()
	return a.state == Sim.NORMAL and a.medkits > 0 and (a.hp < a.max_hp or a.tox >= 0.35 or a.gash)

func _control(dt: float) -> void:
	var a := mine()
	var i := read_input()
	var live := phase <= Sim.REST and not hud.menu_open and hud.shop == null and story == null and not (mire and mire.showing())
	if not live:
		i = {"move": Vector2.ZERO, "aim": aim, "shoot": false, "dodge": false, "reload": false, "use": false, "heal": false, "tap": false, "skill": false, "nade": false, "gun": -1, "trap": -1}
	using = i.use
	if i.heal and not healing and _healed_t <= 0.0 and mine().state == Sim.NORMAL and not can_heal() and _empty_t <= 0.0 and phase <= Sim.REST:
		_empty_t = 1.2
		hud.toast("Hết Medkit" if mine().medkits == 0 else "Máu đang đầy")
	healing = i.heal and can_heal() and hooked < 0 and _healed_t <= 0.0
	_healed_t = maxf(0.0, _healed_t - dt) if i.heal else 0.0
	if healing:  # đang băng bó thì không bắn được
		i.shoot = false
		i.nade = false
		i.skill = false
		i.trap = -1
	_tap_lock -= dt
	_hop({} if puzzle else i, dt)
	_play(i, dt)
	cool -= dt
	web_t = maxf(0.0, web_t - dt)
	_empty_t -= dt
	if _loading and reload_t <= 0.0:   # né, đổi súng hoặc bị đè thì thôi nạp
		_loading = false
		Sfx.load_stop()
	skill_lock -= dt
	_rolled = 0.0 if roll_t > 0.0 else _rolled + dt
	kick = maxf(0.0, kick - dt * 0.35)
	if a.state == Sim.OUT:
		vel = Vector2.ZERO
		return
	if a.marks & Skills.M_PIN:  # bị Kẻ Vồ đè: chỉ còn cách bấm liên tục để thoát
		vel = Vector2.ZERO
		roll_t = 0.0
		reload_t = 0.0
		cast_t = 0.0
		using = false
		if i.tap:
			Net.act(["struggle"])
			shake = maxf(shake, 1.6)
		return
	aim = i.aim
	if mire and mire.mounted() and a.state == Sim.NORMAL:   # đang ngồi trên bệ pháo
		vel = Vector2.ZERO
		roll_t = 0.0
		reload_t = 0.0
		using = false
		pos = Mire.SEAT
		a.position = pos
		a.aim = aim
		if i.shoot and live:
			mire.pull_trigger()
		if i.dodge:
			Net.act(["ride"])
		return
	if hooked >= 0 and i.tap:
		Net.act(["struggle"])
		shake = maxf(shake, 1.6)
	if a.state == Sim.DOWNED:
		roll_t = 0.0
		reload_t = 0.0
		cast_t = 0.0
		vel = i.move * (0.0 if using else Tuning.SPEED_CRAWL)
	elif roll_t > 0.0:
		roll_t -= dt
		vel = roll_dir * Tuning.DODGE_SPEED * (0.45 + 0.55 * clampf(roll_t / Tuning.DODGE_TIME * 1.6, 0, 1))
		if swamp and mire == null and arena.ground(pos) != Arena.DRY:   # qua khoảng nước hẹp ở Hồ Số Năm thì cú lướt là cú nhảy
			vel *= Tuning.MUD_ROLL
	else:
		var tired: bool = a.chr == Skills.BUCKER and a.marks & Skills.M_AFTER
		var rush: bool = a.chr == Skills.RENNA and a.marks & Skills.M_BOOST
		stamina = minf(max_stamina(), stamina + Tuning.STAMINA_REGEN * dt * (Tuning.TIRED_REGEN if tired else 1.0))
		var load := burden()
		var cost: float = Tuning.DODGE_COST * (Tuning.RUSH_DODGE if rush else 1.0) * Tuning.LOAD_DODGE[load] \
				* (Tuning.DODGE_CHAIN_COST if _rolled < Tuning.DODGE_CHAIN and a.chr != Skills.RENNA else 1.0)
		var busy: bool = puzzle != null or using and use_target() in ["help", "bandage", "core", "fix", "switch", "hold", "weld", "valve", "safe", "root", "patch", "turn", "plug", "mountweld", "rewind"]
		_fix_t -= dt
		if using and use_target() in ["hold", "weld", "valve", "safe", "root", "patch", "turn", "plug", "mountweld", "rewind"] and _fix_t <= 0.0:
			_fix_t = 0.26
			Sfx.play("repair", pos)
			if use_target() == "weld":
				fx.burst(arena.spots_of(Arena.BENCH)[0], -PI / 2, 5, Color("9fe8ff"), 90.0)
			elif use_target() == "mountweld":
				fx.burst(arena.spots_of(Arena.MOUNT)[0] - Vector2(0, 14), -PI / 2, 7, Color("9fe8ff"), 110.0)
		if using and use_target() == "switch" and _fix_t <= 0.0:
			_fix_t = 0.3
			Sfx.play("repair", pos)
		if using and use_target() == "fix" and _fix_t <= 0.0:
			_fix_t = 0.28
			Sfx.play("repair", pos)
			fx.burst(pos.lerp(Arena.GEN, 0.6), -PI / 2, 3, Color("ffd27a"), 60.0)
		var sp: float = Tuning.SPEED * Tuning.CHAR_SPEED[a.chr] * (Tuning.RUSH_SPEED if rush else Tuning.TIRED_SPEED if tired else 1.0)
		var hauling := a.marks & Skills.M_CARRY != 0
		sp *= (mire.haul() if mire and mire.part == Mire.DRY_UP else Tuning.CARRY_SPEED[clampi(online() - 1, 0, 3)]) if hauling else 1.0
		if swamp:
			sp *= arena.drag(pos, a.chr)
		sp *= Tuning.WEB_SLOW if web_t > 0.0 else 1.0
		sp *= 0.3 if cast_t > 0.0 else 1.0
		sp *= Tuning.HEAL_MOVE if healing else 1.0
		sp *= lerpf(1.0, Tuning.SIT_SPEED, sit_k)
		sp *= Tuning.LOAD_SPEED[load]
		sp *= (Tuning.G_MOVE[guns[gi]] if i.shoot and mag > 0 and reload_t <= 0.0 else 1.0)
		vel = vel.lerp(i.move * (0.0 if busy else sp), minf(1.0, dt * 16.0))
		if hooked >= 0:
			i.dodge = false
		if i.dodge and (web_t > 0.0 or hauling and online() > 1 or load == 3):  # dính tơ, hoặc ôm đồ khi có đồng đội
			if _empty_t <= 0.0:
				_empty_t = 1.2
				hud.toast("Dính tơ, không lăn được" if web_t > 0.0 else "Quá tải, không lăn được. Mở túi (%s) để vứt bớt" % Settings.key_name("bag") if load == 3 else "Ôm đồ nặng không lăn được. Nhờ đồng đội bảo vệ, hoặc ném cho họ")
				Sfx.play("empty")
		elif i.dodge and stamina >= cost:
			stamina -= cost
			cast_t = 0.0
			roll_t = Tuning.DODGE_TIME
			roll_dir = i.move.normalized() if i.move.length() > 0.1 else Vector2.from_angle(aim)
			reload_t = 0.0
			Sfx.play("roll", pos)
		elif not busy:
			_skill(i, dt)
			if i.nade and skill_lock <= 0.0:
				_nade()
			if i.trap >= 0 and skill_lock <= 0.0:
				_trap(i.trap)
			swap(i.gun)
			if cast_t <= 0.0:
				_gun(i, dt)
	a.cast = 1.0 - cast_t / _place_time() if cast_t > 0.0 else 0.0
	var ground := arena.push(pos) if roll_t <= 0.0 and air <= 0.05 else Vector2.ZERO
	if hooked >= 0:  # bị xích kéo về phía nó, đi ngược lại chỉ chậm được chút ít
		if elites.has(hooked) and a.state == Sim.NORMAL:
			vel *= 0.35
			ground += (elites[hooked].position - pos).normalized() * Tuning.HOOK_PULL
		else:
			hooked = -1
	if swamp and swamp.sail != 0.0 and arena.gen_dist(pos) < 1.05:  # đứng trên thuyền thì trôi theo
		ground.x += swamp.sail / dt
	pos = arena.slide(pos, (vel + ground) * dt, 5.0)
	a.position = pos
	a.aim = aim

## Tới gần mảnh giấy thì đọc được. Chỉ người đọc mới thấy số, nên phải nói cho nhau nghe.
func _read_notes() -> void:
	if phase != Sim.PLAY or round_no != 4 or mine().state != Sim.NORMAL:
		return
	for k in 2:
		if aux[5 + k] > 0 and arena.notes[aux[5 + k] - 1].distance_to(pos) < Tuning.USE_RANGE:
			known |= 1 << k

## Mã theo những gì mình đã đọc, chỗ chưa biết là dấu hỏi.
func known_code() -> String:
	var all := str(code)
	if aux[6] == 0:
		return all if known & 1 else "????"
	return (all.left(2) if known & 1 else "??") + (all.right(2) if known & 2 else "??")

func my_bank() -> Array:
	return bank.ps.get(Net.my_slot, [0, 0, 0, false])

func my_bag() -> Dictionary:
	return bags[Net.my_slot]

## Đạn dự trữ loại súng g, đã trừ những lần nạp host chưa kịp tính.
func spare(g: int) -> int:
	if g < 0:
		return 0
	var n: int = my_bag().bag[Items.ammo(g)]
	for x: Array in pend:
		if x[1] == g:
			n -= x[2]
	return maxi(0, n)

func load_kg() -> float:
	return Items.weight(my_bag().bag, guns, my_bag().heavy, my_bank()[1], my_bag().get("suit", false))

func burden() -> int:
	return Items.burden(load_kg(), Net.legacy.carry(Net.my_slot, mine().chr))

## Mọi khẩu đang mang đều sắp hết đạn.
func low_ammo() -> bool:
	for k in 2:
		if guns[k] >= 0 and mags[k] + spare(guns[k]) > Tuning.G_MAG[guns[k]] * 0.8:
			return false
	return true

func swap(k: int) -> void:
	if k < 0 or k == gi or guns[k] < 0:
		return
	gi = k
	reload_t = 0.0
	swap_t = Tuning.G_SWAP
	Sfx.play("swap", pos)

func _trap(i: int) -> void:
	skill_lock = 0.45
	if phase != Sim.PLAY or my_bag().bag[i] < 1:
		Sfx.play("empty")
		hud.toast("Bẫy chỉ đặt được trong trận" if phase != Sim.PLAY else "Chưa có %s. Chế tạo ở phòng nghỉ" % Tuning.ITEMS[i].to_lower())
		return
	Net.act(["trap", i, pos])

## Host báo túi thay đổi. Chỉ nhận lại súng và số đạn trong băng khi host vừa đổi súng.
func _on_bag(slot: int, d: Dictionary) -> void:
	bags[slot] = d
	if slot != Net.my_slot:
		return
	pend = pend.filter(func(x: Array) -> bool: return x[0] > d.loads)
	if d.gv != gv:
		gv = d.gv
		guns = d.guns.duplicate()
		mags = d.mags.duplicate()
		reload_t = 0.0
		if guns[gi] < 0:
			gi = 1 - gi

func _nade() -> void:
	skill_lock = 0.45
	if my_bank()[2] <= 0:
		Sfx.play("empty")
		return
	var to := pos + Vector2.from_angle(aim) * 120.0 if bot else v3.spot() if v3 else get_global_mouse_position()
	Net.act(["nade", pos, pos + (to - pos).limit_length(Tuning.NADE_RANGE)])

func _place_time() -> float:
	return Tuning.RIG_PLACE * Tuning.RIG_PLACE_KENZA

func _skill(i: Dictionary, dt: float) -> void:
	var a := mine()
	if cast_t > 0.0:
		cast_t -= dt
		if cast_t <= 0.0:
			Net.send_skill(pos, aim)
		return
	if a.ready_skill() and not _was_ready:
		Sfx.play("ready")
	_was_ready = a.ready_skill()
	if not i.skill or skill_lock > 0.0:
		return
	if not a.ready_skill():
		Sfx.play("empty")
		return
	skill_lock = 0.4
	if a.chr == Skills.KENZA:
		cast_t = _place_time()
		reload_t = 0.0
	else:
		Net.send_skill(pos, aim)

func _gun(i: Dictionary, dt: float) -> void:
	if mine().marks & Skills.M_CARRY and not free_hands():
		if i.shoot and _empty_t <= 0.0:
			_empty_t = 1.6
			hud.toast("Đang mang %s. Bấm %s để ném" % [load_name(), Settings.key_name("use")])
		return
	var g: int = guns[gi]
	if swap_t > 0.0 and not i.reload:
		swap_t -= dt
		return
	if reload_t > 0.0 and Tuning.G_SHELL[g] and i.shoot and mag > 0:
		reload_t = 0.0  # đang nạp từng viên thì bắn được ngay
	if reload_t > 0.0:
		reload_t -= dt
		if reload_t <= 0.0:
			var n := mini(1 if Tuning.G_SHELL[g] else full() - mag, reserve)
			mag += n
			loads += 1
			_loading = false
			pend.append([loads, g, n])
			Net.act(["load", g, n])
			if Tuning.G_SHELL[g] and mag < full() and reserve > 0:
				reload_t = Tuning.G_RELOAD[g] * slack()
				Sfx.play("shell", pos, 3.0)
		return
	if (i.reload and mag < full() or mag == 0) and reserve > 0:
		reload_t = Tuning.G_RELOAD[g] * slack()
		if Tuning.G_SHELL[g]:
			Sfx.play("shell", pos, 3.0)
		else:
			_loading = true
			Sfx.load_gun(g)
	elif i.shoot and cool <= 0.0:
		if mag == 0:
			if _empty_t <= 0.0:
				_empty_t = 0.4
				Sfx.play("empty")
			return
		var a := mine()
		cool = maxf(cool, -0.02) + Tuning.G_DELAY[g] * (Tuning.RAGE_FIRE if a.chr == Skills.BUCKER and a.marks & Skills.M_BOOST else 1.0)
		mag -= 1
		var wob := spread()
		var ang: float = aim + randf_range(-1, 1) * wob
		var up := rise() + randf_range(-1, 1) * wob * 0.8
		kick = minf(0.07, kick + Tuning.G_KICK[g])
		shake = minf(3.0, shake + Tuning.G_SHAKE[g])
		_show_shot(Net.my_slot, pos, ang, g, up)
		Net.send_shot(pos, ang, g, up, high())

## Bản 3D: nòng súng chúc hay ngẩng, tính bằng độ cao đổi được trên mỗi mét ngang.
func rise() -> float:
	if v3 and not bot:
		return v3.rise()
	return -0.42 * 16.0 / maxf(24.0, _range_to()) if bot else 0.0

func my_fit() -> int:
	return my_bag().fit[guns[gi]] if guns[gi] >= 0 else 0

## Băng đạn của khẩu đang cầm chứa được bao nhiêu.
func full() -> int:
	return Items.mag(guns[gi], my_bag().fit)

## 0 bình thường, 1 lo lắng, 2 hoảng loạn.
func fear() -> int:
	var x: float = mine().stress
	return 2 if x >= Tuning.STRESS_AT[1] else 1 if x >= Tuning.STRESS_AT[0] else 0

func slack() -> float:
	return Tuning.STRESS_RELOAD if fear() == 2 else 1.0

## Mục tiêu trên đường ngắm cách bao xa. Không có ai thì tính như bắn hết tầm.
func _range_to() -> float:
	var g: int = guns[gi]
	var most: float = Tuning.G_REACH[g]
	var d := Vector2.from_angle(aim)
	var best := most
	var at: Array[Vector2] = []
	for v: ZV in zv.values():
		at.append(v.node.position)
	for w: EliteView in elites.values():
		at.append(w.position)
	if boss:
		at.append(boss.position)
	for q in at:
		var v := q - pos
		var far := v.dot(d)
		if far > 0.0 and far < best and absf(v.cross(d)) < 14.0 + far * 0.04:
			best = far
	return best

## Nửa góc tản của phát bắn tiếp theo: xa thì tản dần, bắn dồn, vừa chạy vừa bắn và sợ hãi đều làm tản thêm.
func spread() -> float:
	var g: int = guns[gi]
	if g < 0:
		return 0.0
	var fit := my_fit()
	var moving := vel.length() > 20.0
	if g == Items.SNIPER:
		var s: float = Tuning.G_SPREAD[g] + (Tuning.AIM_SNIPER_MOVE if moving else 0.0)
		s *= _stance()
		return s * _scare(fit) if moving else s
	var k: float = 0.03 if g == Items.SHOTGUN else Tuning.G_SPREAD[g]
	k += kick * (Tuning.GRIP_K if fit & Items.P_GRIP else 1.0)
	k *= Tuning.AIM_MOVE if moving else Tuning.AIM_STILL
	if g < Items.SNIPER and g != Items.SHOTGUN:
		var u := clampf((_range_to() - Tuning.AIM_NEAR) / (Tuning.G_REACH[g] - Tuning.AIM_NEAR), 0.0, 1.0)
		k *= 1.0 + (Tuning.AIM_FAR - 1.0) * u * (Tuning.STOCK_K if fit & Items.P_STOCK else 1.0)
	return k * _scare(fit) * _stance()

func _stance() -> float:
	return Tuning.JUMP_AIM if air > 0.05 else lerpf(1.0, Tuning.SIT_AIM, sit_k)

func _scare(fit: int) -> float:
	var f := fear()
	return 1.0 + ((Tuning.STRESS_SPREAD[f - 1] - 1.0) * (0.5 if fit & Items.P_STOCK else 1.0) if f > 0 else 0.0)

## Bấm phím dùng: mở mini game, kéo cần cẩu, mở xưởng. Đang chơi mini game thì cập nhật nó.
func _play(i: Dictionary, dt: float) -> void:
	var what := use_target()
	if puzzle:
		if i.move != Vector2.ZERO or i.dodge or what != puzzle.target:
			puzzle = null
			_tap_lock = 0.2
			return
		using = puzzle.step(i, dt)
		return
	if what in ["crank", "unclog", "wheel", "relic", "mountpipe", "gauge", "gunfix", "wind"]:   # mini game, giữ phím suông không ăn thua
		using = false
	if what == "fix" and online() >= Tuning.PRESS_FROM:
		using = false  # từ 2 người thì phải giữ áp suất, giữ phím suông không sửa được
	if not i.tap or _tap_lock > 0.0:
		return
	if mire and mire.press(what):
		return
	match what:
		"power":
			puzzle = Mini.new(self, Mini.NEEDLE)
		"fit":
			puzzle = Mini.new(self, Mini.FIT)
		"pad":
			puzzle = Mini.new(self, Mini.CODE)
		"wires":
			puzzle = Mini.new(self, Mini.WIRES)
			Net.act(["wires"])
		"part", "putdown":
			_tap_lock = 0.3
			Net.act(["grab"])
		"locker":
			_tap_lock = 0.4
			Net.act(["locker"])
		"button":
			_tap_lock = 0.3
			Net.act(["stamp"])
		"fix":
			if online() >= Tuning.PRESS_FROM:
				puzzle = Mini.new(self, Mini.PRESS)
		"crank":
			puzzle = Mini.new(self, Mini.CRANK)
		"unclog":
			puzzle = Mini.new(self, swamp.clogs[clampi(aux[4] - 1, 0, 2)], "unclog")
		"wheel":
			puzzle = Mini.new(self, [Mini.PRESS, Mini.PIPES, Mini.SEQ][clampi((aux[0] & 15) - 1, 0, 2)], "wheel")
		"crane":
			_tap_lock = 0.4
			Net.act(["crane"])
		"crate":
			_tap_lock = 0.3
			Net.act(["open"])
		"shop":  # bàn chế tạo mở thẳng trang chế tạo, bàn bên cạnh mở trang mua bán
			hud.open_shop(ShopPanel.CRAFT if near_spot(Arena.CRAFT) >= 0 else ShopPanel.TRADE)

## Mình có đang làm nhiệm vụ không, chỉ để vẽ biểu tượng. Host tự tính lại cho luật chơi.
func _on_duty() -> bool:
	if phase != Sim.PLAY or mine().state != Sim.NORMAL:
		return false
	if mine().marks & Skills.M_CARRY or using and use_target() in ["switch", "hold", "weld", "valve", "catch", "safe", "root", "crank", "unclog", "wheel", "patch", "turn", "mountweld", "rewind"]:
		return true
	if puzzle and puzzle.target in ["crank", "unclog", "wheel", "relic", "mountpipe", "gauge", "gunfix", "wind"]:
		return true
	if round_no == 4:
		var at := arena.spots_of(Arena.STATION)
		for k in 2:
			if aux[1 + k] == 1 and at[k].distance_to(pos) < Tuning.WARM_RING:
				return true
	return false

## Bánh răng trên băng chuyền: vị trí từ host thô 4 px nên trượt theo cho mượt.
func _show_gear(dt: float) -> void:
	var on := phase == Sim.PLAY and round_no == 2 and aux[0] == 0 and aux[5] == Mission.GEAR + 1
	if on:
		var to := Vector2(aux[6], aux[7]) * 4.0
		if not gear.visible or gear.position.distance_to(to) > 60.0:
			gear.position = to
		gear.position = gear.position.lerp(to, minf(1.0, dt * 10.0))
		gear.rotation += dt * 2.0
	gear.visible = on

func online() -> int:
	var n := 0
	for a: Actor in actors.values():
		n += 1 if a.on else 0
	return n

## Ai chưa đứng trong thang máy.
func missing() -> Array[Actor]:
	var o: Array[Actor] = []
	for a: Actor in actors.values():
		if not a.on or a.state != Sim.NORMAL or not arena.lift.has_point(a.position):
			o.append(a)
	return o

## Đồ dùng loại `kind` trong tầm tay: số thứ tự, hoặc -1.
func near_spot(kind: int) -> int:
	var at := arena.spots_of(kind)
	for k in at.size():
		if at[k].distance_to(pos) < Tuning.USE_RANGE:
			return k
	return -1

func boss_in_zone() -> bool:
	return boss != null and boss.state != Brute.AIR and boss.position.distance_to(arena.zone) < Tuning.ZONE_RADIUS

## Việc phím dùng sẽ làm lúc này: "help" cứu người, "core" nhận Phoenix Core, "fix" sửa máy, "switch" cầu dao,
## "power" hộp điện, "crane" thả container, "wait" cần cẩu chưa thả được, "shop" bàn chế tạo, "" không có gì.
## Không có việc nào khác thì băng vết thương: của mình hoặc của đồng đội đứng sát.
func use_target() -> String:
	var what := _use_target()
	return "bandage" if what == "" and bleeder() else what

func bleeder() -> Actor:
	if mine().state != Sim.NORMAL:
		return null
	if mine().gash:
		return mine()
	for a: Actor in actors.values():
		if a.gash and a.on and a.state == Sim.NORMAL and a.position.distance_to(pos) < Tuning.REVIVE_RANGE:
			return a
	return null

func _use_target() -> String:
	var a := mine()
	if a.state != Sim.NORMAL:
		return ""
	if _helping():
		return "help"
	if not a.marks & Skills.M_CORE:
		for s: Sprite2D in drops.values():
			if s.frame == 2 and s.position.distance_to(pos) < 16.0:
				return "core"
	for s: Sprite2D in drops.values():
		if s.frame == Sim.D_CRATE and s.position.distance_to(pos) < Tuning.USE_RANGE and not a.marks & Skills.M_CARRY:
			return "crate"
		if s.frame == Sim.D_SAFE and phase in [Sim.PLAY, Sim.CLEAR] and s.position.distance_to(pos) < Tuning.USE_RANGE and not a.marks & Skills.M_CARRY:
			return "safe"
	if defending() and gen.frac < 0.995 and arena.gen_dist(pos) < 2.4:
		return "fix"
	if swamp and phase == Sim.PLAY:
		return swamp.target()
	if phase == Sim.REST and (near_spot(Arena.CRAFT) >= 0 or near_spot(Arena.UPGRADE) >= 0):
		return "shop"
	if phase == Sim.PLAY:
		var k := near_spot(Arena.SWITCH)
		if k >= 0 and aux[k] < 255:
			return "switch"
		if round_no == 2:
			return _line_target()
		if round_no == 3 and aux[1] > 0:
			k = near_spot(Arena.VALVE)
			if k >= 0 and (k == aux[4] - 1 or k == aux[5] - 1):
				return "valve"
		if round_no == 4:
			if aux[0] == 0 and near_spot(Arena.PAD) >= 0:
				return "pad"
			for n in 2:
				if aux[0] == 0 and aux[5 + n] > 0 and arena.notes[aux[5 + n] - 1].distance_to(pos) < Tuning.USE_RANGE:
					return "read"
			k = near_spot(Arena.STATION)
			return "wires" if k >= 0 and aux[0] == 1 and aux[1 + k] == 0 else ""
		if boss and aux[0] & 4 and near_spot(Arena.POWER) >= 0:
			return "power"
		if boss and boss.stage == 2 and near_spot(Arena.LEVER) >= 0:
			return "crane" if aux[0] & 8 and boss_in_zone() else "wait"
	return ""

func _line_target() -> String:
	if mine().marks & Skills.M_CARRY:
		return "putdown"
	for s: Sprite2D in drops.values():
		if s.frame == 5 and s.position.distance_to(pos) < Tuning.USE_RANGE:
			return "part"
	if gear.visible and gear.position.distance_to(pos) < Tuning.USE_RANGE + 8.0:
		return "catch"
	if aux[0] == 0 and aux[5] == Mission.CAGE + 1 and near_spot(Arena.HOLD) >= 0:
		return "hold"
	if aux[0] == 1 and near_spot(Arena.BENCH) >= 0:
		return "weld" if aux[6] > 0 else "fit"
	if aux[0] >= 2 and near_spot(Arena.BUTTON) >= 0:
		return "button" if aux[3] == 0 else "pressing"
	return ""

## Đồng đội đang gục trong tầm cứu, nếu có.
func _helping() -> Actor:
	for a: Actor in actors.values():
		if a != mine() and a.on and a.state == Sim.DOWNED and a.position.distance_to(pos) < Tuning.REVIVE_RANGE:
			return a
	if mire and mine().medkits > 0:   # người đã bị loại: tốn 1 Medkit
		for a: Actor in actors.values():
			if a != mine() and a.on and a.state == Sim.OUT and a.position.distance_to(pos) < Tuning.REVIVE_RANGE:
				return a
	return null

## Chỗ trên màn hình của một điểm trong sân, cao h mét.
func screen(p: Vector2, h := 1.0) -> Vector2:
	return v3.screen(p, h) if v3 else get_global_transform_with_canvas() * p

func _camera(dt: float) -> void:
	if v3:
		if mine().state == Sim.OUT and Input.is_action_just_pressed("shoot"):
			watch += 1
		cam.position = pos
		shake = maxf(0.0, shake - dt * 14.0)
		return
	var v: Array = intro.shot() if is_instance_valid(intro) else []
	if v.is_empty() and mire and phase == Sim.PLAY:
		v = mire.shot()
	if v.size() > 0:
		cam.limit_top = -400
		cam.limit_bottom = 1400
		var cut := cam.position.distance_to(v[0]) > 160.0  # đổi chỗ xa thì cắt cảnh, gần thì lướt
		cam.position = v[0] if cut else cam.position.lerp(v[0], minf(1.0, dt * 6.0))
		cam.zoom = Vector2.ONE * (v[1] if cut else lerpf(cam.zoom.x, v[1], minf(1.0, dt * 6.0)))
		_rattle(dt)
		return
	cam.limit_top = -12
	cam.limit_bottom = Arena.H * Arena.T
	var wide: Array = mire.frame() if mire else [Vector2.INF, 2.0]
	cam.zoom = cam.zoom.lerp(Vector2.ONE * wide[1], minf(1.0, dt * 5.0))
	var to := pos
	var a := mine()
	if a.state == Sim.OUT:
		var alive: Array = actors.values().filter(func(x: Actor) -> bool: return x.state != Sim.OUT and x.on)
		if alive.size() > 0:
			if Input.is_action_just_pressed("shoot"):
				watch += 1
			to = alive[watch % alive.size()].position
	elif not bot:
		to += (get_global_mouse_position() - pos).limit_length(260.0) * 0.16
	if mire and a.state != Sim.OUT:
		to = mire.lean(to)
	if story and phase != Sim.REST:  # khung chữ nằm ở dưới nên nhìn thấp xuống
		to = pos + Vector2(0, 40)
	if phase == Sim.REST:  # phòng nghỉ nhỏ hơn màn hình nên camera đứng yên ở giữa
		to = Vector2(32, 21) * Arena.T
	if wide[0] != Vector2.INF:
		to = wide[0]
	cam.position = cam.position.lerp(to + Vector2(0, -14), minf(1.0, dt * 9.0))
	_rattle(dt)

func _rattle(dt: float) -> void:
	shake = maxf(0.0, shake - dt * 14.0)
	cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.6 * Settings.v.shake / 100.0
	Sfx.ear = cam.position

# ---------- Trạng thái từ host ----------
func _read_sim() -> void:
	var s := Net.sim
	if s.session != session:  # host vừa dựng tầng mới, màn hình cũ sắp bị thay
		return
	phase = s.phase
	left_n = s.remaining()
	rest = s.clock()
	gen.frac = s.gen.hp / s.gen.hp_max
	aux = s.aux()
	hype = s.hype
	pride = int(s.nerve.pride)
	on_show = s.nerve.on_show > 0
	for p in s.ps:
		var a: Actor = actors.get(p.slot)
		if a == null:
			continue
		a.hp = p.hp
		a.state = p.state
		a.medkits = p.medkits
		a.gun = guns[gi] if a.me else p.guns[p.gi]
		a.bleed = ceili(p.bleed)
		a.prog = p.bind if p.gash > 0.0 and p.bind > 0.0 else p.prog
		a.stress = p.stress
		a.gash = p.gash > 0.0
		a.kills = p.kills
		a.meter = Skills.meter(p)
		a.marks = Skills.marks(p)
		a.tox = p.tox
		a.sick = p.sick > 0.0
		if not a.me:
			a.flags = p.flags | (Sim.F_DUTY if p.duty > 0.0 else 0)
			a.aim = p.aim
			a.position = a.position.lerp(p.pos, 0.3) if a.position.distance_to(p.pos) < 60.0 else p.pos
	if mire and s.job is Mire:
		mire.read(s.job.pack())
	if s.boss:
		var w := _boss()
		w.position = s.boss.pos
		w.state = s.boss.state
		w.left = s.boss.left
		w.open = s.boss.open > 0.0
		w.hp = s.boss.hp / s.boss.hp_max
		w.armor = s.boss.armor
		w.stage = s.boss.stage
		w.ang = s.boss.dir.angle()
	for e in s.elites:
		var w := _elite(e.id, e.pos)
		w.position = e.pos
		w.face = e.face
		w.hp = e.hp / e.hp_max
		w.state = e.state
		w.red = e.red
		w.rage = e.rage
		if w is ReviverView:
			w.slimy = e.soft <= 0.0
	var alive := {}
	for z in s.zs:
		if z.hp > 0:
			var v := _zv(z.id, z.kind, z.pos)
			v.state = Sim._pose(z)
			v.stun = z.stun > 0.0
			v.slow = z.slow > 0.0
			v.mad = z.mad > 0.0
			v.burn = z.burn > 0.0
			v.node.position = z.pos
			v.node.flip_h = z.left
			alive[z.id] = true
	for id: int in zv.keys():
		if not alive.has(id):
			_drop_zv(id)

func _on_snapshot(b: PackedByteArray) -> void:
	if b.size() < 7 or b[1] != session:
		return
	var t := float(b.decode_u32(2))
	_clock = maxf(_clock - 0.2, t - Time.get_ticks_msec())
	if b[0] == 0:
		phase = b[6]
		round_no = b[7]
		left_n = b.decode_u16(8)
		rest = b[10]
		gen.frac = b[12] / 255.0
		aux = b.slice(13, 21)
		hype = b[11] >> 4
		pride = b[21] & 127
		on_show = b[21] & 128 != 0
		for k in b[11] & 15:
			var o := 22 + k * 18
			var a: Actor = actors.get(b[o])
			if a == null:
				continue
			a.hp = b[o + 7]
			a.state = b[o + 8] & 3
			a.medkits = b[o + 9] & 15
			a.gun = guns[gi] if a.me else mini(4, b[o + 9] >> 4)
			a.bleed = b[o + 10]
			a.prog = b[o + 11] / 255.0
			a.kills = b.decode_u16(o + 12)
			a.meter = b[o + 14] / 255.0
			a.marks = b[o + 15]
			a.tox = (b[o + 16] & 127) / 127.0
			a.sick = b[o + 16] & 128 != 0
			a.stress = b[o + 17] & 127
			a.gash = b[o + 17] & 128 != 0
			if not a.me:
				a.aim = b[o + 5] / 256.0 * TAU
				a.flags = b[o + 6] | (Sim.F_AIR if b[o + 8] & 8 else 0)
				_push(a.trail, t, Vector2(b.decode_u16(o + 1), b.decode_u16(o + 3)) / 16.0)
	elif b[0] == 4 and mire:
		mire.read(b.slice(6))
	elif b[0] == 2 and b.size() == 15:
		if phase != Sim.PLAY:
			return
		var w := _boss()
		w.state = b[10] & 15
		w.left = b[10] & 16 != 0
		w.open = b[10] & 32 != 0
		w.hp = b[11] / 255.0
		w.armor = b[12] / 255.0
		w.stage = b[13]
		w.ang = b[14] / 256.0 * TAU
		_push(w.trail, t, Vector2(b.decode_u16(6), b.decode_u16(8)) / 16.0)
	elif b[0] == 3:
		if phase != Sim.PLAY:
			return
		for k in b[6]:
			var o := 7 + k * 8
			if gone_elites.has(b[o]):
				continue
			var p := Vector2(b.decode_u16(o + 1), b.decode_u16(o + 3)) / 16.0
			var w := _elite(b[o], p)
			w.face = b[o + 5] / 256.0 * TAU
			w.hp = b[o + 6] / 255.0
			w.state = b[o + 7] & 15
			w.red = b[o + 7] & 16 != 0
			w.rage = b[o + 7] & 32 != 0
			if w is ReviverView:
				w.slimy = b[o + 7] & 64 != 0
			_push(w.trail, t, p)
	elif b[0] == 1:
		for k in b[6]:
			var o := 7 + k * 8
			var id := b.decode_u16(o)
			if dead.has(id):
				continue
			var p := Vector2(b.decode_u16(o + 2), b.decode_u16(o + 4)) / 16.0
			var v := _zv(id, b[o + 7] & 15, p)
			v.state = b[o + 6] & 3
			v.node.flip_h = b[o + 6] & 16 != 0
			v.stun = b[o + 6] & 32 != 0
			v.slow = b[o + 6] & 64 != 0
			v.mad = b[o + 7] & 16 != 0
			v.burn = b[o + 7] & 32 != 0
			v.seen = t
			_push(v.trail, t, p)

func _push(trail: Array, t: float, p: Vector2) -> void:
	if trail.size() > 0 and t <= trail[-1][0]:
		return
	trail.append([t, p])
	if trail.size() > 8:
		trail.pop_front()

func _at(trail: Array, t: float, now: Vector2) -> Vector2:
	if trail.is_empty():
		return now
	while trail.size() > 2 and trail[1][0] <= t:
		trail.pop_front()
	if trail.size() == 1 or t <= trail[0][0]:
		return trail[0][1]
	var a: Array = trail[0]
	var b: Array = trail[1]
	if a[1].distance_to(b[1]) > 70.0:
		return b[1]
	return a[1].lerp(b[1], minf(1.4, (t - a[0]) / (b[0] - a[0])))  # đoán thêm một chút khi thiếu gói

func _interpolate(_dt: float) -> void:
	var now := Time.get_ticks_msec() + _clock
	for a: Actor in actors.values():
		if not a.me:
			a.position = _at(a.trail, now - DELAY, a.position)
	if boss:
		boss.position = _at(boss.trail, now - DELAY, boss.position)
	for w: EliteView in elites.values():
		w.position = _at(w.trail, now - DELAY, w.position)
	for id: int in zv.keys():
		var v: ZV = zv[id]
		v.node.position = _at(v.trail, now - DELAY, v.node.position)
		if now - v.seen > 1500.0 and Net.linked:
			_drop_zv(id)

func _zv(id: int, kind: int, p: Vector2) -> ZV:
	if zv.has(id):
		return zv[id]
	var v := ZV.new()
	v.kind = kind
	v.look = [0, 1, 2, 10, 11, 12][id % 6] if kind == 0 else kind + 2 if kind < 8 else 13 if kind < 10 else 14
	v.last = p
	v.phase = randf() * 4.0
	v.node = Sprite2D.new()
	Art.put(v.node, "zombies2" if swamp else "zombies", 10, 15, Vector2(0, -18.6))
	v.node.position = p
	v.node.add_child(Art.shadow([1.0, 1.0, 1.4, 1.0, 1.7, 1.0, 1.8, 1.1, 1.1, 1.0, 1.3][kind] if not swamp else [1.0, 1.7, 1.0, 1.0, 0.1, 1.0, 1.0, 1.7, 1.1, 1.0, 1.3][kind]))
	if kind == 5:  # zombie tha đồ: món đồ sáng trên lưng để cả đội thấy
		var it := Art.pic("items", Sim.D_KINDS)
		it.frame = 5
		it.position = Vector2(-4, -44)
		v.node.add_child(it)
		var l := PointLight2D.new()
		l.texture = load("res://assets/img/light.png")
		l.texture_scale = 0.6
		l.color = Color("7be0ff")
		v.node.add_child(l)
	world.add_child(v.node)
	zv[id] = v
	return v

func _drop_zv(id: int) -> void:
	zv[id].node.queue_free()
	zv.erase(id)

func _draw_zombies(dt: float) -> void:
	for v: ZV in zv.values():
		if not v.stun:
			v.haste = maxf(0.0, v.haste - dt)
			var d := v.node.position.distance_to(v.last)
			v.phase += (d / STRIDE[v.kind] * 8.0 if d < 30.0 else 0.0) + dt * 0.4
		v.last = v.node.position
		v.flash = maxf(0.0, v.flash - dt * 9.0)
		var f := int(v.phase) % 8
		if v.state == Sim.WINDUP:
			f = 8
		elif v.state == Sim.RECOVER:
			f = 9
		v.node.frame = v.look * 10 + f
		var up := v.state == Sim.RISE
		v.node.scale.y = move_toward(v.node.scale.y, 0.35 if up else 1.0, dt * (99.0 if up else 5.0))
		var tint := Color(1 + v.flash * 2.5, 1 + v.flash * 2, 1 + v.flash * 2, 0.7 if up else 1.0)
		v.node.scale.x = 1.0
		if v.stun:
			tint = Color(0.75, 1.15, 1.6)
			v.node.offset.x = randf_range(-0.6, 0.6)
		elif v.slow:
			tint = Color(0.6, 1.0, 1.0)
		elif v.mad:
			tint = Color(1.7, 0.6, 0.55)
		elif v.haste > 0.0:
			tint = Color(1.5, 0.72, 0.62)
		if v.kind == 4 and swamp:  # nằm dưới bùn thì chỉ thấy bọt, xem Swamp
			v.node.visible = not up
			v.node.scale.y = 1.0
		elif swamp and swamp.hot(v.node.position):
			tint = Color(1.7, 1.05, 0.6)
		if v.kind == 2 and v.state == Sim.WINDUP:  # sắp nổ: phồng và nhấp nháy
			var k := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
			v.node.scale = Vector2(1.08 + k * 0.14, 1.04 + k * 0.1)
			tint = Color(1.0 + k, 1.0 + k * 0.6, 0.8)
		v.node.self_modulate = tint

func _boss() -> BruteView:
	if boss == null:
		boss = BruteView.new()
		boss.position = arena.boss_at
		world.add_child(boss)
	return boss

func _elite(id: int, p: Vector2) -> EliteView:
	if not elites.has(id):
		var w := ReviverView.new() if swamp else EliteView.new()
		w.position = p
		world.add_child(w)
		elites[id] = w
	return elites[id]

func _drop_elites() -> void:
	for id: int in elites.keys():
		gone_elites[id] = true
		elites[id].queue_free()
	elites.clear()

func zombie_near(p: Vector2) -> bool:
	for w: EliteView in elites.values():
		if absf(p.x - w.position.x) < 13.0 and absf(p.y - w.position.y) < 10.0:
			return true
	if boss and boss.state != Brute.AIR and absf(p.x - boss.position.x) < 17.0 and absf(p.y - boss.position.y) < 13.0:
		return true
	for v: ZV in zv.values():
		if v.node.position.distance_squared_to(p) < 81.0:
			return true
	return false

func _show_shot(slot: int, p: Vector2, ang: float, g: int, up := 0.0) -> void:
	if v3:
		v3.shot(slot, p, ang, g, up)
		if slot == Net.my_slot:
			Sfx.gun(g)
		else:
			Sfx.play(["shot", "shotgun", "smg", "sniper", "flame"][g], p, -2.0)
		if actors.has(slot):
			actors[slot].fire()
		return
	fx.shot(p, ang, g)
	Sfx.play(["shot", "shotgun", "smg", "sniper", "flame"][g], p, -3.0 if slot == Net.my_slot else -8.0)
	if slot == Net.my_slot and g != Items.SHOTGUN and g != Items.FLAME and randf() < 0.5:
		get_tree().create_timer(randf_range(0.35, 0.5)).timeout.connect(func() -> void: Sfx.play("brass", p, 0.0, 0.12))
	if actors.has(slot):
		actors[slot].fire()

func _add_drop(id: int, kind: int, p: Vector2) -> void:
	if drops.has(id):
		return
	var s := Sprite2D.new()
	Art.put(s, items_file(round_no), Sim.D_KINDS, 1, Vector2(0, -5))
	s.frame = kind
	s.position = p
	world.add_child(s)
	drops[id] = s
	if kind in [Sim.D_CRATE, Sim.D_SAFE]:
		s.add_child(Art.pic("chest" if kind == Sim.D_CRATE else "safe", 1, 1, Vector2(0, -10)))
		var g := PointLight2D.new()
		g.texture = load("res://assets/img/light.png")
		g.texture_scale = 0.35
		g.color = Color("ffe08a") if kind == Sim.D_CRATE else Color("7be0ff")
		g.energy = 0.7
		s.add_child(g)
		return
	if kind in [2, 5, 6] or kind > Sim.D_CRATE and kind != Items.D_GOO:
		var l := PointLight2D.new()
		l.texture = load("res://assets/img/light.png")
		l.texture_scale = 0.5
		l.color = Color("ff9a4a") if kind == 2 else Color("7be0ff") if kind in [5, Sim.D_PRINT] else Color("d79bff") if kind == Sim.D_SAMPLE else Color("fff1c4") if kind == Sim.D_DOC else Color("8dff9f")
		s.add_child(l)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "offset:y", -8.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "offset:y", -5.0, 0.6).set_trans(Tween.TRANS_SINE)

func _add_gadget(d: Array) -> void:
	if gadgets.has(d[0]):
		return
	var g := Gadget.new()
	world.add_child(g)
	g.setup(d)
	gadgets[d[0]] = g

func nm(slot: int) -> String:
	return actors[slot].who if actors.has(slot) else "?"

func _quake(at: Vector2, r: float) -> void:
	fx.ring(at, r, Color("d8c8b0"), 0.45)
	fx.burst(at, -PI / 2, 12, Color("7b838d"), 130.0)
	shake = maxf(shake, 7.0 * (1.0 - minf(1.0, pos.distance_to(at) / 300.0)))
	Sfx.play("slam", at)

func _clear_zombies(c: Color) -> void:
	for id: int in zv.keys():
		dead[id] = true
		fx.burst(zv[id].node.position, randf() * TAU, 6, c)
		decals.add(zv[id].node.position)
		_drop_zv(id)

func _on_event(e: Array) -> void:
	if mire and mire.handle(e):
		if not e[0] in ["mhit", "mturt", "mburn"]:
			Dev.say("%s %s hp=%.3f" % [e[0], str(e.slice(1)), mire.hp])
		return
	if swamp and swamp.handle(e):
		if not e[0] in ["cough", "prophit", "emark", "nesthit", "flash"]:
			Dev.say("%s %s" % [e[0], str(e.slice(1))])
		return
	if e[0] in ["bzap", "mend", "revive", "down", "bcrack", "bopen", "power", "bheal", "bstage", "cdrop", "bdead", "bcrash", "needle", "steady", "switch", "siren", "call", "part", "fit", "code", "wire", "elite", "edead", "pressed", "wave", "over", "vented", "blown", "pin", "free", "ambush", "offer", "cage", "lostgear", "toss", "kneel", "powered", "lull", "online", "web", "bolt", "dive", "note", "ehook", "eloose", "ecut", "ehowl", "ehush", "erally", "erage", "bleap", "bwave", "btired", "rush", "nag", "hype", "elock", "rp", "print", "lab"]:
		Dev.say("%s %s hp=%.2f" % [e[0], str(e.slice(1)), boss.hp if boss else 0.0])
	match e[0]:
		"shot":
			if e[1] != Net.my_slot:
				_show_shot(e[1], e[2], e[3], e[4], e[5])
		"hit":
			if zv.has(e[1]):
				zv[e[1]].flash = 1.0
			if v3:
				v3.struck(e)
			else:
				fx.burst(e[2], e[3], 6, Color("8e1a22"), 110.0)
			if randf() < 0.22:
				decals.add(e[2] + Vector2.from_angle(e[3]) * randf_range(4, 18), true)
			Sfx.play("hit", e[2], -6.0)
		"kill":
			dead[e[1]] = true
			if dead.size() > 400:
				for k: int in dead.keys().slice(0, 200):
					dead.erase(k)
			var at: Vector2 = e[2]
			if zv.has(e[1]):
				var v: ZV = zv[e[1]]
				at = v.node.position
				if v3:
					v3.killed(e[1], e)
				elif v.node.visible:
					gore.die(v.kind, v.look, at, v.node.flip_h, e[3], e[4])
				_drop_zv(e[1])
			if v3:
				Sfx.play("kill", at, -4.0)
				return
			if Settings.v.gore == 0:
				fx.burst(at, e[3], 22, Color("8e1a22"), 150.0)
			fx.burst(at, -PI / 2, 8, Color("5a0c14"), 120.0)
			decals.add(at)
			Sfx.play("kill", at, -4.0)
		"drop":
			_add_drop(e[1], e[2], e[3])
		"take":
			if drops.has(e[1]):
				drops[e[1]].queue_free()
				drops.erase(e[1])
			if e[2] == Net.my_slot:
				hud.toast("+%d %s" % [e[4], Tuning.ITEMS[Items.mat_of(e[3])].to_lower()] if Items.mat_of(e[3]) >= 0 else ["+%d đạn" % (e[4] if e.size() > 4 else 0), "+1 Medkit", "Bạn đang giữ Phoenix Core", "+1 " + Items.title(Items.NADE).to_lower(), "Áo giáp mới", {6: "Mang bình lọc về máy lọc khí", 8: "Vác thùng dầu tới sát ổ", 9: "Bạn đang giữ đèn lọc khí"}.get(round_no, "Mang linh kiện về bàn máy"), "Đã có thẻ thang máy"][e[3]])
				Sfx.play("pickup")
			if e[3] == 2:
				Dev.say("core %d" % e[2])
				hud.feed("%s đang giữ Phoenix Core" % nm(e[2]), UI.HOT)
		"found":
			if drops.has(e[1]):
				drops[e[1]].queue_free()
				drops.erase(e[1])
			Sfx.play("pickup")
		"safe":
			safe_k = e[1]
		"rp":
			hud.feed("%s: +%d RP" % [e[2], e[1]] if e[1] > 0 else e[2], Color("d79bff"))
			if phase in [Sim.PLAY, Sim.CLEAR] and e[1] > 0 and not e[2].begins_with("Xong"):
				hud.feed("RP dùng ở phòng nghỉ, mục Nghiên cứu", UI.DIM)
		"print":
			hud.banner("BẢN VẼ MỚI: %s" % Tuning.PRINT_NAME[e[1]].to_upper(), "Chế tạo ở bàn chế tạo trong phòng nghỉ. Cả đội giữ vĩnh viễn")
			Sfx.play("upgrade")
		"lab":
			hud.feed("Nghiên cứu %s lên cấp %d" % [Tuning.LABS[e[1]].to_lower(), e[2]], UI.GREEN)
			Sfx.play("upgrade")
		"legacy":
			if not Net.is_host():
				Net.legacy.mirror(e[1])
			for a: Actor in actors.values():
				a.max_hp = Net.legacy.max_hp(a.slot, a.chr)
			stamina = minf(stamina, max_stamina())
		"bag":
			_on_bag(e[1], e[2])
		"nope":
			if e[1] == Net.my_slot:
				hud.toast(e[2])
				Sfx.play("empty")
		"opened":
			if drops.has(e[1]):
				fx.burst(drops[e[1]].position, -PI / 2, 16, Color("8a9e66"), 120.0)
				Sfx.play("break", drops[e[1]].position)
				drops[e[1]].queue_free()
				drops.erase(e[1])
		"made":
			if e[1] == Net.my_slot:
				hud.toast("Đã chế tạo: " + Items.recipe_name(e[2]))
				Sfx.play("upgrade" if e[2] < 4 or e[2] in [10, 11, 12, 15] else "buy")
		"gift":
			if e[2] == Net.my_slot:
				hud.toast("%s đưa bạn: %s x%d" % [nm(e[1]), Items.title(e[3]), e[4]])
				Sfx.play("pickup")
			elif e[1] == Net.my_slot:
				hud.toast("Đã đưa cho %s" % nm(e[2]))
		"gad":
			_add_gadget(e.slice(1))
			Sfx.play("barrier", e[3])
		"gadfire":
			if gadgets.has(e[1]):
				gadgets[e[1]].fire()
				Sfx.play({Skills.PULSE: "zap", Skills.SPIKES: "spike"}.get(gadgets[e[1]].kind, "clang"), gadgets[e[1]].position)
		"gadhp":
			if gadgets.has(e[1]):
				gadgets[e[1]].hit(e[2])
				Sfx.play("clang", gadgets[e[1]].position, -6.0)
		"gadx":
			if gadgets.has(e[1]):
				fx.burst(gadgets[e[1]].position, -PI / 2, 8, Color("98a2b0"))
				gadgets[e[1]].queue_free()
				gadgets.erase(e[1])
		"boom":
			fx.boom(e[1])
			decals.add(e[1])
			Sfx.play("boom", e[1])
			shake = maxf(shake, 7.0 * (1.0 - minf(1.0, pos.distance_to(e[1]) / 260.0)))
		"fuse":
			if zv.has(e[1]):
				Sfx.play("fuse", zv[e[1]].node.position)
		"sweep":
			Sfx.play("sweep")
			shake = 6.0
			fx.ring(e[1], 620.0, Color("6ff2d0"), 0.9)
			pools.clear()
			_drop_elites()
			_clear_zombies(Color("6ff2d0"))
		"bank":
			var old := my_bank()
			bank = e[1]
			if phase == Sim.REST and my_bank()[0] < old[0]:
				Sfx.play("buy")
		"bonus":
			hud.feed("Cả đội nhận %d TF" % e[1], Color("6fb7e8"))
			for x: Array in e[2]:
				if x[0] == Net.my_slot and x[1] > 0:
					hud.feed("Thưởng đóng góp: +%d PC" % x[1], Color("f0c04a"))
		"upg":
			hud.feed("%s lên cấp %d" % [Tuning.UPG[e[1]], e[2]], UI.GREEN)
			Sfx.play("upgrade")
		"nade":
			fx.nades.append([e[1], e[2], e[3], 0.0])
			Sfx.play("throw", e[1])
		"lift":
			ride = Tuning.DOOR_TIME if Items.reg else Tuning.LIFT_TIME
			Sfx.play("clang" if Items.reg else "lift")
		"switch":
			hud.feed("%s bật cầu dao %d" % [nm(e[2]), e[1] + 1], UI.GREEN)
			Sfx.play("power")
		"say":
			Dev.say("voice %s" % e[1])
			told[e[1]] = true
			hud.talk.push(e[1])
		"tale":
			_tale(e[1])
		"siren":
			hud.banner("CÒI BÁO ĐỘNG!", "Cả đàn đang kéo tới")
			fx.ring(e[1], 420.0, UI.RED, 1.4)
			shake = 5.0
			Sfx.play("siren")
		"call":
			hud.banner("THANG MÁY ĐANG XUỐNG", "Cầm cự %d giây" % int(Tuning.CALL_TIME))
			Sfx.play("power")
			Sfx.play("lift")
		"ambush":
			_quake(e[1], 34.0)
			Sfx.play("break", e[1])
			hud.feed("Container bật cửa!", UI.RED)
		"pin":
			if zv.has(e[2]):
				Sfx.play("roar", zv[e[2]].node.position, -4.0, 0.3)
			if e[1] == Net.my_slot:
				shake = 6.0
				hud.pain = 1.0
			else:
				hud.feed(("%s bị kéo xuống bùn, bắn nó ra!" if swamp else "%s bị Kẻ Vồ đè, bắn nó đi!") % nm(e[1]), UI.RED)
		"free":
			Sfx.play("ready")
		"leap":
			if zv.has(e[1]):
				Sfx.play("dash", zv[e[1]].node.position)
		"spit":
			fx.globs.append([e[1], e[2], e[3], 0.0, Color("f2eefc") if e[5] == 6 else Color("a8e83c")])
			Sfx.play("spit", e[1])
			if e[4] and e[5] == 6:
				warns.add(5, e[2], Vector2(Tuning.WEB_RADIUS, 0), e[3])
			elif swamp:
				warns.add(4, e[2], Vector2(Tuning.PUFF_RADIUS, 0), e[3])
			elif e[4]:
				warns.add(4, e[2], Vector2(Tuning.ACID_RADIUS, 0), e[3])
				pools.append([e[2], Tuning.ACID_TIME + e[3], false])
		"elite":
			if swamp and round_no == 9:
				pass   # tới trong khói, xem "stalk"
			elif swamp:
				hud.banner("KẺ TÁI SINH", "Bọc trong lớp nhầy nuốt đạn. Phải đốt")
			else:
				hud.banner("KẺ BỌC GIÁP", "Giáp đỏ rực, đạn bật ra hết" if e[3] else "Lớp giáp phía trước rất dày")
			Sfx.play("roar")
			shake = 6.0
		"ehit":
			if elites.has(e[1]) and e[4]:
				elites[e[1]].hurt()
			fx.burst(e[2], e[3] + PI, 3, Color("8e2a35") if e[4] else Color("d8dde4"), 80.0)
			Sfx.play("hit" if e[4] else "tink", e[2], -4.0)
		"eslam":
			_quake(e[1], e[2])
		"erush":
			if elites.has(e[1]):
				Sfx.play("rush", elites[e[1]].position)
		"edead":
			gone_elites[e[1]] = true
			if hooked == e[1]:
				hooked = -1
			if elites.has(e[1]):
				var w: EliteView = elites[e[1]]
				gore.smash(2 if swamp else 1 if w.rage and not w.red else 0, e[2], w.flipped(), swamp != null)
				w.queue_free()
				elites.erase(e[1])
			fx.boom(e[2])
			fx.burst(e[2], -PI / 2, 26, Color("98a1aa"), 190.0)
			shake = 8.0
			Sfx.play("break")
			hud.feed("Đã hạ %s, mỗi người +%d PC" % ["Kẻ Tái Sinh" if swamp else "Kẻ Bọc Giáp", int(Tuning.ELITE_PC * Tuning.DIFF_PC[diff])], UI.GREEN)
		"part":
			hud.feed("%s mang về %s %d/%d" % [nm(e[1]), load_name(), e[2], Tuning.PARTS] if round_no != 8 else "%s đặt thùng dầu cạnh ổ. Bắn cho nổ!" % nm(e[1]), UI.GREEN)
			Sfx.play("clang")
		"belt":
			arena.belt_dir = e[1]
			hud.feed("Băng chuyền đổi chiều", UI.HOT)
			Sfx.play("power", Vector2.INF, -6.0)
		"fit", "code", "wire":
			var good: bool = e[2]
			if e[1] == Net.my_slot and puzzle:
				puzzle.result(good)
			Sfx.play("ready" if good else "wrong")
			if e[0] == "code":
				if good:
					arena.open_bars()
					hud.banner("CỔNG ĐÃ MỞ", "Nối dây ở 2 trạm điện bên trong")
					Sfx.play("power")
				else:
					hud.feed("Sai mã! Tiếng còi kéo zombie tới", UI.RED)
			elif e[0] == "wire" and good and not swamp:
				hud.feed("%s nối xong dây trạm %d. Đứng trong vòng sáng để khởi động" % [nm(e[1]), e[3] + 1], UI.GREEN)
				fx.ring(arena.spots_of(Arena.STATION)[e[3]], 460.0, Color("ffcf5a"), 1.3)
				Sfx.play("siren")
				shake = 4.0
		"pressing":
			if stamps:
				stamps.press()
			Sfx.play("rush", arena.press)
		"pressed":
			_quake(e[1], Tuning.PRESS_ZONE + 10.0)
			shake = maxf(shake, 5.0)
			Sfx.play("stamp", e[1], 4.0)
		"stamp":
			if stamps:
				stamps.hit(e[1])
			fx.burst(e[1], -PI / 2, 8, Color("98a1aa"), 110.0)
			Sfx.play("stamp", e[1])
		"wave":
			hud.banner("ĐỢT %d" % e[1], "Đông hơn đợt trước")
			Sfx.play("round")
		"offer":
			hud.banner(["LÕI ĐIỆN", "BÁNH RĂNG", "BẢNG MẠCH"][e[1]], ["Bị khóa trong lồng", "Đang trôi trên băng chuyền", "Có kẻ vừa tha mất nó"][e[1]])
			Sfx.play("round")
		"cage":
			hud.feed("Lồng đã mở, mang lõi điện về bàn máy", UI.GREEN)
			Sfx.play("power")
		"lostgear":
			fx.burst(e[1], -PI / 2, 14, Color("98a2b0"), 130.0)
			hud.feed("Bánh răng bị nghiền mất! Món khác đang trôi ra", UI.RED)
			Sfx.play("wrong")
		"toss":
			fx.globs.append([e[1], e[2], 0.28, 0.0, Color("7be0ff")])
			Sfx.play("throw", e[1])
			if e[4] >= 0:
				hud.feed("%s ném cho %s" % [nm(e[3]), nm(e[4])], Color("7be0ff"))
				Sfx.play("pickup")
			if e[4] == Net.my_slot:
				hud.toast("Bạn đang giữ " + load_name())
		"web":
			if e[1] == Net.my_slot:
				web_t = e[2] if e.size() > 2 else Tuning.WEB_TIME
				hud.toast("Dính %s! Đi chậm và không lăn được" % ("nhầy" if swamp else "tơ"))
			Sfx.play("spit")
		"kneel":
			hud.feed("Kẻ Bọc Giáp khuỵu xuống!", UI.HOT)
			fx.ring(e[1], 70.0, UI.HOT, 0.8)
			Sfx.play("clang", e[1])
		"welded":
			hud.feed("Hàn xong, ghép tiếp", UI.GREEN)
			Sfx.play("power")
		"powered":
			hud.feed("Máy dập đã có điện", UI.GREEN)
			Sfx.play("power")
		"lull":
			hud.banner("QUA ĐỢT %d" % e[1], "Nghỉ %d giây. Máy không tự hồi: một người ra sửa ngay" % int(Tuning.LULL))
			Sfx.play("clear")
		"online":
			hud.banner("TRỤ ĐIỆN ĐÃ CHẠY" if swamp else "TRẠM %d ĐÃ CHẠY" % (e[1] + 1), "")
			fx.ring(arena.spots_of(Arena.PYLON if swamp else Arena.STATION)[e[1]], 460.0, Color("ffcf5a"), 1.3)
			Sfx.play("power")
		"over":
			hud.banner("MÁY QUÁ TẢI!" if e[2] < 0 else "HAI VAN CÙNG LÚC!", "Vặn van đang sáng để xả áp, những người khác bảo vệ" if e[2] < 0 else "Chia đội ra, vặn cả hai van")
			Sfx.play("alarm")
		"vented":
			hud.banner("ĐÃ GỠ BÌNH TẮC" if swamp else "ĐÃ XẢ ÁP", "Máy chạy ổn định trở lại")
			Sfx.play("power")
		"blown":
			fx.boom(Arena.GEN)
			hud.feed("Máy nổ van, mất nhiều máu!", UI.RED)
			shake = 9.0
			Sfx.play("boom")
		"steady":
			hud.feed("%s giữ ổn áp suất: máy hồi thêm" % nm(e[1]), Color("6ff2d0"))
			Sfx.play("ready")
		"puzzle":
			if e[1] == Net.my_slot and puzzle:
				puzzle.result(e[2])
			Sfx.play("ready" if e[2] else "wrong")
		"needle":
			if e[1] == Net.my_slot and puzzle:
				puzzle.result(e[2])
			Sfx.play("ready" if e[2] else "zap", arena.spots_of(Arena.POWER)[0])
		"power":
			hud.banner("CỘT ĐIỆN ĐÃ HỒI", "Dụ Boss lao vào cột thêm 2 lần")
			Sfx.play("power")
		"bzap":
			fx.zap(e[1], boss.position if boss else e[1])
			fx.ring(e[1], 80.0, Color("8fe6ff"))
			fx.burst(e[1], -PI / 2, 22, Color("8fe6ff"), 180.0)
			shake = 7.0
			Sfx.play("zap")
			Sfx.play("break", e[1])
		"bcrack":
			hud.banner("GIÁP ĐÃ NỨT", "Thêm một lần nữa là vỡ")
		"bheal":
			hud.banner("GIÁP MỌC LẠI", "Hai cột điện cũng đã hết điện")
		"cdrop":
			crane.drop(e[1])
			Sfx.play("rush", e[1])
		"ccrash":
			_quake(e[1], 56.0)
			fx.burst(e[1], -PI / 2, 26, Color("d28352"), 190.0)
			shake = 9.0
			Sfx.play("break", e[1])
		"bhit":
			if boss:
				boss.hurt()
			fx.burst(e[1], e[2] + PI, 3, Color("d8dde4") if e[3] else Color("ff7a3c"), 80.0)
			Sfx.play("tink" if e[3] else "hit", e[1], -4.0)
		"bolt":
			if zv.has(e[1]):
				Sfx.play("dash", zv[e[1]].node.position)
				fx.burst(zv[e[1]].node.position, -PI / 2, 10, Color("7be0ff"), 120.0)
			hud.feed("Kẻ Tha Đồ lao vào ống!", UI.HOT)
		"dive":
			dead[e[1]] = true
			if zv.has(e[1]):
				_drop_zv(e[1])
			grates[e[3]] = e[4]
			fx.burst(e[2], -PI / 2, 14, Color("98a2b0"), 110.0)
			Sfx.play("clang", e[2])
			Sfx.play("alarm", e[3], -4.0)
			hud.feed("Nó sắp ló ra ở ống đang nháy đèn", Color("7be0ff"))
		"note":
			hud.feed("%s tìm thấy %s" % [nm(e[1]), "mảnh giấy ghi mã" if e[3] == 1 else "nửa mã thứ %d" % (e[2] + 1)], UI.GREEN)
			Sfx.play("pickup")
		"rush":
			fx.ring(e[1], 120.0, UI.RED, 0.9)
			hud.feed("Cả bầy đang ùa ra từ một phía!", UI.RED)
			Sfx.play("roar", e[1], -3.0, 0.2)
		"echain":
			if elites.has(e[1]):
				elites[e[1]].throw_chain(e[2], e[3])
				Sfx.play("rush", elites[e[1]].position)
		"ehook":
			if elites.has(e[1]) and actors.has(e[2]):
				elites[e[1]].prey = actors[e[2]]
				Sfx.play("clang", actors[e[2]].position)
			if e[2] == Net.my_slot:
				hooked = e[1]
				roll_t = 0.0
				puzzle = null
				shake = 6.0
				hud.pain = 0.6
			else:
				hud.feed(("%s bị rễ kéo đi! Bắn vào sợi rễ" if swamp else "%s bị móc xích! Bắn vào dây xích") % nm(e[2]), UI.RED)
		"eloose":
			if elites.has(e[1]):
				elites[e[1]].prey = null
			if e[2] == Net.my_slot:
				hooked = -1
		"ecut":
			fx.burst(e[1], -PI / 2, 12, Color("d8dde4"), 140.0)
			hud.feed("Xích đứt!", UI.GREEN)
			Sfx.play("break", e[1])
		"ehowl":
			hud.feed("Kẻ Bọc Giáp đang gầm: bắn vào lưng để ngắt!", UI.HOT)
			fx.ring(e[2], Tuning.HOWL_RADIUS, UI.RED, Tuning.HOWL_TIME)
			Sfx.play("roar", e[2])
		"ehush":
			hud.feed("Ngắt được tiếng gầm, nó choáng rồi!", UI.GREEN)
			fx.ring(e[1], 70.0, UI.GREEN, 0.6)
			Sfx.play("clang", e[1])
		"erally":
			for id: int in e[2]:
				if zv.has(id):
					zv[id].haste = Tuning.HASTE_TIME
			hud.feed("Bầy zombie phát cuồng!", UI.RED)
			Sfx.play("roar", e[1], 2.0)
		"erage":
			hud.banner("KẺ BỌC GIÁP NỔI ĐIÊN", "Giáp vẫn còn. Một lần dập nữa thôi" if e[3] else "Giáp đã vỡ, bắn chỗ nào cũng trúng")
			fx.burst(e[2], -PI / 2, 26, Color("98a1aa"), 190.0)
			shake = maxf(shake, 5.0)
			Sfx.play("break", e[2])
			Sfx.play("roar", e[2])
		"bleap":
			if boss:
				boss.leap(e[2])
				Sfx.play("rush", boss.position, 3.0)
		"bwave":
			warns.wave(e[1])
		"btired":
			hud.feed("Boss mệt lả! Bắn đi", UI.GREEN)
		"bfire":
			pools.append([e[1], Tuning.FIRE_TIME, true])
		"btel":
			warns.add(e[1], e[2], e[3], e[4], e[5] if e.size() > 5 else -1)
		"elock":
			if e.size() > 2 and swamp:
				swamp.handle(["emark", e[1], e[2]])
			warns.lock(e[1])
			if elites.has(e[1]):
				Sfx.play("tink", elites[e[1]].position, 2.0)
		"hype":
			hud.banner("KHÁN GIẢ CHÊ CHÁN", ["Mister V thả thêm một đàn", "Đàn lần này có cả quái đặc biệt", "Mister V thả một tinh anh", "Boss nổi hứng, đánh dồn hơn trong %d giây" % int(Tuning.SHOW_BOSS)][e[2] - 1])
			Sfx.play("siren", Vector2.INF, -6.0)
		"applause":
			hud.feed("Khán giả vỗ tay: +%d TF và một thùng tiếp tế" % e[1], Color("6fb7e8"))
			Sfx.play("ready")
		"gash":
			if e[1] == Net.my_slot:
				hud.toast("Chảy máu! Giữ %s đứng yên để băng" % Settings.key_name("use"))
			else:
				hud.feed("%s bị xé thịt, đang chảy máu" % nm(e[1]), UI.RED)
			if actors.has(e[1]):
				fx.burst(actors[e[1]].position, randf() * TAU, 16, Color("a01822"), 120.0)
		"bound":
			hud.feed("%s đã cầm máu" % nm(e[1]) if e[1] == e[2] else "%s băng bó cho %s" % [nm(e[2]), nm(e[1])], UI.GREEN)
			Sfx.play("revive", Vector2.INF, -6.0)
		"ztink":
			fx.burst(e[2], e[3] + PI, 4, Color("d8a050"), 80.0)
			Sfx.play("tink", e[2], -8.0)
		"zhowl":
			if zv.has(e[1]):
				Sfx.play("howler", e[2], 0.0, 0.08)
				fx.ring(e[2], Tuning.HOWLER_R, UI.RED, Tuning.Z_WINDUP[9])
		"zhush":
			if zv.has(e[1]):
				fx.ring(zv[e[1]].node.position, 40.0, UI.GREEN, 0.4)
				Sfx.play("hit", zv[e[1]].node.position)
		"zrally":
			if e[2] > 0:
				hud.feed("Kẻ Tru thúc bầy: %d con phát cuồng" % e[2], UI.RED)
		"fitted":
			if e[1] == Net.my_slot:
				hud.toast("Đã lắp %s vào %s" % [Tuning.PARTS_TEXT[e[3]].to_lower(), Tuning.GUNS[e[2]]])
				Sfx.play("upgrade")
		"nag":
			nags.append([e[1], Tuning.NAG_WARN + 0.8])
			warns.add(7, e[1], Vector2(17, 0), Tuning.NAG_WARN)
			fx.burst(e[1], -PI / 2, 8, Color("7b838d"), 80.0)
			Sfx.play("break", e[1], -3.0)
		"bclear":
			warns.clear_body()
		"bcharge":
			warns.clear_body()
			if boss:
				Sfx.play("rush", boss.position, 4.0)
		"bslam":
			if boss:
				boss.slam()
			_quake(e[1], e[2])
		"bpuke":
			for x: Array in e[2]:
				fx.globs.append([e[1] + Vector2(0, -34), x[0], x[1], 0.0, Color("ff8a2a")])
			Sfx.play("burn", e[1], 4.0)
			Sfx.play("rush", e[1])
		"brain":
			hud.feed("Mưa than hồng! Tản ra, đừng đứng chụm", UI.RED)
			Sfx.play("alarm", Vector2.INF, -3.0)
		"bcoal":
			fx.glow(e[1], Color("ff9040"), e[2] / 30.0, 0.4, 2.0)
			fx.burst(e[1], -PI / 2, 14, Color("ffb050"), 150.0)
			fx.smoke(e[1], 4, e[2] * 0.6, Color(0.2, 0.16, 0.15), e[2] * 0.4)
			fx.ring(e[1], e[2], Color("ff7a2a"), 0.35)
			Sfx.play("boom", e[1], -9.0, 0.2)
			shake = maxf(shake, 3.0 * (1.0 - minf(1.0, pos.distance_to(e[1]) / 260.0)))
		"brock":
			_quake(e[1], Tuning.BOSS_ROCK_RADIUS)
		"bcrash":
			_quake(e[1], 40.0)
			hud.feed("Boss đâm sầm và choáng!", UI.GREEN)
		"bopen":
			warns.clear_body()
			fx.burst(e[1], -PI / 2, 26, Color("98a1aa"), 190.0)
			fx.ring(e[1], 70.0, Color("ffb03c"))
			shake = 7.0
			Sfx.play("break")
			hud.banner("LỘ LÕI!", "Bắn vào lõi ngay")
		"broar":
			Sfx.play("roar")
			shake = maxf(shake, 4.0)
		"bstage":
			if e[1] == 2:
				hud.banner("CỘT ĐIỆN HỎNG HẲN", "Phải dùng thứ khác để đập vỡ giáp")
			else:
				hud.banner("BOSS HÓA ĐIÊN", "Giáp vỡ hoàn toàn. Bắn vào lõi!" if e[2] < 0.6 else "Nó còn rất nhiều máu. Cẩn thận!")
		"bdead":
			warns.list.clear()
			if boss:
				boss.queue_free()
				boss = null
			for k in 5:
				fx.boom(e[1] + Vector2(randf_range(-26, 26), randf_range(-14, 14)))
			gore.chunks(e[1], 34, true)
			fx.ring(e[1], 520.0, Color("ffb03c"), 1.1)
			_clear_zombies(Color("ffb03c"))
			shake = 10.0
			Sfx.play("break")
			Sfx.play("sweep")
		"phoenix":
			Dev.say("phoenix %d" % e[1])
			Sfx.play("phoenix")
			hud.feed("%s hồi sinh nhờ Phoenix Core" % nm(e[1]), UI.HOT)
			if actors.has(e[1]):
				var at: Vector2 = actors[e[1]].position
				fx.ring(at, 90.0, Color("ff9a4a"))
				fx.burst(at, -PI / 2, 24, Color("ffb03c"), 150.0)
		"nosave":
			hud.feed("Không ghi được file lưu", UI.RED)
		"boost":
			var who: Actor = actors.get(e[1])
			if who:
				Dev.say("boost %d" % e[1])
				Sfx.play("rage" if who.chr == Skills.BUCKER else "dash", who.position)
		"guard":
			if e[1] == Net.my_slot:
				hud.toast("Bất khuất!")
		"reflex":
			if e[1] == Net.my_slot:
				stamina = minf(max_stamina(), stamina + Tuning.REFLEX_STAMINA)
				hud.toast("Phản xạ!")
				Sfx.play("reflex")
		"hurt", "down":
			if actors.has(e[1]):
				actors[e[1]].hurt()
				fx.burst(actors[e[1]].position, randf() * TAU, 6, Color("c0313c"))
				Sfx.voice(actors[e[1]].chr, actors[e[1]].position, e[0] == "down")
			if e[1] == Net.my_slot:
				shake = 5.0
				hud.pain = 1.0
			if e[0] == "down":
				Dev.say("down %d" % e[1])
				hud.feed("%s bị hạ gục" % nm(e[1]), UI.RED)
		"revive":
			Dev.say("revive %d by %d" % [e[1], e[2]])
			Sfx.play("revive")
			hud.feed("%s tự sơ cứu" % nm(e[1]) if e[1] == e[2] else "%s đã cứu %s" % [nm(e[2]), nm(e[1])], UI.GREEN)
		"out":
			Dev.say("out %d" % e[1])
			hud.feed("%s bị loại cho tới hết tầng này" % nm(e[1]), UI.RED)
		"place":
			if e[1] == Net.my_slot:
				pos = e[2]
				epoch = e[3]
				if e.size() < 5:
					mag = full()
				cam.position = pos
			if e.size() < 5:  # bị cửa sập đẩy ra thì không phải là trở lại
				hud.feed("%s đã trở lại" % nm(e[1]), UI.GREEN)
		"mend":
			hud.feed("%s dùng Medkit: +%d HP" % [nm(e[1]), e[2]], UI.GREEN)
			if e[1] == Net.my_slot:
				_healed_t = 99.0  # nhả phím rồi mới dùng tiếp
				_heal_on = false
				Sfx.play("revive")
		"phase":
			phase = e[1]
			round_no = e[2]
			stats = e[3]
			Sfx.mood("battle" if phase == Sim.PLAY else "calm")
			Dev.say("phase %d round %d %s" % [phase, round_no, Net.sim.toll() if Net.sim else ""])
			match phase:
				Sim.PLAY:
					_announce()
				Sim.LOST:
					hud.banner("THUYỀN CHÌM RỒI" if swamp else "MÁY PHÁT ĐIỆN BỊ PHÁ", "Về phòng nghỉ, đầy máu, mua lại đồ rồi thử lại")
					fx.boom(arena.gen_at)
					shake = 8.0
					Sfx.play("genlost")
				Sim.CLEAR:
					hud.banner("%s ĐÃ XONG" % Tuning.spot(round_no).to_upper(), "Bù thêm đạn, hồi %d HP. Mọi người cùng %s" % [Tuning.REST_HEAL, "tới cửa lớn" if swamp else "lên thang máy"])
					if Net.is_host():
						hud.feed("Đã lưu tiến trình", UI.DIM)
					Sfx.play("clear")
				Sim.WIPE:
					Net.my_vote = diff  # phiếu bắt đầu lại từ mức đang chơi
					Sfx.play("lose")
				Sim.WIN:
					Sfx.play("clear")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_wheel = true
	if hud.menu_open or hud.shop or story or phase > Sim.REST:
		return
	if e.is_action_pressed("shop") and phase == Sim.REST:
		hud.open_shop()
	elif e.is_action_pressed("bag") and puzzle == null:
		get_viewport().set_input_as_handled()
		hud.open_shop(ShopPanel.BAG)

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo():
		return
	var k: int = (e as InputEventKey).physical_keycode
	if puzzle:
		if k >= KEY_1 and k <= KEY_9:
			puzzle.key(k - KEY_0)
		elif k >= KEY_KP_1 and k <= KEY_KP_9:
			puzzle.key(k - KEY_KP_0)
		elif k == KEY_BACKSPACE:
			puzzle.erase()
	match k:
		KEY_ENTER, KEY_KP_ENTER:
			hud.talk.skip()
		KEY_ESCAPE:
			hud.toggle_menu()
		KEY_F3:
			hud.show_debug = not hud.show_debug
		KEY_F9:
			if Net.is_host() and Net.sim:
				Net.sim.stress(100)
		KEY_F11:
			Settings.put("fullscreen", not Settings.v.fullscreen)

var _pt := 0.0
var _pn := 0
var _pmax := 0.0
func _perf(dt: float) -> void:
	if not Dev.has("log"):
		return
	_pt += dt
	_pn += 1
	_pmax = maxf(_pmax, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if _pt >= 5.0:
		Dev.say("perf zombies=%d gen=%d process_max=%.1fms fps=%d ping=%d sim=%.2fms out=%.0fKB/s" % [zv.size(), Net.sim.gen.hp if Net.sim and Net.sim.gen else 0.0, _pmax, Engine.get_frames_per_second(), Net.ping_ms(), Net.sim.step_ms if Net.sim else 0.0, hud._kbs])
		Dev.say("legacy rp=%d %s lab=%s xp=%s hp=%s" % [Net.legacy.rp, Net.legacy.prints, Net.legacy.lab, Net.legacy.who.map(func(d: Dictionary) -> int: return d.get("xp", -1)), actors.values().map(func(a: Actor) -> int: return a.max_hp)])
		Dev.say("gear %d %s pend=%d %s" % [Net.my_slot, Items.brief(guns, mags, my_bag().bag), pend.size(), " ".join(Net.sim.ps.map(func(p: Sim.P) -> String: return "| %d %s" % [p.slot, Items.brief(p.guns, p.mags, p.bag)])) if Net.sim else ""])
		if swamp:
			Dev.say("swamp aux=%s me=%s hp=%d tox=%.2f goal=%s use=%s zs=%d mini=%s near=%.0f" % [Array(aux), pos.round(), mine().hp, mine().tox, bot.goal.round() if bot else Vector2.ZERO, use_target(), zv.size(), "%d:%d" % [puzzle.kind, puzzle.typed + puzzle.linked] if puzzle else "-", zv.values().reduce(func(m: float, v: ZV) -> float: return minf(m, v.node.position.distance_to(pos)), 999.0)])
		if Net.sim and Net.sim.zs.size() in [1, 2]:
			Dev.say("last %s me=%s" % [Net.sim.zs.map(func(z: Sim.Z) -> String: return "#%d k%d hp%d st%d %s stun%.1f" % [z.id, z.kind, z.hp, z.state, z.pos.round(), z.stun]), pos.round()])
		if Net.sim and Net.sim.elites.size() > 0:
			Dev.say("elites %s me=%s safe=%.2f" % [Net.sim.elites.map(func(e: Elite) -> String: return "%d hp=%d st=%d t=%.1f %s" % [e.id, e.hp, e.state, e.t, e.pos]), pos, safe_k])
		_pt = 0.0
		_pmax = 0.0

## Mắt zombie sáng lên ở tầng tối, để không bị cắn từ chỗ không nhìn thấy gì.
class Eyes extends Node2D:
	var game: Game
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		set_process(game.arena.dark)
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if not game.arena.dark:
			return
		for v: ZV in game.zv.values():
			if v.state == Sim.RISE:
				continue
			var c := Color("d8f25a") if v.kind == 2 else Color("ff5a3a")
			var x := -5.0 if v.node.flip_h else 1.0
			var y := -11.0 if v.kind == 2 else -16.0
			draw_rect(Rect2(v.node.position + Vector2(x, y), Vector2(1.5, 1.5)), Color(c, 0.8))
			draw_rect(Rect2(v.node.position + Vector2(x + 3.0, y), Vector2(1.5, 1.5)), Color(c, 0.8))


## Bụi và sương mỏng trôi trong ánh đèn. Chịu ánh sáng của tầng nên chỉ thấy rõ ở chỗ có đèn.
class Mist extends Node2D:
	var pos := Vector2.ZERO
	var warm := false
	var green := false
	var _t := 0.0
	var _dust: Array = []
	func _ready() -> void:
		texture_filter = TEXTURE_FILTER_LINEAR
		for i in 46:
			_dust.append([Vector2(randf() * 700.0, randf() * 420.0), randf_range(4.0, 14.0), randf() * TAU, randf_range(0.5, 1.1)])
	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()
	func _draw() -> void:
		if DisplayServer.get_name() == "headless":
			return
		var tex := Art.tex("puff", true)
		var c := Color("9fb58a") if green else Color("b49a88") if warm else Color("93a2bd")
		var org := pos - Vector2(350, 210)
		for i in 14:   # khối sương lớn, rất nhạt
			var p := Vector2(fposmod(i * 197.0 + _t * (5.0 + i % 4 * 2.0) - org.x, 860.0) - 80.0, fposmod(i * 131.0 + sin(_t * 0.2 + i) * 12.0 - org.y, 520.0) - 50.0) + org
			var z := 130.0 + 40.0 * (i % 3)
			draw_texture_rect_region(tex, Rect2(p - Vector2(z, z * 0.6) * 0.5, Vector2(z, z * 0.6)), Rect2(i % 4 * 20, 0, 20, 20), Color(c, 0.10))
		for d: Array in _dust:
			var q := Vector2(fposmod(d[0].x + _t * d[1] - org.x, 700.0), fposmod(d[0].y + sin(_t * 0.5 + d[2]) * 16.0 - _t * 3.0 - org.y, 420.0)) + org
			draw_rect(Rect2(q, Vector2(d[3], d[3])), Color(c.lightened(0.4), 0.25 + 0.2 * sin(_t * 1.7 + d[2])))
