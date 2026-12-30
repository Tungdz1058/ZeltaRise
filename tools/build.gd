extends SceneTree
## Dựng zombie từ dữ liệu thô (lưới, trọng số, khung xương) thành cảnh dùng được trong game.
func _init() -> void:
	for n in OS.get_cmdline_user_args():
		_make(n)
	quit()
func _make(n: String) -> void:
	var d := "/home/claude/fps_src/out/"
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + n + "_sk.json"))
	var f := FileAccess.open(d + n + ".bin", FileAccess.READ)
	var nv := int(j.nv)
	var nt := int(j.nt)
	var p := f.get_buffer(nv * 12).to_vector3_array()
	var nn := f.get_buffer(nv * 12).to_vector3_array()
	var uv := f.get_buffer(nv * 8).to_vector2_array()
	var b := f.get_buffer(nv * 16).to_int32_array()
	var w := f.get_buffer(nv * 16).to_float32_array()
	var ix := f.get_buffer(nt * 12).to_int32_array()
	var st := SurfaceTool.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = ix
	st.create_from_arrays(a)
	st.generate_tangents()
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	im.generate_lods(25.0, 60.0, [])
	if n == "runner":      # mô hình gốc 30 nghìn tam giác, lấy bản một nửa làm chuẩn
		var a2 := im.get_surface_arrays(0)
		for k in im.get_surface_lod_count(0):
			if im.get_surface_lod_indices(0, k).size() / 3 < 17000:
				a2[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, k)
				break
		var s2 := SurfaceTool.new()
		s2.create_from_arrays(a2)
		s2.deindex()
		s2.index()
		im = ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, s2.commit_to_arrays())
		im.generate_lods(25.0, 60.0, [])
		print("chuan ", im.get_surface_arrays(0)[Mesh.ARRAY_INDEX].size() / 3)
	print(n, " lod ", im.get_surface_lod_count(0), " ", range(im.get_surface_lod_count(0)).map(func(k: int) -> int: return im.get_surface_lod_indices(0, k).size() / 3))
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
		var r: Array = o.rot
		var t := Transform3D(Basis(Vector3(r[0], r[1], r[2]), Vector3(r[3], r[4], r[5]), Vector3(r[6], r[7], r[8])).orthonormalized(), Vector3(o.o[0], o.o[1], o.o[2]))
		sk.set_bone_rest(k, t)
		sk.set_bone_pose(k, t)
		r = o.gr
		var g := Transform3D(Basis(Vector3(r[0], r[1], r[2]), Vector3(r[3], r[4], r[5]), Vector3(r[6], r[7], r[8])).orthonormalized(), Vector3(o.go[0], o.go[1], o.go[2]))
		skin.add_bind(k, g.affine_inverse())
	var mi := MeshInstance3D.new()
	mi.name = "body"
	mi.mesh = im.get_mesh()
	mi.skin = skin
	sk.add_child(mi)
	mi.owner = root
	mi.skeleton = NodePath("..")
	var ps := PackedScene.new()
	ps.pack(root)
	print(ResourceSaver.save(ps, "res://models/%s.scn" % n, ResourceSaver.FLAG_COMPRESS))
