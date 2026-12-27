class_name DollCollapse
extends RefCounted

enum Kind{STUMBLE, BUCKLE, STIFF}
enum Cause{FAINT, BLOW, HEAD, BRAIN, WOUNDS}

const SPINE =  ["waist", "chestL", "chestU"]
const THIGHS_SHINS =  ["thighL", "shinL", "thighR", "shinR"]
const FEET =  ["footL", "footR"]
const ARMS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]
const HEAD =  ["neck", "head"]
const HIT_RECENT =  20
const STUMBLE_PUSH =  Vector2(0.35, 0.6)
const STUMBLE_HIT_PUSH =  0.25
const STUMBLE_NECK =  Vector2(25.0, 40.0)
const STUMBLE_KNEE =  Vector2(12.0, 22.0)
const STUMBLE_FLEX =  6.0
const STUMBLE_LEAN =  Vector2(10.0, 15.0)
const STUMBLE_LEAN_START =  0.5
const STUMBLE_LEAN_RAMP =  0.3
const WANDER_DEG =  25.0
const WANDER_HZ =  0.13
const STUMBLE_OVER =  1.5
const DRAMA_HOLD =  1.5
const DRAMA_FADE =  1.4
const BUCKLE_KNEE =  55.0
const BUCKLE_NECK =  30.0
const BUCKLE_FLEX =  10.0
const BUCKLE_LEAN =  14.0
const BUCKLE_TIP =  Vector2(0.6, 1.0)
const STUMBLE_TIP =  Vector2(0.4, 0.7)
const STIFF_HIT_SPIN =  0.3
const BUCKLE_MAX =  2.5
const STIFF_SPIN =  Vector2(0.5, 0.9)
const STIFF_LEGS =  1.0
const STIFF_FEET =  0.06
const STIFF_TRUNK =  1.0
const STIFF_HEAD =  0.9
const STIFF_ARMS =  0.7
const STIFF_RESPONSE =  {"legs": 10.0, "trunk": 8.0, "head": 3.0, "arms": 1.5}
const STIFF_END_TILT =  60.0
const STIFF_END_HEIGHT =  0.55
const STIFF_MAX =  2.2
const NECK_RAMP =  0.4
const AFTER =  {
	Kind.STUMBLE: {"legs": [0.0, 0.25], "trunk": [0.0, 0.6], "arms": [0.0, 0.4], "head": [0.0, 0.4]}, 
	Kind.BUCKLE: {"legs": [0.0, 0.2], "trunk": [0.25, 0.6], "arms": [0.0, 0.4], "head": [0.1, 0.45]}, 
	Kind.STIFF: {"legs": [0.0, 0.2], "trunk": [0.1, 0.45], "arms": [0.1, 0.45], "head": [0.0, 0.3]}, 
}

static var force =  -1

var ctrl: RagdollController
var rd: Ragdoll
var kind: int
var cause: int
var dead =  false
var base =  1.0
var t =  0.0
var stagger: DollStagger
var posture: DollPosture
var curves =  {}
var after: Dictionary
var _end =  0.0
var _knee =  0.0
var _knee_t =  1.0
var _neck =  0.0
var _height0 =  0.9
var _lean_dir =  Vector3.ZERO
var _lean =  0.0
var _phase =  0.0


static func pick(why: int, severity: float, speed: float, staggering: bool, strong: bool) -> int:
	if force >= 0:
		return force
	if speed >= RagdollController.RUN_SPEED or (staggering and why != Cause.BRAIN):
		return Kind.STUMBLE
	var w: Array[float] = [0.0, 0.0, 0.0]
	var k =  clampf(severity, 0.0, 1.0)
	match why:
		Cause.BLOW:
			w = [lerpf(0.6, 0.2, k), lerpf(0.25, 0.45, k), lerpf(0.15, 0.35, k)]
		Cause.HEAD:
			w = [0.5, 0.5, 0.0]
		Cause.BRAIN:
			w = [0.0, 0.55, 0.45]
		Cause.WOUNDS:
			w = [0.75, 0.25, 0.0]
		_:
			w = [0.55, 0.45, 0.0]
	if not strong:
		w[1] += w[2]
		w[2] = 0.0
	var r: float = randf() * (w[0] + w[1] + w[2])
	if r < w[0]:
		return Kind.STUMBLE
	if r < w[0] + w[1]:
		return Kind.BUCKLE
	return Kind.STIFF


func _init(controller: RagdollController, fall_kind: int, why: int, strength: float, is_dead: bool, 
		dir: Vector3, hit: bool, running: DollStagger) -> void :
	ctrl = controller
	rd = controller.ragdoll
	kind = fall_kind
	cause = why
	base = strength
	dead = is_dead
	after = AFTER[kind]
	var pelvis =  rd.body("pelvis")
	_height0 = maxf(0.5, pelvis.global_position.y - ctrl._ground_y())
	match kind:
		Kind.STUMBLE:
			_start_stagger(running)
			_stumble_curves()
			posture.flex = STUMBLE_FLEX
			_lean_dir = _flat(dir)
			_lean = randf_range(STUMBLE_LEAN.x, STUMBLE_LEAN.y)
			_phase = randf() * TAU
			_neck = randf_range(STUMBLE_NECK.x, STUMBLE_NECK.y)
			_knee = randf_range(STUMBLE_KNEE.x, STUMBLE_KNEE.y)
			_knee_t = _leg_end()
			_end = _knee_t + STUMBLE_OVER
			_nudge(dir * (STUMBLE_HIT_PUSH if hit else randf_range(STUMBLE_PUSH.x, STUMBLE_PUSH.y)))
		Kind.BUCKLE:
			_start_stagger(running)
			curves = {
				"legs": [randf_range(0.0, 0.12), randf_range(0.3, 0.5), 0.06], 
				"trunk": [randf_range(0.4, 0.7), 0.8, 0.2], 
				"arms": [0.0, 0.3, 0.08], 
				"head": [0.1, 0.4, 0.1], 
			}
			posture.no_step = 99.0
			posture.flex = BUCKLE_FLEX
			_lean_dir = _flat(dir)
			_lean = BUCKLE_LEAN
			_neck = BUCKLE_NECK
			_knee = BUCKLE_KNEE
			_knee_t = _leg_end()
			_end = BUCKLE_MAX
		Kind.STIFF:
			if running != null:
				running.release()
			for part in rd.bodies:
				if part != "pelvis":
					rd.pose_override[part] = ctrl._rel(part)
			_stiff_strengths()
			_rigidify()
			_tip(_flat(dir), randf_range(STIFF_SPIN.x, STIFF_SPIN.y) * (STIFF_HIT_SPIN if hit else 1.0))
			_end = STIFF_MAX


func _start_stagger(running: DollStagger) -> void :
	stagger = running if running != null else DollStagger.new(rd, ctrl.profile.live())
	stagger.impact = false
	stagger.never_steady = true
	posture = DollPosture.new()
	stagger.posture = posture
	rd.set_strength(rd.bodies.keys(), base)


func _stumble_curves() -> void :
	match cause:
		Cause.FAINT:
			curves = {
				"legs": [randf_range(0.2, 0.5), randf_range(1.5, 2.5), 0.15], 
				"trunk": [0.6, 2.0, 0.35], 
				"arms": [0.2, 0.6, 0.12], 
				"head": [0.1, 0.6, 0.12], 
			}
		Cause.BLOW, Cause.HEAD:
			curves = {
				"legs": [randf_range(0.2, 0.6), randf_range(1.0, 1.8), 0.15], 
				"trunk": [0.5, 1.5, 0.3], 
				"arms": [0.0, 0.25, 0.1], 
				"head": [0.0, 0.2, 0.08], 
			}
		_:
			curves = {
				"legs": [randf_range(0.5, 0.9), randf_range(1.6, 2.4), 0.12], 
				"trunk": [1.0, 1.8, 0.3], 
				"arms": [0.0, 0.35, 0.1], 
				"head": [0.0, 0.3, 0.1], 
			}
	if GameSettings.dramatic_ragdoll:
		for group in ["legs", "trunk"]:
			var c: Array = curves[group]
			curves[group] = [float(c[0]) * DRAMA_HOLD, float(c[1]) * DRAMA_FADE, c[2]]


func _leg_end() -> float:
	var c: Array = curves["legs"]
	return float(c[0]) + float(c[1])


func tone(group: String) -> float:
	var c: Array = curves.get(group, [])
	if c.is_empty():
		return 1.0
	var k =  clampf((t - float(c[0])) / maxf(float(c[1]), 0.001), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	return lerpf(1.0, float(c[2]), k)


func tick(dt: float, air: bool) -> bool:
	t += dt
	if t > _end:
		return false
	if kind == Kind.STIFF:
		return _tick_stiff()
	var ramp =  clampf(t / _knee_t, 0.0, 1.0)
	posture.knee = _knee * ramp * ramp
	posture.neck = _neck * clampf(t / NECK_RAMP, 0.0, 1.0)
	posture.lean = _lean_now()
	stagger.tone = {
		"legs": tone("legs"), 
		"trunk": tone("trunk"), 
		"arms": tone("arms"), 
		"head": tone("head"), 
		"upright": tone("trunk") if kind == Kind.BUCKLE else tone("legs"), 
	}
	return stagger.tick(dt, base, air) != DollStagger.Result.FELL


func _lean_now() -> Vector3:
	if kind == Kind.BUCKLE:
		return _lean_dir * _lean * clampf(t / NECK_RAMP, 0.0, 1.0)
	var k =  lerpf(STUMBLE_LEAN_START, 1.0, clampf(t / _knee_t, 0.0, 1.0)) * clampf(t / STUMBLE_LEAN_RAMP, 0.0, 1.0)
	var turn =  deg_to_rad(WANDER_DEG) * sin(TAU * WANDER_HZ * t + _phase)
	return _lean_dir.rotated(Vector3.UP, turn) * _lean * k


func _tick_stiff() -> bool:
	_stiff_strengths()
	var tilt =  rad_to_deg(rd.body("chestU").global_basis.y.angle_to(Vector3.UP))
	var h =  rd.body("pelvis").global_position.y - ctrl._ground_y()
	return tilt < STIFF_END_TILT and h > _height0 * STIFF_END_HEIGHT


func _stiff_strengths() -> void :
	rd.set_strength(THIGHS_SHINS, STIFF_LEGS * base)
	rd.set_strength(FEET, STIFF_FEET * base)
	rd.set_strength(SPINE, STIFF_TRUNK * base)
	rd.set_strength(HEAD, STIFF_HEAD * base)
	rd.set_strength(ARMS, STIFF_ARMS * base)
	rd.set_response(THIGHS_SHINS, STIFF_RESPONSE["legs"])
	rd.set_response(SPINE, STIFF_RESPONSE["trunk"])
	rd.set_response(HEAD, STIFF_RESPONSE["head"])
	rd.set_response(ARMS, STIFF_RESPONSE["arms"])


func fell() -> void :
	match kind:
		Kind.BUCKLE:
			_tip(_lean_dir, randf_range(BUCKLE_TIP.x, BUCKLE_TIP.y))
		Kind.STUMBLE:
			var v: Vector3 = rd.center_of_mass()[1]
			v.y = 0.0
			_tip(v.normalized() if v.length() > 0.3 else _lean_now(), randf_range(STUMBLE_TIP.x, STUMBLE_TIP.y))


func release() -> void :
	if stagger != null:
		stagger.release()
		stagger = null


func steps() -> int:
	return stagger.steps if stagger != null else 0


func _nudge(dv: Vector3) -> void :
	for part in rd.bodies:
		if rd.is_dynamic(part) and rd.is_attached(part):
			var b =  rd.body(part)
			b.apply_central_impulse(dv * b.mass)


func _rigidify() -> void :
	var parts: Array = []
	var m =  0.0
	var com =  Vector3.ZERO
	var mom =  Vector3.ZERO
	for part in rd.bodies:
		if rd.is_dynamic(part) and rd.is_attached(part):
			var b =  rd.body(part)
			parts.append(b)
			m += b.mass
			com += b.global_position * b.mass
			mom += b.linear_velocity * b.mass
	if m <= 0.0:
		return
	com /= m
	var v =  mom / m
	var ang =  Vector3.ZERO
	var ix =  Vector3.ZERO
	var iy =  Vector3.ZERO
	var iz =  Vector3.ZERO
	for b: RigidBody3D in parts:
		var r =  b.global_position - com
		ang += r.cross((b.linear_velocity - v) * b.mass)
		var rr =  r.dot(r)
		ix += b.mass * Vector3(rr - r.x * r.x, - r.x * r.y, - r.x * r.z)
		iy += b.mass * Vector3( - r.y * r.x, rr - r.y * r.y, - r.y * r.z)
		iz += b.mass * Vector3( - r.z * r.x, - r.z * r.y, rr - r.z * r.z)
	var inertia =  Basis(ix, iy, iz)
	if absf(inertia.determinant()) < 1e-06:
		return
	var omega =  inertia.inverse() * ang
	for b: RigidBody3D in parts:
		var st =  PhysicsServer3D.body_get_direct_state(b.get_rid())
		if st == null:
			continue
		st.linear_velocity = v + omega.cross(b.global_position - com)
		st.angular_velocity = omega


func _tip(dir: Vector3, spin: float) -> void :
	if dir.length() < 0.1:
		return
	var pivot =  (rd.body("footL").global_position + rd.body("footR").global_position) * 0.5
	pivot.y = ctrl._ground_y()
	var omega =  Vector3.UP.cross(dir.normalized()) * spin
	for part in rd.bodies:
		if not rd.is_dynamic(part) or not rd.is_attached(part):
			continue
		var b =  rd.body(part)
		var st =  PhysicsServer3D.body_get_direct_state(b.get_rid())
		if st == null:
			continue
		st.linear_velocity += omega.cross(b.global_position - pivot)
		st.angular_velocity += omega


static func _flat(v: Vector3) -> Vector3:
	var f =  Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length() > 0.001 else Vector3.FORWARD
