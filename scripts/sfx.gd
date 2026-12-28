extends Node
## Phát âm thanh, có tính khoảng cách tới camera; nhạc nền nhiều lớp và tiếng nền của từng khu vực.
const NAMES := ["shot", "hit", "kill", "reload", "empty", "roll", "hurt", "down", "pickup", "revive", "round", "clear", "lose", "groan0", "groan1", "groan2", "groan3", "groan4", "groan5",
	"boom", "barrier", "clang", "zap", "beep", "rage", "dash", "ready", "reflex", "fuse", "phoenix", "alarm", "repair", "sweep", "genlost", "saved",
	"roar", "slam", "break", "rush", "tink", "buy", "vote", "upgrade", "throw", "lift", "power", "siren", "spit", "stamp", "blip", "wrong", "shotgun", "smg", "sniper", "spike", "swap", "breath",
	"hiss", "burn", "bubble", "splash", "cough", "wave", "hum", "flame", "knock", "tick", "screech", "snarl", "gurgle", "chitter", "slime", "heart", "drip", "far0", "far1", "far2", "far3", "far4", "far5"]
const SONGS := {"menu": -10.0, "calm": -11.0, "boss": -9.0, "battle_a": -9.0, "battle_b": -9.5, "battle_c": -11.0, "amb1": -4.0, "amb2": -3.0}
const LAYERS := ["battle_a", "battle_b", "battle_c"]
var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _last := {}
var ear := Vector2.ZERO
var _music := {}
var _vol := {}             # mức đang phát của từng bài, 0 tới 1
var _mood := ""
var floor_no := -1         # tầng đang chơi, -1 là ở menu
var heat := 0.0            # 0 yên ắng, 1 cả đàn vây quanh
var danger := 0.0          # 0 khỏe, 1 sắp chết
var beat := 0.0            # nhịp tim đang đập tới đâu, để màn hình phập phồng theo
var _heat := 0.0
var _pulse := 0.0
var _far := 9.0
var _quiet := 0.0          # vừa có tiếng nổ lớn: nhạc nhỏ xuống một chút

func _ready() -> void:
	for n: String in NAMES:
		_bank[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 32:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
	for n: String in SONGS:
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % n)
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = &"SFX" if n.begins_with("amb") else &"Music"
		p.volume_db = -80.0
		add_child(p)
		_music[n] = p
		_vol[n] = 0.0

## Nhạc nền: "calm" (menu, phòng nghỉ), "battle" (đang đánh), "" là im lặng, chỉ còn tiếng nền.
func mood(m: String) -> void:
	_mood = m

## Vào một tầng. -1 là về menu.
func place(n: int) -> void:
	floor_no = n
	heat = 0.0
	danger = 0.0

func _goal(n: String) -> float:
	if n.begins_with("amb"):
		return 0.0 if floor_no < 0 else 1.0 if (n == "amb2") == (floor_no >= 6) else 0.0
	match _mood:
		"calm":
			return 1.0 if n == ("menu" if floor_no < 0 else "calm") else 0.0
		"battle":
			if floor_no in [5, 10]:
				return 1.0 if n == "boss" else 0.0
			match n:
				"battle_a":
					return 1.0
				"battle_b":
					return clampf((_heat - 0.18) * 3.0, 0.0, 1.0)
				"battle_c":
					return clampf((_heat - 0.55) * 3.0, 0.0, 1.0)
	return 0.0

func _process(dt: float) -> void:
	_heat = move_toward(_heat, heat, dt * (0.30 if heat > _heat else 0.10))
	_quiet = move_toward(_quiet, 0.0, dt * 1.2)
	for n: String in _music:
		var p: AudioStreamPlayer = _music[n]
		var to := _goal(n)
		_vol[n] = move_toward(_vol[n], to, dt * (0.8 if to > _vol[n] else 0.55))
		var on: bool = _vol[n] > 0.001 or n in LAYERS and _mood == "battle" and not floor_no in [5, 10]
		if on and not p.playing:   # ba lớp nhạc đánh nhau phải chạy cùng nhịp
			p.play(_music.battle_a.get_playback_position() if n in LAYERS and n != "battle_a" and _music.battle_a.playing else 0.0)
		elif not on and p.playing:
			p.stop()
		if p.playing:
			p.volume_db = linear_to_db(maxf(_vol[n], 0.0001)) + SONGS[n] - _quiet * 5.0 - (danger * 4.0 if n in LAYERS else 0.0)
	# Tim đập khi sắp chết
	beat = maxf(0.0, beat - dt * 3.4)
	if danger > 0.12:
		_pulse -= dt
		if _pulse <= 0.0:
			_pulse = lerpf(1.05, 0.62, danger)
			beat = 1.0
			play("heart", Vector2.INF, lerpf(-6.0, 5.0, danger), 0.02)
	# Tiếng xa trong nhà xưởng hoặc đầm lầy
	if floor_no >= 0 and _mood != "":
		_far -= dt
		if _far <= 0.0:
			_far = randf_range(7.0, 17.0)
			play("far%d" % (randi() % 6) if floor_no < 6 or randf() < 0.6 else "drip", Vector2.INF, -8.0 if _heat < 0.4 else -13.0, 0.14)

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
	if n in ["boom", "slam", "roar", "sniper", "stamp"] and v > -14.0:
		_quiet = 1.0
	_last[n] = now
	_i = (_i + 1) % _pool.size()
	var p := _pool[_i]
	p.stream = _bank[n]
	p.volume_db = v
	p.pitch_scale = randf_range(1.0 - vary, 1.0 + vary)
	p.play()
