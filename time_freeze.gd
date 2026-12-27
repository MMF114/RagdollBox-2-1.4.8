class_name TimeFreeze
extends Node

const PITCH_LIMIT =  deg_to_rad(89.0)

var main: Node
var player: Player

var _cam: Camera3D
var _yaw =  0.0
var _pitch =  0.0


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_unhandled_input(false)


func begin() -> void :
	_cam = null
	var cam =  get_viewport().get_camera_3d()
	if cam != null and not cam is FreeCam:
		_cam = cam
		var f =  - cam.global_basis.z
		_yaw = atan2( - f.x, - f.z)
		_pitch = asin(clampf(f.y, -1.0, 1.0))
	set_process_unhandled_input(true)


func end() -> void :
	set_process_unhandled_input(false)
	_cam = null


func _unhandled_input(event: InputEvent) -> void :
	if main == null or not main.is_frozen() or main._pause.is_open():
		return
	if event is InputEventMouseMotion:
		_look(event as InputEventMouseMotion)
		return
	if not event.is_pressed() or event.is_echo():
		return
	var k =  event as InputEventKey
	if k != null and k.keycode == KEY_ESCAPE:
		main._open_pause()
	elif Keys.matches(event, "freeze"):
		main.toggle_freeze()
	elif Keys.matches(event, "slow"):
		if not ModScripts.press_action("slow", main.player):
			main.toggle_slow_motion()
	elif Keys.matches(event, "freecam"):
		main._toggle_freecam()
	elif Keys.matches(event, "tools"):
		main.toggle_tools()
	elif Keys.matches(event, "inspect") and main._freecam_active:
		main.cycle_freecam_control()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(dt: float) -> void :
	if main == null or not main.is_frozen():
		return
	if Gamepad.active:
		_pad_look(dt)
		return
	if not TouchInput.active:
		return
	var cam =  get_viewport().get_camera_3d()
	if cam is FreeCam and (cam as FreeCam).input_enabled:
		return
	var d =  TouchInput.take_look()
	if cam == null or cam is FreeCam or d.is_zero_approx() or player == null or not player._mouse_captured\
	or main._pause.is_open():
		return
	_turn(cam, d * TouchControls.LOOK_RAD_PER_PX * GameSettings.touch_sensitivity)


func _pad_look(dt: float) -> void :
	var cam =  get_viewport().get_camera_3d()
	if cam == null or cam is FreeCam or player == null or not player._mouse_captured or main._pause.is_open():
		return
	var d =  Gamepad.turn(dt)
	if not d.is_zero_approx():
		_turn(cam, d * (GameSettings.pad_ads if player.weapon != null and player.weapon.ads else 1.0))


func _turn(cam: Camera3D, d: Vector2) -> void :
	if cam != _cam:
		_cam = cam
		var f =  - cam.global_basis.z
		_yaw = atan2( - f.x, - f.z)
		_pitch = asin(clampf(f.y, -1.0, 1.0))
	var w =  player.weapon
	var k: float = w.look_sensitivity() if w != null else 1.0
	_yaw -= d.x * k
	_pitch = clampf(_pitch - d.y * k, - PITCH_LIMIT, PITCH_LIMIT)
	player.yaw -= d.x * k
	player.pitch = clampf(player.pitch - d.y * k, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	cam.global_basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))


func _look(mm: InputEventMouseMotion) -> void :
	if player == null or not player._mouse_captured or TouchInput.active:
		return
	var cam =  get_viewport().get_camera_3d()
	if cam == null or cam is FreeCam:
		return
	if cam != _cam:
		_cam = cam
		var f =  - cam.global_basis.z
		_yaw = atan2( - f.x, - f.z)
		_pitch = asin(clampf(f.y, -1.0, 1.0))
	var w =  player.weapon
	var sens: float = player.mouse_sensitivity * GameSettings.sensitivity * (w.look_sensitivity() if w != null else 1.0)
	var dx =  mm.relative.x * sens
	var dy =  mm.relative.y * sens
	_yaw -= dx
	_pitch = clampf(_pitch - dy, - PITCH_LIMIT, PITCH_LIMIT)
	player.yaw -= dx
	player.pitch = clampf(player.pitch - dy, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	cam.global_basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	get_viewport().set_input_as_handled()
