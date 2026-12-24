extends Node
## Kiểm tra luật đã chốt. Chạy: godot --headless --path . res://tests/rules.tscn
var bad := 0
var n := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
	print(("ĐẠT   " if c else "HỎNG  ") + what)

func make(k: int) -> Sim:
	Net.mode = Net.HOST
	Net.solo = true  # không gửi mạng
	Net.saving = false
	Net.roster = [{}, {}, {}, {}]
	for i in k:
		Net.roster[i] = {"name": "P%d" % i, "char": i, "peer": i + 1}
	var s := Sim.new()
	s.setup(Net.roster)
	s.to_spawn = 5
	s._spawn_t = 9999.0
	for p in s.ps:
		p.pos = Vector2(500, 305)
	return s

func run(s: Sim, sec: float) -> void:
	for i in int(sec * 60):
		s.step(1.0 / 60.0)

func hit(s: Sim, p: Sim.P) -> void:
	p.grace = 0.0
	s._hurt(p, 999)

func clear(s: Sim) -> void:
	s.to_spawn = 0
	s.zs.clear()
	run(s, 0.05)

func _ready() -> void:
	var s := make(4)
	var a := s.ps[0]
	var b := s.ps[1]
	hit(s, a)
	ok(a.state == Sim.DOWNED, "Hết HP thì Downed")
	b.flags = Sim.F_USE
	b.medkits = 0
	run(s, 4)
	ok(a.state == Sim.DOWNED, "Không có Medkit thì không cứu được")
	b.medkits = 1
	run(s, 1.5)
	b.grace = 0.0
	s._hurt(b, 5)
	run(s, 0.1)
	ok(a.prog == 0.0 and b.medkits == 1, "Trúng đòn khi đang cứu: hủy tiến độ, không mất Medkit")
	run(s, 3.7)
	ok(a.state == Sim.NORMAL and a.hp == Tuning.REVIVE_HP and b.medkits == 0, "Cứu xong: đứng dậy với %d HP, mất 1 Medkit" % Tuning.REVIVE_HP)
	b.flags = 0
	hit(s, a)
	ok(absf(a.bleed - 22.0) < 0.1, "Gục lần 2: thời gian chờ còn 22 giây")
	run(s, 23)
	ok(a.state == Sim.OUT, "Hết giờ chờ thì Eliminated")
	run(s, 3)
	ok(a.state == Sim.OUT, "Eliminated không tự trở lại giữa Round")
	clear(s)
	ok(s.phase == Sim.REST and a.state == Sim.NORMAL and a.hp == Tuning.RETURN_HP, "Đội qua Round: Eliminated trở lại với %d HP" % Tuning.RETURN_HP)
	run(s, Tuning.REST_TIME + 0.1)
	ok(s.phase == Sim.PLAY and s.round_no == 2, "Hết giờ nghỉ thì sang Round 2")
	for p in s.ps:
		hit(s, p)
	ok(s.phase == Sim.WIPE, "Cả đội gục: thua")
	s = make(4)
	ok(s.round_no == 1 and s.ps[0].medkits == 1, "Chơi lại từ Round 1, mỗi người 1 Medkit")
	s.set_connected(2, false)
	hit(s, s.ps[2])
	ok(s.ps[2].state == Sim.NORMAL, "Người rớt mạng không bị đánh")
	hit(s, s.ps[0]); hit(s, s.ps[1]); hit(s, s.ps[3])
	ok(s.phase == Sim.WIPE, "Những người còn kết nối gục hết: thua")
	s = make(2)
	hit(s, s.ps[1])
	var t := s.ps[1].bleed
	s.ps[1].hp = 0
	s.set_connected(1, false)
	run(s, 5)
	ok(absf(s.ps[1].bleed - t) < 0.01, "Rớt mạng khi đang gục: đồng hồ dừng lại")
	s.set_connected(1, true)
	run(s, 1)
	ok(s.ps[1].bleed < t, "Vào lại: đồng hồ chạy tiếp")
	s = make(1)
	hit(s, s.ps[0])
	ok(s.phase == Sim.PLAY, "Chơi một mình, còn Medkit: chưa thua")
	s.ps[0].flags = Sim.F_USE
	run(s, 3.1)
	ok(s.ps[0].state == Sim.NORMAL and s.ps[0].medkits == 0, "Chơi một mình: tự dùng Medkit")
	hit(s, s.ps[0])
	ok(s.phase == Sim.WIPE, "Chơi một mình, hết Medkit: thua")
	s = make(4)
	s.round_no = Tuning.ROUNDS
	clear(s)
	ok(s.phase == Sim.WIN, "Qua Round cuối: thắng")
	var f := s.arena.flow([s.arena.starts[0]])
	var cut := 0
	for i in Arena.W * Arena.H:
		if s.arena.solid[i] == 0 and f[i] > 9999:
			cut += 1
	ok(cut == 0, "Mọi ô trống trên bản đồ đều đi tới được")
	var gate_ok := true
	for g in s.arena.gates:
		gate_ok = gate_ok and not s.arena.blocked(g.x - 9, g.y - 3, 4) and not s.arena.blocked(g.x + 9, g.y + 3, 4)
	ok(gate_ok, "Zombie không chui lên trong tường")
	print("%d/%d đạt" % [n - bad, n])
	get_tree().quit(bad)
