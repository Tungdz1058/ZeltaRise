class_name Decals3
extends Fx.Decals
## Vết máu trên sàn của bản 3D.
var v3: View3
func add(p: Vector2, small := false) -> void:
	if Settings.v.gore > 0:
		v3.fx3.mark("blood%d" % (randi() % 4), v3.at3(p, 0.0), Vector3.UP, randf_range(0.18, 0.5) if small else randf_range(0.8, 1.6))
func _draw() -> void:
	pass
