class_name AcBans
extends Node

const PATH =  "/rdb2/ac/bans"
const EVERY =  300.0
const CACHE =  "user://ac/bans.json"

static var current: AcBans
static var api =  NetLobby.URL
static var _by_uid =  {}
static var _by_dev =  {}

var fetched =  0
var _t =  EVERY
var _http: HTTPRequest


func _ready() -> void :
	current = self
	_load_cache()
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	add_child(_http)
	_http.request_completed.connect(_on_done)


func _exit_tree() -> void :
	if current == self:
		current = null


func _process(dt: float) -> void :
	_t += dt
	if _t < EVERY:
		return
	_t = 0.0
	refresh()


func refresh() -> void :
	if _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		_http.request(api + PATH)


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void :
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return
	var d: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not d is Dictionary or not (d as Dictionary).get("bans") is Array:
		return
	apply(d.bans)
	fetched += 1
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CACHE.get_base_dir()))
	var f =  FileAccess.open(CACHE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d.bans))


static func _load_cache() -> void :
	if not FileAccess.file_exists(CACHE):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CACHE))
	if d is Array:
		apply(d)


static func apply(list: Array) -> void :
	_by_uid.clear()
	_by_dev.clear()
	for b in list:
		if not b is Dictionary:
			continue
		var until_t =  int(b.get("until", 0))
		var u =  str(b.get("uid", ""))
		var d =  str(b.get("dev", ""))
		if u != "":
			_by_uid[u] = _stronger(int(_by_uid.get(u, -1)), until_t)
		if d != "":
			_by_dev[d] = _stronger(int(_by_dev.get(d, -1)), until_t)


static func _stronger(a: int, b: int) -> int:
	if a == 0 or b == 0:
		return 0
	return maxi(a, b)


static func until(uid: String, dev: String) -> int:
	var now =  int(Time.get_unix_time_from_system())
	var out =  -1
	for v in [_by_uid.get(uid, -1) if uid != "" else -1, _by_dev.get(dev, -1) if dev != "" else -1]:
		var t =  int(v)
		if t == 0:
			return 0
		if t > now:
			out = maxi(out, t)
	return out
