class_name PlayClock
extends Node

const AFK_SECS =  180.0
const SAVE_EVERY =  30.0
const DAY_AFTER =  60.0
const STEP_MAX =  1.0

static var _node: PlayClock
static var _secs =  -1.0
static var _unsaved =  0.0
static var _idle =  0.0
static var _today =  0.0
static var _last =  0


static func start() -> void :
	if is_instance_valid(_node) or DisplayServer.get_name() == "headless" or BackgroundRun.active():
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = PlayClock.new()
	_node.name = "PlayClock"
	_node.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_node)


static func total_secs() -> float:
	if _secs < 0.0:
		_secs = float(Ads.play_value("secs", 0))
	return _secs


static func playing() -> bool:
	return NetStats.where == "game"


static func flush() -> void :
	if _unsaved <= 0.0 or _secs < 0.0:
		return
	_unsaved = 0.0
	Ads.set_play("secs", int(_secs))


func _ready() -> void :
	_last = Time.get_ticks_usec()


func _input(event: InputEvent) -> void :
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion\
	or event is InputEventJoypadButton or event is InputEventJoypadMotion\
	or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_idle = 0.0


func _process(_dt: float) -> void :
	var now =  Time.get_ticks_usec()
	var step =  minf(float(now - _last) / 1000000.0, STEP_MAX)
	_last = now
	if not playing():
		_today = 0.0
		flush()
		return
	_idle += step
	if _idle > AFK_SECS:
		return
	total_secs()
	_secs += step
	_unsaved += step
	_today += step
	if _today >= DAY_AFTER:
		_today = - INF
		Ads.mark_day()
	if _unsaved >= SAVE_EVERY:
		flush()


func _notification(what: int) -> void :
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE or what == NOTIFICATION_APPLICATION_PAUSED:
		flush()
