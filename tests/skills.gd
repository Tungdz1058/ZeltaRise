extends "res://tests/rules.gd"
## Kiểm tra kỹ năng, zombie mới và cài đặt. Chạy: godot --headless --path . res://tests/skills.tscn
var ev: Array = []

func heard(n: String) -> int:
	return ev.filter(func(e: Array) -> bool: return e[0] == n).size()

## Một zombie đang đi, đặt đúng chỗ, tốc độ cố định.
func zed(s: Sim, at: Vector2, kind := 0) -> Sim.Z:
	s.spawn(at, kind)
	var z: Sim.Z = s.zs[-1]
	z.pos = at
	z.state = Sim.WALK
	z.t = 0.0
	z.speed = 50.0
	return z

func far(s: Sim, keep: int) -> void:  # đưa người khác ra xa
	for p in s.ps:
		if p.slot != keep:
			p.pos = Vector2(100, 650)

func _ready() -> void:
	Net.event.connect(func(e: Array) -> void: ev.append(e))
	_fort()
	_kenza()
	_bucker()
	_renna()
	_zombies()
	_settings()
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)

func _fort() -> void:
	var s := make(4)
	var p := s.ps[0]
	far(s, 0)
	ok(p.max_hp == 140 and s.ps[3].max_hp == 80, "HP khác nhau theo nhân vật")
	Skills.use(s, 0, p.pos, 0.0)
	ok(s.gs.size() == 1 and p.cd > 0.0, "Fort: dựng khiên, bắt đầu hồi chiêu")
	Skills.use(s, 0, p.pos, 0.0)
	ok(s.gs.size() == 1, "Fort: đang hồi thì không dựng được nữa")
	var z := zed(s, p.pos + Vector2(60, 0))
	run(s, 4)
	ok(p.hp == p.max_hp and z.pos.x > s.gs[0].pos.x, "Khiên chặn zombie, Fort đứng sau không mất máu")
	ok(s.gs[0].hp < s.gs[0].hp_max, "Zombie đánh vào khiên")
	s.shoot(0, p.pos, 0.0)
	run(s, 0.3)
	ok(z.hp < Tuning.Z_HP[0], "Bắn xuyên qua khiên được")
	s.gs[0].hp = 1.0
	run(s, 2)
	ok(s.gs.is_empty(), "Khiên hết độ bền thì vỡ")
	s = make(1)
	Skills.use(s, 0, s.ps[0].pos, 0.0)
	run(s, Tuning.SHIELD_LIFE + 0.1)
	ok(s.gs.is_empty(), "Khiên tự biến mất khi hết giờ")
	p = s.ps[0]
	p.hp = 60
	p.grace = 0.0
	s._hurt(p, 20)
	ok(p.guard > 0.0 and p.hp == 40, "Bất khuất kích hoạt khi còn dưới 35% HP")
	p.grace = 0.0
	s._hurt(p, 20)
	ok(p.hp == 30, "Đang Bất khuất: chỉ nhận nửa sát thương")

func _kenza() -> void:
	var s := make(4)
	var k := s.ps[1]
	far(s, 1)
	k.rig = 0
	Skills.use(s, 1, k.pos, 0.0)
	Skills.use(s, 1, k.pos + Vector2(20, 0), 0.0)
	Skills.use(s, 1, k.pos, 0.0)
	ok(s.gs.size() == 2 and k.charges == 0, "Kenza: có 2 thiết bị, hết thì không đặt được")
	run(s, Tuning.RIG_CD + 0.1)
	ok(k.charges == 1, "Kenza: nạp lại từng thiết bị")
	Skills.use(s, 1, k.pos, 0.0)
	ok(s.gs.size() == 2, "Kenza: tối đa 2 thiết bị trên sàn, cái cũ nhất bị gỡ")
	s = make(4)
	k = s.ps[1]
	far(s, 1)
	k.pos = Vector2(600, 305)
	s.ps[1].on = true
	Skills.use(s, 1, k.pos, 0.0)
	var trap := s.gs[0].pos
	k.pos = trap + Vector2(-130, 0)
	run(s, 0.6)
	var z := zed(s, trap + Vector2(30, 0))
	run(s, 0.6)
	ok(s.gs[0].fired and z.slow > 0.0, "Bẫy kẹp sập khi zombie dẫm vào và làm chậm")
	var x := z.pos.x
	run(s, 1)
	ok(absf(z.pos.x - x) < 14.0, "Zombie trong vùng bẫy đi rất chậm")
	s = make(4)
	k = s.ps[1]
	far(s, 1)
	k.rig = 1
	Skills.use(s, 1, Vector2(540, 305), 0.0)
	k.pos = Vector2(430, 305)
	z = zed(s, Vector2(470, 305))
	run(s, 1.4)
	ok(z.pos.x > 500.0 and k.hp == k.max_hp, "Mồi âm thanh kéo zombie rời khỏi người chơi")
	run(s, 2)
	ok(s.gs[0].hp < s.gs[0].hp_max, "Zombie đánh vào mồi")
	run(s, Tuning.DECOY_TIME)
	ok(s.gs.is_empty(), "Mồi hết giờ thì tắt")
	s = make(4)
	k = s.ps[1]
	far(s, 1)
	k.rig = 2
	Skills.use(s, 1, Vector2(540, 305), 0.0)
	k.pos = Vector2(430, 305)
	run(s, 0.6)
	z = zed(s, Vector2(565, 305))
	run(s, 0.1)
	ok(z.stun > 1.0 and z.hp == Tuning.Z_HP[0] - Tuning.PULSE_DMG, "Bẫy xung làm choáng và gây sát thương")
	run(s, 9)
	ok(s.gs.is_empty() or s.gs[0].count < Tuning.PULSE_COUNT, "Bẫy xung phóng đủ 3 lần thì hỏng")

func _bucker() -> void:
	var s := make(4)
	var b := s.ps[2]
	Skills.use(s, 2, b.pos, 0.0)
	ok(b.boost == 0.0, "Bucker: chưa đầy cuồng nộ thì không kích hoạt được")
	var z := zed(s, b.pos + Vector2(80, 0))
	s.shoot(2, b.pos, 0.0)
	run(s, 0.3)
	ok(b.rage > 0.0 and z.hp == Tuning.Z_HP[0] - Tuning.BULLET_DMG, "Bucker: bắn trúng thì tích cuồng nộ")
	b.rage = 100.0
	Skills.use(s, 2, b.pos, 0.0)
	z.hp = 200
	z.pos = b.pos + Vector2(80, 0)
	s.shoot(2, b.pos, 0.0)
	run(s, 0.3)
	ok(z.hp == 200 - int(Tuning.BULLET_DMG * Tuning.RAGE_DMG), "Đang cuồng nộ: đạn mạnh hơn")
	s.zs.clear()
	run(s, Tuning.RAGE_TIME)
	ok(b.boost == 0.0 and b.after > 0.0, "Hết cuồng nộ thì kiệt sức")
	Skills.rage(b, 50)
	ok(b.rage == 0.0, "Đang kiệt sức không tích được cuồng nộ")
	run(s, Tuning.TIRED_TIME)
	ok(b.after == 0.0, "Kiệt sức tự hết")

func _renna() -> void:
	var s := make(4)
	var r := s.ps[3]
	Skills.use(s, 3, r.pos, 0.0)
	ok(r.boost > 0.0, "Renna: Adrenaline kích hoạt")
	run(s, Tuning.RUSH_TIME + 0.1)
	r.grace = 0.0
	s._hurt(r, 20)
	ok(r.hp == 50, "Renna: sau Adrenaline nhận 1,5 lần sát thương")
	r.grace = 0.0
	r.flags = Sim.F_ROLL
	ev.clear()
	s._hurt(r, 20)
	ok(r.hp == 50 and heard("reflex") == 1, "Renna: né đúng lúc bị đánh thì có Phản xạ")
	var f := s.ps[0]
	f.flags = Sim.F_ROLL
	s._hurt(f, 20)
	ok(heard("reflex") == 1, "Nhân vật khác né không có Phản xạ")
	r.flags = 0
	r.state = Sim.DOWNED
	r.cd = 0.0
	r.boost = 0.0
	Skills.use(s, 3, r.pos, 0.0)
	ok(r.boost == 0.0, "Đang gục không dùng được kỹ năng")

func _zombies() -> void:
	var s := make(4)
	far(s, 1)
	var p := s.ps[1]
	p.pos = Vector2(500, 305)
	var a := zed(s, Vector2(620, 305), 2)
	var b := zed(s, Vector2(645, 305), 0)
	s.harm(a, 999, 0, 0.0, a.pos)
	run(s, 0.3)
	ok(b.hp <= 0 or not b in s.zs, "Zombie nổ bị bắn chết: nổ lan sang zombie bên cạnh")
	ok(p.hp == p.max_hp, "Đứng xa vụ nổ thì an toàn")
	ok(s.ps[0].kills == 2, "Người bắn được tính cả zombie chết vì nổ")
	s = make(4)
	far(s, 1)
	p = s.ps[1]
	zed(s, p.pos + Vector2(40, 0), 2)
	run(s, 2.2)
	ok(p.hp == p.max_hp - Tuning.BOOM_DMG_PLAYER, "Zombie nổ tới gần thì tự nổ, gây sát thương")
	s.round_no = 1
	var kinds := {}
	for i in 200:
		kinds[s._pick_kind()] = true
	ok(not kinds.has(2) and kinds.has(3) and kinds.has(4), "Tầng 1 chưa có zombie nổ, đã có Kẻ phun axit và Kẻ vồ")
	s.round_no = 5
	for i in 900:
		kinds[s._pick_kind()] = true
	ok(kinds.size() == 8 and kinds.has(8) and not kinds.has(9), "Tầng 5 có đủ 8 loại, có Kẻ Xé Thịt")
	s = make(4)
	s.booms.append([0.5, Vector2(100, 100), -1])
	s.to_spawn = 0
	run(s, 0.1)
	ok(s.phase == Sim.PLAY, "Chờ vụ nổ cuối xong mới qua tầng")

func _settings() -> void:
	Settings.path = "user://test_settings.cfg"
	Settings.reset(["keys", "music", "fps"])
	ok(Settings.rebind("skill", "k%d" % KEY_T) == "" and Settings.key_name("skill") == "T", "Đổi phím kỹ năng sang T")
	ok(Settings.rebind("reload", "k%d" % KEY_E) == "use" and Settings.keys.use == "k%d" % KEY_R, "Gán trùng thì hai việc đổi phím cho nhau")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_E
	ok(InputMap.event_is_action(e, "reload") and not InputMap.event_is_action(e, "use"), "Phím mới có tác dụng ngay")
	e.physical_keycode = KEY_ESCAPE
	ok(Settings.code_of(e) == "", "Không cho gán phím Esc")
	Settings.rebind("skill", "k%d" % KEY_SHIFT)
	e.physical_keycode = KEY_SHIFT
	ok(InputMap.event_is_action(e, "skill") and not InputMap.event_is_action(e, "dodge"), "Shift hết là phím né phụ khi gán cho việc khác")
	Settings.put("music", 0)
	ok(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "Nhạc 0% thì tắt hẳn")
	Settings.keys = {}
	Settings.v = {}
	Settings.read()
	ok(Settings.v.music == 0 and Settings.keys.reload == "k%d" % KEY_E, "Cài đặt được lưu và đọc lại")
	var c := ConfigFile.new()
	c.set_value("game", "music", "hỏng")
	c.set_value("keys", "use", "xyz")
	c.save(Settings.path)
	Settings.read()
	ok(Settings.v.music == 55 and Settings.keys.use == Settings.KEYS.use, "File cài đặt hỏng thì dùng mặc định")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
