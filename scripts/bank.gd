class_name Bank
extends RefCounted
## Tiền và xưởng (GDD mục 9). Chỉ chạy trên host.
## PC: tiền riêng, thu nhập chia đều cho cả đội, có thưởng thêm theo đóng góp.
## TF: quỹ chung, chỉ chi khi đủ phiếu. Hai loại không đổi qua lại được.
enum { MEDKIT, ARMOR, NADE }
enum { GUN, GEN, MEDIC, CHEST }

var tf := 0
var upg := [0, 0, 0, 0]
var store := Items.empty()  # kho chung
var votes := [[], [], [], []]   # slot đã bỏ phiếu cho từng nâng cấp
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
		o[p.slot] = [int(p.pc), p.vest, p.nades, p.heavy]
	return {"tf": tf, "upg": upg.duplicate(), "votes": votes.duplicate(true), "store": store.duplicate(), "ps": o, "need": need(s)}

# ---------- Thu nhập ----------
## Mỗi zombie cho cả đội số tiền như nhau; đội ít người gặp ít zombie hơn nên mỗi con đáng giá hơn.
func earn(s: Sim, kind: int) -> void:
	if s.pay_left <= 0:  # mỗi tầng chỉ trả tiền cho một số zombie, câu giờ không lời
		return
	s.pay_left -= 1
	var each: float = Tuning.PC_KILL[kind] * Tuning.DIFF_PC[s.diff] / Tuning.DIFF_COUNT[s.diff] * Tuning.PC_SHARE[clampi(s.online() - 1, 0, 3)]
	for p in s.ps:
		p.pc += each
	dirty = true

## Xong tầng: thưởng TF cho đội và PC thêm cho từng người theo đóng góp, có trần.
func round_end(s: Sim) -> void:
	var extra := Tuning.HYPE_TF * s.hype  # khán giả càng khó chiều, thưởng càng nhiều
	var got := roundi(Tuning.TF_ROUND[s.round_no - 1] * Tuning.DIFF_PC[s.diff]) + extra
	tf += got
	var list: Array = []
	for p in s.ps:
		var b := mini(Tuning.BONUS_MAX, int(p.work))
		p.score += p.work
		p.work = 0.0
		p.pc += b
		list.append([p.slot, b])
	votes = [[], [], [], []]
	dirty = true
	Net.send_event(["bonus", got, list, extra])

# ---------- Mua sắm, chỉ ở phòng nghỉ ----------
static func cost(chr: int, item: int) -> int:
	var c: float = Tuning.SHOP_COST[item]
	return roundi(c * (Tuning.KENZA_CRAFT if chr == Skills.KENZA else 1.0))

static func full(item: int, medkits: int, vest: int, nades: int, heavy := false) -> bool:
	return [medkits >= Tuning.MEDKIT_MAX, vest >= (Tuning.VEST_HEAVY if heavy else Tuning.VEST_MAX), nades >= Tuning.NADE_MAX][item]

func buy(s: Sim, p: Sim.P, item: int) -> void:
	if s.phase != Sim.REST or p.state == Sim.OUT or item < 0 or item > 2:
		return
	var c := cost(p.chr, item)
	if p.pc < c or full(item, p.medkits, p.vest, p.nades, p.heavy):
		return
	if item != ARMOR and Gear.give(p, Items.MEDKIT if item == MEDKIT else Items.NADE, 1) == 0:
		Net.send_event(["nope", p.slot, "Túi đầy"])
		return
	p.pc -= c
	if item == ARMOR:
		p.vest = mini(p.vest_max(), p.vest + Tuning.VEST_MAX)
	dirty = true

## Quá nửa số người đang kết nối: 1/1, 2/2, 2/3, 3/4.
static func need(s: Sim) -> int:
	return s.online() / 2 + 1

func vote(s: Sim, p: Sim.P, u: int) -> void:
	if s.phase != Sim.REST or u < 0 or u > 3 or upg[u] >= Tuning.UPG_COST[u].size():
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

func forget(slot: int) -> void:
	for v: Array in votes:
		v.erase(slot)
	Net.legacy.forget(slot)
	dirty = true

# ---------- Hiệu quả nâng cấp ----------
func gun() -> float:
	return (1.0 + Tuning.UPG_GUN * upg[GUN]) * (1.0 + Tuning.LAB_GUN * Net.legacy.lab[Legacy.WEAPON])

func gen_hp() -> float:
	return Tuning.GEN_HP * (1.0 + Tuning.UPG_GEN * upg[GEN])

func revive_time() -> float:
	return Tuning.REVIVE_TIME * (1.0 - Tuning.UPG_REVIVE * upg[MEDIC])

## Tự dùng Medkit: mất bao lâu và hồi bao nhiêu.
func heal_time(down := false) -> float:
	return (Tuning.SELF_TIME if down else Tuning.HEAL_TIME) * (1.0 - Tuning.UPG_REVIVE * upg[MEDIC])

func heal_hp() -> int:
	return Tuning.HEAL_HP + Tuning.UPG_REVIVE_HP * upg[MEDIC]

func revive_hp() -> int:
	return Tuning.REVIVE_HP + Tuning.UPG_REVIVE_HP * upg[MEDIC] + Tuning.LAB_REVIVE_HP * Net.legacy.lab[Legacy.SURVIVE]
