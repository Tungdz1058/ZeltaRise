extends Node
## Ngồi, nhảy, tiếng bước chân. Chạy: godot --headless --path . res://tests/stance.tscn
var bad := 0
var n := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
	print(("ĐẠT   " if c else "HỎNG  ") + what)

func hold(k: Key, on: bool, ctrl := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = on
	e.ctrl_pressed = ctrl
	Input.parse_input_event(e)

func secs(t: float) -> void:
	await get_tree().create_timer(t).timeout

func tap(k: Key) -> void:
	hold(k, true)
	await get_tree().process_frame
	await get_tree().process_frame
	hold(k, false)

func _ready() -> void:
	# file cài đặt của bản 3D 1.0: né còn ở Space, chưa có nhảy và ngồi
	Settings.path = "user://test_stance.cfg"
	var c := ConfigFile.new()
	for a: String in Settings.KEYS:
		if not a in ["jump", "sit"]:
			c.set_value("keys", a, Settings.KEYS[a])
	c.set_value("keys", "dodge", "k%d" % KEY_SPACE)
	c.save(Settings.path)
	Settings.read()
	ok(Settings.key_name("jump") == "Space" and Settings.keys.dodge == "k%d" % KEY_SHIFT and Settings.keys.sit == "k%d" % KEY_CTRL, "Cài đặt cũ: Space thành nhảy, né sang Shift, ngồi là Ctrl")
	c.set_value("keys", "dodge", "k%d" % KEY_X)
	c.set_value("keys", "torch", "k%d" % KEY_CTRL)
	c.save(Settings.path)
	Settings.read()
	ok(Settings.keys.dodge == "k%d" % KEY_X and Settings.keys.torch == "k%d" % KEY_CTRL and Settings.keys.sit == "k%d" % KEY_C, "Người chơi đã tự đổi phím thì giữ nguyên, ngồi lấy phím còn trống")
	Settings.reset(["keys", "sit_toggle", "foot"])
	Net.my_char = 0
	Net.saving = false
	Net.tales = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await secs(0.1)
	Net.host(true)
	Net.legacy = Legacy.new()
	await secs(0.3)
	var g: Game = main._view
	var p := Net.sim.ps[0]
	var start := g.pos
	# nhảy
	var full_ := g.stamina
	await tap(KEY_SPACE)
	var top := 0.0
	var flew := false
	var t := 0.0
	while t < 1.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		top = maxf(top, g.air)
		flew = flew or p.flags & Sim.F_AIR != 0
	ok(top > 0.6 and top < 0.95, "Space: nhảy cao %.2f mét" % top)
	ok(flew and not p.flags & Sim.F_AIR and g.air == 0.0, "Host biết lúc nào đang bay, rơi xuống thì thôi")
	ok(g.roll_t <= 0.0 and g.pos.distance_to(start) < 6.0, "Space không còn né")
	await tap(KEY_SPACE)
	ok(g.stamina < full_, "Nhảy tốn thể lực")
	await secs(1.0)
	# né
	await tap(KEY_SHIFT)
	ok(g.roll_t > 0.0, "Shift: né")
	await secs(1.0)
	# ngồi
	var tall := g.high()
	var wide := g.spread()
	hold(KEY_CTRL, true, true)
	await secs(0.4)
	ok(g.sit_k == 1.0 and p.flags & Sim.F_SIT != 0 and tall - g.high() > 0.5, "Giữ Ctrl: ngồi, mắt thấp xuống %.2f mét" % (tall - g.high()))
	ok(g.spread() < wide, "Ngồi thì bắn chụm hơn")
	hold(KEY_W, true, true)
	await secs(0.35)
	var slow := g.vel.length()
	ok(slow > 20.0, "Giữ Ctrl vẫn đi được")
	hold(KEY_CTRL, false)
	await secs(0.45)
	ok(g.sit_k == 0.0 and g.vel.length() > slow * 1.6, "Thả Ctrl: đứng dậy, chạy nhanh lại (%.0f so với %.0f)" % [g.vel.length(), slow])
	hold(KEY_W, false)
	await secs(0.2)
	Settings.put("sit_toggle", true)
	await tap(KEY_CTRL)
	await secs(0.4)
	ok(g.sit_k == 1.0, "Chế độ bấm một lần: bấm thì ngồi")
	await tap(KEY_SPACE)
	await secs(0.2)
	ok(g.jumping and not p.flags & Sim.F_SIT, "Đang ngồi mà nhảy thì đứng dậy nhảy luôn")
	await secs(1.0)
	ok(g.sit_k == 0.0, "Nhảy xong vẫn đứng")
	Settings.put("sit_toggle", false)
	# gói tin
	var b := Sim.pack_state(Vector2(100, 100), 1.0, Sim.F_MOVE | Sim.F_SIT | Sim.F_AIR, p.epoch, [30, 5], 1, 37)
	p.gv = 37
	p.guns[1] = Items.SHOTGUN
	Net.sim.player_state(0, b)
	ok(p.flags == Sim.F_MOVE | Sim.F_SIT | Sim.F_AIR and p.gi == 1 and p.mags[1] == 5, "Gói tin mang đủ ngồi, đang bay, súng đang cầm")
	# sóng sát đất của Boss
	var s := Net.sim
	s.phase = Sim.PLAY
	s.tale = Tale.new()
	var br := Brute.new(1, p.pos)
	for air: bool in [false, true]:
		p.hp = p.max_hp
		p.flags = Sim.F_AIR if air else 0
		br.waves = [[p.pos + Vector2(40, 0), 24.0, {}]]
		for i in 90:
			br._ripple(s, 1.0 / 60.0)
		ok((p.hp == p.max_hp) == air, "Sóng của Boss: %s" % ("nhảy thì không dính" if air else "đứng yên thì dính"))
	# độ cao đường đạn
	p.flags = 0
	p.heat = 0.0
	s.bs.clear()
	s.shoot(0, p.pos, 0.0, p.guns[0], 0.0, 1.02)
	ok(s.bs.size() > 0 and absf(s.bs[0].h - 1.02) < 0.05, "Ngồi thì đạn bay ra thấp hơn")
	# tiếng chân
	var mid := Sfx.foot(-20.0)
	Settings.put("foot", 0)
	var none := Sfx.foot(-20.0)
	Settings.put("foot", 100)
	ok(is_equal_approx(mid, -20.0) and none < -90.0 and Sfx.foot(-20.0) > mid, "Thanh tiếng bước chân: 0 tắt hẳn, 60 vừa, 100 to")
	Settings.reset(["foot"])
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(1 if bad else 0)
