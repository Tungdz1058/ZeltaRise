class_name Gore3
extends Gore
## Bản 3D: xác quái do Mob tự đổ theo vật lý, ở đây chỉ còn mảnh văng khi vỡ tung.
var v3: View3
func _ready() -> void:
	set_process(false)
func die(_k: int, _r: int, _at: Vector2, _f: bool, _a: float, _h: int) -> void:
	pass
func smash(_look: int, at: Vector2, _flip: bool, _burnt := false) -> void:
	v3.fx3.gibs(v3.at3(at, 1.3), Vector3(0, 0.6, 0), 40)
func chunks(at: Vector2, n: int, plates := false) -> void:
	v3.fx3.gibs(v3.at3(at, 1.6), Vector3(0, 0.8, 0), mini(n, 60))
	if plates:
		v3.fx3.spray(v3.at3(at, 1.5), -PI / 2, n, Color("8a92a0"), 240.0)
func drift(_dx: float) -> void:
	pass
func _process(_dt: float) -> void:
	pass
func _draw() -> void:
	pass
