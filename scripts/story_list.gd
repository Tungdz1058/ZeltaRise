class_name StoryList
extends CanvasLayer
## Xem lại cốt truyện từ menu: chỉ những cảnh máy này đã từng thấy.
signal closed
var _view: StoryView
var _scene := ""
var _i := 0
var _more: Array = []
var _reg := 0
var _box: Control

func _ready() -> void:
	layer = 2
	var bg := TextureRect.new()
	bg.texture = load("res://assets/img/menu%s.png" % ("2" if Net.start_reg else ""))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.22, 0.22, 0.27)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_fill()

func _fill() -> void:
	if _box:
		_box.queue_free()
	var cc := CenterContainer.new()
	_box = cc
	var order: Array = Tale.ORDER2 if _reg else Tale.ORDER
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 860
	v.add_theme_constant_override("separation", 10)
	cc.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var t := UI.label("Cốt truyện", 32, UI.HOT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	for r in 2:
		var rb := UI.button("Khu vực %d" % (r + 1), r == _reg)
		rb.pressed.connect(func() -> void:
			_reg = r
			_fill())
		top.add_child(rb)
	var seen: Array = order.filter(func(k: String) -> bool: return k in Net.watched)
	v.add_child(UI.label("Đã xem %d/%d cảnh. Cảnh chưa gặp sẽ mở khi bạn chơi tới đó." % [seen.size(), order.size()], 17, UI.DIM))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for k: String in order:
		var ok := k in seen
		var b := UI.button(Tale.NAMES[k] if ok else "Chưa mở")
		b.custom_minimum_size = Vector2(280, 42)
		b.disabled = not ok
		b.pressed.connect(func() -> void: _play([k]))
		g.add_child(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var all := UI.button("Xem lại từ đầu", true)
	all.disabled = seen.is_empty()
	all.pressed.connect(func() -> void: _play(seen.filter(func(k: String) -> bool: return not Tale.core(k).begins_with("D"))))  # tài liệu đã nằm trong cảnh phòng nghỉ
	var back := UI.button("Quay lại")
	back.pressed.connect(func() -> void:
		closed.emit()
		queue_free())
	for b: Button in [all, back]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

func _play(list: Array) -> void:
	_more = list.duplicate()
	_scene = _more.pop_front()
	_i = 0
	_view = StoryView.new()
	_view.world = false
	_view.next.connect(func(_k: int) -> void: _turn(1))
	_view.skip.connect(func(_k: int) -> void: _turn(9999))
	add_child(_view)
	_turn(0)

func flags() -> int:
	var f := 0
	for k in 4:
		if ("2D%d" if _reg else "D%d") % (k + 1) in Net.watched:
			f |= 1 << k
		if _reg and "D%d" % (k + 1) in Net.watched:
			f |= Tale.OLD
	return f

## Ở menu không có sân đấu để dựng cảnh cắt, nên chỉ chiếu những đoạn có chữ.
func _lines() -> Array:
	return Tale.lines(_scene, flags()).filter(func(e: Array) -> bool: return e[1] != "Shot")

func _turn(by: int) -> void:
	_i += by
	var l := _lines()
	if _i >= l.size():
		if _more.is_empty():
			_view.queue_free()
			_view = null
			return
		_scene = _more.pop_front()
		_i = 0
		l = _lines()
	_view.show_line(l, _i)
