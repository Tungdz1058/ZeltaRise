extends Node
## Chuyển qua lại giữa menu và trận đấu.
var _view: Node
## Nạp ngầm mô hình và bề mặt ngay từ màn hình chính, để vào trận không phải chờ. Giữ lại trong bộ nhớ (khoảng 1 GB).
static var ready_k := 0.0
static var _kept: Array = []
var _todo: PackedStringArray = []
var _busy: PackedStringArray = []
var _all := 0

func _fetch() -> void:
	for d in ["tex", "mat", "guns", "models", "lite"]:
		for f in ResourceLoader.list_directory("res://" + d):
			if f.get_extension() in ["png", "jpg", "glb", "scn", "res", "fbx"]:
				_todo.append("res://%s/%s" % [d, f])
	_all = _todo.size()

func _pull() -> void:
	for i in range(_busy.size() - 1, -1, -1):
		var st := ResourceLoader.load_threaded_get_status(_busy[i])
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_kept.append(ResourceLoader.load_threaded_get(_busy[i]))
			_busy.remove_at(i)
	while _busy.size() < 3 and not _todo.is_empty():
		var f := _todo[_todo.size() - 1]
		_todo.remove_at(_todo.size() - 1)
		if not ResourceLoader.has_cached(f) and ResourceLoader.load_threaded_request(f) == OK:
			_busy.append(f)
	ready_k = 1.0 - float(_todo.size() + _busy.size()) / maxf(1.0, _all)
	if ready_k >= 1.0:
		Dev.say("nap xong %d mon, %d MB" % [_kept.size(), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576])

func _ready() -> void:
	Net.game_started.connect(_to_game)
	Net.left.connect(_to_menu)
	_to_menu("")
	if DisplayServer.get_name() != "headless" and not Dev.has("shots"):
		_fetch()
	if Dev.has("solo"):
		Net.host.call_deferred(true, Dev.has("resume"))
	elif Dev.has("host"):
		Net.host.call_deferred()
	elif Dev.has("join"):
		Net.join.call_deferred(Dev.a["join"])

func _swap(n: Node) -> void:
	if _view:
		_view.queue_free()
	_view = n
	add_child(n)

func _to_menu(reason: String) -> void:
	Dev.say("menu " + reason)
	DisplayServer.cursor_set_custom_image(null) if DisplayServer.get_name() != "headless" else null
	var m := Menu.new()
	m.note = reason
	_swap(m)

func _to_game(state: Dictionary) -> void:
	Dev.say("game start round %d phase %d" % [state.round, state.phase])
	var g := Game.new()
	g.boot = state
	_swap(g)

func _process(_d: float) -> void:
	if _all > 0 and ready_k < 1.0:
		_pull()
	if Dev.has("autostart") and Net.is_host() and not Net.in_game and not Net.solo and Net.peers().size() + 1 >= int(Dev.num("autostart")):
		if Dev.has("resume"):
			Net.start_game(Net.resume)
		else:
			Net.start_region(Net.start_reg)
	if Net.in_game and Net.sim:
		if Dev.has("downslot") and Time.get_ticks_msec() > 9000:  # thử cứu người qua mạng
			var p := Net.sim.get_p(int(Dev.num("downslot")))
			Dev.a.erase("downslot")
			p.grace = 0.0
			Net.sim._hurt(p, 999)
		if Dev.has("once") and not Net.sim.phase in [Sim.PLAY, Sim.REST]:  # đo độ khó một tầng: xong hoặc thua là thoát
			get_tree().quit()
		if Dev.has("replay") and Net.sim.phase in [Sim.WIPE, Sim.WIN]:
			Dev.a.erase("replay")
			Net.retry() if Net.sim.phase == Sim.WIPE else Net.start_region(Items.reg)
