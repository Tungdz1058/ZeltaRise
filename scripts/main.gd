extends Node
## Chuyển qua lại giữa menu và trận đấu.
var _view: Node

func _ready() -> void:
	Net.game_started.connect(_to_game)
	Net.left.connect(_to_menu)
	_to_menu("")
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
