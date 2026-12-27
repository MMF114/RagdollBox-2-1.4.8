class_name HeldWeapon
extends Node

const PROXY_MASS =  0.15
const PROXY_MASK =  1
const PROXY_FRICTION =  0.8
const SEPARATE_EVERY =  3
const MIN_BOX =  0.02
const TRAIL_GAP =  1.0 / 60.0
const DROP_SPEED_MAX =  30.0
const DROP_SPIN_MAX =  25.0

static var physical =  true

var player: Player
var item: FPItem
var proxy: RigidBody3D
var _joint: Generic6DOFJoint3D
var _ignored: Array[RID] = []
var _keep: Array[RID] = []
var _tick =  0
var _proxy_due =  false
var _trail_of: FPItem
var _trail: Array = []


func _init(p: Player) -> void :
	player = p
	name = "HeldWeapon"
	process_priority = 10


static func hand_part() -> String:
	return ArmIK.CHAINS[0].part


static func fore_part() -> String:
	return str(DollRig.PARENT.get(hand_part(), ""))


static func socket_of(part_xf: Transform3D) -> Transform3D:
	return Transform3D(part_xf.basis.orthonormalized() * ArmIK.BOX_FROM_SOCKET.inverse(), part_xf.origin)


func active() -> bool:
	return item != null


func holds(w: FPItem) -> bool:
	return item != null and item == w


func can_take(w: FPItem) -> bool:
	if w == null or not is_instance_valid(w) or w != player.weapon or not Inventory.droppable(w):
		return false
	if player.ragdoll == null or not player.ragdoll.bodies.has(hand_part()) or not player.trigger_hand():
		return false
	return w.in_hand() and not player.toss.holding()


func take(w: FPItem) -> bool:
	if item != null:
		return item == w
	if not can_take(w):
		return false
	item = w
	w.hold_down()
	_proxy_due = true
	return true


func end(rehold: bool) -> void :
	_proxy_due = false
	_free_proxy()
	if item != null and is_instance_valid(item):
		item.end_held_down(rehold)
	item = null


func _process(_dt: float) -> void :
	if item != null:
		if not is_instance_valid(item) or not item.held_down or item != player.weapon:
			end(false)
		else:
			item.update_held_down(socket_of(player.ragdoll.part_transform(hand_part())) * item.hand_seat())
	_sample()


func _sample() -> void :
	var w =  _gripped() if player.ragdoll != null else null
	if w != _trail_of:
		_trail_of = w
		_trail.clear()
	if w == null:
		return
	var t =  Time.get_ticks_usec() / 1000000.0
	if not _trail.is_empty() and t - float(_trail.back()[0]) < TRAIL_GAP:
		return
	_trail.append([t, w.global_transform])
	if _trail.size() > 2:
		_trail.pop_front()


func _motion(w: FPItem) -> Array:
	if w != _trail_of or _trail.size() < 2:
		return [player.velocity, Vector3.ZERO]
	var a: Array = _trail[0]
	var b: Array = _trail[1]
	var dt =  float(b[0]) - float(a[0])
	if dt < 0.0001:
		return [player.velocity, Vector3.ZERO]
	var xa: Transform3D = a[1]
	var xb: Transform3D = b[1]
	var v =  (xb.origin - xa.origin) / dt
	var dq =  Quaternion(xb.basis.orthonormalized()) * Quaternion(xa.basis.orthonormalized()).inverse()
	if dq.w < 0.0:
		dq = - dq
	var spin =  Vector3.ZERO
	var angle =  dq.get_angle()
	if angle > 1e-05:
		spin = dq.get_axis().normalized() * (angle / dt)
	return [v.limit_length(DROP_SPEED_MAX), spin.limit_length(DROP_SPIN_MAX)]


func _physics_process(_dt: float) -> void :
	if _proxy_due and item != null and is_instance_valid(item):
		_proxy_due = false
		_make_proxy()
	if proxy != null:
		_tick_proxy()
	if not _authority():
		return
	var w =  _gripped()
	if w == null:
		return
	if _lets_go(w):
		let_go(w)


func _authority() -> bool:
	return player != null and player.ragdoll != null and player.ragdoll_ctrl != null and not player.net_body()\
	and (player.role != Player.Role.PUPPET)


func _gripped() -> FPItem:
	if item != null and is_instance_valid(item):
		return item
	var w =  player.weapon
	if w == null or not Inventory.droppable(w) or not w.in_hand() or player.toss.holding():
		return null
	return w


func _lets_go(_w: FPItem) -> bool:
	if FpsRules.on:
		return false
	if not player.trigger_hand():
		return true
	var ctrl =  player.ragdoll_ctrl
	if ctrl.unconscious():
		return true
	if ctrl.dead and ctrl.gave_out(hand_part()) and ctrl.gave_out(fore_part()):
		return true
	var limbs =  player.ragdoll.limbs
	if limbs == null:
		return false
	for part in [hand_part(), fore_part()]:
		if limbs.stage_of(part) >= DollLimbs.Stage.DESTROYED:
			return true
	return false


func on_limbs_changed() -> bool:
	var w =  _gripped()
	if w == null or player.trigger_hand() or FpsRules.on:
		return false
	if _authority():
		let_go(w)
	return true


func let_go(w: FPItem, push =  Vector3.ZERO) -> DroppedWeapon:
	if w == null or not is_instance_valid(w) or player.weapons.find(w) < 0:
		return null
	var at =  w.global_transform
	var m =  _motion(w)
	var v: Vector3 = m[0] + push
	var spin: Vector3 = m[1]
	if push != Vector3.ZERO:
		spin += push.cross(Vector3.UP).normalized() * push.length() * 3.0
	if item == w:
		end(false)
	if player.toss.holds(w):
		player.toss.stop(player)
	return player.toss_released(w, at, v.limit_length(DROP_SPEED_MAX), spin.limit_length(DROP_SPIN_MAX), true)


func _make_proxy() -> void :
	if player.net_body() or not physical:
		return
	var hand =  player.ragdoll.body(hand_part())
	if hand == null or not is_instance_valid(hand):
		return
	var box =  _box_of(item)
	if not box.has_volume():
		return
	proxy = RigidBody3D.new()
	proxy.name = "HeldProxy"
	proxy.top_level = true
	proxy.mass = PROXY_MASS
	proxy.collision_layer = 0
	proxy.collision_mask = PROXY_MASK
	proxy.continuous_cd = GameSettings.physics_ccd
	proxy.add_to_group(GameSettings.CCD_GROUP)
	var mat =  PhysicsMaterial.new()
	mat.friction = PROXY_FRICTION
	mat.bounce = 0.0
	proxy.physics_material_override = mat
	var shape =  CollisionShape3D.new()
	var bs =  BoxShape3D.new()
	bs.size = box.size.max(Vector3.ONE * MIN_BOX)
	shape.shape = bs
	shape.position = box.get_center()
	proxy.add_child(shape)
	add_child(proxy)
	var socket =  socket_of(hand.global_transform)
	proxy.global_transform = socket * item.hand_seat()
	proxy.linear_velocity = hand.linear_velocity + hand.angular_velocity.cross(proxy.global_position - hand.global_position)
	proxy.angular_velocity = hand.angular_velocity
	_ignored.clear()
	_keep.clear()
	for rid in player.self_rids():
		PhysicsServer3D.body_add_collision_exception(proxy.get_rid(), rid)
		_ignored.append(rid)
	_keep.append(player.get_rid())
	_keep.append(hand.get_rid())
	var fore =  player.ragdoll.body(fore_part())
	if fore != null:
		_keep.append(fore.get_rid())
	_joint = Generic6DOFJoint3D.new()
	_joint.name = "HeldJoint"
	add_child(_joint)
	_joint.top_level = true
	_joint.global_transform = socket
	_joint.node_a = _joint.get_path_to(hand)
	_joint.node_b = _joint.get_path_to(proxy)
	_tick = 0


func _free_proxy() -> void :
	if _joint != null and is_instance_valid(_joint):
		_joint.queue_free()
	_joint = null
	if proxy != null and is_instance_valid(proxy):
		proxy.queue_free()
	proxy = null
	_ignored.clear()
	_keep.clear()


func _tick_proxy() -> void :
	if not is_instance_valid(proxy):
		proxy = null
		return
	var dynamic =  player.ragdoll.is_dynamic(hand_part())
	proxy.collision_mask = PROXY_MASK if dynamic else 0
	_tick += 1
	if not dynamic or _tick % SEPARATE_EVERY != 0 or _ignored.size() <= _keep.size():
		return
	var touching =  {}
	var space =  proxy.get_world_3d().direct_space_state
	for c in proxy.get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var q =  PhysicsShapeQueryParameters3D.new()
		q.shape = cs.shape
		q.transform = cs.global_transform
		q.collision_mask = 4294967295
		q.collide_with_areas = false
		for hit in space.intersect_shape(q, 32):
			touching[hit.rid] = true
	for i in range(_ignored.size() - 1, -1, -1):
		var rid =  _ignored[i]
		if _keep.has(rid):
			continue
		if not rid.is_valid():
			_ignored.remove_at(i)
			continue
		if touching.has(rid):
			continue
		PhysicsServer3D.body_remove_collision_exception(proxy.get_rid(), rid)
		_ignored.remove_at(i)


static func _box_of(w: FPItem) -> AABB:
	var model: Node3D = w.weapon if w.weapon != null else w
	var top_inv =  w.global_transform.affine_inverse()
	var box =  AABB()
	var first =  true
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b =  (top_inv * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
