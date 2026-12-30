extends "res://tests/rules.gd"
## Bản 1.1: cảnh truyện, thoại trong trận, điều kiện của từng câu, ghi nhớ cảnh đã xem.
var heard: Array = []

func fresh() -> void:
	Net.legacy = Legacy.new()
	Net.open_all = false
	Settings.v.replay = false
	heard.clear()

## Trận thật có cốt truyện, dựng qua Sim như Net làm.
func play(k: int, from := {}, go := false) -> Sim:
	make(k)
	Net.solo = k == 1
	Net.tales = true
	var s := Sim.new()
	Net.sim = s
	s.setup(Net.roster, from, go)
	return s

func all(s: Sim, what := "next") -> void:
	var i := s.tale.at
	for p in s.ps:
		if s.tale.on() and s.tale.at == i:
			s.act(p.slot, [what, i])

func spoken(id: String) -> bool:
	return id in heard

func ids(scene: String, f: int) -> Array:
	return Tale.lines(scene, f).map(func(e: Array) -> String: return e[0])

func _ready() -> void:
	Net.event.connect(func(e: Array) -> void:
		if e[0] == "say":
			heard.append(e[1]))
	_text()
	_scenes()
	_team()
	_lift_talk()
	_boss_scene()
	_memory()
	_lines()
	_safe()
	_talk()
	_told()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func _text() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/voice.gd") + FileAccess.get_file_as_string("res://scripts/game.gd")
	var re := RegEx.create_from_string("\"(2?(?:T\\d|P\\d|CG|CV)-\\d\\d)\"")
	var used := {}
	for m in re.search_all(src):
		used[m.get_string(1)] = true
	for i in 5:
		used["CV-0%d" % (i + 1)] = true
		used["2CV-0%d" % (i + 1)] = true
	for i in 3:
		used["CV-%02d" % (9 + i)] = true
	for i in 12:
		used["CG-%02d" % (i + 1)] = true
	ok(used.keys().all(func(k: String) -> bool: return not Talk.line(k).is_empty()), "Mã câu nào được gọi cũng có lời")
	var idle := Lines.TALK.keys().filter(func(k: String) -> bool: return not used.has(k) and not k.begins_with("2T5"))  # 2T5 và 2KT để dành cho trận Boss khu vực 2
	ok(idle.is_empty(), "Câu nào trong kịch bản cũng có lúc được nói %s" % [idle])
	var words := ""
	var late := ""
	for sc: String in Lines.SCENES:
		for e: Array in Lines.SCENES[sc]:
			words += e[3] + e[4]
			late += e[3] + e[4] if sc != "MD1" else ""
			if not e[1] in ["", "Flash", "Doc", "Back", "Carve", "Shot", "Big", "Voice", "Ông lão", "Gã buôn người", "Gã vest trắng", "Gã lính", "Bà", "Băng ghi âm"] and not StoryView.COL.has(e[1]):
				ok(false, "Nhân vật lạ: %s" % e[1])
	for k: String in Lines.TALK:
		words += Lines.TALK[k][2]
		late += Lines.TALK[k][2]
	ok(["vesper", "eternum", "cassian", "terminated", "lv0", "lv1", "lv3", "maestro"].all(func(w: String) -> bool: return not w in words.to_lower()), "Region 1 không lộ tên và bí mật của phần sau")
	ok(not "virus" in late.to_lower(), "Chỉ lời dẫn mở đầu nhắc tới virus")
	ok("3067" in words and not "2067" in words, "Mốc thời gian là năm 3067")
	ok(Lines.TALK.values().all(func(l: Array) -> bool: return l[2].length() <= 170), "Câu trong trận vừa một khung nhỏ")
	ok(Lines.TALK.keys().filter(func(k: String) -> bool: return k.begins_with("T")).all(func(k: String) -> bool: return Lines.TALK[k][2].length() <= 95), "Câu chỉ nhiệm vụ đủ ngắn để đọc lúc đang đánh")
	var order := Tale.ORDER + Tale.ORDER2
	ok(order.all(func(k: String) -> bool: return Tale.NAMES.has(k) and Tale.lines(k, 15).size() > 0) and Tale.NAMES.size() == order.size(), "Mục xem lại có đủ mọi cảnh")
	ok(StoryView.BG.values().all(func(b: String) -> bool: return b == "" or ResourceLoader.exists("res://assets/story/%s.jpg" % b)), "Tranh nền nào được gọi cũng có")
	ok(StoryView.BG.keys().all(func(k: String) -> bool: return Lines.SCENES[k.get_slice("-", 0)].any(func(e: Array) -> bool: return e[0] == k)), "Mốc đổi tranh nào cũng là câu có thật")
	_boxes()

## Khung chữ của mọi câu có tranh phải nằm ở phần dưới của tranh, và không câu nào tràn khỏi khung.
func _boxes() -> void:
	var v := StoryView.new()
	v.world = false
	add_child(v)
	var over: Array = []
	var small: Array = []
	for sc: String in Lines.SCENES:
		var l := Tale.lines(sc, 31) + Tale.lines(sc, 15).filter(func(e: Array) -> bool: return e[0] == "X3-06")
		for i in l.size():
			v.show_line(l, i)
			if l[i][1] in ["Doc", "Carve", "Big", "Shot"]:
				continue
			for c in v._box.get_children():
				if c is Panel and (c.position.y < 520.0 or c.position.y + c.size.y > 720.0):
					over.append(l[i][0])
			if v._type and v._type.get_theme_font_size("normal_font_size") < 20:
				small.append(l[i][0])
	ok(over.is_empty(), "Khung chữ chỉ nằm ở phần dưới của tranh %s" % [over])
	ok(small.is_empty(), "Chữ không bị thu nhỏ quá mức %s" % [small])
	v.free()

func _scenes() -> void:
	ok(not "P1-23" in ids("P1", 0) and "P1-22" in ids("P1", 0) and "P1-26" in ids("P1", 1), "Chưa nhặt tài liệu thì không đọc tài liệu")
	ok("X3-06" in ids("X3", 0) and not "X3-07" in ids("X3", 0) and "X3-07" in ids("X3", 16) and not "X3-06" in ids("X3", 16), "Bucker được cứu thì đổi câu")
	ok(ids("D3", 4) == ["P3-08", "P3-09"] and ids("D3", 5) == ["P3-08", "P3-09", "P3-10", "P3-11", "P3-12"], "So nét chữ thì phải có thêm một tài liệu trước đó")
	ok(ids("C5", 0) == ["BS-10", "BS-15", "BS-16", "CV-05", "BS-20"] and ids("C2", 0) == ["CV-02"], "Từ lần sau: mở tầng bằng một câu, Boss còn bản ngắn")
	ok(not "P3-07" in ids("P3", 15), "Cảnh tài liệu chỉ có phần tài liệu, câu Phoenix Core để riêng")
	fresh()
	var s := play(1)
	ok(s.tale.on() and s.tale.queue == Tale.INTRO and s.tale.view().i == 0, "Lần đầu chơi: chiếu mở đầu")
	board(s)
	s.act(0, ["buy", 0])
	run(s, 30.0)
	ok(s.tale.at == 0 and s.lift_t == 0.0 and s.clock_s == 0.0, "Chơi một mình thì chờ người chơi bấm, trận đứng yên")
	s.act(0, ["next", 5])
	ok(s.tale.at == 0, "Bấm trễ cho câu khác thì không tính")
	s.act(0, ["next", 0])
	ok(s.tale.at == 1, "Bấm thì sang câu")
	for i in 200:
		all(s)
	ok(not s.tale.on() and Tale.INTRO.all(func(k: String) -> bool: return k in Net.legacy.seen), "Xem hết thì ghi nhớ đã xem")
	run(s, 1.0)
	ok(s.lift_t > 0.0, "Xong cảnh thì chơi bình thường")
	heard.clear()
	s = play(1)
	run(s, 2.0)
	ok(not s.tale.on() and heard.is_empty(), "Lần sau không chiếu lại mở đầu")
	Settings.v.replay = true
	s = play(1)
	ok(s.tale.queue == Tale.INTRO, "Bật chiếu lại thì xem lại từ đầu")
	fresh()
	s = play(1)
	s.act(0, ["skip", 0])
	run(s, 1.0)
	ok(not s.tale.on() and "MD4" in Net.legacy.seen, "Bỏ qua thì bỏ cả chuỗi")

func _team() -> void:
	fresh()
	var s := play(4)
	for k in 3:
		s.act(k, ["next", 0])
	ok(s.tale.at == 0 and s.tale.view().next.size() == 3, "Chưa đủ người bấm thì chờ")
	s.ps[3].on = false
	run(s, 0.05)
	ok(s.tale.at == 1, "Người rớt mạng không giữ chân đội")
	s.ps[3].on = true
	run(s, Tale.seconds(s.tale.now()[1]) + 0.1)
	ok(s.tale.at == 2, "Chơi nhóm thì câu tự chuyển")
	s.act(0, ["skip", 2])
	s.act(1, ["skip", 2])
	ok(s.tale.on(), "2 trên 4 người chưa đủ để bỏ qua")
	all(s)
	s.act(2, ["skip", 3])
	ok(not s.tale.on(), "Quá nửa thì bỏ qua, phiếu còn giữ qua các câu")
	var boot := play(4).full_state(2)
	ok(boot.tale.has("scene") == false or boot.tale.i == 0, "Người vào sau nhận được cảnh đang chiếu")

func _lift_talk() -> void:
	fresh()
	for k in 5:
		Net.legacy.seen.append("P%d" % k)
	Net.legacy.seen.append_array(Tale.INTRO)
	var s := play(2, {"next": 1}, true)
	ok(s.tale.queue == ["V1"] and s.clock_s == 0.0, "Vào tầng 1 lần đầu: Mister V mở tầng, trận đứng yên")
	for i in 10:
		all(s)
	ok(not s.tale.on() and "V1" in Net.legacy.seen, "Đọc xong thì vào trận")
	s.job.plain = true
	clear(s)
	s._round_cleared()
	ok(s.phase == Sim.CLEAR and not s.tale.on(), "Xong tầng, chưa vào thang máy thì chưa nói")
	board(s)
	run(s, 0.05)
	ok(s.tale.on() and s.tale.queue == ["X1"] and not s.riding, "Đủ người trong thang máy thì nói chuyện")
	for i in 40:
		all(s)
	run(s, 0.1)
	ok(not s.tale.on() and s.lift_t > 0.0 and "X1" in Net.legacy.seen, "Nói xong thang máy mới chạy")
	s = play(2, {"next": 2, "fresh": true, "looted": Sim.L_DOC, "players": []})
	ok(s.tale.queue == ["D1"], "Đã xem phòng nghỉ mà lần này mới nhặt tài liệu thì chỉ đọc tài liệu")
	for i in 20:
		all(s)
	ok("D1" in Net.legacy.seen and Tale.for_rest(1, 1, Net.legacy.seen, false).is_empty(), "Đọc rồi thì thôi")

func _boss_scene() -> void:
	fresh()
	var s := play(1, {"next": 5}, true)
	var at := s.boss.pos
	run(s, 4.0)
	ok(s.tale.queue == ["BS"] and s.tale.at == 1 and s.boss.pos == at and s.clock_s == 0.0, "Cảnh Boss xuất hiện tự chạy cả khi chơi một mình, trận đứng yên")
	var long := 0.0
	for e: Array in Tale.lines("BS", 0):
		long += Tale.seconds(e)
	ok(long > 45.0 and long < 110.0, "Cảnh Boss dài vừa phải nếu không bấm gì (%d giây)" % long)
	run(s, long)
	ok(not s.tale.on() and "BS" in Net.legacy.seen, "Hết cảnh thì vào trận")
	run(s, 15.0)
	ok(spoken("T5-04"), "Không ai bắn thì Kenza vẫn chỉ cách phá giáp")
	s.boss_down()
	ok(s.phase == Sim.WIN and s.tale.queue == ["KT"], "Hạ Boss thì chiếu đoạn kết")
	s.act(0, ["reward", 1])
	ok(Net.legacy.took[0] == -1, "Đang chiếu thì chưa chọn phần thưởng")
	for i in 40:
		all(s)
	s.act(0, ["reward", 1])
	ok(not s.tale.on() and Net.legacy.took[0] == 1, "Xem xong thì chọn được")

func _memory() -> void:
	fresh()
	Net.legacy._take({"people": {}, "seen": ["P2", "KT"], "seen2": ["MD1", "P1", "CG-16", "lạ", 5.0]})
	ok(Net.legacy.seen == ["MD1", "P1", "CG-16"], "Đọc file: chỉ nhận tên cảnh có thật, bỏ dấu đã xem của kịch bản cũ")
	Net.legacy._take({"people": {}})
	ok(Net.legacy.seen.size() == 3, "File của bản 1.0 chưa có mục này vẫn đọc được")
	Net.watched = []
	Net.watch(["MD1", "MD1", "D0"])
	ok(Net.watched.size() >= 1 and not "D0" in Net.watched, "Máy nhớ cảnh đã xem để mở mục xem lại")
	Net.watched = []

func _lines() -> void:
	fresh()
	Net.legacy.seen = Tale.NAMES.keys()
	Dev.a["god"] = "1"
	var s := play(2, {"next": 1}, true)
	s.to_spawn = 0
	ok(s.tale.queue == ["C1"] and s.tale.now()[0][0] == "CV-01", "Vào lại tầng 1: Mister V chỉ nói một câu")
	all(s)
	run(s, 9.0)
	ok(heard.slice(0, 2) == ["T1-01", "T1-02"], "Vào tầng 1: Renna rồi Bucker")
	run(s, 8.0)
	ok(spoken("T1-03"), "15 giây chưa có cầu dao nào thì Kenza chỉ")
	s.voice.hear(s, ["siren", Vector2.ZERO])
	s.voice.hear(s, ["siren", Vector2.ZERO])
	run(s, 5.0)
	ok(heard.count("T1-06") == 1 and heard.find("T1-07") > heard.find("T1-06"), "Mỗi câu nhiệm vụ chỉ nói một lần, đúng thứ tự")
	Dev.a.erase("god")
	s.voice.hear(s, ["pin", 0, 1])
	s.ps[1].on = false
	s.voice.hear(s, ["pin", 0, 1])
	ok(spoken("T1-13") and spoken("T1-14"), "Bị đè: có đồng đội và một mình là hai câu khác nhau")
	s = play(4, {"next": 2}, true)
	all(s)
	heard.clear()
	for k in 4:
		s.voice.hear(s, ["take", 0, k, 5])
	ok(heard == ["T2-08", "T2-09", "T2-10", "T2-11"], "Ai mang linh kiện thì người đó nói")
	hit(s, s.ps[2])
	ok(spoken("CG-03"), "Bucker gục")
	s.voice.hear(s, ["revive", 2, 0])
	run(s, 3.0)
	ok(spoken("CG-05") and spoken("CG-11") and s.tale_flags() & Tale.BUCKER, "Fort cứu, Bucker đáp, và cảnh thang máy sẽ nhớ")
	s.voice.hear(s, ["down", 2])
	ok(heard.count("CG-03") == 1, "Câu gục có thời gian chờ")
	run(s, 30.0)
	s.voice.hear(s, ["down", 2])
	ok(heard.count("CG-03") == 2, "Hết thời gian chờ thì nói lại được")

## Két mở được sau trận, và lần đầu nhặt gì thì có người nói dùng vào đâu.
func _safe() -> void:
	fresh()
	Net.legacy.seen = Tale.NAMES.keys()
	var s := play(1, {"next": 1}, true)
	all(s)
	s.job.plain = true
	clear(s)
	var at := Vector2.INF
	for d: Array in s.drops.values():
		if d[0] == Sim.D_SAFE:
			at = d[1]
	s._round_cleared()
	run(s, 8.0)
	ok(at != Vector2.INF and s.phase == Sim.CLEAR and spoken("CG-19"), "Xong tầng mà két chưa mở thì Renna nhắc")
	s.ps[0].pos = at
	s.ps[0].flags = Sim.F_USE
	var had := Net.legacy.found()
	run(s, 5.0)
	ok(s.safe_k >= 1.0 and Net.legacy.found() == had + 1 and s.looted & Sim.L_SAFE, "Hết zombie vẫn mở được két và nhận bản vẽ")
	ok(spoken("CG-17") and "CG-17" in Net.legacy.seen, "Mở két đầu tiên: Renna nói bản vẽ dùng ở bàn chế tạo")
	s._place(Sim.D_DOC, s.ps[0].pos)
	run(s, 1.5)
	ok(spoken("CG-16"), "Tài liệu đầu tiên: Kenza nói mang về nghiên cứu")
	s = play(1, {"next": 1}, true)
	all(s)
	heard.clear()
	s._place(Sim.D_DOC, s.ps[0].pos)
	run(s, 1.5)
	ok(not spoken("CG-16"), "Lần sau không dạy lại")

func _talk() -> void:
	var t := Talk.new()
	add_child(t)
	t.size = Vector2(1280, 720)
	for id: String in ["T1-01", "T1-02", "CG-01"]:
		t.push(id)
	ok(t._wait.map(func(x: Array) -> String: return x[0]) == ["CG-01", "T1-01", "T1-02"], "Câu gục chen lên đầu hàng")
	t._process(0.1)
	ok(t._now and t._now.position.x < 40.0 and t.get_child_count() == 1, "Mỗi lần một khung, nằm ở góc trái")
	for i in 90:
		t._process(0.1)
		if t._now:
			t._now._process(0.1)
	ok(t._wait.is_empty(), "Câu chờ quá lâu thì bỏ")
	t.free()

func _told() -> void:
	fresh()
	Net.legacy.seen = Tale.NAMES.keys()
	var s := play(1, {"next": 5}, true)
	s.act(0, ["skip", 0])
	s.voice.hear(s, ["bhit", Vector2.ZERO, 0.0, true])
	run(s, 4.0)
	ok("T5-04" in s.full_state(0).told, "Người vào lại biết Kenza đã nói gì")
	s.voice.hear(s, ["phoenix", 0])
	run(s, 1.0)
	ok(spoken("CG-15"), "Phoenix Core cứu Fort thì Renna ngạc nhiên")
	Net.sim = null
