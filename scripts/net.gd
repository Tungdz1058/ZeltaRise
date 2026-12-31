extends Node
## Toàn bộ lời gọi mạng nằm ở đây. Gameplay không biết bên dưới là ENet,
## nên sau này đổi sang Steam chỉ cần thay _open_server() và _open_client().
signal roster_changed
signal joined_lobby
signal game_started(state: Dictionary)
signal left(reason: String)
signal link_changed(text: String)   # "" nghĩa là đã nối lại
signal event(ev: Array)
signal snapshot(b: PackedByteArray)

const PORT := 27015
const RETRY_MAX := 60

enum { OFF, HOST, CLIENT }
var mode := OFF
var solo := false
var in_game := false
var linked := false                 # máy khách: đã được host nhận
var my_slot := 0
var my_name := "Người chơi"
var my_char := 0
var my_vote := 0                     # phiếu bầu độ khó
var my_rig := 0                      # thiết bị của Kenza
var last_ip := ""
var token := ""
var roster: Array = [{}, {}, {}, {}] # mỗi ô: {name, char, rig, peer}; host giữ thêm {token}
var sim: Sim
var legacy := Legacy.new()          # tiến trình lâu dài; máy khách giữ bản sao
var open_all := false               # ván mới mở hết công thức để thử nghiệm
var tales := true                   # chiếu cảnh truyện; bài kiểm tra luật tắt đi
var watched: Array = []             # máy này đã xem những cảnh nào, để mở mục xem lại
var saving := true                  # bài kiểm tra tắt đi để không đụng file lưu thật
var resume := {}                    # file lưu của phòng, nếu có
var bytes_out := 0

var _tries := 0
var _retry_at := 0.0
var _dialing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_profile()
	multiplayer.peer_connected.connect(_peer_in)
	multiplayer.peer_disconnected.connect(_peer_out)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_link_lost)
	multiplayer.server_disconnected.connect(_link_lost)

func is_host() -> bool:
	return mode == HOST

# ---------- Hồ sơ người chơi ----------
func _cfg_path() -> String:
	return "user://profile%s.cfg" % Dev.a.get("profile", "")

func _load_profile() -> void:
	var c := ConfigFile.new()
	c.load(_cfg_path())
	my_name = Dev.a.get("name", c.get_value("me", "name", my_name))
	my_char = int(Dev.a.get("char", c.get_value("me", "char", 0)))
	my_rig = clampi(int(Dev.a.get("rig", c.get_value("me", "rig", 0))), 0, 2)
	my_vote = clampi(int(Dev.a.get("diff", c.get_value("me", "vote", 0))), 0, 2)
	open_all = Dev.has("open")
	start_reg = 1 if Dev.num("reg") == 2 else 0
	last_ip = c.get_value("me", "ip", "")
	watched = Array(str(c.get_value("me", "watched2", "")).split(",", false))
	token = c.get_value("me", "token", "")
	if token.length() != 32:
		token = Crypto.new().generate_random_bytes(16).hex_encode()
		save_profile()

var start_reg := 0         # khu vực host chọn cho lần chơi mới

func save_profile() -> void:
	var c := ConfigFile.new()
	c.set_value("me", "name", my_name)
	c.set_value("me", "char", my_char)
	c.set_value("me", "rig", my_rig)
	c.set_value("me", "vote", my_vote)
	c.set_value("me", "ip", last_ip)
	c.set_value("me", "watched2", ",".join(watched))
	c.set_value("me", "token", token)
	c.save(_cfg_path())

## Mã nhận dạng dùng trong file lưu, không suy ngược ra token được.
static func _pid(tok: String) -> String:
	return tok.sha256_text().left(16)

static func clean_name(s: String) -> String:
	s = s.strip_edges().strip_escapes().left(16)
	return s if s != "" else "Người chơi"

# ---------- Mở / đóng ----------
func _open_server() -> Error:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_server(int(Dev.num("port", PORT)), 6)
	if err == OK:
		multiplayer.multiplayer_peer = p
	return err

func _open_client(ip: String) -> Error:
	var p := ENetMultiplayerPeer.new()
	var err := p.create_client(ip, int(Dev.num("port", PORT)))
	if err == OK:
		multiplayer.multiplayer_peer = p
	return err

func host(alone := false, go_on := false) -> String:
	solo = alone
	resume = SaveGame.read(alone)
	legacy = Legacy.open(alone)
	if not alone and _open_server() != OK:
		return "Không mở được cổng %d. Có thể một phòng khác đang chạy trên máy này." % PORT
	mode = HOST
	my_slot = 0
	roster = [{"name": my_name, "char": my_char, "rig": my_rig, "vote": my_vote, "peer": 1, "token": token, "id": _pid(token)}, {}, {}, {}]
	save_profile()
	if alone:
		if go_on:
			start_game(resume)
		else:
			start_region(start_reg)
	else:
		joined_lobby.emit()
	return ""

func join(ip: String) -> void:
	last_ip = ip.strip_edges()
	save_profile()
	mode = CLIENT
	solo = false
	legacy = Legacy.new()
	linked = false
	_tries = 0
	_dial()

func _dial() -> void:
	_tries += 1
	_dialing = true
	_retry_at = 4.0
	_close_peer()
	if _open_client(last_ip) != OK:
		if not in_game:
			_quit_to_menu("Địa chỉ IP không hợp lệ.")

func _close_peer() -> void:
	var p := multiplayer.multiplayer_peer
	if p and not p is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer = null
		p.close()

func leave() -> void:
	if mode == HOST and not solo:
		for r: Dictionary in roster:
			if r.get("peer", 0) > 1:
				Door.refuse.rpc_id(r.peer, "Host đã đóng phòng.")
		await get_tree().create_timer(0.25).timeout
	_quit_to_menu("")

func _quit_to_menu(reason: String) -> void:
	mode = OFF
	in_game = false
	linked = false
	_dialing = false
	sim = null
	_close_peer()
	left.emit(reason)

func _process(dt: float) -> void:
	if mode != CLIENT or linked:
		return
	_retry_at -= dt
	if _retry_at > 0.0:
		return
	if _tries >= (RETRY_MAX if in_game else 3):
		_quit_to_menu("Không kết nối được tới %s.\nKiểm tra: host đã tạo phòng, cả hai cùng mạng Radmin VPN, tường lửa cho phép ZeltaRise, cả nhóm cùng phiên bản (máy này: %s)." % [last_ip, Door.version()])
		return
	if in_game:
		link_changed.emit("Mất kết nối. Đang vào lại (lần %d)..." % _tries)
	_dial()

func _link_lost() -> void:
	if mode != CLIENT:
		return
	Dev.say("link lost")
	linked = false
	_dialing = false
	_close_peer.call_deferred()
	_retry_at = minf(_retry_at, 1.0) if in_game else 1.0
	if in_game:
		link_changed.emit("Mất kết nối. Đang vào lại...")

func _tune_peer(id: int) -> void:
	var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if e and e.get_peer(id):
		e.get_peer(id).set_timeout(24, 6000, 12000)  # phát hiện rớt mạng sau 6-12 giây; máy yếu có lúc đứng vài giây khi nạp tầng

func _on_connected() -> void:
	_tune_peer(1)
	Door.hello.rpc_id(1, {"ver": Door.version(), "tune": Door.tune(), "token": token, "name": my_name, "char": my_char, "rig": my_rig, "vote": my_vote})

func _peer_in(id: int) -> void:
	if mode != HOST:
		return
	_tune_peer(id)
	await get_tree().create_timer(6.0).timeout
	if mode == HOST and slot_of(id) < 0 and id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _peer_out(id: int) -> void:
	if mode != HOST:
		return
	var s := slot_of(id)
	if s < 0:
		return
	Dev.say("slot %d offline" % s)
	if in_game:
		roster[s].peer = 0
		sim.set_connected(s, false)
	else:
		roster[s] = {}
	_push_roster()

func slot_of(peer: int) -> int:
	for i in 4:
		if roster[i].get("peer", 0) == peer:
			return i
	return -1

# ---------- Vào phòng ----------
func on_hello(id: int, info: Dictionary) -> void:
	if mode != HOST:
		return
	var ver := str(info.get("ver", "?")).left(12)
	if ver != Door.version():
		_turn_away(id, "Khác phiên bản: host dùng %s, bạn dùng %s. Cả nhóm cần cùng một bản." % [Door.version(), ver])
		return
	if str(info.get("tune", "")) != Door.tune():
		_turn_away(id, "File tuning.gd của bạn khác với host. Cả nhóm cần dùng cùng một file.")
		return
	var tok := str(info.get("token", ""))
	var nm := str(info.get("name", ""))
	var ch := int(info.get("char", 0)) if info.get("char") is int else 0
	var rig := int(info.get("rig", 0)) if info.get("rig") is int else 0
	if tok.length() != 32 or slot_of(id) >= 0:
		return
	var s := -1
	for i in 4:
		if roster[i].get("token", "") == tok:
			s = i
	if s == 0:
		_turn_away(id, "Máy này đang làm host rồi.")
		return
	if s > 0:
		var old: int = roster[s].peer
		if old > 1 and old in multiplayer.get_peers():
			roster[s].peer = 0
			_turn_away(old, "Bạn đã vào phòng từ một cửa sổ khác.")
	else:
		for i in range(1, 4):
			if roster[i].is_empty():
				s = i
				break
		if s < 0:
			_turn_away(id, "Phòng đã đủ 4 người.")
			return
		roster[s] = {"name": clean_name(nm), "char": _free_char(clampi(ch, 0, 3)), "rig": clampi(rig, 0, 2), "vote": clampi(int(info.get("vote", 0)) if info.get("vote") is int else 0, 0, 2), "token": tok, "id": _pid(tok)}
	roster[s].peer = id
	Dev.say("slot %d joined as peer %d" % [s, id])
	_welcome.rpc_id(id, s)
	_push_roster()
	if in_game:
		sim.set_connected(s, true)
		_start.rpc_id(id, sim.full_state(s))

func _turn_away(id: int, why: String) -> void:
	Door.refuse.rpc_id(id, why)
	await get_tree().create_timer(0.5).timeout
	if mode == HOST and id in multiplayer.get_peers():
		multiplayer.multiplayer_peer.disconnect_peer(id)

func _free_char(want: int) -> int:
	for k in 4:
		var c := (want + k) % 4
		if not _char_taken(c):
			return c
	return want

func _char_taken(c: int) -> bool:
	return roster.any(func(r: Dictionary) -> bool: return r.get("char", -1) == c)

func _push_roster() -> void:
	var pub: Array = []
	for r: Dictionary in roster:
		pub.append({} if r.is_empty() else {"name": r.name, "char": r.char, "rig": r.get("rig", 0), "vote": r.get("vote", 0), "peer": r.peer})
	for id in peers():
		_roster.rpc_id(id, pub)
	roster_changed.emit()

func peers() -> Array[int]:
	var o: Array[int] = []
	if mode == HOST and not solo:
		for r: Dictionary in roster:
			if r.get("peer", 0) > 1:
				o.append(r.peer)
	return o

func on_refused(why: String) -> void:
	if mode == CLIENT:
		_quit_to_menu.call_deferred(why)

@rpc("authority", "call_remote", "reliable", 2)
func _welcome(slot: int) -> void:
	my_slot = slot
	linked = true
	_tries = 0
	Dev.say("welcomed in slot %d" % slot)
	if in_game:
		link_changed.emit("")
	else:
		joined_lobby.emit()

@rpc("authority", "call_remote", "reliable", 2)
func _roster(r: Array) -> void:
	roster = r
	my_char = roster[my_slot].char
	roster_changed.emit()

func pick_char(c: int) -> void:
	if mode == HOST:
		_set_char(0, c)
	elif linked:
		_pick.rpc_id(1, c)

@rpc("any_peer", "call_remote", "reliable")
func _pick(c: int) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0:
		_set_char(s, c)

## Kenza đổi thiết bị ở phòng chờ.
func pick_rig(r: int) -> void:
	my_rig = r
	save_profile()
	if mode == HOST:
		_set_rig(0, r)
	elif linked:
		_rig.rpc_id(1, r)

@rpc("any_peer", "call_remote", "reliable")
func _rig(r: int) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0:
		_set_rig(s, r)

func _set_rig(s: int, r: int) -> void:
	if not in_game and r >= 0 and r < 3:
		roster[s].rig = r
		_push_roster()

## Bầu độ khó ở phòng chờ, hoặc bầu lại sau khi cả đội gục.
func pick_vote(d: int) -> void:
	my_vote = clampi(d, 0, 2)
	save_profile()
	if mode == HOST:
		_set_vote(0, my_vote)
	elif linked:
		_vote.rpc_id(1, my_vote)

@rpc("any_peer", "call_remote", "reliable")
func _vote(d: int) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0:
		_set_vote(s, d)

func _set_vote(s: int, d: int) -> void:
	if d >= 0 and d < 3 and (not in_game or sim.phase in [Sim.WIPE, Sim.WIN]):
		roster[s].vote = d
		_push_roster()

## Mức được nhiều phiếu nhất, hòa thì lấy mức thấp hơn. Người đang mất kết nối không tính.
func elected() -> int:
	var n := votes()
	return n.find(n.max())

## Cả đội gục: phiếu độ khó bắt đầu lại từ mức đang chơi, để không ai bầu gì thì độ khó giữ nguyên.
func keep_votes(d: int) -> void:
	if solo:
		my_vote = d
	for r: Dictionary in roster:
		if not r.is_empty():
			r.vote = d
	_push_roster()

## Host bấm chơi lại tầng vừa thua. Độ khó theo phiếu.
func retry() -> void:
	if mode != HOST or sim == null or sim.phase != Sim.WIPE:
		return
	var from := sim.again()
	from.diff = elected()
	start_game(from)

func votes() -> Array:
	var n := [0, 0, 0]
	for r: Dictionary in roster:
		if r.get("peer", 0) != 0:
			n[r.get("vote", 0)] += 1
	return n

func _set_char(s: int, c: int) -> void:
	if in_game or c < 0 or c > 3 or _char_taken(c):
		return
	roster[s].char = c
	if s == 0:
		my_char = c
	_push_roster()

# ---------- Trận đấu ----------
## Chơi mới từ đầu khu vực r (0 hoặc 1): tiền, súng, túi đồ về như lúc đầu, tiến trình lâu dài giữ nguyên.
## start_game dựng một tầng mới. from rỗng: chơi mới từ phòng nghỉ đầu tiên. Xem Sim.setup() để biết go và keep.
func start_region(r: int) -> void:
	start_game({"next": r * Tuning.ROUNDS + 1, "new": true} if r > 0 else {})

func start_game(from := {}, go := false, keep := {}) -> void:
	if mode != HOST:
		return
	if from.is_empty() or from.get("new") == true:  # chơi mới từ đầu một khu vực
		erase_progress()
		legacy.new_run()
		if Dev.has("floor"):  # thử thẳng một tầng
			from = {"next": clampi(int(Dev.num("floor")), 1, Tuning.LAST), "tf": int(Dev.num("tf"))}
			go = Dev.has("go")
	in_game = true
	sim = Sim.new()
	sim.setup(roster, from, go, keep)
	for id in peers():
		_start.rpc_id(id, sim.full_state(slot_of(id)))
	game_started.emit(sim.full_state(0))

@rpc("authority", "call_remote", "reliable", 2)
func _start(state: Dictionary) -> void:
	in_game = true
	game_started.emit(state)

func save_progress(d: Dictionary) -> void:
	if saving and d.get("next", 1) > 1 and not SaveGame.write(solo, d):
		event.emit(["nosave"])

func erase_progress() -> void:
	resume = {}
	if saving:
		SaveGame.erase(solo)

## Sự kiện quan trọng (chết, gục, nhặt đồ): luôn tới nơi, đúng thứ tự.
func send_event(ev: Array) -> void:
	for id in peers():
		_event.rpc_id(id, ev)
	event.emit(ev)
	if mode == HOST and sim:
		sim.voice.hear(sim, ev)
		sim.nerve.hear(sim, ev)

@rpc("authority", "call_remote", "reliable", 2)
func _event(ev: Array) -> void:
	if in_game:
		event.emit(ev)

## Ghi nhớ cảnh truyện đã xem trên máy này.
func watch(list: Array) -> void:
	var more := list.filter(func(k: String) -> bool: return Tale.NAMES.has(k) and not k in watched)
	if more.size() > 0:
		watched.append_array(more)
		if saving:
			save_profile()

## Hiệu ứng (tia đạn, trúng đòn): mất vài gói cũng không sao.
func send_fx(ev: Array, except := 0) -> void:
	for id in peers():
		if id != except:
			_fx.rpc_id(id, ev)
	event.emit(ev)
	if mode == HOST and sim:
		sim.voice.hear(sim, ev)
		sim.nerve.hear(sim, ev)

@rpc("authority", "call_remote", "unreliable", 3)
func _fx(ev: Array) -> void:
	if in_game:
		event.emit(ev)

func send_snapshot(b: PackedByteArray) -> void:
	for id in peers():
		_snap.rpc_id(id, b)
		bytes_out += b.size() + 40

@rpc("authority", "call_remote", "unreliable", 1)
func _snap(b: PackedByteArray) -> void:
	if in_game:
		snapshot.emit(b)

func send_state(b: PackedByteArray) -> void:
	if mode == HOST:
		sim.player_state(0, b)
	elif linked:
		_state.rpc_id(1, b)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _state(b: PackedByteArray) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0 and in_game:
		sim.player_state(s, b)

func send_shot(p: Vector2, ang: float, g: int, rise := 0.0, high := Tuning.EYE) -> void:
	if mode == HOST:
		sim.shoot(0, p, ang, g, rise, high)
	elif linked:
		_shot.rpc_id(1, p, ang, g, rise, high)

@rpc("any_peer", "call_remote", "reliable", 4)
func _shot(p: Vector2, ang: float, g: int, rise: float, high: float) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0 and in_game and p.is_finite() and is_finite(ang) and is_finite(rise) and is_finite(high):
		sim.shoot(s, p, ang, g, rise, clampf(high, 0.6, 2.8))

func send_skill(p: Vector2, ang: float) -> void:
	if mode == HOST:
		Skills.use(sim, 0, p, ang)
	elif linked:
		_skill.rpc_id(1, p, ang)

@rpc("any_peer", "call_remote", "reliable", 4)
func _skill(p: Vector2, ang: float) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0 and in_game and p.is_finite() and is_finite(ang):
		Skills.use(sim, s, p, ang)

## Mua đồ, bỏ phiếu, ném lựu đạn, mini game, cần cẩu.
func act(a: Array) -> void:
	if mode == HOST:
		sim.act(0, a)
	elif linked:
		_act.rpc_id(1, a)

@rpc("any_peer", "call_remote", "reliable", 4)
func _act(a: Array) -> void:
	var s := slot_of(multiplayer.get_remote_sender_id())
	if s > 0 and in_game and a.size() <= 3 and a.size() > 0 and a[0] is String:
		sim.act(s, a)

func ping_ms() -> int:
	if mode == CLIENT and linked:
		var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if e and e.get_peer(1):
			return int(e.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	return 0
