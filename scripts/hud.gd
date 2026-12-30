class_name Hud
extends Control
var main: Node3D
var font: Font = load("res://ui.ttf")
var hurt := 0.0
var _dirs: Array = []
var mark := 0.0
var mark_head := false
var note := ""
var note_t := 0.0
var sub := ""
var prompt := ""
var prog := 0.0
var _t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func pain(from: Vector3) -> void:
	hurt = 1.0
	_dirs.append([from, 1.2])

func say(t: String, s := "", l := 4.0) -> void:
	note = t
	sub = s
	note_t = l

func _process(dt: float) -> void:
	_t += dt
	hurt = maxf(0.0, hurt - dt * 1.6)
	mark = maxf(0.0, mark - dt * 5.0)
	note_t -= dt
	for d: Array in _dirs.duplicate():
		d[1] -= dt
		if d[1] <= 0.0:
			_dirs.erase(d)
	queue_redraw()

func _tx(p: Vector2, t: String, s: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string_outline(font, p, t, al, w, s, 6, Color(0, 0, 0, c.a * 0.85))
	draw_string(font, p, t, al, w, s, c)

func _draw() -> void:
	if main.player == null or main.state == main.MENU:
		return
	var s := size
	var c := s * 0.5
	var p: Player = main.player
	if p.hp > 0 and not main.over:
		if not p.inp.aim:
			var g := 5.0 + p.spread * 16.0 + (10.0 if p.gun.gi == 1 else 0.0) + Vector2(p.vel.x, p.vel.z).length() * 1.4
			for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(c + d * g, c + d * (g + 7.0), Color(1, 1, 1, 0.65), 2.0)
		elif p.gun.gi == 0 and p.gun.aim > 0.85 and p.load_t <= 0.0:   # chấm đỏ trong kính ngắm
			draw_circle(c, 5.5, Color(1.0, 0.1, 0.05, 0.16))
			draw_circle(c, 2.0, Color(1.0, 0.22, 0.12, 0.95))
		if mark > 0.0:
			var m := Color(1, 0.25, 0.2, mark) if mark_head else Color(1, 1, 1, mark * 0.9)
			for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(c + d * 8.0, c + d * (15.0 if mark_head else 12.0), m, 2.5)
	for d: Array in _dirs:
		var v: Vector3 = d[0] - p.position
		var an := atan2(v.x, v.z) - p.yaw
		var o := Vector2(-sin(an), cos(an))
		var q := c + o * 130.0
		var n := o.orthogonal()
		draw_colored_polygon(PackedVector2Array([q + n * 34, q - n * 34, q + o * 16.0]), Color(0.85, 0.05, 0.03, minf(0.75, d[1])))
	# La bàn: vạch đỏ là cầu dao chưa bật, vạch xanh là thang máy.
	var red := Color(0.9, 0.2, 0.16)
	draw_line(Vector2(c.x - 170, 34), Vector2(c.x + 170, 34), Color(1, 1, 1, 0.22), 1.0)
	draw_line(Vector2(c.x, 28), Vector2(c.x, 40), Color(1, 1, 1, 0.4), 1.0)
	var to: Array = []
	if main.stage == 0:
		for b: Dictionary in main.world.breakers:
			if not b.on:
				to.append([b.at, red])
	else:
		var l: Vector2 = main.world.lift.get_center()
		to.append([Vector3(l.x, 0, l.y), Color(0.3, 1.0, 0.45)])
	for a: Array in to:
		var v: Vector3 = a[0] - p.position
		var an := wrapf(p.yaw - atan2(-v.x, -v.z), -PI, PI)
		var x := c.x + clampf(an / (PI * 0.5), -1.0, 1.0) * 170.0
		draw_rect(Rect2(x - 2, 25, 4, 18), a[1])
		_tx(Vector2(x - 40, 60), "%dm" % roundi(Vector2(v.x, v.z).length()), 14, Color(a[1], 0.85), HORIZONTAL_ALIGNMENT_CENTER, 80)
	var tone := Color(0.93, 0.9, 0.82)
	_tx(Vector2(36, s.y - 64), "MÁU", 18, Color(tone, 0.6))
	_tx(Vector2(36, s.y - 28), str(ceili(p.hp)), 44, red if p.hp < 35 else tone)
	draw_rect(Rect2(120, s.y - 44, 170, 7), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(120, s.y - 44, 170 * p.hp / 100.0, 7), red if p.hp < 35 else Color(0.75, 0.14, 0.1))
	if p.sta < 99.0:
		draw_rect(Rect2(120, s.y - 32, 170 * p.sta / 100.0, 3), Color(0.6, 0.75, 0.85, 0.8))
	_tx(Vector2(120, s.y - 54), "Medkit x%d  [H]" % p.kits, 16, Color(tone, 0.75))
	var g2 := p.gun.gi
	_tx(Vector2(s.x - 336, s.y - 64), Gun.NAMES[g2], 18, Color(tone, 0.6), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	_tx(Vector2(s.x - 336, s.y - 28), "%d / %d" % [p.mags[g2], p.ammo[g2]], 40, red if p.mags[g2] <= Gun.MAG[g2] / 5 else tone, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if p.load_t > 0.0:
		_tx(Vector2(c.x - 150, c.y + 60), "Đang thay đạn", 16, Color(tone, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 300)
	elif p.heal > 0.0:
		_tx(Vector2(c.x - 150, c.y + 60), "Đang băng bó", 16, Color(0.6, 0.95, 0.65), HORIZONTAL_ALIGNMENT_CENTER, 300)
	_tx(Vector2(36, 46), main.goal(), 20, Color(tone, 0.92))
	if prompt != "":
		_tx(Vector2(c.x - 300, c.y + 96), prompt, 20, Color(1.0, 0.85, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 600)
		if prog > 0.0:
			draw_rect(Rect2(c.x - 90, c.y + 108, 180, 7), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(c.x - 90, c.y + 108, 180 * prog, 7), Color(1.0, 0.75, 0.3))
	if note_t > 0.0:
		var a := clampf(note_t, 0.0, 1.0)
		_tx(Vector2(0, s.y * 0.27), note, 46, Color(0.95, 0.55, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, s.x)
		_tx(Vector2(0, s.y * 0.27 + 36), sub, 20, Color(tone, a), HORIZONTAL_ALIGNMENT_CENTER, s.x)
	if Opt.v.fps:
		_tx(Vector2(s.x - 120, 30), "%d fps" % Engine.get_frames_per_second(), 16, tone)
