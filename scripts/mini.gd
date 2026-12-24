class_name Mini
extends RefCounted
## Hai mini game, chạy trên máy người chơi rồi báo kết quả cho host. Trận đấu không dừng lại.
## Canh kim: bấm phím dùng khi kim ở vạch xanh. Giữ áp suất: giữ và nhả phím để kim nằm trong vùng xanh.
enum { NEEDLE, PRESS }
var kind := NEEDLE
var target := ""       # việc đang làm, rời khỏi chỗ đó thì mini game tắt
var x := 0.0           # vị trí kim 0..1
var mid := 0.5         # giữa vùng xanh
var width := 0.2
var good := 0.0        # giữ áp suất: đã ở vùng xanh bao lâu
var wait := 0.0
var flash := 0.0       # dương: vừa trúng, âm: vừa trượt
var _t := 0.0
var _v := 0.0
var _g: Game

func _init(g: Game, k: int) -> void:
	_g = g
	kind = k
	target = "power" if k == NEEDLE else "fix"
	width = Tuning.PRESS_WIDTH
	wait = 0.25  # cú bấm mở mini game không tính là một lần canh
	if k == NEEDLE:
		_aim()

func hits() -> int:
	return _g.aux[1] & 15

func need() -> int:
	return _g.aux[1] >> 4

func inside() -> bool:
	return absf(x - mid) < width * 0.5

func _aim() -> void:
	mid = randf_range(0.25, 0.85)
	width = Tuning.NEEDLE_WIDTH[mini(hits(), 2)]

## Trả về: có đang sửa máy hay không.
func step(i: Dictionary, dt: float) -> bool:
	wait -= dt
	flash = move_toward(flash, 0.0, dt * 2.2)
	if kind == NEEDLE:
		if wait <= 0.0 or flash >= 0.0:
			_t += dt * Tuning.NEEDLE_SPEED[mini(hits(), 2)]
		x = pingpong(_t, 1.0)
		if i.tap and wait <= 0.0:
			wait = Tuning.NEEDLE_WAIT
			Net.act(["needle", inside()])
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

func result(ok: bool) -> void:
	flash = 1.0 if ok else -1.0
	if ok:
		_aim()
