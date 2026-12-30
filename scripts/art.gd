class_name Art
extends RefCounted
## Hình vẽ của game. Mỗi pixel thế giới gồm 3x3 điểm ảnh, nên sprite.hframes, offset, region vẫn tính theo pixel thế giới như thường.
const K := 3
const FINE := {"guns": 12, "items": 8, "items6": 8, "items7": 8, "items8": 8, "items9": 8, "bag": 8, "skills": 8, "shop": 8}   # biểu tượng chụp từ mô hình 3D, nét hơn
const DIR := "res://assets/img/hd/"
static var _tex := {}
static var _im := {}
static var _add: CanvasItemMaterial
static var _raw: CanvasItemMaterial

static func has(name: String) -> bool:
	return FileAccess.file_exists(DIR + name + ".png")

## Tấm hình theo pixel thế giới. mip: dùng cho biểu tượng trên giao diện, vì chúng bị thu nhỏ.
static func tex(name: String, mip := false) -> ImageTexture:
	var key := name + "~" if mip else name
	if not _tex.has(key):
		var im := Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes(DIR + name + ".png"))
		if mip:
			im.generate_mipmaps()
		var t := ImageTexture.create_from_image(im)
		t.set_size_override(im.get_size() / int(FINE.get(name, K)))
		_tex[key] = t
	return _tex[key]

## Vật liệu tự sáng: không bị bóng tối của tầng che.
static func bright() -> CanvasItemMaterial:
	if _raw == null:
		_raw = CanvasItemMaterial.new()
		_raw.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _raw

## Vật liệu cộng sáng: lửa, chớp nòng, quầng sáng.
static func plus() -> CanvasItemMaterial:
	if _add == null:
		_add = CanvasItemMaterial.new()
		_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add

static func pic(name: String, hf := 1, vf := 1, off := Vector2.ZERO, glow := true) -> Sprite2D:
	var s := Sprite2D.new()
	put(s, name, hf, vf, off, glow)
	return s

## Gắn hình cho một sprite. Hình nào có phần tự sáng (mắt, đèn, dung nham) thì phần đó được vẽ thêm một lớp không chịu bóng tối.
static func put(s: Sprite2D, name: String, hf := 1, vf := 1, off := Vector2.ZERO, glow := true) -> void:
	s.texture = tex(name)
	s.hframes = hf
	s.vframes = vf
	s.offset = off
	if glow and DisplayServer.get_name() != "headless" and has(name + "_e"):
		var g := Glow.new()
		g.texture = tex(name + "_e")
		g.hframes = hf
		g.vframes = vf
		g.material = bright()
		s.add_child(g)

static func shadow(w := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex("shadow")
	s.scale = Vector2(w, w)
	s.show_behind_parent = true
	return s

## Cách lấy mẫu: màn hình nào cho đúng số nguyên điểm ảnh thì giữ nguyên từng pixel, không thì làm mịn để hình không bị rỗ.
static func filter(view: Viewport, zoom := 2.0) -> int:
	var k := view.get_screen_transform().get_scale().x * zoom / K
	return CanvasItem.TEXTURE_FILTER_NEAREST if absf(k - roundf(k)) < 0.03 and k > 0.5 else CanvasItem.TEXTURE_FILTER_LINEAR

class Glow extends Sprite2D:
	func _process(_dt: float) -> void:
		var p: Sprite2D = get_parent()
		frame = p.frame
		flip_h = p.flip_h
		flip_v = p.flip_v
		offset = p.offset
		centered = p.centered
