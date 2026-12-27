class_name NpcYield
extends RefCounted

const RANGE =  20.0
const HOLD =  0.3
const HOLD_SCARED =  0.15
const CONE_HALF =  0.35
const CONE_SWAY =  0.05
const CONE_MIN =  deg_to_rad(3.0)
const COVER_CONE =  deg_to_rad(30.0)
const CLOSE =  2.0
const CLOSE_EXIT =  2.6
const LINGER =  8.0
const LINGER_BRAVE =  2.4
const GAZE_GUN =  Vector2(0.8, 1.6)
const GAZE_FACE =  Vector2(0.6, 1.2)
const GUN_DROP =  0.35
const MELEE_RANGE =  5.0

var brain: NpcBrain
var npc: Npc
var by: Node3D = null
var clear_t =  0.0
var close =  false

var _gun =  true
var _gaze_t =  0.0


func _init(owner_brain: NpcBrain) -> void :
	brain = owner_brain
	npc = owner_brain.npc


static func cone(d: float) -> float:
	if d < 0.05:
		return PI
	return maxf(CONE_MIN, atan((CONE_HALF + CONE_SWAY * d) / d))


static func aim_target(p: Player, p_eye: Vector3, view: Vector3) -> Npc:
	var best: Npc = null
	var best_k =  1.0
	for n in Npc.all:
		if not is_instance_valid(n) or n.bleeding == null or n.bleeding.dead or n.hands == p:
			continue
		var to =  n.global_position + Vector3.UP * n.aim_height() - p_eye
		var d =  to.length()
		if d > RANGE:
			continue
		var k =  view.angle_to(to) / cone(d)
		if k < best_k:
			best_k = k
			best = n
	return best


func hold_time() -> float:
	return HOLD_SCARED if brain.fear.value >= NpcFear.FLEE else HOLD


func linger() -> float:
	var b =  npc.profile.bravery if npc.profile != null else 0.0
	return lerpf(LINGER, LINGER_BRAVE, b)


func begin(gunman: Node3D) -> void :
	if gunman != by:
		_gun = true
		_gaze_t = randf_range(GAZE_GUN.x, GAZE_GUN.y)
	by = gunman
	clear_t = 0.0
	close = false


func end() -> void :
	by = null
	close = false
	clear_t = 0.0


func covered() -> bool:
	if not is_instance_valid(by) or Bodies.dead(by) or Bodies.down(by):
		return false
	if not Bodies.armed_drawn(by):
		return false
	var eye =  npc.avatar.eye_position()
	var at =  Bodies.eye(by)
	var to =  npc.global_position + Vector3.UP * NpcBrain.CHEST - at
	if to.length() > (RANGE if Bodies.held(by) is FPWeapon else MELEE_RANGE):
		return false
	var view =  Bodies.view(by)
	if view.length_squared() < 1e-06 or view.angle_to(to) > COVER_CONE:
		return false
	return brain._sees(eye, at, Bodies.rids(by))


func tick(dt: float, aimed: bool) -> bool:
	if aimed or covered():
		clear_t = 0.0
	else:
		clear_t += dt
	if is_instance_valid(by):
		var d =  Bodies.feet(by).distance_to(npc.global_position)
		close = d <= (CLOSE_EXIT if close else CLOSE) and not Bodies.down(by)
	else:
		close = false
	_gaze_t -= dt
	if _gaze_t <= 0.0:
		_gun = not _gun
		_gaze_t = randf_range(GAZE_GUN.x, GAZE_GUN.y) if _gun else randf_range(GAZE_FACE.x, GAZE_FACE.y)
	return clear_t >= linger()


func gaze() -> Vector3:
	if not is_instance_valid(by):
		return Vector3.INF
	var face =  Bodies.eye(by)
	if not _gun:
		return face
	var w =  Bodies.held(by)
	if w is Node3D and (w as Node3D).is_inside_tree():
		return (w as Node3D).global_position
	return face - Vector3.UP * GUN_DROP
