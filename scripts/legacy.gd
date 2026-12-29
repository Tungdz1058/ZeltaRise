class_name Legacy
extends RefCounted
## Tiến trình lâu dài: bản vẽ, điểm nghiên cứu (RP), nghiên cứu chung và nâng cấp nhân vật. Bản thiết kế: design/1.0-tien-trinh.md
## Host giữ bản thật và ghi ra file, tách riêng chơi một mình và chơi nhóm. Máy khách giữ một bản sao host gửi tới,
## nên phép tính máu, thể lực, giá chế tạo ở hai bên dùng chung các hàm trong file này.
enum { SHOTGUN, SMG, SNIPER, MINE, HEAVY, PACK2, PACK3, FLAMER, MAG_R, MAG_S, MAG_M, GRIP, STOCK, PRINTS }
enum { WEAPON, SURVIVE, CRAFT }                       # ba nhánh nghiên cứu
enum { HP, STAMINA, CARRY, RESCUE, FIRST, SECOND }    # sáu nâng cấp nhân vật, hai cái cuối riêng cho kỹ năng
enum { TEAM, SELF, KIT }                              # ba phần thưởng sau Boss
const GIFT := 0      # phiếu 0..2: bản vẽ súng miễn phí
const LAB := 10      # phiếu 10..12: nghiên cứu
const PRINT := 20    # phiếu 20..32: mua bản vẽ
const VERSION := 1
const PEOPLE_MAX := 40

var rp := 0
var prints := _zeros(PRINTS)
var lab := [0, 0, 0]
var gift := false          # đã chọn bản vẽ súng miễn phí
var runs := 0
var wins := 0
var haul := 0              # RP kiếm được trong lần chơi này
var secs := 0              # lần chơi vừa xong dài bao nhiêu giây
var people := {}           # mã người chơi: {name, xp, kit, skill}. Chỉ host có
var who: Array = [{}, {}, {}, {}]  # người ngồi ở từng ô
var open_all := false      # ván thử nghiệm: mở hết công thức, không nhận gì
var votes := {}
var need := 1
var offer := {}            # sau Boss: ô nào được mời gói đồ nào cho lần chơi sau
var took := {}             # và đã chọn phần thưởng nào
var solo := true
var seen: Array = []       # cảnh truyện đã xem, để lần chơi sau không chiếu lại
var stored := false        # chỉ bản đọc từ file mới được ghi lại

static func _zeros(n: int) -> Array:
	var a := []
	a.resize(n)
	a.fill(0)
	return a

static func person(nm := "") -> Dictionary:
	return {"name": nm, "xp": 0, "kit": -1, "skill": [_zeros(6), _zeros(6), _zeros(6), _zeros(6)]}

# ---------- Phép tính, host và máy khách dùng chung ----------
## Công thức r cần bản vẽ nào, -1 là không cần.
static func print_of(r: int, pack: int) -> int:
	if r >= 1 and r <= 3:
		return r - 1
	if r == 12 or r == 13:
		return FLAMER
	return MINE if r == 9 else HEAVY if r == 10 else PACK2 + pack - 1 if r == 11 and pack in [1, 2] else -1

func knows(r: int, pack: int) -> bool:
	var i := print_of(r, pack)
	return open_all or i < 0 or prints[i] > 0

func has(i: int) -> bool:
	return open_all or prints[i] > 0

func found() -> int:
	return prints.count(1)

func lv(slot: int, chr: int, k: int) -> int:
	return who[slot].skill[chr][k] if slot >= 0 and slot < 4 and not who[slot].is_empty() else 0

func max_hp(slot: int, chr: int) -> int:
	return roundi(Tuning.CHAR_HP[chr] * (1.0 + Tuning.SK_K[HP] * lv(slot, chr, HP)))

func stamina(slot: int, chr: int) -> float:
	return Tuning.CHAR_STAMINA[chr] * (1.0 + Tuning.SK_K[STAMINA] * lv(slot, chr, STAMINA))

func carry(slot: int, chr: int) -> float:
	return Tuning.CARRY_KG[chr] * (1.0 + Tuning.SK_K[CARRY] * lv(slot, chr, CARRY))

## Hệ số của hai nâng cấp riêng cho kỹ năng: k là 0 hoặc 1.
func trick(slot: int, chr: int, k: int) -> float:
	return 1.0 + Tuning.SK_OWN_K[chr][k] * lv(slot, chr, FIRST + k)

## Số điểm nâng cấp có được từ xp kinh nghiệm.
static func points(xp: int) -> int:
	var n := 0
	for c: int in Tuning.XP_COST:
		xp -= c
		if xp < 0:
			break
		n += 1
	return n

## Còn thiếu bao nhiêu kinh nghiệm để có điểm tiếp theo, 0 là đã tối đa.
static func to_next(xp: int) -> int:
	for c: int in Tuning.XP_COST:
		xp -= c
		if xp < 0:
			return -xp
	return 0

func spare(slot: int, chr: int) -> int:
	return points(who[slot].xp) - who[slot].skill[chr].reduce(func(a: int, b: int) -> int: return a + b, 0) if not who[slot].is_empty() else 0

## Lá phiếu này tốn bao nhiêu RP, -1 là không bầu được.
func price(k: int) -> int:
	if k >= GIFT and k < GIFT + 3:
		return 0 if not gift and prints[k] == 0 else -1
	if k >= LAB and k < LAB + 3:
		return Tuning.LAB_COST[lab[k - LAB]] if lab[k - LAB] < Tuning.LAB_COST.size() else -1
	if k >= PRINT and k < PRINT + PRINTS:
		return Tuning.PRINT_COST[k - PRINT] if prints[k - PRINT] == 0 else -1
	return -1

# ---------- Kiếm được. Chỉ host gọi ----------
func add_rp(n: int, why: String) -> void:
	if open_all or n <= 0:
		return
	rp += n
	haul += n
	Net.send_event(["rp", n, why])
	push()
	save()

func add_xp(s: Sim, n: int) -> void:
	if open_all:
		return
	for p in s.ps:
		if not who[p.slot].is_empty():
			who[p.slot].xp += n
	push()
	save()

func see(list: Array) -> void:
	for k: String in list:
		if not k in seen and (Tale.NAMES.has(k) or k in Tale.ONCE):
			seen.append(k)
	save()

func learn(i: int, slot := -1) -> void:
	if open_all or prints[i] > 0:
		return
	prints[i] = 1
	votes.erase(PRINT + i)
	Net.send_event(["print", i, slot])
	push()
	save()

## Két ở mỗi tầng giữ những bản vẽ nhất định, nên phải đi sâu mới có đủ.
func crack(floor_no: int, slot: int) -> void:
	if open_all:
		Net.send_event(["rp", 0, "Két trống: đang chơi thử nghiệm"])
		return
	for i: int in Tuning.SAFE_POOL[floor_no - 1]:
		if prints[i] == 0:
			return learn(i, slot)
	add_rp(Tuning.RP_SPARE, "Két: bản vẽ đã có")

## Tinh anh rơi mẫu vật, đôi khi là một bản vẽ còn thiếu.
func sample(slot: int, is_print: bool) -> void:
	var left := range(PRINTS).filter(func(i: int) -> bool: return prints[i] == 0 and (i != FLAMER or Items.reg == 1))  # khu vực 1 chưa dùng được súng phun lửa
	if is_print and left.size() > 0:
		return learn(left.pick_random(), slot)
	add_rp(Tuning.RP_SAMPLE, "Mẫu vật")

func floor_done(s: Sim) -> void:
	var k: float = Tuning.LEGACY_DIFF[s.diff]
	add_rp(roundi(Tuning.RP_FLOOR[s.round_no - 1] * k), "Xong %s" % Tuning.spot(s.round_no).to_lower())
	add_xp(s, roundi(Tuning.XP_FLOOR[s.round_no - 1] * k))

# ---------- Trước và sau một lần chơi ----------
## Chơi mới: ai chưa chọn phần thưởng thì nhận kinh nghiệm.
func new_run() -> void:
	for slot: int in took:
		if took[slot] < 0:
			_give(slot, SELF)
	took = {}
	offer = {}
	haul = 0
	runs += 1
	save()

func win(s: Sim) -> void:
	secs = int(s.clock_s)
	if open_all:
		return push()
	wins += 1
	floor_done(s)
	add_rp(mini(Tuning.TF_RP_MAX, int(s.bank.tf / Tuning.TF_PER_RP)), "Đổi %d TF còn lại" % s.bank.tf)
	s.bank.tf = 0
	for p in s.ps:
		offer[p.slot] = randi() % Tuning.KITS.size()
		took[p.slot] = -1
	push()
	save()

func pick(s: Sim, slot: int, k: int) -> void:
	if s.phase != Sim.WIN or took.get(slot, 0) >= 0 or k < TEAM or k > KIT:
		return
	_give(slot, k)
	push()
	save()

func _give(slot: int, k: int) -> void:
	took[slot] = k
	match k:
		TEAM:
			add_rp(Tuning.REWARD_RP[clampi(offer.size() - 1, 0, 3)], "Phần thưởng sau Boss")
		SELF:
			if not who[slot].is_empty():
				who[slot].xp += Tuning.REWARD_XP
		KIT:
			if not who[slot].is_empty():
				who[slot].kit = offer[slot]

## Gói đồ đã chọn sau Boss, dùng một lần khi bắt đầu lần chơi mới.
func open_kit(p: Sim.P) -> void:
	var kit: int = who[p.slot].kit
	if kit < 0:
		return
	who[p.slot].kit = -1
	match kit:
		0:
			p.pc += Tuning.KIT_PC
		1:
			p.vest = Tuning.VEST_MAX
			Gear.give(p, Items.NADE, 2)
		2:
			for k in Items.mats().size():
				Gear.give(p, Items.mats()[k], Tuning.KIT_MATS[mini(k, 2)])
	save()

# ---------- Phòng nghỉ ----------
func seat(slot: int, id: String, nm: String) -> void:
	if not people.has(id):
		if people.size() >= PEOPLE_MAX:  # bỏ người ít kinh nghiệm nhất, để file không phình mãi
			var least: String = people.keys().reduce(func(a: String, b: String) -> String: return a if people[a].xp <= people[b].xp else b)
			people.erase(least)
		people[id] = person(nm)
	people[id].name = nm
	who[slot] = people[id]

func vote(s: Sim, p: Sim.P, k: int) -> void:
	var c := price(k)
	if s.phase != Sim.REST or open_all or c < 0:
		return
	if k < LAB:  # chỉ bầu được một khẩu
		for g in 3:
			if g != k and votes.has(g):
				votes[g].erase(p.slot)
	var v: Array = votes.get_or_add(k, [])
	if p.slot in v:
		v.erase(p.slot)
	else:
		v.append(p.slot)
	if v.size() >= Bank.need(s) and rp >= c:
		_buy(k, c)
	need = Bank.need(s)
	push()

func _buy(k: int, c: int) -> void:
	votes.erase(k)
	rp -= c
	if k < LAB:
		gift = true
		for g in 3:
			votes.erase(g)
		learn(k)
	elif k < PRINT:
		lab[k - LAB] += 1
		Net.send_event(["lab", k - LAB, lab[k - LAB]])
	else:
		learn(k - PRINT)
	save()

## Thang máy chạy mà phiếu chọn súng còn chia đều: lấy khẩu nhiều phiếu nhất, để không ai kẹt mãi.
func settle() -> void:
	if gift or open_all:
		return
	var best := -1
	for g in 3:
		if votes.has(g) and votes[g].size() > 0 and (best < 0 or votes[g].size() > votes[best].size()):
			best = g
	if best >= 0:
		_buy(best, 0)
		push()

func forget(slot: int) -> void:
	for v: Array in votes.values():
		v.erase(slot)

## Cộng một điểm vào nâng cấp k, hoặc k = -1 để lấy lại hết điểm của nhân vật này.
func train(s: Sim, p: Sim.P, k: int) -> void:
	if s.phase != Sim.REST or k < -1 or k > SECOND or who[p.slot].is_empty():
		return
	var mine: Array = who[p.slot].skill[p.chr]
	if k < 0:
		mine.fill(0)
	elif mine[k] < Tuning.SK_MAX and spare(p.slot, p.chr) > 0:
		mine[k] += 1
	else:
		return
	var full := p.hp >= p.max_hp
	p.max_hp = max_hp(p.slot, p.chr)
	p.hp = p.max_hp if full else mini(p.hp, p.max_hp)
	push()
	save()

# ---------- Gửi cho máy khách ----------
func view() -> Dictionary:
	var ps := {}
	for i in 4:
		if not who[i].is_empty():
			ps[i] = {"name": "", "xp": who[i].xp, "kit": who[i].kit, "skill": who[i].skill.duplicate(true)}
	return {"rp": rp, "prints": prints.duplicate(), "lab": lab.duplicate(), "gift": gift, "open": open_all, "votes": votes.duplicate(true), "need": need, "ps": ps, "haul": haul, "secs": secs, "offer": offer.duplicate(), "took": took.duplicate()}

func mirror(d: Dictionary) -> void:
	rp = d.rp
	prints = d.prints
	lab = d.lab
	gift = d.gift
	open_all = d.open
	votes = d.votes
	need = d.need
	haul = d.haul
	secs = d.secs
	offer = d.offer
	took = d.took
	for i in 4:
		who[i] = d.ps.get(i, {})

func push() -> void:
	Net.send_event(["legacy", view()])

# ---------- File ----------
static func path(alone: bool) -> String:
	return "user://progress_%s%s.json" % ["solo" if alone else "team", Dev.a.get("profile", "")]

func save() -> void:
	if not stored or not Net.saving:
		return
	var o := {"v": VERSION, "rp": rp, "prints": prints, "lab": lab, "gift": gift, "runs": runs, "wins": wins, "haul": haul, "seen2": seen, "people": people}
	if not SaveGame.put(path(solo), o, true):
		Net.event.emit(["nosave"])

## Đọc tiến trình. File chính hỏng thì dùng bản sao dự phòng, không có gì thì bắt đầu mới.
static func open(alone: bool) -> Legacy:
	var l := Legacy.new()
	l.solo = alone
	l.stored = true
	for f: String in [path(alone), path(alone) + ".bak"]:
		var d := SaveGame.parse(f)
		if d.get("v") is float and d.get("people") is Dictionary:
			l._take(d)
			break
	if Dev.has("prints"):  # đo độ khó với đủ công thức
		l.prints.fill(1)
	return l

func _take(d: Dictionary) -> void:
	rp = SaveGame._int(d, "rp", 0, 99999, 0)
	runs = SaveGame._int(d, "runs", 0, 99999, 0)
	wins = SaveGame._int(d, "wins", 0, 99999, 0)
	haul = SaveGame._int(d, "haul", 0, 99999, 0)
	gift = d.get("gift") == true
	if d.get("seen2") is Array:  # "seen" là của kịch bản cũ ở bản 1.1.0: truyện đã viết lại nên chiếu lại từ đầu
		seen = d.seen2.filter(func(k: Variant) -> bool: return k is String and (Tale.NAMES.has(k) or k in Tale.ONCE))
	prints = _ints(d.get("prints"), PRINTS, 1)
	lab = _ints(d.get("lab"), 3, Tuning.LAB_COST.size())
	for id: Variant in d.people:
		var x: Variant = d.people[id]
		if not x is Dictionary or people.size() >= PEOPLE_MAX:
			continue
		var p := person(Net.clean_name(str(x.get("name", ""))))
		p.xp = SaveGame._int(x, "xp", 0, 99999, 0)
		p.kit = SaveGame._int(x, "kit", -1, Tuning.KITS.size() - 1, -1)
		if x.get("skill") is Array and x.skill.size() == 4:
			for c in 4:
				var sk := _ints(x.skill[c], 6, Tuning.SK_MAX)
				if sk.reduce(func(a: int, b: int) -> int: return a + b, 0) <= points(p.xp):
					p.skill[c] = sk
		people[str(id).left(24)] = p

static func _ints(x: Variant, n: int, top: int) -> Array:
	var o := _zeros(n)
	if x is Array and (x.size() == n or n == PRINTS and x.size() in [7, 8]):  # trước bản 1.2 có 7 bản vẽ, trước bản 1.3 có 8
		for i in x.size():
			o[i] = clampi(int(x[i]), 0, top) if x[i] is float else 0
	return o

static func wipe(alone: bool) -> void:
	for f: String in [path(alone), path(alone) + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

## Một dòng tóm tắt cho menu và phòng chờ.
func brief() -> String:
	return "%d/%d bản vẽ, %d RP" % [found(), PRINTS, rp] + (", thắng Boss %d lần" % wins if wins > 0 else "")
