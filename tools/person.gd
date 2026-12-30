extends SceneTree
## Dựng người mẫu nhiều mảnh (thân, đầu, mũ, tóc) từ dữ liệu của tools/dung/rocketbox.py thành cảnh .scn, và thư viện động tác người thường.
const D := "/home/claude/fps_src/out/"
func _init() -> void:
	for n in OS.get_cmdline_user_args():
		if n == "anim":
			_anim()
		else:
			_make(n)
	quit()

func _bs(r: Array) -> Basis:
	return Basis(Vector3(r[0], r[1], r[2]), Vector3(r[3], r[4], r[5]), Vector3(r[6], r[7], r[8])).orthonormalized()

func _make(n: String) -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(D + n + "_sk.json"))
	var f := FileAccess.open(D + n + ".bin", FileAccess.READ)
	var im := ImporterMesh.new()
	var names := []
	for s: Dictionary in j.surf:
		var nv := int(s.nv)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array()
		a[Mesh.ARRAY_BONES] = f.get_buffer(nv * 16).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(nv * 16).to_float32_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(int(s.nt) * 12).to_int32_array()
		if s.mat == "opacity" and int(s.nt) < 60 or String(s.mat).contains("pistol") or String(s.mat).contains("flashlight"):
			continue
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.generate_tangents()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, null, s.mat)
		names.append(s.mat)
	im.generate_lods(25.0, 60.0, [])
	var root := Node3D.new()
	root.name = n
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	root.add_child(sk)
	sk.owner = root
	var skin := Skin.new()
	for k in j.bones.size():
		var o: Dictionary = j.bones[k]
		sk.add_bone(o.n)
		if o.p >= 0:
			sk.set_bone_parent(k, int(o.p))
		var t := Transform3D(_bs(o.rot), Vector3(o.o[0], o.o[1], o.o[2]))
		sk.set_bone_rest(k, t)
		sk.set_bone_pose(k, t)
		skin.add_bind(k, Transform3D(_bs(o.gr), Vector3(o.go[0], o.go[1], o.go[2])).affine_inverse())
	var mi := MeshInstance3D.new()
	mi.name = "body"
	mi.mesh = im.get_mesh()
	mi.skin = skin
	mi.set_meta("mats", names)
	sk.add_child(mi)
	mi.owner = root
	mi.skeleton = NodePath("..")
	var ps := PackedScene.new()
	ps.pack(root)
	print(n, " ", names, " ", ResourceSaver.save(ps, "res://models/%s.scn" % n, ResourceSaver.FLAG_COMPRESS))

func _anim() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(D + "rb_anim.json"))
	var lib := AnimationLibrary.new()
	for c: String in j.clips:
		var d: Dictionary = j.clips[c]
		var an := Animation.new()
		an.length = (d.n - 1) / d.fps
		an.loop_mode = Animation.LOOP_LINEAR
		for b in j.names.size():
			var t := an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(t, NodePath("Skeleton3D:" + j.names[b]))
			for k in int(d.n):
				an.rotation_track_insert_key(t, k / d.fps, _bs(d.rot[k][b]).get_rotation_quaternion())
		var h := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(h, NodePath("Skeleton3D:mixamorig_Hips"))
		for k in int(d.n):
			an.position_track_insert_key(h, k / d.fps, Vector3(d.hip[k][0], d.hip[k][1], d.hip[k][2]))
		an.set_meta("hip", d.hip0)
		an.optimize(0.004, 0.004)
		lib.add_animation(c, an)
		print(c, " ", an.length, " ", an.get_track_count())
	print(ResourceSaver.save(lib, "res://models/nguoi.res", ResourceSaver.FLAG_COMPRESS))
