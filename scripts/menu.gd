class_name Menu
extends Control
## Màn hình chính và phòng chờ.
var note := ""
var _root: VBoxContainer
var _name: LineEdit
var _ip: LineEdit
var _note: Label
var _busy := false

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cc)
	_root = VBoxContainer.new()
	_root.custom_minimum_size.x = 760
	_root.add_theme_constant_override("separation", 8)
	cc.add_child(_root)
	var ver := UI.label("Phiên bản %s" % Door.version(), 16, UI.DIM)
	ver.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 16)
	ver.grow_horizontal = GROW_DIRECTION_BEGIN
	ver.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(ver)
	Net.joined_lobby.connect(_lobby)
	Net.roster_changed.connect(func() -> void:
		if Net.mode != Net.OFF:
			_lobby())
	_home()
	Sfx.mood("calm")
	if Dev.has("settings"):
		add_child(SettingsPanel.new())

func _clear() -> void:
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()

func _title(sub: String) -> void:
	var t := UI.label("ZELTARISE", 40, UI.HOT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(t)
	var s := UI.label(sub, 18, UI.DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(s)

func _cards(in_lobby: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_root.add_child(row)
	for c in 4:
		var who := ""
		var mine := false
		var off := false
		if in_lobby:
			for i in 4:
				if Net.roster[i].get("char", -1) == c:
					who = Net.roster[i].name
					mine = i == Net.my_slot
		else:
			mine = c == Net.my_char
		var b := Button.new()
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 140 if in_lobby else 116
		var st := UI.box(UI.PANEL, Tuning.COLORS[c] if mine else UI.LINE, 3 if mine else 2)
		for n: String in ["normal", "disabled"]:
			b.add_theme_stylebox_override(n, st)
		b.add_theme_stylebox_override("hover", UI.box(UI.PANEL.lightened(0.06), Tuning.COLORS[c], 3))
		b.add_theme_stylebox_override("pressed", st)
		b.disabled = in_lobby and who != ""
		b.pressed.connect(func() -> void:
			if in_lobby:
				Net.pick_char(c)
			else:
				Net.my_char = c
				_keep()
				_home())
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(v)
		var pic := UI.portrait(c, 3)
		v.add_theme_constant_override("separation", 0)
		pic.modulate = Color.WHITE if who != "" or not in_lobby else Color(1, 1, 1, 0.35)
		v.add_child(pic)
		var names: Array = [UI.label(Tuning.CHARS[c], 19, Tuning.COLORS[c])]
		if in_lobby:
			names.append(UI.label(who if who != "" else "Trống", 16, UI.TEXT if who != "" else UI.DIM))
		for l: Label in names:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
		row.add_child(b)

## Mô tả kỹ năng của nhân vật mình đang chọn; Kenza chọn thêm thiết bị.
func _skill_info(in_lobby: bool) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 2, 10))
	_root.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var c := Net.my_char
	v.add_child(UI.label("%s (phím %s)" % [Tuning.SKILLS[c], Settings.key_name("skill")], 18, Tuning.COLORS[c]))
	var t := UI.label(Tuning.SKILL_TEXT[c], 16, UI.TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if c != Skills.KENZA:
		return
	var rig: int = Net.roster[Net.my_slot].get("rig", Net.my_rig) if in_lobby else Net.my_rig
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for r in 3:
		var b := UI.button(Tuning.RIGS[r], r == rig)
		b.custom_minimum_size.y = 38
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Net.pick_rig(r)
			if not in_lobby:
				_keep()
				_home())
		row.add_child(b)
	v.add_child(UI.label(Tuning.RIG_TEXT[rig], 16, UI.DIM))

func _keep() -> void:
	if _name:
		Net.my_name = Net.clean_name(_name.text)
	if _ip:
		Net.last_ip = _ip.text
	Net.save_profile()

func _home() -> void:
	_clear()
	_busy = false
	_title("Đấu trường sinh tồn cho 4 người")
	_cards(false)
	_skill_info(false)
	var row0 := HBoxContainer.new()
	row0.add_theme_constant_override("separation", 12)
	_root.add_child(row0)
	_name = UI.field(Net.my_name, "Tên của bạn")
	_name.max_length = 16
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	row0.add_child(_name)
	var se := UI.button("Cài đặt")
	se.custom_minimum_size.x = 170
	se.pressed.connect(func() -> void:
		_keep()
		var p := SettingsPanel.new()
		p.closed.connect(_home)
		add_child(p))
	row0.add_child(se)
	var st := UI.button("Cốt truyện")
	st.custom_minimum_size.x = 170
	st.pressed.connect(func() -> void:
		_keep()
		add_child(StoryList.new()))
	row0.add_child(st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_root.add_child(row)
	_ip = UI.field(Net.last_ip, "IP Radmin VPN của host, ví dụ 26.10.20.30")
	_ip.size_flags_horizontal = SIZE_EXPAND_FILL
	_ip.text_submitted.connect(func(_t: String) -> void: _join())
	row.add_child(_ip)
	var j := UI.button("Vào phòng")
	j.custom_minimum_size.x = 170
	j.pressed.connect(_join)
	row.add_child(j)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	_root.add_child(row2)
	var h := UI.button("Tạo phòng", true)
	h.size_flags_horizontal = SIZE_EXPAND_FILL
	h.pressed.connect(func() -> void:
		_keep()
		_say(Net.host()))
	row2.add_child(h)
	_root.add_child(VoteRow.new())
	_root.add_child(_regions())
	_root.add_child(_progress(true))
	var old := SaveGame.read(true)
	if not old.is_empty():
		var go := UI.button("Chơi tiếp một mình (%s)" % where(old.next))
		go.size_flags_horizontal = SIZE_EXPAND_FILL
		go.pressed.connect(func() -> void:
			_keep()
			Net.host(true, true))
		row2.add_child(go)
	var s := UI.button("Chơi một mình" if old.is_empty() else "Chơi một mình từ đầu")
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.pressed.connect(func() -> void:
		_keep()
		Net.host(true))
	row2.add_child(s)
	_note = UI.label("", 17, UI.RED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_root.add_child(_note)
	_say(note)

## Tiến trình lâu dài đang có, nút mở hết công thức để thử nghiệm và nút xóa.
func _progress(alone: bool) -> Control:
	var l: Legacy = Legacy.open(true) if alone else Net.legacy
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var t := UI.label(("Chơi một mình: " if alone else "Tiến trình của đội: ") + l.brief(), 16, Color("d79bff"))
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(t)
	var all := UI.button("")
	var show_all := func() -> void: all.text = "Mở hết công thức: %s" % ("BẬT, không nhận RP" if Net.open_all else "Tắt")
	show_all.call()
	all.tooltip_text = "Dùng để thử nghiệm khi chơi mới. Ván đó không nhận RP, bản vẽ và kinh nghiệm."
	all.pressed.connect(func() -> void:
		Net.open_all = not Net.open_all
		Sfx.play("vote")
		show_all.call())
	row.add_child(all)
	var x := UI.button("Xóa tiến trình")
	x.disabled = l.runs == 0
	x.pressed.connect(func() -> void:
		if x.text != "Bấm lần nữa để xóa hẳn":
			x.text = "Bấm lần nữa để xóa hẳn"
			return
		Legacy.wipe(alone)
		if alone:
			_keep()
			_home()
		else:
			Net.legacy = Legacy.open(false)
			_lobby())
	row.add_child(x)
	for b: Button in [all, x]:
		b.custom_minimum_size.y = 36
		b.add_theme_font_size_override("font_size", 15)
	return row

static func where(next: int) -> String:
	return "%s, khu vực %d" % [Tuning.spot(next).to_lower(), Tuning.reg(next) + 1]

## Chọn khu vực cho lần chơi mới. Bản 1.2 mở sẵn khu vực 2 cho mọi người để chơi thử.
func _regions() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := UI.label("Chơi mới ở:", 16, UI.DIM)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var all: Array = []
	for r in 2:
		var b := UI.button(["Khu vực 1: Nhà máy", "Khu vực 2: Đầm Lầy Độc"][r], r == Net.start_reg)
		b.custom_minimum_size.y = 36
		b.add_theme_font_size_override("font_size", 16)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Net.start_reg = r
			Sfx.play("vote")
			var fresh := _regions()
			row.add_sibling(fresh)
			row.queue_free())
		row.add_child(b)
		all.append(b)
	return row

func _say(t: String, c := UI.RED) -> void:
	if is_instance_valid(_note):
		_note.text = t
		_note.visible = t != ""
		_note.add_theme_color_override("font_color", c)

func _join() -> void:
	if _busy:
		return
	_keep()
	if not _ip.text.strip_edges().is_valid_ip_address():
		return _say("Nhập IP của host. Trong Radmin VPN, IP nằm cạnh tên máy và thường bắt đầu bằng 26.")
	_busy = true
	_say("Đang kết nối tới %s..." % _ip.text.strip_edges(), UI.DIM)
	Net.join(_ip.text)

static func my_ips() -> Array:
	var o: Array = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			o.append(a)
	o.sort_custom(func(x: String, y: String) -> bool: return x.begins_with("26.") and not y.begins_with("26."))
	return o

func _lobby() -> void:
	_clear()
	_name = null
	_ip = null
	_title("Phòng chờ. Bấm vào nhân vật còn trống để đổi")
	_cards(true)
	_skill_info(true)
	_root.add_child(VoteRow.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if Net.is_host():
		_root.add_child(_regions())
		_root.add_child(_progress(false))
		var ips := my_ips()
		var radmin: bool = ips.size() > 0 and String(ips[0]).begins_with("26.")
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 2, 14))
		var t := "Gửi IP này cho bạn bè:  %s" % ips[0] if radmin else "Chưa thấy IP Radmin VPN (26.x.x.x). IP trên máy này: %s" % ", ".join(ips)
		var l := UI.label(t, 19, UI.TEXT if radmin else UI.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)
		_root.add_child(p)
		_root.add_child(row)
		if radmin:
			var cp := UI.button("Chép IP")
			cp.custom_minimum_size.x = 150
			cp.pressed.connect(func() -> void:
				DisplayServer.clipboard_set(ips[0])
				cp.text = "Đã chép")
			row.add_child(cp)
		if not Net.resume.is_empty():
			var go := UI.button("Chơi tiếp %s" % where(Net.resume.next), true)
			go.size_flags_horizontal = SIZE_EXPAND_FILL
			go.pressed.connect(func() -> void: Net.start_game(Net.resume))
			row.add_child(go)
			var who := ", ".join(Net.resume.players.map(func(d: Dictionary) -> String: return d.name))
			var l2 := UI.label("Trận đã lưu của %s. Chơi mới sẽ xóa trận này." % who, 16, UI.DIM)
			l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_root.add_child(l2)
		var s := UI.button("Bắt đầu" if Net.resume.is_empty() else "Chơi mới từ đầu", Net.resume.is_empty())
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		s.pressed.connect(func() -> void: Net.start_region(Net.start_reg))
		row.add_child(s)
	else:
		var w := UI.label("Chờ host bấm bắt đầu...", 19, UI.DIM)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(w)
		_root.add_child(row)
	var x := UI.button("Rời phòng")
	x.custom_minimum_size.x = 170
	x.pressed.connect(Net.leave)
	row.add_child(x)
