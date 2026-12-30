extends SceneTree
## Giảm số tam giác của đồ vật (bản gốc Poly Haven dày hơn mức một game bắn súng cần) và của zombie, giữ nguyên ảnh bề mặt.
const MAX := {"overhead_crane": 15000, "flood_lights": 9000, "modular_airduct_rectangular_01": 5000, "portable_generator": 9000, "caged_hanging_light": 1300, "old_military_crate": 3200, "metal_jerrycan": 1900, "cardboard_box_01": 700,
	"hand_truck": 4500, "modular_industrial_pipes_01": 5000, "korean_fire_extinguisher_01": 2600, "industrial_pastic_container": 2000, "worn_metal_rack": 2600, "utility_box_02": 3600, "plastic_crate_02": 2400, "propane_tank": 1900,
	"wooden_crate_02": 1700, "trashbag": 2400, "industrial_wall_lamp": 1900, "ammo_box": 2200, "medical_box": 2200, "old_tyre": 1600, "Barrel_01": 1700, "barrel_03": 1473, "cement_bag": 844}

static func cut(m: Mesh, keep: float) -> ArrayMesh:
	var o := ImporterMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(60.0, 60.0, [])
		var n := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in im.get_surface_lod_count(0):
			var q := im.get_surface_lod_indices(0, k)
			if absf(log(q.size() / (n * keep))) < absf(log(ix.size() / (n * keep))):
				ix = q
		a[Mesh.ARRAY_INDEX] = ix
		var st := SurfaceTool.new()     # bỏ các đỉnh không còn dùng
		st.create_from_arrays(a)
		st.deindex()
		st.index()
		o.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, m.surface_get_material(s))
	o.generate_lods(25.0, 60.0, [])
	return o.get_mesh()

static func own(n: Node, r: Node) -> void:
	for c in n.get_children():
		c.owner = r
		c.scene_file_path = ""
		own(c, r)

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://lite")
	for d: String in MAX:
		var o: Node3D = load("res://props/%s/%s_1k.gltf" % [d, d]).instantiate()
		var ms := o.find_children("*", "MeshInstance3D", true, false)
		var n := 0
		for m: MeshInstance3D in ms:
			n += m.mesh.get_faces().size() / 3
		var c := 0
		for m: MeshInstance3D in ms:
			var ma := m.mesh
			m.mesh = cut(ma, minf(1.0, float(MAX[d]) / n))
			c += m.mesh.get_faces().size() / 3
		o.scene_file_path = ""
		own(o, o)
		var p := PackedScene.new()
		p.pack(o)
		print(d, " ", n, " -> ", c, " ", ResourceSaver.save(p, "res://lite/%s.scn" % d, ResourceSaver.FLAG_COMPRESS))
	quit()
