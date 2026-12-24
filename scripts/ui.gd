class_name UI
## Kiểu dáng chung cho menu và HUD.
const BG := Color("12151b")
const PANEL := Color("1c222b")
const LINE := Color("39434f")
const TEXT := Color("e9e4d6")
const DIM := Color("98a2ad")
const HOT := Color("f08a3c")
const RED := Color("e5484d")
const GREEN := Color("7bd88f")

static func box(c: Color, border := Color.TRANSPARENT, bw := 0, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	return s

static func label(t: String, size := 18, c := TEXT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l

static func button(t: String, main := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 19)
	var base := HOT if main else PANEL
	var fg := Color("1a120b") if main else TEXT
	b.add_theme_stylebox_override("normal", box(base, HOT if main else LINE, 2, 10))
	b.add_theme_stylebox_override("hover", box(base.lightened(0.12), HOT, 2, 10))
	b.add_theme_stylebox_override("pressed", box(base.darkened(0.15), HOT, 2, 10))
	b.add_theme_stylebox_override("disabled", box(Color("171b21"), Color("262d36"), 2, 10))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, TEXT, 2))
	for n: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, fg)
	b.add_theme_color_override("font_disabled_color", Color("5c6671"))
	return b

static func field(t: String, hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.placeholder_text = hint
	e.custom_minimum_size = Vector2(0, 46)
	e.add_theme_font_size_override("font_size", 19)
	e.add_theme_color_override("font_color", TEXT)
	e.add_theme_stylebox_override("normal", box(Color("0d1015"), LINE, 2, 10))
	e.add_theme_stylebox_override("focus", box(Color("0d1015"), HOT, 2, 10))
	return e

static func portrait(c: int, scale := 4) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/img/players.png")
	a.region = Rect2(0, c * 28, 24, 28)
	var t := TextureRect.new()
	t.texture = a
	t.custom_minimum_size = Vector2(24, 28) * scale
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
