class_name StoryView
extends CanvasLayer
## Khung thoại lớn của cảnh truyện: tranh nền, chân dung, lời dẫn, tài liệu, màn hình.
## Chỉ vẽ và báo phím bấm. Trong trận thì host quyết định khi nào sang câu, ở menu thì StoryList tự lật.
signal next(i: int)
signal skip(i: int)
const COL := {"Fort": Color("f08a3c"), "Kenza": Color("3fc1b8"), "Bucker": Color("e04a52"), "Renna": Color("f0cf4a"), "Mister V": Color("ff5a5f"), "Voice": Color("98a2ad")}
const ROW := {"Fort": 0, "Kenza": 1, "Bucker": 2, "Renna": 3, "Mister V": 4}
const RIGHT := ["Kenza", "Bucker"]
const PAPER := Color("e9e4d6")
const HOLD := 0.8          # giữ phím bao lâu thì bỏ qua cảnh
## Tranh nền đổi từ câu này trở đi. "" là nhìn thẳng vào trận đấu đang đứng yên.
const BG := {"MD1-01": "city", "MD1-02": "rise", "MD1-03": "horde", "MD1-04": "wall", "MD1-05": "gate", "MD1-06": "poster", "MD1-07": "seals", "MD1-08": "throne", "MD1-09": "arena",
	"MD2-01": "cell", "MD3-01": "tv", "MD3-08": "tv2", "MD3-09": "tv", "MD3-14": "tv2", "MD4-01": "pill", "MD4-05": "pill2", "MD4-09": "guard", "MD4-12": "dark",
	"P1-09": "fort", "P1-14": "", "P2-06": "bucker", "P2-11": "", "P3-13": "renna", "P3-18": "", "P4-12": "kenza", "P4-17": "fire", "P4-18": "", "KT-09": "screens", "KT-20": "truck"}

var world := true          # có trận đấu ở phía sau
var info := ""             # dòng nhỏ: ai đã đọc xong
var _list: Array = []
var _i := -1
var _root := Control.new()
var _bg := TextureRect.new()
var _box := Control.new()
var _type: RichTextLabel
var _n := 0
var _shown := 0.0
var _hold := 0.0
var _down := false
var _blip := 0
var _tip := UI.label("", 15, Color("98a2ad"))
var _bar := ColorRect.new()
var _age := 0.0
static var _italic: Font

func _ready() -> void:
	layer = 3
	var back := ColorRect.new()
	back.color = Color(0.02, 0.025, 0.04, 0.0 if world else 1.0)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	add_child(_root)
	_root.size = Vector2(1280, 720)
	for y: float in [-400.0, 690.0]:  # viền đen trên dưới như phim
		var c := ColorRect.new()
		c.color = Color.BLACK
		c.position = Vector2(-1000, y)
		c.size = Vector2(3280, 430)
		_root.add_child(c)
	_root.add_child(_box)
	_tip.position = Vector2(0, 694)
	_tip.size = Vector2(1232, 22)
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
	f.base_font = load("res://assets/font/italic.ttf") if italic else ThemeDB.fallback_font
	if bold:
		f.variation_embolden = 0.7
	if italic:
		_italic = f
	return f

static func face(who: String, mood: int, size: float) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/img/faces.png")
	a.region = Rect2(mood * 64, ROW[who] * 64, 64, 64)
	var t := TextureRect.new()
	t.texture = a
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 6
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
	_backdrop()
	var e: Array = list[i]
	match e[1]:
		"", "Back":
			_narrate(e[4] if e[1] == "" else "")
		"Flash":
			_card(e[4])
		"Screen":
			_screen(e[4])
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
		name = "lift" if _list[_i][0].begins_with("X") else "rest"
	var tex: Texture2D = load("res://assets/story/%s.png" % name) if name != "" else null
	if tex != _bg.texture:
		_bg.texture = tex
		_bg.modulate.a = 0.0
		create_tween().tween_property(_bg, "modulate:a", 1.0, 0.45)

func _say(e: Array) -> void:
	var c: Color = COL[e[1]]
	var seen := ROW.has(e[1])
	var right: bool = e[1] in RIGHT
	var act: String = e[3]
	var h := maxf(150.0, 44.0 + (tall(act, 18, 940, true) + 10.0 if act != "" else 0.0) + tall(e[4], 24, 930) * 1.12)
	var y := 676.0 - h
	_box.add_child(panel(Rect2(48, y, 1184, h), Color(0.055, 0.065, 0.085, 0.95), UI.LINE))
	if seen:
		var fr := panel(Rect2(1032.0 if right else 56.0, 668.0 - 192.0, 192, 192), Color("0d1015"), c, 4)
		_box.add_child(fr)
		var f := face(e[1], e[2], 184)
		f.position = Vector2(4, 4)
		fr.add_child(f)
	var tx := 84.0 if right or not seen else 276.0
	var nm: String = "Giọng lạ" if e[1] == "Voice" else e[1]
	var tag := panel(Rect2(tx - 6, y - 20, 34 + font(false, true).get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, 36), c, Color("101218"), 3)
	_box.add_child(tag)
	var n := UI.label(nm, 21, Color("15110d"))
	n.add_theme_font_override("font", font(false, true))
	n.position = Vector2(15, 2)
	tag.add_child(n)
	var v := VBoxContainer.new()
	v.position = Vector2(tx, y + 24)
	v.add_theme_constant_override("separation", 6)
	if act != "":
		v.add_child(text(act, 18, 940, Color("a9b2bc"), true))
	_type = text(e[4], 24, 940)
	v.add_child(_type)
	_box.add_child(v)

func _narrate(line: String) -> void:
	if line == "":  # hết hồi ức: chỉ đổi cảnh
		return
	var h := tall(line, 23, 900, true) * 1.12 + 44.0
	var y := 676.0 - maxf(h, 104.0)
	_box.add_child(panel(Rect2(140, y, 1000, 676.0 - y), Color(0.03, 0.035, 0.05, 0.93), Color("8a7a5a"), 2))
	_type = text("[center]%s[/center]" % line, 23, 920, Color("f1e8d2"), true)
	_type.position = Vector2(180, y + (676.0 - y - h + 44.0) * 0.5 - 2.0)
	_box.add_child(_type)

func _card(t: String) -> void:
	var w := font(false, true).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	_box.add_child(panel(Rect2(640 - w * 0.5 - 40, 560, w + 80, 84), Color(0.08, 0.06, 0.04, 0.9), Color("c29a5a"), 3))
	var l := UI.label(t, 38, Color("f1dcae"))
	l.add_theme_font_override("font", font(false, true))
	l.position = Vector2(640 - w * 0.5, 574)
	_box.add_child(l)

func _screen(t: String) -> void:
	var h := tall(t, 24, 700) * 1.12 + 60.0
	var y := 420.0 - h * 0.5
	_box.add_child(panel(Rect2(260, y, 760, h), Color("0b1512", 0.97), Color("6b7480"), 5))
	for k in range(6, int(h) - 6, 4):  # vạch quét
		var s := ColorRect.new()
		s.color = Color(0, 0, 0, 0.25)
		s.position = Vector2(265, y + k)
		s.size = Vector2(750, 2)
		_box.add_child(s)
	_type = text(t, 24, 700, Color("7be0a0"))
	_type.position = Vector2(292, y + 26)
	_box.add_child(_type)

func _paper(t: String) -> void:
	var rows := t.split("\n")
	var stamp := ""
	if rows[-1].begins_with("Dấu đỏ:"):
		stamp = rows[-1].trim_prefix("Dấu đỏ:").strip_edges().trim_suffix(".")
		rows.remove_at(rows.size() - 1)
	var body := "\n\n".join(rows.slice(1))
	var h := tall(body, 20, 600) * 1.14 + (122.0 if stamp != "" else 92.0)
	var y := maxf(44.0, 360.0 - h * 0.5)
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
	if stamp != "":
		var w := font(false, true).get_string_size(stamp, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var b := panel(Rect2(630 - w - 40, h - 62, w + 28, 46), Color.TRANSPARENT, Color("a8323a"), 3)
		(b.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
		b.rotation = -0.05
		p.add_child(b)
		var st := UI.label(stamp, 24, Color("a8323a"))
		st.add_theme_font_override("font", font(false, true))
		st.position = Vector2(14, 4)
		b.add_child(st)

func typing() -> bool:
	return _type != null and _shown < _n

func _process(dt: float) -> void:
	var v := _root.get_viewport_rect().size
	var k := minf(v.x / 1280.0, v.y / 720.0)
	_root.scale = Vector2(k, k)
	_root.position = Vector2((v.x - 1280.0 * k) * 0.5, v.y - 720.0 * k)
	_age += dt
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
	_tip.text = info + "Enter: tiếp      Giữ Enter: bỏ qua cảnh"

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
