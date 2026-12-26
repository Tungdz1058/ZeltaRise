class_name Tale
extends RefCounted
## Cảnh truyện có khung thoại lớn: mở đầu, phòng nghỉ, thang máy, trước và sau Boss. Chỉ chạy trên host.
## Trong lúc chiếu thì trận đấu đứng yên. Mọi người cùng bấm thì sang câu; chơi nhóm còn tự chuyển để không ai giữ chân cả đội.
const INTRO := ["MD1", "MD2", "MD3", "MD4", "P0"]
const BUCKER := 16         # cờ: Bucker được cứu ở tầng này. Cờ 1, 2, 4, 8 là đã nhặt tài liệu tầng 1 tới 4
const NEEDS := {"P1-16": 1, "P1-17": 1, "P1-18": 1, "P2-17": 2, "P2-18": 2, "P2-19": 2,
	"P3-08": 4, "P3-09": 4, "P3-10": 4, "P3-11": 4, "P4-19": 8, "P4-20": 8, "X3-05": BUCKER}
const UNLESS := {"X3-04": BUCKER}
const HIDDEN := ["P3-07"]  # nói lúc nhặt Phoenix Core, không nằm trong cảnh
const NAMES := {"MD1": "Thế giới", "MD2": "Phòng tập kết", "MD3": "Mister V", "MD4": "Viên thuốc",
	"P0": "Trước tầng 1", "D1": "Tài liệu 1", "X1": "Thang máy sau tầng 1", "P1": "Hồi ức của Fort",
	"D2": "Tài liệu 2", "X2": "Thang máy sau tầng 2", "P2": "Hồi ức của Bucker", "D3": "Tài liệu 3",
	"X3": "Thang máy sau tầng 3", "P3": "Hồi ức của Renna", "D4": "Tài liệu 4", "X4": "Thang máy sau tầng 4",
	"P4": "Hồi ức của Kenza", "T5": "The Furnace Warden", "KT": "Sự thật đầu tiên"}
## Thứ tự trong mục xem lại ở menu.
const ORDER := ["MD1", "MD2", "MD3", "MD4", "P0", "X1", "P1", "D1", "X2", "P2", "D2", "X3", "P3", "D3", "X4", "P4", "D4", "T5", "KT"]

var queue: Array = []      # cảnh đang chiếu ở đầu hàng
var at := 0
var t := 0.0
var flags := 0
var nexts := {}            # ô nào đã bấm tiếp ở câu này
var skips := {}            # ô nào muốn bỏ qua

## Những câu của một cảnh, theo điều kiện đang có. Cảnh D1 tới D4 là riêng phần tài liệu.
static func lines(scene: String, has: int) -> Array:
	var doc := scene.begins_with("D")
	var from: Array = Lines.SCENES.get("P" + scene.right(1) if doc else scene, [])
	return from.filter(func(e: Array) -> bool:
		var need: int = NEEDS.get(e[0], 0)
		if doc:
			return need > 0
		return not e[0] in HIDDEN and need & has == need and not UNLESS.get(e[0], 0) & has)

static func seconds(e: Array) -> float:
	return 2.4 + (e[3].length() + e[4].length()) * 0.05

func on() -> bool:
	return queue.size() > 0

func now() -> Array:
	return lines(queue[0], flags)

## Cảnh nào phải chiếu khi bước vào phòng nghỉ sau tầng `floor_no`.
static func for_rest(floor_no: int, has: int, seen: Array, again: bool) -> Array:
	if floor_no == 0:
		return INTRO.duplicate() if again else INTRO.filter(func(k: String) -> bool: return not k in seen)
	var p := "P%d" % floor_no
	if again or not p in seen:
		return [p]
	var d := "D%d" % floor_no
	return [d] if has & 1 << floor_no - 1 and not d in seen else []

## quiet: đang dựng tầng mới, máy khách sẽ nhận cảnh này trong gói mở màn.
func start(list: Array, has: int, quiet := false) -> void:
	if list.is_empty():
		return
	queue = list.duplicate()
	flags = has
	if quiet:
		at = 0
		t = 0.0
	else:
		_line(0)

func _line(i: int) -> void:
	at = i
	t = 0.0
	nexts.clear()
	Net.send_event(["tale", view()])

func view() -> Dictionary:
	return {"scene": queue[0], "i": at, "flags": flags, "more": queue.size() - 1, "next": nexts.keys(), "skip": skips.keys(), "t": t} if on() else {}

func act(s: Sim, p: Sim.P, what: String, i: int) -> void:
	if not on() or i != at or not p.on:
		return
	(skips if what == "skip" else nexts)[p.slot] = true
	Net.send_event(["tale", view()])
	_count(s)

func step(s: Sim, dt: float) -> void:
	t += dt
	if not Net.solo and t >= seconds(now()[at]):
		_go()
	else:
		_count(s)

func _count(s: Sim) -> void:
	if not on():
		return
	var all := s.ps.filter(func(p: Sim.P) -> bool: return p.on)
	if all.is_empty():
		return
	var yes := func(d: Dictionary) -> int: return all.filter(func(p: Sim.P) -> bool: return d.has(p.slot)).size()
	if yes.call(skips) * 2 > all.size():  # quá nửa muốn bỏ qua thì bỏ cả chuỗi cảnh
		while on():
			_done()
		_end()
		if s.phase == Sim.REST:  # bỏ qua thì vẫn được nhắc mục tiêu của tầng tới
			s.voice.chain(Voice.RECAP.get(s.round_no, []), 0.4)
	elif yes.call(nexts) == all.size():
		_go()

func _go() -> void:
	if at + 1 < now().size():
		return _line(at + 1)
	_done()
	skips.clear()
	if on():
		_line(0)
	else:
		_end()

func _done() -> void:
	var k: String = queue.pop_front()
	Net.legacy.see([k, "D" + k.right(1)] if k.begins_with("P") and k != "P0" and flags & 1 << int(k.right(1)) - 1 else [k])

func _end() -> void:
	skips.clear()
	nexts.clear()
	Net.send_event(["tale", {}])
