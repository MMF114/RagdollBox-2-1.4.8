@tool
extends EditorPlugin

const ReleaseRun =  preload("res://addons/rdb2_build/release_run.gd")
const RUN_TEXT =  "发布版运行"
const EXPORT_TEXT =  "导出中 %ds"

var _stamp: EditorExportPlugin
var _native: EditorExportPlugin
var _strip: EditorExportPlugin
var _button: Button
var _run: RefCounted


func _enter_tree() -> void :
	_stamp = preload("res://addons/rdb2_build/stamp_export.gd").new()
	add_export_plugin(_stamp)
	_native = preload("res://addons/rdb2_build/native_export.gd").new()
	add_export_plugin(_native)
	_strip = preload("res://addons/rdb2_build/strip_export.gd").new()
	add_export_plugin(_strip)
	_run = ReleaseRun.new()
	_button = Button.new()
	_button.text = RUN_TEXT
	_button.flat = true
	_button.pressed.connect(_on_pressed)
	add_control_to_container(CONTAINER_TOOLBAR, _button)
	set_process(false)


func _exit_tree() -> void :
	remove_export_plugin(_stamp)
	_stamp = null
	remove_export_plugin(_native)
	_native = null
	remove_export_plugin(_strip)
	_strip = null
	if _button != null:
		remove_control_from_container(CONTAINER_TOOLBAR, _button)
		_button.queue_free()
		_button = null
	_run = null


func _on_pressed() -> void :
	if _run.exporting():
		return
	EditorInterface.save_all_scenes()
	if not _run.start():
		push_error("%s: %s" % [RUN_TEXT, OS.get_executable_path()])
		return
	_button.disabled = true
	_button.text = EXPORT_TEXT % 0
	set_process(true)


func _process(_dt: float) -> void :
	var state: int = _run.poll()
	if state == 1:
		_button.text = EXPORT_TEXT % int(_run.elapsed())
		return
	set_process(false)
	_button.disabled = false
	_button.text = RUN_TEXT
	if state == 2:
		print("%s: 导出 %.1f s, %s" % [RUN_TEXT, _run.last_ms / 1000.0, _run.exe_path()])
	elif state == -1:
		push_error("%s: 导出失败 (%s)\n%s" % [RUN_TEXT, _run.log_path(), _run.log_tail(12)])
