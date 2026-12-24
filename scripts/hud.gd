class_name Hud
extends CanvasLayer
## Thanh máu, đạn, đồng đội, thông báo và bảng kết quả.
var game: Game
var pain := 0.0
var show_debug := false
var menu_open := false
var _c := Control.new()
var _font: Font = ThemeDB.fallback_font
var _items: Texture2D = load("res://assets/img/items.png")
var _big := UI.label("", 58, UI.HOT)
var _sub := UI.label("", 22)
var _ban_t := 0.0
var _feed: Array = []     # [chữ, màu, thời gian]
var _toast := ""
var _toast_t := 0.0
var _link := ""
var _panel: Control
var _shown := -1
var _kbs := 0.0
var _kb_t := 0.0

func _ready() -> void:
	show_debug = Dev.has("debug")
	_c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw_hud)
	add_child(_c)
	for l: Label in [_big, _sub]:
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("101218"))
		l.add_theme_constant_override("outline_size", 10)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	_big.offset_top = 120
	_sub.offset_top = 196
	Net.link_changed.connect(func(t: String) -> void: _link = t)

func banner(a: String, b: String) -> void:
	_big.text = a
	_sub.text = b
	_ban_t = 3.2

func feed(t: String, c: Color) -> void:
	_feed.append([t, c, 5.0])
	if _feed.size() > 5:
		_feed.pop_front()

func toast(t: String) -> void:
	_toast = t
	_toast_t = 1.4

func _process(dt: float) -> void:
	_ban_t -= dt
	_big.modulate.a = clampf(_ban_t * 2.0, 0, 1)
	_sub.modulate.a = _big.modulate.a
	pain = maxf(0.0, pain - dt * 2.0)
	_toast_t -= dt
	for f: Array in _feed:
		f[2] -= dt
	_feed = _feed.filter(func(f: Array) -> bool: return f[2] > 0.0)
	_kb_t += dt
	if _kb_t >= 1.0:
		_kbs = Net.bytes_out / 1024.0 / _kb_t
		Net.bytes_out = 0
		_kb_t = 0.0
	var want := game.phase if game.phase >= Sim.WIPE else (9 if menu_open else -1)
	if want != _shown:
		_shown = want
		_open_panel(want)
	_c.queue_redraw()

func toggle_menu() -> void:
	menu_open = not menu_open

func _txt(p: Vector2, t: String, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	_c.draw_string_outline(_font, p, t, align, w, size, 6, Color(0.05, 0.06, 0.08, 0.9))
	_c.draw_string(_font, p, t, align, w, size, c)

func _bar(r: Rect2, k: float, c: Color) -> void:
	_c.draw_rect(r.grow(2), Color("0d1015"))
	_c.draw_rect(r, Color("262d36"))
	_c.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), c)

func _draw_hud() -> void:
	var me := game.mine()
	if me == null:
		return
	var s := _c.size
	var low := 0.35 if me.state == Sim.NORMAL and me.hp <= 30 else 0.0
	var a := maxf(pain * 0.5, low * (0.7 + 0.3 * sin(Time.get_ticks_msec() / 160.0)))
	if me.state == Sim.DOWNED:
		a = 0.5 if game.phase < Sim.WIPE else 0.0
	if a > 0.0:
		for i in 6:
			_c.draw_rect(Rect2(Vector2(i * 14, i * 14), s - Vector2(i * 28, i * 28)), Color(0.75, 0.08, 0.12, a * (1.0 - i / 6.0)), false, 14)
	# Góc trái dưới: máu, thể lực, medkit
	var y := s.y - 34
	_bar(Rect2(28, y - 40, 260, 22), me.hp / float(Tuning.HP_MAX), UI.GREEN if me.hp > 35 else UI.RED)
	_txt(Vector2(36, y - 23), "HP %d" % me.hp, 16, UI.TEXT)
	_bar(Rect2(28, y - 8, 260, 9), game.stamina / Tuning.STAMINA_MAX, Color("6fb7e8") if game.stamina >= Tuning.DODGE_COST else Color("4d6a80"))
	_c.draw_texture_rect_region(_items, Rect2(302, y - 46, 42, 42), Rect2(14, 0, 14, 14))
	_txt(Vector2(350, y - 16), "x%d" % me.medkits, 24, UI.TEXT if me.medkits > 0 else UI.RED)
	# Góc phải dưới: đạn
	if game.reload_t > 0.0:
		_txt(Vector2(s.x - 260, y - 24), "Đang nạp đạn", 20, UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 230)
		_bar(Rect2(s.x - 190, y - 8, 160, 8), 1.0 - game.reload_t / Tuning.RELOAD_TIME, UI.HOT)
	else:
		_txt(Vector2(s.x - 230, y), "%d" % game.mag, 46, UI.TEXT if game.mag > 8 else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, 130)
		_txt(Vector2(s.x - 92, y), "/ %d" % game.reserve, 22, UI.DIM if game.reserve > 0 else UI.RED)
	# Trên giữa: round
	var head := "Round %d/%d" % [game.round_no, Tuning.ROUNDS]
	var line := "Còn %d zombie" % game.left_n
	if game.phase == Sim.REST:
		line = "Round tiếp theo sau %d giây" % game.rest
	_txt(Vector2(0, 38), head, 24, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	_txt(Vector2(0, 64), line, 18, UI.HOT if game.phase == Sim.REST else UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	# Trái trên: đồng đội
	var ty := 40.0
	for t: Actor in game.actors.values():
		if t.me:
			continue
		_txt(Vector2(28, ty), t.who, 18, Tuning.COLORS[t.chr] if t.on else UI.DIM)
		var st := ""
		if not t.on:
			st = "Mất kết nối"
		elif t.state == Sim.DOWNED:
			st = "Gục! Còn %d giây" % t.bleed
		elif t.state == Sim.OUT:
			st = "Bị loại"
		if st != "":
			_txt(Vector2(28, ty + 20), st, 15, UI.RED if t.on else UI.DIM)
		else:
			_bar(Rect2(30, ty + 9, 130, 8), t.hp / float(Tuning.HP_MAX), UI.GREEN if t.hp > 35 else UI.RED)
			_txt(Vector2(172, ty + 19), "Medkit %d" % t.medkits, 14, UI.DIM)
		ty += 52
		if t.on and t.state != Sim.OUT:
			_arrow(t, s)
	# Phải trên: tin tức
	var fy := 40.0
	for f: Array in _feed:
		_txt(Vector2(s.x - 460, fy), f[0], 17, Color(f[1], clampf(f[2], 0, 1)), HORIZONTAL_ALIGNMENT_RIGHT, 432)
		fy += 25
	if game.phase < Sim.WIPE:
		_prompts(me, s)
	if _toast_t > 0.0:
		_txt(Vector2(0, s.y * 0.5 + 70), _toast, 20, Color(UI.GREEN, clampf(_toast_t * 2, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if _link != "":
		_c.draw_rect(Rect2(0, s.y * 0.5 - 44, s.x, 88), Color(0.05, 0.06, 0.08, 0.9))
		_txt(Vector2(0, s.y * 0.5 + 8), _link, 24, UI.HOT, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if show_debug:
		var d := "FPS %d   zombie %d   ping %d ms" % [Engine.get_frames_per_second(), game.zv.size(), Net.ping_ms()]
		if Net.is_host() and Net.sim:
			d += "   luật chơi %.1f ms/bước   gửi %.0f KB/s" % [Net.sim.step_ms, _kbs]
		_txt(Vector2(0, 90), d, 15, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, s.x)

## Mũi tên ở mép màn hình chỉ về đồng đội ngoài tầm nhìn.
func _arrow(t: Actor, s: Vector2) -> void:
	var p := t.get_global_transform_with_canvas().origin
	if Rect2(Vector2.ZERO, s).grow(-20).has_point(p):
		return
	var mid := s * 0.5
	var d := p - mid
	var k := minf((mid.x - 46) / maxf(absf(d.x), 1), (mid.y - 90) / maxf(absf(d.y), 1))
	var q := mid + d * k
	var n := d.normalized()
	var c: Color = UI.RED if t.state == Sim.DOWNED else Tuning.COLORS[t.chr]
	_c.draw_colored_polygon(PackedVector2Array([q + n * 15, q + n.orthogonal() * 9, q - n.orthogonal() * 9]), c)
	if t.state == Sim.DOWNED:
		_txt(q - n * 24 + Vector2(-14, 6), "%ds" % t.bleed, 17, UI.RED)

func _prompts(me: Actor, s: Vector2) -> void:
	var t := ""
	var c := UI.TEXT
	var prog := 0.0
	var alone: bool = game.actors.values().filter(func(x: Actor) -> bool: return x.on).size() == 1
	if me.state == Sim.DOWNED:
		if alone:
			t = "Giữ E để tự dùng Medkit (còn %d giây)" % me.bleed
		else:
			t = "Bạn bị hạ gục. Chờ đồng đội dùng Medkit cứu (còn %d giây)" % me.bleed
		prog = me.prog
	elif me.state == Sim.OUT:
		t = "Bạn sẽ trở lại với %d HP nếu đội qua Round này. Bấm chuột để đổi người xem" % Tuning.RETURN_HP
		c = UI.DIM
	else:
		var h := game._helping()
		if h:
			if me.medkits > 0:
				t = "Giữ E và đứng yên để cứu %s" % h.who
				prog = h.prog
			else:
				t = "Không có Medkit để cứu %s" % h.who
				c = UI.RED
	if t != "":
		_txt(Vector2(0, s.y - 130), t, 21, c, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if prog > 0.0:
		_bar(Rect2(s.x * 0.5 - 130, s.y - 116, 260, 12), prog, UI.GREEN)

func _open_panel(kind: int) -> void:
	if _panel:
		_panel.queue_free()
		_panel = null
	if kind < 0:
		return
	_panel = CenterContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(UI.BG, 0.96), UI.LINE, 2, 28))
	_panel.add_child(frame)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 480
	v.add_theme_constant_override("separation", 12)
	frame.add_child(v)
	var ttl: String = {Sim.WIPE: "CẢ ĐỘI ĐÃ GỤC", Sim.WIN: "QUA KHU VỰC!", 9: "Menu"}[kind]
	v.add_child(UI.label(ttl, 38, UI.RED if kind == Sim.WIPE else UI.HOT))
	if kind != 9:
		v.add_child(UI.label("Dừng ở Round %d/%d" % [game.round_no, Tuning.ROUNDS] if kind == Sim.WIPE else "Đội đã vượt qua cả %d Round" % Tuning.ROUNDS, 18, UI.DIM))
		var g := GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 34)
		v.add_child(g)
		for h: String in ["Người chơi", "Hạ zombie", "Cứu đồng đội", "Bị gục"]:
			g.add_child(UI.label(h, 16, UI.DIM))
		for r: Array in game.stats:
			g.add_child(UI.label(game.nm(r[0]), 19, Tuning.COLORS[game.actors[r[0]].chr] if game.actors.has(r[0]) else UI.TEXT))
			for k in [1, 2, 3]:
				g.add_child(UI.label(str(r[k]), 19))
		if Net.is_host():
			var again := UI.button("Chơi lại từ đầu khu vực", true)
			again.pressed.connect(Net.start_game)
			v.add_child(again)
		else:
			v.add_child(UI.label("Chờ host chọn chơi lại...", 18, UI.DIM))
	else:
		for l: String in ["WASD: di chuyển      Chuột: ngắm và bắn", "Space: né      R: nạp đạn      Giữ E: cứu đồng đội", "F11: toàn màn hình      F3: thông số      Esc: đóng menu"]:
			v.add_child(UI.label(l, 18, UI.DIM))
		var back := UI.button("Tiếp tục", true)
		back.pressed.connect(toggle_menu)
		v.add_child(back)
	var out := UI.button("Rời trận" if not Net.is_host() or Net.solo else "Đóng phòng")
	out.pressed.connect(Net.leave)
	v.add_child(out)
