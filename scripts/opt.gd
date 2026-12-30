class_name Opt
static var v := {"diff": 1, "sens": 1.0, "vol": 0.8, "music": 0.8, "gamma": 1.0, "fov": 76.0, "gfx": 2, "auto": true, "dyn": true, "cap": 4, "vsync": true, "fps": false, "retro": 0, "kick": 1.0, "bob": 1.0, "full": true, "shadow": true}
static func load_all() -> void:
	var c := ConfigFile.new()
	if c.load("user://thu_fps3.cfg") == OK:
		for k: String in v:
			v[k] = c.get_value("o", k, v[k])
static func save() -> void:
	var c := ConfigFile.new()
	for k: String in v:
		c.set_value("o", k, v[k])
	c.save("user://thu_fps3.cfg")
