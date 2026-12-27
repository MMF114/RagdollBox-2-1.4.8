class_name Door
extends RigidBody3D

const AREA_MASS =  27.0
const OPEN_MAX =  deg_to_rad(110.0)
const OPEN_USE =  deg_to_rad(95.0)
const HINGE_FRICTION =  3.0
const AIR_RHO =  1.2
const AIR_CD =  1.2
const LATCH_REACH =  0.01
const LATCH_SPRING =  10.0
const LATCH_SNAP =  0.002
const SLAM_SPEED =  1.2
const LEVER_TURN =  deg_to_rad(45.0)
const LEVER_DOWN =  0.1
const LEVER_UP =  0.12
const LEVER_FREE =  0.8
const RATTLE =  0.45
const RATTLE_DEPTH =  0.3
const THUMB_TIME =  0.2
const BOLT_RISE =  0.152
const HAND_PUSH =  250.0
const HAND_TAU =  0.25
const HAND_SPEED =  2.4
const HAND_GIVE_UP =  2.5
const HAND_DONE =  deg_to_rad(1.5)
const HAND_LEVER_OFF =  deg_to_rad(8.0)
const CLOSE_PAST =  0.05
const HAND_CLEAR =  0.5
const HAND_STEP =  deg_to_rad(1.0)
const HINGE_TOP =  0.127
const HINGE_BOTTOM =  0.254
const HINGE_COUNT =  4
const KNUCKLE_R =  0.008
const KNUCKLE_LEN =  0.089
const STRIKE_HP =  120.0
const HINGE_HP =  50.0
const LOCK_ZONE =  0.1
const HINGE_ZONE =  0.12
const BLOW_LATCH =  69.0
const BLOW_LOCKED =  130.0
const BLOW_FLOOR =  0.5
const BLOW_NEAR =  0.6
const BLOW_EDGE =  0.1
const HINGE_BLOW =  320.0
const CLOSED =  deg_to_rad(1.0)
const NAV_OPEN =  deg_to_rad(3.0)
const NPC_GAP =  4.0
const SND_HANDLE =  "door_handle"
const SND_LATCH =  "door_latch"
const SND_LOCK =  "door_lock"
const SND_RATTLE =  "door_rattle"
const SND_SLAM =  "melee_hit_wood"
const SND_BREAK =  "impact_bullet_wood"
const SND_HINGE =  "melee_hit_metal"
const B_LATCHED =  1
const B_BOLT =  2
const B_STRIKE =  4
const B_HINGE =  8
const HAND_OPEN_SPEED =  1.5
const FOLLOW_TAU =  0.07
const FOLLOW_MAX =  3.4
const STOP_ZONE =  deg_to_rad(5.0)
const STOP_DAMP =  14.0
const BODY_PUSH =  900.0
const HAND_SEEN =  0.25
const HAND_BODY =  0.3
const LEAF_GAP =  0.03
const LEAF_EDGE =  0.04
const CLEAR_Z =  0.4
const CLEAR_PAD =  0.1
const GRIP_LEVER =  0
const GRIP_EDGE =  1
const GRIP_ALONG =  0.55
const GRIP_ALONG_MAX =  0.11
const GRIP_BAR =  0.012
const GRIP_TILT =  deg_to_rad(35.0)
const GRIP_BACK =  0.026
const GRIP_FWD =  0.012
const GRIP_GAP =  0.006
const HAND_PULL_SPEED =  0.7
const HAND_HALF =  Vector3(0.05, 0.04, 0.07)
const EDGE_UP =  0.12
const STAND_SIDE =  0.18
const STAND_OFF =  0.2
const STAND_CLEAR =  0.56
const TAKE_OK =  0
const TAKE_LOCKED =  1
const TAKE_BUSY =  2
const TAKE_NO =  3

static var all: Array[Door] = []

var size =  Vector3.ONE
var latched =  true
var bolt =  false
var start_bolt =  false
var strike_broken =  false
var hinges: Array[bool] = []
var lever =  0.0
var thumb =  0.0

var _closed =  Transform3D.IDENTITY
var _pivot =  Vector3.ZERO
var _hinge_y: Array[float] = []
var _knuckles: Array[MeshInstance3D] = []
var _lever_node: Node3D
var _thumb_node: Node3D
var _turn =  1.0
var _joint: Joint3D
var _inertia =  1.0
var _air =  0.0
var _press_t =  0.0
var _rattle_t =  -1.0
var _hand =  {}
var _strike_dmg =  0.0
var _blow_dmg =  0.0
var _hinge_dmg: Array[float] = []
var _was_angle =  0.0
var _was_w =  0.0
var _npc_no =  {}
var _lever_len =  0.12
var _lever_in =  0.07
var _lever_out =  0.07
var _net_lever =  0
var _replica =  false
var _near: Area3D
var _vel =  {}


static func build(def: Dictionary, frame: Transform3D, scale: float, mesh_of: Callable) -> Door:
	var d =  Door.new()
	d.name = "Door"
	d._setup(def, frame, scale, mesh_of)
	return d


func _setup(def: Dictionary, frame: Transform3D, scale: float, mesh_of: Callable) -> void :
	var raw: Array = def.get("size", [1, 2, 0.05])
	size = Vector3(float(raw[0]), float(raw[1]), float(raw[2])) * scale
	transform = frame
	_closed = frame
	mass = AREA_MASS * size.x * size.y
	_inertia = mass * (size.x * size.x + size.z * size.z) / 3.0
	_air = 0.5 * AIR_RHO * AIR_CD * size.y * pow(size.x, 4.0) / 4.0
	set_meta("surface", "wood")
	set_meta("hinged", true)
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 32
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.0
	var pm =  PhysicsMaterial.new()
	pm.friction = 0.6
	pm.bounce = 0.05
	physics_material_override = pm
	var box =  BoxShape3D.new()
	box.size = size - Vector3(LEAF_EDGE, LEAF_GAP * 2.0, 0.0)
	var cs =  CollisionShape3D.new()
	cs.shape = box
	cs.position = Vector3((size.x - LEAF_EDGE) * 0.5, size.y * 0.5, - size.z * 0.5)
	add_child(cs)
	var pc =  WorldBuilder.add_particle_collider(self, size)
	pc.position = cs.position
	var slab =  mesh_of.call(def.get("slab"), scale) as ArrayMesh
	if slab != null:
		var mi =  MeshInstance3D.new()
		mi.name = "Slab"
		mi.mesh = slab
		add_child(mi)
	var metal =  _metal()
	_pivot = Vector3(size.x - 0.18, 1.0, - size.z * 0.5)
	if def.get("pivot") is Array:
		var piv: Array = def.pivot
		_pivot = Vector3(float(piv[0]), float(piv[1]), float(piv[2])) * scale
	_turn = float(def.get("turn", 1))
	_lever_node = Node3D.new()
	_lever_node.name = "Lever"
	_lever_node.position = _pivot
	add_child(_lever_node)
	var lm: ArrayMesh = null
	if def.get("lever") is Dictionary:
		lm = mesh_of.call(def.lever, scale) as ArrayMesh
	if lm != null:
		var li =  MeshInstance3D.new()
		li.mesh = lm
		_lever_node.add_child(li)
		if lm.get_surface_count() > 0 and lm.surface_get_material(0) != null:
			metal = lm.surface_get_material(0)
		var ab =  lm.get_aabb()
		_lever_len = maxf(0.04, - ab.position.x if _turn > 0.0 else ab.end.x)
		_lever_in = maxf(size.z * 0.5 + 0.02, ab.end.z - GRIP_BAR)
		_lever_out = maxf(size.z * 0.5 + 0.02, - ab.position.z - GRIP_BAR)
	else:
		_lever_in = size.z * 0.5 + 0.05
		_lever_out = _lever_in
	_build_lock(metal)
	_build_hinges(metal)
	_was_angle = 0.0
	_near = Area3D.new()
	_near.name = "Near"
	_near.monitorable = false
	var ns =  CollisionShape3D.new()
	var nb =  BoxShape3D.new()
	nb.size = size + Vector3(0.6, 0.4, 1.6)
	ns.shape = nb
	ns.position = cs.position
	_near.add_child(ns)
	add_child(_near)


func _metal() -> Material:
	var m =  StandardMaterial3D.new()
	m.albedo_color = Color(0.48, 0.48, 0.47)
	m.metallic = 0.7
	m.roughness = 0.38
	return m


func _build_lock(metal: Material) -> void :
	var at =  Vector3(_pivot.x, _pivot.y + BOLT_RISE, 0.0)
	var dark =  StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.05)
	dark.roughness = 0.6
	for side in [1.0, -1.0]:
		var face =  0.0 if side > 0.0 else - size.z
		var rose =  MeshInstance3D.new()
		var rc =  CylinderMesh.new()
		rc.top_radius = 0.026
		rc.bottom_radius = 0.028
		rc.height = 0.008
		rc.radial_segments = 20
		rc.rings = 0
		rc.material = metal
		rose.mesh = rc
		rose.rotation = Vector3(PI * 0.5 * side, 0.0, 0.0)
		rose.position = Vector3(at.x, at.y, face + side * 0.004)
		add_child(rose)
		if side > 0.0:
			_thumb_node = Node3D.new()
			_thumb_node.name = "Thumb"
			_thumb_node.position = Vector3(at.x, at.y, face + 0.008)
			add_child(_thumb_node)
			var tb =  MeshInstance3D.new()
			var bm =  BoxMesh.new()
			bm.size = Vector3(0.012, 0.042, 0.016)
			bm.material = metal
			tb.mesh = bm
			tb.position = Vector3(0.0, 0.0, 0.008)
			_thumb_node.add_child(tb)
		else:
			var slot =  MeshInstance3D.new()
			var sm =  BoxMesh.new()
			sm.size = Vector3(0.003, 0.011, 0.002)
			sm.material = dark
			slot.mesh = sm
			slot.position = Vector3(at.x, at.y - 0.004, face - 0.0085)
			add_child(slot)


func _build_hinges(metal: Material) -> void :
	_hinge_y.clear()
	hinges.clear()
	_hinge_dmg.clear()
	var lo =  HINGE_BOTTOM
	var hi =  size.y - HINGE_TOP
	var cyl =  CylinderMesh.new()
	cyl.top_radius = KNUCKLE_R
	cyl.bottom_radius = KNUCKLE_R
	cyl.height = KNUCKLE_LEN
	cyl.radial_segments = 12
	cyl.rings = 0
	cyl.material = metal
	for i in HINGE_COUNT:
		var y =  lerpf(lo, hi, float(i) / float(HINGE_COUNT - 1))
		_hinge_y.append(y)
		hinges.append(true)
		_hinge_dmg.append(0.0)
		var k =  MeshInstance3D.new()
		k.mesh = cyl
		k.position = Vector3(-0.001, y, KNUCKLE_R * 0.5)
		add_child(k)
		_knuckles.append(k)


func _enter_tree() -> void :
	if not all.has(self):
		all.append(self)


func _exit_tree() -> void :
	all.erase(self)
	if is_queued_for_deletion():
		_drop_joint()


func _ready() -> void :
	if _joint == null and not _replica:
		_closed = global_transform
		call_deferred("_hang")


func net_entity() -> NetEntity:
	return NetDoor.new(self)


func make_replica() -> void :
	_replica = true
	_drop_joint()
	contact_monitor = false
	if _near != null:
		_near.queue_free()
		_near = null


func _drop_joint() -> void :
	if _joint != null and is_instance_valid(_joint):
		_joint.queue_free()
	_joint = null


func _hang() -> void :
	_drop_joint()
	if _replica or not is_inside_tree():
		return
	var left =  intact()
	if left < 2:
		latched = false
	if left >= 2:
		var hj =  HingeJoint3D.new()
		hj.name = name + "Hinge"
		get_parent().add_child(hj)
		var up =  _closed.basis.y
		var z =  up.normalized()
		var x =  _closed.basis.x.normalized()
		hj.global_transform = Transform3D(Basis(x, z.cross(x), z).orthonormalized(), 
			_closed * Vector3(0.0, size.y * 0.5, 0.0))
		hj.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		hj.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, 0.0)
		hj.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, 0.0 if latched else OPEN_MAX)
		hj.node_a = hj.get_path_to(self)
		_joint = hj
	elif left == 1:
		var pj =  PinJoint3D.new()
		pj.name = name + "Pin"
		get_parent().add_child(pj)
		pj.global_position = global_transform * Vector3(0.0, _hinge_y[hinges.find(true)], 0.0)
		pj.node_a = pj.get_path_to(self)
		_joint = pj
	sleeping = false


func _limits() -> void :
	var hj =  _joint as HingeJoint3D
	if hj != null and is_instance_valid(hj):
		hj.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, 0.0 if latched else OPEN_MAX)
	sleeping = false


func intact() -> int:
	var n =  0
	for h in hinges:
		if h:
			n += 1
	return n


func hung() -> bool:
	return intact() >= 2


func angle() -> float:
	var x =  _closed.basis.inverse() * global_basis.x
	return atan2(x.z, x.x)


func axis() -> Vector3:
	return - _closed.basis.y.normalized()


func hinge_point() -> Vector3:
	return _closed.origin


func inward() -> Vector3:
	return _closed.basis.z.normalized()


func is_closed() -> bool:
	return hung() and absf(angle()) < CLOSED


func locked() -> bool:
	return bolt and not strike_broken and hung()


func inside(p: Vector3) -> bool:
	return (p - _closed.origin).dot(inward()) > 0.0


func latch_point() -> Vector3:
	return global_transform * Vector3(size.x, _pivot.y, - size.z * 0.5)


func handle_point(from_inside: bool) -> Vector3:
	return global_transform * Vector3(_pivot.x - _turn * 0.09, _pivot.y, _pivot.z + (0.2 if from_inside else -0.2))


func thumb_point(from_inside: bool) -> Vector3:
	return global_transform * Vector3(_pivot.x, _pivot.y + BOLT_RISE, 0.0 if from_inside else - size.z)


func nav_blocks() -> bool:
	if not hung():
		return true
	if locked():
		return true
	return absf(angle()) > NAV_OPEN and is_open_enough()


func use(by: Node) -> void :
	var at =  global_position
	if by is Player:
		var p =  by as Player
		at = p.camera.global_position + Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)) * Vector3.FORWARD
	use_at(by, at)


func wants_reach(_by: Node, _at: Vector3) -> bool:
	return false


func use_at(by: Node, point: Vector3) -> void :
	if _replica or not hung():
		return
	var hp =  DoorHand.opener(by)
	if hp != null:
		hp.door_hand.use(hp, self)
		return
	var from =  (by as Node3D).global_position if by is Node3D else point
	if absf(angle()) < OPEN_USE * 0.5:
		open_for(from, by as Node3D)
	else:
		close_for(by as Node3D)


func lock_by(by: Node) -> void :
	if _replica or not hung() or strike_broken or not latched or not (by is Node3D):
		return
	if inside((by as Node3D).global_position):
		_set_bolt( not bolt)
	elif locked():
		_rattle()


func closing_use() -> bool:
	return absf(angle()) >= OPEN_USE * 0.5


func facing_in(p: Vector3) -> bool:
	return (p - global_position).dot(global_basis.z.normalized()) > - size.z * 0.5


func _grip_along() -> float:
	return minf(_lever_len * GRIP_ALONG, GRIP_ALONG_MAX)


static func _off_face(xf: Transform3D, nz: float, face: float, gap =  GRIP_GAP) -> Transform3D:
	var reach =  HAND_HALF.x * absf(xf.basis.x.z) + HAND_HALF.y * absf(xf.basis.y.z) + HAND_HALF.z * absf(xf.basis.z.z)
	var under =  face + gap + reach - xf.origin.z * nz
	if under > 0.0:
		xf.origin.z += under * nz
	return xf


func grip_xf(kind: int, face_in: bool, press =  -1.0, from =  Vector3.INF) -> Transform3D:
	var nz =  1.0 if face_in else -1.0
	if kind == GRIP_EDGE:
		var pos =  Vector3(size.x + HAND_HALF.y + GRIP_GAP, _pivot.y + EDGE_UP, - size.z * 0.5 + nz * 0.02)
		return global_transform * Transform3D(CarMotion.socket(Vector3(0.0, -0.25, - nz).normalized(), Vector3.RIGHT), pos)
	var n =  Vector3(0.0, 0.0, nz)
	var f =  - n * cos(GRIP_TILT) - Vector3.UP * sin(GRIP_TILT)
	var b =  Vector3.UP * cos(GRIP_TILT) - n * sin(GRIP_TILT)
	var bar =  Vector3( - _turn * _grip_along(), 0.0, _lever_in if face_in else - _lever_out)
	var lx =  Transform3D(CarMotion.socket(f, b), bar + b * GRIP_BACK + f * GRIP_FWD)
	lx = _off_face(lx, nz, size.z * 0.5)
	var at =  _lever_node.global_transform
	if press >= 0.0:
		at = global_transform * Transform3D(Basis(Vector3.BACK, _turn * LEVER_TURN * press), _pivot)
	return at * lx


func grip_closed(face_in: bool) -> Vector3:
	return _closed * Vector3(_pivot.x - _turn * _grip_along(), _pivot.y, 
		_pivot.z + (_lever_in if face_in else - _lever_out))


func stand_point(from_inside: bool, arm_i: int) -> Vector3:
	var g =  _closed.affine_inverse() * grip_closed(from_inside)
	var right =  1.0 if from_inside else -1.0
	var side =  STAND_SIDE * (right if arm_i == 0 else - right)
	var z =  maxf(g.z + STAND_OFF, STAND_CLEAR) if from_inside else minf(g.z - STAND_OFF, - size.z - STAND_CLEAR)
	return _closed * Vector3(g.x - side, 0.0, z)


func hand_open(by: Node3D, kind =  GRIP_LEVER) -> int:
	if _replica or not hung() or by == null:
		return TAKE_NO
	if latched and kind != GRIP_LEVER:
		return TAKE_NO
	if hand_busy_for(by):
		return TAKE_BUSY
	var now =  Time.get_ticks_msec() / 1000.0
	if closing_use():
		_hand = {"goal": - CLOSE_PAST, "t": 0.0, "lever": false, "by": by, "held": true, "seen": now, 
			"speed": HAND_PULL_SPEED if not inside(by.global_position) else HAND_OPEN_SPEED}
		sleeping = false
		_mod_event("close", by)
		return TAKE_OK
	var in_side =  inside(by.global_position)
	if latched and locked() and not in_side:
		_rattle()
		return TAKE_LOCKED
	if locked() and in_side:
		_set_bolt(false)
	var need_lever =  latched
	if need_lever:
		_press_t = LEVER_DOWN + 0.3
		_sound(SND_HANDLE, -6.0)
	_hand = {"goal": OPEN_USE, "t": 0.0, "lever": need_lever, "by": by, "held": true, "seen": now, 
		"speed": HAND_PULL_SPEED if in_side else HAND_OPEN_SPEED}
	sleeping = false
	_mod_event("open", by)
	return TAKE_OK


func hand_follow(by: Node3D, goal: float, ff: float) -> void :
	if _hand.is_empty() or _hand.get("by") != by:
		return
	_hand.goal = goal
	_hand.ff = ff
	_hand.follow = true
	_hand.t = 0.0
	_hand.seen = Time.get_ticks_msec() / 1000.0


func hand_keep(by: Node3D) -> void :
	if not _hand.is_empty() and _hand.get("by") == by:
		_hand.seen = Time.get_ticks_msec() / 1000.0


func hand_pause(by: Node3D, on: bool) -> void :
	if not _hand.is_empty() and _hand.get("by") == by:
		_hand.paused = on
		_hand.t = 0.0
		_hand.seen = Time.get_ticks_msec() / 1000.0


func hand_still(by: Node3D, on: bool) -> void :
	if _hand.is_empty() or _hand.get("by") != by:
		return
	if on and not bool(_hand.get("still", false)):
		_hand.was_goal = _hand.goal
		_hand.goal = angle()
		_hand.still = true
	elif not on and bool(_hand.get("still", false)):
		_hand.goal = _hand.get("was_goal", _hand.goal)
		_hand.still = false
	_hand.t = 0.0


func hand_off(by: Node3D) -> void :
	if not _hand.is_empty() and _hand.get("by") == by:
		if bool(_hand.lever):
			_press_t = 0.0
		_hand = {}


func hand_driving(by: Node3D) -> bool:
	return not _hand.is_empty() and _hand.get("by") == by


func hand_busy_for(by: Node3D) -> bool:
	if _hand.is_empty() or not bool(_hand.get("held", false)):
		return false
	var other: Variant = _hand.get("by")
	if other == by or other == null or not is_instance_valid(other):
		return false
	return Time.get_ticks_msec() / 1000.0 - float(_hand.get("seen", 0.0)) < HAND_SEEN


func refuse(npc: Node3D) -> void :
	_npc_no[npc.get_instance_id()] = Time.get_ticks_msec() / 1000.0 + NPC_GAP


func refused(npc: Node3D) -> bool:
	return float(_npc_no.get(npc.get_instance_id(), - INF)) > Time.get_ticks_msec() / 1000.0 and not is_open_enough()


func open_for(from: Vector3, by: Node3D = null) -> bool:
	if _replica or not hung():
		return false
	var in_side =  inside(from)
	if latched and locked() and not in_side:
		_rattle()
		return false
	if locked() and in_side:
		_set_bolt(false)
	var need_lever =  latched
	if need_lever:
		_press_t = LEVER_DOWN + 0.3
		_sound(SND_HANDLE, -6.0)
	_hand = {"goal": OPEN_USE, "t": 0.0, "lever": need_lever, "by": by}
	sleeping = false
	_mod_event("open", by)
	return true


func close_for(by: Node3D = null) -> void :
	if _replica or not hung():
		return
	_hand = {"goal": - CLOSE_PAST, "t": 0.0, "lever": false, "by": by}
	sleeping = false
	_mod_event("close", by)


func swing_gap(p: Vector3) -> float:
	var lp =  _closed.affine_inverse() * p
	return Vector2(lp.x, lp.z).length() - size.x - HAND_BODY


func clear_point() -> Vector3:
	var r =  size.x + HAND_BODY + CLEAR_PAD
	return _closed * Vector3(sqrt(maxf(r * r - CLEAR_Z * CLEAR_Z, 0.0)), 0.0, CLEAR_Z)


func latch_side() -> Vector3:
	return _closed.basis.x.normalized()


func _leaf_gap(lp: Vector2, th: float) -> float:
	var d =  Vector2(cos(th), sin(th))
	var s =  clampf(lp.dot(d), 0.0, size.x)
	return lp.distance_to(d * s)


func _hand_room(th: float, goal: float) -> float:
	var by: Variant = _hand.get("by")
	if by == null or not is_instance_valid(by) or not (by is Node3D):
		return goal
	var p =  _closed.affine_inverse() * (by as Node3D).global_position
	var lp =  Vector2(p.x, p.z)
	var clear =  HAND_BODY if bool(_hand.get("held", false)) else HAND_CLEAR
	if lp.length() < clear:
		return goal
	var phi =  atan2(lp.y, lp.x)
	var dir =  signf(goal - th)
	if dir == 0.0 or signf(phi - th) != dir:
		return goal
	var end =  minf(goal, phi) if dir > 0.0 else maxf(goal, phi)
	var a =  th
	while (end - a) * dir > 0.0:
		var nxt =  a + HAND_STEP * dir
		if (end - nxt) * dir < 0.0:
			nxt = end
		if _leaf_gap(lp, nxt) < clear:
			return a
		a = nxt
	return goal


func is_open_enough() -> bool:
	return absf(angle()) > deg_to_rad(70.0)


func crosses(a: Vector3, b: Vector3) -> bool:
	if not hung():
		return false
	var inv =  _closed.affine_inverse()
	var la =  inv * a
	var lb =  inv * b
	if signf(la.z + size.z * 0.5) == signf(lb.z + size.z * 0.5):
		return false
	var k =  ( - size.z * 0.5 - la.z) / (lb.z - la.z)
	var x =  lerpf(la.x, lb.x, k)
	return x > -0.2 and x < size.x + 0.2


func plane_distance(p: Vector3) -> float:
	return absf((_closed.affine_inverse() * p).z + size.z * 0.5)


func _unlatch() -> void :
	if not latched:
		return
	latched = false
	_limits()


func _latch(speed: float) -> void :
	if latched or strike_broken or not hung():
		return
	latched = true
	_limits()
	if not _hand.is_empty() and float(_hand.goal) < 0.0:
		_hand = {}
	if speed * size.x > SLAM_SPEED:
		_sound(SND_SLAM, linear_to_db(clampf(speed * size.x / (SLAM_SPEED * 2.5), 0.3, 1.0)) + 2.0, "hit")
	else:
		_sound(SND_SLAM, -14.0, "hit")
	_sound(SND_LATCH, -4.0)


func _set_bolt(on: bool) -> void :
	if bolt == on:
		return
	bolt = on
	_sound(SND_LOCK, -5.0)
	_mod_event("lock" if on else "unlock", null)


func _mod_event(action: String, by: Node) -> void :
	if not _replica and ModScripts.wants("door"):
		ModScripts.emit("door", {"door": get_instance_id(), "action": action, "by": ModApi.id_of(by), "locked": locked()})


func _rattle() -> void :
	if _rattle_t >= 0.0:
		return
	_rattle_t = 0.0
	_sound(SND_RATTLE, -4.0)


func _sound(id: String, db: float, reach =  "handling") -> void :
	var at =  latch_point()
	Sfx.play_point(self, at, id, db, reach)
	NetItems.sound(self, at, id, db, reach)


func _lever_down() -> bool:
	return _press_t > 0.0


func _physics_process(dt: float) -> void :
	var want =  1.0 if _lever_down() else 0.0
	if _rattle_t >= 0.0:
		_rattle_t += dt
		want = RATTLE_DEPTH * absf(sin(_rattle_t / RATTLE * TAU))
		if _rattle_t >= RATTLE:
			_rattle_t = -1.0
	if _replica:
		want = float(_net_lever) / 255.0
		lever = want
	else:
		lever = move_toward(lever, want, dt / (LEVER_DOWN if want > lever else LEVER_UP))
		_press_t = maxf(0.0, _press_t - dt)
		_blows()
	_lever_node.rotation = Vector3(0.0, 0.0, _turn * LEVER_TURN * lever)
	var tw =  1.0 if (bolt and not strike_broken) else 0.0
	thumb = move_toward(thumb, tw, dt / THUMB_TIME)
	if _thumb_node != null:
		_thumb_node.rotation = Vector3(0.0, 0.0, PI * 0.5 * thumb)
	for i in _knuckles.size():
		_knuckles[i].visible = hinges[i]


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void :
	if _replica or freeze:
		return
	var dt =  state.step
	if hung():
		_hinge_forces(state, dt)


func _hinge_forces(state: PhysicsDirectBodyState3D, dt: float) -> void :
	var a =  axis()
	var th =  angle()
	var w =  state.angular_velocity.dot(a)
	var tau =  0.0
	if absf(w) > 0.0001:
		tau -= signf(w) * minf(HINGE_FRICTION, _inertia * absf(w) / dt)
		tau -= signf(w) * _air * w * w
	var retracted =  lever >= LEVER_FREE
	var arrived =  _was_angle > LATCH_SNAP and th <= LATCH_SNAP
	var arrival =  maxf(0.0, - _was_w)
	var landing =  w < 0.0 and th > LATCH_SNAP and th + w * dt <= 0.0
	if not latched and not strike_broken and not retracted:
		if landing:
			_latch( - w)
		elif th < LATCH_REACH / size.x and th > LATCH_SNAP:
			tau += LATCH_SPRING * size.x
		elif th <= LATCH_SNAP:
			_latch(arrival if arrived else 0.0)
	elif arrived and not latched and arrival * size.x > SLAM_SPEED:
		_sound(SND_SLAM, linear_to_db(clampf(arrival * size.x / (SLAM_SPEED * 2.5), 0.3, 1.0)) + 2.0, "hit")
	if th > OPEN_MAX - STOP_ZONE and w < 0.0 and _hand.is_empty():
		tau -= _inertia * w * STOP_DAMP
	if not _hand.is_empty():
		tau += _drive(th, w, dt)
	_was_angle = th
	_was_w = w
	if tau != 0.0:
		state.apply_torque(a * tau)


func _drive(th: float, w: float, dt: float) -> float:
	if bool(_hand.get("held", false)):
		var by: Variant = _hand.get("by")
		if by == null or not is_instance_valid(by)\
		or Time.get_ticks_msec() / 1000.0 - float(_hand.get("seen", 0.0)) > HAND_SEEN:
			if bool(_hand.lever):
				_press_t = 0.0
			_hand = {}
			return 0.0
		if bool(_hand.get("paused", false)):
			return 0.0
	_hand.t = float(_hand.t) + dt
	var goal =  float(_hand.goal)
	if bool(_hand.lever):
		if lever < LEVER_FREE:
			return 0.0
		if latched:
			_unlatch()
		if th > HAND_LEVER_OFF:
			_hand.lever = false
			_press_t = 0.0
		else:
			_press_t = maxf(_press_t, 0.05)
	if latched and goal > 0.0:
		_hand = {}
		return 0.0
	var room =  _hand_room(th, goal)
	var err =  room - th
	var shut =  goal < 0.0 and th <= LATCH_SNAP and (latched or strike_broken or lever >= LEVER_FREE)
	var still =  bool(_hand.get("still", false)) or bool(_hand.get("follow", false))
	if not still and (shut or (room == goal and absf(err) < HAND_DONE and absf(w) < 0.3) or float(_hand.t) > HAND_GIVE_UP):
		_hand = {}
		return 0.0
	var top =  float(_hand.get("speed", HAND_SPEED))
	var want_w =  clampf(err / HAND_TAU, - top, top)
	var cap =  HAND_PUSH * _pivot.x
	if bool(_hand.get("follow", false)):
		want_w = clampf(float(_hand.get("ff", 0.0)) + err / FOLLOW_TAU, - FOLLOW_MAX, FOLLOW_MAX)
		cap = BODY_PUSH * _pivot.x
	return clampf(_inertia * (want_w - w) / dt, - cap, cap)


func _blows() -> void :
	if _near == null:
		return
	if latched and not strike_broken:
		var n =  inward()
		var inv =  global_transform.affine_inverse()
		for id in _vel:
			var rb =  instance_from_id(id) as RigidBody3D
			if rb == null or not is_instance_valid(rb) or rb.freeze:
				continue
			var lp =  inv * rb.global_position
			if lp.x < - BLOW_EDGE or lp.x > size.x + BLOW_EDGE or lp.y < - BLOW_EDGE or lp.y > size.y + BLOW_EDGE or absf(lp.z + size.z * 0.5) > BLOW_NEAR:
				continue
			var v0 =  _vel[id] as Vector3
			var toward =  v0.dot(n) * signf( - (lp.z + size.z * 0.5))
			if toward <= 0.0:
				continue
			var j =  n * ((v0 - rb.linear_velocity) * rb.mass).dot(n)
			if j.length_squared() < 1.0:
				continue
			_blow(global_transform * Vector3(clampf(lp.x, 0.0, size.x), clampf(lp.y, 0.0, size.y), - size.z * 0.5), j)
	_vel.clear()
	for b in _near.get_overlapping_bodies():
		var rb =  b as RigidBody3D
		if rb != null and rb != self and not rb.freeze:
			_vel[rb.get_instance_id()] = rb.linear_velocity


func _blow(at: Vector3, j: Vector3) -> void :
	if not latched or strike_broken:
		return
	var torque =  (at - hinge_point()).cross(j).dot(axis())
	if torque <= 0.0:
		return
	var load =  torque / maxf(size.x, 0.1)
	var cap =  BLOW_LOCKED if locked() else BLOW_LATCH
	if load < cap * BLOW_FLOOR:
		return
	_blow_dmg += pow(load / cap, 2.0)
	if _blow_dmg >= 1.0:
		_break_strike(at, j.normalized())


func take_hit(point: Vector3, dir: Vector3, impulse: float) -> void :
	if _replica:
		return
	_blow(point, dir * impulse)
	apply_impulse(dir * impulse, point - global_position)


func take_round(point: Vector3, dir: Vector3, impulse: float) -> void :
	if _replica:
		return
	_ballistic(point, dir, impulse)
	apply_impulse(dir * impulse, point - global_position)


func _ballistic(point: Vector3, dir: Vector3, impulse: float) -> void :
	var lp =  global_transform.affine_inverse() * point
	if not strike_broken and hung():
		var bx =  clampf(lp.x, _pivot.x, size.x)
		var by =  clampf(lp.y, _pivot.y - 0.05, _pivot.y + BOLT_RISE + 0.05)
		var d =  Vector2(lp.x - bx, lp.y - by).length()
		if d < LOCK_ZONE:
			_strike_dmg += impulse * (1.0 - d / LOCK_ZONE)
			if _strike_dmg >= STRIKE_HP:
				_break_strike(point, dir)
	for i in hinges.size():
		if not hinges[i]:
			continue
		var d =  Vector2(lp.x, lp.y - _hinge_y[i]).length()
		if d < HINGE_ZONE:
			_hinge_dmg[i] += impulse * (1.0 - d / HINGE_ZONE)
			if _hinge_dmg[i] >= HINGE_HP:
				_break_hinge(i)


func centre() -> Vector3:
	return global_transform * (size * Vector3(0.5, 0.5, -0.5))


func take_explosion(ex: Explosion) -> void :
	if _replica or not ex.claim(self):
		return
	var mid =  centre()
	var reach =  ex.falloff(mid)
	if reach <= 0.0:
		return
	var face =  _facing(ex, mid)
	var j =  ex.prop_velocity(mid, face.k) * mass
	if latched and not strike_broken:
		_blow(face.point, j)
	for i in hinges.size():
		if hinges[i]:
			var f =  ex.falloff(global_transform * Vector3(0.0, _hinge_y[i], 0.0)) / reach
			if j.length() / float(HINGE_COUNT) * f >= HINGE_BLOW:
				_break_hinge(i, false)
	_hang_after()
	apply_impulse(j, (face.point as Vector3) - global_position)


func _facing(ex: Explosion, mid: Vector3) -> Dictionary:
	var q =  PhysicsRayQueryParameters3D.create(ex.core(), mid)
	var skip: Array[RID] = []
	for k in Explosion.MAX_SEE_THROUGH:
		q.exclude = skip
		var hit =  get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return {"k": 1.0, "point": mid}
		if hit.collider == self:
			return {"k": 1.0, "point": hit.position}
		if not Explosion._is_loose(hit.collider):
			return {"k": ex.def.cover_factor, "point": mid}
		skip.append(hit.rid)
	return {"k": 1.0, "point": mid}


func _break_strike(at: Vector3, dir: Vector3) -> void :
	if strike_broken:
		return
	strike_broken = true
	latched = false
	_limits()
	_sound(SND_BREAK, 4.0, "hit")
	_sound(SND_SLAM, 2.0, "hit")
	_splinters(at, dir)


func _splinters(at: Vector3, dir: Vector3) -> void :
	if not is_inside_tree():
		return
	var fx =  WeaponFX.of(self)
	var p =  latch_point()
	var n =  - inward()
	for k in 3:
		var off =  global_basis.y * randf_range(-0.12, 0.2)
		fx.impact(p + off, n, dir if dir.length_squared() > 0.0 else inward(), "wood", 0.8, self, 1.0, false, true)


func _break_hinge(i: int, rehang =  true) -> void :
	if not hinges[i]:
		return
	hinges[i] = false
	_sound(SND_HINGE, -2.0, "hit")
	if intact() < 2 and latched:
		latched = false
	if rehang:
		_hang_after()


func _hang_after() -> void :
	var left =  intact()
	if (left >= 2 and _joint is HingeJoint3D) or (left == 1 and _joint is PinJoint3D):
		_limits()
		return
	_hang()


func restore(_xf: Transform3D) -> void :
	_drop_joint()
	latched = true
	bolt = start_bolt
	strike_broken = false
	for i in hinges.size():
		hinges[i] = true
		_hinge_dmg[i] = 0.0
	_strike_dmg = 0.0
	_blow_dmg = 0.0
	_hand = {}
	_npc_no.clear()
	_press_t = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = _closed
	_was_angle = 0.0
	call_deferred("_hang")


func net_bits() -> int:
	var b =  0
	if latched:
		b |= B_LATCHED
	if bolt:
		b |= B_BOLT
	if strike_broken:
		b |= B_STRIKE
	for i in hinges.size():
		if hinges[i]:
			b |= B_HINGE << i
	return b


func net_lever() -> int:
	return clampi(roundi(lever * 255.0), 0, 255)


func net_apply(bits: int, lever_byte: int) -> void :
	var broke =  bits & B_STRIKE != 0 and not strike_broken
	latched = bits & B_LATCHED != 0
	bolt = bits & B_BOLT != 0
	strike_broken = bits & B_STRIKE != 0
	for i in hinges.size():
		hinges[i] = bits & (B_HINGE << i) != 0
	_net_lever = lever_byte
	if broke and not Net.catching_up():
		_splinters(latch_point(), inward())
