class_name Arena
extends Node2D
## Bản đồ từng tầng: dữ liệu ô, va chạm, tìm đường và phần nhìn.
## Tầng 0 là phòng nghỉ, 1..5 là tầng chiến đấu của khu vực 1 (xem design/0.5-tang-va-boss.md).
## 6..10 là năm phòng của khu vực 2, 11 là phòng nghỉ ở đó (xem design/1.2-dam-lay-doc.md).
const W := 112                   # hàng ô trong mảng; sân thường chỉ dùng `span` cột đầu, chỉ sân The Mireborn rộng hết
const H := 44
const T := 16
enum { FLOOR, WALL, CRATE, RED, BLUE, MACHINE, BOX, VOID, POLE, FIX, BARS }  # FIX: chỗ đặt cầu dao, hộp điện, bàn...
enum { SWITCH, POLE_AT, POWER, LEVER, CRAFT, UPGRADE, BENCH, BUTTON, SCREEN, PAD, STATION, CAGE, HOLD, VALVE, LOCKER, CRANK, PURIFIER, WHEEL, PYLON, RELIC, MOUNT, CANNON, DRAIN, COIL }  # loại đồ dùng trong `spots`
const PENS := [Color(1.08, 1.0, 0.88), Color(1.12, 1.0, 0.84), Color(0.88, 1.04, 1.06), Color.WHITE, Color(0.8, 0.88, 1.1), Color(0.95, 1.05, 0.92),
	Color(0.86, 1.0, 0.86), Color(0.8, 0.98, 0.92), Color(0.86, 0.96, 0.78), Color(0.84, 1.0, 0.96), Color(0.7, 0.9, 0.86), Color(0.9, 1.02, 0.9)]
const REST2 := 11
enum { DRY, MUD, WATER }         # mặt đất ở khu vực 2: mỗi ô khô, bùn, hay lòng hồ
const GEN_SIZE := Vector2(25, 14)
const GEN := Vector2(512, 356)   # chân máy phát điện giữa tầng 3
const BOAT_SIZE := Vector2(56, 27)
const LANE := 22                 # phòng 2: hàng ô thuyền đi

var floor_no := 3
var span := 64                  # sân này rộng bao nhiêu ô
var grid := PackedByteArray()
var solid := PackedByteArray()
var big := PackedByteArray()    # cho Boss: chỉ tường và container cản được
var deco := PackedByteArray()
var belt := PackedInt32Array()  # băng chuyền: -1 sang trái, 1 sang phải
var boxes: Array = []           # container: [ô x, ô y, màu]
var spots: Array = []           # đồ dùng được: [loại, vị trí]
var has_gen := false
var gen_at := GEN                # ở phòng 2 là con thuyền, và nó di chuyển
var mire := PackedByteArray()
var flood := false               # phòng 2: nước đang lên
var hatches: Array = []          # cửa sập, cổng cống: [các ô, đang đóng]
var docks: Array[float] = []     # phòng 2: thuyền dừng ở những chỗ nào
var nests: Array[Vector2] = []   # phòng 3
var barrels: Array[Vector2] = [] # thùng dầu bắn nổ được
var kegs: Array[Vector2] = []    # phòng 3: chỗ lấy thùng dầu để vác
var rooms: Array[Rect2i] = []
var murk := false                # phòng 4: khói dày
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
# Trận The Mireborn
const ISLE := Vector2(1368, 360)  # giữa đảo, cũng là bệ súng pháo
const RUBBLE := Vector2(1024, 208) # chân mảng tường đè lên trụ xoay
const SEAL := 60 * 16             # đập ngăn con đường với hồ lớn
const COAST := [990.0, 1746.0]    # mép ngoài của bờ trái và bờ phải khi nước rút
enum { ROAD, ISLAND, BANKS, BED }
var tide := -1                   # đang ở mực nước nào
var bed := false                 # hồ đã cạn: đi trên đáy như đất thường
var floats: Array = []           # mai rùa lật ngửa đang nổi: [vị trí, bán kính]
var wires: Array[Rect2] = []     # kẽm gai: đi qua thì chậm
var isles: Array[Rect2] = []     # ba bệ đá ngoài đường
var cans: Array[Vector2] = []    # nhiên liệu nằm trên đường
var wrecks: Array[Vector2] = []
var whirl := 0.0                 # xoáy nước kéo mọi người ra mép đảo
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
	mire.resize(W * H)
	[_rest, _depot, _line, _engine, _cellar, _yard, _checkpoint, _lake, _bog, _station, _deep, _rest2][no].call()
	_finish()
	dig()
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
		if i % W >= span:
			solid[i] = 1
			big[i] = 1
			continue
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
	rooms.append(Rect2i(x, y, w, h))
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

# ---------- Khu vực 2: Đầm Lầy Độc ----------
## Cửa lớn luôn nằm ở vách trên: bên trái là lối vừa vào, bên phải là lối đi tiếp.
func _doors(a: int, b: int, y: int) -> void:
	_lifts(Vector2i(a, y), Vector2i(b, y))

func _rest2() -> void:
	_rect(20, 14, 24, 15, FLOOR)
	_doors(22, 38, 14)
	_spot(CRAFT, 28, 15)
	_spot(UPGRADE, 35, 15)
	_put([[20, 14, CRATE], [43, 14, MACHINE], [20, 28, CRATE], [21, 28, BLUE], [43, 28, RED], [42, 28, CRATE], [31, 28, CRATE], [43, 21, CRATE], [20, 21, MACHINE]])
	_blot(24.0, 26.5, 2.6, 1.6, MUD)
	_blot(40.5, 25.0, 2.2, 1.4, MUD)
	supply = Vector2(32, 23) * T
	_lamp(28.5, 16, 0.6)
	_lamp(35.5, 16, 0.6)
	_lamp(32, 25, 0.5, Color("c8ffb0"))
	_lamp(40, 15.5, 0.5, Color("8dffcf"), 1.0)

func _checkpoint() -> void:  # Trạm kiểm soát: ba nhà kho nhỏ, mỗi nhà một cửa, máy lọc cạnh cửa ra
	_rect(3, 4, 58, 36, FLOOR)
	_doors(5, 55, 4)
	for r: Array in [[14, 6, 13, 10, 18, 15, 20, 7, 16, 18], [8, 28, 13, 10, 13, 28, 14, 36, 11, 25], [37, 28, 13, 10, 42, 28, 43, 36, 46, 25]]:
		_room(r[0], r[1], r[2], r[3], [[r[4], r[5], 3, 1]])
		_hatch([Vector2i(r[4], r[5]), Vector2i(r[4] + 1, r[5]), Vector2i(r[4] + 2, r[5])])
		_spot(LOCKER, r[6], r[7])
		_spot(CRANK, r[8], r[9])
	_spot(PURIFIER, 49, 13)
	for b: Array in [[32, 8, 1], [38, 12, 0], [27, 22, 0], [34, 20, 1], [52, 21, 0], [27, 34, 1], [53, 34, 0], [4, 22, 1]]:
		_box(b[0], b[1], b[2])
	_put([[31, 14, CRATE], [32, 14, CRATE], [44, 7, MACHINE], [45, 7, MACHINE], [22, 24, CRATE], [6, 13, CRATE], [6, 14, BLUE], [57, 26, CRATE], [58, 26, CRATE], [31, 30, CRATE], [24, 38, MACHINE], [25, 38, MACHINE], [40, 23, BLUE], [16, 21, MACHINE], [17, 21, MACHINE],
		[24, 8, CRATE], [16, 13, CRATE], [10, 34, CRATE], [18, 31, BLUE], [47, 31, CRATE], [39, 35, CRATE]])
	for m: Array in [[10.0, 18.0, 3.4, 2.2], [30.0, 26.5, 4.2, 2.0], [45.0, 21.0, 3.6, 2.2], [56.0, 31.0, 3.0, 2.4], [33.0, 37.0, 3.4, 1.8]]:
		_blot(m[0], m[1], m[2], m[3], MUD)
	for b: Array in [[24, 19], [36, 25], [50, 27], [29, 11], [42, 16], [24, 31]]:
		barrels.append(Vector2(b[0] + 0.5, b[1] + 0.8) * T)
	_gate([[29, 5], [59, 16], [3, 27], [22, 39], [34, 39], [58, 38], [3, 17], [40, 5], [52, 39], [31, 18]])
	supply = Vector2(34, 23.6) * T
	for l: Array in [[20, 11], [14, 33], [43, 33], [34, 16], [50, 19], [24, 25], [56, 34], [7, 8]]:
		_lamp(l[0], l[1], 0.42, Color("d8ffb0"))
	_lamp(49.5, 14, 0.5, Color("8dffcf"), 0.9)

func _lake() -> void:  # Hồ nước độc: cả đội sống trên thuyền, ba con đập chắn kín từ bờ này sang bờ kia
	_rect(3, 4, 58, 36, FLOOR)
	_doors(5, 55, 4)
	for y in range(9, 36):
		for x in range(3, 61):
			mire[y * W + x] = WATER
	has_gen = true
	docks = [9.5 * T, 18.0 * T, 32.0 * T, 46.0 * T, 56.0 * T]
	gen_at = Vector2(docks[0], (LANE + 0.5) * T)
	for x: int in [22, 36, 50]:  # đập: tường suốt chiều dọc phòng, chỉ có cổng giữa hồ là qua được
		_rect(x, 4, 2, 36, WALL)
		var list := []
		for y in range(LANE - 2, LANE + 3):
			for i in 2:
				list.append(Vector2i(x + i, y))
		_hatch(list, true)
		for y: int in [15, 29]:  # bệ van: hai phía của cổng
			for j in range(y - 2, y + 3):
				for i in range(x - 5, x):
					mire[j * W + i] = DRY
			_spot(WHEEL, x - 1, y)
	for i in range(3, 9):  # cầu tàu từ cửa vào tới thuyền
		for y in range(9, 21):
			mire[y * W + i] = DRY if i in [5, 6, 7] else WATER
	for p: Array in [[13, 13], [12, 30], [26, 12], [27, 31], [41, 12], [40, 31], [54, 31]]:  # bệ đá nổi giữa hồ
		for j in 3:
			for i in 4:
				mire[(p[1] + j) * W + p[0] + i] = DRY
	_put([[14, 6, CRATE], [15, 6, CRATE], [27, 6, MACHINE], [28, 6, MACHINE], [41, 7, CRATE], [48, 6, CRATE], [10, 37, CRATE], [11, 37, BLUE], [26, 37, MACHINE], [27, 37, MACHINE], [40, 37, CRATE], [53, 37, CRATE], [54, 37, CRATE]])
	for b: Array in [[14, 14], [13, 31], [27, 13], [28, 32], [42, 13], [41, 32], [55, 32]]:
		barrels.append(Vector2(b[0] + 0.5, b[1] + 0.8) * T)
	_gate([[18, 5], [11, 5], [6, 38], [17, 38], [3, 30], [25, 5], [32, 5], [30, 38], [24, 38], [39, 5], [45, 5], [44, 38], [38, 38], [52, 5], [58, 9], [57, 38], [59, 28]])
	supply = gen_at + Vector2(0, 8)
	for l: Array in [[10, 7], [29, 7], [43, 7], [54, 7], [10, 37], [29, 37], [43, 37], [56, 37], [18, 22], [32, 22], [46, 22]]:
		_lamp(l[0], l[1], 0.42, Color("c8ffd8"))
	for x: int in [21, 35, 49]:
		_lamp(x, 15.5, 0.3, Color("ffcf5a"), 0.6)
		_lamp(x, 29.5, 0.3, Color("ffcf5a"), 0.6)

func _bog() -> void:  # Đầm lầy: bùn khắp nơi, ổ nằm trên ba gò xa nhau
	_rect(3, 4, 58, 36, FLOOR)
	_doors(5, 55, 4)
	for y in range(4, 40):
		for x in range(3, 61):
			mire[y * W + x] = MUD
	for g: Array in [[7, 6, 5.5, 3.4], [57, 6, 5.0, 3.4], [32, 21, 7.5, 4.2], [9.5, 32, 3.8, 3.0], [36.5, 37, 4.2, 2.6], [53.5, 26, 3.8, 3.0], [20, 17, 3.6, 2.4], [44, 14, 3.8, 2.6], [22, 25, 2.8, 2.0], [43, 31, 2.8, 2.0], [31, 8, 5.0, 2.8]]:
		_blot(g[0], g[1], g[2], g[3], DRY)
	for v: Array in [[9.5, 32], [36.5, 37], [53.5, 26]]:
		nests.append(Vector2(v[0], v[1]) * T)
	for t: Array in [[15, 9], [25, 12], [38, 6], [48, 19], [17, 22], [27, 30], [46, 36], [5, 22], [58, 16], [24, 37], [40, 25], [6, 14], [50, 9]]:  # gốc cây chết
		_put([[t[0], t[1], CRATE]])
	_put([[29, 18, MACHINE], [35, 18, MACHINE], [30, 24, CRATE]])
	kegs = [Vector2(28.5, 20.5) * T, Vector2(36.5, 21.5) * T]
	for b: Array in [[13, 28], [5, 34], [31, 36], [41, 38], [49, 24], [57, 29], [20, 16], [44, 13], [31, 9]]:
		barrels.append(Vector2(b[0] + 0.5, b[1] + 0.8) * T)
	_gate([[13, 35], [33, 39], [57, 22], [3, 26], [22, 5], [40, 5], [59, 34], [18, 38], [59, 11], [3, 18], [48, 39]])
	supply = Vector2(32.5, 22.5) * T
	for l: Array in [[8, 8], [57, 7], [32, 21], [11, 31], [35, 36], [52, 26], [31, 8]]:
		_lamp(l[0], l[1], 0.42, Color("ffd9a0"))

func _station() -> void:  # Trạm nghiên cứu: khói dày, sáu trụ điện nhưng chỉ ba trụ còn sửa được
	murk = true
	_rect(3, 4, 58, 36, FLOOR)
	_doors(5, 55, 4)
	_room(16, 4, 15, 13, [[22, 16, 4, 1], [16, 8, 1, 4], [30, 9, 1, 4]])
	_room(36, 4, 15, 13, [[41, 16, 4, 1], [36, 9, 1, 4], [50, 8, 1, 4]])
	_room(8, 24, 15, 13, [[13, 24, 4, 1], [22, 29, 1, 4], [8, 30, 1, 4]])
	_room(29, 26, 13, 11, [[33, 26, 4, 1], [29, 30, 1, 4], [41, 30, 1, 4]])
	_room(47, 23, 12, 14, [[51, 23, 4, 1], [47, 29, 1, 4]])
	for p: Array in [[17, 5], [49, 14], [9, 35], [40, 27], [57, 25], [54, 19]]:
		_spot(PYLON, p[0], p[1])
	_put([[19, 13, MACHINE], [20, 13, MACHINE], [27, 6, CRATE], [39, 13, MACHINE], [40, 13, MACHINE], [48, 6, CRATE], [11, 27, MACHINE], [12, 27, MACHINE], [19, 35, CRATE], [31, 28, CRATE], [39, 35, MACHINE], [49, 26, MACHINE], [50, 26, MACHINE], [57, 35, CRATE],
		[8, 14, CRATE], [9, 14, CRATE], [26, 21, MACHINE], [27, 21, MACHINE], [43, 21, CRATE], [5, 21, BLUE], [58, 19, CRATE], [25, 38, CRATE], [44, 38, CRATE]])
	for m: Array in [[6.0, 18.0, 3.0, 2.4], [38.0, 21.0, 3.4, 1.8], [26.0, 33.0, 2.4, 3.2], [55.0, 18.0, 3.0, 2.0], [44.0, 31.0, 1.8, 3.0]]:
		_blot(m[0], m[1], m[2], m[3], MUD)
	for b: Array in [[13, 19], [29, 19], [46, 19], [25, 27], [44, 27], [5, 29]]:
		barrels.append(Vector2(b[0] + 0.5, b[1] + 0.8) * T)
	_gate([[3, 23], [59, 21], [32, 39], [18, 39], [48, 39], [33, 5], [59, 38], [3, 38], [24, 18], [43, 18]])
	supply = Vector2(33.5, 23.2) * T
	for l: Array in [[7, 7], [23, 11], [43, 11], [15, 30], [35, 31], [53, 30], [57, 7]]:
		_lamp(l[0], l[1], 0.42, Color("b8ffe0"))

## Hồ Số Năm: con đường chìm bên trái, đập ngăn, rồi hồ lớn với hòn đảo ở giữa. Xem design/1.4-the-mireborn.md
func _deep() -> void:
	span = W
	_rect(3, 3, 56, 38, FLOOR)
	_rect(61, 3, 48, 38, FLOOR)
	var gate := []
	for y in range(20, 26):
		for x in [59, 60]:
			gate.append(Vector2i(x, y))
	_hatch(gate, true)
	_lifts(Vector2i(4, 21), Vector2i(4, 21))
	starts.clear()
	for v: Vector2 in [Vector2(118, 352), Vector2(118, 384), Vector2(90, 344), Vector2(90, 392)]:
		starts.append(v)
	for r: Array in [[15, 13], [29, 29], [45, 13]]:
		isles.append(Rect2(r[0] * T, r[1] * T, 5 * T, 4 * T))
		_spot(RELIC, r[0] + 2, r[1] + 1)
	_spot(COIL, 22, 24)
	_spot(COIL, 41, 21)
	for w: Array in [[12, 22], [50, 24]]:   # xác xe chắn đường
		_rect(w[0], w[1], 4, 2, FIX)
		wrecks.append(Vector2(w[0] + 2, w[1] + 2) * T)
	wires = [Rect2(26 * T, 20 * T, 2 * T, 3 * T), Rect2(46 * T, 23 * T, 2 * T, 3 * T)]
	cans = [Vector2(32.5, 21.6) * T, Vector2(56.5, 24.4) * T]
	for b: Array in [[9, 25], [31, 25], [48, 20]]:
		barrels.append(Vector2(b[0] + 0.5, b[1] + 0.8) * T)
	# hồ lớn: súng ở giữa đảo, bệ lắp quanh nó, máy xả nước ở bờ phải
	for x in [84, 86]:
		for y in [21, 22]:
			grid[y * W + x] = FIX
	grid[21 * W + 85] = FIX
	_spot(CANNON, 85, 22)
	for m: Array in [[80, 20], [90, 20], [81, 26], [89, 26]]:
		_spot(MOUNT, m[0], m[1])
	_spot(DRAIN, 104, 22)
	_rect(62, 10, 4, 3, FIX)
	_gate([[8, 12], [24, 11], [38, 11], [54, 12], [10, 34], [24, 35], [42, 35], [56, 34], [68, 5], [101, 5], [68, 38], [101, 38], [84, 38], [64, 20], [106, 30]])
	boss_at = ISLE - Vector2(0, 142)
	supply = Vector2(32, 23) * T
	for l: Array in [[8, 22], [20, 22], [31, 22], [43, 22], [55, 22], [17, 15], [31, 31], [47, 15]]:
		_lamp(l[0], l[1], 0.5, Color("8dffcf"), 1.3)
	for l: Array in [[85, 22], [78, 19], [92, 19], [78, 26], [92, 26], [104, 22], [65, 14], [72, 34], [98, 34]]:
		_lamp(l[0], l[1], 0.5, Color("8dffcf"), 1.5)
	lake(ROAD)

## Mực nước của trận Boss. Chỉ đổi mặt đất, không đổi tường.
func lake(k: int) -> bool:
	if k == tide:
		return false
	tide = k
	flood = k < BED
	bed = k == BED
	for y in range(3, 41):
		for x in range(3, 109):
			mire[y * W + x] = WATER
	if k == ROAD:
		_dry(3, 20, 32, 6)
		_dry(38, 20, 21, 6)
		for r in isles:
			_dry(int(r.position.x) / T, int(r.position.y) / T, 5, 4)
		_dry(61, 21, 16, 4)
	_blot(85.5, 22.5, 11.0, 6.5, DRY)
	for y in range(18, 28):
		for x in range(78, 94):
			mire[y * W + x] = DRY if grid[y * W + x] == FIX else mire[y * W + x]
	for m: Vector2 in spots_of(MOUNT):       # lắp xong súng thì tháo bệ, không để vật cản vô hình
		var c := int(m.y / T) * W + int(m.x / T)
		grid[c] = FIX if k < BANKS else FLOOR
		if k >= BANKS and c < solid.size():
			solid[c] = 0
	if k >= BANKS and solid.size() > 0:
		_nb = _links(solid)
	if k >= BANKS:
		_dry(61, 4, 8, 36)
		_dry(101, 4, 8, 36)
		_dry(69, 21, 7, 3)
		_dry(95, 21, 6, 3)
	dig()
	return true

func _dry(x: int, y: int, w: int, h: int) -> void:
	for j in range(y, y + h):
		for i in range(x, x + w):
			mire[j * W + i] = DRY

## Tường đè trụ xoay đã vỡ.
func open_rubble() -> void:
	for y in range(10, 13):
		for x in range(62, 66):
			grid[y * W + x] = FLOOR
			solid[y * W + x] = 0
	_nb = _links(solid)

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

## Bản 3D: vật ở ô này cao bao nhiêu mét, 0 là trống. Đạn bay trên thùng thấp thì không bị cản.
func tall(x: float, y: float) -> float:
	var i := int(y / T) * W + int(x / T)
	if i < 0 or i >= W * H:
		return 99.0
	if solid[i] == 0:
		return 0.0
	match grid[i]:
		CRATE, RED, BLUE:
			return 0.95
		MACHINE:
			return 1.35
		FIX:
			return 1.3
		BOX:
			return 2.6
	return 99.0

## Bản 3D: mặt đất ở đây thấp hơn nền bao nhiêu mét (bùn, lòng hồ). Đứng trên thuyền, trên mai rùa thì không lún.
var deep := PackedFloat32Array()
func dig() -> void:
	if floor_no < 6:
		return
	deep.resize(W * H)
	var low: float = 0.3 if bed else 0.62
	for c in W * H:
		if mire[c] == DRY:
			deep[c] = 0.0
			continue
		var s := 0.0
		for o: int in [0, 1, -1, W, -W]:
			var q := clampi(c + o, 0, W * H - 1)
			s += [0.0, 0.14, low][mire[q] if grid[q] != WALL else mire[c]]
		deep[c] = s / 5.0

func sink(p: Vector2) -> float:
	if deep.is_empty():
		return 0.0
	if has_gen and gen_dist(p) < 1.0 or floats.size() > 0 and floats.any(func(f: Array) -> bool: return p.distance_to(f[0]) < f[1]):
		return -0.35 if docks.size() > 0 or floats.size() > 0 else 0.0
	return dip(p.x / T, p.y / T)

func dip(x: float, z: float) -> float:
	if deep.is_empty():
		return 0.0
	x -= 0.5
	z -= 0.5
	var x0 := clampi(floori(x), 0, W - 2)
	var z0 := clampi(floori(z), 0, H - 2)
	var i := z0 * W + x0
	var u := clampf(x - x0, 0.0, 1.0)
	return lerpf(lerpf(deep[i], deep[i + 1], u), lerpf(deep[i + W], deep[i + W + 1], u), clampf(z - z0, 0.0, 1.0))

func blocked(x: float, y: float, r: float) -> bool:
	return is_solid(x - r, y - r) or is_solid(x + r, y - r) or is_solid(x - r, y + r) or is_solid(x + r, y + r)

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
	return ((p - gen_at) / (BOAT_SIZE if docks.size() > 0 else GEN_SIZE)).length()

func _around_gen(p: Vector2, d: Vector2) -> Vector2:
	var k := gen_dist(p)
	if k >= 1.0 or docks.size() > 0:  # thuyền thì bước lên được
		return p
	var out := (p - GEN) / GEN_SIZE
	out = out.normalized() if k > 0.01 else Vector2.DOWN
	var side := out.orthogonal()  # đi thẳng vào máy thì trượt vòng qua
	out = (out + side * signf(side.dot(d) + 0.001) * d.length() * 0.05).normalized()
	return GEN + out * GEN_SIZE * 1.001

## Băng chuyền đẩy gì đang đứng trên nó.
func push(p: Vector2) -> Vector2:
	if whirl > 0.0 and p.x > SEAL and ground(p) == DRY and not floats.any(func(f: Array) -> bool: return p.distance_to(f[0]) < f[1]):
		return (p - ISLE).normalized() * whirl
	return Vector2(belt[cell(p)] * belt_dir * Tuning.BELT_SPEED, 0.0)

## Đóng hoặc mở một cửa sập, cổng cống.
func hatch(k: int, shut: bool) -> void:
	if hatches[k][1] == shut:
		return
	hatches[k][1] = shut
	for c: int in hatches[k][0]:
		grid[c] = BARS if shut else FLOOR
		solid[c] = 1 if shut else 0
	_nb = _links(solid)

func _hatch(list: Array, shut := false) -> void:
	hatches.append([list.map(func(p: Vector2i) -> int: return p.y * W + p.x), shut])
	for c: int in hatches[-1][0]:
		grid[c] = BARS if shut else FLOOR

## Đang đứng trên bùn hay dưới nước. Trên thuyền thì không tính.
func ground(p: Vector2) -> int:
	var m := mire[cell(p)]
	if m == WATER and (bed or floats.any(func(f: Array) -> bool: return p.distance_to(f[0]) < f[1])):
		return DRY
	return DRY if m == WATER and gen_dist(p) < 1.0 else m

## Đi chậm lại bao nhiêu ở chỗ này.
func drag(p: Vector2, chr: int) -> float:
	var g := ground(p)
	if wires.any(func(r: Rect2) -> bool: return r.has_point(p)):
		return Tuning.WIRE_SLOW
	if g == DRY:
		return 1.0
	return Tuning.DEEP_SPEED if g == WATER and flood else Tuning.MUD_SPEED[chr] if g == MUD else lerpf(1.0, Tuning.MUD_SPEED[chr], 0.5)

## Tô mặt đất trong một hình bầu dục lượn sóng.
func _blot(cx: float, cy: float, rx: float, ry: float, v: int) -> void:
	for y in range(maxi(1, int(cy - ry - 2)), mini(H - 1, int(cy + ry + 3))):
		for x in range(maxi(1, int(cx - rx - 2)), mini(W - 1, int(cx + rx + 3))):
			var d := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
			if d.length() < 1.0 + 0.12 * sin(d.angle() * 5.0 + cx) and grid[y * W + x] == FLOOR:
				mire[y * W + x] = v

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
const WALL_RISE := 36.0          # tường cao hơn chân tường bao nhiêu
func draw_into(world: Node2D) -> void:
	z_index = -10
	for cy in 4:
		for cx in span / 16:
			var ch := FloorChunk.new()
			ch.arena = self
			ch.at = Vector2i(cx * 16, cy * 11)
			ch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			add_child(ch)
	if floor_no == 2:
		var bl := Belts.new()
		bl.arena = self
		add_child(bl)
	add_child(Litter.new(self))
	var two := "2" if floor_no >= 6 else ""
	for y in H:
		var x := 0
		while x < W:
			if grid[y * W + x] != WALL:
				x += 1
				continue
			var front := y < H - 1 and grid[(y + 1) * W + x] != WALL
			var n := x
			while n < W and grid[y * W + n] == WALL and (y < H - 1 and grid[(y + 1) * W + n] != WALL) == front:
				n += 1
			var s := WallRun.new()
			s.name_ = "wall" + two
			s.front = front
			s.at = Vector2i(x, y)
			s.n = n - x
			if y > 0:
				s.edges = grid
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			s.position = Vector2(x * T, (y + 1) * T)
			world.add_child(s)
			_block(world, Rect2(x * T, y * T - 8, (n - x) * T, 7 if front else T))
			x = n
	for i in W * H:
		var g := grid[i]
		if not g in [CRATE, RED, BLUE, MACHINE]:
			continue
		var at := Vector2((i % W + 0.5) * T, (i / W + 1) * T)
		var mix := (i * 7 + i / W * 13) % 10
		var s: Sprite2D
		if g == CRATE:
			s = Art.pic("crates", 6, 1, Vector2(0, -17))
			s.frame = 3 if two != "" else [0, 0, 1, 2, 0, 0, 2, 0, 0, 0][mix]
		elif g == MACHINE:
			s = Art.pic("crates", 6, 1, Vector2(0, -17))
			s.frame = 5 if two != "" else 4
		else:
			s = Art.pic("barrels", 5, 1, Vector2(0, -12))
			s.frame = (3 if g == RED else 4) if two != "" else 0 if g == RED else 1
		s.position = at + Vector2(0, -1)
		var sh := Art.shadow(1.05)
		sh.position.y = -2
		s.add_child(sh)
		world.add_child(s)
		_block(world, Rect2(at.x - 6, at.y - 14, 12, 6))
	for b: Array in boxes:
		var s := Art.pic("containers", 3, 2, Vector2(0, -28))
		var mix: int = (b[0] / 4 + b[1] * 3) % 7
		s.frame = (2 if mix == 0 else b[2]) + (0 if mix in [2, 5] else 3)   # hàng dưới là thùng không dính máu
		s.position = Vector2((b[0] + 2) * T, (b[1] + 2) * T)
		world.add_child(s)
		_block(world, Rect2(b[0] * T + 1, b[1] * T - 4, 62, 14))

## Khối cản ánh sáng: đèn pin và đèn trần chiếu vào sẽ đổ bóng ra sau.
func _block(world: Node2D, r: Rect2) -> void:
	if not Settings.v.shadow or DisplayServer.get_name() == "headless":
		return
	var o := LightOccluder2D.new()
	var p := OccluderPolygon2D.new()
	p.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	o.occluder = p
	world.add_child(o)

## Một dãy tường liền nhau trên cùng hàng ô.
class WallRun extends Node2D:
	var name_ := ""
	var front := false
	var at := Vector2i.ZERO
	var n := 1
	var edges := PackedByteArray()   # ô của tầng, để kẻ mép sáng ở tường trên cùng
	func _ready() -> void:
		if front and DisplayServer.get_name() != "headless" and Art.has(name_ + "_e"):
			var g := WallRun.new()
			g.name_ = name_ + "_e"
			g.at = at
			g.n = n
			g.front = true
			g.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			g.material = Art.bright()
			add_child(g)
	func _draw() -> void:
		if front:
			draw_texture_rect_region(Art.tex(name_), Rect2(0, -WALL_RISE, n * T, WALL_RISE), Rect2(at.x * T, 0, n * T, WALL_RISE))
		else:
			draw_texture_rect_region(Art.tex(name_ + "_top"), Rect2(0, -28, n * T, 28), Rect2(at.x * T, at.y * T, n * T, 28))
			for k in n:
				if edges.is_empty() or edges[at.y * W + at.x + k - W] != WALL:
					draw_rect(Rect2(k * T, -28, T, 1), Color(0.42, 0.46, 0.54, 0.4))

class FloorChunk extends Node2D:
	var arena: Arena
	var at: Vector2i
	func _draw() -> void:
		var no := arena.floor_no
		var two := no >= 6
		var pen: Color = PENS[no]
		pen = Color(pen.r * 1.5, pen.g * 1.5, pen.b * 1.5)
		var tex := Art.tex(("floor2_plate" if no in [9, 10] else "floor2") if two else "floor_plate" if no in [2, 3, 5] else "floor")
		var deco := Art.tex("deco")
		for y in range(at.y, at.y + 11):
			var x := at.x
			while x < at.x + 16:
				if not _open(x, y):
					x += 1
					continue
				var n := x
				while n < at.x + 16 and _open(n, y):
					n += 1
				draw_texture_rect_region(tex, Rect2(x * T, y * T, (n - x) * T, T), Rect2(x * T, y * T, (n - x) * T, T), pen)
				for k in range(x, n):
					var d := arena.deco[y * W + k]
					if d in [3, 4]:
						draw_texture_rect_region(deco, Rect2(k * T, y * T, T, T), Rect2((d - 3) * T, 0, T, T), pen)
				x = n
		# Bóng tối tụ dưới chân tường và hai bên
		for y in range(at.y, at.y + 11):
			for x in range(at.x, at.x + 16):
				if not _open(x, y):
					continue
				if y > 0 and arena.grid[(y - 1) * W + x] in [WALL, VOID]:
					for k in 6:
						draw_rect(Rect2(x * T, y * T + k * 2, T, 2), Color(0, 0, 0, 0.55 * (1.0 - k / 6.0)))
				for s: int in [-1, 1]:
					if x + s >= 0 and x + s < W and arena.grid[y * W + x + s] in [WALL, VOID]:
						for k in 4:
							draw_rect(Rect2(x * T + (k * 2 if s < 0 else T - 2 - k * 2), y * T, 2, T), Color(0, 0, 0, 0.38 * (1.0 - k / 4.0)))
	func _open(x: int, y: int) -> bool:
		var i := y * W + x
		return arena.grid[i] != VOID and arena.belt[i] == 0

## Vết máu cũ, xương, giấy, dây cáp, vũng nước: rải theo số tầng nên máy nào cũng giống nhau.
class Litter extends Node2D:
	var _list: Array = []
	func _init(a: Arena) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 4000 + a.floor_no * 17
		var two := a.floor_no >= 6
		var safe := a.floor_no in [0, REST2]
		for i in 40 if safe else 130:
			var x := r.randi_range(0, a.span - 1)
			var y := r.randi_range(0, H - 1)
			var c := y * W + x
			if x < 3 or x > a.span - 4 or y < 2 or y > H - 3:
				continue
			var ok := true
			for dy in [-1, 0, 1]:
				for dx in [-2, -1, 0, 1, 2]:
					var k: int = (y + dy) * W + x + dx
					ok = ok and a.grid[k] == FLOOR and a.belt[k] == 0 and a.deco[k] != 3 and (a.mire.is_empty() or a.mire[k] == DRY)
			if not ok:
				continue
			var kinds := [5, 7, 8, 6, 5, 8] if safe and not two else [9, 11, 8, 9, 5] if safe else [0, 1, 2, 3, 4, 5, 6, 7, 8, 5, 6, 0, 2] if not two else [9, 9, 10, 11, 11, 0, 3, 4, 6, 10, 9]
			_list.append([a.cell_pos(c), kinds[r.randi() % kinds.size()], r.randf() < 0.5, r.randf_range(0.7, 1.0)])
			if _list.size() >= (10 if safe else 42):
				break
	func _draw() -> void:
		var t := Art.tex("decals")
		for d: Array in _list:
			var z := Vector2(160, 112) / 3.0
			var to := Rect2(d[0] - z * 0.5, z)
			if d[2]:
				to.size.x = -to.size.x
			draw_texture_rect_region(t, to, Rect2(Vector2(d[1] % 6, d[1] / 6) * z, z), Color(1, 1, 1, d[3]))

## Mặt băng chuyền, vẽ lại mỗi khung hình vì nó chạy.
class Belts extends Node2D:
	var arena: Arena
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt * Tuning.BELT_SPEED
		queue_redraw()
	func _draw() -> void:
		var tex := Art.tex("belt")
		var o := fmod(_t, 16.0)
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
					draw_texture_rect_region(tex, at, Rect2(16 - o, row, T, T), Color(1.3, 1.3, 1.3))
				x = n
