class_name Voice
extends RefCounted
## Ai nói gì lúc nào trong trận. Chỉ chạy trên host: nghe các sự kiện của trận đấu rồi báo mã câu cho mọi máy.
## Lời thoại nằm ở lines.gd. Mỗi câu nhiệm vụ nói một lần mỗi tầng, câu gục và cứu nhau thì có thời gian chờ.
const GAP := 3.4           # khoảng cách giữa hai câu đối đáp
const AGAIN := 28.0        # câu gục, cứu nhau được nói lại sau bao lâu

var said := {}             # mã câu: lúc nói
var clock := 0.0
var bucker_saved := false
var _later: Array = []     # [còn bao lâu, mã câu]
var _stuck := 0.0
var _seen := 0.0           # tổng tiến độ cầu dao ở lần xét trước
var _red_t := -1.0         # Kẻ Bọc Giáp đỏ đã ra bao lâu
var _wave_t := 0.0

func say(id: String, wait := 0.0) -> void:
	if id == "" or said.has(id):
		return
	if wait > 0.0:
		if not _later.any(func(x: Array) -> bool: return x[1] == id):
			_later.append([wait, id])
		return
	said[id] = clock
	Net.send_event(["say", id])

## Nhiều câu nối nhau.
func chain(ids: Array, wait := 0.0) -> void:
	for i in ids.size():
		say(ids[i], wait + i * GAP)

func again(id: String, wait := 0.0) -> void:
	if clock - said.get(id, -INF) >= AGAIN:
		said.erase(id)
		say(id, wait)

func enter(s: Sim) -> void:
	if s.reg:
		if s.phase == Sim.PLAY:
			var one := s.online() < 2
			chain({6: ["2T1-01", "2T1-02"], 7: ["2T2-01"], 8: ["2T3-01"], 9: ["2T4-01", "2T4-03" if one else "2T4-02"], 10: ["2T5-01"]}.get(s.round_no, []), 1.2)
		return
	if s.phase == Sim.PLAY:  # Mister V đã nói trong cảnh mở tầng, lúc đó trận còn đứng yên
		chain({1: ["T1-01", "T1-02"], 2: ["T2-01"], 3: ["T3-01"], 4: ["T4-01"]}.get(s.round_no, []), 1.2)

## Câu chỉ dạy một lần cho mỗi tiến trình.
func once(id: String, wait := 0.6) -> void:
	if not id in Net.legacy.seen:
		Net.legacy.see([id])
		say(id, wait)

func step(s: Sim, dt: float) -> void:
	clock += dt
	for x: Array in _later.duplicate():
		x[0] -= dt
		if x[0] <= 0.0:
			_later.erase(x)
			say(x[1])
	if s.phase != Sim.PLAY:
		return
	if s.safe_k > 0.0 and s.safe_k < 1.0:
		say("CV-08")
	if s.reg:
		return _swamp(s)
	match s.round_no:
		1:
			_depot(s, dt)
		2:
			_line(s, dt)
		3:
			_engine(s, dt)
		4:
			_cellar(s)
		5:
			_boss(s)

func _depot(s: Sim, dt: float) -> void:
	if s.switches.is_empty() or s.job.plain:
		return
	var sum: float = s.switches.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	var done := s.switches.filter(func(x: float) -> bool: return x >= 1.0).size()
	if sum > _seen:
		_seen = sum
		_stuck = 0.0
		say("T1-04")
	_stuck += dt
	if done == 0 and clock > 15.0:
		say("T1-03")
	if done < 3 and _stuck > 60.0:
		say("T1-09")
	if s.job.call_t > 0.0 and s.job.call_t <= 10.0:
		say("T1-12")

func _line(s: Sim, dt: float) -> void:
	if s.job.fits > 0:
		say("T2-12")
	if _red_t >= 0.0:
		_red_t += dt
		if _red_t > 10.0:
			say("T2-15")
		if _red_t > 30.0 and not said.has("T2-17"):
			say("T2-16")

func _engine(s: Sim, dt: float) -> void:
	if s.job.wave == 1 and s.job.lull <= 0.0:
		_wave_t += dt
		if _wave_t > s.job.wave_time(s) * 0.5:
			say("T3-08")
	if s.gen_on and s.gen.hp < s.gen.hp_max * 0.3:
		say("T3-14")

func _cellar(s: Sim) -> void:
	if clock > 10.0 and not s.job.opened and s.job.found == 0:
		say("T4-02")
	if s.job.hint:
		say("T4-04")

func _boss(s: Sim) -> void:
	if clock > 14.0:
		say("T5-04")
	if clock > 60.0:
		say("T5-15")
	if s.boss and s.boss.hp < s.boss.hp_max * 0.2:
		say("T5-14")

# ---------- Khu vực 2 ----------
func _swamp(s: Sim) -> void:
	if s.job == null or s.job.plain:
		return
	var m: Marsh = s.job
	for z in s.zs:
		if z.kind == 2:
			say("2T1-13")
		elif z.kind == 7 and s.round_no > 6:
			chain(["2T2-11", "2T2-12"])
	if s.ps.any(func(p: Sim.P) -> bool: return p.tox >= 0.98):
		once("2CG-01", 0.2)
	match s.round_no:
		6:
			if clock > 15.0 and m.here < 0 and m.filters == 0:
				say("2T1-03")
			if m.stage == Marsh.PURGE and m.left <= 10.0:
				say("2T1-17")
		7:
			if s.gen.hp < s.gen.hp_max * 0.92:
				say("2T2-04")
			if s.gen.hp < s.gen.hp_max * 0.3:
				say("2T2-05")
		8:
			if clock > 15.0:
				say("2T3-05")
			for i in 3:
				if m.nest[i] > 1.0 and m.heat[i] <= 0.0 and m.shells[i].is_empty():
					say("2T3-08")
		9:
			if clock > 15.0:
				say("2T4-04")
			if m._hint_t > Tuning.PYLON_HINT:
				say("2T4-08")
			if s.online() >= Tuning.HAND_BOTH:
				for i in 3:
					if m.tasks[i] == Marsh.HAND and not m.lit[i] and s.ps.any(func(p: Sim.P) -> bool: return m.pylon(s, p) == i):
						say("2T4-05")

func _hear2(s: Sim, e: Array) -> void:
	var one := s.online() < 2
	match e[0]:
		"case":
			match e[2]:
				Marsh.BURST:
					chain(["2T1-04"] if one else ["2T1-04", "2T1-05"], 0.5)
				Marsh.SHUT:
					say("2T1-07" if one else "2T1-06", 0.5)
				Marsh.LEAK:
					say("2T1-09" if one else "2T1-08", 0.5)
				Marsh.ROOT:
					say("2T1-11" if one else "2T1-10", 0.5)
		"part":
			if s.round_no == 6 and e[2] == 1:
				say("2T1-12", 0.3)
		"purge":
			say("2T1-15", 0.6)
		"clog":
			say("2T1-16")
		"kill":
			if s.reg and e[4] == Gore.BLAST and s.haz and s.haz.clouds.size() > 0 and s.haz.clouds[-1][5] == Hazard.SPORE and s._to_player(e[2]) < Tuning.SPORE_RADIUS:
				say("2T1-14", 0.3)
		"leak":
			once("2CG-08", 0.0)
		"leg":
			if e[1] == Marsh.GATE and e[2] == 1:
				say("2T2-02" if s.online() >= Tuning.WHEEL_BOTH else "2T2-03", 0.6)
			elif e[1] == Marsh.SAIL and e[2] == 2:
				say("2T2-07", 0.5)
			elif e[1] == Marsh.GATE and e[2] == 2:
				say("2T2-08", 18.0)
		"climb":
			say("2T2-06")
		"tar":
			chain(["2T2-11", "2T2-12"], 0.6)
		"hatch":
			if s.round_no == 7 and e[1] > 0:
				say("2T2-09" if e[1] == 1 else "2T2-10", 0.5)
		"lurk":
			say("2T3-02")
		"pin":
			say("2T3-04" if one else "2T3-03")
		"take":
			if e[3] == 5 and s.round_no == 8 and not one:
				say("2T3-06")
			elif e[3] == 2 and s.phase == Sim.REST:
				say("P3-07", 0.8)
		"nestcry":
			say("2T3-07", 0.4)
		"nestdead":
			say("2T3-09" if e[2] == 1 else "2T3-10" if e[2] == Tuning.NESTS else "", 0.5)
		"elite":
			if s.round_no == 8:
				chain(["2T3-11", "2T3-12"], 0.8)
		"stalk":
			say("2T4-11", 1.2)
		"hunt":
			say("2T4-12", 1.0)
		"elie":
			chain(["2T3-13", "2T3-14"])
		"eback":
			say("2T3-15", 0.3)
		"edead":
			say("2T3-16", 0.6)
		"online":
			if s.job is Marsh and s.job.lights() < Tuning.PYLONS:
				say("2T4-06" if s.job.lights() == 1 else "2T4-07", 0.4)
		"clearair":
			say("2T4-10", 0.5)
		"mend":
			once("2CG-02", 0.0)
		"print":
			if e[1] == Legacy.FLAMER:
				say("2CG-03", 1.0)
		"flame":
			if s.ps.any(func(p: Sim.P) -> bool: return p.pos.distance_to(e[1]) < e[2]):
				once("2CG-09", 0.0)
		"revive":
			var p := s.get_p(e[1])
			var by := s.get_p(e[2])
			var pair := {Vector2i(Skills.FORT, Skills.BUCKER): "2CG-04", Vector2i(Skills.BUCKER, Skills.FORT): "2CG-05", Vector2i(Skills.KENZA, Skills.RENNA): "2CG-06", Vector2i(Skills.RENNA, Skills.KENZA): "2CG-07"}
			if p != by and pair.has(Vector2i(by.chr, p.chr)):
				again(pair[Vector2i(by.chr, p.chr)])
			elif p != by:
				again("CG-%02d" % (5 + by.chr))
				again("CG-%02d" % (9 + p.chr), 2.4)
		"found", "hype", "down", "phoenix":
			if e[0] == "down" and s.round_no == 9 and s.drops.values().any(func(d: Array) -> bool: return d[0] == 5):
				say("2T4-09", 0.4)
			return _hear1(s, e)
		"phase":
			_later.clear()
			match e[1]:
				Sim.CLEAR:
					if s.drops.values().any(func(d: Array) -> bool: return d[0] == Sim.D_SAFE):
						say("CG-19", 0.6)
					if s.round_no in [6, 8]:
						say("2CV-06" if s.round_no == 6 else "2CV-07", 2.0)
				Sim.LOST:
					say("2CV-09")
				Sim.WIPE:
					say("2CV-08")

func hear(s: Sim, e: Array) -> void:
	if s.reg:
		_hear2(s, e)
	else:
		_hear1(s, e)

## Mọi sự kiện của trận đấu đều đi qua đây trên máy host.
func _hear1(s: Sim, e: Array) -> void:
	var one := s.online() < 2
	match e[0]:
		"switch":
			if s.job and e[1] != s.job.loud and s.switches.filter(func(x: float) -> bool: return x >= 1.0).size() == 1:
				say("T1-05")
		"siren":
			chain(["T1-06", "T1-07"], 0.6)
		"ambush":
			say("T1-08")
		"call":
			chain(["T1-10", "T1-11"], 0.4)
		"pin":
			say("T1-14" if one else "T1-13")
		"offer":
			say([("T2-03" if one else "T2-02"), "T2-04", "T2-06"][e[1]], 0.5)
		"lostgear":
			say("T2-05")
		"dive":
			say("T2-07")
		"take":
			var p := s.get_p(e[2])
			if e[3] == 5 and p:
				say(["T2-08", "T2-09", "T2-10", "T2-11"][p.chr])
			elif e[3] == 2 and s.phase == Sim.REST:
				say("P3-07", 0.8)
		"elite":
			if s.round_no == 2 and e[3]:
				_red_t = 0.0
				say("T2-13", 0.4)
			elif s.round_no == 3:
				chain(["T3-11", "T3-12"], 0.6)
			elif s.round_no == 4:
				chain(["T4-10", "T4-11", "T4-12"], 1.0)
			elif s.round_no == 5:
				say("T5-10", 1.0)
		"ehit":
			if not e[4] and s.round_no == 2 and _red_t >= 0.0:
				chain(["T2-14", "T2-15"])
		"erage":
			if s.round_no == 2 and e[3]:
				chain(["T2-17", "T2-18"], 0.8)
		"edead":
			if s.round_no == 2 and s.job and s.job.job == 3:
				chain(["T2-19", "T2-20"], 0.8)
		"over":
			say("T3-04" if e[2] >= 0 else "T3-03" if one else "T3-02")
		"lull":
			chain(["T3-05", "T3-06"] if e[1] == 1 else ["T3-09", "T3-10"], 0.6)
		"wave":
			if e[1] == 2:
				say("T3-07", 0.4)
		"ehook":
			say("T3-13")
		"found":
			if e[2] == Sim.D_DOC:
				once("CG-16")
			elif e[2] == Sim.D_SAMPLE:
				once("CG-18")
		"print":
			if s.phase in [Sim.PLAY, Sim.CLEAR]:
				once("CG-17")
		"note":
			if e[3] > 1:
				say("T4-03")
		"code":
			if e[2]:
				say("T4-05", 0.4)
		"wire":
			if e[2]:
				say("T4-07" if one else "T4-06", 0.3)
		"online":
			say("T4-13" if s.job and s.job.wired[0] and s.job.wired[1] else "T4-08", 0.4)
		"web":
			say("T4-09")
		"bhit":
			if e[3]:
				chain(["T5-03", "T5-04"])
		"bcrack", "bopen":
			if s.boss and s.boss.stage == 1:
				say("T5-05")
			if e[0] == "bopen" and s.boss and s.boss.stage < 3:
				say("T5-06", 0.0 if said.has("T5-05") and clock - said["T5-05"] > GAP else GAP)
		"ccrash":
			say("T5-11")
		"bheal":
			chain(["T5-07", "T5-08"])
		"bstage":
			chain(["T5-09"] if e[1] == 2 else ["T5-12", "T5-13"], 0.8)
		"hype":
			say("CV-09" if e[1] == 1 else ["CV-10", "CV-11"].pick_random())
		"down":
			var p := s.get_p(e[1])
			again("CG-%02d" % (1 + p.chr))
			if one and p.chr != Skills.KENZA:
				again("CG-13", GAP)
		"revive":
			var p := s.get_p(e[1])
			var by := s.get_p(e[2])
			if p != by:
				bucker_saved = bucker_saved or p.chr == Skills.BUCKER
				again("CG-%02d" % (5 + by.chr))
				again("CG-%02d" % (9 + p.chr), 2.4)
		"phoenix":
			if s.get_p(e[1]).chr != Skills.RENNA:
				again("CG-15", 0.8)
		"phase":
			_later.clear()
			match e[1]:
				Sim.CLEAR:
					var left := s.drops.values().any(func(d: Array) -> bool: return d[0] == Sim.D_SAFE)
					if left:  # nhắc trước, vì cả đội có thể vào thang máy ngay
						say("CG-19", 0.6)
					if s.round_no in [1, 3]:
						say("CV-06" if s.round_no == 1 else "CV-07", 6.5 if left else 0.6)
				Sim.LOST:
					say("CV-12")
				Sim.WIPE:
					say("CV-13")
