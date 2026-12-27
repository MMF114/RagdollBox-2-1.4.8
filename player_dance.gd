class_name PlayerDance
extends RefCounted

const STOP_MOVE =  0.15
const AIR_STOP =  0.3
const CAM_IN =  0.45
const CAM_TAU =  0.22
const CAM_LIFT =  0.35
const CAM_BACK =  2.6

var index =  -1
var t =  0.0
var yaw =  0.0
var start_tick =  0
var req =  0
var seen =  0
var redraw =  false
var air =  0.0
var cam_k =  0.0
var leaving =  false
var move_armed =  false
var pivot =  Vector3.INF
var cam_at =  Vector3.ZERO
var mod_clip =  ""
var mod_speed =  1.0
var mod_loop =  true
var mod_lock =  false
var mod_first =  false
var mod_dir =  INF


func active() -> bool:
	return index >= 0


func clip() -> String:
	return mod_clip if index == Dances.MOD else Dances.clip(index)


func rate() -> float:
	return mod_speed if index == Dances.MOD else 1.0


func _once() -> bool:
	return index == Dances.MOD and not mod_loop


func finished(anim: PlayerAnim) -> bool:
	if not _once():
		return false
	var a: Animation = anim._clip_anim(clip())
	return a == null or t >= a.length


func shown_time(anim: PlayerAnim) -> float:
	if not _once():
		return t
	var a: Animation = anim._clip_anim(clip())
	return minf(t, a.length - 0.001) if a != null else t


func request(i: int) -> void :
	var n =  ((req >> 5) + 1) & 7
	req = (n << 5) | clampi(i + 1, 0, 31)


func read(byte: int) -> int:
	if byte == seen:
		return -2
	seen = byte
	return (byte & 31) - 1


func begin(i: int, face: float, tick: int) -> void :
	index = i
	t = 0.0
	yaw = face
	start_tick = tick
	air = 0.0
	cam_k = 0.0
	leaving = false
	move_armed = false
	pivot = Vector3.INF


func end() -> void :
	index = -1
	t = 0.0
	air = 0.0
	redraw = false


func follow(i: int, tick: int, face: float) -> void :
	if i != index:
		index = i
		cam_k = 0.0
		pivot = Vector3.INF
	start_tick = tick
	yaw = face


func step(anim: PlayerAnim, dt: float) -> Vector3:
	var c =  clip()
	var a: Animation = anim._clip_anim(c)
	dt *= rate()
	if a == null or a.length <= 0.0:
		t += dt
		return Vector3.ZERO
	var l =  a.length
	if _once():
		var b0 =  minf(t, l)
		t = minf(t + dt, l)
		return anim.travel_at(c, t) - anim.travel_at(c, b0)
	var a0 =  fposmod(t, l)
	t = a0 + dt
	var a1 =  fposmod(t, l)
	if t >= l:
		t = a1
		return (anim.travel_at(c, l) - anim.travel_at(c, a0)) + (anim.travel_at(c, a1) - anim.travel_at(c, 0.0))
	return anim.travel_at(c, a1) - anim.travel_at(c, a0)
