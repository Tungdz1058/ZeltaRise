class_name SaveGame
## File lưu của host. Một file cho phòng chơi chung, một file riêng cho chơi đơn.
## Người chơi được nhận ra bằng mã băm, không lưu mã danh tính thật.
const VERSION := 4

static func path(solo: bool) -> String:
	return "user://save_%s%s.json" % ["solo" if solo else "team", Dev.a.get("profile", "")]

static func write(solo: bool, d: Dictionary) -> bool:
	var o := d.duplicate(true)
	o["v"] = VERSION
	var tmp := path(solo) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(o, "\t"))
	f.close()  # ghi xong hẳn mới thay file cũ, để mất điện giữa chừng không hỏng file
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path(solo))) == OK

static func erase(solo: bool) -> void:
	if FileAccess.file_exists(path(solo)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(solo)))

## Trả về {} nếu không có file, file hỏng hoặc khác phiên bản.
static func read(solo: bool) -> Dictionary:
	if not FileAccess.file_exists(path(solo)):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(path(solo))) != OK or not j.data is Dictionary:
		return {}
	var r: Dictionary = j.data
	var next := _int(r, "next", 1, Tuning.ROUNDS, 0)
	if not _int(r, "v", 0, 999, 0) in [1, 2, 3, VERSION] or next < 2 or not r.get("players") is Array:
		return {}
	var o := {"next": next, "core_given": r.get("core_given") == true, "players": [], "drops": [], "tf": _int(r, "tf", 0, 99999, 0), "upg": [0, 0, 0], "fresh": r.get("fresh") == true, "diff": _int(r, "diff", 0, 2, 0)}
	if r.get("upg") is Array and r.upg.size() == 3:
		for i in 3:
			o.upg[i] = clampi(int(r.upg[i]), 0, Tuning.UPG_COST[i].size()) if r.upg[i] is float else 0
	for p: Variant in r.players:
		if p is Dictionary and o.players.size() < 8:
			o.players.append(_player(p))
	if r.get("drops") is Array:
		for d: Variant in r.drops:
			if d is Array and d.size() == 3 and d.all(func(x: Variant) -> bool: return x is float) and o.drops.size() < 60:
				o.drops.append([clampi(int(d[0]), 0, 4), clampf(d[1], 0, Arena.W * Arena.T), clampf(d[2], 0, Arena.H * Arena.T)])
	return o if o.players.size() > 0 else {}

static func _int(d: Dictionary, k: String, lo: int, hi: int, def: int) -> int:
	var x: Variant = d.get(k)
	return clampi(int(x), lo, hi) if x is float or x is int else def

static func _player(p: Dictionary) -> Dictionary:
	return {"id": str(p.get("id", "")).left(24), "name": Net.clean_name(str(p.get("name", ""))),
		"hp": _int(p, "hp", 0, 200, 100), "medkits": _int(p, "medkits", 0, Tuning.MEDKIT_MAX, 0),
		"mag": _int(p, "mag", 0, Tuning.MAG, Tuning.MAG), "reserve": _int(p, "reserve", 0, Tuning.RESERVE_MAX, 0),
		"kills": _int(p, "kills", 0, 60000, 0), "saves": _int(p, "saves", 0, 9999, 0), "downs": _int(p, "downs", 0, 9999, 0),
		"pc": _int(p, "pc", 0, 99999, 0), "vest": _int(p, "vest", 0, Tuning.VEST_MAX, 0), "nades": _int(p, "nades", 0, Tuning.NADE_MAX, 0),
		"core": p.get("core") == true}
