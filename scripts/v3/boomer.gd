class_name Boomer
extends Node3D
## Zombie nổ: thân béo, động tác đi có sẵn trong mô hình, phồng lên trước khi nổ.
const K := 0.0268
var sk: Skeleton3D
var ap: AnimationPlayer
var clip := ""
var mesh: MeshInstance3D
var id := {}
var flinch := Vector2.ZERO
var swell := 0.0
static var _mts := {}

func _init(green := false) -> void:
	var o: Node3D = load("res://models/fat.glb").instantiate()
	add_child(o)
	scale = Vector3.ONE * K * randf_range(0.97, 1.05)
	o.find_child("Object_9", true, false).free()   # tấm nền của người làm mô hình
	sk = o.find_children("*", "Skeleton3D", true, false)[0]
	mesh = o.find_children("*", "MeshInstance3D", true, false)[0]
	ap = o.find_children("*", "AnimationPlayer", true, false)[0]
	clip = ap.get_animation_list()[0]
	ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for b in sk.get_bone_count():
		var p := sk.get_bone_name(b).split("_")
		id[sk.get_bone_name(b).trim_suffix("_" + p[-1]).trim_suffix("_" + p[-2])] = b
	if not _mts.has(green):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/v3/fat.gdshader")
		for x: Array in [["c", "fat_c"], ["n", "fat_n"], ["m", "fat_mr"]]:
			m.set_shader_parameter(x[0], load("res://mat/%s.png" % x[1]))
		m.set_shader_parameter("tint", Color(0.72, 0.95, 0.55) if green else Color.WHITE)
		m.set_shader_parameter("hot", Color(0.45, 0.95, 0.12) if green else Color(0.95, 0.62, 0.08))
		_mts[green] = m
	mesh.material_override = _mts[green]
	mesh.layers = 2
	mesh.extra_cull_margin = 20.0

func start() -> void:
	ap.play(clip)
	ap.advance(randf() * 2.0)

func pose(dt: float, speed: float) -> void:
	ap.speed_scale = clampf(speed / 0.75, 0.25, 2.2) if swell <= 0.0 else 0.2
	ap.advance(dt)
	flinch = flinch.lerp(Vector2.ZERO, minf(1.0, dt * 8.0))
	var b: int = id["Bip01_Spine1"]
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion.from_euler(Vector3(0, flinch.y * 0.5, flinch.x * 0.5 + swell * sin(Time.get_ticks_msec() * 0.05) * 0.03)))
	mesh.set_instance_shader_parameter("swell", swell)

func at(n: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(id[n]).origin

func segs() -> Array:
	var h := at("Bip01_Head")
	var o := [[h, h + Vector3(0, 0.13, 0), 0.14, 0], [at("Bip01_Spine"), at("Bip01_Neck"), 0.33, 1]]
	for s: String in ["L", "R"]:
		for x: Array in [["UpperArm", "Forearm", 0.10, 2], ["Forearm", "Hand", 0.08, 2], ["Thigh", "Calf", 0.14, 3], ["Calf", "Foot", 0.11, 3]]:
			o.append([at("Bip01_%s_%s" % [s, x[0]]), at("Bip01_%s_%s" % [s, x[1]]), x[2], x[3]])
	return o

func spot(n: String) -> Vector3:
	return at("Bip01_Head") + Vector3(0, 0.08, 0) if n in ["Head", "HeadTop_End", "Neck"] else at("Bip01_Spine2")
