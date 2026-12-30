class_name StoryView
extends CanvasLayer
## Khung thoại lớn của cảnh truyện: tranh nền, chân dung, lời dẫn, tài liệu, màn hình.
## Chỉ vẽ và báo phím bấm. Trong trận thì host quyết định khi nào sang câu, ở menu thì StoryList tự lật.
signal next(i: int)
signal skip(i: int)
const COL := {"Fort": Color("f08a3c"), "Kenza": Color("3fc1b8"), "Bucker": Color("e04a52"), "Renna": Color("f0cf4a"), "Mister V": Color("ff5a5f")}
const DIM := Color("98a2ad")   # vai phụ và giọng lạ: không có chân dung
const ROW := {"Fort": 0, "Kenza": 1, "Bucker": 2, "Renna": 3, "Mister V": 4}
const RIGHT := ["Kenza", "Bucker"]
const PAPER := Color("e9e4d6")
const HOLD := 0.8          # giữ phím bao lâu thì bỏ qua cảnh
## Tranh nền đổi từ câu này trở đi. "" là nhìn thẳng vào trận đấu đang đứng yên.
const BG := {"MD1-01": "city", "MD1-02": "rise", "MD1-03": "horde", "MD1-04": "wall", "MD1-05": "gate", "MD1-06": "poster", "MD1-07": "seals", "MD1-08": "throne", "MD1-09": "arena",
	"MD2-01": "cell", "MD3-01": "tv", "MD3-08": "tv2", "MD3-09": "tv", "MD3-14": "tv2", "MD4-01": "pill", "MD4-05": "pill2", "MD4-09": "guard", "MD4-12": "dark",
	"P1-09": "cart", "P1-12": "fort", "P1-18": "haul", "P1-19": "", "P2-06": "bar1", "P2-09": "bar2", "P2-11": "bar3", "P2-14": "file", "P2-16": "",
	"P3-15": "kho", "P3-18": "renna", "P3-20": "chase", "P3-23": "kho2", "P3-25": "", "P4-12": "mend", "P4-16": "hide", "P4-19": "kenza", "P4-21": "fire", "P4-22": "",
	"X1-06": "cam", "X2-03": "shard", "X2-06": "", "X3-01": "cable", "X3-05": "", "X4-01": "carve", "X4-07": "", "KT-09": "control", "KT-11": "pulse", "KT-17": "pulsev", "KT-22": "truck",
	"2P0-01": "swamp", "2P0-07": "", "2P0-09": "tv", "2P0-12": "hand", "2X1-04": "tape", "2X1-08": "", "2X2-02": "lake", "2X2-09": "pull", "2X2-10": "door", "2X3-01": "tank", "2X3-09": "tank0", "2P3-02": "filter", "2P3-09": "",
	"2X4-01": "eter", "2X4-07": "box", "2X4-13": "door", "2P4-04": "knock", "2P4-06": "",
	"2KT-02": "ring", "2KT-08": "", "2KT-13": "party", "2KT-21": "truck", "2KT-22": "mask", "2KT-24": "dossier", "2KT-26": "dark"}
## Tranh thay cho trận đấu khi xem lại ở menu.
const REPLAY := {"P": "rest", "X": "lift", "V": "tv", "V4": "dark", "BS": "dark", "BS-10": "warden", "KT": "warden",
	"2P": "rest2", "2X": "door", "2V": "tv", "2V4": "dark", "2BS": "deep", "2BS-09": "mireborn", "2V5": "deep", "2KT": "deep"}
const PIC := Rect2(0, 0, 1280, 720)  # tranh phủ kín màn hình, chủ thể nằm phần trên, chữ đè lên phần dưới

var world := true          # có trận đấu ở phía sau
var info := ""             # dòng nhỏ: ai đã đọc xong
var _list: Array = []
var _i := -1
var _root := Control.new()
var _back := ColorRect.new()    # nền đen sau tranh: đổi tranh không bao giờ lộ trận đấu phía sau
var _wide := TextureRect.new()  # tranh phủ kín, thật tối, lấp hai bên
var _bg := TextureRect.new()
var _old := TextureRect.new()   # tranh trước, còn nằm dưới trong lúc tranh mới hiện dần
var _pic := ""
var _strip := 676.0             # đáy của khung chữ
var _box := Control.new()
var _type: RichTextLabel
var _n := 0
var _shown := 0.0
var _hold := 0.0
var _down := false
var _blip := 0
var _tip := UI.label("", 15, Color("98a2ad"))
var _bar := ColorRect.new()
var _edge: Array = []
var _age := 0.0
var _pan := 0.0                 # tranh phóng chậm vào giữa cho đỡ tĩnh
static var _italic: Font

func _ready() -> void:
	layer = 3
	_back.color = Color(0.02, 0.025, 0.04)
	_back.modulate.a = 0.0 if world else 1.0
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_back)
	for t: TextureRect in [_wide, _old, _bg]:
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wide.self_modulate = Color(0.13, 0.13, 0.16)
	_back.add_child(_wide)
	add_child(_root)
	_root.size = Vector2(1280, 720)
	for t: TextureRect in [_old, _bg]:
		t.position = PIC.position
		t.size = PIC.size
		t.pivot_offset = Vector2(640, 300)
		_root.add_child(t)
	for y: float in [-400.0, 690.0]:  # viền đen trên dưới như phim
		var c := ColorRect.new()
		c.color = Color.BLACK
		c.position = Vector2(-1000, y)
		c.size = Vector2(3280, 430)
		_root.add_child(c)
		_edge.append(c)
	_root.add_child(_box)
	_tip.position = Vector2(0, 698)
	_tip.size = Vector2(1256, 20)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(_tip)
	_bar.color = UI.HOT
	_bar.position = Vector2(0, 716)
	_bar.size = Vector2(0, 4)
	_root.add_child(_bar)

static func font(italic := false, bold := false) -> Font:
	if italic and _italic:
		return _italic
	var f := FontVariation.new()
	f.base_font = UI.font()
	if italic:
		f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
	if bold:
		f.variation_embolden = 0.7
	if italic:
		_italic = f
	return f

static func face(who: String, mood: int, size: float) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = Art.tex("faces", true)
	a.region = Rect2(mood * 68, ROW[who] * 68, 68, 68)
	var t := TextureRect.new()
	t.texture = a
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func text(t: String, size: int, w: float, c := PAPER, italic := false) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.scroll_active = false
	l.fit_content = true
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.custom_minimum_size.x = w
	l.size.x = w
	l.add_theme_font_override("normal_font", font(italic))
	l.add_theme_font_override("italics_font", font(true))
	for k: String in ["normal_font_size", "italics_font_size"]:
		l.add_theme_font_size_override(k, size)
	l.add_theme_color_override("default_color", c)
	l.add_theme_constant_override("line_separation", 4)
	l.text = t
	return l

static func panel(r: Rect2, bg: Color, border: Color, bw := 3) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := UI.box(bg, border, bw)
	s.shade = 0.8
	p.add_theme_stylebox_override("panel", s)
	return p

## Chữ này cao bao nhiêu khi xuống dòng trong bề ngang w.
static func tall(t: String, size: int, w: float, italic := false) -> float:
	return font(italic).get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y

func show_line(list: Array, i: int) -> void:
	if i == _i and list.size() == _list.size() and list[i][0] == _list[i][0]:
		return
	_list = list
	_i = i
	_age = 0.0
	_hold = 0.0
	_type = null
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_box.modulate.a = 1.0
	_backdrop()
	var e: Array = list[i]
	if _pic in ["carve", "eter"] and e[1] != "Carve":  # chữ khắc vẫn còn trên tường khi họ nói về nó
		for k in i:
			if list[k][1] == "Carve":
				_carve(list[k][4], false)
	match e[1]:
		"", "Back":
			_narrate(e[4] if e[1] == "" else "")
		"Flash":
			_card(e[4])
		"Shot":
			pass
		"Big":
			_title(e[4])
		"Carve":
			_carve(e[4])
		"Doc":
			_paper(e[4])
		_:
			_say(e)
	_n = _type.get_total_character_count() if _type else 0
	_shown = 0.0

func _backdrop() -> void:
	var name := ""
	for k in range(_i, -1, -1):
		if BG.has(_list[k][0]):
			name = BG[_list[k][0]]
			break
	if name == "" and not world:
		var sc: String = _list[_i][0].get_slice("-", 0)
		name = REPLAY.get(sc, REPLAY.get(sc.left(2 if sc.begins_with("2") else 1), "rest"))
		if sc == "2BS" and _list[_i][0] >= "2BS-09":
			name = "mireborn"
		if sc == "BS" and _list[_i][0] >= "BS-10":
			name = REPLAY["BS-10"]
	for c: ColorRect in _edge:
		c.visible = name == ""
	_strip = 698.0 if name != "" else 676.0
	if name == _pic:
		return
	_old.texture = _bg.texture
	_old.modulate.a = 1.0 if _pic != "" else 0.0
	_old.scale = _bg.scale
	_pan = 0.0
	_pic = name
	_bg.texture = load("res://assets/story/%s.jpg" % name) if name != "" else null
	_wide.texture = _bg.texture if name != "" else _old.texture
	_bg.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_bg, "modulate:a", 1.0, 0.5)
	if world:
		tw.tween_property(_back, "modulate:a", 1.0 if name != "" else 0.0, 0.5 if name == "" else 0.12)
	if name == "":  # về lại trận đấu: tranh cũ tan dần
		tw.tween_property(_old, "modulate:a", 0.0, 0.5)

func _say(e: Array) -> void:
	var seen := ROW.has(e[1])
	var c: Color = COL.get(e[1], DIM)
	var line := UI.LINE.lerp(c, 0.25)
	var right: bool = e[1] in RIGHT
	var act: String = e[3]
	var room := 140.0 if _pic != "" else 260.0  # có tranh thì khung chữ chỉ được cao bấy nhiêu
	var w := 1000.0 if seen else 1120.0
	var big := 24
	var h := 0.0
	while true:
		h = 32.0 + (tall(act, big - 6, w, true) * 1.1 + 4.0 if act != "" else 0.0) + tall(e[4], big, w - 10.0) * 1.14
		if h <= room or big <= 18:
			break
		big -= 1
	h = maxf(h, 138.0)
	var y := _strip - h
	_box.add_child(panel(Rect2(24, y, 1232, h), Color(0.05, 0.055, 0.08, 0.95), line))
	if seen:
		var fr := panel(Rect2(1112.0 if right else 24.0, _strip - 144.0, 144, 144), Color("0d1015"), c, 4)
		_box.add_child(fr)
		var f := face(e[1], e[2], 136)
		f.position = Vector2(4, 4)
		fr.add_child(f)
	var tx := 56.0 if right or not seen else 192.0
	var nm: String = "Giọng lạ" if e[1] == "Voice" else e[1]
	var tag := panel(Rect2(tx - 6, y - 18, 30 + font(false, true).get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, 32), c, Color("101218"), 3)
	var ts := tag.get_theme_stylebox("panel") as UI.Frame
	ts.shade = 0.0
	ts.plain = true
	_box.add_child(tag)
	var n := UI.label(nm, 19, Color("15110d"))
	n.add_theme_font_override("font", font(false, false))
	n.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	n.position = Vector2(14, 1)
	tag.add_child(n)
	var v := VBoxContainer.new()
	v.position = Vector2(tx, y + 18)
	v.add_theme_constant_override("separation", 4)
	if act != "":
		v.add_child(text(act, big - 6, w, Color("a9b2bc"), true))
	_type = text(e[4], big, w)
	v.add_child(_type)
	_box.add_child(v)

func _narrate(line: String) -> void:
	if line == "":  # hết hồi ức: chỉ đổi cảnh
		return
	var big := 23
	while _pic != "" and big > 18 and tall(line, big, 1060, true) * 1.14 + 26.0 > 156.0:
		big -= 1
	var need := tall(line, big, 1060, true) * 1.14
	var h := maxf(need + 26.0, 104.0)
	var y := _strip - h
	_box.add_child(panel(Rect2(70, y, 1140, h), Color(0.03, 0.035, 0.05, 0.93), Color("8a7a5a"), 2))
	_type = text("[center]%s[/center]" % line, big, 1080, Color("f1e8d2"), true)
	_type.position = Vector2(100, y + (h - need) * 0.5 - 2.0)
	_box.add_child(_type)

func _card(t: String) -> void:
	var w := font(false, true).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	_box.add_child(panel(Rect2(640 - w * 0.5 - 40, 580, w + 80, 84), Color(0.08, 0.06, 0.04, 0.9), Color("c29a5a"), 3))
	var l := UI.label(t, 38, Color("f1dcae"))
	l.add_theme_font_override("font", font(false, true))
	l.position = Vector2(640 - w * 0.5, 594)
	_box.add_child(l)

## Chữ khắc trên tường: nằm luôn trong tranh, không có khung.
func _carve(t: String, slow := true) -> void:
	var rows := t.split("\n")
	for i in rows.size():
		var l := UI.label(rows[i], 38, Color("dfe5ec"))
		l.add_theme_font_override("font", font(false, true))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 3)
		l.size.x = PIC.size.x
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = PIC.position + Vector2([-90.0, 60.0, 0.0][i % 3], 95.0 + i * 118.0)
		l.rotation = [-0.03, 0.02, -0.015][i % 3]
		if slow:
			l.modulate.a = 0.0
			create_tween().tween_property(l, "modulate:a", 1.0, 0.5).set_delay(0.3 + i * 0.7)
		_box.add_child(l)

func _title(t: String) -> void:
	var rows := t.split("\n")
	for i in rows.size():
		var l := UI.label(rows[i], 78 if i == 0 else 34, Color("ff7a3c") if i == 0 else PAPER)
		l.add_theme_font_override("font", font(false, true))
		l.add_theme_color_override("font_outline_color", Color("15080a"))
		l.add_theme_constant_override("outline_size", 14)
		l.size.x = 1280
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position.y = 480 + i * 104
		_box.add_child(l)
	_box.modulate.a = 0.0
	create_tween().tween_property(_box, "modulate:a", 1.0, 0.25)

func _paper(t: String) -> void:
	var rows := t.split("\n")
	var note := ""
	if rows[-1].begins_with("Ghi bên lề"):  # nét chữ nghiêng của một người, giống nhau ở cả bốn tài liệu
		note = rows[-1].get_slice(": ", 1)
		rows.remove_at(rows.size() - 1)
	var body := "\n\n".join(rows.slice(1))
	var low := tall(note, 24, 560, true) * 1.14
	var h := tall(body, 20, 600) * 1.14 + low + 122.0
	var y := maxf(44.0, 350.0 - h * 0.5)
	var p := panel(Rect2(310, y, 660, h), Color("e3d6b4"), Color("7a6a48"), 3)
	_box.add_child(p)
	var hd := ColorRect.new()
	hd.color = Color("2b2620")
	hd.position = Vector2(3, 3)
	hd.size = Vector2(654, 42)
	p.add_child(hd)
	var n := UI.label(rows[0], 18, Color("e3d6b4"))
	n.position = Vector2(26, 11)
	p.add_child(n)
	var l := text(body, 20, 600, Color("2b2620"))
	l.position = Vector2(30, 58)
	p.add_child(l)
	var m := text(note, 24, 560, Color("2f4a8a"), true)
	m.position = Vector2(60, h - low - 26.0)
	m.rotation = -0.022
	p.add_child(m)

func typing() -> bool:
	return _type != null and _shown < _n

func _process(dt: float) -> void:
	var v := _root.get_viewport_rect().size
	var k := minf(v.x / 1280.0, v.y / 720.0)
	_root.scale = Vector2(k, k)
	_root.position = Vector2((v.x - 1280.0 * k) * 0.5, v.y - 720.0 * k)
	_age += dt
	_pan = minf(1.0, _pan + dt / 16.0)
	_bg.scale = Vector2.ONE * (1.0 + 0.05 * _pan)
	if _type:
		var before := int(_shown)
		_shown = minf(_n, _shown + dt * 58.0)
		_type.visible_characters = int(_shown)
		if int(_shown) != before and _list[_i][1] in ROW:
			_blip += 1
			if _blip % 4 == 0:
				Sfx.play("blip", Vector2.INF, -11.0, 0.12)
	elif _list.size() > 0 and _list[_i][1] == "Back" and _age > 0.7 and _age - dt <= 0.7:
		next.emit(_i)
	if _down:
		_hold += dt
		if _hold >= HOLD:
			_down = false
			_hold = 0.0
			skip.emit(_i)
	_bar.size.x = 1280.0 * _hold / HOLD if _hold > 0.15 else 0.0
	_tip.text = info + ("" if _list.size() > 0 and _list[_i][1] in ["Shot", "Big"] else "Enter: tiếp      ") + "Giữ Enter: bỏ qua cảnh"

func _input(e: InputEvent) -> void:
	if not visible or _list.is_empty():
		return
	var key := e is InputEventKey and (e as InputEventKey).physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	var click := e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	if not key and not click:
		return
	get_viewport().set_input_as_handled()
	if e.is_echo():
		return
	if e.is_pressed():
		_down = key
		_hold = 0.0
	else:
		if (_down or click) and _hold < 0.35:
			if typing():
				_shown = _n
			else:
				next.emit(_i)
		_down = false
		_hold = 0.0
