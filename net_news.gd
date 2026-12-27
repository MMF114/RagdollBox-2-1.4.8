class_name NetNews
extends RefCounted

class Events extends RefCounted:
	signal updated

const CACHE =  "user://news.json"
const TIMEOUT =  6.0
const STATUS_TEXT =  {
	"outdated": "过期版本", 
	"latest": "最新版本", 
	"beta": "公开测试版本", 
	"internal": "内部版本", 
}

enum State{IDLE, FETCHING, DONE, FAILED}

static var events =  Events.new()
static var state =  State.IDLE
static var status =  ""
static var latest =  ""
static var url =  ""
static var note =  {}
static var news: Array = []
static var services =  {}
static var popped =  false
static var seen =  {}
static var _cache_read =  false
static var _relay_was =  ""


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()


static func api() -> String:
	var env =  OS.get_environment("RDB2_API").strip_edges()
	return env if env != "" else NetLobby.URL


static func status_text() -> String:
	return str(STATUS_TEXT.get(status, "未知"))


static func outdated() -> bool:
	return status == "outdated"


static func service_on(key: String) -> bool:
	return bool(services.get(key, true))


static func fetch(owner: Node) -> void :
	_read_cache()
	if state == State.FETCHING:
		return
	state = State.FETCHING
	var h =  HTTPRequest.new()
	h.timeout = TIMEOUT
	owner.add_child(h)
	h.tree_exiting.connect( func() -> void :
		if state == State.FETCHING:
			state = State.IDLE)
	h.request_completed.connect( func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void :
		var data: Variant = null
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			data = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary and bool((data as Dictionary).get("ok", false)):
			_apply(data)
			state = State.DONE
			_write_cache()
		else:
			state = State.FAILED
		h.queue_free()
		events.updated.emit())
	var q =  "/rdb2/hello?v=%s&b=%d" % [version().uri_encode(), NetBuild.id()]
	if h.request(api() + q) != OK:
		state = State.FAILED
		h.queue_free()
		events.updated.emit()


static func settled() -> bool:
	return state == State.DONE or state == State.FAILED


static func _apply(data: Dictionary) -> void :
	var v: Variant = data.get("version")
	if v is Dictionary:
		status = str(v.get("status", ""))
		latest = str(v.get("latest", ""))
		url = str(v.get("url", ""))
		note = {"zh": str(v.get("note_zh", "")), "en": str(v.get("note_en", ""))}
	if data.get("news") is Array:
		news = (data.news as Array).filter( func(n: Variant) -> bool: return n is Dictionary)
	if data.get("services") is Dictionary:
		services = data.services
	_apply_services()


static func _apply_services() -> void :
	if not service_on("relay"):
		if NetRelay.server == NetRelay.DEFAULT_SERVER:
			_relay_was = NetRelay.server
			NetRelay.server = "none"
	elif _relay_was != "" and NetRelay.server == "none":
		NetRelay.server = _relay_was
		_relay_was = ""
	NetLobby.closed = not service_on("lobby")


static func _read_cache() -> void :
	if _cache_read:
		return
	_cache_read = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(CACHE)) if FileAccess.file_exists(CACHE) else null
	if data is Dictionary and data.get("news") is Array:
		news = (data.news as Array).filter( func(n: Variant) -> bool: return n is Dictionary)
	if data is Dictionary and data.get("seen") is Array:
		for id: Variant in data.seen:
			seen[str(id)] = true


static func _write_cache() -> void :
	var f =  FileAccess.open(CACHE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"news": news, "seen": seen.keys()}))


static func _id(n: Dictionary) -> String:
	return str(n.get("id", ""))


static func unread() -> bool:
	_read_cache()
	for n: Dictionary in news:
		if _id(n) != "" and not seen.has(_id(n)):
			return true
	return false


static func mark_read() -> void :
	if not unread():
		return
	seen.clear()
	for n: Dictionary in news:
		if _id(n) != "":
			seen[_id(n)] = true
	_write_cache()


static func pick(row: Dictionary, field: String) -> String:
	var zh =  str(row.get(field + "_zh", "")).strip_edges()
	var en =  str(row.get(field + "_en", "")).strip_edges()
	if Lang.is_en() and en != "":
		return en
	return zh if zh != "" else en


static func note_text() -> String:
	return pick({"n_zh": note.get("zh", ""), "n_en": note.get("en", "")}, "n")


static func date(unix: int) -> String:
	var bias =  int(Time.get_time_zone_from_system().get("bias", 0))
	var d =  Time.get_datetime_dict_from_unix_time(unix + bias * 60)
	return "%04d-%02d-%02d %02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute]
