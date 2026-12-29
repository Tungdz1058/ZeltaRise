class_name SaveGame
## File lưu của host. Một file cho phòng chơi chung, một file riêng cho chơi đơn.
## Người chơi được nhận ra bằng mã băm, không lưu mã danh tính thật.
const VERSION := 7

static func path(solo: bool) -> String:
	return "user://save_%s%s.json" % ["solo" if solo else "team", Dev.a.get("profile", "")]

static func write(solo: bool, d: Dictionary) -> bool:
	var o := d.duplicate(true)
	o["v"] = VERSION
	return put(path(solo), o)

## Ghi ra file tạm rồi mới thay file cũ. keep: giữ file cũ làm bản dự phòng.
static func put(to: String, o: Dictionary, keep := false) -> bool:
	var tmp := to + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(o, "\t"))
	f.close()  # ghi xong hẳn mới thay file cũ, để mất điện giữa chừng không hỏng file
	if keep and FileAccess.file_exists(to):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(to), ProjectSettings.globalize_path(to + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(to)) == OK

static func parse(from: String) -> Dictionary:
	var j := JSON.new()
	if not FileAccess.file_exists(from) or j.parse(FileAccess.get_file_as_string(from)) != OK or not j.data is Dictionary:
		return {}
	return j.data

static func erase(solo: bool) -> void:
	if FileAccess.file_exists(path(solo)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(solo)))

## Trả về {} nếu không có file, file hỏng hoặc khác phiên bản.
static func read(solo: bool) -> Dictionary:
	var r := parse(path(solo))
	if r.is_empty():
		return {}
	var next := _int(r, "next", 1, Tuning.LAST, 0)
	if not _int(r, "v", 0, 999, 0) in [1, 2, 3, 4, 5, 6, VERSION] or next < 2 or not r.get("players") is Array:
		return {}
	var o := {"next": next, "core_given": r.get("core_given") == true, "players": [], "drops": [], "tf": _int(r, "tf", 0, 99999, 0), "upg": [0, 0, 0, 0], "store": _bag(r.get("store")), "fresh": r.get("fresh") == true, "diff": _int(r, "diff", 0, 2, 0), "looted": _int(r, "looted", 0, 0xffff, 0), "sandbox": r.get("sandbox") == true, "time": _int(r, "time", 0, 999999, 0)}
	if r.get("upg") is Array and r.upg.size() in [3, 4]:  # trước bản 0.9 chưa có kho chung
		for i: int in r.upg.size():
			o.upg[i] = clampi(int(r.upg[i]), 0, Tuning.UPG_COST[i].size()) if r.upg[i] is float else 0
	for p: Variant in r.players:
		if p is Dictionary and o.players.size() < 8:
			o.players.append(_player(p))
	if r.get("drops") is Array:
		for d: Variant in r.drops:
			if d is Array and d.size() == 3 and d.all(func(x: Variant) -> bool: return x is float) and o.drops.size() < 60:
				o.drops.append([int(d[0]) if int(d[0]) in [0, 1, 2, 3, 4, 7, 8, 9, Items.D_GOO] else 0, clampf(d[1], 0, Arena.W * Arena.T), clampf(d[2], 0, Arena.H * Arena.T)])
	return o if o.players.size() > 0 else {}

static func _int(d: Dictionary, k: String, lo: int, hi: int, def: int) -> int:
	var x: Variant = d.get(k)
	return clampi(int(x), lo, hi) if x is float or x is int else def

static func _bag(x: Variant) -> Array:
	var o := Items.empty()
	if x is Array and x.size() <= Items.COUNT:  # trước bản 1.2 túi chỉ có 15 loại
		for i in x.size():
			o[i] = clampi(int(x[i]), 0, 999) if x[i] is float else 0
	return o

## Bản cũ chỉ có súng trường, Medkit và lựu đạn để riêng.
static func _old_bag(p: Dictionary) -> Array:
	var o := Items.empty()
	o[Items.AMMO] = _int(p, "reserve", 0, Tuning.G_RESERVE[0], 0)
	o[Items.MEDKIT] = _int(p, "medkits", 0, Tuning.MEDKIT_MAX, 0)
	o[Items.NADE] = _int(p, "nades", 0, Tuning.NADE_MAX, 0)
	for k in 3:
		o[k] = Tuning.START_MATS[k]
	return o

static func _fit(x: Variant) -> Array:
	var o := [0, 0, 0, 0, 0]
	if x is Array and x.size() == 5:
		for g in 5:
			for k: int in Items.parts(g):
				if x[g] is float and int(x[g]) & 1 << k:
					o[g] |= 1 << k
	return o

static func _guns(p: Dictionary) -> Array:
	var g: Variant = p.get("guns")
	var m: Variant = p.get("mags")
	var o := [[Items.RIFLE, -1], [_int(p, "mag", 0, Tuning.G_MAG[0], Tuning.G_MAG[0]), 0]]
	if g is Array and m is Array and g.size() == 2 and m.size() == 2 and (g + m).all(func(x: Variant) -> bool: return x is float):
		var a := clampi(int(g[0]), -1, 4)
		var b := clampi(int(g[1]), -1, 4)
		if a != b:
			o = [[a, b], [0, 0]]
			for k in 2:
				if o[0][k] >= 0:
					o[1][k] = clampi(int(m[k]), 0, Items.mag(o[0][k], _fit(p.get("fit"))))
	return o

static func _player(p: Dictionary) -> Dictionary:
	var held := _guns(p)
	return {"id": str(p.get("id", "")).left(24), "name": Net.clean_name(str(p.get("name", ""))),
		"hp": _int(p, "hp", 0, 200, 100), "guns": held[0], "mags": held[1], "fit": _fit(p.get("fit")),
		"bag": _bag(p.bag) if p.get("bag") is Array else _old_bag(p), "pack": _int(p, "pack", 0, 3, 0), "heavy": p.get("heavy") == true, "suit": p.get("suit") == true,
		"kills": _int(p, "kills", 0, 60000, 0), "saves": _int(p, "saves", 0, 9999, 0), "downs": _int(p, "downs", 0, 9999, 0), "score": _int(p, "score", 0, 99999, 0),
		"pc": _int(p, "pc", 0, 99999, 0), "vest": _int(p, "vest", 0, Tuning.VEST_HEAVY, 0),
		"core": p.get("core") == true}
