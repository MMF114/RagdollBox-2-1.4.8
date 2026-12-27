extends Node

const MENU =  "res://scenes/main_menu.tscn"


func _ready() -> void :
	if DisplayServer.get_name() == "headless" or not OS.get_cmdline_user_args().is_empty():
		get_tree().change_scene_to_file.call_deferred(MENU)
		return
	if BootGuard.begin(get_tree()):
		return
	var _native =  Native.on
	Lang.setup()
	LoadingScreen.boot(get_tree(), MENU, BootGuard.threaded(), BootGuard.expected_ms())
