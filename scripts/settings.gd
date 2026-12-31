extends Node
## Cài đặt của riêng từng máy: âm thanh, phím, hình ảnh, trợ giúp. Lưu ở user://settings.cfg.
signal changed

const DEFAULTS := {
	"master": 80, "music": 55, "sfx": 90,
	"fullscreen": false, "vsync": true, "fps": 165, "bright": 100, "shadow": true, "gore": 2, "hud": 100, "shake": 100,
	"use_toggle": false, "mc": true, "replay": false, "cross_color": 0, "cross_size": 100,
	"sens": 100, "fov": 80, "gfx": 2, "dyn": true, "autog": true, "bob": 100, "foot": 60, "sit_toggle": false,
}
const GFX := ["Thấp", "Vừa", "Cao", "Rất cao"]
const CROSS := [Color("fff4d0"), Color("7bff9b"), Color("5fe1ff"), Color("ff6bd6"), Color("ffe14a")]
const ACTIONS := {
	"up": "Đi lên", "down": "Đi xuống", "left": "Sang trái", "right": "Sang phải",
	"shoot": "Bắn", "reload": "Nạp đạn", "dodge": "Né", "jump": "Nhảy", "sit": "Ngồi", "skill": "Kỹ năng", "use": "Cứu đồng đội", "heal": "Dùng Medkit",
	"nade": "Ném lựu đạn", "shop": "Mở xưởng",
	"gun1": "Súng thứ nhất", "gun2": "Súng thứ hai", "spike": "Đặt bẫy gai", "mine": "Đặt mìn", "bag": "Mở túi đồ", "aim": "Ngắm", "torch": "Đèn pin",
}
const KEYS := {
	"up": "k%d" % KEY_W, "down": "k%d" % KEY_S, "left": "k%d" % KEY_A, "right": "k%d" % KEY_D,
	"shoot": "m%d" % MOUSE_BUTTON_LEFT, "reload": "k%d" % KEY_R, "dodge": "k%d" % KEY_SHIFT, "jump": "k%d" % KEY_SPACE, "sit": "k%d" % KEY_CTRL,
	"skill": "k%d" % KEY_Q, "use": "k%d" % KEY_E, "heal": "k%d" % KEY_F,
	"nade": "k%d" % KEY_G, "shop": "k%d" % KEY_B,
	"gun1": "k%d" % KEY_1, "gun2": "k%d" % KEY_2, "spike": "k%d" % KEY_3, "mine": "k%d" % KEY_4, "bag": "k%d" % KEY_TAB, "aim": "m%d" % MOUSE_BUTTON_RIGHT, "torch": "k%d" % KEY_V,
}
## Phím phụ, chỉ có tác dụng khi chưa bị gán cho việc khác.
const SPARE := {"up": "k%d" % KEY_UP, "down": "k%d" % KEY_DOWN, "left": "k%d" % KEY_LEFT, "right": "k%d" % KEY_RIGHT, "sit": "k%d" % KEY_C}
const RESERVED := [KEY_ESCAPE, KEY_F3, KEY_F9, KEY_F11, KEY_ENTER]

var v := DEFAULTS.duplicate()
var keys := KEYS.duplicate()
var path := "user://settings.cfg"

func _enter_tree() -> void:
	ThemeDB.fallback_font = UI.font()
	for b: StringName in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for a: String in ACTIONS:
		InputMap.add_action(a)
	read()
	apply()

func read() -> void:
	var c := ConfigFile.new()
	c.load(path)
	for k: String in DEFAULTS:
		var x: Variant = c.get_value("game", k, DEFAULTS[k])
		v[k] = x if typeof(x) == typeof(DEFAULTS[k]) else DEFAULTS[k]
	for a: String in KEYS:
		var x := str(c.get_value("keys", a, KEYS[a]))
		keys[a] = x if to_event(x) else KEYS[a]
	if not c.has_section_key("keys", "jump"):  # phím mới của bản 3D 1.0.1: Space thành nhảy, né về Shift, trừ khi người chơi đã tự đổi
		if keys.dodge == "k%d" % KEY_SPACE:
			keys.dodge = ""
		for x: Array in [["jump", [KEY_SPACE, KEY_ALT, KEY_X, KEY_Z]], ["dodge", [KEY_SHIFT, KEY_ALT, KEY_X, KEY_Z]], ["sit", [KEY_CTRL, KEY_C, KEY_X, KEY_Z]]]:
			if x[0] == "dodge" and keys.dodge != "":
				continue
			keys[x[0]] = ""
			for k: int in x[1]:
				if not "k%d" % k in keys.values():
					keys[x[0]] = "k%d" % k
					break
	if not c.has_section_key("keys", "heal"):  # phím mới của bản 1.1.2: phím mặc định đã bị gán cho việc khác thì lấy phím còn trống
		for k: int in [KEY_F, KEY_H, KEY_C, KEY_X, KEY_V, KEY_T]:
			keys.heal = "k%d" % k
			if keys.values().count(keys.heal) == 1:
				break

func write() -> void:
	var c := ConfigFile.new()
	for k: String in v:
		c.set_value("game", k, v[k])
	for a: String in keys:
		c.set_value("keys", a, keys[a])
	c.save(path)

func put(k: String, x: Variant) -> void:
	v[k] = x
	apply()
	write()

func reset(group: Array) -> void:
	for k: String in group:
		if k == "keys":
			keys = KEYS.duplicate()
		else:
			v[k] = DEFAULTS[k]
	apply()
	write()

func apply() -> void:
	for p: Array in [[&"Master", "master"], [&"Music", "music"], [&"SFX", "sfx"]]:
		var i := AudioServer.get_bus_index(p[0])
		var x := clampf(v[p[1]] / 100.0, 0.0, 1.0)
		AudioServer.set_bus_mute(i, x <= 0.0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(x * x, 0.0001)))
	if DisplayServer.get_name() != "headless":
		if not Dev.has("shots"):
			var want := DisplayServer.WINDOW_MODE_FULLSCREEN if v.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			if full != v.fullscreen:
				DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = v.fps
	_bind()
	changed.emit()

# ---------- Phím ----------
func _bind() -> void:
	for a: String in ACTIONS:
		InputMap.action_erase_events(a)
		InputMap.action_add_event(a, to_event(keys[a]))
		if SPARE.has(a) and not SPARE[a] in keys.values():
			InputMap.action_add_event(a, to_event(SPARE[a]))

static func to_event(code: String) -> InputEvent:
	var n := code.substr(1).to_int()
	if n <= 0:
		return null
	if code.begins_with("k"):
		var e := InputEventKey.new()
		e.physical_keycode = n as Key
		return e
	if code.begins_with("m"):
		var e := InputEventMouseButton.new()
		e.button_index = n as MouseButton
		return e
	return null

## Mã phím từ một lần bấm; "" nếu không dùng được (Esc, F3, con lăn...).
static func code_of(e: InputEvent) -> String:
	if e is InputEventKey:
		var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		return "" if k in RESERVED or k == 0 else "k%d" % k
	if e is InputEventMouseButton:
		var b: int = e.button_index
		return "" if b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT] else "m%d" % b
	return ""

## Gán phím. Nếu phím đang dùng cho việc khác thì hai việc đổi phím cho nhau.
## Trả về tên việc bị đổi, hoặc "".
func rebind(a: String, code: String) -> String:
	var other := ""
	for b: String in keys:
		if b != a and keys[b] == code:
			other = b
			keys[b] = keys[a]
	keys[a] = code
	apply()
	write()
	return other

func key_name(a: String) -> String:
	return name_of(keys[a])

static func name_of(code: String) -> String:
	var n := code.substr(1).to_int()
	if code.begins_with("m"):
		return {1: "Chuột trái", 2: "Chuột phải", 3: "Chuột giữa"}.get(n, "Chuột %d" % (n - 3 if n > 7 else n))
	var k := n
	if DisplayServer.get_name() != "headless":
		var m := DisplayServer.keyboard_get_keycode_from_physical(n as Key)
		if m != 0:
			k = m
	return OS.get_keycode_string(k as Key)

func cursor() -> ImageTexture:
	var im: Image = (load("res://assets/img/crosshair.png") as Texture2D).get_image()
	im.convert(Image.FORMAT_RGBA8)
	var c: Color = CROSS[clampi(v.cross_color, 0, CROSS.size() - 1)]
	for y in im.get_height():
		for x in im.get_width():
			var p := im.get_pixel(x, y)
			if p.a > 0.0 and p.r > 0.5:
				im.set_pixel(x, y, c)
	var s := int(34 * v.cross_size / 100.0)
	im.resize(s, s, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(im)
