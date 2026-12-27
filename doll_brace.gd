class_name DollBrace
extends RefCounted

const LOOK_AHEAD =  0.45
const MIN_SPEED =  3.0
const HEAD_SPEED =  9.0
const RELEASE =  0.35
const FADE =  0.25
const STRENGTH =  1.6
const FOLLOW_TAU =  0.06
const GRAVITY =  9.81
const FACE_DOWN =  -0.3
const BACK_DOWN =  0.3
const HEAD_FIRST =  -0.15
const REACH =  0.92
const LEAD =  0.12
const HEAD_SPOT =  Vector3(0.09, 0.03, -0.05)
const TURN_MAX =  1.6
const SIDES =  ["L", "R"]
const TOPPLE_TILT =  20.0
const TOPPLE_OFF =  18.0
const TOPPLE_VY =  0.8
const TOPPLE_HIGH =  0.5
const TOPPLE_PELVIS =  0.25
const TOPPLE_VIGOR =  0.3
const TOPPLE_FADE =  0.12
const TOPPLE_LAND =  0.3
const TOPPLE_STILL =  0.4
const TOPPLE_RELEASE =  1.6
const TOPPLE_DOWN =  0.27
const TOPPLE_SETTLE =  0.25
const LOWER_SPEED =  0.3
const TOPPLE_MAX =  2.5
const TOPPLE_STRENGTH =  2.0
const TOPPLE_RESPONSE =  12.0
const NECK_RESPONSE =  6.0
const TOPPLE_HURT =  0.6
const TOPPLE_WIDE =  1.25
const TOPPLE_ARM =  0.85
const KNEE_DOWN =  0.2
const TOPPLE_AHEAD =  0.2
const NECK_UP =  Vector2(-38.0, -22.0)
const NECK_TUCK =  Vector2(26.0, 14.0)
const SPINE =  ["waist", "chestL", "chestU"]
const SPINE_FWD =  -4.0
const SPINE_BACK =  8.0
const LEGS_FWD =  Vector2(-15.0, 40.0)
const LEGS_BACK =  Vector2(-35.0, 60.0)
const BODY_STRENGTH =  0.8
const BODY_RESPONSE =  10.0
const TOPPLE_BACK_OUT =  0.22
const BACK_BEHIND =  0.3
const BACK_FALL =  -0.35
const MODE_SWAP =  0.15
const HAND_DOWN =  0.1
const ABSORB_T =  0.45
const ABSORB_PUSH =  0.12
const ABSORB_SOFT =  0.5

static var topple =  true

var ctrl: RagdollController
var rd: Ragdoll
var mode =  ""
var toppling =  false

var _k =  0.0
var _ground_t =  0.0
var _rel =  {}
var _driven: Array = []
var _landed =  false
var _topple_t =  0.0
var _fall =  Vector3.ZERO
var _absorb =  {"L": -1.0, "R": -1.0}
var _g =  0.0


func _init(controller: RagdollController) -> void :
	ctrl = controller
	rd = controller.ragdoll


func tick(dt: float, air: bool) -> void :
	if not _able(air):
		stop()
		return
	if air and toppling:
		stop()
	if not air and (toppling or mode == ""):
		if _tick_topple(dt):
			_drive(dt)
		return
	if air:
		_ground_t = 0.0
		if mode == "":
			mode = _choose()
			if mode == "":
				return
			_rel.clear()
		elif mode == "hands" and rd.body("chestU").global_basis.z.y > FACE_DOWN and _choose() == "head":
			mode = "head"
		_k = minf(1.0, _k + dt / FADE)
	else:
		if mode == "":
			return
		if ctrl._stagger_body != null:
			stop()
			return
		_ground_t += dt
		if _ground_t > RELEASE:
			_k -= dt / FADE
			if _k <= 0.0:
				stop()
				return
	_drive(dt)


func stop() -> void :
	if toppling:
		for part in _driven:
			rd.response[part] = Ragdoll.MUSCLE_RESPONSE
	mode = ""
	toppling = false
	_landed = false
	_k = 0.0
	_ground_t = 0.0
	_absorb = {"L": -1.0, "R": -1.0}
	_rel.clear()
	for part in _driven:
		rd.pose_override.erase(part)
	_driven.clear()


func catching() -> bool:
	return toppling and not _landed


func _able(air: bool) -> bool:
	if ctrl.dead or ctrl.state != RagdollController.State.DYNAMIC or ctrl.getup_on_request:
		return false
	if ctrl._wet or ctrl.seated or ctrl._takeoff != null or rd.held() or ctrl._prep:
		return false
	if not air and (toppling or mode == ""):
		return topple and ctrl.vigor >= TOPPLE_VIGOR
	if ctrl._stagger_body != null and not ctrl._stagger_body.airborne():
		return false
	return ctrl.vigor >= RagdollController.CRITICAL and not (ctrl.dying and ctrl.vigor < RagdollController.WOUNDED)


func _tick_topple(dt: float) -> bool:
	var chest =  rd.body("chestU")
	var vy =  chest.linear_velocity.y
	if not toppling and vy > - TOPPLE_VY:
		return false
	var g =  ctrl._ground_y()
	_g = g
	var up =  (chest.global_position - _pivot(g)).normalized()
	var trunk =  (chest.global_position - rd.body("pelvis").global_position).normalized()
	var tilt =  rad_to_deg(maxf(up.angle_to(Vector3.UP), trunk.angle_to(Vector3.UP)))
	var h =  chest.global_position.y - g
	if not toppling:
		if tilt < TOPPLE_TILT or h < TOPPLE_HIGH:
			return false
		if rd.body("pelvis").global_position.y - g < TOPPLE_PELVIS:
			return false
		_fall = _fall_dir(up)
		var face =  _flat(rd.body("pelvis").global_basis.z)
		mode = "back" if _fall.dot(face) < BACK_FALL else "hands"
		toppling = true
		_landed = false
		_topple_t = 0.0
		_ground_t = 0.0
		_absorb = {"L": -1.0, "R": -1.0}
		_rel.clear()
	_topple_t += dt
	_fall = _fall.slerp(_fall_dir(up), 1.0 - exp( - dt / 0.15)).normalized()
	for side in SIDES:
		if float(_absorb[side]) < 0.0 and _hand_down(side, g):
			_absorb[side] = 0.0
		elif float(_absorb[side]) >= 0.0:
			_absorb[side] = minf(1.0, float(_absorb[side]) + dt / ABSORB_T)
	if not _landed:
		var any_down =  float(_absorb.L) >= 0.0 or float(_absorb.R) >= 0.0
		if not any_down:
			var d =  _fall.dot(_flat(rd.body("pelvis").global_basis.z))
			if mode == "hands" and d < BACK_FALL - MODE_SWAP:
				mode = "back"
			elif mode == "back" and d > BACK_FALL + MODE_SWAP:
				mode = "hands"
		if h < TOPPLE_LAND or (any_down and absf(vy) < TOPPLE_STILL) or _topple_t > TOPPLE_MAX:
			_landed = true
		elif tilt < TOPPLE_OFF and not any_down:
			_k -= dt / FADE
			if _k <= 0.0:
				stop()
				return false
			return true
		_k = minf(1.0, _k + dt / TOPPLE_FADE)
		return true
	_ground_t += dt
	if (h < TOPPLE_DOWN and _ground_t > TOPPLE_SETTLE) or _ground_t > TOPPLE_RELEASE:
		_k -= dt / FADE
		if _k <= 0.0:
			stop()
			return false
	return true


func _fall_dir(up: Vector3) -> Vector3:
	var v =  rd.body("chestU").linear_velocity
	v.y = 0.0
	if v.length() > 0.4:
		return v.normalized()
	var f =  Vector3(up.x, 0.0, up.z)
	if f.length() > 0.15:
		return f.normalized()
	return _fall if _fall.length_squared() > 0.5 else _flat(rd.body("chestU").global_basis.z)


func _pivot(g: float) -> Vector3:
	var at =  Vector3.ZERO
	var n =  0
	for side in SIDES:
		if rd.is_attached("shin" + side):
			var knee =  rd.joint_position("shin" + side)
			if knee.y - g < KNEE_DOWN:
				at += knee
				n += 1
	return at / n if n > 0 else _feet()


func _feet() -> Vector3:
	var at =  Vector3.ZERO
	var n =  0
	for side in SIDES:
		if rd.is_attached("foot" + side):
			at += rd.body("foot" + side).global_position
			n += 1
	if n == 0:
		return rd.body("pelvis").global_position + Vector3.DOWN * 0.9
	return at / n


func _flat(v: Vector3) -> Vector3:
	var f =  Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length_squared() > 1e-06 else Vector3.FORWARD


func _hand_down(side: String, g: float) -> bool:
	var hand =  rd.body("hand" + side)
	if hand == null or not rd.is_attached("hand" + side):
		return false
	return hand.global_position.y - g < HAND_DOWN


func _choose() -> String:
	var cm: Array = rd.center_of_mass()
	var v: Vector3 = cm[1]
	var h =  ctrl._lowest_part_y() - ctrl._ground_y()
	var t =  (v.y + sqrt(maxf(v.y * v.y + 2.0 * GRAVITY * maxf(h, 0.0), 0.0))) / GRAVITY
	if t > LOOK_AHEAD:
		return ""
	var hit =  Vector3(v.x, v.y - GRAVITY * t, v.z)
	if hit.length() < MIN_SPEED:
		return ""
	var chest =  rd.body("chestU")
	var spin =  chest.angular_velocity
	var face_dir =  chest.global_basis.z.normalized()
	var up_dir =  chest.global_basis.y.normalized()
	if spin.length() > 0.05:
		var turn =  minf(spin.length() * t, TURN_MAX)
		face_dir = face_dir.rotated(spin.normalized(), turn)
		up_dir = up_dir.rotated(spin.normalized(), turn)
	var face =  face_dir.y
	var head_low =  minf(rd.body("head").global_position.y - rd.body("pelvis").global_position.y, up_dir.y * 0.6)
	if hit.length() >= HEAD_SPEED or face > BACK_DOWN or head_low < HEAD_FIRST * 4.0:
		return "head"
	return "hands"


func _drive(dt: float) -> void :
	var follow =  1.0 - exp( - dt / FOLLOW_TAU)
	if toppling:
		_drive_topple(follow)
		return
	var s =  ctrl.profile.air_strength * ctrl.vigor * lerpf(1.0, STRENGTH, _k)
	var want =  {}
	var arms =  not ctrl.edge.busy()
	if mode == "hands":
		want["neck"] = Quaternion(Vector3.RIGHT, deg_to_rad(-14.0))
		want["head"] = Quaternion(Vector3.RIGHT, deg_to_rad(-8.0))
		for side in ["L", "R"]:
			want["thigh" + side] = Quaternion(Vector3.RIGHT, deg_to_rad(-18.0))
			want["shin" + side] = Quaternion(Vector3.RIGHT, deg_to_rad(28.0))
	else:
		want["neck"] = Quaternion(Vector3.RIGHT, deg_to_rad(24.0))
		want["head"] = Quaternion(Vector3.RIGHT, deg_to_rad(14.0))
		for side in ["L", "R"]:
			want["thigh" + side] = Quaternion(Vector3.RIGHT, deg_to_rad(-45.0))
			want["shin" + side] = Quaternion(Vector3.RIGHT, deg_to_rad(80.0))
	var out =  {}
	for part in want:
		out[part] = ctrl._rest_rel(part) * (want[part] as Quaternion)
	if arms:
		for side in ["L", "R"]:
			if rd.limbs != null and not rd.limbs.arm_ok(side):
				continue
			var sol =  _arm(side)
			for part in sol:
				out[part] = sol[part]
	for part in out:
		if not rd.bodies.has(part) or not rd.is_attached(part) or rd.free_parts.has(part):
			continue
		var target: Quaternion = rd.target_rel(part).slerp(out[part], _k)
		var cur: Quaternion = _rel.get(part, rd.pose_override.get(part, ctrl._rel(part)))
		_rel[part] = cur.slerp(target, follow)
		rd.pose_override[part] = _rel[part]
		rd.strength[part] = s
		if not part in _driven:
			_driven.append(part)


func _drive_topple(follow: float) -> void :
	var g =  _g
	var base_s =  TOPPLE_STRENGTH * lerpf(TOPPLE_HURT, 1.0, clampf(ctrl.vigor, 0.0, 1.0))
	var out =  {}
	var s =  {}
	var fwd =  mode == "hands"
	var want =  {"neck": NECK_UP.x if fwd else NECK_TUCK.x, "head": NECK_UP.y if fwd else NECK_TUCK.y}
	var legs =  ctrl._stagger_body == null
	if legs:
		for part in SPINE:
			want[part] = SPINE_FWD if fwd else SPINE_BACK
		for side in SIDES:
			want["thigh" + side] = LEGS_FWD.x if fwd else LEGS_BACK.x
			want["shin" + side] = LEGS_FWD.y if fwd else LEGS_BACK.y
	for part in want:
		out[part] = ctrl._rest_rel(part) * Quaternion(Vector3.RIGHT, deg_to_rad(float(want[part])))
		s[part] = base_s * (BODY_STRENGTH if part in SPINE or part.begins_with("thigh") or part.begins_with("shin") else 1.0)
	if legs:
		for part in want:
			if part != "neck" and part != "head":
				rd.response[part] = Ragdoll.MUSCLE_RESPONSE * _stiff(BODY_RESPONSE)
	rd.response["neck"] = Ragdoll.MUSCLE_RESPONSE * _stiff(NECK_RESPONSE)
	rd.response["head"] = Ragdoll.MUSCLE_RESPONSE * _stiff(NECK_RESPONSE)
	if not ctrl.edge.busy():
		for side in SIDES:
			if rd.limbs != null and not rd.limbs.arm_ok(side):
				continue
			var sol =  _arm_topple(side, g)
			var a =  maxf(float(_absorb[side]), 0.0)
			for part in sol:
				out[part] = sol[part]
				s[part] = base_s * lerpf(1.0, ABSORB_SOFT, a)
				rd.response[part] = Ragdoll.MUSCLE_RESPONSE * lerpf(TOPPLE_RESPONSE, 1.0, a)
	var fresh =  ctrl._stagger_body != null
	for part in out:
		if not rd.bodies.has(part) or not rd.is_attached(part) or rd.free_parts.has(part):
			continue
		var from: Quaternion = rd.pose_override.get(part, rd.target_rel(part)) if fresh else rd.target_rel(part)
		var target: Quaternion = from.slerp(out[part], _k)
		var cur: Quaternion = _rel.get(part, rd.pose_override.get(part, ctrl._rel(part)))
		_rel[part] = cur.slerp(target, follow)
		rd.pose_override[part] = _rel[part]
		rd.strength[part] = float(s[part])
		if not part in _driven:
			_driven.append(part)


func _stiff(r: float) -> float:
	return lerpf(r, 1.0, clampf(_ground_t / TOPPLE_RELEASE, 0.0, 1.0)) if _landed else r


func _arm_topple(side: String, g: float) -> Dictionary:
	var reach =  ctrl.injury.reach
	var chest =  rd.body("chestU")
	var s =  rd.joint_position("uarm" + side)
	var arm =  reach._arm_len(side)
	var outward =  _flat(s - chest.global_position)
	var spot: Vector3
	if mode == "back":
		var hip =  rd.body("pelvis").global_position
		spot = Vector3(hip.x, g, hip.z) + _fall * BACK_BEHIND + outward * TOPPLE_BACK_OUT
	else:
		var piv =  _pivot(g)
		var r =  (s - piv).length()
		var across =  Vector3.UP.cross(_fall).normalized()
		var wide =  across * (s - piv).dot(across) * TOPPLE_WIDE
		spot = Vector3(piv.x, g, piv.z) + _fall * (sqrt(maxf(r * r - arm * arm * TOPPLE_ARM * TOPPLE_ARM, 0.0)) + TOPPLE_AHEAD) + wide
	var to =  spot + Vector3.UP * DollReach.HAND_HALF.z - s
	var full =  arm * REACH
	var a =  float(_absorb[side])
	var length =  minf(to.length(), full)
	if a >= 0.0:
		length = minf(to.length() + ABSORB_PUSH * (1.0 - a), full)
	if _landed:
		length = maxf(length - LOWER_SPEED * _ground_t, arm * 0.3)
	if mode == "back":
		var cb =  chest.global_basis.orthonormalized()
		var lateral =  cb.x * signf((chest.global_transform.affine_inverse() * s).x)
		return reach._solve_pole(side, s + to.normalized() * length, Vector3.UP, "brace", (lateral * 0.6 - cb.z * 0.7 - cb.y * 0.2).normalized())
	return reach._solve(side, s + to.normalized() * length, Vector3.UP, "brace")


func _arm(side: String) -> Dictionary:
	var reach =  ctrl.injury.reach
	var s =  rd.joint_position("uarm" + side)
	if mode == "hands":
		var v: Vector3 = (rd.center_of_mass()[1] as Vector3)
		var flat =  Vector3(v.x, 0.0, v.z)
		var lead =  flat.normalized() * LEAD if flat.length_squared() > 0.25 else Vector3.ZERO
		var ground =  Vector3(s.x, ctrl._ground_y(), s.z) + lead
		var aim =  s + (ground - s).limit_length(reach._arm_len(side) * REACH)
		return reach._solve(side, aim, Vector3.UP, "brace")
	var head =  rd.body("head")
	var sx =  signf((head.global_transform.affine_inverse() * s).x)
	var spot =  Vector3(sx * HEAD_SPOT.x, HEAD_SPOT.y, HEAD_SPOT.z)
	var n =  (head.global_basis * Vector3(sx, 0.0, -0.4)).normalized()
	var at =  head.global_transform * spot + n * (DollReach.HAND_HALF.z + DollReach.CLEAR)
	return reach._solve(side, at, n, "head")
