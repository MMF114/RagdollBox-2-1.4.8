




































class_name Ragdoll
extends Node3D


signal hit(part_name: String, pos: Vector3, dir: Vector3, impulse: float)

signal exploded(ex: Explosion)

signal grip_changed(part: String)

enum Vis{ANIM, PHYS, BLEND, NET}







const MUSCLE_TAU =  0.035


const MUSCLE_MAX_SPEED =  9.0










const MUSCLE_RESPONSE =  0.8



const LIMP_DAMP =  0.12
const LIMP_TORQUE =  6.0
const FRICTION =  0.8
const REST_LIN =  0.25
const REST_ANG =  0.6
const REST_TIME =  0.5
const SLEEP_TIME =  1.5
const REST_MOVE =  0.01
const REST_TURN =  2.0






const GRIP_MIN_MASS =  3.0
const NAIL_MIN_MASS =  6.0




var hitboxes_when_animated =  true



var collide_reactions =  true
var collide_impulse_k =  0.06
var collide_min_impulse =  4.0
var collide_mass_max =  140.0
var collide_player_mass =  80.0
var on_feet =  true
var blow =  false
var heavy_hit: Callable
const DOLL_KNOCK_DV =  1.8
const FORGET_MASS =  500.0
const THROWN_SPEED =  4.0

var heavy_mass =  20.0
var heavy_step_dv =  0.3
var mass_total =  0.0


const BUMP_SENSE_R =  1.4
const KICK_DV =  0.4
const KICK_DW =  1.0
const KICK_COMING =  0.5
const KICK_FORCE =  250.0

var _bump_sense: Area3D
var _bump_near =  {}
var _near_movers =  {}







var _bump_v: Dictionary = {}
var _bump_w: Dictionary = {}
var _kick_v: Dictionary = {}
var _kick_w: Dictionary = {}
var _touched: Array = []
var _stale: Array = []

var avatar: PlayerAvatar


var bleeding: DollBleeding
var limbs: DollLimbs
var armor: DollArmor
var bodies: Dictionary = {}

var strength: Dictionary = {}
var strength_base: Dictionary = {}
var muscle_mul: Dictionary = {}

var response: Dictionary = {}


var pin: Dictionary = {}



var pin_freq =  20.0



var pose_override: Dictionary = {}

var grip_part =  ""

var grip_strain =  0.0
var nails: Dictionary = {}
var carrier: Node3D:
	set(v):
		carrier = v
		if v != null:
			_carrier_last = v.global_transform
var _carrier_last =  Transform3D.IDENTITY
var _carrier_rel =  {}
var _grip_mass =  GRIP_MIN_MASS

var _skel: Skeleton3D
var _bone: Dictionary = {}
var _home: Dictionary = {}
var _home_n: Dictionary = {}
var _rest_q: Dictionary = {}
var _joints: Array[Dictionary] = []
var _order: Array[Dictionary] = []
var _joint_by: Dictionary = {}
var _gap: Dictionary = {}
var _brace: Dictionary = {}
var _braced: Dictionary = {}
var _brace_t =  0.0
var _length_axis: Dictionary = {}
var _dynamic: Dictionary = {}
var _target: Dictionary = {}
var _target_prev: Dictionary = {}
var _target_lin: Dictionary = {}
var _target_ang: Dictionary = {}
var _vel_from: Dictionary = {}
var _vel_done: Dictionary = {}
var _vel_dt =  1.0
var _vis: Dictionary = {}
var _blend_from: Dictionary = {}
var _blend_t: Dictionary = {}
var _blend_len: Dictionary = {}
var _hold_from: Dictionary = {}
var _hold_t: Dictionary = {}
var _hold_len: Dictionary = {}
var _phys_prev: Dictionary = {}
var _phys_curr: Dictionary = {}
var _hitboxes_on =  true
var _rids: Array[RID] = []
var net_driven =  false
var _net_xf: Dictionary = {}
var follow_modifiers =  false
var reacting =  false
var follow_live =  false
var follow_lean =  false
var follow_layers =  false
var follow_ground =  false
var _final_n =  -1
var _final: Dictionary = {}
var player_owned =  false
var asleep =  false
var idle =  false
static var dormancy =  true
static var rest_by_move =  OS.get_environment("RDB2_RESTMOVE") != "0"
var parked =  false
var pose_every =  1
var _pose_skip =  0
var _pose_dt =  0.0
var _rest_t =  0.0
var _sleep_ok =  false
var _rest_pos =  PackedVector3Array()
var _rest_x =  PackedVector3Array()
var _rest_z =  PackedVector3Array()
var _rest_clock =  0.0
var _rest_still =  false
var _slept_drawn =  false
var _dyn_count =  0
var _moving_vis =  0

var debug_muscles =  Vector2i.ZERO
var free_parts: Dictionary = {}
var cut_at: Dictionary = {}
var gone_parts: Dictionary = {}
var stump_keep: Dictionary = {}
var half_at: Dictionary = {}
var slack: Dictionary = {}
var _dislocation: DollDislocation
var gib_grip =  ""
var replica =  false
var _free_dyn =  0
var _box_full: Dictionary = {}
var solid: Dictionary = {}
var _sep: Array = []
var _sep_done: Array = []
var _sep_t =  0
var _net_free: Dictionary = {}
var _hang: Dictionary = {}
var _net_hang: Dictionary = {}
var _core: Object
var stance_enabled =  false
var stance_accel =  30.0
var stance_spin =  150.0
var stance_strength =  1.0
var stance_freq =  60.0
var stance_predict =  0.5
var stance_holds: Dictionary = {}
var _stance: Dictionary = {}
var _loose: Dictionary = {}
var _stance_count =  0
var _stance_live =  false
var _stance_near =  true
var _stance_near_t =  0
var _self_off: Dictionary = {}
var _dev_prev: Dictionary = {}
var _dev_curr: Dictionary = {}
var _dev_shown: Dictionary = {}
var _dev_k =  0.0
var _ff_v: Dictionary = {}
var _ff_w: Dictionary = {}
var _vp: Dictionary = {}
var _wp: Dictionary = {}
var _stance_stale =  0
var _proc_clock =  0.0
var _skel_clock =  0.0
var _skel_n =  0
var _skel_seen =  -1
var _fresh_clock =  0.0
var _t_fresh: Dictionary = {}
var _t_used: Dictionary = {}
var _rebase =  false
var _calm_t =  STANCE_LINGER + 1.0
var stance_want =  false
var stance_slot =  false
var _probe_t =  0
var _probe_near =  false
var _probe_q: PhysicsShapeQueryParameters3D
var _strength_set =  -1.0

const STANCE_BLEND =  0.15
const STANCE_SNAP =  0.5
const STANCE_NEAR_EVERY =  15
const DEV_ZONE =  0.07
const DEV_RAMP =  0.05
const DEV_RISE =  0.06
const DEV_FALL =  0.4
const FF_ACCEL =  1000.0
const FF_SPIN =  10000.0

const DEV_SPEED =  0.03
const FREE_ACCEL =  300.0
const FREE_SPIN =  3000.0
const STANCE_SLIDE =  ["footL", "footR", "shinL", "shinR"]
const STANCE_LINGER =  0.6
const STANCE_PROBE_EVERY =  6
const STANCE_PROBE_MAX =  32

const SEP_EVERY =  5
const HALF_LOOSE_K =  1.6
const HALF_LOOSE_ADD =  0.35
const HALF_LOOSE_MAX =  2.8
const HANG_JOINTS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]
const HANG_BLEND =  0.3
const SEP_MARGIN =  0.02
const SEVER_SPEED =  8.0
const CLOSE_MIN =  0.001
const CLOSE_STEP =  0.0001
const CLOSE_KEEP =  0.64
const CLOSE_FIXED =  1000000.0
const CLOSE_SPIN =  40.0
const QUIET_LIN =  0.5
const QUIET_SPIN =  4.0
const WAKE_LIN =  1.5
const WAKE_SPIN =  25.0
const BRACE_K =  1.0
const BRACE_KEEP =  0.85
const BRACE_MIN =  50.0
const BRACE_STEP =  0.15
static var brace_on =  OS.get_environment("RDB2_BRACE") != "0"
static var close_joints =  OS.get_environment("RDB2_JOINT_CLOSE") != "0"
var close_off =  false:
	set(v):
		close_off = v
		_gap.clear()
static var settle_quiet =  OS.get_environment("RDB2_SETTLE_QUIET") != "0"
var _quiet =  false
const SEVER_SPIN =  25.0
const POSE_SKIN =  0.01
const POSE_FLOOR =  0.6
const POSE_DEEP =  0.6
const GIB_HIT_DV =  5.0


func _init(body_avatar: PlayerAvatar) -> void :
	avatar = body_avatar
	name = "Ragdoll"


func _ready() -> void :
	player_owned = get_parent() is Player
	get_tree().physics_frame.connect(_limit_kicks)
	DollLod.register(self)
	_skel = avatar.skeleton
	_skel.skeleton_updated.connect(_on_skeleton_updated)
	_build_parts()
	_build_joints()
	_core = Native.make(&"RagdollCore")
	if _core != null:
		_core.setup({
			"names": _bone.keys(), "bone": _bone, "home": _home, "home_n": _home_n, "skel": _skel, 
			"bodies": bodies, "meshes": avatar._parts, "strength": strength, "response": response, "pin": pin, 
			"pose_override": pose_override, "dynamic": _dynamic, "free_parts": free_parts, "cut_at": cut_at, 
			"target": _target, "vel_from": _vel_from, "target_lin": _target_lin, "target_ang": _target_ang, 
			"vel_done": _vel_done, "phys_prev": _phys_prev, "phys_curr": _phys_curr, "net_free": _net_free, 
			"net_xf": _net_xf, "final": _final, "vis": _vis, "blend_from": _blend_from, "blend_t": _blend_t, 
			"blend_len": _blend_len, "joints": _joints, "torque": DollRig.TORQUE, 
			"hold_from": _hold_from, "hold_t": _hold_t, "hold_len": _hold_len, 
		})
	_update_targets(1.0 / Engine.physics_ticks_per_second)
	for part in bodies:
		_target_prev[part] = _target[part]
		(bodies[part] as DollPart).global_transform = _target[part]
	_set_hitboxes(hitboxes_when_animated)
	_build_bump_sense()


func _exit_tree() -> void :
	DollLod.unregister(self)




func _build_parts() -> void :
	var mat =  PhysicsMaterial.new()
	mat.friction = FRICTION
	mat.bounce = 0.0
	for part in DollGeometry.PARTS:
		var mi =  avatar.part(part)
		if mi == null:
			continue
		var spec: Dictionary = DollGeometry.PARTS[part]
		_bone[part] = _skel.find_bone(spec.bone)
		_home[part] = mi.transform
		_home_n[part] = Transform3D(mi.transform.basis.orthonormalized(), mi.transform.origin)

		var body =  DollPart.new()
		body.name = "RB_" + part
		body.part_name = part
		body.ragdoll = self
		body.set_meta("surface", "flesh")


		body.top_level = true
		body.mass = DollRig.MASS.get(part, 1.0)
		mass_total += body.mass
		body.physics_material_override = mat
		body.linear_damp = 0.02
		body.angular_damp = 0.05
		body.continuous_cd = GameSettings.physics_ccd
		body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		body.freeze = true
		body.can_sleep = false
		body.add_to_group(GameSettings.CCD_GROUP)


		body.contact_monitor = true
		body.max_contacts_reported = 4
		body.body_entered.connect(_on_part_touched.bind(body))
		var shape =  CollisionShape3D.new()
		var box =  BoxShape3D.new()
		box.size = spec.size
		shape.shape = box
		body.add_child(shape)
		add_child(body)


		body.global_transform = _rest_world(part)
		_rest_q[part] = body.global_basis.get_rotation_quaternion()
		bodies[part] = body
		strength[part] = 0.0
		response[part] = MUSCLE_RESPONSE
		pin[part] = 0.0
		_dynamic[part] = false
		_stance[part] = false
		_loose[part] = false
		_set_vis(part, Vis.ANIM)
		_rids.append(body.get_rid())


func _rest_world(part: String) -> Transform3D:
	var t: Transform3D = _skel.global_transform * _skel.get_bone_global_rest(_bone[part]) * _home_n[part]
	return Transform3D(t.basis.orthonormalized(), t.origin)


func _build_joints() -> void :

	var model =  _skel.global_transform.basis.orthonormalized()
	var model_inv =  _skel.global_transform.affine_inverse()
	for child in DollRig.PARENT:
		var parent: String = DollRig.PARENT[child]
		if not bodies.has(child) or not bodies.has(parent):
			continue
		var a: DollPart = bodies[parent]
		var b: DollPart = bodies[child]
		_box_full[child] = (b.get_child(0) as CollisionShape3D).shape.size
		_box_full[parent] = (a.get_child(0) as CollisionShape3D).shape.size
		var pivot: Vector3 = _skel.global_transform * _skel.get_bone_global_rest(_bone[child]).origin


		var x =  (b.global_position - pivot).normalized()
		var lateral =  model * Vector3.RIGHT
		var y =  (lateral - x * lateral.dot(x)).normalized()
		var z =  x.cross(y)
		var frame =  Transform3D(Basis(x, y, z), pivot)

		var rom: Dictionary = DollRig.ROM[child]
		var toward =  {"fwd": Vector3.BACK, "back": Vector3.FORWARD, "up": Vector3.UP}[rom.toward] as Vector3

		var lo =  Vector3.ZERO
		var hi =  Vector3.ZERO
		var swing: Array = rom.swing

		if y.cross(x).dot(model * toward) >= 0.0:
			lo.y = - deg_to_rad(swing[1])
			hi.y = deg_to_rad(swing[0])
		else:
			lo.y = - deg_to_rad(swing[0])
			hi.y = deg_to_rad(swing[1])
		var side: Array = rom.side
		var local_x =  (model_inv * pivot).x
		if absf(local_x) < 0.03:
			lo.z = - deg_to_rad(side[0])
			hi.z = deg_to_rad(side[0])
		else:
			var outward =  model * Vector3(signf(local_x), 0.0, 0.0)
			if z.cross(x).dot(outward) >= 0.0:
				lo.z = - deg_to_rad(side[1])
				hi.z = deg_to_rad(side[0])
			else:
				lo.z = - deg_to_rad(side[0])
				hi.z = deg_to_rad(side[1])
		lo.x = - deg_to_rad(rom.twist)
		hi.x = deg_to_rad(rom.twist)

		var joint =  _make_joint(parent, child, lo, hi)
		joint.global_transform = frame
		joint.node_a = joint.get_path_to(a)
		joint.node_b = joint.get_path_to(b)
		_joints.append({
			"child": child, "parent": parent, "joint": joint, 
			"frame_p": a.global_transform.affine_inverse() * frame, 
			"frame_c": b.global_transform.affine_inverse() * frame, 
			"lo": lo, "hi": hi, "motor": false, 
		})
		_length_axis[child] = (b.global_basis.inverse() * x).normalized()

	for j in _joints:
		_joint_by[j.child] = j
	_order = _joints.duplicate()
	_order.sort_custom( func(ja: Dictionary, jb: Dictionary) -> bool:
		return DollRig.hops(ja.child, "pelvis") < DollRig.hops(jb.child, "pelvis"))
	var names =  bodies.keys()
	for i in range(names.size()):
		for j in range(i + 1, names.size()):
			if DollRig.hops(names[i], names[j]) == 2:
				(bodies[names[i]] as DollPart).add_collision_exception_with(bodies[names[j]])


func _make_joint(parent: String, child: String, lo: Vector3, hi: Vector3) -> Generic6DOFJoint3D:
	var joint =  Generic6DOFJoint3D.new()
	joint.name = "J_%s_%s" % [parent, child]
	for axis in 3:
		var lo_v: float = - hi[axis]
		var hi_v: float = - lo[axis]
		match axis:
			0:
				joint.set_flag_x(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
				joint.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, lo_v)
				joint.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, hi_v)
				joint.set_flag_x(Generic6DOFJoint3D.FLAG_ENABLE_MOTOR, true)
				joint.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, 0.0)
			1:
				joint.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
				joint.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, lo_v)
				joint.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, hi_v)
				joint.set_flag_y(Generic6DOFJoint3D.FLAG_ENABLE_MOTOR, true)
				joint.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, 0.0)
			2:
				joint.set_flag_z(Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
				joint.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, lo_v)
				joint.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, hi_v)
				joint.set_flag_z(Generic6DOFJoint3D.FLAG_ENABLE_MOTOR, true)
				joint.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, 0.0)
	add_child(joint)
	joint.exclude_nodes_from_collision = true
	return joint




func _physics_process(dt: float) -> void :
	if bodies.is_empty():
		return
	if not _stale.is_empty():
		_recall_contacts()
	DollLod.tick(get_tree(), dt)
	var every =  pose_every if DollLod.on() else 1
	if Net.light:
		every = maxi(every, Net.RAGDOLL_EVERY_LIGHT)
	if every > 1 and _dyn_count == _free_dyn and not net_driven:
		idle = false
		_pose_dt += dt
		_pose_skip += 1
		if _pose_skip < every:
			_track_free()
			return
		dt = _pose_dt
	_pose_skip = 0
	_pose_dt = 0.0
	if not net_driven:
		_check_rest(dt)
		idle = asleep and dormancy and not player_owned
		if asleep:
			return
	else:
		idle = false
	if carrier != null:
		_follow_carrier()
	_update_targets(dt)
	for c in half_at:
		strength[c] = 0.0
		pin[c] = 0.0
	for p in _hang:
		pin[p] = 0.0
	if net_driven:
		if _stance_live:
			_set_stance(false)
		_track_free()
		return
	_refresh_stance()
	_take_touches()
	if _closing() and _dyn_count > 0 and not replica and not (_rest_t >= REST_TIME and _sleep_ok):
		if _quiet:
			_gap.clear()
		elif _core != null and Native.rag2:
			_core.close(_order, _loose, _gap, half_at, nails, 1.0 / Engine.physics_ticks_per_second)
		else:
			_close()
	if not _brace.is_empty() or not _braced.is_empty():
		_apply_brace()
	if _core != null:
		_core.move_bodies(replica)
	else:
		for part in bodies:
			var body: DollPart = bodies[part]
			if free_parts.has(part):
				if replica and _net_free.has(part):
					body.global_transform = _net_free[part]
			elif not _dynamic[part]:
				body.global_transform = _held(part, dt)
			_phys_prev[part] = _phys_curr.get(part, body.global_transform)
			_phys_curr[part] = body.global_transform
	_carrier_rel.clear()
	if carrier != null and _dyn_count > _free_dyn:
		var inv =  carrier.global_transform.affine_inverse()
		for part in bodies:
			if _dynamic[part] and not free_parts.has(part):
				_carrier_rel[part] = inv * (bodies[part] as DollPart).global_transform
	_separate()
	if _dyn_count > 0 and limbs != null and not replica and (Engine.get_physics_frames() + get_instance_id()) % DollCrush.TUG_EVERY == 0:
		DollCrush.of(self).check()
	if _rest_t >= REST_TIME and _sleep_ok:
		if settle_quiet:
			_motors_off()
		return
	_drive_pins(dt)
	if _stance_count > 0:
		_drive_stance(dt)
	if Net.light and (Engine.get_physics_frames() + get_instance_id()) % Net.RAGDOLL_EVERY_LIGHT != 0:
		return
	if _quiet and _sleep_ok:
		_motors_off()
	else:
		_drive_muscles(dt)
	_sense_bumps()


func _closing() -> bool:
	return close_joints and not close_off


func _close() -> void :
	var off =  {}
	var comp =  {}
	var fixed =  {}
	var dirty =  false
	var tick =  1.0 / Engine.physics_ticks_per_second
	for j in _order:
		var child: String = j.child
		var parent: String = j.parent
		if not comp.has(parent):
			comp[parent] = parent
			off[parent] = Vector3.ZERO
		if j.joint == null or not _loose[child] or not _loose[parent] or float(pin[child]) > 0.0 or float(pin[parent]) > 0.0:
			comp[child] = child
			off[child] = Vector3.ZERO
			_gap.erase(child)
			if j.joint != null and not _loose[parent]:
				fixed[child] = true
			continue
		var bp: DollPart = bodies[parent]
		var bc: DollPart = bodies[child]
		var rp =  bp.global_basis * (j.frame_p as Transform3D).origin
		var at: Vector3 = (j.frame_c as Transform3D).origin
		if half_at.has(child):
			at -= half_at[child] as Vector3
		var rc =  bc.global_basis * at
		var d =  bp.global_position + rp - bc.global_position - rc
		comp[child] = comp[parent]
		off[child] = (off[parent] as Vector3) + d
		if d.length_squared() > CLOSE_MIN * CLOSE_MIN:
			dirty = true
			var wp =  bp.angular_velocity
			var wc =  bc.angular_velocity
			var away =  Vector3.ZERO
			if maxf(wp.length_squared(), wc.length_squared()) < CLOSE_SPIN * CLOSE_SPIN:
				away = bp.linear_velocity + wp.cross(_turned_back(rp, wp, tick)) - bc.linear_velocity - wc.cross(_turned_back(rc, wc, tick))
			_gap[child] = ((_gap.get(child, Vector3.ZERO) as Vector3) + away * tick) * CLOSE_KEEP
		elif _gap.has(child):
			var left: Vector3 = (_gap[child] as Vector3) * CLOSE_KEEP
			if left.length_squared() < CLOSE_STEP * CLOSE_STEP:
				_gap.erase(child)
			else:
				_gap[child] = left
	if not dirty:
		return
	var sum =  {}
	for p: String in off:
		var m =  CLOSE_FIXED if fixed.has(p) or nails.has(p) else (bodies[p] as DollPart).mass
		var e: Array = sum.get(comp[p], [0.0, Vector3.ZERO])
		e[0] = float(e[0]) + m
		e[1] = (e[1] as Vector3) + (off[p] as Vector3) * m
		sum[comp[p]] = e
	for p: String in off:
		var e: Array = sum[comp[p]]
		var move: Vector3 = (off[p] as Vector3) - (e[1] as Vector3) / float(e[0])
		if move.length_squared() > CLOSE_STEP * CLOSE_STEP:
			(bodies[p] as DollPart).global_position += move


func brace(part: String, tension: float) -> void :
	if brace_on and tension > 0.0 and bodies.has(part) and not replica:
		_brace[part] = [tension, Engine.get_physics_frames()]


func _apply_brace() -> void :
	var now =  Engine.get_physics_frames()
	var top =  0.0
	for p: String in _brace.keys():
		var e: Array = _brace[p]
		if now - int(e[1]) > 2 or gone_parts.has(p):
			_brace.erase(p)
		else:
			top = maxf(top, float(e[0]))
	_brace_t = maxf(top, _brace_t * BRACE_KEEP)
	var on =  {}
	if _brace_t > BRACE_MIN:
		var holds: Array = _brace.keys() + nails.keys()
		for p: String in holds:
			var link =  p
			while bodies.has(link) and not on.has(link) and not gone_parts.has(link) and _dynamic[link]:
				on[link] = true
				if cut_at.has(link):
					break
				link = DollRig.PARENT.get(link, "")
	var tick =  1.0 / Engine.physics_ticks_per_second
	for p: String in on:
		var b: DollPart = bodies[p]
		var size: Vector3 = _box_full.get(p, Vector3.ONE * 0.2)
		var least =  BRACE_K * _brace_t * 0.5 * maxf(size.x, maxf(size.y, size.z)) * tick * tick
		var was =  float(_braced.get(p, 0.0))
		if absf(least - was) < BRACE_STEP * maxf(least, was):
			continue
		_braced[p] = least
		var m =  b.mass / 12.0
		b.inertia = Vector3(maxf(m * (size.y * size.y + size.z * size.z), least), maxf(m * (size.x * size.x + size.z * size.z), least), 
			maxf(m * (size.x * size.x + size.y * size.y), least))
	for p: String in _braced.keys():
		if not on.has(p):
			_braced.erase(p)
			if bodies.has(p):
				(bodies[p] as DollPart).inertia = Vector3.ZERO
	if _brace_t <= BRACE_MIN:
		_brace_t = 0.0


static func _turned_back(r: Vector3, w: Vector3, t: float) -> Vector3:
	var speed =  w.length()
	if speed < 0.01:
		return r
	return r.rotated(w / speed, - speed * t)


func _follow_carrier() -> void :
	var now =  carrier.global_transform
	var d =  now * _carrier_last.affine_inverse()
	_carrier_last = now
	for part in _hold_from:
		_hold_from[part] = d * (_hold_from[part] as Transform3D)
	for part in _blend_from:
		_blend_from[part] = d * (_blend_from[part] as Transform3D)


func _held(part: String, dt: float) -> Transform3D:
	var t: Transform3D = _target[part]
	if not _hold_t.has(part):
		return t
	var h: float = float(_hold_t[part]) + dt
	var k =  clampf(h / maxf(0.001, float(_hold_len[part])), 0.0, 1.0)
	if k >= 1.0:
		_hold_from.erase(part)
		_hold_t.erase(part)
		_hold_len.erase(part)
		return t
	_hold_t[part] = h
	k = k * k * (3.0 - 2.0 * k)
	return (_hold_from[part] as Transform3D).interpolate_with(t, k)


func _track_free() -> void :
	for part in free_parts:
		var body: DollPart = bodies[part]
		if replica:
			if _net_free.has(part):
				body.global_transform = _net_free[part]
			continue
		_phys_prev[part] = _phys_curr.get(part, body.global_transform)
		_phys_curr[part] = body.global_transform
	_separate()


func _check_rest(dt: float) -> void :
	var dead =  bleeding != null and bleeding.dead
	if _dyn_count == 0 or not dead or not DollLod.on() or held() or gib_grip != "":
		if _sleep_ok:
			_allow_sleep(false)
		_rest_t = 0.0
		asleep = false
		_quiet = false
		if not _rest_pos.is_empty():
			_rest_pos.resize(0)
			_rest_still = false
		return
	var still =  true
	var top =  0.0
	var spin =  0.0
	var sleeping =  0
	var by_move =  rest_by_move
	var anchored =  _rest_pos.size() == bodies.size()
	_rest_clock += dt
	var sample =  by_move and ( not anchored or _rest_clock >= REST_TIME)
	var within =  anchored
	var turn_cos =  cos(deg_to_rad(REST_TURN))
	var i =  -1
	for part in bodies:
		i += 1
		var b: DollPart = bodies[part]
		if b.sleeping or gone_parts.has(part):
			sleeping += 1
			continue
		var lv =  b.linear_velocity.length_squared()
		top = maxf(top, lv)
		spin = maxf(spin, b.angular_velocity.length_squared())
		if by_move:
			if sample and within:
				var xf =  b.global_transform
				if xf.origin.distance_squared_to(_rest_pos[i]) > REST_MOVE * REST_MOVE or xf.basis.x.dot(_rest_x[i]) < turn_cos or xf.basis.z.dot(_rest_z[i]) < turn_cos:
					within = false
		elif lv > REST_LIN * REST_LIN or b.angular_velocity.length_squared() > REST_ANG * REST_ANG:
			still = false
	if sample:
		_rest_clock = 0.0
		_rest_still = within
		_rest_pos.resize(bodies.size())
		_rest_x.resize(bodies.size())
		_rest_z.resize(bodies.size())
		i = -1
		for part in bodies:
			i += 1
			var xf =  (bodies[part] as DollPart).global_transform
			_rest_pos[i] = xf.origin
			_rest_x[i] = xf.basis.x
			_rest_z[i] = xf.basis.z
	if by_move:
		still = _rest_still
	if _sleep_ok and (top > WAKE_LIN * WAKE_LIN or spin > WAKE_SPIN * WAKE_SPIN):
		wake()
		return
	_quiet = settle_quiet and carrier == null and top < QUIET_LIN * QUIET_LIN and spin < QUIET_SPIN * QUIET_SPIN
	var was =  asleep
	asleep = _sleep_ok and sleeping == bodies.size()
	if asleep and not was:
		for part in bodies:
			_phys_prev[part] = (bodies[part] as DollPart).global_transform
			_phys_curr[part] = _phys_prev[part]
	if not asleep:
		_slept_drawn = false
	_rest_t = _rest_t + dt if still else 0.0
	if _rest_t >= REST_TIME and not _sleep_ok:
		_allow_sleep(true)
	var force =  _rest_t >= SLEEP_TIME or (parked and top < DollLod.PARK_SPEED * DollLod.PARK_SPEED)
	if _sleep_ok and not asleep and force and top < QUIET_LIN * QUIET_LIN and spin < QUIET_SPIN * QUIET_SPIN:
		for part in bodies:
			(bodies[part] as DollPart).sleeping = true


func wake() -> void :
	if _sleep_ok:
		_allow_sleep(false)
	_rest_t = 0.0
	_rest_clock = 0.0
	asleep = false
	_quiet = false
	_slept_drawn = false
	if not _rest_pos.is_empty():
		_rest_pos.resize(0)
		_rest_still = false


func _motors_off() -> void :
	for j in _joints:
		if j["motor"] and j.joint != null:
			_set_motor(j.joint, Vector3.ZERO, 0.0)
			j["motor"] = false


func _allow_sleep(on: bool) -> void :
	_sleep_ok = on
	if on:
		for j in _joints:
			if j.joint != null:
				_set_motor(j.joint, Vector3.ZERO, 0.0)
			j["motor"] = false
	for part in bodies:
		if free_parts.has(part):
			continue
		var b: DollPart = bodies[part]
		b.can_sleep = on
		if not on:
			b.sleeping = false
	if not on:
		asleep = false
		_rest_t = 0.0





func _on_skeleton_updated() -> void :
	_skel_n += 1
	_skel_clock = _proc_clock
	if not follow_modifiers and not follow_lean and not follow_layers and not follow_ground:
		return
	_final_n = _skel_n
	for part in _bone:
		_final[part] = _skel.get_bone_global_pose(_bone[part])


func _update_targets(dt: float) -> void :
	var sg =  _skel.global_transform
	_vel_dt = dt
	_vel_done.clear()
	var final =  _final.size() == _bone.size() and _final_n == _skel_n and (follow_lean
		or ((follow_modifiers or follow_layers or follow_ground) and (reacting or follow_live or not is_any_dynamic())))
	if _core != null:
		_core.update_targets(dt, final)
		return
	for part in _bone:
		var pose: Transform3D = _final[part] if final else _skel.get_bone_global_pose(_bone[part])
		var t: Transform3D = sg * pose * _home_n[part]
		t = Transform3D(t.basis.orthonormalized(), t.origin)
		_vel_from[part] = _target.get(part, t)
		_target[part] = t


func _vel(part: String) -> void :
	if _vel_done.has(part) or not _vel_from.has(part):
		return
	_vel_done[part] = true
	var t: Transform3D = _target[part]
	var prev: Transform3D = _vel_from[part]
	var lin =  (t.origin - prev.origin) / _vel_dt
	var dq =  t.basis.get_rotation_quaternion() * prev.basis.get_rotation_quaternion().inverse()
	var ang =  _axis_angle(dq) / _vel_dt

	if lin.length() > 25.0 or ang.length() > 60.0:
		lin = Vector3.ZERO
		ang = Vector3.ZERO
	_target_lin[part] = lin
	_target_ang[part] = ang


func _lin_of(part: String) -> Vector3:
	_vel(part)
	return _target_lin.get(part, Vector3.ZERO)


func _ang_of(part: String) -> Vector3:
	_vel(part)
	return _target_ang.get(part, Vector3.ZERO)















func _drive_pins(dt: float) -> void :
	if _core != null:
		_core.drive_pins(dt, pin_freq)
		return
	for part in bodies:
		var h: float = pin[part]
		if h <= 0.0 or not _dynamic[part] or free_parts.has(part):
			continue
		var s =  PhysicsServer3D.body_get_direct_state((bodies[part] as DollPart).get_rid())
		if s == null:
			continue
		var t: Transform3D = _target[part]
		var w =  pin_freq * sqrt(h)
		var den =  1.0 + 2.0 * w * dt + w * w * dt * dt
		var v_anim: Vector3 = _lin_of(part)
		var e =  s.transform.origin - t.origin
		var u =  (s.linear_velocity - v_anim - dt * w * w * e) / den
		s.linear_velocity = v_anim + u - s.total_gravity * dt * h
		var w_anim: Vector3 = _ang_of(part)
		var er =  _axis_angle(s.transform.basis.get_rotation_quaternion() * t.basis.get_rotation_quaternion().inverse())
		var ua =  (s.angular_velocity - w_anim - dt * w * w * er) / den
		s.angular_velocity = w_anim + ua


func stance_active() -> bool:
	return _stance_count > 0


func near_movers() -> bool:
	return _probe_near or not _near_movers.is_empty()


func _probe_movers() -> bool:
	if _probe_q == null:
		_probe_q = PhysicsShapeQueryParameters3D.new()
		var sphere =  SphereShape3D.new()
		sphere.radius = BUMP_SENSE_R
		_probe_q.shape = sphere
		_probe_q.exclude = _rids
	_probe_q.transform = Transform3D(Basis(), (bodies["pelvis"] as DollPart).global_position)
	for hit in get_world_3d().direct_space_state.intersect_shape(_probe_q, STANCE_PROBE_MAX):
		var c: Object = hit.collider
		if c == null or c is StaticBody3D or (c is DollPart and (c as DollPart).ragdoll == self):
			continue
		var rb =  c as RigidBody3D
		if rb != null and rb.freeze and rb.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC:
			continue
		if c is PhysicsBody3D:
			return true
	return false


func in_stance(part: String) -> bool:
	return _stance.get(part, false)


func pause_stance(key: Variant, on: bool) -> void :
	if on:
		stance_holds[key] = true
	else:
		stance_holds.erase(key)


func _low_obstacle(space: PhysicsDirectSpaceState3D, ex: Array[RID], mask: int, at: Vector3, top: float) -> bool:
	if at.y >= top:
		return false
	var q =  PhysicsRayQueryParameters3D.create(Vector3(at.x, top, at.z), Vector3(at.x, at.y - 0.01, at.z), mask, ex)
	return not space.intersect_ray(q).is_empty()


func pose_targets() -> Dictionary:
	var sg =  _skel.global_transform
	var out =  {}
	for part in _bone:
		var t: Transform3D = sg * _skel.get_bone_global_pose(_bone[part]) * _home_n[part]
		out[part] = Transform3D(t.basis.orthonormalized(), t.origin)
	return out


func rebase_targets() -> void :
	if not _stance_live:
		return
	_rebase = true
	_update_targets(1.0 / Engine.physics_ticks_per_second)
	for part in _stance:
		if _stance[part]:
			var d =  _deviation(part)
			_dev_prev[part] = d
			_dev_curr[part] = d


func shift_targets(d: Vector3, holds =  false) -> void :
	if holds:
		for part in _hold_from:
			var h: Transform3D = _hold_from[part]
			h.origin += d
			_hold_from[part] = h
		for part in _blend_from:
			var m: Transform3D = _blend_from[part]
			m.origin += d
			_blend_from[part] = m
	for part in _target:
		var t: Transform3D = _target[part]
		t.origin += d
		_target[part] = t
	for part in _t_fresh:
		var t: Transform3D = _t_fresh[part]
		t.origin += d
		_t_fresh[part] = t
	for part in _t_used:
		var t: Transform3D = _t_used[part]
		t.origin += d
		_t_used[part] = t


func target_offset(part: String) -> Vector3:
	return (bodies[part] as DollPart).global_position - (_target[part] as Transform3D).origin


static var _stance_env =  OS.get_environment("RDB2_STANCE") != "0"



func _stance_wanted() -> bool:
	stance_want = _stance_raw()
	if not stance_want:
		stance_slot = false
		return false
	if not DollLod.on():
		return true
	if not stance_slot and DollLod.stance_room(self):
		stance_slot = true
	return stance_slot


func _stance_raw() -> bool:
	if not stance_enabled or not _stance_env or not GameSettings.stance_physics or replica or player_owned or carrier != null or Net.light or get_parent() is Npc:
		return false
	if not stance_holds.is_empty() or pose_every > 1 or (bleeding != null and bleeding.dead):
		return false
	_probe_t -= 1
	if _probe_t <= 0:
		_probe_t = STANCE_PROBE_EVERY
		_probe_near = _probe_movers()
	_calm_t = 0.0 if near_movers() else _calm_t + 1.0 / Engine.physics_ticks_per_second
	if _calm_t > STANCE_LINGER and ( not _stance_live or _dev_k <= 0.0):
		return false
	_stance_near_t -= 1
	if _stance_near_t <= 0:
		_stance_near_t = STANCE_NEAR_EVERY
		var reach =  DollLod.NEAR_RANGE + (DollLod.MARGIN if _stance_live else 0.0)
		_stance_near = not DollLod.on() or DollLod.distance((bodies["pelvis"] as DollPart).global_position) <= reach
	return _stance_near


func _refresh_stance() -> void :
	var want =  _stance_wanted()
	if want != _stance_live:
		_set_stance(want)


func _set_stance(on: bool) -> void :
	_stance_live = on
	for part in bodies:
		if _loose[part] or free_parts.has(part) or gone_parts.has(part):
			continue
		if on:
			_enter_stance(part)
		elif _stance[part]:
			_stance_to_kinematic(part)


func _enter_stance(part: String) -> void :
	if _stance[part]:
		return
	var body: DollPart = bodies[part]
	if not _dynamic[part]:
		_dynamic[part] = true
		_dyn_count += 1
		_hold_from.erase(part)
		_hold_t.erase(part)
		_hold_len.erase(part)
		if body.global_position.distance_to((_target[part] as Transform3D).origin) > STANCE_SNAP:
			body.global_transform = _target[part]
		body.freeze = false
		body.linear_velocity = _lin_of(part)
		body.angular_velocity = _ang_of(part)
		_phys_prev[part] = body.global_transform
		_phys_curr[part] = body.global_transform
	if _stance_count == 0:
		_fresh_clock = _skel_clock
		_skel_seen = _skel_n
	_stance[part] = true
	_stance_count += 1
	_strength_set = -1.0
	pin[part] = 0.0
	if STANCE_SLIDE.has(part):
		set_friction(part, 0.0)
	response[part] = MUSCLE_RESPONSE
	if _vis[part] != Vis.ANIM:
		_attach(part)
		_dev_k = 1.0
	var d =  _deviation(part)
	_dev_prev[part] = d
	_dev_curr[part] = d
	_ff_v[part] = _lin_of(part)
	_ff_w[part] = _ang_of(part)
	_vp[part] = _ff_v[part]
	_wp[part] = _ff_w[part]
	_t_fresh[part] = _target[part]
	_t_used.erase(part)
	_stance_pairs(part, true)


func _leave_stance(part: String) -> void :
	if not _stance[part]:
		return
	_stance_pairs(part, false)
	_stance[part] = false
	_stance_count -= 1
	if STANCE_SLIDE.has(part):
		set_friction(part, FRICTION)
	if _dev_shown.erase(part) and _vis[part] == Vis.ANIM:
		_mesh(part).transform = _home[part]


func _stance_to_kinematic(part: String) -> void :
	var from =  _mesh(part).global_transform
	_leave_stance(part)
	var body: DollPart = bodies[part]
	_dynamic[part] = false
	_dyn_count -= 1
	body.freeze = true
	_hold_from[part] = body.global_transform
	_hold_t[part] = 0.0
	_hold_len[part] = STANCE_BLEND
	_detach(part)
	_mesh(part).global_transform = from
	_blend_from[part] = from
	_blend_t[part] = 0.0
	_blend_len[part] = STANCE_BLEND
	_set_vis(part, Vis.BLEND)


static var _far_pair: Dictionary = {}


func _stance_pairs(part: String, on: bool) -> void :
	var b: DollPart = bodies[part]
	for other in _stance:
		if other == part or not _stance[other]:
			continue
		var key: String = part + "|" + other if part < other else other + "|" + part
		if on:
			if _self_off.has(key):
				continue
			if not _far_pair.has(key):
				_far_pair[key] = DollRig.hops(part, other) > 2
			if not bool(_far_pair[key]):
				continue
			b.add_collision_exception_with(bodies[other])
			_self_off[key] = part
		elif _self_off.has(key):
			var holder: String = _self_off[key]
			_self_off.erase(key)
			(bodies[holder] as DollPart).remove_collision_exception_with(bodies[other if holder == part else part])


func _deviation(part: String) -> Transform3D:
	return (_target[part] as Transform3D).inverse() * (bodies[part] as DollPart).global_transform


func _drive_stance(dt: float) -> void :
	var t0: Transform3D = _target["pelvis"]
	var snap =  t0.origin.distance_to((_vel_from.get("pelvis", t0) as Transform3D).origin) > STANCE_SNAP and t0.origin.distance_to((bodies["pelvis"] as DollPart).global_position) > STANCE_SNAP
	var free =  not near_movers()
	var a_lin =  (FREE_ACCEL if free else stance_accel) * dt
	var a_ang =  (FREE_SPIN if free else stance_spin) * dt
	var w =  stance_freq
	var den =  1.0 + 2.0 * w * dt + w * w * dt * dt
	var worst =  0.0
	var rebase =  _rebase
	_rebase = false
	var fresh =  _skel_n != _skel_seen or snap or rebase
	_skel_seen = _skel_n
	var span =  dt
	if fresh:
		span = _skel_clock - _fresh_clock if _skel_clock > _fresh_clock else dt * float(_stance_stale + 1)
		_fresh_clock = _skel_clock
		_stance_stale = 0
	else:
		_stance_stale += 1
	for part in _stance:
		if not _stance[part]:
			continue
		if _strength_set != stance_strength and not half_at.has(part):
			set_strength([part], stance_strength)
		var body: DollPart = bodies[part]
		var s =  PhysicsServer3D.body_get_direct_state(body.get_rid())
		if s == null:
			continue
		var t: Transform3D = _target[part]
		var v_anim: Vector3
		var w_anim: Vector3
		var v_pred: Vector3
		var w_pred: Vector3
		if rebase:
			_t_fresh[part] = t
			v_anim = Vector3.ZERO
			w_anim = Vector3.ZERO
			v_pred = Vector3.ZERO
			w_pred = Vector3.ZERO
			_ff_v[part] = v_anim
			_ff_w[part] = w_anim
			_vp[part] = v_pred
			_wp[part] = w_pred
		elif not fresh and _t_used.has(part):
			v_anim = _ff_v.get(part, Vector3.ZERO)
			w_anim = _ff_w.get(part, Vector3.ZERO)
			t = _t_used[part]
			var turn =  w_anim * dt
			if turn.length_squared() > 1e-10:
				t.basis = Basis(turn.normalized(), turn.length()) * t.basis
			t.origin += v_anim * dt
			v_pred = v_anim
			w_pred = w_anim
		else:
			var prev: Transform3D = _t_fresh.get(part, t)
			_t_fresh[part] = t
			v_anim = (t.origin - prev.origin) / span
			w_anim = _axis_angle(t.basis.get_rotation_quaternion() * prev.basis.get_rotation_quaternion().inverse()) / span
			if snap or v_anim.length() > 25.0 or w_anim.length() > 60.0:
				v_anim = _lin_of(part)
				w_anim = _ang_of(part)
			var va_prev: Vector3 = _ff_v.get(part, v_anim)
			var wa_prev: Vector3 = _ff_w.get(part, w_anim)
			v_pred = v_anim + (v_anim - va_prev).limit_length(FF_ACCEL * dt) * stance_predict
			w_pred = w_anim + (w_anim - wa_prev).limit_length(FF_SPIN * dt) * stance_predict
			_ff_v[part] = v_anim
			_ff_w[part] = w_anim
		var free_v: Vector3 = v_pred - (_vp.get(part, v_pred) as Vector3)
		var free_w: Vector3 = w_pred - (_wp.get(part, w_pred) as Vector3)
		_vp[part] = v_pred
		_wp[part] = w_pred
		_t_used[part] = t
		if snap:
			s.transform = t
			s.linear_velocity = v_anim - s.total_gravity * dt
			s.angular_velocity = w_anim
			_dev_prev[part] = Transform3D.IDENTITY
			_dev_curr[part] = Transform3D.IDENTITY
			continue
		_dev_prev[part] = _dev_curr.get(part, Transform3D.IDENTITY)
		_dev_curr[part] = t.inverse() * s.transform
		var v =  s.linear_velocity
		var e =  s.transform.origin - t.origin
		worst = maxf(worst, e.length() - v_anim.length() * DEV_SPEED)
		var u =  (v - v_pred - e * (dt * w * w)) / den
		var dv =  v_pred + u - v - free_v
		var dv_up =  Vector3(0.0, dv.y, 0.0)
		dv.y = 0.0
		s.linear_velocity = v + free_v + dv.limit_length(a_lin) + dv_up.limit_length(a_lin) - s.total_gravity * dt
		var wv =  s.angular_velocity
		var er =  _axis_angle(s.transform.basis.get_rotation_quaternion() * t.basis.get_rotation_quaternion().inverse())
		var ua =  (wv - w_pred - er * (dt * w * w)) / den
		s.angular_velocity = wv + free_w + (w_pred + ua - wv - free_w).limit_length(a_ang)
	_strength_set = stance_strength
	var want =  clampf((worst - DEV_ZONE) / DEV_RAMP, 0.0, 1.0)
	_dev_k = move_toward(_dev_k, want, dt / (DEV_RISE if want > _dev_k else DEV_FALL))


func _draw_stance(f: float) -> void :
	if _dev_k <= 0.0 and _dev_shown.is_empty():
		return
	for part in _stance:
		if not _stance[part] or _vis[part] != Vis.ANIM or not _dev_curr.has(part):
			continue
		var mi =  _mesh(part)
		if _dev_k <= 0.0:
			if _dev_shown.erase(part):
				mi.transform = _home[part]
			continue
		var d =  Transform3D.IDENTITY.interpolate_with((_dev_prev[part] as Transform3D).interpolate_with(_dev_curr[part], f), _dev_k)
		_dev_shown[part] = true
		var m =  (_home_n[part] as Transform3D) * d
		mi.transform = Transform3D(m.basis * Basis.from_scale((_home[part] as Transform3D).basis.get_scale()), m.origin)









func _drive_muscles(dt: float) -> void :
	if _core != null:
		debug_muscles = _core.drive_muscles(dt)
		return
	debug_muscles = Vector2i.ZERO
	for j in _joints:
		var child: String = j.child
		var joint: Generic6DOFJoint3D = j.joint
		if cut_at.has(child) or joint == null:
			continue
		if not _dynamic[child]:
			if j["motor"]:
				_set_motor(joint, Vector3.ZERO, 0.0)
				j["motor"] = false
			continue
		var parent: String = j.parent
		var bc: DollPart = bodies[child]
		var bp: DollPart = bodies[parent]
		var sc =  PhysicsServer3D.body_get_direct_state(bc.get_rid())
		var sp =  PhysicsServer3D.body_get_direct_state(bp.get_rid())
		if sc == null or sp == null:
			debug_muscles.y += 1
			continue
		var s: float = 0.0 if free_parts.has(child) else strength[child]
		var qc =  sc.transform.basis.get_rotation_quaternion()
		var w_rel =  sc.angular_velocity - sp.angular_velocity
		var w_turn =  Vector3.ZERO
		var share: float = LIMP_DAMP
		var cap: float = LIMP_TORQUE
		if s > 0.0:
			var rel: Quaternion
			if pose_override.has(child):
				rel = pose_override[child]
			else:
				var tp: Quaternion = (_target[parent] as Transform3D).basis.get_rotation_quaternion()
				var tc: Quaternion = (_target[child] as Transform3D).basis.get_rotation_quaternion()
				rel = tp.inverse() * tc
				w_turn = _ang_of(child) - _ang_of(parent)
			var want =  sp.transform.basis.get_rotation_quaternion() * rel
			w_turn += (_axis_angle(want * qc.inverse()) / MUSCLE_TAU).limit_length(MUSCLE_MAX_SPEED)
			share = response[child]
			cap = DollRig.TORQUE[child] * s



		var pivot: Vector3 = sc.transform * (j.frame_c as Transform3D).origin
		var inv_i =  _inv_inertia_about(sc.inverse_inertia_tensor, bc.mass, sc.transform.origin - pivot)
		if _dynamic[parent]:
			var inv_p =  _inv_inertia_about(sp.inverse_inertia_tensor, bp.mass, sp.transform.origin - pivot)
			inv_i = Basis(inv_i.x + inv_p.x, inv_i.y + inv_p.y, inv_i.z + inv_p.z)
		var limit =  0.0
		if absf(inv_i.determinant()) > 1e-12:
			limit = minf(cap, (inv_i.inverse() * (w_turn - w_rel)).length() * share / dt)
		var frame =  Basis(qc) * (j.frame_c as Transform3D).basis
		_set_motor(joint, - (frame.inverse() * w_turn), limit)
		j["motor"] = true
		debug_muscles.x += 1




static func _inv_inertia_about(inv_com: Basis, mass: float, r: Vector3) -> Basis:
	if absf(inv_com.determinant()) < 1e-12:
		return Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	var i =  inv_com.inverse()
	var rr =  r.dot(r)
	var shift =  Basis(
		Vector3(rr - r.x * r.x, - r.y * r.x, - r.z * r.x), 
		Vector3( - r.x * r.y, rr - r.y * r.y, - r.z * r.y), 
		Vector3( - r.x * r.z, - r.y * r.z, rr - r.z * r.z))
	return Basis(i.x + shift.x * mass, i.y + shift.y * mass, i.z + shift.z * mass).inverse()


static func _set_motor(joint: Generic6DOFJoint3D, velocity: Vector3, torque: float) -> void :
	joint.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, velocity.x)
	joint.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, velocity.y)
	joint.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_TARGET_VELOCITY, velocity.z)
	joint.set_param_x(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, torque)
	joint.set_param_y(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, torque)
	joint.set_param_z(Generic6DOFJoint3D.PARAM_ANGULAR_MOTOR_FORCE_LIMIT, torque)


static func _axis_angle(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = - q
	var s =  sqrt(maxf(0.0, 1.0 - q.w * q.w))
	if s < 1e-06:
		return Vector3(q.x, q.y, q.z) * 2.0
	var angle =  2.0 * acos(clampf(q.w, -1.0, 1.0))
	return Vector3(q.x, q.y, q.z) / s * angle




func _process(dt: float) -> void :
	_proc_clock += dt
	if _stance_count > 0:
		_draw_stance(Engine.get_physics_interpolation_fraction())
	if _moving_vis == 0 and DollLod.on():
		return
	if asleep and _slept_drawn:
		return
	_slept_drawn = asleep
	var f =  Engine.get_physics_interpolation_fraction()
	if carrier != null and is_instance_valid(carrier) and not _carrier_rel.is_empty():
		var cx =  carrier.global_transform
		for part in _carrier_rel:
			var x: Transform3D = cx * (_carrier_rel[part] as Transform3D)
			_phys_prev[part] = x
			_phys_curr[part] = x
	if _core != null:
		for part in _core.draw(dt, f):
			_attach(part)
		return
	for part in bodies:
		match _vis[part]:
			Vis.PHYS:
				_mesh(part).global_transform = _scaled(part, _phys_visual(part, f))
			Vis.NET:
				_mesh(part).global_transform = _scaled(part, _net_xf[part])
			Vis.BLEND:
				_blend_t[part] += dt
				var k =  clampf(_blend_t[part] / maxf(0.001, _blend_len[part]), 0.0, 1.0)
				k = k * k * (3.0 - 2.0 * k)
				var mi =  _mesh(part)
				var to: Transform3D = (mi.get_parent() as Node3D).global_transform * _home[part]
				mi.global_transform = (_blend_from[part] as Transform3D).interpolate_with(to, k)
				if k >= 1.0:
					_attach(part)


func _phys_visual(part: String, f: float) -> Transform3D:
	var a: Transform3D = _phys_prev.get(part, bodies[part].global_transform)
	var b: Transform3D = _phys_curr.get(part, bodies[part].global_transform)
	return a.interpolate_with(b, f)


func _scaled(part: String, t: Transform3D) -> Transform3D:
	var s =  (_home[part] as Transform3D).basis.get_scale()
	return Transform3D(t.basis * Basis.from_scale(s), t.origin)


func _mesh(part: String) -> MeshInstance3D:
	return avatar.part(part)


func _detach(part: String) -> void :
	var mi =  _mesh(part)
	if not mi.top_level:
		var g =  mi.global_transform
		mi.top_level = true
		mi.global_transform = g


func _attach(part: String) -> void :
	var mi =  _mesh(part)
	mi.top_level = false
	mi.transform = _home[part]
	_set_vis(part, Vis.ANIM)






func set_dynamic(parts: Array, on: bool, extra: Vector3 = Vector3.ZERO) -> void :
	for part in parts:
		if not bodies.has(part) or _loose[part] == on or ( not on and (free_parts.has(part) or _hang.has(part))) or gone_parts.has(part):
			continue
		var body: DollPart = bodies[part]
		_loose[part] = on
		if on:
			_hold_from.erase(part)
			_hold_t.erase(part)
			_hold_len.erase(part)
			if _stance[part]:
				_leave_stance(part)
				body.linear_velocity += extra
			else:
				_dynamic[part] = true
				_dyn_count += 1
				body.freeze = false
				if not replica:
					_forget_contacts(body)
				body.linear_velocity = _lin_of(part) + extra
				body.angular_velocity = _ang_of(part)
			_phys_prev[part] = body.global_transform
			_phys_curr[part] = body.global_transform
			_detach(part)
			_set_vis(part, Vis.PHYS)
		elif _stance_live:
			_enter_stance(part)
		else:
			_dynamic[part] = false
			_dyn_count -= 1
			body.freeze = true
	_set_hitboxes(hitboxes_when_animated or is_any_dynamic())


func net_drive(xfs: Array) -> void :
	var names: Array = bodies.keys()
	net_driven = true
	for i in mini(names.size(), xfs.size()):
		var part: String = names[i]
		if free_parts.has(part):
			continue
		var xf: Transform3D = xfs[i]
		_net_xf[part] = xf
		(bodies[part] as DollPart).global_transform = xf
		if _vis[part] != Vis.NET:
			_detach(part)
			_set_vis(part, Vis.NET)


func net_release(blend: float) -> void :
	if not net_driven:
		return
	net_driven = false
	for part in bodies:
		if _vis[part] != Vis.NET or free_parts.has(part) or _net_hang.has(part):
			continue
		if blend > 0.0:
			_set_vis(part, Vis.PHYS)
			_phys_prev[part] = _net_xf[part]
			_phys_curr[part] = _net_xf[part]
		else:
			_attach(part)
	if blend > 0.0:
		blend_to_animation(attached_parts().filter( func(p: String) -> bool: return not _net_hang.has(p)), blend)


func place(xfs: Dictionary) -> void :
	for part in xfs:
		if not bodies.has(part):
			continue
		var body: DollPart = bodies[part]
		var xf: Transform3D = xfs[part]
		body.global_transform = xf
		body.linear_velocity = Vector3.ZERO
		body.angular_velocity = Vector3.ZERO
		if _dynamic[part]:
			_phys_prev[part] = xf
			_phys_curr[part] = xf
			_mesh(part).global_transform = _scaled(part, xf)





func match_visuals() -> void :
	for part in bodies:
		if _dynamic[part]:
			continue
		var g =  _mesh(part).global_transform
		var t =  Transform3D(g.basis.orthonormalized(), g.origin)
		(bodies[part] as DollPart).global_transform = t
		_vel(part)
		_target[part] = t




func blend_to_animation(parts: Array, duration: float) -> void :
	for part in parts:
		if not bodies.has(part) or free_parts.has(part) or _stance[part] or _hang.has(part):
			continue
		if duration <= 0.0:
			_hold_from.erase(part)
			_hold_t.erase(part)
			_hold_len.erase(part)
		if _vis[part] == Vis.ANIM:
			continue
		if duration > 0.0 and not _dynamic[part] and not gone_parts.has(part):
			_hold_from[part] = (bodies[part] as DollPart).global_transform
			_hold_t[part] = 0.0
			_hold_len[part] = duration
		_blend_from[part] = _mesh(part).global_transform
		_blend_t[part] = 0.0
		_blend_len[part] = duration
		_set_vis(part, Vis.BLEND)



func home_transform(part: String) -> Transform3D:
	return _home_n[part]


func set_strength(parts: Array, s: float) -> void :
	for part in parts:
		strength_base[part] = s
		strength[part] = s * float(muscle_mul.get(part, 1.0))


func set_muscle(parts: Array, k: float) -> void :
	for part in parts:
		if not strength.has(part):
			continue
		if not strength_base.has(part):
			strength_base[part] = float(strength[part]) / float(muscle_mul.get(part, 1.0)) if float(muscle_mul.get(part, 1.0)) > 0.0 else 0.0
		if is_equal_approx(k, 1.0):
			muscle_mul.erase(part)
		else:
			muscle_mul[part] = k
		strength[part] = float(strength_base[part]) * k



func set_response(parts: Array, r: float) -> void :
	for part in parts:
		response[part] = r




func set_pin(parts: Array, hold: float) -> void :
	for part in parts:
		if pin.has(part):
			pin[part] = hold



func target_error(part: String) -> Vector2:
	var t: Transform3D = _target[part]
	var b =  (bodies[part] as DollPart).global_transform
	return Vector2(b.origin.distance_to(t.origin), 
		rad_to_deg(b.basis.get_rotation_quaternion().angle_to(t.basis.get_rotation_quaternion())))




func joint_offset(child: String, in_part: String) -> Vector3:
	var j: Dictionary = _joint_by.get(child, {})
	if not j.is_empty():
		if in_part == child:
			return (j.frame_c as Transform3D).origin
		if in_part == j.parent:
			return (j.frame_p as Transform3D).origin
	return Vector3.ZERO


func rest_offset(child: String) -> Transform3D:
	var j: Dictionary = _joint_by.get(child, {})
	if not j.is_empty():
		return (j.frame_p as Transform3D) * (j.frame_c as Transform3D).affine_inverse()
	return Transform3D.IDENTITY




func rest_rotation(part: String) -> Quaternion:
	return (_rest_q["pelvis"] as Quaternion).inverse() * (_rest_q[part] as Quaternion)



func center_of_mass() -> Array:
	var com =  Vector3.ZERO
	var vel =  Vector3.ZERO
	var m =  0.0
	for part in bodies:
		if free_parts.has(part) or gone_parts.has(part):
			continue
		var b: DollPart = bodies[part]
		com += b.global_position * b.mass
		vel += b.linear_velocity * b.mass
		m += b.mass
	if m <= 0.0:
		return [part_position("pelvis"), Vector3.ZERO]
	return [com / m, vel / m]



func joint_position(child: String) -> Vector3:
	var j: Dictionary = _joint_by.get(child, {})
	if not j.is_empty():
		return (bodies[child] as DollPart).global_transform * (j.frame_c as Transform3D).origin
	return (bodies[child] as DollPart).global_position


func is_dynamic(part: String) -> bool:
	return _loose.get(part, false)




func is_trunk_dynamic() -> bool:
	return _loose.get("pelvis", false)




func target_rel(part: String) -> Quaternion:
	var parent: String = DollRig.PARENT.get(part, "")
	if parent == "" or not _target.has(part) or not _target.has(parent):
		return Quaternion.IDENTITY
	return Quaternion((_target[parent] as Transform3D).basis.orthonormalized()).inverse() * Quaternion((_target[part] as Transform3D).basis.orthonormalized())


func bump_velocity(rb: RigidBody3D) -> Vector3:
	return _bump_v.get(rb.get_instance_id(), rb.linear_velocity)


func anim_velocity(part: String) -> Vector3:
	return _lin_of(part)


func anim_spin(part: String) -> Vector3:
	return _ang_of(part)


func is_any_dynamic() -> bool:
	return _dyn_count - _stance_count - _hang_live() > _free_dyn


func hangs(part: String) -> bool:
	return _hang.has(part) or _net_hang.has(part)


func hanging() -> Array:
	return _hang.keys()


func _hang_live() -> int:
	var n =  0
	for p in _hang:
		if _dynamic[p] and not _stance[p]:
			n += 1
	return n


func _rehang() -> void :
	if replica:
		return
	var was =  _hang
	_hang = {}
	if not player_owned:
		for c in half_at:
			if not HANG_JOINTS.has(c):
				continue
			for p in DollRig.subtree(c):
				if bodies.has(p) and not free_parts.has(p) and not gone_parts.has(p):
					_hang[p] = true
	var on: Array = _hang.keys().filter( func(p: String) -> bool: return not was.has(p))
	if not on.is_empty():
		set_dynamic(on, true)
		set_pin(on, 0.0)
		for p in on:
			pose_override.erase(p)
	var off: Array = was.keys().filter( func(p: String) -> bool:
		return not _hang.has(p) and bodies.has(p) and not free_parts.has(p) and not gone_parts.has(p))
	if not off.is_empty() and not _loose.get("pelvis", false):
		set_dynamic(off, false)
		blend_to_animation(off, HANG_BLEND)


func dynamic_only(parts: Array) -> bool:
	var n =  0
	for part in parts:
		if _loose.get(part, false) and not free_parts.has(part) and not _hang.has(part):
			n += 1
	return _dyn_count - _stance_count - _free_dyn - _hang_live() <= n


func _set_vis(part: String, v: int) -> void :
	var was: int = _vis.get(part, Vis.ANIM)
	_vis[part] = v
	_moving_vis += int(v != Vis.ANIM) - int(was != Vis.ANIM)



func rids() -> Array[RID]:
	return _rids




func pose_error(skip: Array = []) -> float:
	var worst =  0.0
	for j in _joints:
		if not _dynamic[j.child] or skip.has(j.child) or cut_at.has(j.child):
			continue
		var bp: DollPart = bodies[j.parent]
		var bc: DollPart = bodies[j.child]
		var cur =  bp.global_basis.get_rotation_quaternion().inverse() * bc.global_basis.get_rotation_quaternion()
		var tgt =  (_target[j.parent] as Transform3D).basis.get_rotation_quaternion().inverse()\
		* (_target[j.child] as Transform3D).basis.get_rotation_quaternion()
		worst = maxf(worst, rad_to_deg(cur.angle_to(tgt)))
	return worst


func rom_over(child: String, rel: Quaternion) -> float:
	var j: Dictionary = _joint_by.get(child, {})
	if j.is_empty():
		return 0.0
	var r =  (j.frame_p as Transform3D).basis.get_rotation_quaternion().inverse() * rel\
	* (j.frame_c as Transform3D).basis.get_rotation_quaternion()
	if r.w < 0.0:
		r = - r
	var twist =  Quaternion(r.x, 0.0, 0.0, r.w).normalized()
	var tw =  2.0 * atan2(twist.x, twist.w)
	var sq =  r * twist.inverse()
	if sq.w < 0.0:
		sq = - sq
	var lo: Vector3 = j.lo
	var hi: Vector3 = j.hi
	var over =  0.0
	for pair in [[tw, lo.x, hi.x], [2.0 * atan2(sq.y, sq.w), lo.y, hi.y], [2.0 * atan2(sq.z, sq.w), lo.z, hi.z]]:
		over = maxf(over, maxf(pair[0] - pair[2], pair[1] - pair[0]))
	return over


func pose_push(space: PhysicsDirectSpaceState3D, mask: int, skip: Array[RID], low =  - INF, at =  {}, heavy =  INF) -> Vector3:
	var parts: Array[DollPart] = []
	var box =  AABB()
	for part in bodies:
		if free_parts.has(part) or gone_parts.has(part):
			continue
		var b: DollPart = bodies[part]
		var o: Vector3 = (at[part] as Transform3D).origin if at.has(part) else b.global_position
		box = AABB(o, Vector3.ZERO) if parts.is_empty() else box.expand(o)
		parts.append(b)
	if parts.is_empty():
		return Vector3.ZERO
	box = box.grow(0.35)
	var q =  PhysicsShapeQueryParameters3D.new()
	q.collision_mask = mask
	q.collide_with_areas = false
	q.exclude = skip
	var around =  BoxShape3D.new()
	around.size = box.size
	q.shape = around
	q.transform = Transform3D(Basis.IDENTITY, box.get_center())
	var ex =  skip.duplicate()
	var walls =  false
	for hit in space.intersect_shape(q, 32):
		var c: Object = hit.get("collider")
		var rb =  c as RigidBody3D
		if c is StaticBody3D or (rb != null and rb.freeze and not (rb is DollPart) and not (rb is Vehicle)) or (rb != null and not rb.freeze and rb.mass >= heavy and not (rb is DollPart) and not (rb is Vehicle)):
			walls = true
		else:
			ex.append(hit.get("rid"))
	if not walls:
		return Vector3.ZERO
	q.exclude = ex
	var push =  Vector3.ZERO
	for b in parts:
		var owners =  b.get_shape_owners()
		if owners.is_empty():
			continue
		q.shape = b.shape_owner_get_shape(owners[0], 0)
		q.transform = (at[b.part_name] as Transform3D if at.has(b.part_name) else b.global_transform) * b.shape_owner_get_transform(owners[0])
		var pts =  space.collide_shape(q, 8)
		for i in range(0, pts.size() - 1, 2):
			var d: Vector3 = pts[i + 1] - pts[i]
			var l =  d.length()
			if l < POSE_SKIN or l > POSE_DEEP or absf(d.y) > l * POSE_FLOOR:
				continue
			var h =  Vector3(d.x, 0.0, d.z)
			var dir =  h.normalized()
			if low > - INF and _low_obstacle(space, ex, mask, pts[i + 1] - dir * 0.02, low):
				continue
			var more =  h.length() - POSE_SKIN - push.dot(dir)
			if more > 0.0:
				push += dir * more
	return push


func stretched(least: float, lag: float, raw =  false) -> Dictionary:
	var out =  {}
	var l2 =  least * least
	for j in _joints:
		var child: String = j.child
		if j.joint == null or not _loose[child] or not _loose[j.parent] or float(pin[child]) > 0.0 or float(pin[j.parent]) > 0.0:
			continue
		var bp: DollPart = bodies[j.parent]
		var bc: DollPart = bodies[child]
		var at: Vector3 = (j.frame_c as Transform3D).origin
		if half_at.has(child):
			at -= half_at[child] as Vector3
		var d =  (bp.global_transform * (j.frame_p as Transform3D).origin).distance_squared_to(bc.global_transform * at)
		if _closing() and _gap.has(child):
			d = (_gap[child] as Vector3).length_squared()
		if d <= l2:
			continue
		var gap =  sqrt(d) - lag * sqrt(maxf(bp.linear_velocity.length_squared(), bc.linear_velocity.length_squared()))
		if not raw and not _closing():
			gap -= float(slack.get(child, 0.0))
		if gap > least:
			out[child] = gap
	return out


func stir() -> void :
	_rest_t = 0.0




func joint_report() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for j in _joints:
		if cut_at.has(j.child):
			continue
		var bp: DollPart = bodies[j.parent]
		var bc: DollPart = bodies[j.child]
		var fp: Transform3D = bp.global_transform * (j.frame_p as Transform3D)
		var fc: Transform3D = bc.global_transform * (j.frame_c as Transform3D)
		var r =  fp.basis.get_rotation_quaternion().inverse() * fc.basis.get_rotation_quaternion()
		if r.w < 0.0:
			r = - r
		var twist =  Quaternion(r.x, 0.0, 0.0, r.w).normalized()
		var swing =  r * twist.inverse()
		var tw =  2.0 * atan2(twist.x, twist.w)
		var sw =  _axis_angle(swing)
		var lo: Vector3 = j.lo
		var hi: Vector3 = j.hi
		var over =  0.0
		for pair in [[tw, lo.x, hi.x], [sw.y, lo.y, hi.y], [sw.z, lo.z, hi.z]]:
			over = maxf(over, maxf(pair[0] - pair[2], pair[1] - pair[0]))


		var tp: Transform3D = (_target[j.parent] as Transform3D) * (j.frame_p as Transform3D)
		var tc: Transform3D = (_target[j.child] as Transform3D) * (j.frame_c as Transform3D)
		var rt =  tp.basis.get_rotation_quaternion().inverse() * tc.basis.get_rotation_quaternion()
		if rt.w < 0.0:
			rt = - rt
		var twist_t =  Quaternion(rt.x, 0.0, 0.0, rt.w).normalized()
		var sw_t =  _axis_angle(rt * twist_t.inverse())
		out.append({"joint": "%s-%s" % [j.parent, j.child], 
			"err": rad_to_deg(r.angle_to(rt)), 
			"t_twist": rad_to_deg(2.0 * atan2(twist_t.x, twist_t.w)), 
			"t_swing_y": rad_to_deg(sw_t.y), "t_swing_z": rad_to_deg(sw_t.z), 
			"twist": rad_to_deg(tw), "swing_y": rad_to_deg(sw.y), "swing_z": rad_to_deg(sw.z), 
			"over_deg": rad_to_deg(over), 
			"sep_cm": fp.origin.distance_to(fc.origin) * 100.0})
	return out


func part_hit(part: DollPart, pos: Vector3, dir: Vector3, impulse: float) -> void :
	wake()
	hit.emit(part.part_name, pos, dir, impulse)
	if ModScripts.wants("hit"):
		ModScripts.hit(self, part.part_name, pos, dir, impulse)



func _sense_bumps() -> void :
	if not collide_reactions or _bump_sense == null:
		return
	if not on_feet:
		if not _bump_v.is_empty():
			_bump_v.clear()
			_bump_w.clear()
		_kick_v.clear()
		_kick_w.clear()
		return
	_bump_sense.global_position = part_position("pelvis")
	if _bump_v.is_empty() and _bump_near.is_empty() and _kick_v.is_empty():
		return
	_bump_v.clear()
	_bump_w.clear()
	_kick_v.clear()
	_kick_w.clear()
	for id in _bump_near.keys():
		var rb: RigidBody3D = _bump_near[id]
		if not is_instance_valid(rb):
			_bump_near.erase(id)
			continue
		var v =  rb.linear_velocity
		if v.length_squared() > 0.01 or rb.angular_velocity.length_squared() > 0.25:
			_bump_v[id] = v
			_bump_w[id] = rb.angular_velocity
		if not replica and not rb.freeze and not (rb is DollPart) and not (rb is Vehicle) and rb != carrier:
			_kick_v[id] = v
			_kick_w[id] = rb.angular_velocity


func _limit_kicks() -> void :
	if _kick_v.is_empty() or replica:
		return
	for id in _kick_v:
		var rb: RigidBody3D = _bump_near.get(id)
		if rb == null or not is_instance_valid(rb) or rb.freeze:
			continue
		var v0: Vector3 = _kick_v[id]
		var w0: Vector3 = _kick_w[id]
		var dv =  rb.linear_velocity - v0
		var dw =  rb.angular_velocity - w0
		if dv.length() < KICK_DV and dw.length() < KICK_DW:
			continue
		var part =  _kicker(rb)
		if part == null:
			continue
		var c =  _contact_with(part, rb)
		var at: Vector3 = c[0]
		if (v0 + w0.cross(at - rb.global_position)).dot(c[1]) > KICK_COMING:
			continue
		var k =  minf(part.mass / (part.mass + rb.mass), 
			KICK_FORCE / (rb.mass * Engine.physics_ticks_per_second * maxf(dv.length(), 0.001)))
		rb.linear_velocity = v0 + dv * k
		rb.angular_velocity = w0 + dw * k


func _kicker(rb: RigidBody3D) -> DollPart:
	var id =  rb.get_instance_id()
	for part in bodies:
		if _dynamic[part] or not is_attached(part):
			continue
		var s =  PhysicsServer3D.body_get_direct_state((bodies[part] as DollPart).get_rid())
		if s == null:
			continue
		for i in s.get_contact_count():
			if s.get_contact_collider_id(i) == id:
				return bodies[part]
	return null


















func _on_part_touched(other: Node, part: DollPart) -> void :
	var heavy =  other as RigidBody3D
	if heavy != null and not replica and heavy.mass >= DollCrush.HEAVY and not (heavy is DollPart) and not (heavy is Vehicle):
		DollCrush.of(self).weigh(heavy)
	if not collide_reactions or not on_feet or not is_attached(part.part_name):
		return
	var rb =  other as RigidBody3D
	if rb == null or (rb is DollPart and (rb as DollPart).ragdoll == self):
		return
	_touched.append([part, rb])


func _take_touches() -> void :
	if _touched.is_empty():
		return
	var list =  _touched
	_touched = []
	if not on_feet:
		return
	var best =  {}
	for t in list:
		if not is_instance_valid(t[1]):
			continue
		var rb: RigidBody3D = t[1]
		if not heavy_hit.is_valid() or person_bump(rb) or rb == carrier:
			continue
		var part: DollPart = t[0]
		var c =  _contact_with(part, rb)
		var dv =  struck_dv(rb, c[1], c[0], _lin_of(part.part_name))
		if rb is DollPart and dv.length() < DOLL_KNOCK_DV:
			dv = Vector3.ZERO
		var id =  rb.get_instance_id()
		if dv != Vector3.ZERO and ( not best.has(id) or dv.length() > (best[id][2] as Vector3).length()):
			best[id] = [part, c[0], dv, rb]
	var taken =  {}
	for id in best:
		var b: Array = best[id]
		var part: DollPart = b[0]
		var rb: RigidBody3D = b[3]
		var frozen: bool = not _dynamic[part.part_name]
		var v: Vector3 = _bump_v.get(id, rb.linear_velocity)
		var w: Vector3 = _bump_w.get(id, rb.angular_velocity)
		if bool(heavy_hit.call(part.part_name, b[1], b[2])):
			taken[id] = true
			if frozen and not rb.freeze:
				rb.linear_velocity = v
				rb.angular_velocity = w
				for t in list:
					if t[1] == rb and is_instance_valid(t[0]):
						_forget(t[0], rb)
	for t in list:
		var rb: RigidBody3D = t[1]
		if is_instance_valid(rb) and rb != carrier and not taken.has(rb.get_instance_id()) and not person_bump(rb):
			_light_touch(t[0], rb)


func _forget(part: DollPart, rb: RigidBody3D) -> void :
	if rb.freeze or rb.mass <= FORGET_MASS or rb is Vehicle or rb in part.get_collision_exceptions():
		return
	part.add_collision_exception_with(rb)
	_stale.append([part, rb, Engine.get_physics_frames() + (0 if Engine.is_in_physics_frame() else 1)])


func _forget_contacts(part: DollPart) -> void :
	var s =  PhysicsServer3D.body_get_direct_state(part.get_rid())
	if s == null:
		return
	for i in s.get_contact_count():
		var rb =  s.get_contact_collider_object(i) as RigidBody3D
		if rb == null or (rb is DollPart and (rb as DollPart).ragdoll == self):
			continue
		_forget(part, rb)


func _recall_contacts() -> void :
	var now =  Engine.get_physics_frames()
	for i in range(_stale.size() - 1, -1, -1):
		var e: Array = _stale[i]
		if now <= int(e[2]):
			continue
		if is_instance_valid(e[0]) and is_instance_valid(e[1]):
			(e[0] as DollPart).remove_collision_exception_with(e[1])
		_stale.remove_at(i)


func thrown() -> bool:
	if on_feet or not bodies.has("pelvis"):
		return false
	return (bodies["pelvis"] as RigidBody3D).linear_velocity.length() >= THROWN_SPEED


static func person_bump(rb: RigidBody3D) -> bool:
	var dp =  rb as DollPart
	return dp != null and dp.ragdoll != null and not dp.ragdoll.thrown()


func _light_touch(part: DollPart, rb: RigidBody3D) -> void :
	if is_trunk_dynamic():
		return
	var n =  part.global_position - rb.global_position
	if n.length_squared() < 1e-08:
		return
	n = n.normalized()




	var v: Vector3 = _bump_v.get(rb.get_instance_id(), rb.linear_velocity)
	var closing =  v.dot(n) - maxf(_lin_of(part.part_name).dot(n), 0.0)
	if closing <= 0.0:
		return
	var impulse =  minf(rb.mass, collide_mass_max) * closing * collide_impulse_k
	if impulse < collide_min_impulse:
		return


	part_hit(part, part.global_position.lerp(rb.global_position, 0.5), n, impulse)




func shove(part: DollPart, pos: Vector3, dir: Vector3, mass: float, speed: float) -> void :
	if not collide_reactions or is_trunk_dynamic() or speed <= 0.0:
		return
	var impulse =  minf(mass, collide_mass_max) * speed * collide_impulse_k
	if impulse < collide_min_impulse:
		return
	part_hit(part, pos, dir, impulse)


func struck_dv(rb: RigidBody3D, n: Vector3, at: Vector3, own_v: Vector3) -> Vector3:
	var m =  _mass_of(rb)
	if m < heavy_mass or n == Vector3.ZERO:
		return Vector3.ZERO
	var id =  rb.get_instance_id()
	var v: Vector3 = _bump_v.get(id, rb.linear_velocity)
	var w: Vector3 = _bump_w.get(id, rb.angular_velocity)
	var dp =  rb as DollPart
	if dp != null and dp.ragdoll != null and dp.ragdoll != self:
		v = dp.ragdoll.center_of_mass()[1]
		w = Vector3.ZERO
	var closing =  (v + w.cross(at - rb.global_position)).dot(n) - maxf(own_v.dot(n), 0.0)
	if closing <= 0.0:
		return Vector3.ZERO
	var dv =  m * closing / (m + mass_total)
	return n * dv if dv >= heavy_step_dv else Vector3.ZERO


func _mass_of(rb: RigidBody3D) -> float:
	var dp =  rb as DollPart
	if dp != null and dp.ragdoll != null:
		return dp.ragdoll.mass_total
	if rb.freeze:
		return collide_mass_max
	return rb.mass


func _contact_with(part: DollPart, rb: RigidBody3D) -> Array:
	var s =  PhysicsServer3D.body_get_direct_state(part.get_rid())
	if s != null:
		var id =  rb.get_instance_id()
		for i in s.get_contact_count():
			if s.get_contact_collider_id(i) != id:
				continue
			var at =  s.get_contact_local_position(i)
			var n =  s.get_contact_local_normal(i)
			if n.dot(part.global_position - at) < 0.0:
				n = - n
			if n.length_squared() > 1e-08:
				return [at, n.normalized()]
	var d =  part.global_position - rb.global_position
	if d.length_squared() < 1e-08:
		return [part.global_position, Vector3.ZERO]
	return [part.global_position.lerp(rb.global_position, 0.5), d.normalized()]






func push(part: String, pos: Vector3, impulse: Vector3, on_axis =  false) -> void :
	var b: DollPart = bodies.get(part)
	if b == null or not _dynamic[part]:
		return
	var r =  pos - b.global_position
	if on_axis and _length_axis.has(part):
		var axis: Vector3 = b.global_basis.orthonormalized() * (_length_axis[part] as Vector3)
		r = axis * r.dot(axis)
	b.apply_impulse(impulse, r)




func push_body(impulse: Vector3) -> void :
	var m =  0.0
	for part in bodies:
		if not free_parts.has(part) and not gone_parts.has(part):
			m += (bodies[part] as DollPart).mass
	for part in bodies:
		if _dynamic[part] and not free_parts.has(part) and not gone_parts.has(part):
			var b: DollPart = bodies[part]
			b.apply_central_impulse(impulse * b.mass / maxf(m, 0.1))







func limit_motion(parts: Array, max_lin: float, max_ang: float, max_twist: float) -> void :
	for part in parts:
		if not bodies.has(part) or not _dynamic[part]:
			continue
		var s =  PhysicsServer3D.body_get_direct_state((bodies[part] as DollPart).get_rid())
		if s == null:
			continue
		var v_anim: Vector3 = _lin_of(part)
		var w_anim: Vector3 = _ang_of(part)
		s.linear_velocity = v_anim + (s.linear_velocity - v_anim).limit_length(max_lin)
		var rel =  s.angular_velocity - w_anim
		var twist =  Vector3.ZERO
		if _length_axis.has(part):
			var axis: Vector3 = s.transform.basis.orthonormalized() * (_length_axis[part] as Vector3)
			twist = axis * rel.dot(axis)
		s.angular_velocity = w_anim + (rel - twist).limit_length(max_ang) + twist.limit_length(max_twist)






func set_legs_collide(on: bool) -> void :
	for a in ["thighL", "shinL", "footL"]:
		for b in ["thighR", "shinR", "footR"]:
			if DollRig.hops(a, b) == 2:
				continue
			var ba: DollPart = bodies.get(a)
			var bb: DollPart = bodies.get(b)
			if ba == null or bb == null:
				continue
			if on:
				ba.remove_collision_exception_with(bb)
			else:
				ba.add_collision_exception_with(bb)




func set_friction(part: String, friction: float) -> void :
	var b: DollPart = bodies.get(part)
	if b == null:
		return
	if not b.has_meta("own_material"):
		var m =  PhysicsMaterial.new()
		m.bounce = 0.0
		b.physics_material_override = m
		b.set_meta("own_material", true)
	if not is_equal_approx(b.physics_material_override.friction, friction):
		b.physics_material_override.friction = friction




func set_grip(part: String, chain_mass =  GRIP_MIN_MASS) -> void :
	if part != "" and free_parts.has(part):
		gib_grip = part
		return
	if part == "" and gib_grip != "" and grip_part == "":
		gib_grip = ""
		return
	if part == grip_part:
		return
	grip_part = part
	_grip_mass = chain_mass
	_hold_masses()
	grip_strain = 0.0
	grip_changed.emit(part)


func held() -> bool:
	return grip_part != "" or not nails.is_empty()


func nail(part: String, on: bool) -> void :
	if on:
		if free_parts.has(part) or gone_parts.has(part) or nails.has(part):
			return
		nails[part] = true
	elif not nails.erase(part):
		return
	_hold_masses()
	if on:
		grip_changed.emit(part)


func _hold_masses() -> void :
	for each in bodies:
		(bodies[each] as DollPart).mass = DollRig.MASS.get(each, 1.0)
	for held_part in [grip_part] + nails.keys():
		var link: String = held_part
		var least =  _grip_mass if held_part == grip_part else NAIL_MIN_MASS
		while bodies.has(link):
			var b: DollPart = bodies[link]
			b.mass = maxf(b.mass, least)
			link = DollRig.PARENT.get(link, "")
			if DollRig.TRUNK.has(link):
				break


func part_explosion(ex: Explosion) -> void :
	if ex.claim(self):
		wake()
		exploded.emit(ex)



func apply_explosion(ex: Explosion) -> void :
	for part in bodies:
		if not _dynamic[part] or free_parts.has(part) or gone_parts.has(part):
			continue
		var rb: DollPart = bodies[part]
		if ex.falloff(rb.global_position) <= 0.0:
			continue
		rb.apply_central_impulse(ex.body_velocity(rb.global_position, ex.cover(rb).k) * rb.mass)





func _build_bump_sense() -> void :
	_bump_sense = Area3D.new()
	_bump_sense.name = "BumpSense"
	_bump_sense.monitorable = false
	_bump_sense.top_level = true
	var shape =  CollisionShape3D.new()
	var sphere =  SphereShape3D.new()
	sphere.radius = BUMP_SENSE_R
	shape.shape = sphere
	_bump_sense.add_child(shape)
	_bump_sense.body_entered.connect(_on_bump_entered)
	_bump_sense.body_exited.connect(_on_bump_exited)
	add_child(_bump_sense)


func _on_bump_entered(b: Node) -> void :
	if b is StaticBody3D or (b is DollPart and (b as DollPart).ragdoll == self):
		return
	var still =  b as RigidBody3D
	if still == null or not (still.freeze and still.freeze_mode == RigidBody3D.FREEZE_MODE_STATIC):
		_near_movers[b.get_instance_id()] = true
	var rb =  b as RigidBody3D
	if rb == null:
		return
	_bump_near[rb.get_instance_id()] = rb


func _on_bump_exited(b: Node) -> void :
	_bump_near.erase(b.get_instance_id())
	_near_movers.erase(b.get_instance_id())


func _set_hitboxes(on: bool) -> void :
	if on == _hitboxes_on:
		return
	_hitboxes_on = on
	for part in bodies:
		_shape_on(part)


func _shape_on(part: String) -> void :
	var on =  (_hitboxes_on or free_parts.has(part)) and not gone_parts.has(part)
	for c in (bodies[part] as Node).get_children():
		if c is CollisionShape3D:
			(c as CollisionShape3D).set_deferred("disabled", not on or (c as Node).has_meta("husk_off"))
	BloodFX.touch_body(bodies[part])



func part_transform(part: String) -> Transform3D:
	var mi =  _mesh(part)
	return mi.global_transform if mi != null else global_transform


func part_position(part: String) -> Vector3:
	return part_transform(part).origin


func body(part: String) -> DollPart:
	return bodies.get(part)


func _joint_of(child: String) -> Dictionary:
	return _joint_by.get(child, {})


func is_attached(part: String) -> bool:
	return bodies.has(part) and not free_parts.has(part) and not gone_parts.has(part)


func is_free(part: String) -> bool:
	return free_parts.has(part)


func attached_parts() -> Array:
	var out =  []
	for part in bodies:
		if not free_parts.has(part) and not gone_parts.has(part):
			out.append(part)
	return out


func piece_root(part: String) -> String:
	var p =  part
	while not cut_at.has(p) and DollRig.PARENT.has(p):
		p = DollRig.PARENT[p]
	return p


func piece_of(root: String) -> Array:
	var out =  []
	for p in DollRig.subtree(root):
		if gone_parts.has(p):
			continue
		if p != root and piece_root(p) != root:
			continue
		out.append(p)
	return out


func sever(child: String, extra =  Vector3.ZERO) -> Array[String]:
	var out: Array[String] = []
	if not bodies.has(child) or cut_at.has(child) or not DollRig.PARENT.has(child):
		return out
	var j =  _joint_of(child)
	if j.is_empty():
		return out
	var parent: String = DollRig.PARENT[child]
	if not replica:
		wake()
	cut_at[child] = true
	if half_at.has(child):
		half_at.erase(child)
		_dislocate(child, Vector3.ZERO)
	_drop_joint(j)
	for p in DollRig.subtree(child):
		if gone_parts.has(p) or free_parts.has(p):
			continue
		free_parts[p] = true
		out.append(p)
	for p in out:
		var b: DollPart = bodies[p]
		b.collision_layer = 1
		b.collision_mask = 1
		_shape_on(p)
		if replica:
			_net_free[p] = b.global_transform
			_net_xf[p] = b.global_transform
			_detach(p)
			_set_vis(p, Vis.NET)
			continue
		if _loose[p]:
			b.linear_velocity += extra
		else:
			set_dynamic([p], true, extra)
		if _dynamic[p]:
			_free_dyn += 1
		b.can_sleep = true
	if not replica:
		var pb: DollPart = bodies[parent]
		var base_v =  pb.linear_velocity if _dynamic[parent] else _lin_of(parent)
		var top =  maxf(SEVER_SPEED, extra.length() * 1.25)
		for p in out:
			var b: DollPart = bodies[p]
			if not _dynamic[p]:
				continue
			b.linear_velocity = base_v + (b.linear_velocity - base_v).limit_length(top)
			b.angular_velocity = b.angular_velocity.limit_length(SEVER_SPIN)
		_apart(out, parent)
	_rehang()
	if gib_grip == "" and out.has(grip_part):
		var was_held =  grip_part
		set_grip("")
		gib_grip = was_held
	for p in out:
		nail(p, false)
	_recount_mass()
	return out


func half_sever(child: String, d_box: Vector3) -> bool:
	if not bodies.has(child) or cut_at.has(child) or half_at.has(child) or not DollRig.PARENT.has(child):
		return false
	var j =  _joint_of(child)
	if j.is_empty():
		return false
	half_at[child] = d_box
	_dislocate(child, d_box)
	if replica:
		return true
	wake()
	var a: DollPart = bodies[j.parent]
	var b: DollPart = bodies[child]
	var now =  b.global_transform
	var pa =  a.global_transform
	var fp: Transform3D = j.frame_p
	var fc: Transform3D = j.frame_c
	_drop_joint(j)
	b.global_transform = pa * fp * Transform3D(Basis.IDENTITY, fc.basis.inverse() * d_box) * fc.affine_inverse()
	var joint =  _make_joint(j.parent, child, _loosen(j.lo, -1.0), _loosen(j.hi, 1.0))
	joint.global_transform = pa * fp
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	j["joint"] = joint
	j["motor"] = false
	var shift =  now.basis.orthonormalized() * d_box
	b.global_transform = Transform3D(now.basis, now.origin + shift)
	if _dynamic[child]:
		for p in DollRig.subtree(child):
			if p == child or free_parts.has(p) or gone_parts.has(p) or not _dynamic[p]:
				continue
			(bodies[p] as DollPart).global_position += shift
	_rehang()
	return true


func set_slack(child: String, g: float) -> void :
	var j =  _joint_of(child)
	if j.is_empty() or cut_at.has(child) or gone_parts.has(child):
		return
	if _closing():
		if not half_at.has(child):
			return
		var d_box =  stump_axis(child).normalized() * g
		half_at[child] = d_box
		_dislocate(child, d_box)
		if replica or j.get("joint") == null:
			slack[child] = g
			return
		var a: DollPart = bodies[j.parent]
		var b: DollPart = bodies[child]
		var now =  b.global_transform
		var socket: Transform3D = a.global_transform * (j.frame_p as Transform3D)
		var fc: Transform3D = j.frame_c
		_drop_joint(j)
		slack[child] = g
		b.global_transform = socket * Transform3D(Basis.IDENTITY, fc.basis.inverse() * d_box) * fc.affine_inverse()
		var made =  _make_joint(j.parent, child, _loosen(j.lo, -1.0), _loosen(j.hi, 1.0))
		made.global_transform = socket
		made.node_a = made.get_path_to(a)
		made.node_b = made.get_path_to(b)
		j["joint"] = made
		j["motor"] = false
		b.global_transform = now
		return
	slack[child] = g
	var joint: Generic6DOFJoint3D = j.get("joint")
	if joint != null:
		joint.set_param_x(Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, g)


static func _loosen(v: Vector3, side: float) -> Vector3:
	var out =  Vector3.ZERO
	for a in 3:
		out[a] = clampf(v[a] * HALF_LOOSE_K + side * HALF_LOOSE_ADD, - HALF_LOOSE_MAX, HALF_LOOSE_MAX)
	return out


func _dislocate(child: String, d_box: Vector3) -> void :
	if _skel == null:
		return
	if _dislocation == null:
		_dislocation = DollDislocation.new()
		_dislocation.name = "Dislocation"
		_skel.add_child(_dislocation)
	var spec: Dictionary = DollGeometry.PARTS[child]
	var idx =  _skel.find_bone(str(spec.bone))
	if idx < 0:
		return
	if d_box == Vector3.ZERO:
		_dislocation.offsets.erase(idx)
	else:
		_dislocation.offsets[idx] = Basis(spec.bone_basis) * d_box


func destroy(part: String, keep: float, extra =  Vector3.ZERO) -> Array[String]:
	var out: Array[String] = []
	if not bodies.has(part) or gone_parts.has(part) or (stump_keep.has(part) and keep > 0.0):
		return out
	stump_keep.erase(part)
	for child in DollRig.PARENT:
		if DollRig.PARENT[child] == part:
			out.append_array(sever(child, extra))
	var body: DollPart = bodies[part]
	var shape =  body.get_child(0) as CollisionShape3D
	if keep <= 0.0:
		if half_at.has(part):
			half_at.erase(part)
			_dislocate(part, Vector3.ZERO)
		if DollRig.PARENT.has(part) and not cut_at.has(part):
			cut_at[part] = true
			_drop_joint(_joint_of(part))
		_leave_stance(part)
		_loose[part] = false
		if _dynamic[part]:
			_dynamic[part] = false
			_dyn_count -= 1
			if free_parts.has(part):
				_free_dyn -= 1
		body.freeze = true
		free_parts.erase(part)
		gone_parts[part] = true
		_shape_on(part)
		_mesh(part).visible = false
		if grip_part == part:
			set_grip("")
		if gib_grip == part:
			gib_grip = ""
		nail(part, false)
	else:
		stump_keep[part] = keep
		var u: Vector3 = _length_axis.get(part, Vector3.DOWN)
		var full: Vector3 = _box_full.get(part, (shape.shape as BoxShape3D).size)
		var ax =  0
		for a in 3:
			if absf(u[a]) > absf(u[ax]):
				ax = a
		var size =  full
		size[ax] = full[ax] * keep
		var box =  BoxShape3D.new()
		box.size = size
		shape.shape = box
		var off =  Vector3.ZERO
		off[ax] = - signf(u[ax]) * full[ax] * 0.5 * (1.0 - keep)
		shape.position = off
		body.mass = DollRig.MASS.get(part, 1.0) * keep
		BloodFX.touch_body(body)
	_rehang()
	_recount_mass()
	return out


func set_solid(part: String, own: Array, guests: Array) -> void :
	var body: DollPart = bodies.get(part)
	if body == null:
		return
	var husks =  {}
	for c in body.get_children():
		if c is CollisionShape3D and (c as Node).has_meta("solid"):
			if (c as Node).has_meta("graft") and guests.has((c as Node).get_meta("cell")):
				husks[(c as Node).get_meta("cell")] = c
				continue
			if (c as Node).has_meta("graft"):
				var fx =  BloodFX.of(self)
				for id in body.get_shape_owners():
					if fx != null and body.shape_owner_get_owner(id) == c:
						fx.clear_owner(body, id)
			body.remove_child(c)
			c.queue_free()
	var base =  body.get_child(0) as CollisionShape3D
	var on =  (_hitboxes_on or free_parts.has(part)) and not gone_parts.has(part)
	solid.erase(part)
	var mass =  float(DollRig.MASS.get(part, 1.0)) * float(stump_keep.get(part, 1.0))
	if own.is_empty():
		if base.has_meta("husk_off"):
			base.remove_meta("husk_off")
		base.disabled = not on
	else:
		base.set_meta("husk_off", true)
		base.disabled = true
		var kept =  0.0
		var all =  0.0
		for c: DollCells.Cell in own:
			kept += c.volume
			all = 8.0 * c.half.x * c.half.y * c.half.z
			_add_hull(body, c, Transform3D.IDENTITY, base, on)
		mass *= clampf(kept / maxf(all, 1e-06), 0.02, 1.0)
		solid[part] = true
	for c: DollCells.Cell in guests:
		var husk: CollisionShape3D = husks.get(c)
		if husk == null:
			husk = CollisionShape3D.new()
			husk.name = "GraftHusk"
			var box =  BoxShape3D.new()
			box.size = c.half * 2.0
			husk.shape = box
			husk.transform = c.rel * Transform3D(Basis.IDENTITY, c.off)
			husk.disabled = true
			husk.set_meta("solid", true)
			husk.set_meta("husk_off", true)
			husk.set_meta("graft", c.part)
			husk.set_meta("cell", c)
			body.add_child(husk)
		_add_hull(body, c, c.rel, husk, on)
		mass += c.volume * SawScrap.DENSITY
		solid[part] = true
	body.mass = maxf(mass, 0.1)
	BloodFX.touch_body(body)
	_recount_mass()


func _add_hull(body: DollPart, c: DollCells.Cell, xf: Transform3D, husk: CollisionShape3D, on: bool) -> void :
	var cs =  CollisionShape3D.new()
	cs.name = "Solid"
	var hull =  ConvexPolygonShape3D.new()
	hull.points = c.points
	cs.shape = hull
	cs.transform = xf
	cs.disabled = not on
	cs.set_meta("solid", true)
	cs.set_meta("husk", husk)
	cs.set_meta("cell", c)
	cs.set_meta("rim", rim_of(c))
	body.add_child(cs)


static func rim_of(c: DollCells.Cell) -> PackedByteArray:
	var out =  PackedByteArray()
	out.resize(6)
	for f in 6:
		var a =  f / 2
		var want =  c.off[a] + (c.half[a] if f % 2 == 0 else - c.half[a])
		var n =  0
		for p in c.points:
			if absf(p[a] - want) < 0.001:
				n += 1
		out[f] = 1 if n >= 3 else 0
	return out


func stump_axis(part: String) -> Vector3:
	return _length_axis.get(part, Vector3.DOWN)


func full_box(part: String) -> Vector3:
	return _box_full.get(part, ((bodies[part] as DollPart).get_child(0) as CollisionShape3D).shape.size)


func is_cut() -> bool:
	return not cut_at.is_empty() or not stump_keep.is_empty()


func restore() -> void :
	if not is_cut() and free_parts.is_empty() and gone_parts.is_empty() and half_at.is_empty() and solid.is_empty():
		return
	gib_grip = ""
	for part in bodies:
		var body: DollPart = bodies[part]
		var shape =  body.get_child(0) as CollisionShape3D
		if solid.has(part):
			set_solid(part, [], [])
			body.mass = DollRig.MASS.get(part, 1.0)
		if stump_keep.has(part) or gone_parts.has(part):
			var box =  BoxShape3D.new()
			box.size = _box_full.get(part, (shape.shape as BoxShape3D).size)
			shape.shape = box
			shape.position = Vector3.ZERO
			body.mass = DollRig.MASS.get(part, 1.0)
			_mesh(part).visible = true
		if free_parts.has(part) and _dynamic[part]:
			_dynamic[part] = false
			_loose[part] = false
			_dyn_count -= 1
			body.freeze = true
		body.can_sleep = _sleep_ok
	_free_dyn = 0
	for pair in _sep:
		if bool(pair[3]) and is_instance_valid(pair[0]) and is_instance_valid(pair[1]):
			(pair[0] as DollPart).remove_collision_exception_with(pair[1])
	for pair in _sep_done:
		if bool(pair[2]) and is_instance_valid(pair[0]) and is_instance_valid(pair[1]):
			(pair[0] as DollPart).add_collision_exception_with(pair[1])
	_sep.clear()
	_sep_done.clear()
	for j in _joints:
		if not cut_at.has(j.child) and not half_at.has(j.child):
			continue
		_drop_joint(j)
		var a: DollPart = bodies[j.parent]
		var b: DollPart = bodies[j.child]
		var pa =  a.global_transform
		b.global_transform = pa * (j.frame_p as Transform3D) * (j.frame_c as Transform3D).affine_inverse()
		var joint =  _make_joint(j.parent, j.child, j.lo, j.hi)
		joint.global_transform = pa * (j.frame_p as Transform3D)
		joint.node_a = joint.get_path_to(a)
		joint.node_b = joint.get_path_to(b)
		j["joint"] = joint
		j["motor"] = false
	cut_at.clear()
	free_parts.clear()
	gone_parts.clear()
	stump_keep.clear()
	half_at.clear()
	slack.clear()
	solid.clear()
	if _dislocation != null:
		_dislocation.offsets.clear()
	_net_free.clear()
	var was_hung: Array = _net_hang.keys()
	_net_hang.clear()
	if not net_driven:
		blend_to_animation(was_hung.filter( func(p: String) -> bool: return _vis[p] == Vis.NET), HANG_BLEND)
	_rehang()
	for part in bodies:
		_shape_on(part)
		if _stance_live and not _loose[part]:
			_enter_stance(part)
	_recount_mass()


func net_drive_hang(xfs: Dictionary) -> void :
	var back: Array = []
	for part in _net_hang:
		if not xfs.has(part):
			back.append(part)
	for part in back:
		_net_hang.erase(part)
		if _vis[part] == Vis.NET and not net_driven and not free_parts.has(part):
			blend_to_animation([part], HANG_BLEND)
	for part in xfs:
		if not bodies.has(part) or free_parts.has(part) or gone_parts.has(part):
			continue
		_net_hang[part] = true
		if net_driven:
			continue
		var xf: Transform3D = xfs[part]
		_net_xf[part] = xf
		(bodies[part] as DollPart).global_transform = xf
		if _vis[part] != Vis.NET:
			_detach(part)
			_set_vis(part, Vis.NET)


func net_drive_free(xfs: Dictionary) -> void :
	for part in xfs:
		if not free_parts.has(part):
			continue
		var xf: Transform3D = xfs[part]
		_net_free[part] = xf
		_net_xf[part] = xf
		(bodies[part] as DollPart).global_transform = xf
		if _vis[part] != Vis.NET:
			_detach(part)
			_set_vis(part, Vis.NET)


func _drop_joint(j: Dictionary) -> void :
	var joint: Generic6DOFJoint3D = j.get("joint")
	if joint == null:
		return
	joint.node_a = NodePath()
	joint.node_b = NodePath()
	joint.queue_free()
	j["joint"] = null
	j["motor"] = false
	slack.erase(j.child)


func _apart(piece: Array, parent: String) -> void :
	for p in piece:
		var a: DollPart = bodies[p]
		for q in bodies:
			if piece.has(q) or gone_parts.has(q) or free_parts.has(q):
				continue
			var b: DollPart = bodies[q]
			if DollRig.hops(p, q) == 2:
				_sep.append([a, b, true, false])
			elif q == parent and p == piece[0]:
				a.add_collision_exception_with(b)
				_sep.append([a, b, false, true])
	_sep_t = 0


func _separate() -> void :
	if _sep.is_empty():
		return
	_sep_t += 1
	if _sep_t % SEP_EVERY != 0:
		return
	var space =  get_world_3d().direct_space_state
	for i in range(_sep.size() - 1, -1, -1):
		var pair: Array = _sep[i]
		if not is_instance_valid(pair[0]) or not is_instance_valid(pair[1]):
			_sep.remove_at(i)
			continue
		if _overlap(space, pair[0], pair[1]):
			continue
		(pair[0] as DollPart).remove_collision_exception_with(pair[1])
		_sep_done.append(pair)
		_sep.remove_at(i)


func _overlap(space: PhysicsDirectSpaceState3D, a: DollPart, b: DollPart) -> bool:
	var shape =  a.get_child(0) as CollisionShape3D
	if shape == null or shape.disabled:
		return false
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape.shape
	q.transform = a.global_transform * shape.transform
	q.margin = SEP_MARGIN
	q.collide_with_areas = false
	for hit in space.intersect_shape(q, 16):
		if hit.get("collider") == b:
			return true
	return false


func _recount_mass() -> void :
	mass_total = 0.0
	for part in bodies:
		if not free_parts.has(part) and not gone_parts.has(part):
			mass_total += (bodies[part] as DollPart).mass
