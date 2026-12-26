class_name Talk
extends Control
## Lời nói trong trận, không dừng trò chơi. Nhân vật có mặt thì nói bằng bong bóng trên đầu,
## người ở lối bên kia nói qua bộ đàm, Mister V có khung riêng phía trên.
const LATE := 7.0          # câu chờ lâu hơn thế thì bỏ, trừ câu chỉ cách làm của Kenza
var game: Game
var _wait: Array = []      # [mã, tuổi]
var _now: Say              # câu đang nói
var _cry: Say              # câu gục và cứu nhau, chen ngang được

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

## Lời của một mã: [ai, vẻ mặt, câu]. Vài câu trong cảnh phòng nghỉ cũng được nói lại ở đây.
static func line(id: String) -> Array:
	if Lines.TALK.has(id):
		return Lines.TALK[id]
	for e: Array in Lines.SCENES.get(id.get_slice("-", 0), []):
		if e[0] == id:
			return [e[1], e[2], e[4].trim_prefix("“").trim_suffix("”")]
	return []

func push(id: String) -> void:
	if not Settings.v.mc or line(id).is_empty():
		return
	if id.begins_with("CG"):
		if _cry:
			_cry.queue_free()
		_cry = _make(id, true)
		return
	_wait.append([id, 0.0])

func clear() -> void:
	_wait.clear()
	for s: Say in [_now, _cry]:
		if s:
			s.queue_free()
	_now = null
	_cry = null

## Mister V đang nói ở phía trên màn hình.
func mc_busy() -> bool:
	return _now != null and _now.mode == Say.MC

func bubbling() -> bool:
	return _now != null and _now.mode == Say.BUBBLE

func skip() -> void:
	if _now:
		_now.left = 0.0

func _make(id: String, cry := false) -> Say:
	var s := Say.new()
	s.talk = self
	s.cry = cry
	s.setup(line(id))
	add_child(s)
	return s

func _process(dt: float) -> void:
	for x: Array in _wait:
		x[1] += dt
	_wait = _wait.filter(func(x: Array) -> bool: return x[1] < LATE or x[1] < LATE * 3.0 and line(x[0])[0] == "Kenza")
	if _cry and _cry.left <= 0.0:
		_cry.queue_free()
		_cry = null
	if _now and _now.left <= 0.0:
		_now.queue_free()
		_now = null
	if _now == null and _wait.size() > 0:
		_now = _make(_wait.pop_front()[0])

class Say extends Control:
	enum { BUBBLE, RADIO, MC }
	const W := 268.0
	var talk: Talk
	var cry := false
	var mode := BUBBLE
	var left := 3.0
	var who: Actor
	var _t := 0.0
	var _l: RichTextLabel
	var _p: Panel
	var _tail := Polygon2D.new()
	var _h := 0.0

	func setup(l: Array) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var c: Color = StoryView.COL[l[0]]
		left = 1.9 + l[2].length() * 0.052
		if l[0] == "Mister V":
			mode = MC
		else:
			var k: int = StoryView.ROW[l[0]]
			for a: Actor in talk.game.actors.values():
				if a.chr == k and a.on and a.state != Sim.OUT:
					who = a
			if who == null or not _seen(who):
				mode = RADIO
		match mode:
			BUBBLE:
				_h = maxf(56.0, StoryView.tall(l[2], 17, W) * 1.12 + 14.0)
				_tail.color = c
				add_child(_tail)
				_p = StoryView.panel(Rect2(0, 0, W + 74, _h), Color(0.957, 0.937, 0.886, 0.96), c, 3)
				_face(l, 44, Vector2(7, _h * 0.5 - 22))
				_l = StoryView.text(l[2], 17, W, Color("16181d"))
				_l.position = Vector2(60, (_h - StoryView.tall(l[2], 17, W) * 1.12) * 0.5 - 1)
			RADIO:
				_h = maxf(92.0, StoryView.tall(l[2], 17, 300) * 1.12 + 40.0)
				_p = StoryView.panel(Rect2(0, 0, 410, _h), Color(0.05, 0.065, 0.085, 0.94), c, 3)
				_face(l, 76, Vector2(8, 8))
				for y in range(0, 76, 4):  # vạch nhiễu
					var s := ColorRect.new()
					s.color = Color(0, 0, 0, 0.22)
					s.position = Vector2(8, 8 + y)
					s.size = Vector2(76, 2)
					s.mouse_filter = MOUSE_FILTER_IGNORE
					_p.add_child(s)
				var n := UI.label("%s (bộ đàm)" % l[0], 15, c)
				n.position = Vector2(96, 5)
				_p.add_child(n)
				_l = StoryView.text(l[2], 17, 300)
				_l.position = Vector2(96, 28)
			MC:
				_h = maxf(96.0, StoryView.tall(l[2], 18, 540) * 1.12 + 42.0)
				_p = StoryView.panel(Rect2(0, 0, 664, _h), Color(0.17, 0.06, 0.08, 0.95), c, 3)
				_face(l, 80, Vector2(8, 8))
				var n := UI.label("Mister V", 16, Color("ffb3a8"))
				n.position = Vector2(102, 6)
				_p.add_child(n)
				_l = StoryView.text(l[2], 18, 540)
				_l.position = Vector2(102, 30)
		_p.add_child(_l)
		add_child(_p)
		modulate.a = 0.0

	func _face(l: Array, size: float, at: Vector2) -> void:
		var f := StoryView.face(l[0], l[1], size)
		f.position = at
		_p.add_child(f)

	func _at(a: Actor) -> Vector2:
		return talk.game.get_global_transform_with_canvas() * a.position / talk.game.hud.zoom()

	func _seen(a: Actor) -> bool:
		return Rect2(Vector2.ZERO, talk.size).grow(-30).has_point(_at(a))

	func _process(dt: float) -> void:
		_t += dt
		left -= dt
		modulate.a = clampf(minf(_t * 8.0, left * 5.0), 0.0, 1.0)
		_l.visible_characters = int(_t * 60.0)
		if int(_t * 60.0) < _l.get_total_character_count() and int(_t * 15.0) != int((_t - dt) * 15.0):
			Sfx.play("blip", Vector2.INF, -13.0, 0.16)
		var s := talk.size
		match mode:
			BUBBLE:
				if not is_instance_valid(who):
					left = 0.0
					return
				var head := _at(who) - Vector2(0, 58)
				var at := Vector2(clampf(head.x - _p.size.x * 0.5, 10, s.x - _p.size.x - 10), clampf(head.y - _h - 14, 112, s.y - _h - 160))
				_p.position = at
				_tail.visible = at.y + _h < head.y + 8 and absf(head.x - at.x - _p.size.x * 0.5) < _p.size.x * 0.5 - 14
				_tail.polygon = PackedVector2Array([Vector2(head.x - 9, at.y + _h - 2), Vector2(head.x + 9, at.y + _h - 2), head])
			RADIO:
				_p.position = Vector2(24, s.y * (0.52 if cry else 0.33))
			MC:
				_p.position = Vector2((s.x - _p.size.x) * 0.5, 120)
