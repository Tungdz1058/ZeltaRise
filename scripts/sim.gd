class_name Sim
extends RefCounted
## Luật chơi. Chỉ chạy trên máy host; mọi kết quả (máu, chết, nhặt đồ) do host quyết định.
enum { NORMAL, DOWNED, OUT }
enum { PLAY, CLEAR, REST, WIPE, WIN, LOST }  # CLEAR: xong tầng, chờ lên thang máy. LOST: máy phát điện bị phá
enum { WALK, WINDUP, RECOVER, RISE }
const F_ROLL := 1
const F_USE := 2
const F_MOVE := 4
const F_SHOOT := 8
const F_RELOAD := 16
const F_HEAL := 32    # đang giữ phím dùng Medkit cho mình
const F_SIT := 128     # đang ngồi
const F_AIR := 256     # đang nhảy, chân đã rời đất đủ cao
const F_DUTY := 64     # đang làm nhiệm vụ, do host đặt
const CELL := 16.0
const D_MAT := 7       # đồ rơi 7, 8, 9: đống nguyên liệu
const D_CRATE := 10    # thùng đồ, phải bấm phím mới mở
const D_DOC := 11      # tài liệu nghiên cứu
const D_SAFE := 12     # két khóa, phải giữ phím
const D_PRINT := 13    # bản vẽ tinh anh rơi
const D_SAMPLE := 14   # mẫu vật tinh anh rơi
const D_KINDS := 16    # số khung trong items.png, ô cuối là đống chất nhầy
const L_SAFE := 1      # các bit của looted, mỗi tầng dịch thêm 1: két, tài liệu, mẫu vật
const L_DOC := 16
const L_SAMPLE := 256

class P:
	var slot := 0
	var id := ""          # nhận ra người chơi trong file lưu
	var name := ""
	var core := false     # giữ Phoenix Core
	var pc := 0.0
	var vest := 0         # áo giáp
	var heavy := false    # áo đang mặc là giáp nặng
	var suit := false     # mặc áo chống độc
	var tox := 0.0        # thanh nhiễm độc, 0 tới 1
	var sick := 0.0       # đang ngấm nhanh cỡ nào, để máy khách tô màn hình
	var bag := Items.empty()
	var pack := 0         # cấp balo
	var guns := [Items.RIFLE, -1]
	var mags := [Tuning.MAG, 0]
	var gi := 0           # đang cầm khẩu nào
	var gv := 0           # tăng khi host đổi súng, để bỏ số đạn cũ máy khách gửi
	var loads := 0        # đã tính bao nhiêu lần nạp đạn
	var stir := true      # túi vừa thay đổi, cần gửi
	var full_t := 0       # lần cuối báo túi đầy
	var nades: int:
		get: return bag[Items.NADE]
		set(v):
			bag[Items.NADE] = v
			stir = true
	var work := 0.0       # điểm đóng góp trong tầng
	var score := 0.0      # tổng đóng góp cả lần chơi
	var on := true
	var pos := Vector2.ZERO
	var aim := 0.0
	var flags := 0
	var state := NORMAL
	var chr := 0
	var rig := 0
	var hp := 100
	var max_hp := 100
	# Kỹ năng
	var cd := 0.0         # hồi chiêu (Fort, Renna) hoặc nạp thiết bị (Kenza)
	var charges := 0
	var rage := 0.0
	var rage_idle := 0.0
	var boost := 0.0      # đang bùng nổ
	var after := 0.0      # đang chịu hậu quả
	var guard := 0.0
	var guard_cd := 0.0
	var reflex_cd := 0.0
	var medkits: int:
		get: return bag[Items.MEDKIT]
		set(v):
			bag[Items.MEDKIT] = v
			stir = true
	var bleed := 0.0
	var times_down := 0
	var prog := 0.0       # tiến độ được cứu, hoặc tiến độ dùng Medkit khi còn đứng
	var healed := false   # vừa hồi máu xong, phải nhả phím mới dùng tiếp Medkit khác
	var grace := 0.0
	var jolt := 0.0       # vừa trúng đòn: ngắt sơ cứu
	var epoch := 0        # tăng mỗi lần host dời vị trí, để bỏ gói vị trí cũ
	var mag: int:         # của khẩu đang cầm
		get: return mags[gi]
		set(v): mags[gi] = v
	var reserve: int:
		get: return bag[Items.ammo(guns[gi])]
		set(v):
			bag[Items.ammo(guns[gi])] = v
			stir = true
	var heat := 0.0
	var kills := 0
	var saves := 0
	var pin: Z            # đang bị Kẻ Vồ đè
	var taps := 0         # đã bấm bao nhiêu lần để thoát
	var carry := false    # đang mang linh kiện
	var hook: Elite       # đang bị Kẻ Bọc Giáp móc xích
	var web := 0.0        # đang dính tơ hoặc còn miễn nhiễm
	var duty := 0.0       # vừa làm nhiệm vụ: zombie sẽ nhắm tới
	var steady := -9999   # lần cuối được thưởng giữ áp suất
	var lost := 0         # tổng máu và giáp đã mất ở tầng này, để đo độ khó
	var shocked := -9999      # lần cuối bấm ở hộp điện
	var going := Vector2.ZERO # vận tốc trung bình gần đây, để tinh anh đón đầu
	var was := Vector2.ZERO
	var packs := 0            # đã chế mấy gói đạn ở phòng nghỉ này
	var fit := [0, 0, 0, 0, 0] # phụ kiện đã lắp vào từng loại súng, xem Items.P_*
	var stress := 0.0         # Áp lực, 0 tới 100. Xem Nerve
	var calm := 9.0           # bao lâu chưa mất máu
	var top := 0.0            # đã ở mức 100 bao lâu
	var pressed := 0          # bao nhiêu zombie đang vây sát
	var gash := 0.0           # còn chảy máu bao lâu
	var bind := 0.0           # băng được tới đâu

	func vest_max() -> int:
		return Tuning.VEST_HEAVY if heavy else Tuning.VEST_MAX

class Z:
	var id := 0
	var pos := Vector2.ZERO
	var dir := Vector2.ZERO
	var knock := Vector2.ZERO
	var hp := 60
	var speed := 50.0
	var state := RISE
	var t := 0.6
	var kind := 0
	var left := false
	var foe: P
	var lure: G           # mồi hoặc máy phát điện đang nhắm tới
	var siege := false    # ưu tiên đánh máy phát điện
	var at: G             # thiết bị đang đánh
	var stun := 0.0
	var slow := 0.0
	var prick := 0.0      # đang dẫm bẫy gai
	var haste := 0.0      # được Kẻ Bọc Giáp thúc
	var cool := 1.5       # chờ tới lần phun hoặc vồ tiếp theo
	var leap := Vector2.ZERO
	var prey: P           # người đang bị đè
	var held := 0.0
	var rut := Vector2.INF  # đứng quanh một chỗ từ lúc nào, để gỡ con bị kẹt trong góc
	var rut_t := 0.0
	var ruts := 0
	var free := false     # zombie quấy nhiễu: hạ không được tiền và nguyên liệu
	var burn := 0.0       # khu vực 2: còn cháy bao lâu
	var bare := false     # Kẻ Nhầy đã bị đốt hết lớp nhầy
	var hid := false      # Kẻ Vùi Bùn đang nằm dưới bùn
	var mad := 0.0        # nghe Kẻ Tru: nhanh và dữ hơn

class B:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var life := Tuning.BULLET_LIFE
	var slot := 0
	var dmg := Tuning.BULLET_DMG
	var gun := 0
	var pierce := 1
	var struck: Array[Z] = []
	var burnt: Array[Elite] = []
	var h := Tuning.EYE      # độ cao hiện tại, mét
	var rise := 0.0          # đi 1 mét ngang thì lên hay xuống bao nhiêu
	var part := 1            # trúng đầu 0, thân 1, chân 2

## Khiên của Fort và thiết bị của Kenza.
class G:
	var id := 0
	var kind := 0         # 0 khiên, 1 kẹp, 2 mồi, 3 xung, 4 bẫy gai, 5 mìn
	var pos := Vector2.ZERO
	var ang := 0.0
	var slot := 0
	var hp := 1.0
	var hp_max := 1.0
	var t := 0.0          # thời gian đã tồn tại
	var life := 1.0
	var fired := false
	var count := 0
	var next_at := 0.0    # lần phóng tiếp theo của bẫy xung
	var a := Vector2.ZERO # hai đầu khiên
	var b := Vector2.ZERO
	var flow := PackedInt32Array()

var arena: Arena
var ps: Array[P] = []
var zs: Array[Z] = []
var bs: Array[B] = []
var gs: Array[G] = []
var booms: Array = []        # vụ nổ chờ: [thời gian, vị trí, người gây ra, có phải lựu đạn]
var boss: Brute
var elites: Array[Elite] = []
var spits: Array = []        # axit đang bay: [thời gian, vị trí, nhắm vào máy phát điện]
var acid: Array = []         # vũng axit và vệt lửa: [thời gian còn lại, vị trí, là lửa]
var rush: Array[Vector2] = []  # đàn dồn từ một hướng: mỗi phần tử là cửa của một con
var job: Mission
var reg := 0                 # khu vực: 0 nhà máy, 1 đầm lầy
var haz: Hazard              # khu vực 2: khí độc, lửa, thùng dầu, bùn
var diff := 0
var surge := 0               # zombie của đàn đang kéo tới, ra nhanh và không theo giới hạn thường
var pay_left := 0            # còn bao nhiêu zombie được trả tiền ở tầng này
var _surge_t := 0.0
var _worker: P               # người đang làm nhiệm vụ được zombie chú ý nhất
var _work_flow := PackedInt32Array()
var _acid_t := 0.0
var bank := Bank.new()
var drops := {}              # id: [loại, vị trí]; 0 = đạn, 1 = medkit, 2 = Phoenix Core, 3 = lựu đạn, 4 = áo giáp, 5 = linh kiện, 6 = thẻ thang máy, 7 tới 9 = nguyên liệu, 10 = thùng đồ
var tale := Tale.new()       # cảnh truyện đang chiếu, lúc đó trận đấu đứng yên
var voice := Voice.new()     # ai nói gì lúc nào trong trận
var nerve := Nerve.new()     # Áp lực và Tự tin
var hype := 0                # khán giả đã đòi thêm quái mấy lần ở tầng này
var spice := 0               # mấy con tiếp theo của đàn chắc chắn là quái đặc biệt
var _gash_t := 0.0
var loot_left := 0           # zombie còn rơi được mấy đống nguyên liệu ở tầng này
var phase := PLAY
var round_no := 1
var to_spawn := 0
var breath := 0.0            # vừa dọn xong đàn lớn: còn được nghỉ bao lâu
var _horde := 0             # đàn đang đánh đã có bao nhiêu con
var alive_cap := 0
var rest := 0.0              # LOST: còn bao lâu thì về phòng nghỉ
var lift_t := 0.0            # mọi người đã đứng trong thang máy bao lâu
var _told_lift := false
var riding := false          # thang máy đang chạy, sắp dựng tầng mới
var fresh := false           # vừa qua tầng: phòng nghỉ sắp tới còn quà chưa đặt
var switches: Array[float] = []  # tầng 1: tiến độ từng cầu dao, 1 là đã bật
var hold := 0.0              # tầng phòng thủ: còn phải giữ bao nhiêu giây
var gen := G.new()           # máy phát điện
var gen_on := false
var core_given := false
var looted := 0              # tầng nào đã lấy két, tài liệu, mẫu vật: thua phòng thủ rồi chơi lại thì không lấy thêm được
var safe_k := 0.0            # két đã mở tới đâu
var clock_s := 0.0           # đã chơi bao nhiêu giây
var check := {}              # hiện trạng lúc bước vào phòng nghỉ, cũng là nội dung file lưu
var session := 0
var step_ms := 0.0           # thời gian tính toán mỗi bước, để theo dõi hiệu năng
var _next := 1
var _tick := 0
var _spawn_t := 0.0
var _supply_t := 0.0
var _flow := PackedInt32Array()
var _hash := {}

static var _session_seq := 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(arena):
		arena.free()  # Arena là Node nên phải tự giải phóng khi bỏ tầng cũ

## from: hiện trạng để vào chơi, rỗng là chơi mới. go: vào thẳng tầng `next`, không thì ở phòng nghỉ trước nó.
## keep: hiện trạng để quay về khi thua phòng thủ, mặc định là `from`.
func setup(roster: Array, from := {}, go := false, keep := {}) -> void:
	_session_seq = (_session_seq + 1) % 250
	session = _session_seq
	var next: int = from.get("next", 1)
	round_no = next if go else next - 1
	reg = Tuning.reg(next)
	Items.reg = reg
	arena = Arena.new(next if go else reg * Arena.REST2)
	check = from
	gen.kind = -1
	gen.pos = arena.gen_at
	gen.hp_max = Tuning.GEN_HP
	gen.hp = gen.hp_max
	if arena.has_gen:
		gen.flow = arena.flow([arena.gen_at])
	core_given = from.get("core_given", false)
	diff = clampi(from.get("diff", Net.elected()), 0, 2)
	looted = from.get("looted", 0)
	clock_s = from.get("time", 0)
	Net.legacy.open_all = from.get("sandbox", Net.open_all)
	Net.legacy.votes = {}
	Net.legacy.need = 1
	bank.tf = from.get("tf", 0)
	bank.upg = from.get("upg", [0, 0, 0, 0]).duplicate()
	bank.store = from.get("store", Items.empty()).duplicate()
	for i in 4:
		if not roster[i].is_empty():
			_add_player(i, roster[i].peer != 0, roster[i])
	Net.legacy.need = Bank.need(self)
	if not keep.is_empty():
		check = keep
	if go:
		_begin_round(next)
		if Net.tales:  # Mister V mở tầng, trận đứng yên cho tới khi đọc xong
			var first := Tale.opening(next, true)
			tale.start([first if _unseen(first) else Tale.opening(next, false)], 0, true)
		voice.enter(self)
		return
	phase = REST
	for d: Array in from.get("drops", []):
		_place(d[0], Vector2(d[1], d[2]))
	if from.get("fresh", false):
		_place(1, arena.supply)
		if round_no - reg * Tuning.ROUNDS == Tuning.CORE_AFTER and not core_given:
			core_given = true
			_place(2, arena.supply + Vector2(0, 40))
		for i in Tuning.DIFF_GIFT[diff]:
			_place([3, 4][(round_no + i) % 2], arena.supply + Vector2(-34 + i * 68, 0))
	_checkpoint(next)
	if Net.tales:
		tale.start(Tale.for_rest(round_no, tale_flags(), Net.legacy.seen, Settings.v.replay, reg), tale_flags(), true)
	voice.enter(self)

func _unseen(scene: String) -> bool:
	return Settings.v.replay or not scene in Net.legacy.seen

## Điều kiện của các câu trong cảnh truyện: đã nhặt tài liệu tầng nào, Bucker có vừa được cứu không.
func tale_flags() -> int:
	var f := Tale.BUCKER if voice.bucker_saved else 0
	for k in 4:
		if looted & L_DOC << k:
			f |= 1 << k
	for k in 4:
		if reg == 1 and "D%d" % (k + 1) in Net.legacy.seen:
			f |= Tale.OLD  # đã đọc ít nhất một tài liệu ở khu vực 1
	return f

## Đặt đồ sẵn trong phòng nghỉ, trước khi máy khách dựng hình.
func _place(kind: int, at: Vector2) -> void:
	if arena.is_solid(at.x, at.y):  # file lưu của bản cũ có vị trí theo bản đồ khác
		at = arena.supply + Vector2(0, 40 if kind == 2 else 0)
	_next += 1
	drops[_next] = [kind, at]

func _add_player(s: int, on: bool, r: Dictionary) -> P:
	var p := P.new()
	p.chr = r.char
	p.rig = r.get("rig", 0)
	p.id = r.get("id", "slot%d" % s)
	p.name = r.get("name", "")
	Net.legacy.seat(s, p.id, p.name)
	p.max_hp = Net.legacy.max_hp(s, p.chr)
	p.hp = p.max_hp
	p.charges = Tuning.RIG_CHARGES if p.chr == Skills.KENZA else 0
	p.slot = s
	p.on = on
	p.pos = arena.starts[s]
	p.was = p.pos
	p.epoch = (session * 37) % 256  # gói vị trí gửi từ tầng trước sẽ bị bỏ qua
	p.pc = Dev.num("pc", Tuning.START_PC)
	_kit(p)
	if not check.get("players", []).any(func(d: Dictionary) -> bool: return d.id == p.id):
		Net.legacy.open_kit(p)
	for d: Dictionary in check.get("players", []):
		if d.id == p.id:
			p.hp = clampi(d.hp, Tuning.RETURN_HP, p.max_hp)  # ai đang gục thì đứng dậy
			p.bag = d.bag.duplicate()
			p.pack = d.pack
			p.heavy = d.heavy
			p.suit = d.get("suit") == true
			p.guns = d.guns.duplicate()
			p.mags = d.mags.duplicate()
			p.fit = d.get("fit", p.fit).duplicate()
			p.gi = 0 if p.guns[0] >= 0 else 1
			p.kills = d.kills
			p.saves = d.saves
			p.times_down = d.downs
			p.score = d.get("score", 0)
			p.core = d.core
			p.pc = d.get("pc", 0)
			p.vest = d.get("vest", 0)
	bank.dirty = true
	ps.append(p)
	return p

## Hành trang lúc mới vào trận.
func _kit(p: P) -> void:
	p.bag[Items.MEDKIT] = Tuning.MEDKIT_START
	p.bag[Items.AMMO] = Tuning.G_RESERVE[0]
	for k in Items.mats().size():
		p.bag[Items.mats()[k]] = int(Dev.num("mats", (Tuning.START_MATS2 if reg else Tuning.START_MATS)[k]))
	if Dev.has("gun"):  # đo riêng từng khẩu
		var g := int(Dev.num("gun"))
		p.guns[0] = g
		p.mags[0] = Tuning.G_MAG[g]
		p.bag[Items.AMMO] = 0
		p.bag[Items.ammo(g)] = Tuning.G_RESERVE[g]
	if Dev.has("gun2"):
		var g := int(Dev.num("gun2"))
		p.guns[1] = g
		p.mags[1] = Tuning.G_MAG[g]
		p.bag[Items.ammo(g)] = ceili(Tuning.G_RESERVE[g] * Tuning.REFILL)

## Hiện trạng của mọi người, để dựng tầng `next` hoặc phòng nghỉ trước nó.
func snapshot_for(next: int) -> Dictionary:
	var o := {"next": next, "core_given": core_given, "players": [], "drops": [], "tf": bank.tf, "upg": bank.upg.duplicate(), "store": bank.store.duplicate(), "fresh": fresh, "diff": diff, "looted": looted, "sandbox": Net.legacy.open_all, "time": int(clock_s)}
	for p in ps:
		o.players.append({"id": p.id, "name": p.name, "hp": p.hp, "bag": p.bag.duplicate(), "pack": p.pack, "heavy": p.heavy, "suit": p.suit, "guns": p.guns.duplicate(), "mags": p.mags.duplicate(), "fit": p.fit.duplicate(),
			"kills": p.kills, "saves": p.saves, "downs": p.times_down, "score": int(p.score), "core": p.core, "pc": int(p.pc), "vest": p.vest})
	for d: Dictionary in check.get("players", []):  # người trong file lưu nhưng chưa vào phòng
		if not ps.any(func(p: P) -> bool: return p.id == d.id):
			o.players.append(d)
	if phase == REST:
		for d: Array in drops.values():
			o.drops.append([d[0], d[1].x, d[1].y])
	return o

func _checkpoint(next: int) -> void:
	check = snapshot_for(next)
	Net.save_progress(check)

## Yêu cầu từ người chơi: mua, bỏ phiếu, ném lựu đạn, mini game, cần cẩu.
func act(slot: int, a: Array) -> void:
	var p := get_p(slot)
	if p == null or a.is_empty():
		return
	if a.size() == 2 and a[0] in ["next", "skip"] and a[1] is int:
		tale.act(self, p, a[0], a[1])
	elif tale.on() or job is Mire and job.show_t > 0.0:
		return
	elif a[0] == "ride":
		if job is Mire:
			job.ride(self, p)
	elif a[0] == "fire":
		if job is Mire:
			job.fire(self, p)
	elif a[0] == "press":
		_steady(p)
	elif a[0] == "struggle":
		_struggle(p)
	elif a[0] == "grab":
		_grab(p)
	elif a[0] == "stamp":
		if job:
			job.button(self, p)
	elif a.size() == 2 and a[0] == "fit" and a[1] is bool:
		if job:
			job.fit(self, p, a[1])
	elif a[0] == "wires":
		if job:
			job.wire_open(self, p)
	elif a.size() == 2 and a[0] == "wire" and a[1] is bool:
		if job:
			job.wire(self, p, a[1])
	elif a.size() == 2 and a[0] == "code" and a[1] is int:
		if job:
			job.try_code(self, p, a[1])
	elif a.size() == 2 and a[0] in ["puzzle", "crank"] and a[1] is bool:
		if job is Marsh:
			job.puzzle(self, p, a[0] == "crank", a[1])
	elif a[0] == "locker":
		if job is Marsh:
			job.open_locker(self, p)
	elif a[0] == "crane":
		if boss and _by(p, Arena.LEVER) >= 0:
			boss.pull(self, p)
	elif a.size() == 2 and a[0] == "needle" and a[1] is bool:
		if boss and _by(p, Arena.POWER) >= 0:
			boss.needle(self, p, a[1])
	elif a[0] == "open":
		Gear.open(self, p)
	elif a.size() == 3 and a[1] is int and a[2] is int:
		if a[0] == "item":
			Gear.act(self, p, a[1], a[2])
		elif a[0] == "part":
			Gear.attach(self, p, a[1], a[2])
		elif a[0] == "load":
			Gear.loaded(p, a[1], a[2])
	elif a.size() == 3 and a[0] == "trap" and a[1] is int and a[2] is Vector2:
		Gear.place(self, p, a[1], a[2])
	elif a.size() == 2 and a[1] is int:
		if a[0] == "craft":
			Gear.craft(self, p, a[1])
		elif a[0] == "buy":
			bank.buy(self, p, a[1])
		elif a[0] == "vote":
			bank.vote(self, p, a[1])
		elif a[0] == "study":
			Net.legacy.vote(self, p, a[1])
		elif a[0] == "train":
			Net.legacy.train(self, p, a[1])
		elif a[0] == "reward":
			Net.legacy.pick(self, p.slot, a[1])
	elif a.size() == 3 and a[0] == "nade" and a[1] is Vector2 and a[2] is Vector2:
		_throw(p, a[1], a[2])

func _throw(p: P, from: Vector2, to: Vector2) -> void:
	if p.nades <= 0 or p.state != NORMAL or p.pin or phase > REST or not from.is_finite() or not to.is_finite() or from.distance_to(p.pos) > 60.0:
		return
	p.nades -= 1
	bank.dirty = true
	to = from + (to - from).limit_length(Tuning.NADE_RANGE)
	var time := 0.35 + from.distance_to(to) / 420.0
	booms.append([time, to, p.slot, true, reg == 1])
	Net.send_event(["nade", from, to, time])

## Đồ dùng loại `kind` nằm trong tầm tay người chơi: số thứ tự, hoặc -1.
func _by(p: P, kind: int) -> int:
	if p.state != NORMAL or not p.on or phase != PLAY or p.pin:
		return -1
	var at := arena.spots_of(kind)
	for i in at.size():
		if at[i].distance_to(p.pos) < Tuning.USE_RANGE + 8.0:  # nới một chút vì vị trí tới trễ
			return i
	return -1

## Hệ số số lượng zombie: theo số người và độ khó.
func crowd() -> float:
	return by_team(Tuning.PLAYER_FACTOR) * Tuning.DIFF_COUNT[diff]

## Đông tới mức này thì đàn sau phải chờ, để các đàn nối nhau chứ không đè lên nhau.
func room() -> int:
	return mini(Tuning.MAX_Z, maxi(Tuning.HORDE_MIN, roundi(alive_cap * Tuning.HORDE_CAP)))

## Chặn việc gửi dồn dập kết quả mini game.
func tap_ok(p: P) -> bool:
	if _tick - p.shocked < int(Tuning.NEEDLE_WAIT * 0.7 * 60):
		return false
	p.shocked = _tick
	return true

## Nhặt linh kiện, hoặc đặt xuống nếu đang mang.
func _grab(p: P) -> void:
	if phase != PLAY or p.state != NORMAL or p.pin or job == null or job is Mire and job.lift(self, p):
		return
	if p.carry:
		_toss(p)
		return
	for id: int in drops:
		if drops[id][0] == 5 and drops[id][1].distance_to(p.pos) < Tuning.USE_RANGE + 6.0:
			drops.erase(id)
			job.carried(self, p)
			Net.send_event(["take", id, p.slot, 5])
			return

## Ném linh kiện về hướng ngắm. Đồng đội đứng gần chỗ rơi thì bắt luôn.
func _toss(p: P) -> void:
	p.carry = false
	var at := p.pos
	for i in 14:
		at = arena.slide(at, Vector2.from_angle(p.aim) * Tuning.TOSS / 14.0, 4.0)
	var best: P = null
	for q in ps:
		if q != p and q.on and q.state == NORMAL and not q.pin and not q.carry and q.pos.distance_to(at) < Tuning.TOSS_CATCH \
				and (best == null or q.pos.distance_to(at) < best.pos.distance_to(at)):
			best = q
	Net.send_event(["toss", p.pos, best.pos if best else at, p.slot, best.slot if best else -1])
	if best:
		best.carry = true
		best.duty = 0.4
	elif round_no == 8:  # thùng dầu ném xuống đất thì nằm đó chờ bắn
		haz.add_prop(Hazard.BARREL, at, Tuning.BARREL_HP * 0.5).once = true
	else:
		drop(5, at)

func _struggle(p: P) -> void:
	if p.hook:
		p.hook.struggle(self)
	elif p.pin:
		p.taps += 1
		if p.taps >= by_team(Tuning.PIN_TAPS):
			_release(p.pin, true)

## Kẻ Vồ buông người đang bị đè.
func _release(z: Z, stunned: bool) -> void:
	var p := z.prey
	z.prey = null
	z.leap = Vector2.ZERO
	z.cool = Tuning.LEAP_CD
	if stunned:
		z.stun = 1.3
	if p:
		p.pin = null
		p.grace = maxf(p.grace, 0.7)
		Net.send_event(["free", p.slot])

func spawn_elite(siege := false, red := false) -> Elite:
	var all := _open_gates().duplicate()
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _to_player(a) > _to_player(b))
	var at0: Vector2 = all[mini(elites.size(), all.size() - 1)]  # tới từ cửa xa nhất, để kịp chuẩn bị
	if siege:   # nó đi chậm, nên khi phá máy thì ra từ cửa gần máy, chỉ tránh ngay cạnh người chơi
		all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(arena.gen_at) < b.distance_to(arena.gen_at))
		var ok := all.filter(func(g: Vector2) -> bool: return _to_player(g) > 110.0)
		at0 = ok[mini(elites.size(), ok.size() - 1)] if ok.size() > 0 else at0
	var e := Reviver.new(self, at0) if reg else Elite.new(self, at0)
	e.siege = siege
	if red:
		e.make_red(self)
	elites.append(e)
	var mid := Arena.GEN + Vector2(0, 62) if siege else arena.supply
	for i in maxi(2, online()):  # máu nó dày, nên phải có đạn mà bắn
		var at := mid + Vector2((i - (maxi(2, online()) - 1) * 0.5) * 20.0, 0)
		drop(0, mid if arena.is_solid(at.x, at.y) else at)
	Net.send_event(["elite", e.id, e.pos, red])
	return e

func _to_player(at: Vector2) -> float:
	var d := 9999.0
	for p in ps:
		if p.on and p.state == NORMAL:
			d = minf(d, p.pos.distance_to(at))
	return d

func elite_down(e: Elite) -> void:
	elites.erase(e)
	Net.send_event(["edead", e.id, e.pos])
	for p in ps:
		p.pc += Tuning.ELITE_PC * Tuning.DIFF_PC[diff]
	bank.dirty = true
	for i in Tuning.LOOT_ELITE:
		var at := e.pos + Vector2.from_angle(TAU * i / Tuning.LOOT_ELITE + 0.4) * 18.0
		drop(Gear.pick(), e.pos if arena.is_solid(at.x, at.y) else at)
	if phase == PLAY and not looted & L_SAMPLE << _bit() and not Net.legacy.open_all:
		_loot_mark(L_SAMPLE)
		drop(D_PRINT if randf() < Tuning.SAMPLE_PRINT and Net.legacy.found() < Legacy.PRINTS else D_SAMPLE, e.pos)
	if job:
		job.elite_dead(self, e.pos)

## Mỗi khu vực có bốn tầng có đồ để lấy, nên dùng chung bốn bit.
func _bit() -> int:
	return (round_no - 1) % Tuning.ROUNDS

## Ghi nhớ đã lấy, kể cả trong hiện trạng để quay về khi thua phòng thủ.
func _loot_mark(bit: int) -> void:
	looted |= bit << _bit()
	check.looted = check.get("looted", 0) | looted
	Net.save_progress(check)

## Mở két: đứng yên giữ phím dùng. Tiến độ còn nguyên khi bỏ dở, và mở được cả lúc đang đánh lẫn lúc chờ thang máy.
func _crack(dt: float) -> void:
	if safe_k >= 1.0:
		return
	for id: int in drops:
		if drops[id][0] != D_SAFE:
			continue
		for p in ps:
			if not p.on or p.state != NORMAL or p.pin or p.carry or p.jolt > 0.0 or not p.flags & F_USE or p.flags & (F_MOVE | F_ROLL) \
					or drops[id][1].distance_to(p.pos) > Tuning.USE_RANGE + 8.0:
				continue
			p.duty = 0.4
			safe_k = minf(1.0, safe_k + dt / by_team(Tuning.SAFE_TIME))
			if job and phase == PLAY:
				job.nag(self, "safe", 0, safe_k, drops[id][1])
			if _tick % 10 == 0:
				Net.send_fx(["safe", safe_k])
			if safe_k >= 1.0:
				p.work += Tuning.WORK_SWITCH
				drops.erase(id)
				_loot_mark(L_SAFE)
				Net.send_event(["opened", id, p.slot])
				Net.legacy.crack(round_no, p.slot)
			return
		return

func _drop_elites() -> void:
	for p in ps:
		p.hook = null
	elites.clear()

## Quét sạch zombie khi xong nhiệm vụ.
func sweep(at: Vector2) -> void:
	for z in zs:
		if z.prey:
			_release(z, false)
	zs.clear()
	booms.clear()
	spits.clear()
	acid.clear()
	surge = 0
	rush.clear()
	if haz:
		haz.wipe(self)
	_drop_elites()
	Net.send_event(["sweep", at])

## Giữ áp suất đủ lâu ở vùng xanh: máy phát điện được thưởng một khoản máu.
func _steady(p: P) -> void:
	if not defending() or p.state != NORMAL or arena.gen_dist(p.pos) > 2.8 or _tick - p.steady < int(Tuning.PRESS_GOAL * 0.8 * 60):
		return
	p.steady = _tick
	var add := minf(gen.hp_max - gen.hp, Tuning.PRESS_BONUS)
	gen.hp += add
	p.work += add * Tuning.WORK_FIX
	Net.send_event(["steady", p.slot])

func defending() -> bool:
	return phase == PLAY and Tuning.DEFEND[round_no - 1]

func get_p(s: int) -> P:
	for p in ps:
		if p.slot == s:
			return p
	return null

func online() -> int:
	var n := 0
	for p in ps:
		if p.on:
			n += 1
	return n

func set_connected(s: int, on: bool) -> void:
	var p := get_p(s)
	if p == null:
		p = _add_player(s, on, Net.roster[s])
	p.on = on
	p.prog = 0.0
	p.flags = 0
	p.grace = 2.5
	if on:
		p.epoch = (p.epoch + 1) % 256
	else:
		if p.pin:
			_release(p.pin, false)
		if p.hook:
			p.hook.let_go(self, 0.6)
		bank.forget(s)
		_check_wipe()
	Net.legacy.need = Bank.need(self)
	Net.legacy.push()

func full_state(s: int) -> Dictionary:
	var p := get_p(s)
	var d: Array = []
	for id: int in drops:
		d.append([id, drops[id][0], drops[id][1]])
	var gl: Array = []
	for g in gs:
		gl.append(Skills.describe(g))
	var bags := {}
	for q in ps:
		bags[q.slot] = Gear.describe(q)
	return {"tale": tale.view(), "told": voice.said.keys(), "legacy": Net.legacy.view(), "safe": safe_k, "bank": bank.describe(self), "bags": bags, "gi": p.gi, "gadgets": gl, "floor": arena.floor_no, "diff": diff, "code": job.code if job else 0, "open": job != null and job.opened, "belt": arena.belt_dir, "session": session, "phase": phase, "round": round_no, "drops": d, "stats": stats(),
		"pos": p.pos, "epoch": p.epoch, "reg": reg, "haz": haz.view() if haz else {}, "rush_job": job.extra() if job else {}}

func toll() -> String:
	return " ".join(ps.map(func(p: P) -> String: return "%s:%d/%d" % [Tuning.CHARS[p.chr], p.lost, p.times_down]))

func stats() -> Array:
	var o: Array = []
	for p in ps:
		o.append([p.slot, p.kills, p.saves, p.times_down, int(p.score + p.work)])
	return o

# ---------- Nhận từ người chơi ----------
static func pack_state(p: Vector2, aim: float, flags: int, epoch: int, mags: Array, gi: int, gv: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(10)
	b.encode_u16(0, int(clampf(p.x, 0, 4000) * 16))
	b.encode_u16(2, int(clampf(p.y, 0, 4000) * 16))
	b[4] = int(fposmod(aim, TAU) / TAU * 256.0) & 255
	b[5] = flags & 255
	b[6] = epoch
	b[7] = mags[0]
	b[8] = mags[1]
	b[9] = gi | (gv & 63) << 1 | (128 if flags & F_AIR else 0)
	return b

func player_state(s: int, b: PackedByteArray) -> void:
	var p := get_p(s)
	if p == null or b.size() != 10 or b[6] != p.epoch or p.state == OUT:
		return
	var to := Vector2(b.decode_u16(0), b.decode_u16(2)) / 16.0
	if not arena.is_solid(to.x, to.y) and not p.pin:
		p.pos = to
	p.aim = b[4] / 256.0 * TAU
	p.flags = b[5] | (F_AIR if b[9] & 128 else 0)
	if b[9] >> 1 & 63 == p.gv & 63:
		for k in 2:
			if p.guns[k] >= 0:
				p.mags[k] = mini(b[7 + k], Items.mag(p.guns[k], p.fit))
		if p.guns[b[9] & 1] >= 0:
			p.gi = b[9] & 1

## g: loại súng, vì gói đổi súng có thể tới sau phát bắn.
func shoot(s: int, from: Vector2, ang: float, g := -1, rise := NAN, high := Tuning.EYE) -> void:
	var p := get_p(s)
	if p == null or p.state != NORMAL or p.pin or p.carry and not free_hands() or p.heat > Tuning.HEAT_MAX or from.distance_to(p.pos) > 60.0:
		return
	if not g in p.guns or g < 0:
		g = p.guns[p.gi]
	var mad := p.chr == Skills.BUCKER and p.boost > 0.0
	p.heat += Tuning.G_DELAY[g] * (Tuning.RAGE_FIRE if mad else 1.0)
	var n := 0
	for a in Items.fan(g, ang):
		var b := B.new()
		b.rise = clampf(rise, -6.0, 6.0) + Items.lift(g, ang, n) if not is_nan(rise) else 0.0
		n += 1
		b.slot = s
		b.gun = g
		b.pos = from
		b.h = high - arena.sink(from) if not is_nan(rise) else 0.85
		b.vel = Vector2.from_angle(a) * Tuning.G_SPEED[g]
		b.life = Tuning.G_LIFE[g]
		b.pierce = Tuning.G_PIERCE[g]
		b.dmg = int(int(Tuning.G_DMG[g] * (Tuning.RAGE_DMG if mad else 1.0)) * bank.gun())
		bs.append(b)
	Net.send_fx(["shot", s, from, ang, g, 0.0 if is_nan(rise) else rise], Net.roster[s].get("peer", 0))

## Chơi một mình ở phòng 4: đèn lọc đeo bên hông nên vẫn bắn được.
func free_hands() -> bool:
	return round_no == 9 and online() == 1

# ---------- Mỗi bước 1/60 giây ----------
func step(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_tick += 1
	if Dev.has("stress") and zs.size() < int(Dev.num("stress")):
		_spawn_at_gate()
	if riding:
		return
	if tale.on():
		tale.step(self, dt)
		if _tick % 3 == 0 and not Net.solo:
			_send()
		return
	if job is Mire and job.show_t > 0.0 and phase == PLAY:   # The Mireborn đang chuyển giai đoạn: cả trận đứng yên
		job.show(self, dt)
		if _tick % 3 == 0 and not Net.solo:
			_send()
		return
	voice.step(self, dt)
	nerve.step(self, dt)
	if phase <= CLEAR:
		clock_s += dt
	if phase <= REST:
		_players(dt)
		_bullets(dt)
		_zombies(dt)
		Skills.step(self, dt)
		if boss:
			boss.step(self, dt)
		bank.step(self, dt)
		if phase == PLAY:
			for e: Elite in elites.duplicate():
				e.step(self, dt)
			_acid(dt)
		if haz:
			haz.step(self, dt)
		_blasts(dt)
		_pickups()
		_resupply(dt)
		_rounds(dt)
		Gear.step(self)
	elif phase == LOST and rest > 0.0:
		rest -= dt
		if rest <= 0.0:
			riding = true
			Net.start_game.call_deferred(again())
	if _tick % 3 == 0 and not Net.solo:
		_send()
	step_ms = lerpf(step_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)

func _players(dt: float) -> void:
	for p in ps:
		p.heat = maxf(0.0, p.heat - dt)
		p.grace = maxf(0.0, p.grace - dt)
		p.jolt = maxf(0.0, p.jolt - dt)
		p.duty = maxf(0.0, p.duty - dt)
		p.web = maxf(0.0, p.web - dt)
		p.going = p.going.lerp(((p.pos - p.was) / dt).limit_length(130.0), 0.1)
		p.was = p.pos
	_gashes(dt)
	for p in ps:
		if p.state == NORMAL and p.on:
			_mend(p, dt)
		if p.state == OUT and p.on and job is Mire:
			_drag_up(p, dt)
		if p.state != DOWNED or not p.on:
			continue
		var by := _rescuer(p)
		if by:
			p.prog += dt / (bank.heal_time(true) if by == p else bank.revive_time()) / (1.0 - Tuning.SK_K[Legacy.RESCUE] * Net.legacy.lv(by.slot, by.chr, Legacy.RESCUE))
			if p.prog >= 1.0:
				if by == p:
					by.medkits -= 1
				else:
					by.saves += 1
					by.work += Tuning.WORK_SAVE
				p.state = NORMAL
				p.hp = bank.revive_hp()
				p.tox = minf(p.tox, 0.4)
				p.prog = 0.0
				p.grace = 1.5
				Net.send_event(["revive", p.slot, by.slot])
			continue
		p.prog = 0.0
		p.bleed -= dt * (Tuning.TOX_DOWN if p.tox >= 1.0 else 1.0)
		if p.bleed <= 0.0 and p.core:
			_phoenix(p)
		elif p.bleed <= 0.0:
			p.state = OUT
			Net.send_event(["out", p.slot])
			_check_wipe()

## Trận The Mireborn rất dài nên người đã bị loại vẫn nằm tại chỗ: đồng đội tốn 1 Medkit và 8 giây để kéo dậy.
func _drag_up(p: P, dt: float) -> void:
	for q in ps:
		if q == p or not q.on or q.state != NORMAL or q.medkits < 1 or q.jolt > 0.0 or not q.flags & F_USE or q.flags & (F_MOVE | F_ROLL) or q.pos.distance_to(p.pos) >= Tuning.REVIVE_RANGE:
			continue
		var d := _nearest_down(q)
		if d and d.pos.distance_to(q.pos) < Tuning.REVIVE_RANGE:   # người còn đang chờ cứu thì cứu trước
			continue
		p.prog += dt / Tuning.MB_SAVE / (1.0 - Tuning.SK_K[Legacy.RESCUE] * Net.legacy.lv(q.slot, q.chr, Legacy.RESCUE))
		if p.prog >= 1.0:
			q.medkits -= 1
			q.saves += 1
			q.work += Tuning.WORK_SAVE * 1.5
			bank.dirty = true
			p.state = NORMAL
			p.hp = bank.revive_hp()
			p.tox = 0.0
			p.prog = 0.0
			p.grace = 1.5
			Net.send_event(["revive", p.slot, q.slot])
		return
	p.prog = 0.0

## Vết cắn của Kẻ Xé Thịt: chảy máu cho tới khi hết giờ hoặc được băng. Đứng yên giữ phím dùng, đồng đội băng giúp thì nhanh gấp đôi.
func _gashes(dt: float) -> void:
	_gash_t += dt
	var drip := _gash_t >= 0.5
	if drip:
		_gash_t = 0.0
	for p in ps:
		if p.gash <= 0.0 or p.state != NORMAL or not p.on or phase > CLEAR:
			continue
		var by: P = null
		for q in ps:
			if q.on and q.state == NORMAL and q.jolt <= 0.0 and not q.pin and q.flags & F_USE and not q.flags & (F_MOVE | F_ROLL) and q.pos.distance_to(p.pos) < Tuning.REVIVE_RANGE and (by == null or by == p):
				by = q
		if by:
			p.bind += dt * (1.0 if by == p else 2.0) / Tuning.BIND_TIME
			if p.bind >= 1.0:
				p.gash = 0.0
				p.bind = 0.0
				if by != p:
					by.work += Tuning.WORK_SAVE * 0.3
				Net.send_event(["bound", p.slot, by.slot])
				continue
		else:
			p.bind = 0.0
		p.gash -= dt
		if drip:
			poison(p, Tuning.GASH_DMG)

## Giữ phím dùng Medkit để tự hồi máu. Trúng đòn thì khựng lại, lăn hoặc nhả phím thì phải làm lại từ đầu, chưa xong thì chưa mất Medkit.
func _mend(p: P, dt: float) -> void:
	if not p.flags & F_HEAL:
		p.healed = false
	if not p.flags & F_HEAL or p.healed or p.flags & F_ROLL or p.pin or p.hook or p.medkits == 0 or p.hp >= p.max_hp and p.tox < 0.35 and p.gash <= 0.0:
		p.prog = 0.0
		return
	if p.jolt > 0.0:
		return
	p.prog += dt / bank.heal_time()
	if p.prog >= 1.0:
		p.prog = 0.0
		p.healed = true
		p.medkits -= 1
		bank.dirty = true
		var was := p.hp
		p.hp = mini(p.max_hp, p.hp + bank.heal_hp())
		p.tox = 0.0
		p.gash = 0.0
		Net.send_event(["mend", p.slot, p.hp - was])

func _phoenix(p: P) -> void:
	p.core = false
	p.state = NORMAL
	p.hp = roundi(p.max_hp * Tuning.CORE_HP)
	p.tox = 0.0
	p.prog = 0.0
	p.grace = Tuning.CORE_GRACE
	for d: Dictionary in check.get("players", []):  # đã dùng là mất, kể cả khi chơi lại tầng
		d.core = false
	if check.has("drops"):
		check.drops = check.drops.filter(func(d: Array) -> bool: return d[0] != 2)
	Net.save_progress(check)
	Net.send_event(["phoenix", p.slot])

## Đứng yên cạnh máy phát điện và giữ phím cứu để sửa.
func _repair(dt: float) -> void:
	for p in ps:
		if p.on and p.state == NORMAL and p.jolt <= 0.0 and p.flags & F_USE and not p.flags & (F_MOVE | F_ROLL) \
				and arena.gen_dist(p.pos) < 2.4:
			var d := _nearest_down(p)
			if d == null or d.pos.distance_to(p.pos) >= Tuning.REVIVE_RANGE:
				var add: float = Tuning.FIX_RATE * dt * by_team(Tuning.FIX_K) * (Tuning.FIX_KENZA if p.chr == Skills.KENZA else 1.0)
				if online() >= Tuning.PRESS_FROM:  # máy người chơi chỉ báo "đang sửa" khi kim áp suất ở vùng xanh
					add *= Tuning.PRESS_FIX
				if gen.hp < gen.hp_max:
					p.work += add * Tuning.WORK_FIX
				gen.hp = minf(gen.hp_max, gen.hp + add)
				return  # mỗi lúc chỉ một người sửa được

## Hệ số theo số người đang chơi.
func by_team(a: Array) -> float:
	return a[clampi(online() - 1, 0, 3)]

func _rescuer(d: P) -> P:
	if online() == 1:  # chơi một mình: tự dùng Medkit
		return d if d.medkits > 0 and d.flags & F_USE else null
	for p in ps:
		if p != d and p.on and p.state == NORMAL and p.jolt <= 0.0 \
				and p.flags & F_USE and not p.flags & (F_MOVE | F_ROLL) and p.pos.distance_to(d.pos) < Tuning.REVIVE_RANGE:
			if _nearest_down(p) == d:
				return p
	return null

func _nearest_down(p: P) -> P:
	var best: P = null
	var bd := 1e9
	for q in ps:
		if q != p and q.on and q.state == DOWNED:
			var d := q.pos.distance_squared_to(p.pos)
			if d < bd:
				bd = d
				best = q
	return best

## --why: ghi ai mất bao nhiêu máu vì đâu, để cân bằng.
func _why(p: P, dmg: int) -> void:
	var st := get_stack()
	Dev.say("why %d %d %s" % [p.slot, dmg, "%s:%d" % [st[2].function, st[2].line] if st.size() > 2 else "?"])

func _hurt(p: P, dmg: int) -> void:
	if Dev.has("god") or phase != PLAY or p.state != NORMAL or not p.on or p.grace > 0.0:
		return
	if p.flags & F_ROLL:
		Skills.dodged(p)
		return
	dmg = maxi(1, roundi(dmg * Skills.taken(p) * (Tuning.CARRY_TAKEN if p.carry else 1.0) * Tuning.DIFF_DMG[diff] * (1.0 - Tuning.LAB_TAKEN * Net.legacy.lab[Legacy.SURVIVE])))
	p.lost += dmg
	if Dev.has("why"):
		_why(p, dmg)
	if p.vest > 0:
		var soak := mini(p.vest, dmg)
		p.vest -= soak
		dmg -= soak
		bank.dirty = true
	p.hp -= dmg
	nerve.hurt(p, dmg)
	p.grace = Tuning.HURT_GRACE
	p.jolt = 0.5
	if p.hp > 0:
		Skills.wounded(p)
		Net.send_event(["hurt", p.slot])
		return
	_fall(p)

## Độc ngấm vào máu: không giáp nào đỡ được, không làm khựng tay.
func poison(p: P, dmg: int) -> void:
	if Dev.has("god") or phase != PLAY or p.state != NORMAL or not p.on:
		return
	p.lost += dmg
	if Dev.has("why"):
		_why(p, dmg)
	p.hp -= dmg
	nerve.hurt(p, dmg)
	if p.hp <= 0:
		_fall(p)

func _fall(p: P) -> void:
	p.hp = 0
	p.gash = 0.0
	p.bind = 0.0
	p.state = DOWNED
	if p.hook:
		p.hook.let_go(self, 0.6)
	if p.pin:
		_release(p.pin, false)
	if job:
		job.drop_part(self, p)
	p.bleed = Tuning.BLEED[mini(p.times_down, Tuning.BLEED.size() - 1)]
	p.times_down += 1
	p.prog = 0.0
	Net.send_event(["down", p.slot])
	_check_wipe()

func _check_wipe() -> void:
	if phase != PLAY:
		return
	var alone := online() == 1
	for p in ps:
		if p.on and (p.state == NORMAL or (alone and p.state == DOWNED and p.medkits > 0)):
			return
	for p in ps:
		if p.on and p.state == DOWNED and p.core:
			_phoenix(p)
			return
	phase = WIPE
	Net.legacy.secs = int(clock_s)
	Net.legacy.push()
	Net.keep_votes(diff)
	Net.send_event(["phase", phase, round_no, stats()])

## Thua tầng này thì về phòng nghỉ trước nó: đồ và tiền như lúc bước vào tầng, đầy máu, ai cũng có ít nhất 1 Medkit.
## Những gì kiếm được trong lượt thua không còn, trừ bản vẽ, tài liệu và mẫu vật đã ghi vào tiến trình.
func again() -> Dictionary:
	var o: Dictionary = check.duplicate(true) if check.has("players") else snapshot_for(round_no)
	o.next = round_no
	for d: Dictionary in o.players:
		d.hp = 999
		d.bag[Items.MEDKIT] = maxi(1, d.bag[Items.MEDKIT])
	return o

func _bullets(dt: float) -> void:
	var keep: Array[B] = []
	for b in bs:
		b.life -= dt
		var gone := b.life <= 0.0
		var leap := b.vel.length() * dt
		var cuts := maxi(2, ceili(leap / 5.0))      # đạn nhanh thì chia nhỏ quãng bay để không nhảy qua zombie
		for k in cuts:
			if gone:
				break
			b.pos += b.vel * dt / cuts
			b.h += b.rise * leap / cuts / 16.0
			if b.h < -1.0 or b.h > 14.0 or arena.tall(b.pos.x, b.pos.y) > b.h:
				gone = true
				break
			if haz and haz.shot(self, b):
				gone = true
				break
			if boss and b.h < 5.0 and boss.touch(b.pos):
				gone = true
				Net.send_fx(["bhit", b.pos, b.vel.angle(), boss.open <= 0.0])
				if boss.open > 0.0:
					Skills.rage(get_p(b.slot), Tuning.RAGE_HIT)
				boss.hit(self, _power(b) * Tuning.G_ARMOR[b.gun])
				break
			for e: Elite in elites:
				if b.h < 3.0 and e.touch(b.pos) and not e in b.burnt:
					gone = b.gun != Items.FLAME
					b.burnt.append(e)
					if not gone:
						e.scorch(self)
					var back := e.from_back(b.vel.angle())
					Net.send_fx(["ehit", e.id, b.pos, b.vel.angle(), back])
					if back:
						Skills.rage(get_p(b.slot), Tuning.RAGE_HIT)
					e.hit(self, _power(b) * Tuning.G_ARMOR[b.gun] * (1.0 if back else Tuning.ELITE_FRONT))
					break
			for e: Elite in elites:
				if not gone and e.prey and e.prey.slot != b.slot and e.cut(self, b.pos, _power(b)):
					gone = true
			if gone:
				break
			for z in _near(b.pos):
				if z.hp > 0 and not z.hid and z.pos.distance_squared_to(b.pos) < (190.0 if b.gun == Items.FLAME else Tuning.Z_WIDE[z.kind]) and not z in b.struck and (b.gun == Items.FLAME or _level(z, b)):
					b.pierce -= 1
					b.struck.append(z)
					gone = b.pierce <= 0
					_hit(z, b)
					b.dmg = int(b.dmg * Tuning.G_FADE[b.gun])
					break
		if not gone:
			keep.append(b)
	bs = keep

## Sát thương của viên đạn ở chỗ nó đang bay. Shotgun càng xa càng yếu.
## Đạn bay ngang tầm con này không, và trúng phần nào.
func _level(z: Z, b: B) -> bool:
	var top: float = Tuning.Z_TALL[z.kind] * (0.75 if z.state == RISE else 1.0)
	var h := b.h + arena.sink(z.pos)      # tính từ chân con này
	if h > top + 0.06 or h < -0.1:
		return false
	b.part = 1
	if z.kind != 4 and h > top - 0.30:
		if z.pos.distance_squared_to(b.pos) > 16.0 and b.gun != Items.SHOTGUN:   # đầu nhỏ hơn thân
			return false
		b.part = 0
	elif h < 0.72 and z.kind != 4:
		b.part = 2
	return true

func _power(b: B) -> int:
	if b.gun != Items.SHOTGUN:
		return b.dmg
	var far: float = (Tuning.G_LIFE[b.gun] - b.life) * Tuning.G_SPEED[b.gun]
	return int(b.dmg * clampf(remap(far, Tuning.FALL[0], Tuning.FALL[1], 1.0, Tuning.FALL[2]), Tuning.FALL[2], 1.0))

func _near(p: Vector2) -> Array[Z]:
	var o: Array[Z] = []
	var cx := int(p.x / CELL)
	var cy := int(p.y / CELL)
	for y in range(cy - 1, cy + 2):
		for x in range(cx - 1, cx + 2):
			var c: Variant = _hash.get(y * 4096 + x)
			if c:
				o.append_array(c)
	return o

func _hit(z: Z, b: B) -> void:
	if z.kind == 9 and z.state == WINDUP:   # trúng đạn lúc đang tru thì tắt tiếng
		z.state = RECOVER
		z.t = 1.2
		z.cool = Tuning.HOWLER_CD * 0.6
		Net.send_event(["zhush", z.id])
	z.knock = b.vel.normalized() * Tuning.KNOCKBACK * (0.4 if z.kind == 2 else 1.0) * Tuning.G_KNOCK[b.gun]
	if b.gun == Items.SHOTGUN and z.prey:  # hất Kẻ Vồ khỏi người đang bị đè
		_release(z, true)
	Skills.rage(get_p(b.slot), Tuning.RAGE_HIT)
	if b.gun == Items.FLAME:
		haz.ignite(z, b.slot)
	var dmg := int(_power(b) * (Tuning.HEAD_K[b.gun] if b.part == 0 else Tuning.LEG_K if b.part == 2 else 1.0))
	if z.kind == 7 and reg:  # chất nhầy nuốt bớt đạn, súng nào cũng như nhau
		dmg = maxi(1, roundi(dmg * (1.0 if z.bare or b.gun == Items.FLAME else Tuning.GOO_TAKEN)))
	elif z.kind == 7:
		dmg = maxi(1, dmg - Tuning.PLATE[b.gun])
	harm(z, dmg, b.slot, b.vel.angle(), b.pos, _wound(b), b.h, b.part)

## Vết thương để máy khách vẽ xác: xem Gore.
func _wound(b: B) -> int:
	match b.gun:
		Items.SHOTGUN:
			return Gore.NEAR if (Tuning.G_LIFE[b.gun] - b.life) * Tuning.G_SPEED[b.gun] < Tuning.GORE_NEAR else Gore.FAR
		Items.SNIPER:
			return Gore.SNIPE
		Items.FLAME:
			return Gore.FIRE
	return Gore.BULLET

## Mọi sát thương lên zombie đi qua đây. slot = -1 nghĩa là không ai được tính.
func harm(z: Z, dmg: int, slot: int, ang: float, at: Vector2, how := Gore.PLAIN, h := 1.1, part := 1) -> void:
	if z.hp <= 0:
		return
	if z.kind == 10 and how != Gore.FIRE and dmg < 900:   # nhựa cứng: đạn và mảnh nổ chỉ đẩy lùi, phải đốt
		Net.send_fx(["ztink", z.id, at, ang])
		return
	if z.kind == 5 and job:
		dmg = job.thief_hit(self, z, dmg)
	z.hp -= dmg
	if z.hp <= 0 and z.prey:
		_release(z, false)
	if z.hp > 0:
		Net.send_fx(["hit", z.id, at, ang, h, part])
		return
	var p := get_p(slot)
	if z.kind == 5 and job:
		job.thief_dead(self, z.pos)
	if job:
		job.slain(self, z)
	if p:
		if _worker and _worker != p and _worker.duty > 0.0 and z.pos.distance_to(_worker.pos) < Tuning.GUARD_RANGE:
			p.work += Tuning.WORK_GUARD  # thưởng người bảo vệ
		p.kills += 1
		p.work += Tuning.WORK_KILL
		Skills.rage(p, Tuning.RAGE_KILL)
		if not z.free:
			bank.earn(self, z.kind)
	Net.send_event(["kill", z.id, z.pos, ang, how, h, part])
	if z.kind == 2:
		if reg:
			haz.spores(self, z.pos)
		else:
			booms.append([Tuning.BOOM_CHAIN, z.pos, slot])
		return
	var r := randf()
	if r < Tuning.DROP_MEDKIT:
		drop(1, z.pos)
	elif r < Tuning.DROP_MEDKIT + Tuning.DROP_AMMO:
		drop(0, z.pos)
	elif p and not z.free and loot_left > 0 and randf() < by_team(Tuning.LOOT_CHANCE):
		loot_left -= 1
		drop(Gear.pick(), z.pos)

func _blasts(dt: float) -> void:
	for b: Array in booms.duplicate():
		b[0] -= dt
		if b[0] > 0.0:
			continue
		booms.erase(b)
		var at: Vector2 = b[1]
		var nade: bool = b.size() > 3 and b[3]
		Net.send_event(["boom", at])
		if boss and boss.pos.distance_to(at) < Tuning.BOOM_RADIUS + 14.0:
			boss.hit(self, Tuning.BOOM_DMG_ZOMBIE)
		for e: Elite in elites.duplicate():
			if e.pos.distance_to(at) < Tuning.BOOM_RADIUS + 8.0:
				e.hit(self, Tuning.BOOM_DMG_ZOMBIE * (1.0 if e.from_back((e.pos - at).angle()) else 0.35))
		for z in zs:
			var d := z.pos.distance_to(at)
			if d < Tuning.BOOM_RADIUS:
				z.knock = (z.pos - at).normalized() * 170.0
				harm(z, int(Tuning.BOOM_DMG_ZOMBIE * (1.0 - 0.5 * d / Tuning.BOOM_RADIUS)), b[2], (z.pos - at).angle(), z.pos, Gore.BLAST)
		for p in ps:
			if p.pos.distance_to(at) < Tuning.BOOM_RADIUS and Skills.wall(self, at, p.pos) == null:
				_hurt(p, Tuning.NADE_DMG_PLAYER if nade else Tuning.KEG_DMG if haz else Tuning.BOOM_DMG_PLAYER)
		if haz:
			haz.blast(self, at, b[2])
			if b.size() > 4 and b[4]:
				haz.flame(self, at, b[2])
		if nade:  # lựu đạn không làm hại khiên, thiết bị và máy phát điện
			continue
		for g in gs.duplicate():
			if g.pos.distance_to(at) < Tuning.BOOM_RADIUS:
				Skills.damage(self, g, Tuning.BOOM_DMG_PLAYER)
		if arena.has_gen and at.distance_to(arena.gen_at) < Tuning.BOOM_RADIUS:
			_hit_gen(Tuning.GEN_BOOM)

## Axit rơi xuống thành vũng, đứng trong đó thì mất máu.
func _acid(dt: float) -> void:
	for x: Array in spits.duplicate():
		x[0] -= dt
		if x[0] > 0.0:
			continue
		spits.erase(x)
		if x[3] == 6:
			for p in ps:
				if p.state == NORMAL and p.on and not p.flags & F_ROLL and p.pos.distance_to(x[1]) < Tuning.WEB_RADIUS:
					_hurt(p, Tuning.Z_DMG[6])
					if p.web <= 0.0:
						p.web = Tuning.WEB_TIME + by_team(Tuning.WEB_FREE)
						Net.send_event(["web", p.slot])
		elif x[2]:
			_hit_gen(Tuning.SPIT_GEN)
		elif reg:
			haz.puff(self, x[1])
		else:
			acid.append([Tuning.ACID_TIME, x[1], false])
			for p in ps:
				if p.pos.distance_to(x[1]) < Tuning.ACID_RADIUS:
					_hurt(p, Tuning.Z_DMG[3])
	_acid_t += dt
	var bite := _acid_t >= 0.5
	if bite:
		_acid_t = 0.0
	for x: Array in acid:
		x[0] -= dt
		if bite:
			for p in ps:
				if p.state == NORMAL and p.pos.distance_to(x[1]) < (Tuning.FIRE_RADIUS if x[2] else Tuning.ACID_RADIUS * 0.9):
					_hurt(p, Tuning.FIRE_DMG if x[2] else Tuning.ACID_DMG)
	acid = acid.filter(func(x: Array) -> bool: return x[0] > 0.0)

## Vệt lửa sau cú lao của Boss.
func burn(at: Vector2) -> void:
	if acid.size() < Tuning.FIRE_MAX:
		acid.append([Tuning.FIRE_TIME, at, true])
		Net.send_event(["bfire", at])

func _hit_gen(dmg: float) -> void:
	if not gen_on or phase != PLAY:
		return
	gen.hp -= dmg * by_team(Tuning.BOAT_TAKEN if reg else Tuning.GEN_TAKEN_K) * Tuning.DIFF_GEN[diff]
	if gen.hp <= 0.0:
		gen.hp = 0.0
		phase = LOST
		rest = Tuning.LOST_TIME
		Net.send_event(["phase", phase, round_no, stats()])

func drop(kind: int, at: Vector2) -> void:
	_next += 1
	drops[_next] = [kind, at]
	Net.send_event(["drop", _next, kind, at])

## Không để ai hết sạch đạn giữa tầng: thả 2 hộp đạn ở giữa sân khi có người sắp cạn.
func _resupply(dt: float) -> void:
	_supply_t -= dt
	if phase != PLAY or _supply_t > 0.0:
		return
	for p in ps:
		if p.on and p.state == NORMAL and Gear.low(p):
			for d: Array in drops.values():
				if d[0] == 0 and d[1].distance_to(arena.supply) < 30.0:
					return
			_supply_t = Tuning.SUPPLY_CD
			drop(0, arena.supply + Vector2(-14, 0))
			drop(0, arena.supply + Vector2(14, 0))
			return

func _pickups() -> void:
	if _tick % 6 != 0:
		return
	for id: int in drops.keys():
		var d: Array = drops[id]
		for p in ps:
			if p.on and p.state == NORMAL and p.pos.distance_squared_to(d[1]) < 256.0:
				var got := 0
				if d[0] in [5, D_CRATE, D_SAFE]:
					continue
				elif d[0] in [D_PRINT, D_SAMPLE, D_DOC]:
					drops.erase(id)
					Net.send_event(["found", id, d[0]])
					if d[0] == D_DOC:
						_loot_mark(L_DOC)
						Net.legacy.add_rp(Tuning.RP_DOC, "Tài liệu nghiên cứu")
					else:
						Net.legacy.sample(p.slot, d[0] == D_PRINT)
					return
				elif Items.mat_of(d[0]) >= 0:
					got = Gear.give(p, Items.mat_of(d[0]), Tuning.LOOT_PILE + (1 if randf() < Tuning.LAB_LOOT * Net.legacy.lab[Legacy.CRAFT] else 0))
					if got == 0:
						_stuffed(p)
						continue
				elif d[0] == 6:
					drops.erase(id)
					Net.send_event(["take", id, p.slot, 6])
					job.card(self)
					return
				elif d[0] == 3:
					if Gear.give(p, Items.NADE, 1) == 0:
						if p.nades < Tuning.NADE_MAX:
							_stuffed(p)
						continue
					bank.dirty = true
				elif d[0] == 4:
					if p.vest >= p.vest_max():
						continue
					p.vest = mini(p.vest_max(), p.vest + Tuning.VEST_MAX)
					bank.dirty = true
				elif d[0] == 2:
					if p.core or not p.flags & F_USE:  # phải chủ động nhận
						continue
					p.core = true
				elif d[0] == 1:
					if Gear.give(p, Items.MEDKIT, 1) == 0:
						if p.medkits < Tuning.MEDKIT_MAX:
							_stuffed(p)
						continue
				else:
					got = Gear.ammo_box(p)
					if got == 0:
						continue
				drops.erase(id)
				Net.send_event(["take", id, p.slot, d[0], got])
				break

func _stuffed(p: P) -> void:
	if _tick - p.full_t > 240:
		p.full_t = _tick
		Net.send_event(["nope", p.slot, "Túi đầy. Mở túi để vứt bớt"])

# ---------- Zombie ----------
func _zombies(dt: float) -> void:
	_hash.clear()
	var live: Array[Z] = []
	for z in zs:
		if z.hp > 0:
			live.append(z)
			var k := int(z.pos.y / CELL) * 4096 + int(z.pos.x / CELL)
			if _hash.has(k):
				_hash[k].append(z)
			else:
				var c: Array[Z] = [z]
				_hash[k] = c
	zs = live
	var foes: Array[P] = []
	var at: Array[Vector2] = []
	for p in ps:
		if p.on and p.state == NORMAL:
			foes.append(p)
			at.append(p.pos)
	if _tick % 15 == 1 or _flow.is_empty():
		_flow = arena.flow(at)
		_worker = null
		for p in foes:
			if p.duty > 0.0 and (_worker == null or p.carry or p.duty > _worker.duty):
				_worker = p
		if _worker:
			_work_flow = arena.flow([_worker.pos])
	for z in zs:
		z.stun = maxf(0.0, z.stun - dt)
		z.slow = maxf(0.0, z.slow - dt)
		z.prick = maxf(0.0, z.prick - dt)
		z.haste = maxf(0.0, z.haste - dt)
		z.mad = maxf(0.0, z.mad - dt)
		z.cool -= dt
		if z.kind == 4 and reg:
			haz.lurk(self, z, dt)
			continue
		if z.stun > 0.0:
			if z.prey:
				_release(z, false)
			z.leap = Vector2.ZERO
			_push(z, dt)
			continue
		if z.prey or z.leap != Vector2.ZERO:
			_pounce(z, dt)
			continue
		if z.t > 0.0:
			z.t -= dt
		if z.state == WALK:
			if (_tick + z.id) % 5 == 0:
				_think(z, foes)
			if (_tick + z.id) % 30 == 0:
				_unjam(z)
			_walk(z, dt)
		elif z.t <= 0.0:
			if z.state == WINDUP:
				_strike(z)
			else:
				z.state = WALK
				_think(z, foes)  # chọn lại mục tiêu sau mỗi đòn
		_push(z, dt)

## Con bị hất vào góc, không đi nổi: nhấc ra chỗ trống gần nhất, vẫn kẹt thì cho chui lên từ cửa khác.
## Không có việc này thì tầng 4 có thể còn đúng một con không ai với tới.
func _unjam(z: Z) -> void:
	if z.pos.distance_to(z.rut) > 6.0 or z.kind == 5 or z.kind == 4 and reg or z.lure or z.slow > 0.0 or z.foe == null or z.foe.pos.distance_to(z.pos) < 60.0 \
			or z.kind in [3, 6] and arena.sees(z.pos, z.foe.pos):  # hai loại bắn xa thì đứng yên là chuyện thường
		z.rut = z.pos
		z.rut_t = 0.0
		return
	z.rut_t += 0.5
	if z.rut_t < 3.0:
		return
	z.rut_t = 0.0
	z.ruts += 1
	var best := Vector2.INF
	if z.ruts < 3:
		var c := Vector2i(z.pos / Arena.T)
		for y in range(maxi(1, c.y - 3), mini(Arena.H - 1, c.y + 4)):
			for x in range(maxi(1, c.x - 3), mini(Arena.W - 1, c.x + 4)):
				var v := (Vector2(x, y) + Vector2(0.5, 0.5)) * Arena.T
				if _flow[arena.cell(v)] < 9999 and not arena.blocked(v.x, v.y, 5.0) and v.distance_to(z.pos) > 8.0 and v.distance_to(z.pos) < best.distance_to(z.pos):
					best = v
	z.pos = best if best != Vector2.INF else _open_gates().pick_random()

## Kẻ Vồ đang bay, hoặc đang đè lên một người.
func _pounce(z: Z, dt: float) -> void:
	z.held += dt
	if z.prey:
		z.pos = z.prey.pos + Vector2(0, -3)
		z.t -= dt
		if z.t <= 0.0:
			z.t = Tuning.PIN_GAP
			var p := z.prey
			p.grace = 0.0
			_hurt(p, Tuning.Z_DMG[4])
		if z.prey and z.held > Tuning.PIN_MAX:
			_release(z, true)
		return
	var next := arena.slide(z.pos, z.leap * dt, 4.0)
	var w := Skills.wall(self, z.pos, next)
	if w:
		Skills.damage(self, w, 40.0)
		z.stun = 1.0
		return
	z.pos = next
	for p in ps:
		if p.on and p.state == NORMAL and p.pin == null and p.hook == null and p.pos.distance_to(z.pos) < 13.0:
			if p.flags & F_ROLL:
				Skills.dodged(p)
				continue
			if p.grace > 0.0 or Dev.has("god"):
				continue
			z.prey = p
			z.held = 0.0
			z.t = 0.2
			p.pin = z
			p.taps = 0
			if job:
				job.drop_part(self, p)
			Net.send_event(["pin", p.slot, z.id])
			return
	if z.held > Tuning.LEAP_TIME:
		z.leap = Vector2.ZERO
		z.state = RECOVER
		z.t = Tuning.Z_RECOVER[4]

## Kẻ phun axit giữ khoảng cách, Kẻ Vồ rình tầm nhảy. Trả về true nếu đã xử lý xong bước này.
func _hunt(z: Z, dt: float) -> bool:
	if z.kind == 3 and z.lure == gen and gen_on:
		if z.pos.distance_to(gen.pos) > Tuning.SPIT_RANGE * 0.8:
			return false
		if z.cool <= 0.0:
			_wind_up(z, gen, gen.pos)
		return true
	if z.foe == null or z.lure or z.foe.state != NORMAL or not z.foe.on:
		return false
	var d := z.pos.distance_to(z.foe.pos)
	if z.kind == 3 or z.kind == 6:
		if d > Tuning.SPIT_RANGE or not arena.sees(z.pos, z.foe.pos):
			return false
		if z.cool <= 0.0:
			_wind_up(z, null, z.foe.pos)
		elif d < Tuning.SPIT_KEEP:
			z.pos = arena.slide(z.pos, (z.pos - z.foe.pos).normalized() * z.speed * 0.9 * dt + arena.push(z.pos) * dt, 4.0)
		return true
	if z.cool <= 0.0 and d > Tuning.LEAP_MIN and d < Tuning.LEAP_MAX and z.foe.pin == null and arena.sees(z.pos, z.foe.pos):
		_wind_up(z, null, z.foe.pos)
		return true
	return false

func _push(z: Z, dt: float) -> void:
	if z.knock.length_squared() > 16.0:
		z.pos = arena.slide(z.pos, z.knock * dt, 4.0)
		z.knock *= 0.84

func _walk(z: Z, dt: float) -> void:
	if z.kind == 5:
		if job:
			job.flee(self, z, dt)
		return
	if z.kind == 9:
		if _lead_pack(z, dt):
			return
	elif z.kind >= 3 and z.kind < 7 and _hunt(z, dt):
		return
	var near := 676.0 if z.kind == 2 else 196.0
	if z.lure and not _real(z.lure):
		z.lure = null
	var step := z.dir * z.speed * dt * (Tuning.SNARE_SLOW if z.slow > 0.0 else Tuning.SPIKE_SLOW if z.prick > 0.0 else 1.0) * (Tuning.HASTE if z.haste > 0.0 else 1.0) * (Tuning.MAD_K if z.mad > 0.0 else 1.0) + arena.push(z.pos) * dt
	var w := Skills.wall(self, z.pos, z.pos + step + z.dir * 6.0)
	if w:
		_wind_up(z, w, w.pos)
	elif z.lure:
		if arena.gen_dist(z.pos) < 1.5 if z.lure == gen else z.pos.distance_squared_to(z.lure.pos) < near:
			_wind_up(z, z.lure, z.lure.pos)
		else:
			z.pos = arena.slide(z.pos, step, 4.0)
	elif z.foe and z.foe.state == NORMAL and z.foe.on and z.pos.distance_squared_to(z.foe.pos) < near:
		_wind_up(z, null, z.foe.pos)
	else:
		z.pos = arena.slide(z.pos, step, 4.0)

## Kẻ Tru đứng sau đàn, bị áp sát thì lùi. Quanh nó đủ đông thì ngửa cổ tru.
func _lead_pack(z: Z, dt: float) -> bool:
	if z.foe == null or z.lure or z.foe.state != NORMAL or not z.foe.on or zs.size() < 3:  # còn trơ trọi thì nó cũng xông vào
		return false
	var d := z.pos.distance_to(z.foe.pos)
	if z.cool <= 0.0 and d < Tuning.HOWLER_FAR * 1.3 and _pack(z).size() >= Tuning.HOWLER_NEED:
		z.cool = Tuning.HOWLER_CD * Tuning.DIFF_QUICK[diff]
		_wind_up(z, null, z.foe.pos)
		Net.send_event(["zhowl", z.id, z.pos])
		return true
	if d < 24.0:
		return false
	if d < Tuning.HOWLER_NEAR:
		var was := z.pos
		z.pos = arena.slide(z.pos, (z.pos - z.foe.pos).normalized() * z.speed * dt + arena.push(z.pos) * dt, 4.0)
		z.left = z.foe.pos.x < z.pos.x
		return z.pos.distance_to(was) > z.speed * dt * 0.3   # bị dồn vào tường thì quay lại cắn
	return d < Tuning.HOWLER_FAR and arena.sees(z.pos, z.foe.pos)

func _pack(z: Z) -> Array:
	return zs.filter(func(o: Z) -> bool: return o != z and o.kind != 5 and o.kind != 9 and not o.hid and o.hp > 0 and o.pos.distance_squared_to(z.pos) < Tuning.HOWLER_R * Tuning.HOWLER_R)

func _bite(z: Z) -> int:
	return roundi(Tuning.Z_DMG[z.kind] * (Tuning.MAD_K if z.mad > 0.0 else 1.0))

func _real(g: G) -> bool:
	return gen_on if g == gen else g in gs

func _wind_up(z: Z, g: G, to: Vector2) -> void:
	z.state = WINDUP
	z.t = Tuning.Z_WINDUP[z.kind] * Tuning.DIFF_QUICK[diff]
	z.at = g
	z.left = to.x < z.pos.x
	if z.kind == 2:
		Net.send_fx(["fuse", z.id])

func _strike(z: Z) -> void:
	z.state = RECOVER
	z.t = Tuning.Z_RECOVER[z.kind] * Tuning.DIFF_QUICK[diff]
	if z.kind == 3 or z.kind == 6:
		z.cool = (Tuning.SPIT_CD if z.kind == 3 else Tuning.WEB_CD) * Tuning.DIFF_QUICK[diff]
		var to := gen.pos if z.at == gen else z.foe.pos if z.foe else z.pos
		var w := Skills.wall(self, z.pos, to)
		if w:  # khiên của Fort hứng axit
			Skills.damage(self, w, 40.0)
			to = w.pos
		var time := 0.35 + z.pos.distance_to(to) / Tuning.SPIT_SPEED
		if w == null:
			spits.append([time, to, z.at == gen, z.kind])
		Net.send_event(["spit", z.pos, to, time, w == null and z.at != gen, z.kind])
		z.at = null
		return
	if z.kind == 4 and z.foe and z.pos.distance_to(z.foe.pos) > Tuning.Z_REACH:
		z.leap = (z.foe.pos - z.pos).normalized() * Tuning.LEAP_SPEED
		z.held = 0.0
		z.cool = Tuning.LEAP_CD
		Net.send_event(["leap", z.id])
		return
	if z.kind == 2:
		z.hp = 0
		Net.send_event(["kill", z.id, z.pos, 0.0, Gore.BLAST])
		if reg:
			haz.spores(self, z.pos)
			for p in ps:
				if p.pos.distance_to(z.pos) < Tuning.SPORE_RADIUS:
					_hurt(p, Tuning.PUFF_DMG * 2)
		else:
			booms.append([0.0, z.pos, -1])
		return
	if z.kind == 9 and (z.foe == null or z.pos.distance_to(z.foe.pos) > Tuning.Z_REACH):
		var ids: Array = []
		for o: Z in _pack(z):
			o.mad = Tuning.MAD_TIME
			ids.append(o.id)
		Net.send_event(["zrally", z.pos, ids.size()])
		return
	if z.at:
		if z.at == gen:
			_hit_gen(_bite(z) * Tuning.GEN_TAKEN)
		elif z.at in gs:
			Skills.damage(self, z.at, _bite(z))
	elif z.foe and z.pos.distance_to(z.foe.pos) < Tuning.Z_REACH:
		var w := Skills.wall(self, z.pos, z.foe.pos)
		if w:
			Skills.damage(self, w, _bite(z))
		else:
			var was := z.foe.lost
			_hurt(z.foe, _bite(z))
			if z.kind == 8 and z.foe.lost > was and z.foe.state == NORMAL:
				if z.foe.gash <= 0.0:
					Net.send_event(["gash", z.foe.slot])
				z.foe.gash = Tuning.GASH_TIME
	z.at = null

func _think(z: Z, foes: Array[P]) -> void:
	z.foe = null
	z.lure = Skills.lure(self, z.pos)
	var bd := 1e9
	for p in foes:
		var d := p.pos.distance_squared_to(z.pos)
		if d < bd:
			bd = d
			z.foe = p
	var way := _flow
	# Một phần zombie bỏ người gần nhất để nhắm người làm nhiệm vụ. Kẻ Vồ thì không, vì họ không né được.
	if _worker and _worker.state == NORMAL and z.foe != _worker and z.kind != 4 and z.id * 37 % 100 < Tuning.PULL * 100.0 \
			and bd > 26.0 * 26.0 and z.pos.distance_to(_worker.pos) < Tuning.PULL_RANGE:
		z.foe = _worker
		way = _work_flow
		bd = z.pos.distance_squared_to(_worker.pos)
	if z.foe and z.foe.carry and z.kind == 4 and foes.size() > 1:
		z.foe = null
		var near := 1e9
		for p in foes:
			if not p.carry and p.pos.distance_squared_to(z.pos) < near:
				near = p.pos.distance_squared_to(z.pos)
				z.foe = p
		bd = near
	if z.lure == null and gen_on and z.siege and bd > Tuning.GEN_DISTRACT * Tuning.GEN_DISTRACT:
		z.lure = gen
	if z.foe == null and z.lure == null:
		z.dir = Vector2.ZERO
		return
	var to: Vector2
	if z.lure:
		to = z.lure.pos - z.pos if z.pos.distance_to(z.lure.pos) < 40.0 else arena.next_step(z.lure.flow, z.pos) - z.pos
	elif bd < 8100.0 and arena.sees(z.pos + Vector2(4, 0), z.foe.pos) and arena.sees(z.pos - Vector2(4, 0), z.foe.pos):
		to = z.foe.pos - z.pos
	else:
		to = arena.next_step(way, z.pos) - z.pos
	var push := Vector2.ZERO
	for o in _near(z.pos):
		if o != z:
			var v := z.pos - o.pos
			var l := v.length()
			if l < 13.0:
				push += (v / l if l > 0.1 else Vector2.from_angle(z.id)) * (13.0 - l) / 13.0
	z.dir = (to.normalized() + push * 1.3).limit_length(1.0)
	z.left = to.x < 0.0

func _pick_kind() -> int:
	var m: Array = Tuning.Z_MIX[clampi(round_no - 1, 0, Tuning.Z_MIX.size() - 1)]
	var x: float = Tuning.DIFF_SPECIAL[diff] * by_team(Tuning.SPECIAL_K)
	var n := clampi(round_no - 1, 0, 9)
	var r := randf()
	for i: Array in [[1, m[0]], [2, m[1] * by_team(Tuning.BOOM_K)], [3, m[2] * x], [4, m[3] * x], [6, m[4] * x], [7, m[5] * Tuning.DIFF_SPECIAL[diff]], [8, Tuning.RIP_MIX[n] * Tuning.DIFF_SPECIAL[diff]], [9, Tuning.HOWL_MIX[n] * Tuning.DIFF_SPECIAL[diff]]]:
		r -= i[1]
		if r < 0.0:
			var cap: float = by_team({3: Tuning.SPIT_CAP, 4: Tuning.LEAP_CAP, 6: Tuning.WEB_CAP, 7: Tuning.PLATE_CAP, 8: Tuning.RIP_CAP, 9: Tuning.HOWL_CAP}[i[0]]) * (1.0 if i[0] >= 7 else x) if i[0] >= 3 else 999.0
			return i[0] if zs.reduce(func(n: int, z: Z) -> int: return n + (1 if z.kind == i[0] else 0), 0) < maxi(1, roundi(cap)) else 0
	return 0

func spawn(at: Vector2, kind := -1) -> void:
	var z := Z.new()
	_next += 1
	z.id = _next % 65535
	z.pos = at + Vector2(randf_range(-9, 9), randf_range(-3, 3))
	z.kind = kind if kind >= 0 else _pick_kind()
	z.siege = randf() < Tuning.GEN_SIEGE[z.kind] * (by_team(Tuning.BOOM_SIEGE_K) if z.kind == 2 else 1.0)
	z.hp = Tuning.Z_HP[z.kind]
	z.speed = randf_range(Tuning.Z_SPEED_MIN[z.kind], Tuning.Z_SPEED_MAX[z.kind]) * Tuning.DIFF_SPEED[diff]
	zs.append(z)

## Cửa zombie mà người chơi đi tới được (tầng hầm có khu còn bị chắn).
func _open_gates() -> Array[Vector2]:
	var o: Array[Vector2] = []
	for g in arena.gates:
		if _flow.is_empty() or _flow[arena.cell(g)] < 9999:
			o.append(g)
	return o if o.size() > 0 else arena.gates

## near: chọn trong những cửa gần người chơi nhất, để đàn ập tới nhanh.
func _spawn_at_gate(kind := -1, near := false) -> void:
	var all := _open_gates()
	var ok: Array[Vector2] = all.filter(func(g: Vector2) -> bool: return _to_player(g) > 170.0)
	if ok.is_empty():
		ok = all
	if near:
		ok.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _to_player(a) < _to_player(b))
		ok = ok.slice(0, 4)
	spawn(ok.pick_random(), kind)

## Chỗ zombie quấy nhiễu chui lên: một cửa vừa tầm, không thì một chỗ trống quanh đó. Khác hướng với nhịp trước.
func hole(at: Vector2, avoid: Vector2) -> Vector2:
	var best := Vector2.INF
	var top := -1e9
	var all: Array[Vector2] = []
	for g in _open_gates():
		if g.distance_to(at) < 175.0:
			all.append(g)
	for i in 40:
		all.append(at + Vector2.from_angle(randf() * TAU) * randf_range(92.0, 128.0))
	for v in all:
		var c := arena.cell(v) if Rect2(20, 20, arena.span * Arena.T - 40, Arena.H * Arena.T - 40).has_point(v) else -1
		if c < 0 or arena.blocked(v.x, v.y, 5.0) or _to_player(v) < 78.0 or not _flow.is_empty() and _flow[c] > 24:
			continue
		var k := randf() + (0.0 if avoid == Vector2.INF else absf(angle_difference((v - at).angle(), (avoid - at).angle()))) + (0.5 if v in arena.gates else 0.0)
		if k > top:
			top = k
			best = v
	return best

## Cửa gần đội nhất ở một phía, trái hoặc phải.
func gate_side(side: int) -> Vector2:
	var mid := Vector2.ZERO
	var n := 0
	for p in ps:
		if p.on and p.state == NORMAL:
			mid += p.pos
			n += 1
	mid /= maxi(1, n)
	var all := _open_gates().duplicate()
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(mid) < b.distance_to(mid))
	var ok: Array = all.filter(func(g: Vector2) -> bool: return (g.x > mid.x) == (side == 1) and _to_player(g) > 120.0)
	if ok.is_empty():
		ok = all.filter(func(g: Vector2) -> bool: return _to_player(g) > 120.0)
	return ok.slice(0, 2).pick_random() if ok.size() > 0 else all[-1]

## n zombie cùng ùa ra từ một cửa. turn khác nhau thì hướng khác nhau.
func rush_from(turn: int, n: int, at: Vector2) -> void:
	var all := _open_gates().duplicate()
	all = all.filter(func(g: Vector2) -> bool: return _to_player(g) > 90.0)
	if all.is_empty():
		all = arena.gates.duplicate()
	all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(at) < b.distance_to(at))
	var g: Vector2 = all[(turn - 1) % mini(3, all.size())]
	for i in maxi(2, n):
		rush.append(g)
	Net.send_event(["rush", g])

## Dùng để thử tải: thả thêm n zombie ngay lập tức (host bấm F9).
func stress(n: int) -> void:
	for i in n:
		_spawn_at_gate()

# ---------- Tầng ----------
func _begin_round(n: int) -> void:
	round_no = n
	phase = PLAY
	gen.hp_max = bank.gen_hp()
	gen.hp = gen.hp_max
	gen_on = Tuning.DEFEND[n - 1]
	hold = Dev.num("hold", roundf(Tuning.HOLD_TIME[n - 1] * by_team(Tuning.HOLD_TIME_K)))
	var k := crowd()
	pay_left = roundi(Tuning.PAID[n - 1] * k / by_team(Tuning.PLAYER_FACTOR) * by_team(Tuning.PAY_FACTOR) * by_team(Tuning.PAID_K))
	to_spawn = int(Dev.num("zombies", Tuning.ROUND_ZOMBIES[n - 1] * k))
	alive_cap = int(Dev.num("zombies", Tuning.ROUND_ALIVE[n - 1] * k))
	switches.clear()
	for i in arena.spots_of(Arena.SWITCH):
		switches.append(0.0)
	if gen_on:
		to_spawn = 0
		alive_cap = maxi(4, int(Tuning.HOLD_ALIVE[n - 1] * by_team(Tuning.HOLD_K) * Tuning.DIFF_COUNT[diff]))
	if n == Tuning.LAST:
		to_spawn = 0
		haz = Hazard.new(self)
		haz._leak_t = INF
		job = Mire.new(self)
		loot_left = by_team(Tuning.LOOT_MAX) * online()
	elif n == Tuning.ROUNDS:
		to_spawn = 0
		boss = Brute.new(online(), arena.boss_at, diff)
	else:
		if reg:
			haz = Hazard.new(self)
		job = Marsh.new(self) if reg else Mission.new(self)
		loot_left = by_team(Tuning.LOOT_MAX) * online()
		var at := arena.nooks(by_team(Tuning.CRATES) + 2)
		for x: Array in [[D_SAFE, L_SAFE], [D_DOC, L_DOC]]:
			if not looted & x[1] << _bit() and not Net.legacy.open_all and at.size() > 0:
				_place(x[0], at.pop_back())
		for v in at.slice(0, by_team(Tuning.CRATES)):
			_place(D_CRATE, v)
	_spawn_t = 2.0

## Số giây hiện trên màn hình: còn phải giữ máy, hoặc còn lộ lõi.
func clock() -> int:
	return clampi(ceili(hold if defending() else rest), 0, 255)

func remaining() -> int:
	return to_spawn + surge + rush.size() + zs.size() + elites.size()

## The Mireborn đã chết: hết khu vực 2, hết phần một.
func mire_down() -> void:
	for id: int in drops.keys():
		if drops[id][0] in [D_PRINT, D_SAMPLE]:
			Net.legacy.sample(-1, drops[id][0] == D_PRINT)
			drops.erase(id)
	phase = WIN
	Net.erase_progress()
	Net.legacy.win(self)
	Net.send_event(["phase", phase, round_no, stats()])
	if Net.tales and _unseen("2KT"):
		tale.start(["2KT"], 0)

## 8 số riêng của từng tầng để vẽ. Xem Mission.aux() và Brute.aux().
func aux() -> PackedByteArray:
	var o := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
	if boss:
		return boss.aux()
	return job.aux(self) if job else o

func _rounds(dt: float) -> void:
	if phase != PLAY:
		if phase == CLEAR:
			_crack(dt)
		_lift(dt)
		return
	_pour(dt)
	if boss or job == null:
		return
	_crack(dt)
	job.step(self, dt)

## Thả zombie: đàn đang kéo tới, rồi số rải đều, rồi lai rai cho tới khi xong nhiệm vụ.
func _pour(dt: float) -> void:
	_surge_t -= dt
	breath = maxf(0.0, breath - dt)
	if surge > 0 and _surge_t <= 0.0 and zs.size() < room():
		_surge_t = 0.16
		surge -= 1
		_horde += 1
		breath = 0.0
		var kind := -1
		if spice > 0:
			spice -= 1
			kind = ([9, 7, 3, 2] if reg else [8, 7, 4, 3]).pick_random()
		_spawn_at_gate(kind, true)
	if rush.size() > 0 and _surge_t <= 0.0 and zs.size() < Tuning.MAX_Z:
		_surge_t = 0.14
		spawn(rush.pop_front())
	if boss or gen_on or job.call_t >= 0.0:
		return
	if _horde >= maxi(3, roundi(Tuning.HORDE_BIG * by_team(Tuning.PLAYER_FACTOR))):  # đang có đàn lớn thì không rải thêm, dọn xong được nghỉ một nhịp
		nerve.horde(self, true)
		if surge == 0 and zs.size() <= maxi(2, roundi(alive_cap * Tuning.HORDE_DONE)):
			_horde = 0
			nerve.horde(self, false)
			breath = Tuning.BREATHER
		return
	if breath > 0.0:
		return
	_spawn_t -= dt
	if _spawn_t > 0.0:
		return
	if to_spawn > 0:
		if zs.size() < alive_cap:
			_spawn_t = Tuning.SPAWN_GAP[round_no - 1] / by_team(Tuning.PLAYER_FACTOR)
			to_spawn -= 1
			_spawn_at_gate()
	elif not job.plain and not (job.wiring[0] and job.wiring[1]):
		_spawn_t = Tuning.LAZY_GAP / crowd() * (1.8 if job.job == 2 else 1.0)  # lúc đấu Kẻ Bọc Giáp đỏ thì thưa hơn
		if zs.size() < alive_cap * 0.6:
			_spawn_at_gate()

## Cầu dao: đứng yên giữ phím dùng. Bỏ giữa chừng thì tiến độ còn nguyên.
func _flip(dt: float) -> void:
	for p in ps:
		if switches.is_empty() or not p.flags & F_USE or p.flags & (F_MOVE | F_ROLL) or p.jolt > 0.0:
			continue
		var i := _by(p, Arena.SWITCH)
		if i >= 0 and switches[i] < 1.0:
			p.duty = 0.4
			switches[i] = minf(1.0, switches[i] + dt / by_team(Tuning.SWITCH_TIME))
			job.nag(self, "switch", i, switches[i], arena.spots_of(Arena.SWITCH)[i])
			if switches[i] >= 1.0:
				p.work += Tuning.WORK_SWITCH
				Net.send_event(["switch", i, p.slot])
				job.switched(self, i)

## Người chưa đứng trong thang máy. Ai mất kết nối cũng phải đợi.
func missing() -> Array[P]:
	var o: Array[P] = []
	for p in ps:
		if not p.on or p.state != NORMAL or not arena.lift.has_point(p.pos):
			o.append(p)
	return o

func _lift(dt: float) -> void:
	if not missing().is_empty():
		lift_t = 0.0
		return
	var scene := Tale.of("X", round_no)
	if Net.tales and phase == CLEAR and lift_t == 0.0 and not _told_lift and Tale.NAMES.has(scene) and _unseen(scene):  # nói chuyện trong thang máy rồi mới chạy
		_told_lift = true
		return tale.start([scene], tale_flags())
	if lift_t == 0.0:
		Net.send_event(["lift"])
	lift_t += dt
	if lift_t < (Tuning.DOOR_TIME if reg else Tuning.LIFT_TIME):
		return
	riding = true
	if phase == REST:
		Net.legacy.settle()
		Net.start_game.call_deferred(snapshot_for(round_no + 1), true, check)
	else:
		Net.start_game.call_deferred(snapshot_for(round_no + 1))

## Boss chết: cả đám zombie gục theo, đội thắng Region.
func boss_down() -> void:
	var at := boss.pos
	for id: int in drops.keys():  # mẫu vật chưa kịp nhặt thì tự về tay đội
		if drops[id][0] in [D_PRINT, D_SAMPLE]:
			Net.legacy.sample(-1, drops[id][0] == D_PRINT)
			drops.erase(id)
	boss = null
	zs.clear()
	_drop_elites()
	spits.clear()
	acid.clear()
	booms.clear()
	phase = WIN
	Net.erase_progress()
	Net.send_event(["bdead", at])
	Net.legacy.win(self)
	Net.send_event(["phase", phase, round_no, stats()])
	if Net.tales and _unseen("KT"):
		tale.start(["KT"], 0)

## Xong tầng: ai đang gục hoặc bị loại thì đứng dậy ở thang máy với ít HP, rồi mở thang máy.
func _round_cleared() -> void:
	gen_on = false
	phase = CLEAR
	for id: int in drops.keys():
		if drops[id][0] == 5:
			drops.erase(id)
	for p in ps:
		p.carry = false
		if p.state != NORMAL:
			if p.state == OUT:
				p.pos = arena.lift.position + Vector2(16 + p.slot * 11, 26)
				p.epoch = (p.epoch + 1) % 256
				Net.send_event(["place", p.slot, p.pos, p.epoch])
			p.state = NORMAL
			p.hp = Tuning.RETURN_HP
			p.prog = 0.0
		else:
			p.hp = mini(p.max_hp, p.hp + Tuning.REST_HEAL)
		p.tox = 0.0
		p.gash = 0.0
		p.stress = 0.0
		Gear.refill(p)
	bank.round_end(self)
	Net.legacy.floor_done(self)
	fresh = true
	_checkpoint(round_no + 1)
	Net.send_event(["phase", phase, round_no, stats()])

# ---------- Gửi trạng thái ----------
func _send() -> void:
	var now := Time.get_ticks_msec()
	var b := PackedByteArray()
	b.resize(22 + ps.size() * 18)
	b[0] = 0
	b[1] = session
	b.encode_u32(2, now)
	b[6] = phase
	b[7] = round_no
	b.encode_u16(8, remaining())
	b[10] = clock()
	b[12] = int(gen.hp / gen.hp_max * 255.0)
	b[11] = ps.size() | hype << 4
	var x := aux()
	for k in 8:
		b[13 + k] = x[k]
	b[21] = int(nerve.pride) | (128 if nerve.on_show > 0 else 0)
	var o := 22
	for p in ps:
		b[o] = p.slot
		b.encode_u16(o + 1, int(p.pos.x * 16))
		b.encode_u16(o + 3, int(p.pos.y * 16))
		b[o + 5] = int(fposmod(p.aim, TAU) / TAU * 256.0) & 255
		b[o + 6] = p.flags & 255 | (F_DUTY if p.duty > 0.0 else 0)
		b[o + 7] = p.hp
		b[o + 8] = p.state | (4 if p.on else 0) | (8 if p.flags & F_AIR else 0)
		b[o + 9] = p.medkits | p.guns[p.gi] << 4
		b[o + 10] = ceili(maxf(0.0, p.bleed))
		b[o + 11] = int(clampf(p.bind if p.gash > 0.0 and p.bind > 0.0 else p.prog, 0, 1) * 255)
		b.encode_u16(o + 12, p.kills)
		b[o + 14] = int(Skills.meter(p) * 255.0)
		b[o + 15] = Skills.marks(p)
		b[o + 16] = int(p.tox * 127.0) | (128 if p.sick > 0.0 else 0)
		b[o + 17] = int(p.stress) | (128 if p.gash > 0.0 else 0)
		o += 18
	Net.send_snapshot(b)
	if job is Mire:
		b = PackedByteArray([4, session, 0, 0, 0, 0])
		b.encode_u32(2, now)
		b.append_array(job.pack())
		Net.send_snapshot(b)
	if boss:
		b = PackedByteArray()
		b.resize(15)
		b[0] = 2
		b[1] = session
		b.encode_u32(2, now)
		b.encode_u16(6, int(boss.pos.x * 16))
		b.encode_u16(8, int(boss.pos.y * 16))
		b[10] = boss.state | (16 if boss.left else 0) | (32 if boss.open > 0.0 else 0)
		b[11] = ceili(boss.hp / boss.hp_max * 255.0)
		b[12] = ceili(boss.armor * 255.0)
		b[13] = boss.stage
		b[14] = int(fposmod(boss.dir.angle(), TAU) / TAU * 256.0) & 255
		Net.send_snapshot(b)
	if elites.size() > 0:
		b = PackedByteArray()
		b.resize(7 + elites.size() * 8)
		b[0] = 3
		b[1] = session
		b.encode_u32(2, now)
		b[6] = elites.size()
		o = 7
		for e in elites:
			b[o] = e.id
			b.encode_u16(o + 1, int(e.pos.x * 16))
			b.encode_u16(o + 3, int(e.pos.y * 16))
			b[o + 5] = int(fposmod(e.face, TAU) / TAU * 256.0) & 255
			b[o + 6] = ceili(e.hp / e.hp_max * 255.0)
			b[o + 7] = e.state | (16 if e.red else 0) | (32 if e.rage else 0) | (64 if e is Reviver and e.soft <= 0.0 else 0) | (128 if e is Reviver else 0)
			o += 8
		Net.send_snapshot(b)
	var i := 0
	while i < zs.size():
		var n := mini(120, zs.size() - i)
		b = PackedByteArray()
		b.resize(7 + n * 8)
		b[0] = 1
		b[1] = session
		b.encode_u32(2, now)
		b[6] = n
		o = 7
		for k in n:
			var z := zs[i + k]
			b.encode_u16(o, z.id)
			b.encode_u16(o + 2, int(z.pos.x * 16))
			b.encode_u16(o + 4, int(z.pos.y * 16))
			b[o + 6] = _pose(z) | (16 if z.left else 0) | (32 if z.stun > 0.0 else 0) | (64 if z.slow > 0.0 else 0)
			b[o + 7] = z.kind | (16 if z.mad > 0.0 else 0) | (32 if z.burn > 0.0 else 0)
			o += 8
		Net.send_snapshot(b)
		i += n

## Tư thế để vẽ: Kẻ Vồ đang bay hoặc đang đè thì dùng khung chồm tới.
static func _pose(z: Z) -> int:
	return RISE if z.hid else RECOVER if z.prey or z.leap != Vector2.ZERO else z.state
