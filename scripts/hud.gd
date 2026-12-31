class_name Hud
extends CanvasLayer
## Thanh máu, đạn, đồng đội, thông báo và bảng kết quả.
var game: Game
var pain := 0.0
var sick := 0.0           # màn hình xanh lên khi độc ngấm
var show_debug := false
var menu_open := false
var _c := Control.new()
var _font: Font = UI.font()
var _icons: Texture2D = Art.tex("skills", true)
var shop: ShopPanel
var _goods: Texture2D = Art.tex("shop", true)
var _guns: Texture2D = Art.tex("guns", true)
var _bagi: Texture2D = Art.tex("bag", true)
var _items: Texture2D = Art.tex("items", true)
var _face: Texture2D = Art.tex("faces", true)
var _big := UI.label("", 58, UI.HOT)
var _sub := UI.label("", 22)
var _ban_t := 0.0
var _feed: Array = []     # [chữ, màu, thời gian]
var _toast := ""
var _toast_t := 0.0
var _link := ""
var _panel: Control
var _shown := -1
var _kept: VBoxContainer
var _seen := ""
var _kbs := 0.0
var _kb_t := 0.0
var _mood := ColorRect.new()  # tối góc, nhiễu hạt, máu ở mép màn hình
var _low := 0.0
var _dread := 0.0
var _dim := ColorRect.new()  # màn hình tối đi khi thang máy chạy
var _fade := 1.0
var talk := Talk.new()

func _ready() -> void:
	show_debug = Dev.has("debug")
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw_hud)
	_c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shader/lens.gdshader")
	_mood.material = m
	add_child(_mood)
	add_child(_c)
	for l: Label in [_big, _sub]:
		l.set_anchors_preset(Control.PRESET_TOP_WIDE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("101218"))
		l.add_theme_constant_override("outline_size", 10)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.add_child(l)
	_dim.color = Color("07080b")
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	talk.game = game
	_c.add_child(talk)
	_big.offset_top = 120
	_sub.offset_top = 196
	Net.link_changed.connect(func(t: String) -> void: _link = t)
	if Dev.has("tab"):  # chụp thử một trang của bàn chế tạo
		open_shop.call_deferred(int(Dev.num("tab")))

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

func _fit() -> void:
	var s: float = Settings.v.hud / 100.0
	_c.scale = Vector2(s, s)
	_c.size = _c.get_viewport_rect().size / s

func _process(dt: float) -> void:
	_fit()
	_ban_t -= dt
	talk.size = _c.size
	var cut := is_instance_valid(game.intro)
	_c.visible = game.story == null or cut and game.intro.over()
	_c.modulate.a = game.intro.shown() if cut else 1.0
	var dark := game.ride >= 0.0 and game.ride < 0.5
	_fade = move_toward(_fade, 1.0 if dark else 0.0, dt * (2.2 if dark else 1.6))
	_dim.color.a = _fade
	_big.modulate.a = clampf(_ban_t * 2.0, 0, 1)
	_sub.modulate.a = _big.modulate.a
	pain = maxf(0.0, pain - dt * 2.0)
	sick = maxf(0.0, sick - dt * 1.4)
	_lens(dt)
	_toast_t -= dt
	for f: Array in _feed:
		f[2] -= dt
	_feed = _feed.filter(func(f: Array) -> bool: return f[2] > 0.0)
	_kb_t += dt
	if _kb_t >= 1.0:
		_kbs = Net.bytes_out / 1024.0 / _kb_t
		Net.bytes_out = 0
		_kb_t = 0.0
	var want := game.phase if game.phase in [Sim.WIPE, Sim.WIN] and game.story == null else (9 if menu_open else -1)
	if want != _shown:
		_shown = want
		_open_panel(want)
	if want in [Sim.WIPE, Sim.WIN]:
		_fill_kept()
	_c.queue_redraw()

## Màng phủ cả màn hình: tối góc, nhiễu hạt, máu dâng ở mép khi yếu, xanh lên khi ngấm độc.
func _lens(dt: float) -> void:
	var me := game.mine()
	var want := 0.0
	if me and game.phase < Sim.WIPE:
		want = 1.0 if me.state == Sim.DOWNED else clampf(1.0 - me.hp / (me.max_hp * 0.42), 0.0, 1.0) * 0.8 if me.state == Sim.NORMAL else 0.0
	_low = move_toward(_low, want, dt * 1.6)
	var m := _mood.material as ShaderMaterial
	m.set_shader_parameter("blood", _low)
	m.set_shader_parameter("hit", pain)
	m.set_shader_parameter("beat", Sfx.beat)
	m.set_shader_parameter("tox", clampf(maxf(sick * 0.7, (0.25 if me and me.sick else 0.0) + (me.tox * 0.55 if me else 0.0)), 0.0, 1.0) if game.swamp else 0.0)
	var f := game.fear() if me and me.state == Sim.NORMAL else 0
	_dread = move_toward(_dread, [0.0, 0.4, 1.0][f], dt * 1.2)
	m.set_shader_parameter("dread", _dread)
	Sfx.danger = maxf(_low, _dread * 0.8)
	_mood.visible = DisplayServer.get_name() != "headless"

func zoom() -> float:
	return _c.scale.x

func toggle_menu() -> void:
	menu_open = not menu_open

func open_shop(tab := 0) -> void:
	shop = ShopPanel.new()
	shop.tab = tab
	shop.game = game
	add_child(shop)

func close_shop() -> void:
	if shop:
		shop.queue_free()
		shop = null

func open_settings() -> void:
	var p := SettingsPanel.new()
	p.closed.connect(func() -> void: _shown = -2)  # vẽ lại menu vì phím có thể đã đổi
	add_child(p)

func _txt(p: Vector2, t: String, size: int, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	_c.draw_string_outline(_font, p, t, align, w, size, 6, Color(0.05, 0.06, 0.08, 0.9))
	_c.draw_string(_font, p, t, align, w, size, c)

func _bar(r: Rect2, k: float, c: Color) -> void:
	_c.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.55))
	_c.draw_rect(r, Color(0.16, 0.17, 0.19, 0.55))
	var w := r.size.x * clampf(k, 0, 1)
	if w > 0.5:
		_c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), c)
		_c.draw_rect(Rect2(r.position, Vector2(w, maxf(1.0, r.size.y * 0.22))), c.lightened(0.28))
		_c.draw_rect(Rect2(r.position.x + w - 2.0, r.position.y, 2.0, r.size.y), c.lightened(0.6))
	if r.size.y >= 14.0:   # chia bốn đoạn
		for i in 3:
			_c.draw_rect(Rect2(r.position.x + r.size.x * (i + 1) / 4.0, r.position.y, 2.0, r.size.y), Color(0, 0, 0, 0.55))

func _frame(r: Rect2, c := UI.LINE, fill := Color(0.05, 0.058, 0.07, 0.62)) -> void:
	_c.draw_style_box(UI.box(fill, c, 2), r)

## Ô đồ dùng ở thanh dưới: hình, phím và số lượng.
func _slot(p: Vector2, tex: Texture2D, from: Rect2, key: String, n: String, on: bool, c := UI.LINE) -> void:
	_frame(Rect2(p, Vector2(58, 62)), c)
	_c.draw_texture_rect_region(tex, Rect2(p + Vector2(9, 11), Vector2(40, 40)), from, Color.WHITE if on else Color(0.45, 0.45, 0.5))
	_txt(p + Vector2(7, 18), key, 16, UI.HOT if on else UI.DIM)
	_txt(p + Vector2(0, 57), n, 18, UI.TEXT if on else UI.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 51)

func _draw_hud() -> void:
	var me := game.mine()
	if me == null or _c.size.x < 200.0:
		return
	var s := _c.size
	# Góc trái dưới: chân dung, máu, thể lực, giáp, độc
	var o := Vector2(18, s.y - 112)
	var hue: Color = Tuning.COLORS[me.chr]
	_frame(Rect2(o, Vector2(388, 96)))
	var mood := 1 if me.hp <= me.max_hp * 0.35 or me.state != Sim.NORMAL else 2 if me.marks & Skills.M_BOOST else 0
	_c.draw_rect(Rect2(o + Vector2(8, 8), Vector2(80, 80)), hue.darkened(0.35))
	_c.draw_texture_rect_region(_face, Rect2(o + Vector2(10, 10), Vector2(76, 76)), Rect2(mood * 68, me.chr * 68, 68, 68), Color(1, 0.5 + 0.5 * (1.0 - pain), 0.5 + 0.5 * (1.0 - pain)))
	_txt(o + Vector2(100, 24), Tuning.CHARS[me.chr].to_upper(), 18, hue)
	_txt(o + Vector2(100, 24), "%d/%d" % [me.hp, me.max_hp], 18, UI.TEXT if me.hp > me.max_hp * 0.35 else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, 276)
	var mine := game.my_bank()
	_bar(Rect2(o + Vector2(102, 33), Vector2(272, 18)), me.hp / float(me.max_hp), Color("c8302c") if me.hp > me.max_hp * 0.35 or fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3 else Color("ff6a4a"))
	if mine[1] > 0:
		_c.draw_rect(Rect2(o + Vector2(102, 33), Vector2(272.0 * mine[1] / (Tuning.VEST_HEAVY if mine[3] else Tuning.VEST_MAX), 5)), Color("b4bccb") if mine[3] else Color("7fa3c0"))
	_bar(Rect2(o + Vector2(102, 57), Vector2(272, 7)), game.stamina / game.max_stamina(), Color("4f93cc") if game.stamina >= Tuning.DODGE_COST else Color("3a5266"))
	var fear := game.fear()
	var blink := fmod(Time.get_ticks_msec() / 1000.0, 0.4) < 0.2
	var sb := Rect2(o + Vector2(102, 69), Vector2(272, 7))
	_bar(sb, me.stress / 100.0, Color("ffffff") if fear == 2 and blink else [Color("8a7f9e"), Color("d08a3a"), Color("d8402e")][fear])
	for k: float in Tuning.STRESS_AT:
		_c.draw_rect(Rect2(sb.position.x + sb.size.x * k / 100.0, sb.position.y, 2, sb.size.y), Color("0d1015"))
	var ill: Array = []   # những gì đang hành người chơi, viết phía trên khung
	if me.marks & Skills.M_CORE:
		_c.draw_texture_rect_region(_items, Rect2(o + Vector2(0, -40), Vector2(36, 36)), Rect2(32, 0, 16, 16))
	if me.gash:
		ill.append(["CHẢY MÁU, giữ %s để băng" % Settings.key_name("use"), UI.RED if blink else Color("ff8a6a")])
	if game.swamp:
		var full := me.tox >= 0.99
		_bar(Rect2(o + Vector2(102, 81), Vector2(272, 7)), me.tox, Color("d8ff6a") if full and blink else Swamp.TOXIC)
		if me.tox > 0.3 or me.sick:
			ill.append(["NHIỄM ĐỘC, ĐANG MẤT MÁU" if full else "Nhiễm độc %d%%" % int(me.tox * 100), UI.RED if full else Swamp.TOXIC])
	if fear > 0:
		ill.append([["Lo lắng: bắn tản", "HOẢNG LOẠN: bắn tản, nạp chậm"][fear - 1], [Color("f0a84a"), UI.RED][fear - 1]])
	if ill.is_empty() and me.marks & Skills.M_CORE:
		ill.append(["Phoenix Core", UI.HOT])
	var sx := o.x + (42.0 if me.marks & Skills.M_CORE else 4.0)
	for x: Array in ill:
		_txt(Vector2(sx, o.y - 10), x[0], 17, x[1])
		sx += _font.get_string_size(x[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0
	# Dãy ô: Medkit, kỹ năng, lựu đạn, bẫy
	var q := Vector2(o.x + 398, o.y + 34)
	_slot(q, _items, Rect2(16, 0, 16, 16), Settings.key_name("heal"), "%d" % me.medkits, me.medkits > 0, UI.GREEN.darkened(0.3) if me.medkits > 0 and me.hp < me.max_hp else UI.LINE)
	_skill_box(me, q + Vector2(64, 0))
	_slot(q + Vector2(128, 0), _goods, Rect2((8 if Items.reg else 2) * 16, 0, 16, 16), Settings.key_name("nade"), "%d" % mine[2], mine[2] > 0)
	_traps(q + Vector2(192, 0))
	_arms(s)
	_good(6, Vector2(s.x - 226, 12), 24)
	_txt(Vector2(s.x - 198, 31), "%d PC" % mine[0], 19, Color("f0c04a"))
	_good(7, Vector2(s.x - 112, 12), 24)
	_txt(Vector2(s.x - 84, 31), "%d TF" % game.bank.tf, 19, Color("6fb7e8"))
	_txt(Vector2(20, 20), "v" + Door.version(), 14, UI.DIM)
	if game.phase == Sim.PLAY and game.mire:
		_cross(me)
	elif game.phase == Sim.PLAY:  # thanh Tự tin: đầy thì khán giả đòi thêm quái
		var full := game.pride >= 95 or game.on_show
		_txt(Vector2(98, 20), "KHÁN GIẢ ĐÒI MÁU" if game.on_show else "Tự tin", 14, UI.RED if game.on_show else UI.HOT if full else UI.DIM)
		var from := 236.0 if game.on_show else 146.0
		_bar(Rect2(from, 10, 120, 9), game.pride / 100.0, Color("ffcf4a") if not full or fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25 else UI.RED)
		for i in Tuning.SHOW_MAX:
			var r := Rect2(from + 130 + i * 14, 9, 10, 10)
			_c.draw_rect(r, UI.RED if i < game.hype else Color("20262e"))
			_c.draw_rect(r, UI.LINE, false, 1.0)
		_cross(me)
		for x: Array in game.nags:
			var body: Vector2 = Vector2(_c.size.x * 0.5, _c.size.y * 0.62) if game.v3 else game.get_global_transform_with_canvas() * (game.pos + Vector2(0, -18)) / _c.scale
			var way: Vector2 = (x[0] - game.pos).normalized()
			if game.v3:
				way = way.rotated(-PI / 2 - game.v3.aim())
			var tip: Vector2 = body + way * (74.0 + 5.0 * sin(Time.get_ticks_msec() / 60.0))
			_c.draw_colored_polygon(PackedVector2Array([tip + way * 20, tip + way.orthogonal() * 11, tip - way.orthogonal() * 11]), Color("ffcf4a"))
	# Trên giữa: round
	var defend := game.defending()
	var head := "%s/%d: %s" % [Tuning.spot(game.round_no), Tuning.ROUNDS, Tuning.FLOORS[game.round_no]]
	if game.diff > 0:
		head += " (%s)" % Tuning.DIFFS[game.diff]
	var line := "Còn %d zombie" % game.left_n
	var ready := game.phase == Sim.REST or game.phase == Sim.CLEAR
	if ready:
		if game.phase == Sim.REST:
			head = "Phòng nghỉ"
		line = _boarding()
		_pointer(game.arena.lift.get_center(), s, UI.GREEN, "Cửa lớn" if game.swamp else "Thang máy")
	elif game.phase == Sim.LOST:
		line = "Thuyền đã chìm" if game.swamp else "Máy phát điện bị phá"
	elif defend:
		line = "Đợt %d/3. Giữ máy phát điện thêm %d giây" % [game.aux[0] + 1, game.rest]
		if game.aux[3] > 0:
			line = "Nghỉ %d giây trước đợt %d. Máy không tự hồi, một người ra sửa đi" % [game.aux[3], game.aux[0] + 1]
		if game.aux[1] > 0:
			var twin: bool = game.aux[4] > 0 and game.aux[5] > 0
			line = "MÁY QUÁ TẢI! Vặn %s đang sáng, còn %d giây" % ["HAI van" if twin else "van", game.aux[1]]
			for k in 2:
				if game.aux[4 + k] > 0:
					_pointer(game.arena.spots_of(Arena.VALVE)[game.aux[4 + k] - 1], s, Color("ff7a4a"), "Van")
					_bar(Rect2(s.x * 0.5 - 150, 96 + k * 9, 300, 6), game.aux[2 + k * 4] / 255.0, UI.HOT)
		var k := game.gen.frac
		_bar(Rect2(s.x * 0.5 - 150, 78, 300, 12), k, UI.RED if k < 0.35 else Color("6ff2d0"))
		_pointer(Arena.GEN, s, UI.RED if k < 0.35 else Color("6ff2d0"), "%d%%" % int(k * 100))
	elif game.boss and game.phase == Sim.PLAY:
		head = "The Furnace Warden, giai đoạn %d" % game.boss.stage
		line = _boss_line(s)
		_bar(Rect2(s.x * 0.5 - 220, 78, 440, 14), game.boss.hp, UI.RED)
		for k: float in [Tuning.BOSS_FLOOR[1], Tuning.BOSS_FLOOR[2]]:
			_c.draw_rect(Rect2(s.x * 0.5 - 220 + 440.0 * k, 78, 2, 14), Color("0d1015"))
		_bar(Rect2(s.x * 0.5 - 220, 98, 440, 7), game.boss.armor, Color("98a1aa"))
		_pointer(game.boss.position, s, UI.RED, "Boss")
	elif game.phase == Sim.PLAY and game.round_no == 1:
		var left := 0
		var at := game.arena.spots_of(Arena.SWITCH)
		for k in at.size():
			if game.aux[k] < 255:
				left += 1
				_pointer(at[k], s, Color("ff9a5a"), "Cầu dao")
		line = "Còn %d cầu dao chưa bật" % left
		if game.aux[4] > 0:
			line = "CÒI HÚ! Cả đàn đang tới" + (". Thang máy sẽ xuống sau %d giây" % game.aux[4] if left == 0 else "")
		if game.aux[3] > 0:
			line = "Cầm cự! Thang máy tới sau %d giây" % game.aux[3]
			_bar(Rect2(s.x * 0.5 - 150, 78, 300, 8), 1.0 - game.aux[3] / Tuning.CALL_TIME, UI.GREEN)
	elif game.phase == Sim.PLAY and game.round_no == 2:
		line = _line_line(s)
	elif game.phase == Sim.PLAY and game.round_no == 4:
		line = _cellar_line(s)
	elif game.swamp and game.phase == Sim.PLAY:
		if game.mire:
			head = game.mire.title()
		line = game.swamp.line(self, s)
	for w: EliteView in game.elites.values():
		_pointer(w.position, s, UI.RED, "Tái Sinh" if game.swamp else "Bọc Giáp")
	for d: Sprite2D in game.drops.values():
		if d.frame == Sim.D_SAFE and (game.phase == Sim.CLEAR or game.phase == Sim.PLAY and d.position.distance_to(game.pos) < 460.0):
			_pointer(d.position, s, Color("7be0ff"), "Két")
		elif d.frame in [Sim.D_PRINT, Sim.D_SAMPLE]:
			_pointer(d.position, s, Color("d79bff"), "Bản vẽ" if d.frame == Sim.D_PRINT else "Mẫu vật")
	if game.swamp and game.swamp.debt.size() == 2 and game.phase == Sim.PLAY and game.swamp.debt[0] > 0:
		var d: Array = game.swamp.debt
		_txt(Vector2(0, 148), "Nợ nhầy %d/%d: hạ đủ thì con mẹ tới đòi" % d, 17, UI.RED if d[1] - d[0] <= 2 else Swamp.TOXIC, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	_txt(Vector2(0, 36), head.to_upper(), 28, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	_txt(Vector2(0, 62), line, 19, UI.GREEN if ready else UI.HOT if defend or (game.boss and game.boss.open) else UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	# Trái trên: đồng đội
	var ty := 42.0
	for t: Actor in game.actors.values():
		if t.me:
			continue
		_c.draw_rect(Rect2(20, ty - 15, 42, 42), (Tuning.COLORS[t.chr] if t.on else UI.DIM).darkened(0.3))
		_c.draw_texture_rect_region(_face, Rect2(22, ty - 13, 38, 38), Rect2((68 if t.state != Sim.NORMAL or t.hp < t.max_hp * 0.35 else 0), t.chr * 68, 68, 68), Color.WHITE if t.on and t.state != Sim.OUT else Color(0.35, 0.35, 0.4))
		_txt(Vector2(70, ty), t.who, 18, Tuning.COLORS[t.chr] if t.on else UI.DIM)
		var st := ""
		if not t.on:
			st = "Mất kết nối"
		elif t.state == Sim.DOWNED:
			st = "Gục! Còn %d giây" % t.bleed
		elif t.state == Sim.OUT:
			st = "Bị loại, cần Medkit" if game.mire else "Bị loại"
		if st != "":
			_txt(Vector2(70, ty + 20), st, 16, UI.RED if t.on else UI.DIM)
		else:
			_bar(Rect2(72, ty + 10, 120, 8), t.hp / float(t.max_hp), Color("c8302c") if t.hp > t.max_hp * 0.35 else Color("ff6a4a"))
			_c.draw_texture_rect_region(_items, Rect2(200, ty + 3, 18, 18), Rect2(16, 0, 16, 16))
			_txt(Vector2(221, ty + 20), "%d" % t.medkits, 17, UI.DIM)
			if t.stress > 5.0:
				_c.draw_rect(Rect2(72, ty + 22, 120.0 * t.stress / 100.0, 3), Color("d8402e") if t.stress >= Tuning.STRESS_AT[1] else Color("d08a3a") if t.stress >= Tuning.STRESS_AT[0] else Color("8a7f9e"))
			if t.gash:
				_txt(Vector2(262, ty + 20), "Chảy máu", 15, UI.RED)
			if t.marks & Skills.M_CORE:
				_c.draw_texture_rect_region(_items, Rect2(238, ty + 1, 21, 21), Rect2(32, 0, 16, 16))
		ty += 52
		if t.on and t.state != Sim.OUT:
			_arrow(t, s)
	# Phải trên: tin tức
	var fy := 84.0
	for f: Array in _feed:
		_txt(Vector2(s.x - 460, fy), f[0], 17, Color(f[1], clampf(f[2], 0, 1)), HORIZONTAL_ALIGNMENT_RIGHT, 432)
		fy += 25
	if game.phase < Sim.WIPE:
		_prompts(me, s)
	if game.puzzle:
		_puzzle(game.puzzle, s)
	if _toast_t > 0.0:
		_txt(Vector2(0, s.y * 0.5 + 70), _toast, 20, Color(UI.GREEN, clampf(_toast_t * 2, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if _link != "":
		_c.draw_rect(Rect2(0, s.y * 0.5 - 44, s.x, 88), Color(0.05, 0.06, 0.08, 0.9))
		_txt(Vector2(0, s.y * 0.5 + 8), _link, 24, UI.HOT, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if show_debug:
		var d := "FPS %d   zombie %d   ping %d ms" % [Engine.get_frames_per_second(), game.zv.size(), Net.ping_ms()]
		if Net.is_host() and Net.sim:
			d += "   luật chơi %.1f ms/bước   gửi %.0f KB/s" % [Net.sim.step_ms, _kbs]
		_txt(Vector2(0, 130), d, 15, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, s.x)

## Mũi tên ở mép màn hình chỉ về đồng đội ngoài tầm nhìn.
func _arrow(t: Actor, s: Vector2) -> void:
	var down := t.state == Sim.DOWNED
	_pointer(t.position, s, UI.RED if down else Tuning.COLORS[t.chr], "%ds" % t.bleed if down else "")

## Tâm ngắm giữa màn hình: khe hở đúng bằng độ tản thật của phát đạn tiếp theo.
func _cross3() -> void:
	var v := game.v3
	if v.film or v.aiming() and v._aimk > 0.6 and game.guns[game.gi] != Items.FLAME or v.gun and not v.gun.visible and v.scope() < 0.5:
		return
	var to := _c.size * 0.5
	if game.fear() == 2:
		to += Vector2(randf_range(-3, 3), randf_range(-3, 3))
	var k := _c.size.y * 0.5 / tan(deg_to_rad(v.cam.fov) * 0.5)
	var gap := clampf(tan(game.spread() if game.guns[game.gi] != Items.SHOTGUN else Tuning.G_SPREAD[1] * 0.6) * k, 4.0, 120.0) + 3.0
	var c: Color = Settings.CROSS[clampi(Settings.v.cross_color, 0, 4)]
	c = [Color(c, 0.9), Color(1, 0.75, 0.4, 0.9), Color(1, 0.4, 0.3, 0.95)][game.fear()]
	var l: float = 9.0 * Settings.v.cross_size / 100.0
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_c.draw_line(to + d * (gap - 1.0), to + d * (gap + l + 1.0), Color(0, 0, 0, 0.55), 4.0)
		_c.draw_line(to + d * gap, to + d * (gap + l), c, 2.0)
	_c.draw_circle(to, 1.6, c)

func _pointer(at: Vector2, s: Vector2, c: Color, note: String) -> void:
	var p := game.screen(at, 1.2) / _c.scale
	if Rect2(Vector2.ZERO, s).grow(-20).has_point(p):
		if game.v3:      # mục tiêu nằm trong tầm nhìn nhưng có thể khuất sau tường: đánh dấu kèm khoảng cách
			var far := at.distance_to(game.pos) / 16.0
			var k := clampf((far - 2.5) / 3.0, 0.0, 0.9)
			if note in ["Boss", "Bắn!"] and game.v3.land.sees(game.v3.eye, game.v3.at3(at, 1.6)):
				k = 0.0
			if k > 0.0:
				var m := PackedVector2Array([p + Vector2(0, -9), p + Vector2(9, 0), p + Vector2(0, 9), p + Vector2(-9, 0)])
				_c.draw_colored_polygon(m, Color(0.03, 0.04, 0.05, k * 0.7))
				m.append(m[0])
				_c.draw_polyline(m, Color(c, k), 2.5)
				var t := ("%s %d m" % [note, roundi(far)]).strip_edges()
				_txt(p + Vector2(-60, 28), t, 15, Color(c, k), HORIZONTAL_ALIGNMENT_CENTER, 120)
		return
	var mid := s * 0.5
	var d := p - mid
	if d.length() < 1.0:
		return
	var k := minf((mid.x - 46) / maxf(absf(d.x), 1), (mid.y - (130 if d.y > 0.0 else 100)) / maxf(absf(d.y), 1))
	var q := mid + d * k
	var n := d.normalized()
	_c.draw_colored_polygon(PackedVector2Array([q + n * 15, q + n.orthogonal() * 9, q - n.orthogonal() * 9]), c)
	if note != "":
		_txt(q - n * 28 + Vector2(-16, 6), note, 17, c)

## Ô kỹ năng: biểu tượng, phím bấm, mức hồi và trạng thái đang có.
func _skill_box(me: Actor, p: Vector2) -> void:
	var c: Color = Tuning.COLORS[me.chr]
	var ok := me.ready_skill()
	var boost := me.marks & Skills.M_BOOST != 0
	var rig: int = Net.roster[me.slot].get("rig", 0)
	var icon: int = [0, 1 + rig, 4, 5][me.chr]
	_frame(Rect2(p, Vector2(58, 62)), c if ok or boost else UI.LINE)
	_c.draw_texture_rect_region(_icons, Rect2(p + Vector2(9, 11), Vector2(40, 40)), Rect2(icon * 16, 0, 16, 16), Color.WHITE if ok or boost else Color(0.5, 0.5, 0.55))
	if not ok or boost:
		_c.draw_rect(Rect2(p + Vector2(4, 4), Vector2(50, 54.0 * (1.0 - me.meter))), Color(0.02, 0.02, 0.04, 0.75))
	elif me.chr == Skills.KENZA and me.meter < 0.995:
		_c.draw_rect(Rect2(p + Vector2(4, 55), Vector2(50 * me.meter, 3)), c)
	if me.chr == Skills.KENZA:
		_txt(p + Vector2(0, 57), "%d" % me.charges(), 18, UI.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 51)
	_txt(p + Vector2(7, 18), Settings.key_name("skill"), 16, UI.HOT if ok else UI.DIM)
	var st := ""
	var sc := c
	if boost:
		st = "Đang cuồng nộ" if me.chr == Skills.BUCKER else "Đang tăng tốc"
	elif me.marks & Skills.M_AFTER:
		st = "Kiệt sức" if me.chr == Skills.BUCKER else "Dễ mất máu"
		sc = UI.RED
	elif me.marks & Skills.M_GUARD:
		st = "Bất khuất"
	elif me.chr == Skills.BUCKER and not ok:
		st = "Cuồng nộ %d%%" % int(me.meter * 100)
		sc = UI.DIM
	if st != "":
		_txt(p + Vector2(-60, -8), st, 17, sc, HORIZONTAL_ALIGNMENT_CENTER, 178)

## Bẫy gai và mìn: chỉ hiện khi có.
func _traps(p: Vector2) -> void:
	var bag: Array = game.my_bag().bag
	for k in 2:
		var n: int = bag[Items.SPIKE + k]
		if n < 1:
			continue
		_slot(p, _bagi, Rect2((Items.SPIKE + k) * 16, 0, 16, 16), Settings.key_name(["spike", "mine"][k]), "%d" % n, true)
		p.x += 64

## Hai khẩu súng đang mang và mức tải.
func _arms(s: Vector2) -> void:
	var g: int = game.guns[game.gi]
	var wide := s.x > 1130.0
	var w := 330.0 if wide else 210.0
	var o := Vector2(s.x - w - 18, s.y - 112)
	_frame(Rect2(o, Vector2(w, 96)))
	if wide and g >= 0:
		_c.draw_texture_rect_region(_guns, Rect2(o + Vector2(14, 14), Vector2(168, 56)), Rect2(g * 30, game.my_bag().fit[g] * 10, 30, 10))
		_txt(o + Vector2(16, 87), "%s. %s" % [Settings.key_name("gun%d" % (game.gi + 1)), Tuning.GUNS[g]], 17, UI.DIM)
	if game.reload_t > 0.0:
		_txt(o + Vector2(0, 42), "Nạp đạn", 22, UI.HOT, HORIZONTAL_ALIGNMENT_RIGHT, w - 18)
		_bar(Rect2(o + Vector2(w - 136, 56), Vector2(118, 8)), 1.0 - game.reload_t / (Tuning.G_RELOAD[game.guns[game.gi]] * game.slack()), UI.HOT)
	else:
		_txt(o + Vector2(0, 56), "%d" % game.mag, 54, UI.TEXT if game.mag > game.full() * 0.27 else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, w - 18)
		_txt(o + Vector2(0, 84), "/ %d" % game.reserve, 22, UI.DIM if game.reserve > 0 else UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, w - 18)
	var h: int = game.guns[1 - game.gi]   # khẩu còn lại
	if h >= 0:
		var p := Vector2(s.x - 142, o.y - 42)
		_frame(Rect2(p, Vector2(124, 36)))
		_c.draw_texture_rect_region(_guns, Rect2(p + Vector2(28, 3), Vector2(90, 30)), Rect2(h * 30, game.my_bag().fit[h] * 10, 30, 10), Color(0.6, 0.6, 0.65))
		_txt(p + Vector2(8, 24), Settings.key_name("gun%d" % (2 - game.gi)), 17, UI.DIM)
	var b := game.burden()
	if b > 0:
		_c.draw_texture_rect_region(_bagi, Rect2(o.x - 40, o.y + 60, 30, 30), Rect2(13 * 16, 0, 16, 16))
		_txt(Vector2(o.x - 130, o.y + 50), ["", "Hơi nặng", "Nặng", "QUÁ TẢI"][b], 17, [UI.DIM, Color("f0c04a"), UI.HOT, UI.RED][b], HORIZONTAL_ALIGNMENT_RIGHT, 122)

## Bốn vạch quanh tâm ngắm nở ra theo độ tản của phát bắn tiếp theo.
func _cross(me: Actor) -> void:
	if me.state != Sim.NORMAL or shop or menu_open or game.puzzle or me.marks & Skills.M_CARRY and not game.free_hands() or game.guns[game.gi] < 0:
		return
	if game.v3:
		return _cross3()
	var to := game.get_viewport().get_mouse_position() / _c.scale
	var gun: Vector2 = game.get_global_transform_with_canvas() * (game.pos + Fx.UP) / _c.scale
	if game.bot:
		to = gun + Vector2.from_angle(game.aim) * 260.0
	if game.fear() == 2:
		to += Vector2(randf_range(-3, 3), randf_range(-3, 3))
	var gap := clampf(tan(game.spread()) * gun.distance_to(to), 5.0, 90.0) + 7.0
	var c: Color = [Color(1, 0.96, 0.8, 0.75), Color(1, 0.75, 0.4, 0.8), Color(1, 0.4, 0.3, 0.9)][game.fear()]
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		_c.draw_line(to + d * gap, to + d * (gap + 8.0), Color(0, 0, 0, 0.6), 4.0)
		_c.draw_line(to + d * gap, to + d * (gap + 8.0), c, 2.0)

func _good(i: int, at: Vector2, size: float, a := 1.0) -> void:
	_c.draw_texture_rect_region(_goods, Rect2(at, Vector2(size, size)), Rect2(i * 16, 0, 16, 16), Color(1, 1, 1, a))

func _prompts(me: Actor, s: Vector2) -> void:
	var t := ""
	var c := UI.TEXT
	var prog := 0.0
	var alone: bool = game.actors.values().filter(func(x: Actor) -> bool: return x.on).size() == 1
	if me.marks & Skills.M_PIN:
		t = "BẤM %s LIÊN TỤC ĐỂ THOÁT!" % Settings.key_name("use")
		c = UI.RED
	elif game.hooked >= 0 and me.state == Sim.NORMAL:
		t = ("BỊ RỄ KÉO! BẤM %s LIÊN TỤC" if game.swamp else "BỊ MÓC XÍCH! BẤM %s LIÊN TỤC") % Settings.key_name("use")
		c = UI.RED
	elif me.state == Sim.DOWNED:
		if alone:
			t = "%s để dùng Medkit tự đứng dậy (còn %d giây)" % [_use_text(), me.bleed]
		else:
			t = "Bạn bị hạ gục. Chờ đồng đội tới cứu (còn %d giây)" % me.bleed
		prog = me.prog
	elif me.state == Sim.OUT:
		t = "Đồng đội còn kéo bạn dậy được, tốn 1 Medkit và %d giây. Bấm chuột để đổi người xem" % int(Tuning.MB_SAVE) if game.mire else "Bạn sẽ trở lại với %d HP nếu đội xong nhiệm vụ này. Bấm chuột để đổi người xem" % Tuning.RETURN_HP
		prog = me.prog
		c = UI.DIM
	elif game.healing:
		t = "Đang dùng Medkit. Không bắn được, lăn thì phải làm lại"
		prog = me.prog
		c = UI.GREEN
	else:
		var h := game._helping()
		var hurt := game.bleeder()
		if hurt and h == null and game.use_target() == "bandage":
			t = "%s và đứng yên để băng %s" % [_use_text(), "vết thương" if hurt.me else "cho " + hurt.who]
			prog = hurt.prog
			c = UI.RED
		elif (me.hp <= me.max_hp * 0.4 or me.tox > 0.85) and me.medkits > 0 and h == null and game.use_target() in ["", "wait", "shop", "putdown"]:
			t = ("%s %s để dùng Medkit giải độc và hồi máu" if me.tox > 0.85 else "%s %s để dùng Medkit hồi máu") % ["Bấm" if Settings.v.use_toggle else "Giữ", Settings.key_name("heal")]
			c = UI.GREEN
		elif h:
			t = ("%s và đứng yên để kéo %s dậy. Tốn 1 Medkit và %d giây" % [_use_text(), h.who, int(Tuning.MB_SAVE)]) if h.state == Sim.OUT else "%s và đứng yên để cứu %s. Không tốn Medkit" % [_use_text(), h.who]
			prog = h.prog
		elif game.swamp and game.phase == Sim.PLAY and game.use_target() not in ["", "core", "crate", "safe"]:
			var x: Array = game.swamp.prompt(game.use_target())
			t = x[0]
			prog = x[1]
			c = x[2]
		elif game.use_target() == "core":
			t = "%s để nhận Phoenix Core. Bàn với đồng đội trước" % _use_text()
			c = UI.HOT
		elif game.use_target() == "fix":
			t = "%s và đứng yên để sửa máy phát điện" % _use_text() if game.online() < Tuning.PRESS_FROM else "Bấm %s để sửa máy bằng cách giữ áp suất" % Settings.key_name("use")
			prog = game.gen.frac
		else:
			match game.use_target():
				"switch":
					t = "%s và đứng yên để bật cầu dao" % _use_text()
				"power":
					t = "Bấm %s chơi canh kim để hồi 2 cột điện" % Settings.key_name("use")
					c = UI.HOT
				"crane":
					t = "BẤM %s ĐỂ THẢ CONTAINER!" % Settings.key_name("use")
					c = UI.GREEN
				"wait":
					t = "Cần cẩu đang kéo container mới" if not game.aux[0] & 8 else "Chờ Boss đi vào ô đánh dấu rồi thả container"
					c = UI.DIM
				"part":
					t = "Bấm %s để mang linh kiện. Khi mang thì không bắn được" % Settings.key_name("use")
				"putdown":
					t = "Mang về bàn máy, hoặc bấm %s để ném cho đồng đội" % Settings.key_name("use")
					c = Color("7be0ff")
				"catch":
					t = "%s và ĐI THEO bánh răng để gỡ nó ra" % _use_text()
					prog = game.aux[3] / 255.0
					c = UI.GREEN
				"hold":
					t = "%s và đứng yên để giữ cần gạt" % _use_text()
					c = Color("7be0ff")
				"weld":
					t = "%s và đứng yên để hàn" % _use_text()
					c = Color("7be0ff")
				"valve":
					t = "%s và đứng yên để vặn van" % _use_text()
					prog = game.aux[2 if game.near_spot(Arena.VALVE) == game.aux[4] - 1 else 6] / 255.0
					c = UI.HOT
				"fit":
					t = "Bấm %s để ghép linh kiện" % Settings.key_name("use")
					c = UI.HOT
				"button":
					t = "Bấm %s để GIÁNG MÁY DẬP" % Settings.key_name("use")
					c = UI.GREEN
				"pressing":
					t = "Máy dập đang nâng lên"
					c = UI.DIM
				"read":
					t = "Mã bạn đọc được:  %s" % "  ".join(game.known_code().split("")) + (". Báo cho đồng đội!" if game.aux[6] > 0 else "")
					c = Color("8dff9f")
				"pad":
					t = "Bấm %s để nhập mã. Bạn biết: %s" % [Settings.key_name("use"), " ".join(game.known_code().split(""))]
					c = UI.HOT
				"wires":
					t = "Bấm %s để nối dây" % Settings.key_name("use")
					c = UI.HOT
				"crate":
					t = "Bấm %s để mở thùng đồ" % Settings.key_name("use")
					c = Color("f0c04a")
				"safe":
					t = "%s và đứng yên để mở két%s" % [_use_text(), ". Tiếng khoan kéo zombie tới" if game.phase == Sim.PLAY else " lấy bản vẽ"]
					prog = maxf(0.01, game.safe_k)
					c = Color("7be0ff")
				"shop":
					t = "Bấm %s để mua đồ, chế tạo và nâng cấp" % Settings.key_name("use")
					c = UI.HOT
		if game.puzzle:
			t = ""
			prog = 0.0
	if t == "" and game.phase == Sim.PLAY and me.state == Sim.NORMAL and game.low_ammo():
		t = "Sắp hết đạn. Đi theo mũi tên Đạn để lấy đạn tiếp tế"
		c = UI.HOT
		_pointer(game.arena.supply, s, Color("f0c04a"), "Đạn")
	if t == "" and game.phase == Sim.REST and shop == null:
		t = "Tới bàn chế tạo hoặc bấm %s để mua đồ, chế tạo, nâng cấp đội" % Settings.key_name("shop")
		c = UI.HOT
	if t != "":
		_txt(Vector2(0, s.y - 130), t, 21, c, HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if prog > 0.0:
		_bar(Rect2(s.x * 0.5 - 130, s.y - 116, 260, 12), prog, UI.GREEN)

## Ai đang giữ chân thang máy.
func _boarding() -> String:
	if game.ride >= 0.0:
		return "Cửa đang mở" if Items.reg else "Thang máy đang chạy"
	var wait := game.missing()
	var all := game.actors.size()
	if wait.size() == all:
		if Items.reg:
			return "Mọi người cùng tới cửa lớn để vào %s" % Tuning.spot(game.round_no + 1).to_lower() if game.phase == Sim.REST else "Mọi người cùng tới cửa lớn để sang phòng nghỉ"
		return "Mọi người cùng vào thang máy để tới tầng %d" % (game.round_no + 1) if game.phase == Sim.REST else "Mọi người cùng vào thang máy để về phòng nghỉ"
	var names := ", ".join(wait.map(func(a: Actor) -> String: return a.who if a.on else a.who + " (mất kết nối)"))
	return "%s %d/%d. Đang đợi: %s" % ["Cửa lớn" if Items.reg else "Thang máy", all - wait.size(), all, names]

func _boss_line(s: Vector2) -> String:
	var a := game.aux[0]
	var ar := game.arena
	if game.boss.stage == 3:
		return "Boss hóa điên, mất giáp hoàn toàn. Bắn vào lõi!" + (" Nó mệt sau ba cú đập" if game.told.has("T5-13") else "")
	if a & 4:
		_pointer(ar.spots_of(Arena.POWER)[0], s, Color("ffcf5a"), "Hộp điện")
	if game.boss.open:
		return "LỘ LÕI! Còn %d giây%s" % [game.aux[3], ". Hộp điện đã mở" if a & 4 else ""]
	if not game.told.has("T5-09" if game.boss.stage == 2 else "T5-04"):
		return "Đạn không xuyên được giáp. Tìm cách phá nó"
	if game.boss.stage == 2:
		_pointer(ar.zone, s, Color("ffcf4a"), "Ô thả")
		return "Dụ Boss vào ô đánh dấu, rồi thả container (cần %d lần)" % (1 if game.boss.armor < 0.9 else 2)
	if a & 4:
		return "Hết cột điện. Canh kim ở hộp điện để hồi 2 cột"
	var at := ar.spots_of(Arena.POLE_AT)
	for k in 2:
		if a & (1 << k):
			_pointer(at[k], s, Color("8fe6ff"), "Cột điện")
	return "Đứng sau cột điện để dụ Boss lao vào (cần %d lần)" % (1 if game.boss.armor < 0.9 else 2)

func _line_line(s: Vector2) -> String:
	var ar := game.arena
	var a := game.aux
	match a[0]:
		0:
			if a[5] == 0:
				return "Nghỉ một chút. Linh kiện %d/%d sắp xuất hiện" % [a[1] + 1, Tuning.PARTS]
			if a[5] == Mission.CAGE + 1:
				var lev := ar.spots_of(Arena.HOLD)
				for k in 2:
					if not a[7] & (1 << k):
						_pointer(lev[k], s, Color("7be0ff"), "Cần gạt")
				if a[6] > 0:
					_bar(Rect2(s.x * 0.5 - 150, 78, 300, 8), a[6] / 255.0, Color("7be0ff"))
				if not game.told.has("T2-02") and not game.told.has("T2-03"):
					return "Lõi điện nằm trong lồng khóa"
				return "Lõi điện: giữ 2 cần gạt cùng lúc" + (" (cần đã giữ sẽ tự gài vài giây)" if game.online() <= 2 else "")
			if a[5] == Mission.GEAR + 1:
				_pointer(game.gear.position, s, Color("7be0ff"), "Bánh răng")
				return "Bánh răng: giữ phím và đi theo nó, đừng để máy dập nghiền mất"
			if a[5] == Mission.BOARD + 1:
				for v: Vector2 in game.grates:
					_pointer(v, s, Color("7be0ff"), "Sắp ló ra")
				for v: Game.ZV in game.zv.values():
					if v.kind == 5:
						_pointer(v.node.position, s, Color("7be0ff"), "Bảng mạch")
				if not game.told.has("T2-07") and game.grates.size() == 0:
					return "Bảng mạch: hạ con zombie đang tha nó"
				return "Bảng mạch: canh ống đang nháy đèn, nó sắp ló ra" if game.grates.size() > 0 else "Bảng mạch: hạ con zombie đang tha nó. Mỗi người canh một ống"
			var held := false
			for t: Actor in game.actors.values():
				held = held or t.marks & Skills.M_CARRY != 0
			if held:
				_pointer(ar.spots_of(Arena.BENCH)[0], s, Color("7be0ff"), "Bàn máy")
			for d: Sprite2D in game.drops.values():
				if d.frame == 5:
					_pointer(d.position, s, Color("7be0ff"), "Linh kiện")
			return "Hộ tống linh kiện về bàn máy (%d/%d)" % [a[1], Tuning.PARTS]
		1:
			_pointer(ar.spots_of(Arena.BENCH)[0], s, Color("7be0ff"), "Bàn máy")
			if a[6] > 0:
				_bar(Rect2(s.x * 0.5 - 150, 78, 300, 8), 1.0 - a[6] / 255.0, Color("7be0ff"))
				return "Một người đứng hàn, những người khác bảo vệ (%d/%d)" % [a[2] & 15, a[2] >> 4]
			return "Ghép linh kiện ở bàn máy (%d/%d)" % [a[2] & 15, a[2] >> 4]
		2:
			if not game.told.has("T2-15"):
				return "Đạn không xuyên được Kẻ Bọc Giáp. Tìm cách hạ nó"
			_pointer(ar.press, s, Color("ff7a4a"), "Máy dập")
			return "Dụ Kẻ Bọc Giáp vào máy dập. Bắn vào lưng để nó khuỵu lại trong ô"
	for d: Sprite2D in game.drops.values():
		if d.frame == 6:
			_pointer(d.position, s, UI.GREEN, "Thẻ")
	return "Nhặt thẻ thang máy"

func _cellar_line(s: Vector2) -> String:
	var ar := game.arena
	var a := game.aux
	if a[0] == 0:
		_pointer(ar.spots_of(Arena.PAD)[0], s, Color("ffcf5a"), "Cổng")
		var n := 0
		var need := 2 if a[6] > 0 else 1
		for k in need:
			var got: bool = a[7] & (1 << k) != 0
			n += 1 if got else 0
			if not game.known & (1 << k) and (got or a[7] & 4):
				_pointer(ar.notes[a[5 + k] - 1], s, Color("8dff9f"), "Giấy" if got else "Quanh đây")
		if n < need:
			return "Soi đèn pin tìm %s (%d/%d)" % ["mảnh giấy ghi mã" if need == 1 else "hai nửa mã", n, need]
		return "Đủ mã rồi. Nhập ở cổng: %s" % " ".join(game.known_code().split("")) if not "?" in game.known_code() else "Hỏi đồng đội nửa mã còn thiếu: %s" % " ".join(game.known_code().split(""))
	var at := ar.spots_of(Arena.STATION)
	var up := 0
	var y := 78.0
	for k in 2:
		if a[1 + k] < 2:
			_pointer(at[k], s, Color("ffcf5a"), "Trạm %d" % (k + 1))
		else:
			up += 1
		if a[1 + k] == 1:
			_bar(Rect2(s.x * 0.5 - 150, y, 300, 8), a[3 + k] / 255.0, Color("ffcf5a"))
			y += 14.0
	if y > 78.0:
		return "Đứng trong vòng sáng để trạm khởi động. Người ngoài chặn đàn!"
	if up < 2:
		return "Nối dây 2 trạm điện (%d/2)" % up
	return "Diệt hết đàn zombie, còn %d con" % game.left_n

## Mini game nối dây và nhập mã dùng phím số.
func _keys_panel(m: Mini, o: Vector2) -> void:
	if m.kind == Mini.CODE:
		_txt(o + Vector2(0, 28), "Nhập mã bằng phím số. Backspace để xóa", 17, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
		for i in 4:
			var r := Rect2(o + Vector2(112 + i * 52, 44), Vector2(42, 46))
			_c.draw_rect(r, Color("0d1015"))
			_c.draw_rect(r, Color("8dff9f") if i == m.digits.length() else UI.LINE, false, 2.0)
			if i < m.digits.length():
				_txt(r.position + Vector2(0, 35), m.digits[i], 30, Color("8dff9f"), HORIZONTAL_ALIGNMENT_CENTER, 42)
		_txt(o + Vector2(0, 116), "Sai mã!" if m.flash < 0.0 else "Di chuyển để thoát", 15, UI.RED if m.flash < 0.0 else UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, 420)
		return
	const SIGN := ["Tròn", "Vuông", "Tam giác", "Chéo", "Thoi", "Vòng"]
	var n := m.order.size()
	var turn := mini(m.linked, n - 1)
	_txt(o + Vector2(0, 26), "Nối dây %s: bấm số cùng màu, cùng hình" % SIGN[turn].to_lower(), 16, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
	for i in n:
		var y := o.y + 48 + i * 24.0
		var l := Vector2(o.x + 96, y)
		var r := Vector2(o.x + 306, y)
		_plug(l, i, i == turn and m.linked < n)
		_plug(r, m.order[i], false)
		_txt(r + Vector2(22, 7), str(i + 1), 19, UI.TEXT)
		if i < m.linked:
			_c.draw_line(l + Vector2(10, 0), Vector2(o.x + 296, o.y + 48 + m.picks[i] * 24.0), Mini.WIRE_COLORS[i], 4.0)
	if m.flash < 0.0:
		_txt(o + Vector2(0, 64 + n * 24), "Chập điện! Nối lại từ đầu", 15, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, 420)

## Đầu dây có cả màu và hình, để không phải phân biệt bằng mỗi màu.
func _plug(p: Vector2, k: int, hot: bool) -> void:
	var c: Color = Mini.WIRE_COLORS[k]
	if hot:
		_c.draw_circle(p, 12.0 + 1.5 * sin(Time.get_ticks_msec() / 90.0), Color(1, 1, 1, 0.3))
	match k:
		0:
			_c.draw_circle(p, 8.0, c)
		1:
			_c.draw_rect(Rect2(p - Vector2(7, 7), Vector2(14, 14)), c)
		2:
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(9, 7), p + Vector2(-9, 7)]), c)
		3:
			_c.draw_line(p - Vector2(7, 7), p + Vector2(7, 7), c, 5.0)
			_c.draw_line(p + Vector2(-7, 7), p + Vector2(7, -7), c, 5.0)
		4:
			_c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -10), p + Vector2(8, 0), p + Vector2(0, 10), p + Vector2(-8, 0)]), c)
		5:
			_c.draw_arc(p, 7.0, 0, TAU, 20, c, 4.0)

## Ghép linh kiện: bánh răng xoay, bấm khi mấu trùng với khe.
func _fit_panel(m: Mini, o: Vector2, key: String) -> void:
	_txt(o + Vector2(0, 28), "Ghép linh kiện: bấm %s khi mấu trùng khe (%d/%d)" % [key, m.hits(), m.need()], 17, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
	var p := o + Vector2(210, 100)
	var good := m.inside()
	_c.draw_circle(p, 58.0, Color("0d1015"))
	_c.draw_arc(p, 54.0, 0, TAU, 48, Color("39434f"), 8.0)
	var slot := m.mid * TAU
	var w := Tuning.FIT_WIDTH * TAU
	_c.draw_arc(p, 54.0, slot - w, slot + w, 12, Color("46b06d") if good else Color("2f7a4c"), 10.0)
	var a := m.x * TAU
	_c.draw_circle(p, 34.0, Color("59626f"))
	for i in 8:
		_c.draw_line(p + Vector2.from_angle(a + i * TAU / 8) * 30.0, p + Vector2.from_angle(a + i * TAU / 8) * 40.0, Color("59626f"), 9.0)
	_c.draw_line(p + Vector2.from_angle(a) * 12.0, p + Vector2.from_angle(a) * 50.0, Color("fff3c0"), 7.0)
	_c.draw_circle(p, 10.0, Color("22282e"))
	if m.flash != 0.0:
		_txt(o + Vector2(290, 106), "Khớp!" if m.flash > 0.0 else "Lệch!", 18, UI.GREEN if m.flash > 0.0 else UI.RED)

## Bảng mini game, nằm thấp để không che trận đấu.
func _puzzle(m: Mini, s: Vector2) -> void:
	var key := Settings.key_name("use")
	var needle := m.kind == Mini.NEEDLE
	var o := Vector2(s.x * 0.5 - 210, s.y * 0.5 + 92)
	var tall: float = {Mini.FIT: 168.0, Mini.CODE: 128.0, Mini.WIRES: 72.0 + m.order.size() * 24.0, Mini.PIPES: 196.0, Mini.SEQ: 150.0, Mini.CRANK: 168.0}.get(m.kind, 112.0)
	o.y -= tall - 112.0 - 10.0
	_frame(Rect2(o, Vector2(420, tall)), UI.GREEN if m.flash > 0.0 else UI.RED if m.flash < 0.0 else UI.LINE, Color(UI.BG, 0.95))
	if m.kind == Mini.FIT:
		return _fit_panel(m, o, key)
	if m.kind == Mini.PIPES:
		return _pipe_panel(m, o)
	if m.kind == Mini.SEQ:
		return _lamp_panel(m, o)
	if m.kind == Mini.CRANK:
		return _crank_panel(m, o, key)
	if m.kind != Mini.NEEDLE and m.kind != Mini.PRESS:
		return _keys_panel(m, o)
	var t := "Canh kim: bấm %s khi kim ở vạch xanh (%d/%d)" % [key, m.hits(), m.need()] if needle else "Giữ áp suất: giữ và nhả %s để kim ở vùng xanh" % key
	_txt(o + Vector2(0, 28), t, 17, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
	var bar := Rect2(o + Vector2(20, 46), Vector2(380, 24))
	_c.draw_rect(bar.grow(2), Color("0d1015"))
	_c.draw_rect(bar, Color("3a2428"))
	var z := Rect2(bar.position + Vector2(380.0 * clampf(m.mid - m.width * 0.5, 0, 1), 0), Vector2(380.0 * m.width, 24))
	z = z.intersection(bar)
	_c.draw_rect(z, Color("2f7a4c") if not m.inside() else Color("46b06d"))
	for k in 3:  # vạch chéo để phân biệt cả khi không nhìn rõ màu
		var zx := z.position.x + z.size.x * (k + 1) / 4.0
		_c.draw_line(Vector2(zx - 4, z.end.y - 3), Vector2(zx + 4, z.position.y + 3), Color(1, 1, 1, 0.45), 2.0)
	var nx := bar.position.x + 380.0 * m.x
	_c.draw_rect(Rect2(nx - 2, bar.position.y - 6, 5, 36), Color("fff3c0"))
	if needle:
		_txt(o + Vector2(0, 100), "Trượt!" if m.flash < 0.0 else "Trúng!" if m.flash > 0.0 else "Di chuyển để thoát", 15, UI.RED if m.flash < 0.0 else UI.GREEN if m.flash > 0.0 else UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, 420)
	elif m.target == "unclog":
		_bar(Rect2(o + Vector2(20, 86), Vector2(380, 8)), m.good / Tuning.CLOG_PRESS, UI.GREEN)
		_txt(o + Vector2(0, 110), "Để kim chạm đầu nào cũng là sai", 14, UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, 420)
	elif m.target == "gauge":
		var both := game.mire != null and game.mire.pair()
		var wait: bool = both and game.aux[6] != 3   # người bên kia chưa vào vùng xanh
		for k in 2 if both else 1:
			_bar(Rect2(o + Vector2(20 + k * 194, 86), Vector2(186 if both else 380, 8)), game.aux[4 + k] / 255.0, Color("ffcf5a"))
		_txt(o + Vector2(0, 110), "Đưa kim vào vùng xanh" if not m.inside() else "Đang chờ người ở đồng hồ bên kia" if wait else "Giữ nguyên!", 14, UI.RED if not m.inside() else UI.HOT if wait else UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER, 420)
	elif m.target == "wheel":
		for k in 2:   # kim của mình và của người bên kia
			_bar(Rect2(o + Vector2(20 + k * 194, 86), Vector2(186, 8)), game.aux[4 + k] / 255.0, Color("ffcf5a"))
		_txt(o + Vector2(0, 110), "Van đang quay" if game.aux[0] & 192 == 192 or game.online() < Tuning.WHEEL_BOTH and m.inside() else "Chờ người ở van bên kia vào vùng xanh" if m.inside() else "Đưa kim vào vùng xanh", 14, UI.GREEN if m.inside() else UI.RED, HORIZONTAL_ALIGNMENT_CENTER, 420)
	else:
		_bar(Rect2(o + Vector2(20, 86), Vector2(200, 8)), m.good / Tuning.PRESS_GOAL, UI.GREEN)
		_txt(o + Vector2(232, 97), "Máy %d%%" % int(game.gen.frac * 100), 16, Color("6ff2d0"))
		_txt(o + Vector2(310, 97), "Đang sửa" if m.inside() else "Ngừng sửa", 15, UI.GREEN if m.inside() else UI.RED)

## Xoay ống: phím 1 tới 6 xoay từng khúc, nước tô xanh tới chỗ còn thông.
func _pipe_panel(m: Mini, o: Vector2) -> void:
	_txt(o + Vector2(0, 26), "Xoay ống cho nước chảy thông: bấm số trên ống", 17, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
	var z := 58.0
	var g := o + Vector2(210 - z * 1.5, 40)
	var way: Array = Mini.ROUTES[m.route][0]
	var far := m.flowing()
	_c.draw_rect(Rect2(g - Vector2(26, 0), Vector2(26, z)).grow_individual(0, -20, 0, -20), Color("4fb0d8"))
	var last: int = way[-1]
	var gate := g + Vector2(last % 3, last / 3) * z
	var done := far == way.size()
	_c.draw_rect(Rect2(gate + (Vector2(z, 20) if Mini.ROUTES[m.route][1] == 0 else Vector2(-26, 20)), Vector2(26, 18)), Color("4fb0d8") if done else Color("39424c"))
	for c in 6:
		var p := g + Vector2(c % 3, c / 3) * z
		_c.draw_rect(Rect2(p, Vector2(z, z)).grow(-1.5), Color("171c24"))
		_c.draw_rect(Rect2(p, Vector2(z, z)).grow(-1.5), UI.LINE, false, 1.0)
		var wet: bool = c in way and way.find(c) < far
		var mid := p + Vector2(z, z) * 0.5
		for d: int in Mini.open(m.tiles[c][0], m.tiles[c][1]):
			var e := mid + Vector2(Mini.SIDE[d]) * (z * 0.5 - 1.5)
			_c.draw_line(mid, e, Color("0a0d12"), 22.0)
			_c.draw_line(mid, e, Color("8a949e"), 17.0)
			_c.draw_line(mid, e, Color("4fb0d8") if wet else Color("2a313a"), 9.0)
		_c.draw_circle(mid, 8.5, Color("8a949e"))
		_c.draw_circle(mid, 4.5, Color("4fb0d8") if wet else Color("2a313a"))
		_txt(p + Vector2(5, 17), str(c + 1), 16, UI.HOT)
	_bar(Rect2(o + Vector2(20, 176), Vector2(380, 7)), m.left / (Tuning.PIPE_TIME * (1.4 if game.online() == 1 else 1.0)), UI.HOT if m.left > 4.0 else UI.RED)

## Nhớ thứ tự đèn: xem mẫu rồi bấm lại bằng phím 1 tới 4.
func _lamp_panel(m: Mini, o: Vector2) -> void:
	var see := m.show < m.lamps.size()
	_txt(o + Vector2(0, 26), "Nhớ thứ tự đèn sáng" if see else "Bấm lại theo đúng thứ tự (%d/%d)" % [m.typed, m.lamps.size()], 17, UI.HOT if see else UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
	for i in 4:
		var p := o + Vector2(78 + i * 88, 78)
		var c: Color = [Color("ff5a5a"), Color("ffd84a"), Color("7bd88f"), Color("5ab4ff")][i]
		var on := m.lit == i
		_c.draw_circle(p, 32.0, Color("0a0d12"))
		_c.draw_circle(p, 28.0, c if on else c.darkened(0.72))
		if on:
			_c.draw_circle(p - Vector2(8, 9), 9.0, Color(1, 1, 1, 0.55))
		_txt(p + Vector2(-20, 6), str(i + 1), 18, Color.WHITE if on else UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, 40)
	_txt(o + Vector2(0, 138), "Sai rồi, xem lại mẫu" if m.flash < 0.0 else "Phím 1 tới 4", 15, UI.RED if m.flash < 0.0 else UI.DIM, HORIZONTAL_ALIGNMENT_CENTER, 420)

## Quay tay theo nhịp: bấm mỗi khi tay quay lên tới đỉnh.
func _crank_panel(m: Mini, o: Vector2, key: String) -> void:
	_txt(o + Vector2(0, 26), "Giữ nhịp: bấm %s mỗi khi tay quay qua vạch xanh" % key, 17, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER, 420)
	var mid := o + Vector2(210, 94)
	_c.draw_arc(mid, 46.0, 0, TAU, 48, Color("2a313a"), 14.0)
	_c.draw_arc(mid, 46.0, -PI / 2 - PI * m.width, -PI / 2 + PI * m.width, 16, Color("46b06d") if m.inside() else Color("2f7a4c"), 14.0)
	var tip := mid + Vector2.from_angle(-PI / 2 + TAU * m.x) * 46.0
	_c.draw_line(mid, tip, Color("0a0d12"), 10.0)
	_c.draw_line(mid, tip, Color("98a1aa"), 6.0)
	_c.draw_circle(tip, 10.0, Color("0a0d12"))
	_c.draw_circle(tip, 7.5, UI.GREEN if m.flash > 0.0 else UI.RED if m.flash < 0.0 else Color("ffcf5a"))
	_c.draw_circle(mid, 7.0, Color("98a1aa"))
	_bar(Rect2(o + Vector2(20, 154), Vector2(380, 7)), game.aux[1] / 255.0, UI.GREEN)

## Phần được giữ lại sau lần chơi, và ba phần thưởng sau Boss. Vẽ lại mỗi khi tiến trình đổi.
func _fill_kept() -> void:
	var l := Net.legacy
	var now := "%s %s %s %s %s" % [l.haul, l.took, l.rp, l.found(), l.secs]
	if now == _seen:
		return
	_seen = now
	for c in _kept.get_children():
		_kept.remove_child(c)
		c.queue_free()
	_kept.add_child(UI.label("Thời gian chơi: %d phút %02d giây" % [l.secs / 60, l.secs % 60], 16, UI.DIM))
	if l.open_all:
		_kept.add_child(UI.label("Ván thử nghiệm: không nhận RP, bản vẽ và kinh nghiệm.", 17, UI.DIM))
		return
	_kept.add_child(UI.label("Giữ lại cho lần sau: %d/%d bản vẽ, %d RP (lần này được %d RP)" % [l.found(), Legacy.PRINTS, l.rp, l.haul], 17, Color("d79bff")))
	if game.phase != Sim.WIN or not l.took.has(Net.my_slot):
		return
	var mine: int = l.took[Net.my_slot]
	_kept.add_child(UI.label("Chọn một phần thưởng" if mine < 0 else "Bạn đã chọn", 20, UI.HOT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_kept.add_child(row)
	var kit: int = l.offer[Net.my_slot]
	var list := [["Cho cả đội", "+%d RP" % Tuning.REWARD_RP[clampi(l.offer.size() - 1, 0, 3)]],
		["Cho riêng bạn", "+%d kinh nghiệm nâng cấp nhân vật" % Tuning.REWARD_XP], [Tuning.KITS[kit], Tuning.KIT_TEXT[kit]]]
	for k in 3:
		var b := UI.button("", k == mine)
		b.custom_minimum_size = Vector2(230, 92)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = mine >= 0 and k != mine
		b.pressed.connect(func() -> void:
			Sfx.play("vote")
			Net.act(["reward", k]))
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)
		var ink := Color("fff0dc") if k == mine else UI.TEXT if mine < 0 else UI.DIM
		box.add_child(UI.label(list[k][0], 18, ink))
		var t := UI.label(list[k][1], 14, ink if k == mine else UI.DIM)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(t)
		row.add_child(b)

func _use_text() -> String:
	return ("Bấm %s" if Settings.v.use_toggle else "Giữ %s") % Settings.key_name("use")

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
	frame.add_theme_stylebox_override("panel", UI.box(Color(UI.BG, 0.96), UI.LINE, 3, 28 if kind == 9 else 18))
	(frame.get_theme_stylebox("panel") as UI.Frame).shade = 1.0
	_panel.add_child(frame)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 480 if kind == 9 else 720
	v.add_theme_constant_override("separation", 12 if kind == 9 else 7)
	frame.add_child(v)
	var ttl: String = {Sim.WIPE: "CẢ ĐỘI ĐÃ GỤC", Sim.WIN: "NHÀ VÔ ĐỊCH" if Items.reg else "QUA KHU VỰC!", 9: "Menu"}[kind]
	v.add_child(UI.label(ttl, 38 if kind == 9 else 30, UI.RED if kind == Sim.WIPE else UI.HOT))
	if kind != 9:
		v.add_child(UI.label(("Dừng ở %s/%d" % [Tuning.spot(game.round_no).to_lower(), Tuning.ROUNDS] if kind == Sim.WIPE else "The Mireborn đã chết. Hết phần một" if Items.reg else "Đội đã vượt qua cả %d tầng" % Tuning.ROUNDS) + ", mức %s" % Tuning.DIFFS[game.diff], 18, UI.DIM))
		var g := GridContainer.new()
		g.columns = 5
		g.add_theme_constant_override("h_separation", 34)
		v.add_child(g)
		for h: String in ["Người chơi", "Hạ zombie", "Cứu đồng đội", "Bị gục", "Đóng góp"]:
			g.add_child(UI.label(h, 16, UI.DIM))
		for r: Array in game.stats:
			g.add_child(UI.label(game.nm(r[0]), 19, Tuning.COLORS[game.actors[r[0]].chr] if game.actors.has(r[0]) else UI.TEXT))
			for k in [1, 2, 3, 4]:
				g.add_child(UI.label(str(r[k]), 19))
		_kept = VBoxContainer.new()
		_kept.add_theme_constant_override("separation", 8)
		v.add_child(_kept)
		_seen = ""
		if kind == Sim.WIPE or kind == Sim.WIN:
			v.add_child(UI.label("Về phòng nghỉ trước %s, đầy máu, giữ đồ như lúc bước vào. Độ khó khi chơi lại:" % Tuning.spot(game.round_no).to_lower() if kind == Sim.WIPE else "Bầu độ khó cho lần chơi lại", 17, UI.DIM))
			v.add_child(VoteRow.new())
		if Net.is_host():
			if kind == Sim.WIPE:
				var retry := UI.button("Chơi lại %s" % Tuning.spot(game.round_no).to_lower(), true)
				retry.pressed.connect(Net.retry)
				v.add_child(retry)
			if kind == Sim.WIN and Items.reg == 0:
				var on := UI.button("Sang khu vực 2: Đầm Lầy Độc", true)
				on.pressed.connect(func() -> void: Net.start_region(1))
				v.add_child(on)
			var again := UI.button("Chơi lại từ đầu khu vực", kind == Sim.WIN and Items.reg == 1)
			again.pressed.connect(func() -> void: Net.start_region(Items.reg))
			v.add_child(again)
		else:
			v.add_child(UI.label("Chờ host chọn chơi lại...", 18, UI.DIM))
	else:
		if not Net.solo:
			v.add_child(UI.label("Trận online vẫn tiếp tục khi menu mở.", 16, UI.RED))
		var k := func(a: String) -> String: return Settings.key_name(a)
		for l: String in ["%s %s %s %s: di chuyển      %s: bắn" % [k.call("up"), k.call("left"), k.call("down"), k.call("right"), k.call("shoot")],
				"%s: nhảy      %s: ngồi      %s: né      %s: nạp đạn      %s: %s" % [k.call("jump"), k.call("sit"), k.call("dodge"), k.call("reload"), k.call("skill"), Tuning.SKILLS[game.mine().chr].to_lower()],
				"%s: cứu, sửa, dùng đồ      %s: hồi máu      %s: lựu đạn      %s: xưởng" % [_use_text(), k.call("heal"), k.call("nade"), k.call("shop")],
				"%s, %s hoặc lăn chuột: đổi súng      %s: túi đồ      %s: bẫy gai      %s: mìn" % [k.call("gun1"), k.call("gun2"), k.call("bag"), k.call("spike"), k.call("mine")]]:
			v.add_child(UI.label(l, 18, UI.DIM))
		var back := UI.button("Tiếp tục", true)
		back.pressed.connect(toggle_menu)
		v.add_child(back)
		var st := UI.button("Cài đặt")
		st.pressed.connect(open_settings)
		v.add_child(st)
	var out := UI.button("Rời trận" if not Net.is_host() or Net.solo else "Đóng phòng")
	out.pressed.connect(Net.leave)
	v.add_child(out)
