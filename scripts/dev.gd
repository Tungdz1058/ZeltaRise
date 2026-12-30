class_name Dev
## Cờ thử sau dấu --, chỉ dùng khi phát triển.
static var a := {}
static func _static_init() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--"):
			a[x.substr(2).get_slice("=", 0)] = x.get_slice("=", 1) if x.contains("=") else "1"
static func has(k: String) -> bool:
	return a.has(k)
static func num(k: String, d := 0.0) -> float:
	return float(a.get(k, d))
