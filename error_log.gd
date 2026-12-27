class_name ErrorLog
extends Logger

const KEEP =  120
const NOW_PATH =  "user://errors_now.log"
const LAST_PATH =  "user://errors_last.log"
const FILE_LINES =  300

static var _log: ErrorLog
static var _lock =  Mutex.new()
static var _lines: PackedStringArray = []
static var _last: PackedStringArray = []
static var _file: FileAccess
static var _file_lines =  0
static var _writing =  false
static var errors =  0
static var warnings =  0
static var pipeline_fails =  0


static func install() -> void :
	if _log != null:
		return
	if FileAccess.file_exists(NOW_PATH):
		if FileAccess.file_exists(LAST_PATH):
			DirAccess.remove_absolute(LAST_PATH)
		DirAccess.rename_absolute(NOW_PATH, LAST_PATH)
	if FileAccess.file_exists(LAST_PATH):
		_last = FileAccess.get_file_as_string(LAST_PATH).split("\n", false)
	_file = FileAccess.open(NOW_PATH, FileAccess.WRITE)
	_log = ErrorLog.new()
	OS.add_logger(_log)


static func lines() -> PackedStringArray:
	_lock.lock()
	var out =  _lines.duplicate()
	_lock.unlock()
	return out


static func last_run() -> PackedStringArray:
	return _last.duplicate()


static func _keep(line: String, is_warning: bool) -> void :
	_lock.lock()
	if is_warning:
		warnings += 1
	else:
		errors += 1
	_lines.append(line)
	if _lines.size() > KEEP:
		_lines.remove_at(0)
	_store(line)
	_lock.unlock()


static func _store(line: String) -> void :
	if _file == null or _writing:
		return
	_writing = true
	if _file_lines >= FILE_LINES:
		_file = FileAccess.open(NOW_PATH, FileAccess.WRITE)
		_file_lines = 0
	if _file != null:
		_file.store_line(line)
		_file.flush()
		_file_lines += 1
	_writing = false


func _log_error(function: String, file: String, line: int, code: String, rationale: String, 
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void :
	var what =  rationale if rationale != "" else code
	var tag: String = ["E", "W", "S", "H"][clampi(error_type, 0, 3)]
	if error_type != ERROR_TYPE_WARNING and _pipeline_error(what, file):
		_lock.lock()
		pipeline_fails += 1
		_lock.unlock()
	_keep("%s %.1f %s (%s:%d %s)" % [tag, Time.get_ticks_msec() / 1000.0, what, file.get_file(), line, function], 
		error_type == ERROR_TYPE_WARNING)


static func _pipeline_error(what: String, file: String) -> bool:
	return what.contains("pipeline") or what.containsn("compil") or file.get_file().begins_with("shader_gles3")


func _log_message(message: String, error: bool) -> void :
	if error:
		_keep("E %.1f %s" % [Time.get_ticks_msec() / 1000.0, message.strip_edges()], false)
