class_name Mini
extends RefCounted
## Các mini game, chạy trên máy người chơi rồi báo kết quả cho host. Trận đấu không dừng lại.
## NEEDLE canh kim, PRESS giữ áp suất, FIT xoay linh kiện cho khớp, CODE nhập mã, WIRES nối dây bằng phím số.
## Khu vực 2: PIPES xoay ống cho thông dòng, SEQ nhớ thứ tự đèn, CRANK quay tay theo nhịp.
enum { NEEDLE, PRESS, FIT, CODE, WIRES, PIPES, SEQ, CRANK }
const TARGETS := ["power", "fix", "fit", "pad", "wires", "unclog", "wheel", "crank"]
const ROUTES := [[[0, 1, 2, 5, 4, 3], 2], [[0, 3, 4, 1, 2, 5], 0], [[0, 1, 4, 5], 0], [[0, 3, 4, 5], 0]]   # đường nước qua lưới 3x2, và hướng ra: 0 phải, 1 xuống, 2 trái, 3 lên
const SIDE := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const WIRE_COLORS := [Color("ff5a5a"), Color("5ab4ff"), Color("ffd84a"), Color("7bd88f"), Color("d68bff"), Color("ff9f45")]
var kind := NEEDLE
var target := ""       # việc đang làm, rời khỏi chỗ đó thì mini game tắt
var x := 0.0           # vị trí kim, hoặc góc xoay, 0..1
var mid := 0.5         # giữa vùng xanh
var width := 0.2
var good := 0.0        # giữ áp suất: đã ở vùng xanh bao lâu
var wait := 0.0
var flash := 0.0       # dương: vừa đúng, âm: vừa sai
var digits := ""       # mã đang nhập
var order: Array = []  # nối dây: dây ở cột phải, từ trên xuống
var linked := 0        # đã nối bao nhiêu dây
var picks: Array = []  # dây thứ i nối vào chỗ nào
var got := 0           # canh kim ở phòng 1: đã trúng mấy lần
var tiles: Array = []  # ống: [loại 0 thẳng 1 góc, đang xoay, cần xoay hoặc -1 là ống thừa]
var route := 0
var left := 0.0        # ống: còn bao nhiêu giây
var lamps: Array = []  # thứ tự đèn phải nhớ
var typed := 0         # đã bấm đúng mấy đèn
var show := 0.0        # đang chiếu mẫu tới đâu
var lit := -1          # đèn đang sáng
var _lap := -1
var level := -1        # trận The Mireborn: bước thứ mấy, càng về sau càng dài
var _t := 0.0
var _v := 0.0
var _g: Game

func _init(g: Game, k: int, what := "", lv := -1) -> void:
	_g = g
	level = lv
	kind = k
	target = what if what != "" else TARGETS[k]
	width = Tuning.PRESS_WIDTH
	wait = 0.25  # cú bấm mở mini game không tính là một lần canh
	if k == NEEDLE or k == FIT:
		_aim()
	elif k == WIRES:
		_shuffle()
	elif k == PIPES:
		_lay()
	elif k == SEQ:
		_flash()
	elif k == CRANK:
		mid = 0.0
		width = Tuning.CRANK_WIDTH

func hits() -> int:
	if target == "unclog":
		return got
	return (_g.aux[2] if kind == FIT else _g.aux[1]) & 15

func need() -> int:
	if target == "unclog":
		return 2 if _g.online() == 1 else 3
	return (_g.aux[2] if kind == FIT else _g.aux[1]) >> 4

func off() -> float:  # lệch bao nhiêu vòng so với khuôn
	return absf(fposmod(x - mid + 0.5, 1.0) - 0.5)

func inside() -> bool:
	return off() < Tuning.FIT_WIDTH if kind == FIT else off() < width * 0.5 if kind == CRANK else absf(x - mid) < width * 0.5

func _aim() -> void:
	mid = randf_range(0.25, 0.85)
	width = Tuning.NEEDLE_WIDTH[mini(hits(), 2)]

func wires() -> int:
	return 3 + level if level >= 0 else Tuning.WIRES[clampi(_g.online() - 1, 0, 3)]

func _shuffle() -> void:
	order = range(wires())
	order.shuffle()
	linked = 0
	picks.clear()

# ---------- Ống ----------
## Ống loại k xoay r lần thì hở về những hướng nào.
static func open(k: int, r: int) -> Array:
	return [r % 2, r % 2 + 2] if k == 0 else [r % 4, (r + 1) % 4]

func _lay() -> void:
	route = randi() % ROUTES.size()
	var way: Array = ROUTES[route][0]
	tiles = []
	for i in 6:
		tiles.append([randi() % 2, randi() % 4, -1])
	var from := 2
	for i in way.size():
		var c: int = way[i]
		var to: int = ROUTES[route][1]
		if i < way.size() - 1:
			to = SIDE.find(Vector2i(way[i + 1] % 3 - c % 3, way[i + 1] / 3 - c / 3))
		var k := 0 if (from + 2) % 4 == to else 1
		var r := 0
		while not (from in open(k, r) and to in open(k, r)):
			r += 1
		tiles[c] = [k, r, r]
		from = (to + 2) % 4
	var wrong := way.duplicate()
	wrong.shuffle()
	for c: int in wrong.slice(0, 3 if _g.online() == 1 else 5):
		tiles[c][1] += 1 + (0 if tiles[c][0] == 0 else randi() % 3)
	left = Tuning.PIPE_TIME * (1.4 if _g.online() == 1 else 1.0)

func right(c: int) -> bool:
	return tiles[c][2] < 0 or open(tiles[c][0], tiles[c][1]) == open(tiles[c][0], tiles[c][2])

## Nước chảy thông được mấy đoạn tính từ đầu.
func flowing() -> int:
	var n := 0
	for c: int in ROUTES[route][0]:
		if not right(c):
			break
		n += 1
	return n

# ---------- Đèn ----------
func _flash() -> void:
	lamps = []
	for i in 3 + level if level >= 0 else 4 if _g.online() == 1 else 5:
		lamps.append((lamps[-1] + randi_range(1, 3)) % 4 if i > 0 else randi() % 4)
	typed = 0
	show = -0.5
	lit = -1

func _say(ok: bool) -> void:
	wait = 0.7
	Net.act(["puzzle", ok])

## Trả về: có đang sửa máy hay không.
func step(i: Dictionary, dt: float) -> bool:
	wait -= dt
	flash = move_toward(flash, 0.0, dt * 2.2)
	match kind:
		NEEDLE, FIT:
			if wait <= 0.0 or flash >= 0.0:
				_t += dt * (Tuning.NEEDLE_SPEED if kind == NEEDLE else Tuning.FIT_SPEED)[mini(hits(), 2)]
			x = pingpong(_t, 1.0) if kind == NEEDLE else fposmod(_t, 1.0)
			if i.tap and wait <= 0.0:
				wait = Tuning.NEEDLE_WAIT
				if target == "unclog":   # phòng 1: tự đếm, đủ rồi mới báo
					if not inside():
						got = 0
						_say(false)
						return false
					got += 1
					flash = 1.0
					Sfx.play("ready")
					if got >= need():
						_say(true)
					else:
						_aim()
					return false
				Net.act(["needle" if kind == NEEDLE else "fit", inside()])
			return false
		CODE, WIRES:
			return false
		PIPES:
			if wait <= 0.0:
				left -= dt
				if left <= 0.0:
					_say(false)
			return false
		SEQ:
			if wait > 0.0 or show >= lamps.size():
				lit = -1 if wait > 0.0 or flash == 0.0 else lit
				return false
			var was := int(show)
			show += dt / Tuning.SEQ_BEAT
			lit = lamps[int(show)] if show >= 0.0 and show < lamps.size() and fmod(show, 1.0) < 0.7 else -1
			if show >= 0.0 and show < lamps.size() and (int(show) != was or show - dt / Tuning.SEQ_BEAT < 0.0):
				Sfx.play("beep", Vector2.INF, -6.0)
			return false
		CRANK:
			_t += dt * Tuning.CRANK_SPEED
			x = fposmod(_t + 0.5, 1.0)
			if i.tap and wait <= 0.0:
				var ok := inside() and int(_t + 0.75) != _lap
				_lap = int(_t + 0.75)
				wait = 0.2
				flash = 1.0 if ok else -1.0
				Net.act(["crank", ok])
			return false
	_t += dt
	mid = 0.5 + 0.26 * sin(_t * 0.8) + 0.06 * sin(_t * 2.1)
	_v = clampf(_v + (Tuning.PRESS_UP if i.use else -Tuning.PRESS_DOWN) * dt, -0.9, 0.9)
	x += _v * dt
	if x <= 0.0 or x >= 1.0:
		x = clampf(x, 0.0, 1.0)
		_v = 0.0
		if target == "unclog" and wait <= 0.0 and _t > 1.0:   # chạm đáy là sai
			good = 0.0
			x = mid
			_say(false)
			return false
	if not inside():
		return false
	good += dt
	if target == "unclog":
		if good >= Tuning.CLOG_PRESS and wait <= 0.0:
			_say(true)
		return true
	if target in ["wheel", "gauge"]:
		return true
	if good >= Tuning.PRESS_GOAL:
		good = 0.0
		flash = 1.0
		Net.act(["press"])
	return true

## Phím số 1..9.
func key(n: int) -> void:
	if wait > 0.0:
		return
	if kind == CODE and digits.length() < 4:
		digits += str(n)
		Sfx.play("beep", Vector2.INF, -6.0)
		if digits.length() == 4:
			wait = 0.6
			Net.act(["code", int(digits)])
	elif kind == WIRES and n <= order.size() and linked < order.size():
		if order[n - 1] == linked:
			picks.append(n - 1)
			linked += 1
			Sfx.play("beep", Vector2.INF, -6.0)
			if linked == order.size():
				wait = 0.6
				Net.act(["wire", true])
		else:
			wait = 0.7
			Net.act(["wire", false])

	elif kind == PIPES and n <= 6:
		tiles[n - 1][1] += 1
		Sfx.play("repair", Vector2.INF, -4.0)
		if flowing() == ROUTES[route][0].size():
			_say(true)
	elif kind == SEQ and n <= 4 and show >= lamps.size():
		lit = n - 1
		flash = 0.3
		if lamps[typed] == n - 1:
			typed += 1
			Sfx.play("beep", Vector2.INF, -6.0)
			if typed == lamps.size():
				_say(true)
		else:
			_say(false)

func erase() -> void:
	if kind == CODE and wait <= 0.0:
		digits = digits.left(-1)

func result(ok: bool) -> void:
	flash = 1.0 if ok else -1.0
	digits = "" if not ok else digits
	if kind == WIRES and not ok:
		_shuffle()
	elif kind == PIPES and not ok:
		_lay()
	elif kind == SEQ and not ok:
		_flash()
	elif target == "unclog" and not ok:
		good = 0.0
		got = 0
		if kind == NEEDLE:
			_aim()
	elif ok and (kind == NEEDLE or kind == FIT):
		_aim()
