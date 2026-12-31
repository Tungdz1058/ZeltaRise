class_name SettingsPanel
extends Control
## Bảng cài đặt, dùng chung cho menu chính và trong trận.
signal closed
const TABS := ["Âm thanh", "Điều khiển", "Hình ảnh", "Trợ giúp"]
const GROUPS := [["master", "music", "sfx", "foot"], ["sens", "keys"], ["gfx", "autog", "dyn", "fullscreen", "vsync", "fps", "bright", "shadow", "fov", "gore", "hud", "shake", "bob"], ["use_toggle", "sit_toggle", "mc", "replay", "cross_color", "cross_size"]]
var _tab := 0
var _wait := ""      # việc đang chờ bấm phím
var _body: VBoxContainer
var _tabs: HBoxContainer
var _msg: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(UI.BG, 0.9)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cc)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(UI.BG, UI.LINE, 3, 24))
	cc.add_child(frame)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(720, 0)
	v.add_theme_constant_override("separation", 14)
	frame.add_child(v)
	v.add_child(UI.label("Cài đặt", 34, UI.HOT))
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	v.add_child(_tabs)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = SIZE_EXPAND_FILL
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 430
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_theme_constant_override("separation", 6)
	sc.add_child(_body)
	v.add_child(sc)
	_msg = UI.label(" ", 16, UI.HOT)
	v.add_child(_msg)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var r := UI.button("Khôi phục mặc định trang này")
	r.pressed.connect(func() -> void:
		Settings.reset(GROUPS[_tab])
		_show("Đã khôi phục mặc định cho trang %s." % TABS[_tab]))
	row.add_child(r)
	var ok := UI.button("Xong", true)
	ok.size_flags_horizontal = SIZE_EXPAND_FILL
	ok.pressed.connect(close)
	row.add_child(ok)
	_tab = clampi(int(Dev.num("tab")), 0, 3)
	_show()

func close() -> void:
	closed.emit()
	queue_free()

func _input(e: InputEvent) -> void:
	if _wait == "":
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close()
		return
	if not (e is InputEventKey or e is InputEventMouseButton) or not e.is_pressed() or e.is_echo():
		return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.keycode == KEY_ESCAPE:
		_wait = ""
		return _show("Đã hủy đổi phím.")
	var code := Settings.code_of(e)
	if code == "":
		_msg.text = "Phím này game đang dùng riêng. Hãy chọn phím khác."
		return
	var a := _wait
	_wait = ""
	var other := Settings.rebind(a, code)
	if other != "":
		_show("%s đang dùng cho \"%s\", nên \"%s\" chuyển sang %s." % [Settings.name_of(code), Settings.ACTIONS[other], Settings.ACTIONS[other], Settings.key_name(other)])
	else:
		_show("Đã gán %s cho \"%s\"." % [Settings.name_of(code), Settings.ACTIONS[a]])

func _show(msg := " ") -> void:
	_msg.text = msg
	for c in _tabs.get_children() + _body.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	for i in TABS.size():
		var b := UI.button(TABS[i], i == _tab)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_tab = i
			_wait = ""
			_show())
		_tabs.add_child(b)
	match _tab:
		0:
			_slider("Âm lượng tổng", "master", 0, 100, 5)
			_slider("Nhạc nền", "music", 0, 100, 5)
			_slider("Hiệu ứng", "sfx", 0, 100, 5, func() -> void: Sfx.play("shot"))
			_slider("Tiếng bước chân", "foot", 0, 100, 5, func() -> void: Sfx.play("step", Vector2.INF, Sfx.foot(-14.0)))
			_own_music()
		1:
			_slider("Độ nhạy chuột", "sens", 20, 300, 5)
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 24)
			g.add_theme_constant_override("v_separation", 6)
			_body.add_child(g)
			for a: String in Settings.ACTIONS:
				var h := HBoxContainer.new()
				h.size_flags_horizontal = SIZE_EXPAND_FILL
				var l := UI.label(Settings.ACTIONS[a], 18)
				l.size_flags_horizontal = SIZE_EXPAND_FILL
				h.add_child(l)
				var b := UI.button("Bấm phím..." if _wait == a else Settings.key_name(a), _wait == a)
				b.custom_minimum_size = Vector2(160, 36)
				b.pressed.connect(func() -> void:
					_wait = a
					_show("Bấm phím hoặc nút chuột cho \"%s\". Esc để hủy." % Settings.ACTIONS[a]))
				h.add_child(b)
				g.add_child(h)
			_note("Phím mũi tên vẫn dùng được để đi, C để ngồi. Con lăn chuột đổi súng.")
		2:
			_choice("Đồ họa", "gfx", [["Thấp", 0], ["Vừa", 1], ["Cao", 2], ["Rất cao", 3]])
			_choice("Tự hạ đồ họa khi giật", "autog", [["Tắt", false], ["Bật", true]])
			_choice("Độ phân giải tự chỉnh theo máy", "dyn", [["Tắt", false], ["Bật", true]])
			_choice("Toàn màn hình (F11)", "fullscreen", [["Tắt", false], ["Bật", true]])
			_choice("V-Sync", "vsync", [["Tắt", false], ["Bật", true]])
			_choice("Giới hạn FPS", "fps", [["60", 60], ["120", 120], ["165", 165], ["240", 240], ["Không", 0]])
			_slider("Độ sáng trong trận", "bright", 70, 160, 5)
			_choice("Mức máu me", "gore", [["Tắt", 0], ["Vừa", 1], ["Đầy đủ", 2]])
			_choice("Bóng đổ của đèn", "shadow", [["Tắt (máy yếu)", false], ["Bật", true]])
			_choice("Cỡ chữ trong trận", "hud", [["Nhỏ", 85], ["Vừa", 100], ["Lớn", 120], ["Rất lớn", 140]])
			_slider("Góc nhìn rộng", "fov", 65, 100, 1)
			_slider("Rung màn hình", "shake", 0, 100, 10)
			_slider("Nhún khi đi", "bob", 0, 100, 10)
		3:
			_choice("Cứu đồng đội", "use_toggle", [["Giữ phím", false], ["Bấm một lần", true]])
			_choice("Ngồi", "sit_toggle", [["Giữ phím", false], ["Bấm một lần", true]])
			_choice("Lời thoại trong trận", "mc", [["Hiện", true], ["Tắt", false]])
			_choice("Cảnh truyện (host)", "replay", [["Chỉ lần đầu", false], ["Mỗi lần chơi", true]])
			_choice("Màu tâm ngắm", "cross_color", [["Kem", 0], ["Lục", 1], ["Lam", 2], ["Hồng", 3], ["Vàng", 4]])
			_choice("Cỡ tâm ngắm", "cross_size", [["Nhỏ", 70], ["Vừa", 100], ["Lớn", 150], ["Rất lớn", 200]])
			_note("Cứu đồng đội, bấm một lần: bấm để bắt đầu, bấm lại hoặc di chuyển để dừng.")

## Nhạc riêng của người chơi và danh sách nguồn âm thanh.
func _own_music() -> void:
	var h := _row("Nhạc riêng")
	for x: Array in [["Mở thư mục nhac", func() -> void:
			DirAccess.make_dir_recursive_absolute(Sfx.own_dir())
			OS.shell_open(Sfx.own_dir())], ["Đọc lại", func() -> void:
			var got := Sfx.own_music()
			_show("Đang dùng: %s." % ", ".join(got) if got.size() > 0 else "Chưa thấy file nào trong thư mục nhac.")], ["Nguồn âm thanh", func() -> void: _credits()]]:
		var b := UI.button(x[0])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(x[1])
		h.add_child(b)
	_note("Bỏ file nhạc của bạn vào thư mục nhac cạnh file game, đặt tên: nha_may, dam_lay, boss, menu hoặc phong_nghi (đuôi .mp3, .ogg hay .wav). Có file nào thì bài đó thay nhạc của game. Xóa file rồi bấm Đọc lại để về nhạc gốc.")

func _credits() -> void:
	for c in _body.get_children():
		c.queue_free()
	var t := RichTextLabel.new()
	t.custom_minimum_size = Vector2(720, 392)
	t.add_theme_font_override("normal_font", UI.font())
	t.add_theme_font_size_override("normal_font_size", 16)
	var out := PackedStringArray()
	for l: String in FileAccess.get_file_as_string("res://assets/sfx/NGUON.md").split("\n"):
		var c := l.split("|")
		if l.begins_with("#"):
			out.append(l.trim_prefix("## ").trim_prefix("# ").to_upper())
		elif c.size() > 4 and not c[1].begins_with("---") and c[1].strip_edges() != "Bản thu":
			out.append("%s, %s (%s)" % [c[1].strip_edges(), c[2].strip_edges(), c[3].strip_edges()])
		elif c.size() < 4:
			out.append(l)
	t.text = "\n".join(out)
	_body.add_child(t)

func _note(t: String) -> void:
	var l := UI.label(t, 16, UI.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	_body.add_child(l)

func _row(t: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.custom_minimum_size.y = 46
	var l := UI.label(t, 19)
	l.custom_minimum_size.x = 230
	h.add_child(l)
	_body.add_child(h)
	return h

func _slider(t: String, k: String, lo: int, hi: int, step: int, on_end := Callable()) -> void:
	var h := _row(t)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Settings.v[k]
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 28
	s.add_theme_stylebox_override("slider", UI.box(Color("0d1015"), UI.LINE, 2, 5))
	s.add_theme_stylebox_override("grabber_area", UI.box(UI.HOT, UI.HOT, 0, 5))
	s.add_theme_stylebox_override("grabber_area_highlight", UI.box(UI.HOT.lightened(0.15), UI.HOT, 0, 5))
	h.add_child(s)
	var n := UI.label(("%d độ" if k == "fov" else "%d%%") % Settings.v[k], 19)
	n.custom_minimum_size.x = 70
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	s.value_changed.connect(func(x: float) -> void:
		n.text = ("%d độ" if k == "fov" else "%d%%") % int(x)
		Settings.v[k] = int(x)
		Settings.apply())
	s.drag_ended.connect(func(_c: bool) -> void:
		Settings.write()
		if on_end.is_valid():
			on_end.call())
	s.tree_exiting.connect(Settings.write)

func _choice(t: String, k: String, opts: Array) -> void:
	var h := _row(t)
	for o: Array in opts:
		var b := UI.button(o[0], Settings.v[k] == o[1])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Settings.put(k, o[1])
			_show())
		h.add_child(b)
