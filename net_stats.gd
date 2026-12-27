class_name NetStats
extends Node

const EVERY =  60.0
const FIRST_AFTER =  4.0
const TIMEOUT =  8.0
const PENDING =  "user://net_stats.cfg"

static var where =  "menu"
static var map_name =  ""
static var _node: NetStats
static var _session =  ""
static var _kills =  -1


static func start() -> void :
	if is_instance_valid(_node) or not enabled():
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = NetStats.new()
	_node.name = "NetStats"
	tree.root.add_child.call_deferred(_node)


static func enabled() -> bool:
	var env =  OS.get_environment("RDB2_STATS").strip_edges()
	if env == "1":
		return true
	if env == "0" or Net.dedicated or DisplayServer.get_name() == "headless":
		return false
	return not OS.is_debug_build()


static func set_where(place: String, map: String = "") -> void :
	where = place
	map_name = map


static func add_kill() -> void :
	if not enabled():
		return
	_kills = pending_kills() + 1
	_save_kills()


static func pending_kills() -> int:
	if _kills < 0:
		var cfg =  ConfigFile.new()
		cfg.load(PENDING)
		_kills = maxi(0, int(cfg.get_value("pending", "kills", 0)))
	return _kills


static func _save_kills() -> void :
	var cfg =  ConfigFile.new()
	cfg.load(PENDING)
	cfg.set_value("pending", "kills", _kills)
	cfg.save(PENDING)


static func id() -> String:
	return ("rdb2-stats|" + Net.uid()).sha256_text().left(24)


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_session = "%08x%08x" % [randi(), randi()]
	var t =  Timer.new()
	t.wait_time = EVERY
	t.ignore_time_scale = true
	t.autostart = true
	t.timeout.connect(_beat)
	add_child(t)
	get_tree().create_timer(FIRST_AFTER, true, false, true).timeout.connect(_beat)


func _mode() -> String:
	if where == "menu":
		return "menu"
	match Net.mode:
		Net.Mode.HOST:
			return "host"
		Net.Mode.CLIENT:
			return "client"
	return "single"


func _beat() -> void :
	var mode =  _mode()
	var body =  {
		"id": id(), 
		"s": _session, 
		"v": NetNews.version(), 
		"b": NetBuild.id(), 
		"p": OS.get_name().to_lower(), 
		"l": Lang.current, 
		"m": mode, 
		"map": map_name if mode != "menu" else "", 
		"n": Net.peers.size() if Net.active() else 1, 
	}
	var k =  pending_kills()
	if k > 0:
		body["k"] = k
	var ach =  Achievements.report()
	if ach != "":
		body["a"] = ach
	var http =  HTTPRequest.new()
	http.timeout = TIMEOUT
	add_child(http)
	http.request_completed.connect( func(_r: int, code: int, _h: PackedStringArray, raw: PackedByteArray) -> void :
		http.queue_free()
		if code != 200 or k <= 0:
			return
		var d: Variant = JSON.parse_string(raw.get_string_from_utf8())
		var took =  clampi(int((d as Dictionary).get("k", 0)), 0, k) if d is Dictionary else 0
		if took > 0:
			_kills = maxi(0, pending_kills() - took)
			_save_kills())
	if http.request(NetNews.api() + "/rdb2/stats/beat", PackedStringArray(["content-type: application/json"]), 
			HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		http.queue_free()
