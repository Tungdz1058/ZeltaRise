extends Node
## Phát âm thanh, có tính khoảng cách tới camera; nhạc nền nhiều lớp và tiếng nền của từng khu vực.
## Phần lớn là bản thu thật, nguồn ghi ở assets/sfx/NGUON.md.
const NAMES := ["reload", "reload_smg", "reload_sniper", "empty", "roll", "down_m", "down_f", "pickup", "revive", "round", "clear", "lose", "groan0", "groan1", "groan2", "groan3", "groan4", "groan5",
	"boom", "barrier", "clang", "zap", "beep", "rage", "dash", "ready", "reflex", "fuse", "phoenix", "alarm", "repair", "sweep", "genlost", "saved",
	"roar", "slam", "break", "rush", "tink", "buy", "vote", "upgrade", "throw", "lift", "power", "siren", "spit", "stamp", "blip", "wrong", "shotgun", "sniper", "spike", "swap", "breath",
	"hiss", "burn", "bubble", "splash", "wave", "hum", "flame", "knock", "tick", "screech", "howler", "snarl", "gurgle", "chitter", "slime", "heart", "drip", "fuse_fat", "blast", "tread", "pump", "bolt", "far0", "far1", "far2", "far3", "far4", "far5"]
## Tiếng có nhiều bản thay phiên nhau để không nghe lặp.
const MANY := {"ak": 5, "sg": 3, "mp": 3, "sn": 3, "step": 6, "shot": 3, "smg": 3, "hit": 3, "kill": 3, "cough": 2, "shell": 4, "brass": 2, "hurt_fort": 4, "hurt_kenza": 4, "hurt_bucker": 4, "hurt_renna": 4}
const WHO := ["fort", "kenza", "bucker", "renna"]   # theo thứ tự nhân vật trong Skills
const LOADS := ["reload", "", "reload_smg", "reload_sniper", "reload_smg"]
const SONGS := {"menu": -11.9, "calm": -12.6, "boss": -9.5, "factory_a": -13.2, "factory_b": -9.9, "factory_c": -14.1, "swamp_a": -13.9, "swamp_b": -9.6, "swamp_c": -14.0, "amb1": -18.6, "amb2": -18.1}
const OWN := {"nha_may": "factory", "dam_lay": "swamp", "boss": "boss", "menu": "menu", "phong_nghi": "calm"}   # tên file trong thư mục nhac
var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _i := 0
var _last := {}
var _turn := {}
var _load := AudioStreamPlayer.new()
var ear := Vector2.ZERO
var _music := {}
var _own := {}             # nhạc riêng của người chơi, theo khu vực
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
	var cap := AudioEffectHardLimiter.new()   # to hơn một chút, nhiều tiếng cùng lúc cũng không vỡ
	cap.pre_gain_db = 5.0
	cap.ceiling_db = -0.8
	AudioServer.add_bus_effect(0, cap)
	for n: String in NAMES:
		_bank[n] = load("res://assets/sfx/%s.wav" % n)
	for n: String in MANY:
		for i: int in MANY[n]:
			_bank[n + str(i)] = load("res://assets/sfx/%s%d.wav" % [n, i])
	for i in 56:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
	_load.bus = &"SFX"
	add_child(_load)
	_room()
	for n: String in SONGS:
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % n)
		s.loop = true
		_song(n, s)
	own_music()

func _song(n: String, s: AudioStream) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = &"SFX" if n.begins_with("amb") else &"Music"
	p.volume_db = -80.0
	add_child(p)
	_music[n] = p
	_vol[n] = 0.0

## Thư mục nhạc riêng, nằm cạnh file game.
static func own_dir() -> String:
	if Dev.has("nhac"):
		return Dev.text("nhac")
	return ProjectSettings.globalize_path("res://build/nhac") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("nhac")

## Đọc lại thư mục nhac: nha_may, dam_lay, boss, menu, phong_nghi, đuôi .mp3, .ogg hoặc .wav. Có file nào thì bài đó thay nhạc của game.
func own_music() -> Array:
	for k: String in _own:
		_music["own_" + k].queue_free()
		_music.erase("own_" + k)
		_vol.erase("own_" + k)
	_own.clear()
	var dir := own_dir()
	for f: String in OWN:
		for ext: String in ["mp3", "ogg", "wav"]:
			var path := dir.path_join("%s.%s" % [f, ext])
			if not FileAccess.file_exists(path):
				continue
			var s: AudioStream = null
			match ext:
				"mp3":
					s = AudioStreamMP3.load_from_file(path)
				"ogg":
					s = AudioStreamOggVorbis.load_from_file(path)
				"wav":
					s = AudioStreamWAV.load_from_file(path)
			if s == null or s.get_length() < 1.0:
				continue
			if s is AudioStreamWAV:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				s.loop_end = int(s.get_length() * s.mix_rate)
			else:
				s.set("loop", true)
			_own[OWN[f]] = f
			_song("own_" + OWN[f], s)
			break
	return _own.values()

## Nhạc nền: "calm" (menu, phòng nghỉ), "battle" (đang đánh), "" là im lặng, chỉ còn tiếng nền.
func mood(m: String) -> void:
	_mood = m

## Vào một tầng. -1 là về menu.
func place(n: int) -> void:
	floor_no = n
	heat = 0.0
	danger = 0.0

## Bài đang cần: menu, calm, boss, factory, swamp hoặc rỗng.
func _want() -> String:
	match _mood:
		"calm":
			return "menu" if floor_no < 0 else "calm"
		"battle":
			return "boss" if floor_no in [5, 10] else "swamp" if floor_no >= 6 else "factory"
	return ""

func _goal(n: String, want: String) -> float:
	if n.begins_with("amb"):
		return 0.0 if floor_no < 0 else 1.0 if (n == "amb2") == (floor_no >= 6) else 0.0
	if n.begins_with("own_"):
		return 1.0 if n.substr(4) == want else 0.0
	if want == "" or _own.has(want):
		return 0.0
	if n == want:
		return 1.0
	if not n.begins_with(want + "_"):
		return 0.0
	match n.right(1):
		"b":
			return clampf((_heat - 0.18) * 3.0, 0.0, 1.0)
		"c":
			return clampf((_heat - 0.55) * 3.0, 0.0, 1.0)
	return 1.0

func _process(dt: float) -> void:
	_heat = move_toward(_heat, heat, dt * (0.30 if heat > _heat else 0.10))
	_quiet = move_toward(_quiet, 0.0, dt * 1.2)
	var want := _want()
	for n: String in _music:
		var p: AudioStreamPlayer = _music[n]
		var to := _goal(n, want)
		_vol[n] = move_toward(_vol[n], to, dt * (0.8 if to > _vol[n] else 0.55))
		var layer := n.begins_with("factory_") or n.begins_with("swamp_")
		var on: bool = _vol[n] > 0.001 or layer and n.begins_with(want + "_") and want != "" and not _own.has(want)
		if on and not p.playing:   # ba lớp nhạc đánh nhau phải chạy cùng nhịp
			var a: AudioStreamPlayer = _music[n.left(-1) + "a"] if layer else p
			p.play(a.get_playback_position() if a != p and a.playing else 0.0)
		elif not on and p.playing:
			p.stop()
		if p.playing:
			p.volume_db = linear_to_db(maxf(_vol[n], 0.0001)) + SONGS.get(n, -11.0) - _quiet * 5.0 - (danger * 4.0 if layer else 0.0)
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
			_far = randf_range(11.0, 24.0)
			play((["far0", "far1", "far2", "far3", "far4", "far5"] if floor_no < 6 else ["far1", "far4", "drip", "splash", "bubble"]).pick_random(), Vector2.INF, -9.0 if _heat < 0.4 else -14.0, 0.14)

## Bản 3D: tiếng phát ra từ đúng chỗ trong không gian, nên nghe được bên trái, bên phải, sau lưng.
var stage: View3
var _pool3: Array[AudioStreamPlayer3D] = []
var _guns: Array[AudioStreamPlayer] = []
var _i3 := 0
var _ig := 0
func _room() -> void:
	for x: Array in [[&"World", 0.75, 0.16, 20.0], [&"Gun", 0.85, 0.10, 45.0]]:
		AudioServer.add_bus()
		var k := AudioServer.bus_count - 1
		AudioServer.set_bus_name(k, x[0])
		AudioServer.set_bus_send(k, &"SFX")
		var rv := AudioEffectReverb.new()
		rv.room_size = x[1]
		rv.damping = 0.55
		rv.wet = x[2]
		rv.dry = 1.0
		rv.predelay_msec = x[3]
		AudioServer.add_bus_effect(k, rv)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = &"Gun"
		add_child(p)
		_guns.append(p)

## Độ vang theo từng nơi: nhà kho vang, hầm hẹp vang ngắn, ngoài trời gần như không vang.
func hall(n: int) -> void:
	var a: Array = [[0.3, 0.10], [0.80, 0.18], [0.78, 0.18], [0.70, 0.17], [0.50, 0.24], [0.85, 0.09], [0.6, 0.06], [0.7, 0.07], [0.5, 0.05], [0.45, 0.18], [0.9, 0.08], [0.3, 0.09]][clampi(n, 0, 11)]
	for b: Array in [[&"World", 1.0], [&"Gun", 0.6]]:
		var rv: AudioEffectReverb = AudioServer.get_bus_effect(AudioServer.get_bus_index(b[0]), 0)
		rv.room_size = a[0]
		rv.wet = a[1] * b[1]

## Tiếng chân theo mức người chơi chọn trong Cài đặt (60 là vừa).
func foot(db: float) -> float:
	var k: float = Settings.v.foot / 60.0
	return db + (linear_to_db(k * k) if k > 0.0 else -80.0)

func at3(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if stage == null:
		return
	if MANY.has(n):
		_turn[n] = (_turn.get(n, 0) + randi_range(1, MANY[n] - 1)) % MANY[n]
		n += str(_turn[n])
	if _pool3.size() < 34:
		var q := AudioStreamPlayer3D.new()
		q.bus = &"World"
		q.unit_size = 5.0
		q.max_distance = 70.0
		q.max_db = 6.0
		q.attenuation_filter_cutoff_hz = 6500
		add_child(q)
		_pool3.append(q)
	_i3 = (_i3 + 1) % _pool3.size()
	for k in _pool3.size():
		if not _pool3[(_i3 + k) % _pool3.size()].playing:
			_i3 = (_i3 + k) % _pool3.size()
			break
	var p := _pool3[_i3]
	p.stream = _bank[n]
	p.global_position = pos
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()

## Tiếng súng trên tay mình: phát thẳng, không qua không gian.
func gun(g: int) -> void:
	var n: String = ["ak", "sg", "mp", "sn", "flame"][g]
	if MANY.has(n):
		_turn[n] = (_turn.get(n, 0) + randi_range(1, MANY[n] - 1)) % MANY[n]
		n += str(_turn[n])
	_ig = (_ig + 1) % _guns.size()
	var p := _guns[_ig]
	p.stream = _bank[n]
	p.volume_db = [-5.0, 0.0, -7.0, 0.0, -8.0][g]
	p.pitch_scale = randf_range(0.985, 1.015)
	p.play()
	if g in [Items.SHOTGUN, Items.SNIPER]:
		_quiet = 1.0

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
	if stage and at != Vector2.INF and at.distance_to(ear) > 8.0:
		at3({"shot": "ak", "shotgun": "sg", "smg": "mp", "sniper": "sn"}.get(n, n), stage.at3(at, 1.2), db + (4.0 if n in ["groan0", "groan1", "groan2", "groan3", "groan4", "groan5", "snarl", "screech", "howler"] else 0.0), randf_range(1.0 - vary, 1.0 + vary))
		return
	if MANY.has(n):   # không phát lại bản vừa phát
		_turn[n] = (_turn.get(n, 0) + randi_range(1, MANY[n] - 1)) % MANY[n]
		n += str(_turn[n])
	_i = (_i + 1) % _pool.size()
	var p := _pool[_i]
	p.stream = _bank[n]
	p.volume_db = v
	p.pitch_scale = randf_range(1.0 - vary, 1.0 + vary)
	p.play()

## Tiếng kêu của một nhân vật khi trúng đòn hoặc gục.
func voice(chr: int, at: Vector2, down := false) -> void:
	if down:
		play("down_f" if chr == Skills.RENNA else "down_m", at, 0.0, 0.03)
	else:
		play("hurt_" + WHO[chr], at, 0.0, 0.05)

## Tiếng thay đạn của khẩu đang cầm. Bị ngắt giữa chừng thì tiếng cũng dừng.
func load_gun(g: int) -> void:
	_load.stream = _bank[LOADS[g]]
	_load.volume_db = -3.0
	_load.play()

func load_stop() -> void:
	_load.stop()
