extends Node
## Mọi âm thanh. at() phát trong không gian nên nghe được hướng, ui() phát thẳng vào tai.
var bank := {}
var pool3: Array[AudioStreamPlayer3D] = []
var pool: Array[AudioStreamPlayer] = []
var guns: Array[AudioStreamPlayer] = []
var _g := 0
var amb := AudioStreamPlayer.new()
var mus := AudioStreamPlayer.new()
var heart := AudioStreamPlayer.new()
var heat := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	AudioServer.add_bus()
	AudioServer.set_bus_name(1, "World")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.75
	rv.damping = 0.55
	rv.wet = 0.16
	rv.dry = 0.95
	AudioServer.add_bus_effect(1, rv)
	AudioServer.add_bus()          # súng: chỉ thêm chút vang của nhà kho
	AudioServer.set_bus_name(2, "Gun")
	var gr := AudioEffectReverb.new()
	gr.room_size = 0.85
	gr.damping = 0.6
	gr.wet = 0.10
	gr.dry = 1.0
	gr.predelay_msec = 45.0
	AudioServer.add_bus_effect(2, gr)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())   # nhiều tiếng cùng lúc không bị rè
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Gun"
		add_child(p)
		guns.append(p)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "World"
		p.unit_size = 5.0
		p.max_distance = 60.0
		p.attenuation_filter_cutoff_hz = 6500
		add_child(p)
		pool3.append(p)
	for i in 28:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	for x: Array in [[amb, "amb1.ogg", -9.0], [mus, "factory_b.ogg", -80.0]]:
		x[0].stream = load("res://snd/" + x[1])
		x[0].stream.loop = true
		x[0].volume_db = x[2]
		add_child(x[0])
		x[0].play()

func get_s(n: String) -> AudioStream:
	if not bank.has(n):
		bank[n] = load("res://snd/%s.wav" % n)
	return bank[n]

func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	for p in pool3:
		if not p.playing:
			p.stream = get_s(n)
			p.global_position = pos
			p.volume_db = db
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.play()
			return

func gun(n: String, db := 0.0, pitch := 1.0) -> void:
	var p := guns[_g]
	_g = (_g + 1) % guns.size()
	p.stream = get_s(n)
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

func ui(n: String, db := 0.0, pitch := 1.0) -> void:
	for p in pool:
		if not p.playing:
			p.stream = get_s(n)
			p.volume_db = db
			p.pitch_scale = pitch
			p.play()
			return

func _process(dt: float) -> void:
	mus.volume_db = lerpf(mus.volume_db, linear_to_db(maxf(0.0001, heat)) - 7.0, minf(1.0, dt * 1.2))
