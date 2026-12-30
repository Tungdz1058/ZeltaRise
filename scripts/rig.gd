class_name Rig
## Nạp nhân vật và động tác Mixamo. Mọi con dùng chung một bộ động tác.
const SKIN := ["yaku", "girl", "yaku"]
const CLIPS := ["walk", "idle", "attack", "attack2", "run", "run2", "death", "dying", "scream", "crawl", "runcrawl", "bite", "neck", "eat"]
const LOOPS := ["walk", "run", "run2", "idle", "crawl", "runcrawl", "bite", "eat"]
static var lib := {}        # tên nhân vật -> AnimationLibrary
static var scn := {}
static var skins := {}

static func short(n: String) -> String:
	return n.get_slice("_", 1) if n.begins_with("mixamorig") and n.count("_") == 1 else n.substr(n.find("_") + 1) if n.begins_with("mixamorig") else n

static func make(k: int, id: String, tint: Color) -> Node3D:
	if not scn.has(id):
		scn[id] = load("res://models/%s.scn" % id)
	var o: Node3D = scn[id].instantiate()
	var sk: Skeleton3D = o.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = null
	for x in o.find_children("*", "AnimationPlayer", true, false):
		ap = x
	if ap == null:
		ap = AnimationPlayer.new()
		o.add_child(ap)
	if not lib.has(id):
		lib[id] = _build(o, sk, ap)
	for l in ap.get_animation_library_list():
		ap.remove_animation_library(l)
	ap.add_animation_library("", lib[id])
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_dye(o, id, k, tint)
	return o

static func _build(o: Node3D, sk: Skeleton3D, ap: AnimationPlayer) -> AnimationLibrary:
	ap.root_node = ap.get_path_to(o)
	var root: Node = o
	var path := String(root.get_path_to(sk)) if root.is_ancestor_of(sk) else "."
	var name_of := {}
	for b in sk.get_bone_count():
		name_of[short(sk.get_bone_name(b))] = sk.get_bone_name(b)
	var hip := sk.get_bone_rest(sk.find_bone(name_of["Hips"])).origin.y
	var out := AnimationLibrary.new()
	for n: String in CLIPS:
		if not ResourceLoader.exists("res://models/%s.fbx" % n):
			continue
		var src: Node3D = load("res://models/%s.fbx" % n).instantiate()
		var sp: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
		var ss: Skeleton3D = src.find_children("*", "Skeleton3D", true, false)[0]
		var pick := "mixamo_com"
		for a in sp.get_animation_list():
			if a.contains("mixamo"):
				pick = a
		var an: Animation = sp.get_animation(pick).duplicate(true)
		var sh := 1.0
		for b in ss.get_bone_count():
			if short(ss.get_bone_name(b)) == "Hips":
				sh = ss.get_bone_rest(b).origin.y
		for t in range(an.get_track_count() - 1, -1, -1):
			var bn := short(String(an.track_get_path(t).get_concatenated_subnames()))
			if not name_of.has(bn):
				an.remove_track(t)
				continue
			an.track_set_path(t, NodePath("%s:%s" % [path, name_of[bn]]))
			if an.track_get_type(t) == Animation.TYPE_POSITION_3D:
				if bn != "Hips":
					an.remove_track(t)
					continue
				var c := an.track_get_key_count(t)
				var p0: Vector3 = an.track_get_key_value(t, 0)
				var p1: Vector3 = an.track_get_key_value(t, c - 1)
				for k in c:   # bỏ phần tự trôi tới, giữ phần lắc lư
					var q := float(k) / maxf(1.0, c - 1)
					var v: Vector3 = an.track_get_key_value(t, k)
					if n in LOOPS:
						v -= Vector3(lerpf(p0.x, p1.x, q), 0, lerpf(p0.z, p1.z, q))
					an.track_set_key_value(t, k, v * hip / sh)
		an.loop_mode = Animation.LOOP_LINEAR if n in LOOPS else Animation.LOOP_NONE
		out.add_animation(n, an)
		src.free()
	return out

## Mỗi con một sắc da và vết máu khác nhau, chung vật liệu theo bảng màu cho nhẹ.
static func _dye(o: Node3D, id: String, _k: int, tint: Color) -> void:
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		var key := "%s%s" % [id, tint]
		if not skins.has(key):
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/skin.gdshader")
			for x: String in ["c", "n"]:
				m.set_shader_parameter(x, load("res://mat/%s_%s.png" % [id, x]))
			m.set_shader_parameter("m", load("res://mat/%s_mr.png" % id))
			m.set_shader_parameter("noise", load("res://tex/noise.png"))
			m.set_shader_parameter("tint", tint)
			m.set_shader_parameter("wet", 0.75 if id == "walker" else 0.95)
			m.set_shader_parameter("bright", 1.15 if id == "walker" else 1.0)
			skins[key] = m
		mi.material_override = skins[key]
		mi.set_instance_shader_parameter("seed", randf() * 9.0)
		mi.set_instance_shader_parameter("gore", randf_range(0.0, 0.32) if id == "walker" else randf_range(0.1, 0.4))
		mi.layers = 2
		mi.extra_cull_margin = 1.5
