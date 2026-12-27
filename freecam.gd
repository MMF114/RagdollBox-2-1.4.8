




class_name FreeCam
extends Camera3D

const LOOK_SENS =  0.0022
const PITCH_LIMIT =  deg_to_rad(89.0)
const SPEED_MIN =  0.5
const SPEED_MAX =  60.0
const SPRINT_MULT =  3.5
const ACCEL =  14.0

@export var speed: float = 6.0


var input_enabled: bool = true

var _yaw: float = 0.0
var _pitch: float = 0.0
var _looking: bool = false
var _vel: Vector3 = Vector3.ZERO


func _ready() -> void :



	_sync_angles_from_transform()



func look_at_point(target: Vector3) -> void :
	var dir =  target - global_position
	if dir.length_squared() < 1e-06:
		return
	_yaw = atan2( - dir.x, - dir.z)
	_pitch = clamp(asin(dir.normalized().y), - PITCH_LIMIT, PITCH_LIMIT)
	_apply_angles()


func _sync_angles_from_transform() -> void :
	var e =  global_transform.basis.get_euler()
	_pitch = clamp(e.x, - PITCH_LIMIT, PITCH_LIMIT)
	_yaw = e.y
	_apply_angles()


func _apply_angles() -> void :
	var b =  Basis.IDENTITY
	b = b.rotated(Vector3.UP, _yaw)
	b = b.rotated(b.x, _pitch)
	global_transform.basis = b


func _unhandled_input(event: InputEvent) -> void :
	if not current or not input_enabled:
		return
	if event is InputEventMouseButton:
		var mb =  event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_looking = mb.pressed
			if not BackgroundRun.active():
				Input.mouse_mode = (Input.MOUSE_MODE_CAPTURED if _looking
					else Input.MOUSE_MODE_VISIBLE)
			get_viewport().set_input_as_handled()
		elif _looking and mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				speed = clampf(speed * 1.15, SPEED_MIN, SPEED_MAX)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				speed = clampf(speed / 1.15, SPEED_MIN, SPEED_MAX)

	elif event is InputEventMouseMotion and _looking:
		var mm =  event as InputEventMouseMotion
		_yaw -= mm.relative.x * LOOK_SENS
		_pitch = clamp(_pitch - mm.relative.y * LOOK_SENS, - PITCH_LIMIT, PITCH_LIMIT)
		_apply_angles()



func release() -> void :
	_looking = false
	_vel = Vector3.ZERO


func _process(delta: float) -> void :
	if not current or not input_enabled:
		return
	var wish =  Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		wish -= global_transform.basis.z
	if Input.is_key_pressed(KEY_S):
		wish += global_transform.basis.z
	if Input.is_key_pressed(KEY_A):
		wish -= global_transform.basis.x
	if Input.is_key_pressed(KEY_D):
		wish += global_transform.basis.x
	if Input.is_key_pressed(KEY_E):
		wish += Vector3.UP
	if Input.is_key_pressed(KEY_Q):
		wish -= Vector3.UP

	var target_speed =  speed
	if Input.is_key_pressed(KEY_SHIFT):
		target_speed *= SPRINT_MULT

	if Gamepad.active:
		target_speed = _pad_fly(delta, target_speed)
		wish += _pad_wish()
	elif TouchInput.active:
		var look =  TouchInput.take_look() * TouchControls.LOOK_RAD_PER_PX * GameSettings.touch_sensitivity
		if not look.is_zero_approx():
			_yaw -= look.x
			_pitch = clampf(_pitch - look.y, - PITCH_LIMIT, PITCH_LIMIT)
			_apply_angles()
		wish += - global_transform.basis.z * TouchInput.move.y + global_transform.basis.x * TouchInput.move.x
		if TouchInput.jump:
			wish += Vector3.UP
		if TouchInput.fly_down:
			wish -= Vector3.UP
		if TouchInput.run:
			target_speed *= SPRINT_MULT

	var target_vel =  wish.limit_length(1.0) * target_speed
	if not TouchInput.active and not Gamepad.active and wish != Vector3.ZERO:
		target_vel = wish.normalized() * target_speed
	var dt =  delta / Engine.time_scale
	_vel = _vel.lerp(target_vel, clampf(ACCEL * dt, 0.0, 1.0))
	global_position += _vel * dt


func _pad_fly(delta: float, base: float) -> float:
	if not Gamepad.live():
		return base
	var d =  Gamepad.turn(delta)
	if not d.is_zero_approx():
		_yaw -= d.x
		_pitch = clampf(_pitch - d.y, - PITCH_LIMIT, PITCH_LIMIT)
		_apply_angles()
	var gear =  (1.0 if Keys.held("next") else 0.0) - (1.0 if Keys.held("launch") else 0.0)
	if gear != 0.0:
		speed = clampf(speed * exp(gear * 1.4 * delta / Engine.time_scale), SPEED_MIN, SPEED_MAX)
	return base * SPRINT_MULT if Gamepad.sprinting() else base


func _pad_wish() -> Vector3:
	if not Gamepad.live():
		return Vector3.ZERO
	var v =  - global_transform.basis.z * Gamepad.move.y + global_transform.basis.x * Gamepad.move.x
	if Gamepad.holds("jump"):
		v += Vector3.UP
	if Gamepad.crouch_down():
		v -= Vector3.UP
	return v
