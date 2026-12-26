class_name Mini
extends RefCounted
## Các mini game, chạy trên máy người chơi rồi báo kết quả cho host. Trận đấu không dừng lại.
## NEEDLE canh kim, PRESS giữ áp suất, FIT xoay linh kiện cho khớp, CODE nhập mã, WIRES nối dây bằng phím số.
enum { NEEDLE, PRESS, FIT, CODE, WIRES }
const TARGETS := ["power", "fix", "fit", "pad", "wires"]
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
var _t := 0.0
var _v := 0.0
var _g: Game

func _init(g: Game, k: int) -> void:
	_g = g
	kind = k
	target = TARGETS[k]
	width = Tuning.PRESS_WIDTH
	wait = 0.25  # cú bấm mở mini game không tính là một lần canh
	if k == NEEDLE or k == FIT:
		_aim()
	elif k == WIRES:
		_shuffle()

func hits() -> int:
	return (_g.aux[2] if kind == FIT else _g.aux[1]) & 15

func need() -> int:
	return (_g.aux[2] if kind == FIT else _g.aux[1]) >> 4

func off() -> float:  # lệch bao nhiêu vòng so với khuôn
	return absf(fposmod(x - mid + 0.5, 1.0) - 0.5)

func inside() -> bool:
	return off() < Tuning.FIT_WIDTH if kind == FIT else absf(x - mid) < width * 0.5

func _aim() -> void:
	mid = randf_range(0.25, 0.85)
	width = Tuning.NEEDLE_WIDTH[mini(hits(), 2)]

func wires() -> int:
	return Tuning.WIRES[clampi(_g.online() - 1, 0, 3)]

func _shuffle() -> void:
	order = range(wires())
	order.shuffle()
	linked = 0
	picks.clear()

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
				Net.act(["needle" if kind == NEEDLE else "fit", inside()])
			return false
		CODE, WIRES:
			return false
	_t += dt
	mid = 0.5 + 0.26 * sin(_t * 0.8) + 0.06 * sin(_t * 2.1)
	_v = clampf(_v + (Tuning.PRESS_UP if i.use else -Tuning.PRESS_DOWN) * dt, -0.9, 0.9)
	x += _v * dt
	if x <= 0.0 or x >= 1.0:
		x = clampf(x, 0.0, 1.0)
		_v = 0.0
	if not inside():
		return false
	good += dt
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

func erase() -> void:
	if kind == CODE and wait <= 0.0:
		digits = digits.left(-1)

func result(ok: bool) -> void:
	flash = 1.0 if ok else -1.0
	digits = "" if not ok else digits
	if kind == WIRES and not ok:
		_shuffle()
	elif ok and (kind == NEEDLE or kind == FIT):
		_aim()
