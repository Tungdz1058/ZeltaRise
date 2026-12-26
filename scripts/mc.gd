class_name MC
extends Control
## Maestro Velvet, MC của đấu trường, và khung thoại có chân dung.
## Khung thoại không dừng trận: chữ tự chạy, Enter để bỏ qua. *chữ* được tô màu.
const NAME := "Maestro Velvet"
## Khóa: danh sách câu. Câu bắt đầu bằng "!" thì MC cười, "?" thì cau mặt.
const LINES := {
	"rest0": ["!Chào mừng quý vị khán giả! Tối nay ta có vài gương mặt... còn khá tươi.",
		"Ta là *Maestro Velvet*. Sống sót qua năm tầng, các ngươi được *tự do*. Hợp đồng ghi thế, hình như vậy.",
		"Tầng một, *Kho hàng*: bật đủ *3 cầu dao* để gọi thang máy, rồi cầm cự *30 giây*.",
		"!Một trong ba cái nối với còi báo động. Cái nào ư? Ta cũng đang cá cược đây.",
		"À, mỗi tầng ta có giấu một *két khóa* và một *tập tài liệu*. Lấy được thì *giữ mãi*, kể cả khi chết."],
	"rest1": ["Khán giả đòi hoàn tiền vì chưa ai chết. Tầng hai sẽ sửa sai.",
		"*Dây chuyền*: ta sẽ đưa ra *từng linh kiện một*. Người ôm đồ chậm, không bắn được, và *thơm phức* với lũ kia.",
		"Nên là: một người mang, *cả đội bảo vệ*. Bị vây thì cứ *ném* món đồ cho nhau.",
		"?Ghép xong sẽ có *Kẻ bọc thép* giáp đỏ. Súng không giết được nó. Chỉ có *máy dập lớn* thôi."],
	"rest2": ["Kẻ bọc thép đó là mẫu thử đắt nhất của... à, của đoàn xiếc.",
		"Tầng ba, *Phòng máy*: giữ *máy phát điện* qua *ba đợt*. Máy *không tự lành*: giữa các đợt có mười giây để *sửa*.",
		"?Máy sẽ *quá tải*. Một người chạy ra vặn *van đang sáng*, số còn lại giữ cho người đó sống.",
		"!Đợt cuối có bạn *bọc thép* ghé thăm. Nó *móc xích* đấy: bắn vào *dây xích* mà cứu nhau."],
	"rest3": ["Nhịp tim của các ngươi đẹp lắm. Ý ta là... trên bảng điểm.",
		"*Tầng hầm*: mã cổng ghi trên *giấy*, ta vứt đâu đó. Tìm bằng *đèn pin*, rồi *nối dây* hai trạm điện.",
		"?Trạm kêu rất to, chúng sẽ ùa ra *ba đợt*, mỗi đợt *một hướng*. Đứng trong *vòng sáng* mà chịu nhé.",
		"!Ta có tắt đèn cho thêm phần lãng mạn. Đừng tách nhau ra."],
	"rest4": ["Lâu lắm rồi mới có đội lên tới đây. Các quý ngài ở trên bắt đầu ghi chép.",
		"*Trạm biến áp*. Bạn diễn tối nay là *Mutated Brute*. Súng không xuyên được giáp nó.",
		"Dụ nó lao vào *cột điện*. Hết cột thì thả *container* lên đầu nó.",
		"?Đến lúc dùng cần cẩu, *Kẻ bọc thép* sẽ vào góp vui. Chia người ra mà lo, nếu còn đủ người."],
	"safe": ["!Ồ, *két của ta*! Bên trong có *bản vẽ*. Khoan to vào, cả sàn nghe thấy đấy."],
	"go1": ["Mời diễn viên ra sân khấu! *Ba cầu dao*, và đừng tin mấy cái container."],
	"go2": ["Coi chừng đầu. Máy dập ở đây *không phân biệt* người với hàng."],
	"go3": ["Đợt *một* bắt đầu. Máy mà tắt thì buổi diễn cũng tắt."],
	"go4": ["Mã cổng ở trên *giấy*. Giấy ở đâu à? Ta cũng quên rồi. *Soi đèn* mà tìm."],
	"hint4": ["Thôi được, khán giả bắt đầu ngáp. *Mũi tên xanh* đấy, tới phòng đó mà tìm."],
	"go5": ["Thưa quý vị, khoảnh khắc quý vị trả tiền để xem: *Mutated Brute*!"],
	"siren": ["!Đúng cái có *còi* rồi! Cả kho nghe thấy các ngươi đấy."],
	"call": ["Thang máy đang xuống. *30 giây*. Khán giả, xin mời đặt cược!"],
	"cage": ["*Lõi điện* nằm trong lồng. Hai cần gạt, giữ *cùng lúc*. Tin nhau được không đấy?"],
	"gear": ["!*Bánh răng* dính chặt trên băng chuyền. *Giữ tay* mà gỡ, trước khi nó thành *miếng tôn*!"],
	"board": ["!Có kẻ vừa cuỗm *bảng mạch*! Nó biết *chui ống* đấy. Chia nhau mà *canh*."],
	"carry1": ["Cầm lên rồi à? Ngửi thấy mùi rồi đấy. *Che cho người mang*!"],
	"carry2": ["Món thứ hai. Lũ kia *đông hơn* lúc nãy một chút. Một chút thôi."],
	"carry3": ["?Món cuối! *Tất cả* chúng nó đang nhìn người mang."],
	"fit": ["Đủ rồi. Một người *ghép và hàn*, cả đội đứng quanh. Tia lửa hàn gọi zombie nhanh lắm."],
	"elite2": ["?*Kẻ bọc thép* tỉnh rồi. Dụ nó vào *máy dập*, bắn vào lưng cho nó *khuỵu*, rồi bấm nút!"],
	"card": ["!Bẹp dí! Nhặt *thẻ thang máy* nó đánh rơi đi, trước khi ta đổi ý."],
	"lull1": ["Xong đợt một. Mười giây: một người *sửa máy*, số còn lại *nạp đạn*."],
	"lull2": ["Còn đứng được à? *Sửa máy* đi. Đợt ba có *khách mời đặc biệt*."],
	"wave2": ["Đợt *hai*! Hàng ghế đầu đã đứng cả dậy."],
	"wave3": ["?Đợt *ba*. Từ đây trở đi chưa ai trong tuần này qua được."],
	"over2": ["?*Hai van* cùng lúc! Chia đội ra, hoặc tạm biệt cái máy!"],
	"over": ["?Máy *quá tải*! Chạy ra *van đang sáng*, vặn đi! Những người khác, che cho nó!"],
	"elite3": ["?*Kẻ bọc thép* tới tìm cái máy của các ngươi. Nó mang theo cả đàn."],
	"gate": ["Biết đọc cơ đấy. Cổng mở. *Hai trạm điện* ở bên trong."],
	"noise1": ["!Trạm đang *khởi động*. Đứng yên trong vòng sáng, và để đồng đội lo phần *cả đàn*."],
	"noise2": ["?Trạm cuối! Lần này có cả *Kẻ bọc thép*. Đừng ai rời vòng sáng."],
	"on1": ["Trạm một chạy rồi. Bên kia vẫn *tối om*, và có tiếng gì đó."],
	"on2": ["Đủ điện! Dọn nốt *đàn này* thì thang máy là của các ngươi."],
	"clear1": ["Tạm được. Vào *thang máy* đi, ta cần dọn sân khấu."],
	"clear2": ["Khán giả ném hoa. Và vài cái chai. *Thang máy*, mời."],
	"clear3": ["Phi thường! Các quý ngài vừa xin *dữ liệu* của các ngươi. Quên câu đó đi."],
	"clear4": ["Ra khỏi bóng tối mà vẫn đủ người. Ta hơi... thất vọng."],
	"hype1": ["Khán giả đang *ngáp*. Các ngươi giỏi quá... thả thêm *vài con* cho vui."],
	"hype2": ["!Vẫn chưa đổ máu? Quý ngài hàng đầu vừa trả tiền để xem *đông hơn nữa*!"],
	"hype3": ["?Được lắm. *Mở hết cửa* ra! Còn đứng vững thì ta thưởng thêm."],
	"lost": ["!Tắt đèn! May cho các ngươi, vé đêm nay cho phép *diễn lại*."],
	"wipe": ["!Màn hạ! Xin quý vị giữ trật tự khi ra về. Đội tiếp theo, chuẩn bị."],
	"boss2": ["?Cột điện hỏng hết rồi. Ta còn *cái cần cẩu*, và một *Kẻ bọc thép* cho thêm vui."],
	"boss3": ["?Nó *hóa điên* rồi! Đập *ba cú liền* là nó mệt, bắn vào *lõi* lúc đó!"],
	"win": ["Không thể nào... Tự do ư? À, về chuyện hợp đồng. Còn *khu vực tiếp theo* nữa cơ mà."],
}

var game: Game
var _queue: Array = []
var _line := ""
var _bb := ""
var _n := 0
var _shown := 0.0
var _hold := 0.0
var _blip := 0
var _mood := 0
var _face := TextureRect.new()
var _atlas := AtlasTexture.new()
var _text := RichTextLabel.new()
var _box := Panel.new()
var _tip := UI.label("", 14, Color("b9a6d0"))

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	var st := UI.box(Color("35243f"), Color("f4efe6"), 3)
	st.set_corner_radius_all(5)
	st.shadow_color = Color(0, 0, 0, 0.55)
	st.shadow_size = 5
	_box.add_theme_stylebox_override("panel", st)
	add_child(_box)
	_atlas.atlas = load("res://assets/img/velvet.png")
	_face.texture = _atlas
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_face.mouse_filter = MOUSE_FILTER_IGNORE
	_box.add_child(_face)
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.mouse_filter = MOUSE_FILTER_IGNORE
	_text.add_theme_color_override("default_color", UI.TEXT)
	_box.add_child(_text)
	_box.add_child(_tip)
	visible = false

## Một đoạn thoại. Câu mới trong trận thay luôn câu cũ, để không nói chuyện đã qua.
func say(key: String) -> void:
	if not LINES.has(key) or not Settings.v.mc:
		return
	_queue = LINES[key].duplicate()
	_next()

func busy() -> bool:
	return visible

func skip() -> void:
	if not visible:
		return
	if _shown < _n:
		_shown = _n
	else:
		_next()

func _next() -> void:
	if _queue.is_empty():
		visible = false
		return
	_line = _queue.pop_front()
	_mood = 2 if _line.begins_with("!") else 3 if _line.begins_with("?") else 0
	_line = _line.trim_prefix("!").trim_prefix("?")
	var parts := _line.split("*")
	_bb = "[color=#ff9adf]%s[/color]\n" % NAME
	for i in parts.size():
		_bb += "[color=#5fe3f0]%s[/color]" % parts[i] if i % 2 else parts[i]
	_text.text = _bb
	_n = NAME.length() + 1 + _line.replace("*", "").length()
	_shown = NAME.length() + 1
	_hold = 1.5 + _line.length() * 0.03
	visible = true

func _process(dt: float) -> void:
	if not visible:
		return
	var s := size
	var calm := game.phase == Sim.REST
	var w := minf(760.0 if calm else 660.0, s.x - 40.0)
	var h := 142.0 if calm else 104.0
	_box.size = Vector2(w, h)
	_box.position = Vector2((s.x - w) * 0.5, s.y - h - 128.0 if calm else 122.0)  # đang đánh thì nằm trên cao, không che chân nhân vật
	_box.modulate.a = 1.0 if calm else 0.93
	_face.position = Vector2(8, 8)
	_face.size = Vector2(h - 16, h - 16)
	_text.position = Vector2(h + 6, 9)
	_text.size = Vector2(w - h - 20, h - 14)
	_text.add_theme_font_size_override("normal_font_size", 21 if calm else 17)
	_tip.text = "Enter: tiếp" if calm else ""
	_tip.position = Vector2(w - 92, h - 25)
	var before := int(_shown)
	_shown = minf(_n, _shown + dt * 46.0)
	_text.visible_characters = int(_shown)
	var talking := _shown < _n
	if talking and int(_shown) != before:
		_blip += 1
		if _blip % 3 == 0:
			Sfx.play("blip", Vector2.INF, -9.0, 0.16)
	var f := _mood
	if talking and int(_shown / 3.0) % 2:
		f = 1 if _mood == 0 else _mood
	_atlas.region = Rect2(f * 48, 0, 48, 48)
	if not talking:
		_hold -= dt
		if _hold <= 0.0:
			_next()
