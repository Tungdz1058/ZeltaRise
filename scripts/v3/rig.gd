class_name Rig
## Nạp nhân vật và động tác. Bộ zombie lấy từ Mixamo, bộ người sống lấy từ Rocketbox, mọi người mẫu dùng chung tên xương.
const CLIPS := ["walk", "idle", "attack", "attack2", "run", "run2", "scream", "crawl", "bite", "neck", "eat", "death"]
const LOOPS := ["walk", "run", "run2", "idle", "crawl", "bite", "eat"]
static var lib := {}        # tên mô hình -> AnimationLibrary
static var scn := {}
static var skins := {}

static func short(n: String) -> String:
	return n.get_slice("_", 1) if n.begins_with("mixamorig") and n.count("_") == 1 else n.substr(n.find("_") + 1) if n.begins_with("mixamorig") else n

## id: mô hình, tex: bộ ảnh bề mặt, alive: người sống (động tác thường, da không bê bết máu).
static func make(id: String, tex := "", tint := Color.WHITE, alive := false) -> Node3D:
	if not scn.has(id):
		scn[id] = load("res://models/%s.scn" % id)
	var o: Node3D = scn[id].instantiate()
	var sk: Skeleton3D = o.find_children("*", "Skeleton3D", true, false)[0]
	var ap := AnimationPlayer.new()
	for x in o.find_children("*", "AnimationPlayer", true, false):
		x.free()
	o.add_child(ap)
	ap.root_node = ap.get_path_to(o) if o.is_inside_tree() else NodePath("..")
	if alive:
		if not lib.has("nguoi"):
			lib["nguoi"] = load("res://models/nguoi.res")
		ap.add_animation_library("", lib["nguoi"])
	else:
		if not lib.has(id):
			lib[id] = _build(o, sk)
		ap.add_animation_library("", lib[id])
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_dye(o, tex if tex != "" else id, tint, alive)
	return o

static func _build(o: Node3D, sk: Skeleton3D) -> AnimationLibrary:
	var path := String(o.get_path_to(sk))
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

static func _dye(o: Node3D, tex: String, tint: Color, alive: bool) -> void:
	for mi: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("mats"):
			var names: Array = mi.get_meta("mats")
			for k in names.size():
				mi.set_surface_override_material(k, skin(tex, names[k], tint, alive))
		else:
			mi.material_override = skin(tex, "", tint, alive)
		mi.set_instance_shader_parameter("seed", randf() * 9.0)
		mi.set_instance_shader_parameter("gore", randf_range(0.05, 0.36) if not alive else 0.0)
		mi.layers = 2
		mi.extra_cull_margin = 1.5

static func skin(tex: String, part: String, tint: Color, alive: bool) -> Material:
	var key := "%s%s%s%s" % [tex, part, tint, alive]
	if not skins.has(key):
		var f := tex + ("_" + part if part != "" else "")
		var hair := part.contains("opacity")
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/v3/%s.gdshader" % ("hair" if hair else "skin"))
		if ResourceLoader.exists("res://mat/%s_c.png" % f):
			for x: Array in [["c", "c"], ["n", "n"], ["m", "mr"]]:
				m.set_shader_parameter(x[0], load("res://mat/%s_%s.png" % [f, x[1]]))
		m.set_shader_parameter("noise", load("res://tex/noise.png"))
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("wet", 0.0 if alive else 0.75)
		m.set_shader_parameter("bright", 1.12)
		skins[key] = m
	return skins[key]
