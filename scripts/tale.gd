class_name Tale
extends RefCounted
## Cảnh truyện có khung thoại lớn: mở đầu, phòng nghỉ, thang máy, trước và sau Boss. Chỉ chạy trên host.
## Trong lúc chiếu thì trận đấu đứng yên. Mọi người cùng bấm thì sang câu; chơi nhóm còn tự chuyển để không ai giữ chân cả đội.
const INTRO := ["MD1", "MD2", "MD3", "MD4", "P0"]
const BUCKER := 16         # cờ: Bucker được cứu ở tầng này. Cờ 1, 2, 4, 8 là đã nhặt tài liệu tầng 1 tới 4
const NEEDS := {"P1-23": 1, "P1-24": 1, "P1-25": 1, "P1-26": 1, "P2-22": 2, "P2-23": 2, "P2-24": 2,
	"P3-08": 4, "P3-09": 4, "P3-10": 4, "P3-11": 4, "P3-12": 4, "P4-24": 8, "P4-25": 8, "P4-26": 8, "X3-07": BUCKER,
	"2P1-11": 1, "2P1-12": 1, "2P1-13": 1, "2P1-14": 1 | OLD, "2P2-11": 2, "2P2-12": 2, "2P2-13": 2,
	"2P3-11": 4, "2P3-12": 4, "2P3-13": 4, "2P3-14": 4, "2P4-16": 8, "2P4-17": 8, "2P4-18": 8, "2P4-19": 8}
const OLD := 32            # cờ: ở khu vực 1 đã đọc ít nhất một tài liệu
const UNLESS := {"X3-06": BUCKER}
const PAIR := ["P3-10", "P3-11", "P3-12"]  # so nét chữ: phải có thêm ít nhất một tài liệu trước đó
const HIDDEN := ["P3-07"]  # nói lúc nhặt Phoenix Core, không nằm trong cảnh
const NAMES := {"MD1": "Thế giới", "MD2": "Phòng tập kết", "MD3": "Mister V", "MD4": "Viên thuốc",
	"P0": "Trước tầng 1", "D1": "Tài liệu 1", "X1": "Thang máy sau tầng 1", "P1": "Hồi ức của Fort",
	"D2": "Tài liệu 2", "X2": "Thang máy sau tầng 2", "P2": "Hồi ức của Bucker", "D3": "Tài liệu 3",
	"X3": "Thang máy sau tầng 3", "P3": "Hồi ức của Renna", "D4": "Tài liệu 4", "X4": "Thang máy sau tầng 4",
	"P4": "Hồi ức của Kenza", "V1": "Vào Kho hàng", "V2": "Vào Dây chuyền", "V3": "Vào Phòng máy", "V4": "Vào Tầng hầm",
	"BS": "The Furnace Warden", "KT": "Sự thật đầu tiên",
	"2P0": "Tới đầm lầy", "2V1": "Vào Trạm kiểm soát", "2X1": "Sau cửa thứ nhất", "2P1": "Trước hồ nước", "2D1": "Tài liệu 5",
	"2V2": "Vào Hồ nước độc", "2X2": "Sau cửa thứ hai", "2P2": "Hai bàn tay", "2D2": "Tài liệu 6", "2V3": "Vào Đầm lầy", "2X3": "Bể cuối cùng",
	"2P3": "Bốn lõi lọc", "2D3": "Tài liệu 7", "2V4": "Vào Trạm nghiên cứu", "2X4": "Bốn chữ cái", "2P4": "Bốn tiếng gõ", "2D4": "Tài liệu 8", "2V5": "Hồ Số Năm", "2BS": "The Mireborn", "2KT": "Lời hứa tự do"}
const RISE := "2BS4"        # đã xem cảnh Boss trồi lên của bản 1.4; bản cũ có cảnh khác nên tính riêng
const ONCE := ["CG-16", "CG-17", "CG-18"]  # câu chỉ dạy một lần cho mỗi tiến trình
const AUTO := ["BS", "C5", "2V5", "2BS", "2C5", "2C6"]                 # dựng như phim: chơi một mình cũng tự chạy, bấm Enter thì nhanh hơn
## Thứ tự trong mục xem lại ở menu.
const ORDER := ["MD1", "MD2", "MD3", "MD4", "P0", "V1", "X1", "P1", "D1", "V2", "X2", "P2", "D2", "V3", "X3", "P3", "D3", "V4", "X4", "P4", "D4", "BS", "KT"]
const ORDER2 := ["2P0", "2V1", "2X1", "2P1", "2D1", "2V2", "2X2", "2P2", "2D2", "2V3", "2X3", "2P3", "2D3", "2V4", "2X4", "2P4", "2D4", "2V5", "2BS", "2KT"]

var queue: Array = []      # cảnh đang chiếu ở đầu hàng
var at := 0
var t := 0.0
var flags := 0
var nexts := {}            # ô nào đã bấm tiếp ở câu này
var skips := {}            # ô nào muốn bỏ qua

## Cảnh mở tầng: lần đầu là V1 tới V4 và BS, từ lần sau là một câu ngắn C1 tới C5.
static func opening(floor_no: int, first: bool) -> String:
	var last := Tuning.local(floor_no) == Tuning.ROUNDS
	return ("BS" if last and floor_no <= Tuning.ROUNDS else of("V", floor_no)) if first else of("C", floor_no)

## Tên cảnh loại `kind` của một tầng. Cảnh ở khu vực 2 có số 2 đứng đầu.
static func of(kind: String, floor_no: int) -> String:
	return "%s%s%d" % ["2" if floor_no > Tuning.ROUNDS else "", kind, Tuning.local(floor_no)]

## Loại cảnh, bỏ số khu vực.
static func core(scene: String) -> String:
	return scene.trim_prefix("2")

## Những câu của một cảnh, theo điều kiện đang có. Cảnh D1 tới D4 là riêng phần tài liệu.
static func lines(scene: String, has: int) -> Array:
	var two := "2" if scene.begins_with("2") else ""
	if scene == "2C6":   # Boss trồi lên, bản rút gọn
		return Lines.SCENES["2BS"].filter(func(e: Array) -> bool: return e[0] in ["2BS-08", "2BS-13", "2BS-16"])
	if core(scene).begins_with("C"):
		var id := two + "CV-0" + scene.right(1)
		var l: Array = Lines.TALK[id]
		var one := [id, l[0], l[1], "", "“%s”" % l[2]]
		if core(scene) != "C5":
			return [one]
		if two:   # gặp lại: hồ gõ bốn tiếng, Mister V nói một câu, rồi vào trận
			var l2: Array = Lines.SCENES["2V5"].filter(func(e: Array) -> bool: return e[0] in ["2V5-05", "2V5-09"])
			l2.insert(1, one)
			return l2
		var o: Array = Lines.SCENES.BS.filter(func(e: Array) -> bool: return e[0] in ["BS-10", "BS-15", "BS-16", "BS-20"])
		o.insert(3, one)
		return o
	var doc := core(scene).begins_with("D")
	var from: Array = Lines.SCENES.get(two + "P" + scene.right(1) if doc else scene, [])
	return from.filter(func(e: Array) -> bool:
		var need: int = NEEDS.get(e[0], 0)
		if need & has != need or e[0] in PAIR and not has & 3:
			return false
		return need > 0 if doc else not e[0] in HIDDEN and not UNLESS.get(e[0], 0) & has)

static func seconds(e: Array) -> float:
	if e[1] in ["Shot", "Big"]:
		return float(e[3]) if e[1] == "Shot" else 3.4
	if core(e[0]).begins_with("BS") or e[0].begins_with("2V5"):  # cảnh cắt: nhịp nhanh hơn để giữ căng thẳng
		return 1.6 + (e[3].length() + e[4].length()) * 0.042
	return 2.4 + (e[3].length() + e[4].length()) * 0.05

func on() -> bool:
	return queue.size() > 0

func now() -> Array:
	return lines(queue[0], flags)

## Cảnh nào phải chiếu khi bước vào phòng nghỉ sau tầng `floor_no`.
static func for_rest(floor_no: int, has: int, seen: Array, again: bool, reg := 0) -> Array:
	if floor_no == 0:
		return INTRO.duplicate() if again else INTRO.filter(func(k: String) -> bool: return not k in seen)
	if reg == 1 and floor_no == Tuning.ROUNDS:
		return ["2P0"] if again or not "2P0" in seen else []
	var p := of("P", floor_no)
	if again or not p in seen:
		return [p]
	var d := of("D", floor_no)
	return [d] if has & 1 << Tuning.local(floor_no) - 1 and not d in seen else []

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
	if (not Net.solo or queue[0] in AUTO) and t >= seconds(now()[at]):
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
	Net.legacy.see([k, k.replace("P", "D")] if core(k).begins_with("P") and core(k) != "P0" and flags & 1 << int(k.right(1)) - 1 else [k, RISE] if k == "2BS" else [k])

func _end() -> void:
	skips.clear()
	nexts.clear()
	Net.send_event(["tale", {}])
