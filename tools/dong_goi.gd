extends SceneTree
## Gom bề mặt (thư mục mat) thành build/ZeltaRise3D_du_lieu.pck: godot --headless --path . -s tools/dong_goi.gd
const BO := ["rusty_metal_sheet", "painted_metal_shutter", "corrugated_iron_02", "dirty_carpet", "wood_planks_dirt", "dirty_tiles", "worn_shutter"]
func _init() -> void:
	var p := PCKPacker.new()
	p.pck_start("res://build/ZeltaRise3D_du_lieu.pck")
	var n := 0
	for f in DirAccess.get_files_at("res://mat"):
		if not f.ends_with(".import") or BO.any(func(b: String) -> bool: return f.begins_with(b + "_")):
			continue
		var c := ConfigFile.new()
		c.load("res://mat/" + f)
		p.add_file("res://mat/" + f, "res://mat/" + f)
		for k in c.get_section_keys("remap"):
			if k.begins_with("path"):
				p.add_file(c.get_value("remap", k), c.get_value("remap", k))
				n += 1
	p.flush()
	print("goi %d be mat" % n)
	quit()
