extends SceneTree
## Tay cầm súng: cẳng tay và bàn tay, hai mảng vật liệu (ống tay áo, găng).
func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/home/claude/fps_src/out/arms.json"))
	var root: Node3D = load("res://models/runner.scn").instantiate()
	var sk: Skeleton3D = root.get_node("Skeleton3D")
	var old: MeshInstance3D = sk.get_node("body")
	for s in ["Left", "Right"]:
		var am := ArrayMesh.new()
		for p in ["sleeve", "glove"]:
			var x: Dictionary = d[s + p]
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var V := PackedVector3Array()
			var N := PackedVector3Array()
			var U := PackedVector2Array()
			for i in range(0, x.P.size(), 3):
				V.append(Vector3(x.P[i], x.P[i + 1], x.P[i + 2]))
				N.append(Vector3(x.N[i], x.N[i + 1], x.N[i + 2]))
				U.append(Vector2.ZERO)
			var I := PackedInt32Array()
			for i in range(0, x.I.size(), 3):
				I.append_array([int(x.I[i]), int(x.I[i + 2]), int(x.I[i + 1])])
			a[Mesh.ARRAY_VERTEX] = V
			a[Mesh.ARRAY_NORMAL] = N
			a[Mesh.ARRAY_TEX_UV] = U
			a[Mesh.ARRAY_BONES] = PackedInt32Array(x.B)
			a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(x.W)
			a[Mesh.ARRAY_INDEX] = I
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var m := MeshInstance3D.new()
		m.name = s
		m.mesh = am
		m.skin = old.skin
		sk.add_child(m)
		m.owner = root
		m.skeleton = NodePath("..")
	old.free()
	root.name = "arms"
	var ps := PackedScene.new()
	ps.pack(root)
	print(ResourceSaver.save(ps, "res://models/arms.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
