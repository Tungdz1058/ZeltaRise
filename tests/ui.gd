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
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait()
	Net.host(true)
	await wait(10)
	var g: Game = main._view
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
	Settings.put("hud", 140)
	await wait()
	ok(absf(g.hud._c.scale.x - 1.4) < 0.01 and absf(g.hud._c.size.x * 1.4 - 1280.0) < 2.0, "Cỡ chữ lớn không tràn màn hình")
	Settings.reset(["hud"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)
