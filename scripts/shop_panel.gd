class_name ShopPanel
extends Control
## Xưởng ở khu nghỉ: chế tạo bằng PC, nâng cấp đội bằng TF qua bỏ phiếu.
var game: Game
var _box: VBoxContainer
var _clock: Label
var _seen := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cc)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(UI.BG, 0.97), UI.LINE, 2, 22))
	cc.add_child(frame)
	_box = VBoxContainer.new()
	_box.custom_minimum_size.x = 860
	_box.add_theme_constant_override("separation", 12)
	frame.add_child(_box)

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("shop") or (e is InputEventKey and e.pressed and not e.is_echo() and e.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		game.hud.close_shop()

func _process(_dt: float) -> void:
	if game.phase != Sim.REST:
		game.hud.close_shop()
		return
	var me := game.mine()
	var now := str(game.bank) + str(me.medkits) + str(me.state)
	if now != _seen:
		_seen = now
		_build()
	_clock.text = "Vào Round %d sau %d giây" % [game.round_no + 1, game.rest]

func _icon(i: int) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/img/shop.png")
	a.region = Rect2(i * 16, 0, 16, 16)
	var t := TextureRect.new()
	t.texture = a
	t.custom_minimum_size = Vector2(40, 40)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return t

func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var b := game.bank
	var slot := Net.my_slot
	var mine: Array = b.ps.get(slot, [0, 0, 0])
	var head := HBoxContainer.new()
	var ttl := UI.label("Xưởng", 32, UI.HOT)
	ttl.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(ttl)
	_clock = UI.label("", 18, UI.DIM)
	head.add_child(_clock)
	_box.add_child(head)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	_box.add_child(cols)
	var me := game.mine()
	var l := _col(cols, "Của bạn: %d PC" % mine[0], 6)
	for i in Tuning.SHOP.size():
		var c := Bank.cost(me.chr, i)
		var full := Bank.full(i, me.medkits, mine[1], mine[2])
		var have: String = ["Có %d/%d" % [me.medkits, Tuning.MEDKIT_MAX], "Còn %d/%d" % [mine[1], Tuning.VEST_MAX], "Có %d/%d" % [mine[2], Tuning.NADE_MAX]][i]
		var bt := UI.button("Đã đầy" if full else "%d PC" % c, not full and mine[0] >= c)
		bt.disabled = full or mine[0] < c
		bt.pressed.connect(func() -> void: Net.act(["buy", i]))
		_line(l, i, "%s  (%s)" % [Tuning.SHOP[i], have], Tuning.SHOP_TEXT[i], bt)
	if me.chr == Skills.KENZA:
		l.add_child(UI.label("Kenza chế tạo rẻ hơn 15%.", 15, Tuning.COLORS[1]))
	var r := _col(cols, "Quỹ đội: %d TF" % b.tf, 7)
	for u in Tuning.UPG.size():
		var lv: int = b.upg[u]
		var top: int = Tuning.UPG_COST[u].size()
		var bt: Button
		if lv >= top:
			bt = UI.button("Tối đa")
			bt.disabled = true
		else:
			var voted: bool = slot in b.votes[u]
			var c: int = Tuning.UPG_COST[u][lv]
			bt = UI.button("%d TF   %d/%d phiếu" % [c, b.votes[u].size(), b.need], voted)
			bt.disabled = b.tf < c
			bt.pressed.connect(func() -> void:
				Sfx.play("vote")
				Net.act(["vote", u]))
		_line(r, 3 + u, "%s  (cấp %d/%d)" % [Tuning.UPG[u], lv, top], Tuning.UPG_TEXT[u], bt)
	r.add_child(UI.label("Bấm để bỏ phiếu, bấm lại để rút. Đủ phiếu thì mua ngay.", 15, UI.DIM))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_box.add_child(foot)
	var on: int = game.actors.values().filter(func(a: Actor) -> bool: return a.on).size()
	var ok: bool = slot in b.ready
	var go := UI.button("Đã sẵn sàng, chờ đồng đội (%d/%d)" % [b.ready.size(), on] if ok else "Sẵn sàng vào Round (%d/%d)" % [b.ready.size(), on], not ok)
	go.disabled = ok
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	go.pressed.connect(func() -> void: Net.act(["ready"]))
	foot.add_child(go)
	var x := UI.button("Đóng (%s)" % Settings.key_name("shop"))
	x.custom_minimum_size.x = 150
	x.pressed.connect(game.hud.close_shop)
	foot.add_child(x)

func _col(parent: Control, t: String, icon: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	parent.add_child(v)
	var h := HBoxContainer.new()
	h.add_child(_icon(icon))
	h.add_child(UI.label(t, 22))
	v.add_child(h)
	return v

func _line(parent: Control, icon: int, a: String, b: String, bt: Button) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 1, 8))
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(_icon(icon))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_child(UI.label(a, 17))
	var d := UI.label(b, 14, UI.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	bt.custom_minimum_size = Vector2(140, 42)
	bt.add_theme_font_size_override("font_size", 15)
	h.add_child(bt)
