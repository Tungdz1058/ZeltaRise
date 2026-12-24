extends Node
## Phát âm thanh, có tính khoảng cách tới camera.
var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _last := {}
var ear := Vector2.ZERO

func _ready() -> void:
	for n in ["shot", "hit", "kill", "reload", "empty", "roll", "hurt", "down", "pickup", "revive", "round", "clear", "lose", "groan0", "groan1", "groan2"]:
		_bank[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

func play(n: String, at := Vector2.INF, db := 0.0, vary := 0.08) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -999)) < 28:
		return
	var v := db - 6.0
	if at != Vector2.INF:
		var d := at.distance_to(ear)
		if d > 520.0:
			return
		v -= d / 22.0
	_last[n] = now
	_i = (_i + 1) % _pool.size()
	var p := _pool[_i]
	p.stream = _bank[n]
	p.volume_db = v
	p.pitch_scale = randf_range(1.0 - vary, 1.0 + vary)
	p.play()
