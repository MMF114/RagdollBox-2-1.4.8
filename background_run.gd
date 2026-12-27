class_name BackgroundRun
extends RefCounted

const ENV =  "RDB2_BACKGROUND"
const PARK =  Vector2i(-6000, 0)

static var _state =  -1


static func active() -> bool:
	if _state < 0:
		var on =  OS.get_environment(ENV) == "1"
		for a in OS.get_cmdline_args():
			if a == "--script" or a == "-s":
				on = true
		_state = 1 if on else 0
	return _state == 1


static func park() -> void :
	if not active() or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_position(PARK)
