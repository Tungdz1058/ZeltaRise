class_name UI
## Kiểu dáng chung cho menu và HUD: thép sờn, đinh tán, rỉ và máu, chữ pixel.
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
	func _draw(to: RID, r: Rect2) -> void:
		var rs := RenderingServer
		if shade > 0.0:
			for i in 4:
				rs.canvas_item_add_rect(to, r.grow(2.0 + i * 3.0), Color(0, 0, 0, shade * 0.16))
		var body := r
		if bw > 0 and line.a > 0.0:
			var t := UI.U * maxf(1.0, bw * 0.6)
			rs.canvas_item_add_rect(to, r, Color(0.012, 0.012, 0.024, line.a))
			var q := r.grow(-UI.U)
			rs.canvas_item_add_rect(to, q, line)
			rs.canvas_item_add_rect(to, Rect2(q.position, Vector2(q.size.x, UI.U)), line.lightened(0.42))
			rs.canvas_item_add_rect(to, Rect2(q.position.x, q.end.y - UI.U, q.size.x, UI.U), line.darkened(0.5))
			q = q.grow(-t)
			rs.canvas_item_add_rect(to, q, Color(0.012, 0.012, 0.024, line.a))
			body = q.grow(-UI.U)
		if fill.a <= 0.0 or body.size.x < 2.0 or body.size.y < 2.0:
			return
		rs.canvas_item_add_rect(to, body, fill)
		if plain or DisplayServer.get_name() == "headless":
			return
		if body.size.y > 9.0:
			var tex := Art.tex("ui_rust" if hot else "ui_steel")
			var at := Vector2(fmod(absf(r.position.x * 3.0 + r.size.y * 7.0), 40.0), fmod(absf(r.position.y * 5.0 + r.size.x), 40.0))
			var k := 1.0 / 1.0
			var y := body.position.y
			while y < body.end.y:   # lát ảnh thép cho kín khung
				var x := body.position.x
				var sy := at.y if y == body.position.y else 0.0
				var h := minf(64.0 - sy, body.end.y - y)
				while x < body.end.x:
					var sx := at.x if x == body.position.x else 0.0
					var w := minf(64.0 - sx, body.end.x - x)
					rs.canvas_item_add_texture_rect_region(to, Rect2(x, y, w, h), tex.get_rid(), Rect2(sx, sy, w, h), Color(1, 1, 1, fill.a * k))
					x += w
				y += h
		if bw > 0 and line.a > 0.0:
			var rnd := RandomNumberGenerator.new()
			rnd.seed = int(r.size.x * 13.0 + r.size.y * 7.0 + 5.0)
			for i in int((r.size.x + r.size.y) / 34.0):   # mép sứt và rỉ
				var w := rnd.randf_range(3.0, 11.0)
				var top := rnd.randf() < 0.5
				var x := r.position.x + rnd.randf_range(3.0, maxf(4.0, r.size.x - w - 3.0))
				rs.canvas_item_add_rect(to, Rect2(x, r.position.y + UI.U if top else r.end.y - UI.U * 2.0, w, UI.U), [Color("08080c"), Color("642c18"), Color("8c4420")][rnd.randi() % 3])
			if body.size.y > 40.0 and body.size.x > 60.0 and not hot:
				for c: Vector2 in [body.position + Vector2(4, 4), Vector2(body.end.x - 8, body.position.y + 4), Vector2(body.position.x + 4, body.end.y - 8), body.end - Vector2(8, 8)]:
					rs.canvas_item_add_rect(to, Rect2(c + Vector2(1.3, 1.3), Vector2(3, 3)), Color(0, 0, 0, 0.8 * fill.a))
					rs.canvas_item_add_rect(to, Rect2(c, Vector2(2.7, 2.7)), Color("7c869c"))

static var _font: Font

static func font() -> Font:
	if _font == null:
		_font = load("res://assets/font/pixel.ttf")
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

## Vết máu bắn trên góc khung. Không nhận chuột.
static func blood(k: int, at: Vector2, size := 90.0) -> TextureRect:
	var t := pic("ui_blood", Rect2(k * 50, 0, 50, 50), Vector2(size, size))
	t.position = at
	return t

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
