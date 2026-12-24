extends Node
## Tham số dòng lệnh để thử nghiệm, viết sau dấu "--". Ví dụ:
##   --host --autostart=4 --bot        tạo phòng, đủ 4 người thì tự vào trận, máy tự chơi
##   --join=127.0.0.1 --profile=2      vào phòng bằng danh tính thứ hai trên cùng máy
var a := {}

func _enter_tree() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	for d in [["left", KEY_A, KEY_LEFT], ["right", KEY_D, KEY_RIGHT], ["up", KEY_W, KEY_UP], ["down", KEY_S, KEY_DOWN],
			["dodge", KEY_SPACE, KEY_SHIFT], ["reload", KEY_R, KEY_R], ["use", KEY_E, KEY_E]]:
		InputMap.add_action(d[0])
		for k in [d[1], d[2]]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(d[0], e)
	InputMap.add_action("shoot")
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", m)

func has(k: String) -> bool:
	return a.has(k)

func num(k: String, d := 0.0) -> float:
	return float(a[k]) if a.has(k) else d

func _ready() -> void:
	if has("quit"):
		get_tree().create_timer(num("quit")).timeout.connect(get_tree().quit)
	if has("shots"):  # --shots=/duong/dan/a --at=3,8
		for t in String(a.get("at", "5")).split(","):
			get_tree().create_timer(float(t)).timeout.connect(_shot.bind(t))

func _shot(t: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a["shots"], t])

func say(s: String) -> void:
	if has("log"):
		print("[%s] %.1f %s" % [a.get("profile", "0"), Time.get_ticks_msec() / 1000.0, s])
