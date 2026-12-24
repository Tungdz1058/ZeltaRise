class_name Bank
extends RefCounted
## Tiền và xưởng (GDD mục 9). Chỉ chạy trên host.
## PC: tiền riêng, thu nhập chia đều cho cả đội, có thưởng thêm theo đóng góp.
## TF: quỹ chung, chỉ chi khi đủ phiếu. Hai loại không đổi qua lại được.
enum { MEDKIT, ARMOR, NADE }
enum { GUN, GEN, MEDIC }

var tf := 0
var upg := [0, 0, 0]
var votes := [[], [], []]   # slot đã bỏ phiếu cho từng nâng cấp
var ready: Array = []       # slot đã sẵn sàng
var dirty := true
var _wait := 0.0

func step(s: Sim, dt: float) -> void:
	_wait -= dt
	if dirty and _wait <= 0.0:
		_wait = 0.2
		dirty = false
		Net.send_event(["bank", describe(s)])

func describe(s: Sim) -> Dictionary:
	var o := {}
	for p in s.ps:
		o[p.slot] = [int(p.pc), p.vest, p.nades]
	return {"tf": tf, "upg": upg.duplicate(), "votes": votes.duplicate(true), "ready": ready.duplicate(), "ps": o, "need": need(s)}

# ---------- Thu nhập ----------
## Mỗi zombie cho cả đội số tiền như nhau; đội ít người gặp ít zombie hơn nên mỗi con đáng giá hơn.
func earn(s: Sim, kind: int) -> void:
	var each: float = Tuning.PC_KILL[kind] * Tuning.PC_SHARE[clampi(s.online() - 1, 0, 3)]
	for p in s.ps:
		p.pc += each
	dirty = true

## Cuối Round: thưởng TF cho đội và PC thêm cho từng người theo đóng góp, có trần.
func round_end(s: Sim) -> void:
	var got: int = Tuning.TF_ROUND[s.round_no - 1]
	tf += got
	var list: Array = []
	for p in s.ps:
		var b := mini(Tuning.BONUS_MAX, int(p.work))
		p.work = 0.0
		p.pc += b
		list.append([p.slot, b])
	ready.clear()
	votes = [[], [], []]
	dirty = true
	Net.send_event(["bonus", got, list])

# ---------- Mua sắm, chỉ ở khu nghỉ ----------
static func cost(chr: int, item: int) -> int:
	var c: float = Tuning.SHOP_COST[item]
	return roundi(c * (Tuning.KENZA_CRAFT if chr == Skills.KENZA else 1.0))

static func full(item: int, medkits: int, vest: int, nades: int) -> bool:
	return [medkits >= Tuning.MEDKIT_MAX, vest >= Tuning.VEST_MAX, nades >= Tuning.NADE_MAX][item]

func buy(s: Sim, p: Sim.P, item: int) -> void:
	if s.phase != Sim.REST or p.state == Sim.OUT or item < 0 or item > 2:
		return
	var c := cost(p.chr, item)
	if p.pc < c or full(item, p.medkits, p.vest, p.nades):
		return
	p.pc -= c
	match item:
		MEDKIT:
			p.medkits += 1
		ARMOR:
			p.vest = Tuning.VEST_MAX
		NADE:
			p.nades += 1
	dirty = true

## Quá nửa số người đang kết nối: 1/1, 2/2, 2/3, 3/4.
static func need(s: Sim) -> int:
	return s.online() / 2 + 1

func vote(s: Sim, p: Sim.P, u: int) -> void:
	if s.phase != Sim.REST or u < 0 or u > 2 or upg[u] >= Tuning.UPG_COST[u].size():
		return
	if p.slot in votes[u]:
		votes[u].erase(p.slot)
	else:
		votes[u].append(p.slot)
	dirty = true
	var c: int = Tuning.UPG_COST[u][upg[u]]
	if votes[u].size() >= need(s) and tf >= c:
		tf -= c
		upg[u] += 1
		votes[u].clear()
		Net.send_event(["upg", u, upg[u]])

func set_ready(s: Sim, p: Sim.P) -> void:
	if s.phase == Sim.REST and not p.slot in ready:
		ready.append(p.slot)
		dirty = true
		check_ready(s)

func check_ready(s: Sim) -> void:
	for p in s.ps:
		if p.on and not p.slot in ready:
			return
	s.rest = minf(s.rest, 1.5)

func forget(slot: int) -> void:
	ready.erase(slot)
	for v: Array in votes:
		v.erase(slot)
	dirty = true

# ---------- Hiệu quả nâng cấp ----------
func gun() -> float:
	return 1.0 + Tuning.UPG_GUN * upg[GUN]

func gen_hp() -> float:
	return Tuning.GEN_HP * (1.0 + Tuning.UPG_GEN * upg[GEN])

func revive_time() -> float:
	return Tuning.REVIVE_TIME * (1.0 - Tuning.UPG_REVIVE * upg[MEDIC])

func revive_hp() -> int:
	return Tuning.REVIVE_HP + Tuning.UPG_REVIVE_HP * upg[MEDIC]
