extends Node
## Tham số dòng lệnh để thử nghiệm, viết sau dấu "--". Ví dụ:
##   --host --autostart=4 --bot        tạo phòng, đủ 4 người thì tự vào trận, máy tự chơi
##   --join=127.0.0.1 --profile=2      vào phòng bằng danh tính thứ hai trên cùng máy
var a := {}
var lack := false          # bản đóng gói mà thiếu file dữ liệu hình

## Bề mặt nằm ở file riêng cạnh game, để gửi được thành hai phần.
func _init() -> void:
	if not ResourceLoader.exists("res://mat/zcon_body_c.png"):
		var dir := OS.get_executable_path().get_base_dir()
		if FileAccess.file_exists(dir + "/ZeltaRise3D_du_lieu.pck"):
			ProjectSettings.load_resource_pack(dir + "/ZeltaRise3D_du_lieu.pck", false)
		lack = not ResourceLoader.exists("res://mat/zcon_body_c.png")


func _enter_tree() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if has("seed"):
		seed(int(num("seed")))

func has(k: String) -> bool:
	return a.has(k)

func num(k: String, d := 0.0) -> float:
	return float(a[k]) if a.has(k) else d

func text(k: String) -> String:
	return a.get(k, "")

func _ready() -> void:
	Engine.physics_ticks_per_second = int(60 * num("speed", 1.0))  # giữ nguyên bước 1/60 giây, không thì đạn nhảy qua zombie
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = num("speed", 1.0)  # chạy nhanh khi đo độ khó, chỉ dùng cho chơi đơn
	if has("fps"):  # chạy nhiều trận song song thì giảm khung hình
		Engine.max_fps = int(num("fps"))
	if has("quit"):
		get_tree().create_timer(num("quit")).timeout.connect(get_tree().quit)
	if has("shots"):  # --shots=/duong/dan/a --at=3,8. Chỉ vẽ ngay trước lúc chụp để chạy nhanh hơn
		RenderingServer.render_loop_enabled = false
		for t in String(a.get("at", "5")).split(","):
			get_tree().create_timer(float(t)).timeout.connect(_shot.bind(t))

## --draw=8-28,75-110: khi quay video thì chỉ vẽ trong các khoảng giây này cho nhanh.
## --draw=auto --budget=60: tự vẽ 10 giây đầu và lúc quái đông, đủ 60 giây hoặc xong tầng thì thoát.
var _on := false
var _held := 0.0      # đoạn đang quay dài bao lâu
var _calm := 0.0      # đã vắng quái bao lâu
var _used := 0.0
var _done := 0.0

func _process(_dt: float) -> void:
	if not has("draw"):
		return
	var t := Engine.get_process_frames() / 30.0
	var on := false
	if text("draw") == "auto":
		var dt := 1.0 / 30.0
		_calm = 0.0 if Sfx.heat > num("hot", 0.3) else _calm + dt
		on = t < 11.0 or _calm < 0.1 or _on and (_held < 9.0 or _calm < 2.5)
		_done = _done + dt if t > 15.0 and Sfx._mood == "calm" else 0.0
		on = on or _done > 0.0
		_held = _held + dt if on and _on else 0.0
		_used += dt if on else 0.0
		if _used > num("budget", 60.0) or _done > 2.5:
			say("cut off")
			get_tree().quit()
	else:
		for k in text("draw").split(","):
			on = on or t >= float(k.get_slice("-", 0)) - 0.3 and t <= float(k.get_slice("-", 1)) + 0.1
	if on != _on:
		say("cut %s" % ("on" if on else "off"))
	_on = on
	RenderingServer.render_loop_enabled = on

func _shot(t: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in int(num("fr", 6)):
		var t0 := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		say("khung %d ms, tam giac %dk" % [Time.get_ticks_msec() - t0, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	say("ve %d lenh, %d vat the, %.0f MB hinh, den %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, get_tree().root.find_children("*", "PointLight2D", true, false).size()])
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a["shots"], t])
	RenderingServer.render_loop_enabled = false

func say(s: String) -> void:
	if has("log"):
		print("[%s] %.1f %s" % [a.get("profile", "0"), (Engine.get_process_frames() / 30.0 if has("draw") else Time.get_ticks_msec() / 1000.0), s])
