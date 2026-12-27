class_name Arena
extends Node2D
## Bản đồ từng tầng: dữ liệu ô, va chạm, tìm đường và phần nhìn.
## Tầng 0 là phòng nghỉ, 1..5 là tầng chiến đấu (xem design/0.5-tang-va-boss.md).
const W := 64
const H := 44
const T := 16
enum { FLOOR, WALL, CRATE, RED, BLUE, MACHINE, BOX, VOID, POLE, FIX, BARS }  # FIX: chỗ đặt cầu dao, hộp điện, bàn...
enum { SWITCH, POLE_AT, POWER, LEVER, CRAFT, UPGRADE, BENCH, BUTTON, SCREEN, PAD, STATION, CAGE, HOLD, VALVE }                 # loại đồ dùng trong `spots`
const PENS := [Color(1.08, 1.0, 0.88), Color(1.12, 1.0, 0.84), Color(0.88, 1.04, 1.06), Color.WHITE, Color(0.8, 0.88, 1.1), Color(0.95, 1.05, 0.92)]
const GEN_SIZE := Vector2(25, 14)
const GEN := Vector2(512, 356)   # chân máy phát điện giữa tầng 3

var floor_no := 3
var grid := PackedByteArray()
var solid := PackedByteArray()
var big := PackedByteArray()    # cho Boss: chỉ tường và container cản được
var deco := PackedByteArray()
var belt := PackedInt32Array()  # băng chuyền: -1 sang trái, 1 sang phải
var boxes: Array = []           # container: [ô x, ô y, màu]
var spots: Array = []           # đồ dùng được: [loại, vị trí]
var has_gen := false
var belt_dir := 1               # băng chuyền đang chạy xuôi hay ngược
var press := Vector2.ZERO       # tầng 2: máy dập lớn
var stamps: Array[Vector2] = [] # tầng 2: máy dập nhỏ trên băng chuyền
const BELT_ROWS := [11, 18, 25, 32]  # tầng 2: mép giữa của 4 băng chuyền
var bars: Array[Vector2] = []   # tầng 4: các ô bị cổng chắn
var dark := false
var notes: Array[Vector2] = []   # tầng 4: chỗ có thể có mảnh giấy ghi mã
var note_room: Array[int] = []
var vents: Array[Vector2] = []  # tầng 2: miệng ống của Kẻ Tha Đồ
var supply := Vector2.ZERO      # chỗ đồ tiếp tế
var lift := Rect2()             # thang máy đi tiếp
var entry := Rect2()            # thang máy vừa tới
var boss_at := Vector2.ZERO
var zone := Vector2.ZERO        # ô đánh dấu dưới cần cẩu
var gates: Array[Vector2] = []  # chỗ zombie chui lên
var starts: Array[Vector2] = []
var lamps: Array = []           # [vị trí, độ sáng, màu, cỡ]
var _nb: Array[PackedInt32Array] = []
var _nb_big: Array[PackedInt32Array] = []

func _init(no := 3) -> void:
	floor_no = no
	grid.resize(W * H)
	grid.fill(VOID)
	deco.resize(W * H)
	solid.resize(W * H)
	big.resize(W * H)
	belt.resize(W * H)
	[_rest, _depot, _line, _engine, _cellar, _yard][no].call()
	_finish()
	_nb = _links(solid)
	if zone != Vector2.ZERO:
		var no_go := big.duplicate()  # Boss tìm đường vòng qua cột điện và máy móc, nhưng vẫn lao qua được
		for c: Array in spots:
			no_go[cell(c[1])] = 1
		_nb_big = _links(no_go)

## Mọi ô trống kề nền thành tường, rồi rải vết bẩn và đánh dấu cửa zombie.
func _finish() -> void:
	for i in W * H:
		if grid[i] != VOID:
			continue
		for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var x := i % W + o.x
			var y := i / W + o.y
			if x >= 0 and x < W and y >= 0 and y < H and grid[y * W + x] != VOID and grid[y * W + x] != WALL:
				grid[i] = WALL
				break
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224 + floor_no
	for i in W * H:
		var g := grid[i]
		solid[i] = 1 if g != FLOOR else 0
		big[i] = 1 if g in [WALL, BOX, VOID, BARS] else 0
		var r := rng.randf()
		if deco[i] == 0:
			deco[i] = 1 if r < 0.05 else 2 if r < 0.07 else 5 if r < 0.12 and floor_no > 0 else 0

func _gate(list: Array) -> void:
	for g: Array in list:
		gates.append(Vector2(g[0], g[1]) * T + Vector2(T, T * 0.5 + 4))
		deco[g[1] * W + g[0]] = 3
		deco[g[1] * W + g[0] + 1] = 3

## Thang máy 4x3 ô. from: chỗ vừa tới; to: chỗ đi tiếp.
func _lifts(from: Vector2i, to: Vector2i) -> void:
	entry = Rect2(Vector2(from) * T, Vector2(4, 3) * T)
	lift = Rect2(Vector2(to) * T, Vector2(4, 3) * T)
	for s: Vector2 in [Vector2(20, 16), Vector2(44, 16), Vector2(20, 36), Vector2(44, 36)]:
		starts.append(entry.position + s)

func _spot(kind: int, x: int, y: int) -> void:
	grid[y * W + x] = POLE if kind == POLE_AT else FIX
	spots.append([kind, cell_pos(y * W + x)])

func _lamp(x: float, y: float, e := 0.5, c := Color("ffb56b"), size := 1.7) -> void:
	lamps.append([Vector2(x, y) * T, e, c, size])

func _put(list: Array) -> void:
	for p: Array in list:
		grid[p[1] * W + p[0]] = p[2]

func _belt(y: int, dir: int, x0: int, x1: int) -> void:
	for j in 2:
		for x in range(x0, x1):
			belt[(y + j) * W + x] = dir
			deco[(y + j) * W + x] = 9

func _links(solid: PackedByteArray) -> Array[PackedInt32Array]:
	var all: Array[PackedInt32Array] = []
	for i in W * H:
		var n := PackedInt32Array()
		if solid[i] == 0:
			for o: int in [1, -1, W, -W]:
				if solid[i + o] == 0:
					n.append(i + o)
			for o: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if solid[i + o.x + o.y * W] == 0 and solid[i + o.x] == 0 and solid[i + o.y * W] == 0:
					n.append(i + o.x + o.y * W)
		all.append(n)
	return all

func _rect(x: int, y: int, w: int, h: int, v: int) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			grid[j * W + i] = v

func _room(x: int, y: int, w: int, h: int, doors: Array) -> void:
	_rect(x, y, w, 1, WALL)
	_rect(x, y + h - 1, w, 1, WALL)
	_rect(x, y, 1, h, WALL)
	_rect(x + w - 1, y, 1, h, WALL)
	for d: Array in doors:
		_rect(d[0], d[1], d[2], d[3], FLOOR)

func _box(x: int, y: int, c: int) -> void:
	_rect(x, y, 4, 2, BOX)
	boxes.append([x, y, c])

# ---------- Từng tầng ----------
func _rest() -> void:
	_rect(20, 14, 24, 15, FLOOR)
	_lifts(Vector2i(21, 20), Vector2i(39, 20))
	_spot(CRAFT, 28, 15)
	_spot(UPGRADE, 35, 15)
	_put([[20, 14, CRATE], [21, 14, CRATE], [20, 15, BLUE], [43, 14, MACHINE], [42, 14, MACHINE], [20, 28, CRATE], [43, 28, RED], [42, 28, CRATE], [31, 28, BLUE], [32, 28, CRATE]])
	supply = Vector2(32, 23) * T
	_lamp(28.5, 16, 0.6)
	_lamp(35.5, 16, 0.6)
	_lamp(32, 25, 0.5)
	_lamp(41, 21.5, 0.5, Color("8dffcf"), 1.0)

func _depot() -> void:  # Kho hàng: các dãy container tạo thành lối hẹp
	_rect(3, 5, 58, 35, FLOOR)
	_lifts(Vector2i(4, 5), Vector2i(56, 36))
	for r in 6:
		var x := 4 if r % 2 else 9
		var n := 0
		while x + 4 <= 58:
			_box(x, 9 + r * 5, (r * 3 + n * 5 + n / 3) % 2)
			n += 1
			x += 4 if n % 3 else 8
	for p: Array in [[17, 12], [36, 17], [9, 22], [51, 27], [22, 32], [40, 38], [12, 38], [57, 8]]:
		_put([[p[0], p[1], CRATE], [p[0] + 1, p[1], [CRATE, RED, BLUE][(p[0] + p[1]) % 3]]])
	_spot(SWITCH, 33, 5)
	_spot(SWITCH, 59, 17)
	_spot(SWITCH, 4, 28)
	_gate([[3, 12], [44, 6], [59, 12], [24, 17], [40, 22], [3, 22], [59, 27], [28, 27], [44, 32], [3, 37], [30, 38], [18, 22]])
	supply = Vector2(32, 22.6) * T
	for l: Array in [[13, 7], [48, 7], [32, 17.5], [10, 22.5], [54, 22.5], [32, 32.5], [10, 37.5], [50, 37.5]]:
		_lamp(l[0], l[1], 0.42)
	_lamp(33.5, 6.5, 0.35, Color("ff8a5a"), 0.7)
	_lamp(59, 18, 0.35, Color("ff8a5a"), 0.7)
	_lamp(4.5, 29, 0.35, Color("ff8a5a"), 0.7)

func _line() -> void:  # Dây chuyền: băng chuyền đổi chiều xen kẽ
	_rect(3, 5, 58, 34, FLOOR)
	_lifts(Vector2i(4, 5), Vector2i(56, 35))
	for k in 4:
		_belt(10 + k * 7, 1 if k % 2 == 0 else -1, 5, 59)
	for r in 3:
		for k in 6:
			var x := 7 + k * 9 + (r % 2) * 4
			for i in 4 if (k + r) % 3 else 2:
				if x + i < 59:
					grid[(14 + r * 7) * W + x + i] = MACHINE
			if (k + r) % 3 == 1:
				grid[(15 + r * 7) * W + x + 1] = CRATE
	for b: Array in [[22, 6, 0], [40, 6, 1], [12, 35, 1], [34, 35, 0]]:
		_box(b[0], b[1], b[2])
	_put([[17, 7, RED], [30, 7, CRATE], [31, 7, CRATE], [50, 7, BLUE], [51, 7, CRATE], [24, 36, CRATE], [25, 36, RED], [45, 36, CRATE], [46, 36, CRATE], [8, 37, BLUE]])
	_gate([[34, 5], [58, 6], [3, 13], [59, 20], [3, 20], [3, 27], [59, 28], [4, 36], [28, 37], [50, 37]])
	_spot(BENCH, 12, 8)
	_spot(BUTTON, 27, 16)
	_spot(BUTTON, 37, 19)
	press = Vector2(32.5, 18) * T
	for c: Array in [[20, 11], [44, 11], [15, 25], [49, 25], [32, 32]]:
		stamps.append(Vector2(c[0], c[1]) * T)
	_spot(CAGE, 52, 20)
	_spot(HOLD, 46, 20)
	_spot(HOLD, 58, 20)
	for v: Array in [[8, 9], [55, 9], [31, 13], [8, 23], [56, 24], [27, 30], [16, 38], [54, 33]]:
		vents.append(Vector2(v[0] + 0.5, v[1] + 0.5) * T)
	supply = Vector2(32, 24.6) * T
	for l: Array in [[12, 8], [32, 8.5], [52, 8.5], [12, 22], [32, 22], [52, 22], [12, 36], [32, 34], [52, 34]]:
		_lamp(l[0], l[1], 0.42, Color("ffd08a"))

func _engine() -> void:  # Phòng máy: 4 phòng góc, máy phát điện ở giữa
	_rect(2, 2, 60, 40, FLOOR)
	has_gen = true
	_lifts(Vector2i(30, 38), Vector2i(30, 38))
	_room(7, 6, 15, 10, [[13, 15, 3, 1], [21, 9, 1, 3], [7, 10, 1, 2]])
	_room(42, 6, 15, 10, [[48, 15, 3, 1], [42, 9, 1, 3], [56, 10, 1, 2]])
	_room(7, 28, 15, 10, [[13, 28, 3, 1], [21, 32, 1, 3], [12, 37, 3, 1]])
	_room(42, 28, 15, 10, [[48, 28, 4, 1], [42, 32, 1, 3], [49, 37, 3, 1], [56, 33, 1, 3]])
	for b: Array in [[27, 8, 0], [33, 11, 1], [25, 32, 1], [36, 33, 0], [24, 20, 1], [36, 23, 0], [4, 21, 0], [56, 21, 1]]:
		_box(b[0], b[1], b[2])
	_put([[10, 8, MACHINE], [11, 8, MACHINE], [16, 8, MACHINE], [17, 8, MACHINE], [10, 12, CRATE], [18, 13, CRATE],
			[45, 8, CRATE], [46, 8, CRATE], [45, 9, CRATE], [52, 8, CRATE], [53, 8, CRATE], [53, 12, BLUE], [46, 13, BLUE],
			[10, 31, MACHINE], [10, 34, MACHINE], [17, 31, MACHINE], [17, 34, RED], [18, 35, RED],
			[45, 31, CRATE], [52, 31, CRATE], [52, 34, BLUE], [46, 35, CRATE],
			[30, 5, RED], [35, 5, CRATE], [24, 12, CRATE], [39, 14, RED], [40, 14, RED], [24, 26, BLUE], [38, 30, CRATE],
			[15, 20, CRATE], [16, 20, CRATE], [15, 24, RED], [48, 19, CRATE],
			[47, 24, CRATE], [48, 24, BLUE], [30, 17, CRATE], [33, 27, CRATE], [4, 12, BLUE], [59, 31, RED], [4, 33, CRATE], [59, 14, CRATE]])
	_gate([[3, 3], [31, 2], [59, 3], [2, 18], [60, 18], [2, 27], [60, 27], [3, 40], [22, 40], [59, 40]])
	for x in range(28, 36):
		deco[19 * W + x] = 4
		deco[25 * W + x] = 4
	for v: Array in [[23, 17], [41, 17], [23, 28], [40, 28]]:
		_spot(VALVE, v[0], v[1])
	supply = Vector2(512, 398)
	for l: Array in [[14, 11], [49, 11], [14, 33], [49, 33]]:
		_lamp(l[0], l[1])
	_lamp(32, 22, 0.22)

func _cellar() -> void:  # Tầng hầm: phòng nhỏ, hành lang, tối
	dark = true
	for ry in 3:
		for rx in 3:
			_rect(4 + rx * 20, 4 + ry * 13, 15, 9, FLOOR)
	for c: Array in [[19, 7, 5, 3], [39, 6, 5, 3], [19, 21, 5, 3], [39, 20, 5, 3], [19, 33, 5, 3], [39, 34, 5, 3],
			[9, 13, 3, 4], [30, 13, 3, 4], [50, 13, 3, 4], [11, 26, 3, 4], [29, 26, 3, 4], [51, 26, 3, 4]]:
		_rect(c[0], c[1], c[2], c[3], FLOOR)
	_lifts(Vector2i(5, 5), Vector2i(53, 34))
	for p: Array in [[13, 9], [27, 7], [35, 9], [47, 9], [55, 6], [8, 22], [14, 19], [28, 19], [35, 23], [48, 22], [55, 19], [7, 33], [14, 36], [27, 35], [35, 32], [48, 32]]:
		var k: int = [MACHINE, CRATE, RED, BLUE][(p[0] * 3 + p[1]) % 4]
		_put([[p[0], p[1], k], [p[0] + 1, p[1], k]])
	_gate([[30, 4], [56, 10], [4, 19], [24, 24], [57, 24], [4, 37], [36, 37], [36, 17], [45, 4], [24, 31]])
	# chỗ có thể có mảnh giấy ghi mã, mỗi phòng hai chỗ; phòng số 0 là phòng xuất phát nên không có
	for n: Array in [[26, 10, 1], [37, 5, 1], [6, 24, 2], [16, 24, 2], [26, 23, 3], [36, 19, 3], [5, 31, 4], [17, 37, 4], [26, 31, 5], [33, 37, 5]]:
		notes.append(Vector2(n[0] + 0.5, n[1] + 0.5) * T)
		note_room.append(n[2])
	_spot(PAD, 38, 18)
	_spot(STATION, 56, 4)
	_spot(STATION, 56, 17)
	for y: int in [6, 7, 8, 20, 21, 22, 34, 35, 36]:
		grid[y * W + 41] = BARS
		bars.append(cell_pos(y * W + 41))
	supply = Vector2(31.5, 21.5) * T
	_lamp(55, 35.5, 0.7, Color("8dffcf"), 0.9)
	_lamp(31.5, 21.5, 0.3, Color("ff9a5a"), 0.8)

func _yard() -> void:  # Trạm biến áp: sân Boss
	_rect(7, 5, 50, 34, FLOOR)
	_lifts(Vector2i(30, 35), Vector2i(30, 35))
	starts.clear()  # cả đội đã bước ra ngoài khi cửa thang máy đóng lại
	for x: float in [492, 511, 530, 549]:
		starts.append(Vector2(x, 548 if starts.size() % 2 else 541))
	for b: Array in [[24, 6, 0], [36, 6, 1], [8, 20, 1], [52, 20, 0], [18, 36, 0], [42, 36, 1]]:
		_box(b[0], b[1], b[2])
	_spot(POLE_AT, 18, 13)
	_spot(POLE_AT, 45, 30)
	_spot(POWER, 46, 12)
	_spot(LEVER, 23, 22)
	_spot(LEVER, 41, 22)
	_put([[8, 6, MACHINE], [9, 6, MACHINE], [10, 6, MACHINE], [8, 8, MACHINE], [9, 8, MACHINE], [54, 6, MACHINE], [55, 6, MACHINE], [55, 8, MACHINE], [54, 8, MACHINE],
			[8, 36, MACHINE], [9, 36, MACHINE], [8, 34, MACHINE], [54, 36, MACHINE], [55, 36, MACHINE], [55, 34, MACHINE],
			[17, 29, CRATE], [18, 29, CRATE], [32, 12, RED], [33, 12, CRATE], [28, 30, CRATE], [36, 31, RED]])
	zone = Vector2(32.5, 22.5) * T
	boss_at = Vector2(32.5, 8.5) * T
	_gate([[13, 5], [49, 5], [7, 14], [55, 14], [7, 28], [55, 28], [13, 37], [49, 37]])
	supply = Vector2(32.5, 33) * T
	for l: Array in [[18.5, 13], [45.5, 30]]:
		_lamp(l[0], l[1], 0.5, Color("9fdcff"), 1.4)
	for l: Array in [[46.5, 12], [18, 30], [32.5, 22.5]]:
		_lamp(l[0], l[1], 0.4)

func spots_of(kind: int) -> Array[Vector2]:
	var o: Array[Vector2] = []
	for s: Array in spots:
		if s[0] == kind:
			o.append(s[1])
	return o

# ---------- Truy vấn ----------
func cell(p: Vector2) -> int:
	return clampi(int(p.y / T), 0, H - 1) * W + clampi(int(p.x / T), 0, W - 1)

## Chỗ đủ rộng cho Boss đứng, gần `p` nhất.
func roomy(p: Vector2) -> Vector2:
	var best := boss_at
	for c in W * H:
		var q := cell_pos(c)
		if not _big_hit(q) and spots.all(func(x: Array) -> bool: return q.distance_to(x[1]) > 15.0):
			if q.distance_squared_to(p) < best.distance_squared_to(p):
				best = q
	return best

## n chỗ kín đáo để đặt thùng đồ: tới được, sát tường, xa thang máy và xa nhau.
func nooks(n: int) -> Array[Vector2]:
	var dist := flow([starts[0]])
	var ok := PackedInt32Array()
	for c in W * H:
		if solid[c] or dist[c] < 14 or dist[c] >= 99999 or belt[c] != 0 or deco[c] == 3 or not grid[c - W] != FLOOR:
			continue
		var p := cell_pos(c)
		if lift.grow(24).has_point(p) or p.distance_to(supply) < 40.0 or gen_dist(p) < 3.5 or press.distance_to(p) < 90.0:
			continue
		if spots.any(func(s: Array) -> bool: return p.distance_to(s[1]) < 44.0) or notes.any(func(v: Vector2) -> bool: return p.distance_to(v) < 30.0):
			continue
		ok.append(c)
	var o: Array[Vector2] = []
	for i in 200:
		if o.size() >= n or ok.is_empty():
			break
		var p := cell_pos(ok[randi() % ok.size()])
		if o.all(func(q: Vector2) -> bool: return p.distance_to(q) > 210.0 - i):
			o.append(p)
	return o

func cell_pos(c: int) -> Vector2:
	return Vector2((c % W) * T + 8, (c / W) * T + 10)

func is_solid(x: float, y: float) -> bool:
	var i := int(y / T) * W + int(x / T)
	return i < 0 or i >= W * H or solid[i] == 1

func blocked(x: float, y: float, r: float) -> bool:
	return is_solid(x - r, y - r * 0.6) or is_solid(x + r, y - r * 0.6) or is_solid(x - r, y + 1.0) or is_solid(x + r, y + 1.0)

func slide(p: Vector2, d: Vector2, r: float) -> Vector2:
	if not blocked(p.x + d.x, p.y, r):
		p.x += d.x
	if not blocked(p.x, p.y + d.y, r):
		p.y += d.y
	return _around_gen(p, d)

## Khoảng cách tới máy phát điện, tính theo hình bầu dục: dưới 1 là ở trong máy.
func gen_dist(p: Vector2) -> float:
	if not has_gen:
		return 99.0
	return ((p - GEN) / GEN_SIZE).length()

func _around_gen(p: Vector2, d: Vector2) -> Vector2:
	var k := gen_dist(p)
	if k >= 1.0:
		return p
	var out := (p - GEN) / GEN_SIZE
	out = out.normalized() if k > 0.01 else Vector2.DOWN
	var side := out.orthogonal()  # đi thẳng vào máy thì trượt vòng qua
	out = (out + side * signf(side.dot(d) + 0.001) * d.length() * 0.05).normalized()
	return GEN + out * GEN_SIZE * 1.001

## Băng chuyền đẩy gì đang đứng trên nó.
func push(p: Vector2) -> Vector2:
	return Vector2(belt[cell(p)] * belt_dir * Tuning.BELT_SPEED, 0.0)

## Mở cổng tầng hầm.
func open_bars() -> void:
	for b in bars:
		grid[cell(b)] = FLOOR
		solid[cell(b)] = 0
		big[cell(b)] = 0
	bars.clear()
	_nb = _links(solid)

## Boss di chuyển: giẫm qua thùng nhỏ, chỉ tường và container cản được; đi vòng qua cột điện.
func slide_big(p: Vector2, d: Vector2) -> Vector2:
	var q := Vector2(p.x + d.x, p.y)
	if not _big_hit(q):
		p = q
	q = Vector2(p.x, p.y + d.y)
	if not _big_hit(q):
		p = q
	for c: Array in spots:
		var out: Vector2 = p - c[1]
		if out.length() < 15.0 and out.length() > 0.01:
			out = out.normalized()
			var side := out.orthogonal()
			q = c[1] + (out + side * signf(side.dot(d) + 0.001) * d.length() * 0.05).normalized() * 15.01
			if not _big_hit(q):
				p = q
	return p

func _big_at(x: float, y: float) -> bool:
	var i := int(y / T) * W + int(x / T)
	return i < 0 or i >= W * H or big[i] == 1

func _big_hit(p: Vector2) -> bool:
	return _big_at(p.x - 7, p.y - 5) or _big_at(p.x + 7, p.y - 5) or _big_at(p.x - 7, p.y + 1) or _big_at(p.x + 7, p.y + 1)

func sees_big(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 7.0) + 1
	for i in n:
		if _big_hit(a.lerp(b, float(i) / n)):
			return false
	return true

func sees(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 6.0) + 1
	var s := (b - a) / n
	for i in n:
		a += s
		if is_solid(a.x, a.y):
			return false
	return true

## Khoảng cách (số bước) từ mọi ô tới đích gần nhất.
func flow(targets: Array[Vector2], for_big := false) -> PackedInt32Array:
	var links := _nb_big if for_big else _nb
	var dist := PackedInt32Array()
	dist.resize(W * H)
	dist.fill(99999)
	var q := PackedInt32Array()
	q.resize(W * H)
	var tail := 0
	for t in targets:
		var c := cell(t)
		if dist[c] != 0:
			dist[c] = 0
			q[tail] = c
			tail += 1
	var head := 0
	while head < tail:
		var c := q[head]
		head += 1
		var d := dist[c] + 1
		for n in links[c]:
			if dist[n] > d:
				dist[n] = d
				q[tail] = n
				tail += 1
	return dist

func next_step(f: PackedInt32Array, p: Vector2, for_big := false) -> Vector2:
	var c := cell(p)
	var best := f[c]
	var to := c
	for n in (_nb_big if for_big else _nb)[c]:
		if f[n] < best:
			best = f[n]
			to = n
	return cell_pos(to)

# ---------- Phần nhìn ----------
func draw_into(world: Node2D) -> void:
	z_index = -10
	for cy in 4:
		for cx in 4:
			var ch := FloorChunk.new()
			ch.arena = self
			ch.at = Vector2i(cx * 16, cy * 11)
			add_child(ch)
	if floor_no == 2:
		var bl := Belts.new()
		bl.arena = self
		add_child(bl)
	var props: Texture2D = load("res://assets/img/props.png")
	for i in W * H:
		var g := grid[i]
		if not g in [WALL, CRATE, RED, BLUE, MACHINE]:
			continue
		var x := i % W
		var y := i / W
		var k := 0
		if g == WALL:
			k = 1 if y < H - 1 and grid[i + W] != WALL else 0
		else:
			k = g
		var s := Sprite2D.new()
		s.texture = props
		s.region_enabled = true
		s.region_rect = Rect2(k * 16, 0, 16, 28)
		s.centered = false
		s.offset = Vector2(0, -28)
		s.position = Vector2(x * T, (y + 1) * T)
		world.add_child(s)
	var ct: Texture2D = load("res://assets/img/containers.png")
	for b: Array in boxes:
		var s := Sprite2D.new()
		s.texture = ct
		s.region_enabled = true
		s.region_rect = Rect2(b[2] * 64, 0, 64, 44)
		s.centered = false
		s.offset = Vector2(0, -44)
		s.position = Vector2(b[0] * T, (b[1] + 2) * T)
		world.add_child(s)

class FloorChunk extends Node2D:
	var arena: Arena
	var at: Vector2i
	var tex: Texture2D = load("res://assets/img/floor.png")
	func _draw() -> void:
		for y in range(at.y, at.y + 11):
			for x in range(at.x, at.x + 16):
				var i := y * W + x
				if arena.grid[i] != VOID and arena.belt[i] == 0:
					draw_texture_rect_region(tex, Rect2(x * T, y * T, T, T), Rect2(arena.deco[i] * T, 0, T, T), PENS[arena.floor_no])

## Mặt băng chuyền, vẽ lại mỗi khung hình vì nó chạy.
class Belts extends Node2D:
	var arena: Arena
	var tex: Texture2D = load("res://assets/img/belt.png")
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt * Tuning.BELT_SPEED
		queue_redraw()
	func _draw() -> void:
		var o := int(_t) % 16
		for y in H:
			var x := 0
			while x < W:
				var d := arena.belt[y * W + x]
				var go := d * arena.belt_dir
				if d == 0:
					x += 1
					continue
				var n := x
				while n < W and arena.belt[y * W + n] == d:
					n += 1
				var row := 0 if arena.belt[(y - 1) * W + x] == 0 else 16
				for k in range(x, n):
					var at := Rect2(k * T, y * T, T, T) if go > 0 else Rect2(k * T, y * T, -T, T)  # rộng âm: lật ngang
					draw_texture_rect_region(tex, at, Rect2(16 - o, row, T, T))
				x = n
