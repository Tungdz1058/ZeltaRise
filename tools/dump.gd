extends SceneTree
func _init() -> void:
	for n in ["yaku"]:
		var o: Node = load("res://models/%s.fbx" % n).instantiate()
		var sk: Skeleton3D = o.find_children("*", "Skeleton3D", true, false)[0]
		var out := []
		for b in sk.get_bone_count():
			var r := sk.get_bone_rest(b)
			var g := sk.get_bone_global_rest(b)
			out.append({"n": sk.get_bone_name(b), "p": sk.get_bone_parent(b), "r": [r.basis.x.x, r.basis.y.x, r.basis.z.x, r.origin.x, r.basis.x.y, r.basis.y.y, r.basis.z.y, r.origin.y, r.basis.x.z, r.basis.y.z, r.basis.z.z, r.origin.z], "g": [g.origin.x, g.origin.y, g.origin.z]})
		var f := FileAccess.open("/tmp/sk_%s.json" % n, FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		var t := Transform3D()
		var x: Node = sk
		while x is Node3D:
			t = x.transform * t
			x = x.get_parent()
		print(n, " goc ", t)
	quit()
