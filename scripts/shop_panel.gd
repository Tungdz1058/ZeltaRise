class_name ShopPanel
extends Control
## Bảng ở phòng nghỉ: mua bán và bỏ phiếu, chế tạo, túi đồ, kho chung, nghiên cứu, nâng cấp nhân vật. Trong trận chỉ mở được túi đồ.
enum { TRADE, CRAFT, PARTS, BAG, STORE, LAB, HERO }
const TABS := ["Mua bán", "Chế tạo", "Phụ kiện", "Túi đồ", "Kho chung", "Nghiên cứu", "Nhân vật"]
const TILE := 50
var game: Game
var tab := TRADE
var pick := -1             # vật phẩm đang chọn trong túi
var _box: VBoxContainer
var _next: Label
var _note: Label
var _seen := ""
var _roll := 0             # danh sách bản vẽ đang cuộn tới đâu

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cc)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(UI.BG, 0.97), UI.LINE, 3, 20))
	(frame.get_theme_stylebox("panel") as UI.Frame).shade = 1.0
	cc.add_child(frame)
	for b: Array in [[0, Vector2(-52, -50)], [3, Vector2(930, 498)]]:
		var hold := Control.new()   # vết máu đè lên góc khung
		hold.mouse_filter = MOUSE_FILTER_IGNORE
		hold.z_index = 1
		frame.add_child(hold)
		hold.add_child(UI.blood(b[0], b[1], 96.0))
	_box = VBoxContainer.new()
	_box.custom_minimum_size = Vector2(980, 540)
	_box.add_theme_constant_override("separation", 12)
	frame.add_child(_box)

func _input(e: InputEvent) -> void:
	var go := -1
	if e.is_action_pressed("shop"):
		go = TRADE if game.phase == Sim.REST and tab == BAG else -2
	elif e.is_action_pressed("bag"):
		go = BAG if tab != BAG else -2
	elif e.is_action_pressed("use") or (e is InputEventKey and e.pressed and not e.is_echo() and e.keycode == KEY_ESCAPE):
		go = -2
	if go == -1:
		return
	get_viewport().set_input_as_handled()
	if go >= 0:
		show_tab(go)
		return
	game._tap_lock = 0.2  # để cùng một cú bấm không mở lại xưởng
	game.hud.close_shop()

func show_tab(t: int) -> void:
	tab = t
	Sfx.play("blip")

func _process(_dt: float) -> void:
	if game.phase > Sim.REST:
		game.hud.close_shop()
		return
	if game.phase != Sim.REST:
		tab = BAG
	var me := game.mine()
	var l := Net.legacy
	var now := "%s %s %s %s %s %s %s %d %d %d" % [[l.rp, l.prints, l.lab, l.gift, l.votes, l.need], l.who[Net.my_slot], game.bank, game.bags, game.mags, game.guns, me.state, tab, pick, game.phase]
	if now != _seen:
		_seen = now
		_build()
	_next.text = "Tiếp theo: %s, %s" % [Tuning.spot(game.round_no + 1).to_lower(), Tuning.FLOORS[game.round_no + 1]] if game.phase == Sim.REST else "Trận vẫn tiếp tục khi mở túi"
	_note.text = game.hud._toast if game.hud._toast_t > 0.0 else ""

## i từ 0: shop.png, từ -1 trở xuống: bag.png ô thứ -1 - i.
func _icon(i: int, size := 40) -> TextureRect:
	return UI.pic("shop" if i >= 0 else "bag", Rect2((i if i >= 0 else -1 - i) * 16, 0, 16, 16), Vector2(size, size))

func _gun_pic(g: int, w := 90.0, fit := 0) -> TextureRect:
	return UI.pic("guns", Rect2(g * 30, fit * 10, 30, 10), Vector2(w, w * 0.4))

## Hình của vật phẩm i.
func _item_pic(i: int, size := 40) -> TextureRect:
	if Items.gun_of(i) >= 0:
		return _gun_pic(Items.gun_of(i), size * 1.8)
	return _icon(-19 if i == Items.NADE and Items.reg else -1 - i, size)

func _build() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	for t in TABS.size():
		if game.phase != Sim.REST and t != BAG:
			continue
		var bt := UI.button(TABS[t], t == tab)
		bt.add_theme_font_size_override("font_size", 17)
		if t == HERO and Net.legacy.spare(Net.my_slot, game.mine().chr) > 0 or t == LAB and not Net.legacy.gift and not Net.legacy.open_all:
			bt.text += " (!)"  # còn điểm chưa cộng, hoặc chưa chọn bản vẽ miễn phí
		bt.pressed.connect(show_tab.bind(t))
		head.add_child(bt)
	_next = UI.label("", 15, UI.DIM)
	_next.size_flags_horizontal = SIZE_EXPAND_FILL
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_next)
	_box.add_child(head)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 20)
	_box.add_child(cols)
	[_trade, _craft, _parts, _bag_tab, _store, _lab, _hero][tab].call(cols)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_box.add_child(foot)
	_note = UI.label("", 17, UI.HOT)
	_note.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(_note)
	var x := UI.button("Đóng (%s)" % Settings.key_name("bag" if tab == BAG else "shop"))
	x.custom_minimum_size.x = 150
	x.pressed.connect(game.hud.close_shop)
	foot.add_child(x)

func _trade(cols: Control) -> void:
	var b := game.bank
	var slot := Net.my_slot
	var mine := game.my_bank()
	var me := game.mine()
	var l := _col(cols, "Của bạn: %d PC" % mine[0], 6)
	for i in Tuning.SHOP.size():
		var fire := i == 2 and Items.reg == 1
		var c := Bank.cost(me.chr, i)
		var full := Bank.full(i, me.medkits, mine[1], mine[2], mine[3])
		var have: String = ["Có %d/%d" % [me.medkits, Tuning.MEDKIT_MAX], "Còn %d/%d" % [mine[1], Tuning.VEST_HEAVY if mine[3] else Tuning.VEST_MAX], "Có %d/%d" % [mine[2], Tuning.NADE_MAX]][i]
		var bt := UI.button("Đã đầy" if full else "%d PC" % c, not full and mine[0] >= c)
		bt.disabled = full or mine[0] < c
		bt.pressed.connect(func() -> void: Net.act(["buy", i]))
		_line(l, 8 if fire else i, "%s  (%s)" % ["Lựu đạn lửa" if fire else Tuning.SHOP[i], have], "Nổ rồi để lại vùng lửa, mang tối đa 3" if fire else "Tự hồi 60 HP và giải hết độc, mang tối đa 3" if i == 0 and Items.reg else Tuning.SHOP_TEXT[i], bt)
	if me.chr == Skills.KENZA:
		l.add_child(UI.label("Kenza chế tạo rẻ hơn 20%, rã đồ được nhiều hơn.", 15, Tuning.COLORS[1]))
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
		_line(r, 3 + u if u < 3 else -14, "%s  (cấp %d/%d)" % ["Thuyền" if u == Bank.GEN and Items.reg else Tuning.UPG[u], lv, top], "Thuyền thêm 25% máu mỗi cấp" if u == Bank.GEN and Items.reg else Tuning.UPG_TEXT[u], bt)
	r.add_child(UI.label("Bấm để bỏ phiếu, bấm lại để rút. Đủ phiếu thì mua ngay.", 15, UI.DIM))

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

func _line(parent: Control, icon: int, a: String, b: String, bt: Button, pic: Control = null, pad := 8) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 1, pad))
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(pic if pic else _icon(icon))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	if pad < 8:
		v.add_theme_constant_override("separation", 0)
	v.add_child(UI.label(a, 17))
	var d := UI.label(b, 14, UI.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	bt.custom_minimum_size = Vector2(140, 42)
	bt.add_theme_font_size_override("font_size", 15)
	h.add_child(bt)

# ---------- Chế tạo ----------
func _craft(cols: Control) -> void:
	var me := game.mine()
	var d := game.my_bag()
	var pc: int = game.my_bank()[0]
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	cols.add_child(v)
	var have := HBoxContainer.new()
	have.add_theme_constant_override("separation", 8)
	have.add_child(_icon(6, 28))
	have.add_child(UI.label("%d PC   " % pc, 19, Color("f0c04a")))
	for k: int in Items.mats():
		have.add_child(_icon(-1 - k, 28))
		have.add_child(UI.label("%s %d   " % [Tuning.ITEMS[k], d.bag[k]], 17))
	if me.chr == Skills.KENZA:
		have.add_child(UI.label("Kenza tốn ít hơn 20%", 15, Tuning.COLORS[1]))
	v.add_child(have)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 6)
	v.add_child(g)
	for r in _shown_recipes(d):
		g.add_child(_recipe(r, me.chr, d, pc))

## Khu vực 2 có 16 công thức, không vừa một trang: chỉ hiện đạn của súng đang có, bỏ súng trường và lựu đạn thường.
func _shown_recipes(d: Dictionary) -> Array:
	if Items.reg == 0:
		return range(12)
	var o := [12, 1, 2, 3]
	for g in 5:
		if g in d.guns or d.bag[Items.gun(g)] > 0:
			o.append(13 if g == Items.FLAME else 4 + g)
	o.append_array([14, 15, 8, 9, 10, 11])
	return o.slice(0, 15)

func _recipe(r: int, chr: int, d: Dictionary, pc: int) -> Control:
	var c := Items.cost(r, chr, d.pack)
	var text: String = Tuning.GUN_TEXT[r] if r < 4 else "+%d viên" % Tuning.AMMO_CRAFT[r - 4] if r < 8 \
			else Tuning.RECIPE_TEXT2[r - 12] if r > 11 else ["Đâm và làm chậm zombie dẫm vào", "Nổ khi zombie tới gần", "Đỡ thay 100 sát thương, nặng 7 kg", "Túi thêm 5 ô (cấp %d/3)" % d.pack][r - 8]
	var ammo := r >= 4 and r < 8 or r == 13
	var why := ""
	var known := Net.legacy.knows(r, d.pack)
	if not known:
		text = "Bản vẽ ở két " + Tuning.SAFE_WHERE[Legacy.print_of(r, d.pack)]
	if not known:
		why = "Thiếu bản vẽ"
	elif (r < 4 or r == 12) and (Items.gun_of(Items.made(r)) in d.guns or d.bag[Items.made(r)] > 0) or r == 15 and d.suit:
		why = "Đã có"
	elif r == 14 and d.bag[Items.NADE] >= Tuning.NADE_MAX or r in [8, 9] and d.bag[r + 1] >= Tuning.TRAP_MAX or r == 11 and d.pack >= 3 or r == 10 and d.heavy and game.my_bank()[1] >= Tuning.VEST_HEAVY:
		why = "Tối đa"
	elif ammo and d.bag[Items.made(r)] >= Items.limit(Items.made(r), d.fit):
		why = "Đã đầy"
	elif ammo and d.packs >= Tuning.AMMO_PACKS:
		why = "Hết lượt"
	var ok: bool = why == "" and pc >= c[0]
	var mats := Items.mats()
	for k in mats.size():
		ok = ok and d.bag[mats[k]] >= c[k + 1]
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 1, 6))
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(318, 90)
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(_gun_pic(Items.gun_of(Items.made(r)), 72) if r < 4 or r == 12 else _icon([-4, -5, -6, -7, -10, -11, -12, -13, 0, -18, -19, -15][r - 4], 34))
	var t := VBoxContainer.new()
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 0)
	t.add_child(UI.label(Items.recipe_name(r) + ("  x%d" % d.bag[Items.made(r)] if r in [8, 9, 14] else ""), 17))
	var s := UI.label(text, 13, UI.DIM)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(s)
	h.add_child(t)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(h)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 4)
	v.add_child(low)
	for k in c.size():
		if c[k] > 0:
			low.add_child(_icon(6 if k == 0 else -1 - mats[k - 1], 20))
			low.add_child(UI.label("%d " % c[k], 15, UI.TEXT if (pc if k == 0 else d.bag[mats[k - 1]]) >= c[k] else UI.RED))
	var fill := Control.new()
	fill.size_flags_horizontal = SIZE_EXPAND_FILL
	low.add_child(fill)
	var bt := UI.button(why if why != "" else "Chế tạo", ok)
	bt.disabled = not ok
	bt.custom_minimum_size = Vector2(92, 30)
	bt.add_theme_font_size_override("font_size", 14)
	p.modulate.a = 1.0 if known else 0.55
	bt.pressed.connect(func() -> void: Net.act(["craft", r]))
	low.add_child(bt)
	return p

# ---------- Phụ kiện súng ----------
func _parts(cols: Control) -> void:
	var me := game.mine()
	var d := game.my_bag()
	var pc: int = game.my_bank()[0]
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	cols.add_child(v)
	var have := HBoxContainer.new()
	have.add_theme_constant_override("separation", 8)
	have.add_child(_icon(6, 28))
	have.add_child(UI.label("%d PC   " % pc, 19, Color("f0c04a")))
	for k: int in [Items.SCRAP, Items.ELEC]:
		have.add_child(_icon(-1 - k, 28))
		have.add_child(UI.label("%s %d   " % [Tuning.ITEMS[k], d.bag[k]], 17))
	v.add_child(have)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	for g in 5:
		if not g in d.guns and d.bag[Items.gun(g)] < 1:
			continue
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 1, 10))
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		p.custom_minimum_size.x = 236
		row.add_child(p)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 6)
		p.add_child(c)
		var pic := _gun_pic(g, 170, d.fit[g])
		pic.size_flags_horizontal = SIZE_SHRINK_CENTER
		c.add_child(pic)
		var nm := UI.label(Tuning.GUNS[g], 19, UI.HOT)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(nm)
		for k: int in Items.parts(g):
			c.add_child(_part_row(g, k, me.chr, d, pc))
	v.add_child(_note_box("Mở bản vẽ một lần ở Nghiên cứu hoặc trong két, giữ mãi. Mỗi lần chơi khu vực mới thì lắp lại bằng nguyên liệu. Mất súng hoặc đưa súng cho người khác thì mất phụ kiện."))

func _part_row(g: int, k: int, chr: int, d: Dictionary, pc: int) -> Control:
	var i := Items.part_print(g, k)
	var known := Net.legacy.has(i)
	var on: bool = d.fit[g] & 1 << k != 0
	var c := Items.part_cost(k, chr)
	var ok: bool = known and not on and pc >= c[0] and d.bag[Items.SCRAP] >= c[1] and d.bag[Items.ELEC] >= c[2]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.add_child(UI.label(["Ống đạn dài" if g == Items.SHOTGUN else "Băng đạn lớn", "Tay cầm", "Báng súng"][k], 17, UI.GREEN if on else UI.TEXT))
	var t: String = Tuning.PARTS_HELP[k] % [Tuning.G_MAG_BIG[g], Tuning.G_MAG[g]] if k == 0 else Tuning.PARTS_HELP[k]
	var s := UI.label(t if known else "Bản vẽ ở két %s, hoặc mua bằng RP ở Nghiên cứu" % Tuning.SAFE_WHERE[i], 13, UI.DIM)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(200, 52)
	v.add_child(s)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 4)
	v.add_child(low)
	if not on:
		for x: Array in [[6, c[0], pc], [-1 - Items.SCRAP, c[1], d.bag[Items.SCRAP]], [-1 - Items.ELEC, c[2], d.bag[Items.ELEC]]]:
			if x[1] > 0:
				low.add_child(_icon(x[0], 20))
				low.add_child(UI.label("%d " % x[1], 15, UI.TEXT if x[2] >= x[1] else UI.RED))
	var fill := Control.new()
	fill.size_flags_horizontal = SIZE_EXPAND_FILL
	low.add_child(fill)
	var bt := UI.button("Đã lắp" if on else "Lắp" if known else "Thiếu bản vẽ", ok)
	bt.disabled = not ok
	bt.custom_minimum_size = Vector2(76, 30)
	bt.add_theme_font_size_override("font_size", 14)
	bt.pressed.connect(func() -> void: Net.act(["part", g, k]))
	low.add_child(bt)
	v.modulate.a = 1.0 if known else 0.6
	return v

# ---------- Túi đồ ----------
func _bag_tab(cols: Control) -> void:
	var me := game.mine()
	var d := game.my_bag()
	var bank := game.my_bank()
	var l := VBoxContainer.new()
	l.custom_minimum_size.x = 330
	l.add_theme_constant_override("separation", 8)
	cols.add_child(l)
	l.add_child(UI.label("Đang mang", 20))
	for k in 2:
		var g: int = game.guns[k]
		var bt := UI.button("Cất vào túi")
		bt.disabled = g < 0 or game.guns[1 - k] < 0
		bt.pressed.connect(func() -> void: Net.act(["item", Items.UNHOLD, k]))
		_slot(l, _gun_pic(g, 80, d.fit[g]) if g >= 0 else null, "%s. %s" % [Settings.key_name("gun%d" % (k + 1)), Tuning.GUNS[g] if g >= 0 else "Trống"],
			"%d / %d viên" % [game.mags[k], game.spare(g)] if g >= 0 else "Chế tạo hoặc nhặt súng", bt)
	var top: int = Tuning.VEST_HEAVY if d.heavy else Tuning.VEST_MAX
	_slot(l, _icon(-12 if d.heavy else 1), "Giáp nặng" if d.heavy else "Áo giáp", ("Còn %d/%d" % [bank[1], top] if bank[1] > 0 else "Không có") + (", mặc trong áo chống độc" if d.suit else ""), null)
	var kg := game.load_kg()
	var most: float = Net.legacy.carry(Net.my_slot, me.chr)
	var b := game.burden()
	var tint: Color = [UI.GREEN, Color("f0c04a"), UI.HOT, UI.RED][b]
	_slot(l, _icon(-14), "%.1f / %d kg" % [kg, most], ["Nhẹ, không ảnh hưởng", "Hơi nặng: chậm 5%", "Nặng: chậm 10%, lăn tốn sức hơn", "QUÁ TẢI: chậm 28%, không lăn được"][b], null, tint)
	var bar := ProgressBar.new()
	bar.max_value = most
	bar.value = kg
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	bar.add_theme_stylebox_override("fill", UI.box(tint))
	bar.add_theme_stylebox_override("background", UI.box(Color("0d1015")))
	l.add_child(bar)
	var r := VBoxContainer.new()
	r.size_flags_horizontal = SIZE_EXPAND_FILL
	r.add_theme_constant_override("separation", 8)
	cols.add_child(r)
	r.add_child(UI.label("Túi đồ: %d/%d ô%s" % [Items.cells(d.bag), Tuning.PACK_CAP[d.pack], ", balo cấp %d" % d.pack if d.pack > 0 else ""], 20))
	r.add_child(_tiles(d.bag, Tuning.PACK_CAP[d.pack], 10, func(i: int) -> void: pick = i, pick))
	if pick < 0 or d.bag[pick] < 1:
		r.add_child(UI.label("Bấm vào một món để dùng, đưa cho đồng đội, rã hoặc vứt.", 16, UI.DIM))
		return
	_actions(r, pick, d, me.chr)

func _slot(parent: Control, pic: Control, a: String, b: String, bt: Button, tint := UI.DIM) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(UI.PANEL, UI.LINE, 1, 8))
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	if pic:
		h.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.add_child(UI.label(a, 17))
	var d := UI.label(b, 14, tint)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	if bt:
		bt.custom_minimum_size = Vector2(96, 34)
		bt.add_theme_font_size_override("font_size", 14)
		h.add_child(bt)

func _actions(parent: Control, i: int, d: Dictionary, chr: int) -> void:
	var rest := game.phase == Sim.REST
	var n := mini(d.bag[i], Tuning.STACK[i])
	parent.add_child(UI.label("%s: có %d, nặng %.1f kg" % [Items.title(i), d.bag[i], d.bag[i] * Tuning.WEIGHT[i]], 18, UI.HOT))
	if Items.gun_of(i) >= 0:
		parent.add_child(UI.label(Tuning.GUN_TEXT[Items.gun_of(i)], 15, UI.DIM))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 8)
	parent.add_child(f)
	var add := func(t: String, op: int, main := false) -> void:
		var bt := UI.button(t, main)
		bt.custom_minimum_size = Vector2(0, 38)
		bt.add_theme_font_size_override("font_size", 15)
		bt.pressed.connect(func() -> void: Net.act(["item", op, i]))
		f.add_child(bt)
	if Items.gun_of(i) >= 0:
		add.call("Cầm ở phím %s" % Settings.key_name("gun1"), Items.HOLD_A, true)
		add.call("Cầm ở phím %s" % Settings.key_name("gun2"), Items.HOLD_B, true)
	for a: Actor in game.actors.values():
		if not a.me and a.on and (rest or a.position.distance_to(game.pos) < Tuning.GIVE_RANGE):
			add.call("Đưa %d cho %s" % [n, a.who], Items.GIVE + a.slot)
	if rest:
		add.call("Cất %d vào kho" % n, Items.STORE)
		var m := Items.scraps(i, chr)
		if m.max() > 0:
			var got: Array = []
			for k in m.size():
				if m[k] > 0:
					got.append("%d %s" % [m[k], Tuning.ITEMS[Items.mats()[k]].to_lower()])
			add.call("Rã lấy " + ", ".join(got), Items.BREAK)
		if Items.price(i) > 0:
			add.call("Bán %d được %d PC" % [n, Items.price(i) * n], Items.SELL)
	add.call("Vứt %d" % n, Items.TOSS)

## Các ô của một túi. Món nhiều ô thì rộng hơn.
func _tiles(bag: Array, cap: int, per_row: int, tap: Callable, chosen := -1) -> Control:
	var f := HFlowContainer.new()
	f.custom_minimum_size.x = per_row * (TILE + 4)
	f.add_theme_constant_override("h_separation", 4)
	f.add_theme_constant_override("v_separation", 4)
	for i: int in [18, 11, 12, 13, 14, 7, 8, 9, 10, 3, 4, 5, 6, 17, 0, 1, 2, 15, 16]:
		var left: int = bag[i]
		while left > 0:
			var n := mini(left, Tuning.STACK[i])
			left -= n
			var w: int = Tuning.CELLS[i]
			var bt := Button.new()
			bt.custom_minimum_size = Vector2(w * TILE + (w - 1) * 4, TILE)
			bt.focus_mode = FOCUS_NONE
			bt.tooltip_text = Items.title(i)
			bt.add_theme_stylebox_override("normal", UI.box(UI.PANEL, UI.HOT if i == chosen else UI.LINE, 2))
			bt.add_theme_stylebox_override("hover", UI.box(UI.PANEL.lightened(0.12), UI.HOT, 2))
			bt.add_theme_stylebox_override("pressed", UI.box(UI.PANEL.darkened(0.15), UI.HOT, 2))
			var pic := _item_pic(i, 36)
			pic.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
			bt.add_child(pic)
			if Tuning.STACK[i] > 1:
				var c := UI.label(str(n), 14)
				c.add_theme_color_override("font_outline_color", Color("101218"))
				c.add_theme_constant_override("outline_size", 6)
				c.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3)
				c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				c.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
				c.mouse_filter = MOUSE_FILTER_IGNORE
				bt.add_child(c)
			bt.pressed.connect(tap.bind(i))
			f.add_child(bt)
	for k in maxi(0, cap - Items.cells(bag)):
		var e := Panel.new()
		e.custom_minimum_size = Vector2(TILE, TILE)
		e.mouse_filter = MOUSE_FILTER_IGNORE
		e.add_theme_stylebox_override("panel", UI.box(Color("0d1015"), Color("262d36"), 1))
		f.add_child(e)
	return f

# ---------- Kho chung ----------
func _store(cols: Control) -> void:
	var d := game.my_bag()
	var cap: int = Tuning.STORE_CAP[game.bank.upg[Bank.CHEST]]
	for side in 2:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 8)
		cols.add_child(v)
		var bag: Array = game.bank.store if side else d.bag
		var most: int = cap if side else Tuning.PACK_CAP[d.pack]
		v.add_child(UI.label("%s: %d/%d ô" % ["Kho chung" if side else "Túi của bạn", Items.cells(bag), most], 20))
		v.add_child(UI.label("Bấm để lấy về túi" if side else "Bấm để cất vào kho", 15, UI.DIM))
		v.add_child(_tiles(bag, most, 8, func(i: int) -> void: Net.act(["item", Items.TAKE if side else Items.STORE, i])))

# ---------- Nghiên cứu ----------
func _ballot(k: int) -> Button:
	var l := Net.legacy
	var c := l.price(k)
	var n: Array = l.votes.get(k, [])
	var bt := UI.button(("%d RP   " % c if c > 0 else "Chọn   ") + "%d/%d phiếu" % [n.size(), l.need], Net.my_slot in n)
	bt.disabled = l.rp < c
	bt.pressed.connect(func() -> void:
		Sfx.play("vote")
		Net.act(["study", k]))
	return bt

func _lab(cols: Control) -> void:
	var l := Net.legacy
	var v := _col(cols, "Bản vẽ của đội: %d/%d" % [l.found(), Legacy.PRINTS], -13)
	v.add_theme_constant_override("separation", 5)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 404
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	sc.add_child(list)
	sc.set_deferred("scroll_vertical", _roll)
	sc.get_v_scroll_bar().value_changed.connect(func(x: float) -> void: _roll = int(x))
	for i in Legacy.PRINTS:
		var bt: Button
		if l.prints[i] > 0 or l.open_all:
			bt = UI.button("Đã có" if l.prints[i] > 0 else "Tạm mở")
			bt.disabled = true
		else:
			bt = _ballot(Legacy.PRINT + i)
		var pic: Control = _gun_pic(i + 1, 60) if i < 3 else _gun_pic(4, 60) if i == Legacy.FLAMER else null
		if i >= Legacy.MAG_R:   # phụ kiện: vẽ khẩu súng đã lắp món đó
			pic = _gun_pic([0, 1, 2, 0, 3][i - Legacy.MAG_R], 60, [1, 1, 1, 2, 4][i - Legacy.MAG_R])
		_line(list, [0, 0, 0, -11, -12, -13, -13][mini(i, 6)], Tuning.PRINT_NAME[i], "Két %s" % Tuning.SAFE_WHERE[i], bt, pic, 5)
	var r := _col(cols, "Điểm nghiên cứu: %d RP" % l.rp, 7)
	if l.open_all:
		r.add_child(_note_box("Đang chơi thử nghiệm: mọi công thức đều mở, đổi lại không nhận RP, bản vẽ và kinh nghiệm."))
	elif not l.gift:
		r.add_child(UI.label("Cả đội chọn miễn phí một bản vẽ súng", 17, UI.HOT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		r.add_child(row)
		for g in 3:
			var box := VBoxContainer.new()
			box.size_flags_horizontal = SIZE_EXPAND_FILL
			row.add_child(box)
			box.add_child(_gun_pic(g + 1, 90))
			var nm := UI.label(Tuning.PRINT_NAME[g], 15)
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(nm)
			if l.price(g) == 0:
				var bt := _ballot(g)
				bt.add_theme_font_size_override("font_size", 14)
				box.add_child(bt)
	for b in 3:
		var lv: int = l.lab[b]
		var bt: Button
		if l.price(Legacy.LAB + b) < 0:
			bt = UI.button("Tối đa")
			bt.disabled = true
		else:
			bt = _ballot(Legacy.LAB + b)
			bt.disabled = bt.disabled or l.open_all
		_line(r, [3, 5, -14][b], "%s  (cấp %d/%d)" % [Tuning.LABS[b], lv, Tuning.LAB_COST.size()], Tuning.LAB_TEXT[b], bt)
	r.add_child(_note_box("RP có từ xong tầng, tài liệu giấu trong tầng, mẫu vật của tinh anh và Boss. Giữ lại kể cả khi cả đội gục."))

func _note_box(t: String) -> Label:
	var n := UI.label(t, 15, UI.DIM)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return n

# ---------- Nâng cấp nhân vật ----------
func _hero(cols: Control) -> void:
	var l := Net.legacy
	var chr := game.mine().chr
	var slot := Net.my_slot
	var own: Dictionary = l.who[slot]
	if own.is_empty():
		return
	var left := l.spare(slot, chr)
	var next := Legacy.to_next(own.xp)
	var a := VBoxContainer.new()
	a.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_theme_constant_override("separation", 8)
	cols.add_child(a)
	a.add_child(UI.label("%s: còn %d điểm" % [Tuning.CHARS[chr], left], 22, Tuning.COLORS[chr]))
	for k in 4:
		_skill_row(a, k, Tuning.SK[k], Tuning.SK_TEXT[k], own.skill[chr][k], left)
	var b := VBoxContainer.new()
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 8)
	cols.add_child(b)
	b.add_child(UI.label("Riêng cho %s" % Tuning.SKILLS[chr], 22))
	for k in 2:
		_skill_row(b, Legacy.FIRST + k, Tuning.SK_OWN[chr][k], Tuning.SK_OWN_TEXT[chr][k], own.skill[chr][Legacy.FIRST + k], left)
	b.add_child(UI.label("Máu %d   Thể lực %d   Sức mang %d kg" % [l.max_hp(slot, chr), l.stamina(slot, chr), l.carry(slot, chr)], 17, UI.GREEN))
	b.add_child(_note_box(("Còn %d kinh nghiệm nữa thì có thêm 1 điểm." % next if next > 0 else "Đã có đủ %d điểm, mức tối đa." % Tuning.XP_COST.size()) + " Mỗi tầng xong được 10, hạ Boss được 25, độ khó cao được nhiều hơn."))
	b.add_child(_note_box("Bốn nhân vật dùng chung số điểm nhưng chia riêng, nên đổi nhân vật không mất gì."))
	var back := UI.button("Lấy lại hết điểm để chia lại")
	back.disabled = own.skill[chr].max() == 0
	back.pressed.connect(func() -> void: Net.act(["train", -1]))
	b.add_child(back)

func _skill_row(parent: Control, k: int, t: String, text: String, lv: int, left: int) -> void:
	var bt := UI.button("Tối đa" if lv >= Tuning.SK_MAX else "Nâng", lv < Tuning.SK_MAX and left > 0)
	bt.disabled = lv >= Tuning.SK_MAX or left < 1
	bt.pressed.connect(func() -> void:
		Sfx.play("upgrade")
		Net.act(["train", k]))
	var pic: TextureRect = null
	if k >= Legacy.FIRST:  # hình của chính kỹ năng đó
		pic = UI.pic("skills", Rect2([0, 1, 4, 5][game.mine().chr] * 16, 0, 16, 16), Vector2(40, 40))
	_line(parent, [0, 7, -14, 5, 0, 0][k], "%s  (cấp %d/%d)" % [t, lv, Tuning.SK_MAX], text, bt, pic)
