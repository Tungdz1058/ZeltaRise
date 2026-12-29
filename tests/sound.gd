extends Node
## Nhạc theo khu vực, nhạc riêng trong thư mục nhac, tiếng thay đạn. Chạy: godot --headless --path . res://tests/sound.tscn
var bad := 0
var n := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
	print(("ĐẠT   " if c else "HỎNG  ") + what)

func hear() -> Array:   # các lớp nhạc đang phát to
	for i in 40:
		Sfx._process(0.1)
	var o := []
	for k: String in Sfx._music:
		if Sfx._vol[k] > 0.5 and not k.begins_with("amb"):
			o.append(k)
	return o

func _ready() -> void:
	var dir := ProjectSettings.globalize_path("user://test_nhac")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	Dev.a["nhac"] = dir
	ok(Sfx.own_music().is_empty(), "Thư mục nhac trống thì dùng nhạc của game")
	ok(Sfx._bank.values().all(func(s: AudioStream) -> bool: return s != null), "Mọi tiếng động đều nạp được")
	Sfx.place(-1)
	Sfx.mood("calm")
	ok(hear() == ["menu"], "Màn hình chính phát nhạc menu")
	Sfx.place(2)
	ok(hear() == ["calm"], "Phòng nghỉ phát nhạc nghỉ")
	Sfx.mood("battle")
	Sfx.heat = 0.0
	ok(hear() == ["factory_a"], "Nhà máy, quái ít: một lớp nhạc")
	Sfx.heat = 1.0
	ok(hear() == ["factory_a", "factory_b", "factory_c"], "Nhà máy, bị vây: đủ ba lớp")
	Sfx.place(7)
	Sfx.heat = 1.0
	ok(hear() == ["swamp_a", "swamp_b", "swamp_c"], "Đầm lầy có nhạc riêng")
	ok(Sfx._vol.amb2 == 1.0 and Sfx._vol.amb1 == 0.0, "Đầm lầy có tiếng nền riêng")
	Sfx.place(5)
	ok(hear() == ["boss"], "Tầng Boss phát nhạc Boss")
	# Nhạc riêng
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://assets/sfx/siren.wav"), dir.path_join("dam_lay.wav"))
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://assets/music/calm.ogg"), dir.path_join("boss.ogg"))
	FileAccess.open(dir.path_join("menu.mp3"), FileAccess.WRITE).store_string("không phải nhạc")
	var got := Sfx.own_music()
	ok("dam_lay" in got and "boss" in got, "Đọc được file wav và ogg trong thư mục nhac")
	ok(not "menu" in got, "File hỏng thì bỏ qua, vẫn dùng nhạc của game")
	ok(hear() == ["own_boss"], "Nhạc riêng thay nhạc Boss")
	Sfx.place(8)
	Sfx.heat = 1.0
	ok(hear() == ["own_swamp"], "Nhạc riêng thay cả ba lớp nhạc đầm lầy")
	Sfx.place(3)
	Sfx.heat = 1.0
	ok(hear().size() == 3, "Nhà máy không có file riêng thì vẫn nhạc của game")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	Sfx.own_music()
	Sfx.place(8)
	Sfx.heat = 1.0
	ok(hear() == ["swamp_a", "swamp_b", "swamp_c"], "Xóa file rồi đọc lại thì về nhạc của game")
	# Các bản thay phiên
	var last := -1
	var same := false
	for i in 30:
		Sfx._last.erase("shot")
		Sfx.play("shot")
		same = same or Sfx._turn.shot == last
		last = Sfx._turn.shot
	ok(not same, "Tiếng súng không lặp lại bản vừa phát")
	for i in 4:
		Sfx.voice(i, Sfx.ear)
		Sfx.voice(i, Sfx.ear, true)
	Sfx.load_gun(0)
	ok(Sfx._load.stream == Sfx._bank.reload, "Súng trường có tiếng thay băng đạn")
	Sfx.load_stop()
	ok(not Sfx._load.playing, "Bị ngắt thì thôi tiếng thay đạn")
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(1 if bad else 0)
