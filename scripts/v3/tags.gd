class_name Tags
extends Control
## Tên và thanh máu đồng đội, thanh máu tinh anh, dấu nhắc nổi trong không gian, tâm ngắm của súng ngắm.
var v3: View3
var _font: Font = UI.font()

func _process(_dt: float) -> void:
	queue_redraw()

func _text(p: Vector2, t: String, z: int, c: Color) -> void:
	var w := _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	draw_string_outline(_font, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, 6, Color(0, 0, 0, 0.75 * c.a))
	draw_string(_font, p - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)

func _bar(p: Vector2, w: float, k: float, c: Color, h := 5.0) -> void:
	draw_rect(Rect2(p.x - w * 0.5 - 1, p.y - 1, w + 2, h + 2), Color(0.04, 0.05, 0.07, 0.8))
	draw_rect(Rect2(p.x - w * 0.5, p.y, w * clampf(k, 0.0, 1.0), h), c)

func _draw() -> void:
	var g := v3.game
	if v3.film or g.story:
		return
	for a: Actor in g.actors.values():
		if a.me or not a.visible and a.state != Sim.OUT or Actor.plain:
			continue
		var w := v3.at3(a.position, 2.12 + v3.lift(a) if a.state == Sim.NORMAL else 0.9)
		if not v3.shown(w) or a.state == Sim.OUT and not a.keep:
			continue
		var p := v3.cam.unproject_position(w)
		var far := w.distance_to(v3.eye)
		var fade := clampf(1.6 - far / 40.0, 0.45, 1.0)
		var c := Color(Tuning.COLORS[a.chr], fade)
		_text(p - Vector2(0, 10), a.who, 16, c)
		if a.state == Sim.NORMAL:
			_bar(p - Vector2(0, 5), 56, float(a.hp) / a.max_hp, Color(UI.GREEN if a.hp > a.max_hp * 0.35 else UI.RED, fade))
			if a.tox > 0.02:
				_bar(p + Vector2(0, 3), 56, a.tox, Color(Swamp.TOXIC, fade), 3.0)
			if a.flags & Sim.F_DUTY:
				_text(p - Vector2(0, 30), "ĐANG LÀM NHIỆM VỤ", 12, Color("7be0ff"))
			if a.prog > 0.0:
				draw_arc(p - Vector2(0, 46), 10, -PI / 2, -PI / 2 + TAU * a.prog, 24, UI.GREEN, 4.0)
		elif a.state == Sim.DOWNED:
			_text(p - Vector2(0, 30), "CỨU!", 18, UI.RED)
			draw_arc(p - Vector2(0, 56), 11, 0, TAU, 28, Color(0, 0, 0, 0.6), 6.0)
			draw_arc(p - Vector2(0, 56), 11, -PI / 2, -PI / 2 + TAU * (a.prog if a.prog > 0.0 else clampf(a.bleed / 30.0, 0, 1)), 28, UI.GREEN if a.prog > 0.0 else UI.RED, 4.0)
	for e: EliteView in g.elites.values():
		var w := v3.at3(e.position, 3.05)
		if v3.shown(w) and w.distance_to(v3.eye) < 40.0:
			var p := v3.cam.unproject_position(w)
			_bar(p, 110, e.hp, Color("5fc48a") if e is ReviverView and e.slimy else UI.RED, 6.0)
			if e is ReviverView and e.state == Reviver.LIE:
				var k: float = e.rise / e.rise_n
				draw_arc(p + Vector2(0, 40), 22, 0, TAU, 36, Color(0, 0, 0, 0.6), 8.0)
				draw_arc(p + Vector2(0, 40), 22, -PI / 2, -PI / 2 + TAU * k, 36, Color("ff7a3a") if k > 0.35 or fmod(v3._t, 0.2) < 0.1 else Color.WHITE, 6.0)
	v3.things.icons(self)
	if v3.scope() > 0.75:
		_scope()

## Kính ngắm: vòng đen quanh, chữ thập mảnh.
func _scope() -> void:
	var s := size
	var m := s * 0.5
	var r := s.y * 0.46
	var n := 64
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var far := s.length()
		draw_colored_polygon(PackedVector2Array([m + Vector2.from_angle(a) * r, m + Vector2.from_angle(b) * r, m + Vector2.from_angle(b) * far, m + Vector2.from_angle(a) * far]), Color.BLACK)
	draw_arc(m, r, 0, TAU, 96, Color(0, 0, 0, 0.9), 10.0)
	draw_arc(m, r - 8, 0, TAU, 96, Color(0, 0, 0, 0.35), 14.0)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(m + d * 6, m + d * r, Color(0, 0, 0, 0.9), 1.5)
		draw_line(m + d * r * 0.45, m + d * r, Color(0, 0, 0, 0.95), 4.0)
	for i in range(1, 5):
		draw_line(m + Vector2(-5, i * 22), m + Vector2(5, i * 22), Color(0, 0, 0, 0.9), 1.5)
	draw_circle(m, 1.8, Color(1.0, 0.15, 0.1))
