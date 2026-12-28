extends Node
## Phát âm thanh, có tính khoảng cách tới camera.
var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _last := {}
var ear := Vector2.ZERO
var _music := {}
var _mood := ""

func _ready() -> void:
	for n in ["shot", "hit", "kill", "reload", "empty", "roll", "hurt", "down", "pickup", "revive", "round", "clear", "lose", "groan0", "groan1", "groan2",
			"boom", "barrier", "clang", "zap", "beep", "rage", "dash", "ready", "reflex", "fuse",
			"phoenix", "alarm", "repair", "sweep", "genlost", "saved",
			"roar", "slam", "break", "rush", "tink", "buy", "vote", "upgrade", "throw", "lift", "power", "siren", "spit", "stamp", "blip", "wrong", "shotgun", "smg", "sniper", "spike", "swap", "breath",
			"hiss", "burn", "bubble", "splash", "cough", "wave", "hum", "flame", "knock"]:
		_bank[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
	for n: String in ["calm", "battle"]:
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % n)
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = &"Music"
		p.volume_db = -60.0
		add_child(p)
		_music[n] = p

## Chuyển nhạc nền mượt giữa "calm" (menu, phòng nghỉ) và "battle" (đang đánh).
func mood(m: String) -> void:
	if m == _mood:
		return
	_mood = m
	for n: String in _music:
		var p: AudioStreamPlayer = _music[n]
		var tw := create_tween()
		if n == m:
			if not p.playing:
				p.play()
			tw.tween_property(p, "volume_db", -9.0, 1.2).set_ease(Tween.EASE_OUT)
		else:
			tw.tween_property(p, "volume_db", -60.0, 2.0).set_ease(Tween.EASE_IN)
			tw.tween_callback(p.stop)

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
