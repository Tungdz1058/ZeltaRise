class_name UI
## Kiểu dáng chung cho menu và HUD.
const BG := Color("0e1018")
const PANEL := Color("191c28")
const LINE := Color("4a5266")
const TEXT := Color("e6e2d4")
const DIM := Color("9298a6")
const HOT := Color("f0903a")
const RED := Color("e5484d")
const GREEN := Color("7bd88f")
const RUST := Color("8a3a1c")
const U := 1.34                    # bề dày một "pixel" của khung

## Khung kim loại: viền hai lớp, vết xước, đinh tán ở bốn góc.
class Frame extends StyleBox:
	var fill := Color.BLACK
	var line := Color.TRANSPARENT
	var bw := 0
	var hot := false          # nút chính: thép rỉ cam
	var shade := 0.0          # bóng đổ quanh khung
	var plain := false
	## Bản 3D: tấm kính tối, viền mảnh, bốn góc có nét gấp, dải màu bên trái khi khung có màu riêng.
	func _draw(to: RID, r: Rect2) -> void:
		var rs := RenderingServer
		if shade > 0.0:
			for i in 4:
				rs.canvas_item_add_rect(to, r.grow(2.0 + i * 3.0), Color(0, 0, 0, shade * 0.10))
		if fill.a > 0.0:
			var c := Color(fill.r * 0.72, fill.g * 0.74, fill.b * 0.78, fill.a * (0.90 if not hot else 1.0))
			rs.canvas_item_add_rect(to, r, c)
			var h := minf(r.size.y * 0.5, 46.0)      # sáng nhẹ ở mép trên
			for i in 6:
				rs.canvas_item_add_rect(to, Rect2(r.position, Vector2(r.size.x, h * (1.0 - i / 6.0))), Color(1, 1, 1, 0.006 * fill.a * (3.0 if hot else 1.0)))
		if plain or bw <= 0 or line.a <= 0.0:
			return
		var soft := Color(line, line.a * 0.42)
		rs.canvas_item_add_rect(to, Rect2(r.position, Vector2(r.size.x, 1)), soft)
		rs.canvas_item_add_rect(to, Rect2(r.position.x, r.end.y - 1, r.size.x, 1), soft)
		rs.canvas_item_add_rect(to, Rect2(r.position, Vector2(1, r.size.y)), soft)
		rs.canvas_item_add_rect(to, Rect2(r.end.x - 1, r.position.y, 1, r.size.y), soft)
		var own := line.s > 0.3      # khung có màu riêng: nhân vật, cảnh báo, nút chính
		var t := 3.0 if own else 2.0
		var l := clampf(minf(r.size.x, r.size.y) * 0.22, 5.0, 16.0)
		for x: float in [0.0, 1.0]:
			for y: float in [0.0, 1.0]:
				rs.canvas_item_add_rect(to, Rect2(r.position.x + x * (r.size.x - l), r.position.y + y * (r.size.y - t), l, t), line)
				rs.canvas_item_add_rect(to, Rect2(r.position.x + x * (r.size.x - t), r.position.y + y * (r.size.y - l), t, l), line)
		if own and r.size.y > 26.0:
			rs.canvas_item_add_rect(to, Rect2(r.position.x, r.position.y, 4.0, r.size.y), line)

static var _font: Font

static func font() -> Font:
	if _font == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/font/ui.ttf")
		f.spacing_glyph = 0
		_font = f
	return _font

static func box(c: Color, border := Color.TRANSPARENT, bw := 0, pad := 0) -> Frame:
	var s := Frame.new()
	s.fill = c
	s.line = border
	s.bw = bw
	for m in 4:
		s.set_content_margin(m, pad)
	return s

static func label(t: String, size := 18, c := TEXT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0.01, 0.01, 0.03, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

static func button(t: String, main := false) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", 20)
	for k: Array in [["normal", RUST if main else PANEL, HOT if main else LINE], ["hover", (RUST if main else PANEL).lightened(0.12), HOT.lightened(0.2)],
			["pressed", (RUST if main else PANEL).darkened(0.3), HOT], ["disabled", Color("12141c"), Color("2a2f3a")]]:
		var s := box(k[1], k[2], 2, 10)
		s.hot = main and k[0] != "disabled"
		b.add_theme_stylebox_override(k[0], s)
	var f := box(Color.TRANSPARENT, Color.TRANSPARENT, 0)
	b.add_theme_stylebox_override("focus", f)
	for n: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(n, Color("fff0dc") if main else TEXT)
	b.add_theme_color_override("font_disabled_color", Color("5c6272"))
	b.add_theme_color_override("font_outline_color", Color("0a0608"))
	b.add_theme_constant_override("outline_size", 5 if main else 3)
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			Sfx.play("tick", Vector2.INF, -16.0, 0.05))
	return b

static func field(t: String, hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.placeholder_text = hint
	e.custom_minimum_size = Vector2(0, 46)
	e.add_theme_font_override("font", font())
	e.add_theme_font_size_override("font_size", 20)
	e.add_theme_color_override("font_color", TEXT)
	e.add_theme_stylebox_override("normal", box(Color("08090e"), LINE, 2, 10))
	e.add_theme_stylebox_override("focus", box(Color("08090e"), HOT, 2, 10))
	return e

static func pic(name: String, r: Rect2, size: Vector2) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = Art.tex(name, true)
	a.region = r
	var t := TextureRect.new()
	t.texture = a
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = size
	t.size = size
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

## Chân dung nhân vật c.
static func portrait(c: int, size := 92.0) -> TextureRect:
	return pic("faces", Rect2(0, c * 68, 68, 68), Vector2(size, size))
