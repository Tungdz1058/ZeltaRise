extends Node
## Bước chào hỏi khi vào phòng. KHÔNG thêm, bớt hay đổi tên hàm @rpc trong file này:
## nhờ nó giữ nguyên giữa các phiên bản mà hai bản game khác nhau vẫn báo được lỗi cho nhau.
@rpc("any_peer", "call_remote", "reliable")
func hello(info: Dictionary) -> void:
	Net.on_hello(multiplayer.get_remote_sender_id(), info)

@rpc("authority", "call_remote", "reliable")
func refuse(why: String) -> void:
	Net.on_refused(why)

static func version() -> String:
	return ProjectSettings.get_setting("application/config/version", "?")

## Dấu vân tay của mọi con số trong tuning.gd.
static func tune() -> String:
	return (str((load("res://scripts/tuning.gd") as GDScript).get_script_constant_map()) + str(Dev.a.get("faketune", ""))).md5_text().left(8)
