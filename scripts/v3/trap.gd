class_name Trap
extends Node3D
## Khiên của Fort, thiết bị của Kenza, bẫy gai và mìn.
var v3: View3
var g: Gadget
var _k := 0
var _top: Node3D
var _ring: MeshInstance3D
var _t := 0.0

func _ready() -> void:
	_k = g.kind
	position = v3.at3(g.position)
	rotation.y = -g.ang
	var st := Geo.begin()
	Geo.uvk = 1.0
	st.set_color(Color(0.35, 0, 0))
	var c := Color(0.30, 0.33, 0.36)
	match _k:
		Skills.SHIELD:      # hàng tấm chắn chống bạo động dựng trên chân sắt
			var l: float = Tuning.SHIELD_LEN / 16.0
			var n := 4
			for i in n:
				var z := (i - (n - 1) * 0.5) * l / n
				Geo.block(st, Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0, 0.78, z)), Vector3(0.045, 1.5, l / n * 0.97), 0.02)
				st.set_color(Color(0.75, 0, 0))
				Geo.block(st, Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0.03, 0.9, z)), Vector3(0.03, 0.10, l / n * 0.8), 0.008)
				Geo.block(st, Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0.03, 0.35, z)), Vector3(0.03, 0.10, l / n * 0.8), 0.008)
				Geo.block(st, Transform3D(Basis(Vector3.BACK, -0.62), Vector3(-0.32, 0.36, z)), Vector3(0.04, 0.95, 0.04), 0.008)
				st.set_color(Color(0.35, 0, 0))
			c = Color(0.20, 0.26, 0.34)
		Skills.SPIKES:
			for i in 40:
				var a := i * 2.4
				var r := sqrt(i / 40.0) * Tuning.SPIKE_RADIUS / 16.0 * 0.9
				Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 + randf_range(-0.25, 0.25)), Vector3(cos(a) * r, 0.09, sin(a) * r)), 0.018, 0.002, 0.19, 5, false)
			Geo.block(st, Transform3D(Basis(), Vector3(0, 0.012, 0)), Vector3(1.0, 0.024, 1.0), 0.006)
		Skills.MINE:
			Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0)), 0.17, 0.15, 0.09, 22)
			Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.105, 0)), 0.06, 0.05, 0.03, 16)
			c = Color(0.24, 0.27, 0.16)
		_:
			for i in 3:
				var a := i * TAU / 3.0
				Geo.block(st, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.45), Vector3(sin(a) * 0.16, 0.18, cos(a) * 0.16)), Vector3(0.03, 0.42, 0.03), 0.006)
			Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.46, 0)), 0.10, 0.09, 0.24, 18)
			Geo.tube(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.62, 0)), 0.045, 0.045, 0.12, 14)
	Geo.uvk = 5.0
	Geo.done(st, Kit.metal(c, 0.4), self)
	var tone: Color = {Skills.SNARE: Color("59e6d8"), Skills.DECOY: Color("f2d14d"), Skills.PULSE: Color("99ebff"), Skills.MINE: Color("ff5a4a")}.get(_k, Color(0.85, 0.87, 0.9))
	if _k != Skills.SHIELD and _k != Skills.SPIKES:
		var s := SphereMesh.new()
		s.radius = 0.035
		s.height = 0.07
		_top = Kit.mesh(self, s, Kit.flat(tone, 5.0), Transform3D(Basis(), Vector3(0, 0.70 if _k != Skills.MINE else 0.13, 0)), false)
	var r: float = {Skills.SNARE: Tuning.SNARE_RADIUS, Skills.SPIKES: Tuning.SPIKE_RADIUS, Skills.MINE: Tuning.MINE_TRIGGER, Skills.PULSE: Tuning.PULSE_RADIUS, Skills.DECOY: 40.0}.get(_k, 0.0)
	if r > 0.0:
		_ring = v3.ground_mark(0.0, g.position, Vector2.ONE * r / 16.0, Color(tone, 0.25))

func _exit_tree() -> void:
	if is_instance_valid(_ring):
		_ring.queue_free()

func _process(dt: float) -> void:
	if not is_instance_valid(g):
		return
	_t += dt
	if _top:
		_top.visible = fmod(_t, 0.55 if _k == Skills.DECOY else 1.2) < 0.25 or _k in [Skills.SNARE, Skills.PULSE]
	var wave: float = g._wave
	position = v3.at3(g.position) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.02 * g._shake
	if _ring:
		var tone: Color = {Skills.SNARE: Color("59e6d8"), Skills.DECOY: Color("f2d14d"), Skills.PULSE: Color("99ebff"), Skills.MINE: Color("ff5a4a")}.get(_k, Color(0.85, 0.87, 0.9))
		var on := 0.0
		match _k:
			Skills.SNARE:
				on = 0.55 if g.fired else 0.12
			Skills.PULSE:
				on = (1.0 - wave) * 0.9
			Skills.DECOY:
				on = (1.0 - wave) * 0.5
			_:
				on = 0.16
		v3.mark_fill(_ring, wave if _k in [Skills.PULSE, Skills.DECOY] else 0.0, Color(tone, on))
