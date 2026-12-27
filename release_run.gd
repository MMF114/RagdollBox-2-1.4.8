@tool
extends RefCounted

const PRESET =  "Bench"
const DIR =  "res://build/release_run"
const EXE =  "RagdollBox 2.exe"
const LOG =  "export.log"

var editor_bin =  ""
var launch_args =  PackedStringArray()
var export_pid =  -1
var game_pid =  -1
var started_ms =  0
var last_ms =  0
var _started_unix =  0
var _launch =  true


func dir() -> String:
	return ProjectSettings.globalize_path(DIR)


func exe_path() -> String:
	return dir().path_join(EXE)


func log_path() -> String:
	return dir().path_join(LOG)


func exporting() -> bool:
	return export_pid > 0 and OS.is_process_running(export_pid)


func game_running() -> bool:
	return game_pid > 0 and OS.is_process_running(game_pid)


func elapsed() -> float:
	return (Time.get_ticks_msec() - started_ms) / 1000.0


func stop_game() -> void :
	if game_running():
		OS.kill(game_pid)
	game_pid = -1


func start(launch =  true) -> bool:
	if exporting():
		return false
	stop_game()
	DirAccess.make_dir_recursive_absolute(dir())
	if not FileAccess.file_exists(dir().path_join(".gdignore")):
		var f =  FileAccess.open(dir().path_join(".gdignore"), FileAccess.WRITE)
		if f != null:
			f.close()
	_move_aside()
	var bin =  editor_bin if editor_bin != "" else OS.get_executable_path()
	var args =  PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), 
		"--log-file", log_path(), "--export-release", PRESET, exe_path()])
	_launch = launch
	_started_unix = int(Time.get_unix_time_from_system())
	started_ms = Time.get_ticks_msec()
	export_pid = OS.create_process(bin, args)
	return export_pid > 0


func poll() -> int:
	if export_pid <= 0:
		return 0
	if OS.is_process_running(export_pid):
		return 1
	export_pid = -1
	last_ms = Time.get_ticks_msec() - started_ms
	if not FileAccess.file_exists(exe_path()) or FileAccess.get_modified_time(exe_path()) < _started_unix - 1:
		return -1
	for f in DirAccess.get_files_at(dir()):
		if f.ends_with(".old"):
			DirAccess.remove_absolute(dir().path_join(f))
	if _launch:
		game_pid = OS.create_process(exe_path(), launch_args)
		if game_pid <= 0:
			return -1
	return 2


func log_tail(lines: int) -> String:
	var f =  FileAccess.open(log_path(), FileAccess.READ)
	if f == null:
		return ""
	var all =  f.get_as_text().strip_edges().split("\n")
	return "\n".join(all.slice(maxi(0, all.size() - lines)))


func _move_aside() -> void :
	for f in DirAccess.get_files_at(dir()):
		if not (f.ends_with(".exe") or f.ends_with(".dll")):
			continue
		var path =  dir().path_join(f)
		if FileAccess.file_exists(path + ".old"):
			DirAccess.remove_absolute(path + ".old")
		DirAccess.rename_absolute(path, path + ".old")
