extends Node
## Bấm phím thật trong một trận chơi đơn. Chạy: godot --headless --path . res://tests/ui.tscn
var bad := 0
var n := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
	print(("ĐẠT   " if c else "HỎNG  ") + what)

func wait(k := 4) -> void:
	for i in k:
		await get_tree().process_frame

func press(k: Key) -> void:
	for d: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = d
		Input.parse_input_event(e)
		await wait(3)

func _ready() -> void:
	Settings.path = "user://test_ui.cfg"
	Settings.reset(["keys", "use_toggle"])
	Net.my_char = 0
	Net.saving = false
	Net.tales = false
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait()
	Net.host(true)
	Net.legacy = Legacy.new()  # không dùng tiến trình thật trên máy
	Net.legacy.prints.fill(1)
	Net.legacy.gift = true
	Net.legacy.seat(0, Net.sim.ps[0].id, "T")
	await wait(10)
	var g: Game = main._view
	ok(g.phase == Sim.REST and g.arena.floor_no == 0, "Chơi mới thì ở phòng nghỉ")
	await press(KEY_B)
	ok(g.hud.shop != null, "Bấm B mở xưởng")
	await press(KEY_B)
	ok(g.hud.shop == null, "Bấm B lần nữa đóng xưởng")
	await get_tree().create_timer(0.3).timeout
	g.pos = g.arena.spots_of(Arena.CRAFT)[0] + Vector2(0, 16)
	await wait()
	await press(KEY_E)
	ok(g.hud.shop != null, "Bấm E ở bàn chế tạo mở xưởng")
	await press(KEY_E)
	ok(g.hud.shop == null, "Bấm E lần nữa đóng xưởng, không mở lại")
	g.pos = g.arena.lift.get_center()
	await get_tree().create_timer(Tuning.LIFT_TIME + 0.8).timeout
	g = main._view
	Net.sim.job.plain = false
	Net.sim.job.ambush.clear()
	ok(g.phase == Sim.PLAY and g.round_no == 1 and g.arena.floor_no == 1, "Đứng trong thang máy thì tới tầng 1")
	Net.sim.to_spawn = 5
	Net.sim._spawn_t = 9999.0
	ok(g is Game and g.mine() != null, "Vào trận chơi đơn")
	await press(KEY_Q)
	ok(g.gadgets.size() == 1, "Bấm Q dựng khiên")
	await press(KEY_ESCAPE)
	ok(g.hud.menu_open, "Esc mở menu")
	g.hud.open_settings()
	await wait()
	var p: SettingsPanel = g.hud.get_children().filter(func(c: Node) -> bool: return c is SettingsPanel)[0]
	p._wait = "skill"
	await press(KEY_F)
	ok(Settings.key_name("skill") == "F", "Đổi phím bằng cách bấm phím trong bảng cài đặt")
	p._wait = "skill"
	await press(KEY_ESCAPE)
	ok(is_instance_valid(p) and p._wait == "" and Settings.key_name("skill") == "F", "Esc khi đang chờ phím: chỉ hủy đổi phím")
	await press(KEY_ESCAPE)
	ok(not is_instance_valid(p) and g.hud.menu_open, "Esc đóng bảng cài đặt, menu vẫn mở")
	await press(KEY_ESCAPE)
	ok(not g.hud.menu_open, "Esc lần nữa đóng menu")
	Net.sim.ps[0].cd = 0.0
	await wait(30)
	await press(KEY_Q)
	ok(g.gadgets.size() == 1, "Phím cũ không còn tác dụng")
	await press(KEY_F)
	ok(g.gadgets.size() == 2, "Phím mới dùng được kỹ năng")
	Settings.put("use_toggle", true)
	Net.sim.ps[0].grace = 0.0
	Net.sim._hurt(Net.sim.ps[0], 999)
	await wait()
	await press(KEY_E)
	await get_tree().create_timer(3.4).timeout
	ok(Net.sim.ps[0].state == Sim.NORMAL, "Chế độ bấm một lần: tự dùng Medkit không cần giữ phím")
	Net.sim.to_spawn = 0
	Net.sim.zs.clear()
	Net.sim.job.call_t = 0.01
	await get_tree().create_timer(0.3).timeout
	ok(g.phase == Sim.CLEAR, "Xong tầng thì thang máy mở")
	g.pos = g.arena.lift.get_center()
	await get_tree().create_timer(Tuning.LIFT_TIME + 0.8).timeout
	g = main._view
	ok(g.phase == Sim.REST and g.round_no == 1, "Lên thang máy thì về phòng nghỉ")
	Net.sim.ps[0].pc = 90
	Net.sim.bank.dirty = true
	await press(KEY_B)
	ok(g.hud.shop != null, "Mở lại xưởng")
	var from := g.pos
	await press(KEY_D)
	ok(g.pos.distance_to(from) < 1.0, "Đang mở xưởng thì nhân vật đứng yên")
	await get_tree().create_timer(0.3).timeout
	var buy: Array = g.hud.shop.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "40 PC")
	ok(buy.size() == 1 and not buy[0].disabled, "Có nút mua Medkit")
	buy[0].pressed.emit()
	await get_tree().create_timer(0.4).timeout
	ok(Net.sim.ps[0].medkits == 1 and g.my_bank()[0] == 50, "Bấm nút thì mua được, số PC cập nhật")
	await press(KEY_B)
	ok(g.hud.shop == null, "Bấm B lần nữa đóng xưởng")
	await press(KEY_B)
	await press(KEY_ESCAPE)
	ok(g.hud.shop == null and not g.hud.menu_open, "Esc đóng xưởng, không mở menu")
	await _gear(main)
	await _legacy(main)
	await _boss_box(main)
	g = main._view
	Settings.put("hud", 140)
	await wait()
	ok(absf(g.hud._c.scale.x - 1.4) < 0.01 and absf(g.hud._c.size.x * 1.4 - 1280.0) < 2.0, "Cỡ chữ lớn không tràn màn hình")
	Settings.reset(["hud"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func hits(g: Game, text: String) -> Array:
	return g.hud.shop.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with(text) and not b.disabled)

## Bảng chế tạo, túi đồ, đổi súng bằng phím và con lăn.
func _gear(main: Node) -> void:
	var g: Game = main._view
	var p := Net.sim.ps[0]
	p.pc = 500.0
	for k in 3:
		p.bag[k] = 40
	p.stir = true
	Net.sim.bank.dirty = true
	await get_tree().create_timer(0.3).timeout
	await press(KEY_B)
	g.hud.shop.show_tab(ShopPanel.CRAFT)
	await wait(3)
	var all: Array = hits(g, "Chế tạo").filter(func(b: Button) -> bool: return b.text == "Chế tạo" and b.custom_minimum_size.x == 92)
	ok(all.size() == 10, "Đủ đồ thì mọi công thức còn chế được đều sáng (%d)" % all.size())
	all[0].pressed.emit()
	await wait(4)
	ok(g.guns == [0, 1] and g.mags == [30, Tuning.G_MAG[1]], "Bấm nút chế tạo Shotgun thì cầm được ngay")
	await press(KEY_TAB)
	ok(g.hud.shop.tab == ShopPanel.BAG, "Tab chuyển sang túi đồ")
	g.hud.shop.pick = Items.SCRAP
	await wait(3)
	var had: int = p.bag[0]
	hits(g, "Cất 10")[0].pressed.emit()
	await wait(3)
	ok(p.bag[0] == had - 10 and Net.sim.bank.store[0] == 10, "Cất nguyên liệu vào kho từ bảng túi đồ")
	g.hud.shop.show_tab(ShopPanel.STORE)
	await wait(3)
	ok(g.hud.shop._box.get_child_count() == 3, "Tab kho chung dựng được")
	await press(KEY_TAB)
	await press(KEY_TAB)
	ok(g.hud.shop == null, "Tab lần nữa thì đóng")
	await press(KEY_2)
	ok(g.gi == 1 and g.mine().gun == Items.SHOTGUN, "Phím 2 cầm khẩu thứ hai")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	get_viewport().push_input(e)
	await wait(3)
	ok(g.gi == 0, "Lăn chuột đổi súng")
	g.mags[0] = 10
	var bullets: int = p.bag[Items.AMMO] + 10
	await press(KEY_R)
	await get_tree().create_timer(2.0).timeout
	ok(g.mag == 30 and g.reserve == bullets - 30 and p.bag[Items.AMMO] == bullets - 30 and g.pend.is_empty(), "Nạp đạn: máy khách và host khớp số viên")
	p.bag[Items.SPIKE] = 1
	p.stir = true
	Net.start_game(Net.sim.snapshot_for(1), true)
	await wait(6)
	g = main._view
	p = Net.sim.ps[0]
	ok(g.guns == [0, 1] and g.my_bag().bag[Items.SPIKE] == 1, "Sang tầng mới vẫn còn súng và bẫy")
	await get_tree().create_timer(0.5).timeout
	await press(KEY_3)
	ok(g.gadgets.size() == 1 and p.bag[Items.SPIKE] == 0, "Phím 3 đặt bẫy gai")
	await press(KEY_TAB)
	ok(g.hud.shop != null and g.hud.shop.tab == ShopPanel.BAG and hits(g, "Chế tạo").is_empty(), "Trong trận chỉ mở được túi đồ")
	await press(KEY_TAB)
	p.bag[Items.SCRAP] = 200
	p.stir = true
	await wait(3)
	ok(g.burden() == 3, "Mang quá nhiều thì quá tải")
	await get_tree().create_timer(0.3).timeout
	var st := g.stamina
	await press(KEY_SPACE)
	ok(g.roll_t <= 0.0 and g.stamina >= st, "Quá tải thì không lăn được, không mất thể lực")

## Trang nghiên cứu, nhân vật và bảng phần thưởng sau Boss, bấm bằng nút thật.
func _legacy(main: Node) -> void:
	Net.start_game()
	await wait(6)
	var g: Game = main._view
	var l := Net.legacy
	l.prints.fill(0)
	l.gift = false
	l.rp = 60
	l.who[0].xp = 25
	l.push()
	await press(KEY_B)
	var s: ShopPanel = g.hud.shop
	s.show_tab(ShopPanel.CRAFT)
	await wait(3)
	ok(s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Thiếu bản vẽ").size() == 5, "Trang chế tạo ghi rõ 5 công thức còn thiếu bản vẽ")
	s.show_tab(ShopPanel.LAB)
	await wait(3)
	hits(g, "Chọn")[1].pressed.emit()
	await wait(4)
	ok(l.prints[1] == 1 and l.gift and hits(g, "Chọn").is_empty(), "Bấm chọn bản vẽ Tiểu liên miễn phí")
	hits(g, "50 RP")[0].pressed.emit()
	await wait(4)
	ok(l.lab[0] == 1 and l.rp == 10, "Bấm nghiên cứu vũ khí")
	s.show_tab(ShopPanel.HERO)
	await wait(3)
	hits(g, "Nâng")[0].pressed.emit()
	await wait(4)
	ok(g.mine().max_hp == roundi(Tuning.CHAR_HP[g.mine().chr] * 1.04), "Bấm nâng máu: thanh máu tính theo mức mới")
	await press(KEY_ESCAPE)
	Net.start_game({"next": 5}, true)
	await wait(6)
	g = main._view
	Net.sim.boss_down()
	await wait(6)
	var cards: Array = g.hud._kept.find_children("*", "Button", true, false)
	ok(cards.size() == 3, "Hạ Boss: hiện ba phần thưởng")
	var had := l.rp
	cards[0].pressed.emit()
	await wait(6)
	cards = g.hud._kept.find_children("*", "Button", true, false)
	ok(l.rp == had + Tuning.REWARD_RP[0] and cards[1].disabled and cards[2].disabled, "Bấm chọn một thì hai phần còn lại tắt")

## Chơi canh kim bằng phím thật ở hộp điện của Boss.
func _boss_box(main: Node) -> void:
	Net.start_game({"next": 5}, true)
	await wait(6)
	var g: Game = main._view
	var b := Net.sim.boss
	b.poles = [false, false]
	b.t = 99.0
	b._trickle = 999.0
	g.pos = g.arena.spots_of(Arena.POWER)[0] + Vector2(0, 16)
	await get_tree().create_timer(0.3).timeout
	await press(KEY_E)
	ok(g.puzzle != null and g.puzzle.kind == Mini.NEEDLE, "Bấm E ở hộp điện mở canh kim")
	await press(KEY_D)
	Input.action_release("right")
	await get_tree().create_timer(0.4).timeout
	for i in 900:
		if g.puzzle == null:
			await press(KEY_E)
			await get_tree().create_timer(0.3).timeout
		elif g.puzzle.inside() and g.puzzle.wait <= 0.0:
			await press(KEY_E)
		if b.poles[0]:
			break
		await get_tree().process_frame
	ok(b.poles[0] and b.poles[1], "Canh trúng thì 2 cột điện hồi lại")
	await wait(5)
	ok(g.puzzle == null, "Xong thì mini game tự đóng")
	b.stage = 2
	b.pos = g.arena.zone
	b.state = Brute.DAZED
	g.pos = g.arena.spots_of(Arena.LEVER)[0] + Vector2(0, 16)
	await get_tree().create_timer(0.3).timeout
	await press(KEY_E)
	await get_tree().create_timer(0.9).timeout
	ok(b.armor == 0.5, "Bấm E ở cần kéo thì thả container")
