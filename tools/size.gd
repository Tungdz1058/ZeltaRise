extends SceneTree
func _init() -> void:
	for d in DirAccess.get_directories_at("res://props"):
		var f := "res://props/%s/%s_1k.gltf" % [d, d]
		var s: PackedScene = load(f)
		if s == null:
			print(d, " LOI")
			continue
		var o: Node = s.instantiate()
		var ab := AABB()
		var t := 0
		var l := []
		for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
			var x := Transform3D()
			var n: Node = m
			while n is Node3D:
				x = n.transform * x
				n = n.get_parent()
			var b := x * m.get_aabb()
			ab = b if t == 0 else ab.merge(b)
			t += m.mesh.get_faces().size() / 3
			l.append(String(m.name) + str(b.size.snappedf(0.01)) + str(b.position.snappedf(0.01)))
		print(d, " ", ab.position.snappedf(0.01), " ", ab.size.snappedf(0.01), " mat=", t, " ", ("" if l.size() < 2 else str(l).left(900)))
	for g in ["guns/zz_ak.glb", "guns/zz_spas.glb", "models/leaper.glb"]:
		var o: Node = load("res://" + g).instantiate()
		for m: Node in o.find_children("*", "", true, false):
			print(g, " ", m.name, " ", m.get_class(), " ", (m.mesh.get_surface_count() if m is MeshInstance3D else ""), " ", ((m as Node3D).transform if m is Node3D else ""))
	quit()
