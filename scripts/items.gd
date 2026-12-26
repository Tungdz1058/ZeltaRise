class_name Items
## Vật phẩm, túi đồ và kho chung. Chỉ có phép tính, không giữ trạng thái, nên host và máy khách dùng chung.
## Túi là mảng đếm 15 số, theo thứ tự mã vật phẩm bên dưới. Súng trong túi là súng dự phòng, không tính 2 khẩu đang mang.
enum { SCRAP, ELEC, CHEM, AMMO, MEDKIT = 7, NADE = 8, SPIKE = 9, MINE = 10, GUN = 11, COUNT = 15 }
enum { STORE, TAKE, BREAK, SELL, TOSS, HOLD_A, HOLD_B, UNHOLD, GIVE = 10 }  # thao tác trong bảng túi đồ
enum { RIFLE, SHOTGUN, SMG, SNIPER }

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
static func fan(g: int, ang: float) -> Array[float]:
	var o: Array[float] = []
	var n: int = Tuning.G_PELLETS[g]
	if n == 1:
		return [ang]
	for i in n:
		o.append(ang + ((i + 0.5) / n * 2.0 - 1.0 + sin(ang * 977.0 + i * 2.4) * 0.1) * Tuning.G_SPREAD[g])
	return o

## Một người mang tối đa bao nhiêu món loại i.
static func limit(i: int) -> int:
	if i >= GUN:
		return 1
	if i >= AMMO and i < MEDKIT:
		return Tuning.G_RESERVE[i - AMMO]
	return {MEDKIT: Tuning.MEDKIT_MAX, NADE: Tuning.NADE_MAX, SPIKE: Tuning.TRAP_MAX, MINE: Tuning.TRAP_MAX}.get(i, 9999)

static func weight(bag: Array, guns: Array, heavy: bool, vest: int) -> float:
	var kg := 0.0
	for i in COUNT:
		kg += bag[i] * Tuning.WEIGHT[i]
	for g: int in guns:
		if g >= 0:
			kg += Tuning.WEIGHT[GUN + g]
	return kg + (Tuning.VEST_KG[1 if heavy else 0] if vest > 0 else 0.0)

## Bậc tải: 0 nhẹ, 1 hơi nặng, 2 nặng, 3 quá tải.
static func burden(kg: float, most: float) -> int:
	var k := kg / most
	return 0 if k < Tuning.LOAD_AT[0] else 1 if k < Tuning.LOAD_AT[1] else 2 if k <= Tuning.LOAD_AT[2] else 3

## Công thức r: 0-3 súng, 4-7 đạn, 8 bẫy gai, 9 mìn, 10 giáp nặng, 11 balo cấp tiếp theo.
static func cost(r: int, chr: int, pack: int) -> Array:
	var c: Array = (Tuning.PACK_COST[mini(pack, 2)] if r == 11 else Tuning.RECIPES[r]).duplicate()
	if chr == Skills.KENZA:
		for i in 4:
			c[i] = ceili(c[i] * Tuning.KENZA_CRAFT)
	var lab: int = Net.legacy.lab[Legacy.CRAFT]
	if lab > 0:
		for i in 4:
			c[i] = roundi(c[i] * (1.0 - Tuning.LAB_CRAFT * lab))
	return c

## Một dòng để dò lỗi lệch túi giữa host và máy khách.
static func brief(guns: Array, mags: Array, bag: Array) -> String:
	return "%s%s:%s" % [guns, mags, ",".join(bag)]

static func recipe_name(r: int) -> String:
	return "Giáp nặng" if r == 10 else "Balo lớn hơn" if r == 11 else Tuning.ITEMS[r + (GUN if r < 4 else AMMO - 4 if r < 8 else SPIKE - 8)]

## Công thức tạo ra vật phẩm i, -1 nếu không chế tạo được.
static func recipe_of(i: int) -> int:
	return i - GUN if i >= GUN else 8 if i == SPIKE else 9 if i == MINE else -1

## Rã một món thì được bao nhiêu nguyên liệu.
static func scraps(i: int, chr: int) -> Array:
	var r := recipe_of(i)
	if r < 0:
		return [0, 0, 0]
	var k := Tuning.SALVAGE_KENZA if chr == Skills.KENZA else Tuning.SALVAGE
	return [int(Tuning.RECIPES[r][1] * k), int(Tuning.RECIPES[r][2] * k), int(Tuning.RECIPES[r][3] * k)]

## Bán một món được bao nhiêu PC.
static func price(i: int) -> int:
	if i < AMMO:
		return 1
	if i < MEDKIT:
		return 0
	var r := recipe_of(i)
	return int((Tuning.RECIPES[r][0] if r >= 0 else Tuning.SHOP_COST[0 if i == MEDKIT else 2]) * Tuning.SELL)
