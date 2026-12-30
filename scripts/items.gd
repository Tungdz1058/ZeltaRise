class_name Items
## Vật phẩm, túi đồ và kho chung. Chỉ có phép tính, không giữ trạng thái, nên host và máy khách dùng chung.
## Túi là mảng đếm 19 số, theo thứ tự mã vật phẩm bên dưới. Súng trong túi là súng dự phòng, không tính 2 khẩu đang mang.
enum { SCRAP, ELEC, CHEM, AMMO, MEDKIT = 7, NADE = 8, SPIKE = 9, MINE = 10, GUN = 11, OIL = 15, GOO = 16, FUEL = 17, FLAMER = 18, COUNT = 19 }
enum { STORE, TAKE, BREAK, SELL, TOSS, HOLD_A, HOLD_B, UNHOLD, GIVE = 10 }  # thao tác trong bảng túi đồ
enum { RIFLE, SHOTGUN, SMG, SNIPER, FLAME }
const D_GOO := 15          # đống chất nhầy rơi dưới đất; dầu đặc dùng chung ô với hóa chất
enum { P_MAG = 1, P_GRIP = 2, P_STOCK = 4 }       # phụ kiện súng
static var reg := 0        # đang chơi khu vực nào. Sim đặt trên host, Game đặt trên máy khách

## Nguyên liệu dùng ở khu vực này.
static func mats() -> Array:
	return [SCRAP, ELEC, OIL, GOO] if reg else [SCRAP, ELEC, CHEM]

## Đạn và vị trí trong túi của súng g, và ngược lại.
static func ammo(g: int) -> int:
	return AMMO + g if g < FLAME else FUEL

static func gun(g: int) -> int:
	return GUN + g if g < FLAME else FLAMER

static func gun_of(i: int) -> int:
	return i - GUN if i >= GUN and i < GUN + 4 else FLAME if i == FLAMER else -1

static func ammo_of(i: int) -> int:
	return i - AMMO if i >= AMMO and i < MEDKIT else FLAME if i == FUEL else -1

## Lựu đạn ở khu vực 2 là lựu đạn lửa.
static func title(i: int) -> String:
	return "Lựu đạn lửa" if i == NADE and reg else Tuning.ITEMS[i]

## Đống đồ rơi loại `kind` là nguyên liệu nào, -1 là không phải.
static func mat_of(kind: int) -> int:
	if kind == D_GOO:
		return GOO
	if kind < 7 or kind > 9:
		return -1
	return OIL if kind == 9 and reg else kind - 7

static func pile_of(m: int) -> int:
	return D_GOO if m == GOO else 9 if m == OIL else m + 7

static func empty() -> Array:
	var a := []
	a.resize(COUNT)
	a.fill(0)
	return a

static func cells(bag: Array) -> int:
	var n := 0
	for i in COUNT:
		n += ceili(bag[i] / float(Tuning.STACK[i])) * Tuning.CELLS[i]
	return n

## Nhét thêm được bao nhiêu món loại i, tối đa n.
static func room(bag: Array, i: int, n: int, cap: int) -> int:
	var used: int = cells(bag) - ceili(bag[i] / float(Tuning.STACK[i])) * Tuning.CELLS[i]
	var stacks: int = int(maxi(0, cap - used) / float(Tuning.CELLS[i]))
	return clampi(stacks * Tuning.STACK[i] - bag[i], 0, n)

## Các hướng đạn của một phát. Tính từ hướng ngắm nên mọi máy vẽ giống nhau.
## Bản 3D: mảnh đạn Shotgun và luồng lửa xòe cả theo chiều dọc.
static func lift(g: int, ang: float, i: int) -> float:
	return sin(ang * 613.0 + i * 1.9) * 0.55 * Tuning.G_SPREAD[g] if Tuning.G_PELLETS[g] > 1 else 0.0

static func fan(g: int, ang: float) -> Array[float]:
	var o: Array[float] = []
	var n: int = Tuning.G_PELLETS[g]
	if n == 1:
		return [ang]
	for i in n:
		o.append(ang + ((i + 0.5) / n * 2.0 - 1.0 + sin(ang * 977.0 + i * 2.4) * 0.1) * Tuning.G_SPREAD[g])
	return o

## Băng đạn của súng g chứa được bao nhiêu, theo phụ kiện `fit`.
static func mag(g: int, fit: Array) -> int:
	return Tuning.G_MAG_BIG[g] if g < fit.size() and fit[g] & P_MAG else Tuning.G_MAG[g]

## Đạn dự trữ tối đa của súng g.
static func reserve(g: int, fit := []) -> int:
	return roundi(Tuning.G_RESERVE[g] * (1.25 if g < fit.size() and fit[g] & P_MAG else 1.0))

## Những phụ kiện lắp được vào súng g: 0 băng đạn, 1 tay cầm, 2 báng súng.
static func parts(g: int) -> Array:
	return [0, 1, 2] if g < SNIPER else [1, 2] if g == SNIPER else [1]

## Bản vẽ của phụ kiện k trên súng g.
static func part_print(g: int, k: int) -> int:
	return Legacy.MAG_R + g if k == 0 else Legacy.GRIP if k == 1 else Legacy.STOCK

static func part_cost(k: int, chr: int) -> Array:
	return Tuning.PARTS_COST[k].map(func(n: int) -> int: return ceili(n * (Tuning.KENZA_CRAFT if chr == Skills.KENZA else 1.0) * (1.0 - Tuning.LAB_CRAFT * Net.legacy.lab[Legacy.CRAFT])))

## Một người mang tối đa bao nhiêu món loại i.
static func limit(i: int, fit := []) -> int:
	if gun_of(i) >= 0:
		return 1
	if ammo_of(i) >= 0:
		return reserve(ammo_of(i), fit)
	return {MEDKIT: Tuning.MEDKIT_MAX, NADE: Tuning.NADE_MAX, SPIKE: Tuning.TRAP_MAX, MINE: Tuning.TRAP_MAX}.get(i, 9999)

static func weight(bag: Array, guns: Array, heavy: bool, vest: int, suit := false) -> float:
	var kg := 2.0 if suit else 0.0
	for i in COUNT:
		kg += bag[i] * Tuning.WEIGHT[i]
	for g: int in guns:
		if g >= 0:
			kg += Tuning.WEIGHT[gun(g)]
	return kg + (Tuning.VEST_KG[1 if heavy else 0] if vest > 0 else 0.0)

## Bậc tải: 0 nhẹ, 1 hơi nặng, 2 nặng, 3 quá tải.
static func burden(kg: float, most: float) -> int:
	var k := kg / most
	return 0 if k < Tuning.LOAD_AT[0] else 1 if k < Tuning.LOAD_AT[1] else 2 if k <= Tuning.LOAD_AT[2] else 3

## Công thức r: 0-3 súng, 4-7 đạn, 8 bẫy gai, 9 mìn, 10 giáp nặng, 11 balo cấp tiếp theo.
## Riêng khu vực 2: 12 súng phun lửa, 13 nhiên liệu, 14 lựu đạn lửa, 15 áo chống độc. Trả về [PC, rồi từng món trong mats()].
static func cost(r: int, chr: int, pack: int) -> Array:
	var c: Array = _raw(r, pack).duplicate()
	if chr == Skills.KENZA:
		for i in c.size():
			c[i] = ceili(c[i] * Tuning.KENZA_CRAFT)
	var lab: int = Net.legacy.lab[Legacy.CRAFT]
	if lab > 0:
		for i in c.size():
			c[i] = roundi(c[i] * (1.0 - Tuning.LAB_CRAFT * lab))
	return c

static func _raw(r: int, pack := 0) -> Array:
	if r == 11:
		return (Tuning.PACK_COST2 if reg else Tuning.PACK_COST)[mini(pack, 2)]
	return (Tuning.RECIPES2 if reg else Tuning.RECIPES)[r]

static func recipes() -> int:
	return 16 if reg else 12

## Công thức r làm ra vật phẩm nào, -1 là thứ mặc lên người.
static func made(r: int) -> int:
	if r in [10, 11, 15]:
		return -1
	return GUN + r if r < 4 else r - 4 + AMMO if r < 8 else r - 8 + SPIKE if r < 10 else [FLAMER, FUEL, NADE][r - 12]

## Một dòng để dò lỗi lệch túi giữa host và máy khách.
static func brief(guns: Array, mags: Array, bag: Array) -> String:
	return "%s%s:%s" % [guns, mags, ",".join(bag)]

static func recipe_name(r: int) -> String:
	return {10: "Giáp nặng", 11: "Balo lớn hơn", 15: "Áo chống độc"}[r] if made(r) < 0 else title(made(r))

## Công thức tạo ra vật phẩm i, -1 nếu không chế tạo được.
static func recipe_of(i: int) -> int:
	for r in recipes():
		if made(r) == i and ammo_of(i) < 0:
			return r
	return -1

## Rã một món thì được bao nhiêu nguyên liệu, theo thứ tự của mats().
static func scraps(i: int, chr: int) -> Array:
	var r := recipe_of(i)
	if r < 0:
		return mats().map(func(_m: int) -> int: return 0)
	var k := Tuning.SALVAGE_KENZA if chr == Skills.KENZA else Tuning.SALVAGE
	return _raw(r).slice(1).map(func(n: int) -> int: return int(n * k))

## Bán một món được bao nhiêu PC.
static func price(i: int) -> int:
	if i in [SCRAP, ELEC, CHEM, OIL, GOO]:
		return 1
	if ammo_of(i) >= 0:
		return 0
	var r := recipe_of(i)
	return int((_raw(r)[0] if r >= 0 and i != NADE else Tuning.SHOP_COST[0 if i == MEDKIT else 2]) * Tuning.SELL)
