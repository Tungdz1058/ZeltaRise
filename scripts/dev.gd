extends Node
## Tham số dòng lệnh để thử nghiệm, viết sau dấu "--". Ví dụ:
##   --host --autostart=4 --bot        tạo phòng, đủ 4 người thì tự vào trận, máy tự chơi
##   --join=127.0.0.1 --profile=2      vào phòng bằng danh tính thứ hai trên cùng máy
var a := {}

func _enter_tree() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"

func has(k: String) -> bool:
	return a.has(k)

func num(k: String, d := 0.0) -> float:
	return float(a[k]) if a.has(k) else d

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

func _shot(t: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await RenderingServer.frame_post_draw
	say("ve %d lenh, %d vat the, %.0f MB hinh, den %d" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, get_tree().root.find_children("*", "PointLight2D", true, false).size()])
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a["shots"], t])
	RenderingServer.render_loop_enabled = false

func say(s: String) -> void:
	if has("log"):
		print("[%s] %.1f %s" % [a.get("profile", "0"), Time.get_ticks_msec() / 1000.0, s])
