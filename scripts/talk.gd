class_name Talk
extends Control
## Lời nói trong trận, không dừng trò chơi: một khung ở góc trái màn hình, có chân dung, mỗi lần một câu.
const LATE := 7.0          # câu chờ lâu hơn thế thì bỏ
const KEEP := 24.0         # trừ câu chỉ cách làm: chờ được lâu hơn
const CRY_LATE := 4.0      # câu gục và cứu nhau: chen lên đầu hàng, trễ quá thì thôi
const W := 440.0
var game: Game
var _wait: Array = []      # [mã, tuổi]
var _now: Say              # câu đang nói

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

## Lời của một mã: [ai, vẻ mặt, câu]. Câu nhặt Phoenix Core nằm trong cảnh phòng nghỉ nhưng nói ở đây.
static func line(id: String) -> Array:
	if Lines.TALK.has(id):
		return Lines.TALK[id]
	for e: Array in Lines.SCENES.get(id.get_slice("-", 0), []):
		if e[0] == id:
			return [e[1], e[2], e[4].trim_prefix("“").trim_suffix("”")]
	return []

## CG-01 tới CG-12 và 2CG-04 tới 2CG-07: gục, cứu, được cứu.
static func cry(id: String) -> bool:
	return id.begins_with("CG") and int(id.right(2)) <= 12 or id in ["2CG-04", "2CG-05", "2CG-06", "2CG-07"]

static func life(id: String) -> float:
	return CRY_LATE if cry(id) else KEEP if Tale.core(id).begins_with("CG") or line(id)[0] == "Kenza" else LATE

func push(id: String) -> void:
	if not Settings.v.mc or line(id).is_empty():
		return
	if cry(id):
		var at := 0
		while at < _wait.size() and cry(_wait[at][0]):
			at += 1
		_wait.insert(at, [id, 0.0])
	else:
		_wait.append([id, 0.0])

func clear() -> void:
	_wait.clear()
	if _now:
		_now.queue_free()
	_now = null

func skip() -> void:
	if _now:
		_now.left = 0.0

func _process(dt: float) -> void:
	for x: Array in _wait:
		x[1] += dt
	_wait = _wait.filter(func(x: Array) -> bool: return x[1] < life(x[0]))
	if _now and _now.left <= 0.0:
		_now.queue_free()
		_now = null
	if _now == null and _wait.size() > 0:
		_now = Say.new()
		_now.setup(line(_wait.pop_front()[0]))
		add_child(_now)
	if _now:
		_now.position = Vector2(24, size.y * 0.36)  # dưới danh sách đồng đội
		_now.ghost = move_toward(_now.ghost, 0.22 if _covers() else 1.0, dt * 5.0)

## Khung đang nằm đè lên nhân vật mình điều khiển, hoặc lên chỗ sát bên.
func _covers() -> bool:
	if game == null or game.v3 or not game.is_inside_tree() or game.mine() == null:
		return false
	var k := get_global_transform_with_canvas().affine_inverse() * game.get_global_transform_with_canvas()
	var a := k * (game.mine().position + Vector2(-13, -40))
	var b := k * (game.mine().position + Vector2(13, 5))
	return Rect2(_now.position, _now.box).grow(18).intersects(Rect2(a, b - a))

class Say extends Control:
	var left := 3.0
	var ghost := 1.0          # khung mờ đi khi nhân vật đứng phía sau
	var box := Vector2(W, 98)
	var _t := 0.0
	var _l: RichTextLabel

	func setup(l: Array) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		var c: Color = StoryView.COL[l[0]]
		left = 1.9 + l[2].length() * 0.052
		var w := W - 116.0
		var h := maxf(98.0, StoryView.tall(l[2], 17, w) * 1.12 + 46.0)
		box = Vector2(W, h)
		var mc: bool = l[0] == "Mister V"
		var p := StoryView.panel(Rect2(0, 0, W, h), Color(0.17, 0.06, 0.08, 0.94) if mc else Color(0.05, 0.065, 0.085, 0.92), c, 3)
		add_child(p)
		var f := StoryView.face(l[0], l[1], 82)
		f.position = Vector2(8, 8)
		p.add_child(f)
		var n := UI.label(l[0], 16, c)
		n.position = Vector2(100, 6)
		p.add_child(n)
		_l = StoryView.text(l[2], 17, w)
		_l.position = Vector2(100, 31)
		p.add_child(_l)
		modulate.a = 0.0

	func _process(dt: float) -> void:
		_t += dt
		left -= dt
		modulate.a = clampf(minf(_t * 8.0, left * 5.0), 0.0, 1.0) * ghost
		_l.visible_characters = int(_t * 60.0)
		if int(_t * 60.0) < _l.get_total_character_count() and int(_t * 15.0) != int((_t - dt) * 15.0):
			Sfx.play("blip", Vector2.INF, -13.0, 0.16)
