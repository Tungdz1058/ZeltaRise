extends Node
## Bấm phím và chuột giả để thử đường điều khiển thật.
func _k(c: Key, on := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = c
	e.keycode = c
	e.pressed = on
	Input.parse_input_event(e)
func _m(b: MouseButton, on := true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = on
	e.position = Vector2(640, 360)
	Input.parse_input_event(e)
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	var g: Node3D = get_parent()
	await _w(0.5)
	g.begin()
	await _w(0.3)
	var p: Player = g.player
	print("chuot ", Input.mouse_mode, " trang thai ", g.state)
	var a := p.position
	_k(KEY_W); _k(KEY_SHIFT)
	await _w(1.0)
	print("di ", p.position.distance_to(a), " the luc ", p.sta)
	_k(KEY_W, false); _k(KEY_SHIFT, false)
	var y := p.yaw
	var e := InputEventMouseMotion.new()
	e.relative = Vector2(200, 50)
	Input.parse_input_event(e)
	await _w(0.2)
	print("xoay ", p.yaw - y, " ", p.pitch)
	_m(MOUSE_BUTTON_LEFT)
	await _w(0.5)
	_m(MOUSE_BUTTON_LEFT, false)
	print("dan ", p.mags)
	_k(KEY_R); await _w(2.4); print("thay ", p.mags, p.ammo); _k(KEY_R, false)
	_k(KEY_2); await _w(0.6); print("sung ", p.gun.gi); _k(KEY_2, false)
	_m(MOUSE_BUTTON_LEFT); await _w(0.3); _m(MOUSE_BUTTON_LEFT, false); print("dan ", p.mags)
	_k(KEY_SPACE); await _w(0.05); print("luot ", p.dash); _k(KEY_SPACE, false)
	_k(KEY_F); await _w(0.1); print("den ", p.torch_on); _k(KEY_F, false)
	p.hp = 40; _k(KEY_H); await _w(2.0); print("mau ", p.hp, " kit ", p.kits); _k(KEY_H, false)
	var b: Dictionary = g.world.breakers[0]
	p.position = b.front
	_k(KEY_E); await _w(2.6); print("cau dao ", b.on); _k(KEY_E, false)
	_k(KEY_ESCAPE); await _w(0.2); print("dung ", g.state, " chuot ", Input.mouse_mode); _k(KEY_ESCAPE, false)
	var c: float = g.clock
	await _w(0.5); print("dong ho dung ", c == g.clock)
	await _w(0.1); _k(KEY_ESCAPE); await _w(0.2); print("tiep ", g.state); _k(KEY_ESCAPE, false)
	p.hp = 1; p.hurt(50, p.position + Vector3.ONE); await _w(3.4); print("chet ", g.state, " bang ", g.panel != null)
	g._restart(); await _w(0.5); print("lai ", g.state, " mau ", g.player.hp, " zombie ", g.zeds.size())
	g.stage = 2; g.player.position = Vector3(56, 0, 33.5); await _w(2.0); print("thang ", g.won, " bang ", g.panel != null)
	get_tree().quit()
