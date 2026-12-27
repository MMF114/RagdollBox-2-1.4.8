class_name Pickup
extends RefCounted

enum {IDLE, WALK, DOWN, GRASP, RISE, GIVE}

const DOWN_TIME =  Vector2(0.26, 0.56)
const GRASP_TIME =  0.1
const RISE_TIME =  Vector2(0.34, 0.62)
const WAIT_NEW =  1.2
const HAND_LIMIT =  3.0
const HAND_IDLE =  1.2
const LET_GO_ONE =  0.22
const LET_GO_TWO =  0.6
const SHOULDER_STAND =  1.4
const SHOULDER_LOW =  0.95
const NEAR_REACH =  0.52
const FULL_BEND =  0.85
const WALK_FLOOR =  0.46
const WALK_HIGH =  0.55
const WALK_SPEED =  1.7
const WALK_GAIN =  4.0
const WALK_MAX =  1.2
const WALK_SLACK =  0.06
const BLOCK_WINDOW =  0.14
const BLOCK_GAIN =  0.04
const SETTLE_REACH =  1.0
const PULL_TIME =  0.16
const AGAINST =  -0.35
const LEAVE =  0.55
const SLOW =  0.3
const ARM =  1
const WRIST =  0.068
const PALM =  0.034
const KNUCKLE =  0.02
const FIND =  0.45
const HEAD_RADIUS =  0.13
const HEAD_AHEAD =  0.6
const HEAD_DOWN =  0.35
const HEAD_LOW =  0.6
const EYE_STAND =  1.58
const EYE_LOW =  1.1
const PRESENT =  Vector3(-0.16, -0.3, 0.36)
const POUCH =  Vector3(0.1, -0.5, 0.06)
const CHEST =  Vector3(-0.17, -0.1, 0.2)
const VIA =  Vector3(-0.1, -0.5, 0.42)
const GUN_AIM =  Vector3(-0.35, 0.3, 1.0)
const STILL_TAU =  0.12
const UNBEND =  0.5
const VIEW_KEEP =  deg_to_rad(13.0)
const VIEW_MAX =  deg_to_rad(38.0)
const VIEW_YAW =  deg_to_rad(45.0)
const VIEW_TAU =  0.09
const MOVING =  0.6
const PARK_TIME =  0.28

var player: Player
var node: Node3D
var at =  Vector3.ZERO

var _phase =  IDLE
var _t =  0.0
var _walk_t =  0.0
var _down_len =  0.4
var _rise_len =  0.5
var _auth =  false
var _fire =  Callable()
var _fired =  false
var _took =  false
var _hand_in_node =  Transform3D.IDENTITY
var _last =  Transform3D.IDENTITY
var _from =  Transform3D.IDENTITY
var _rel =  Transform3D.IDENTITY
var _rel_to =  Transform3D.IDENTITY
var _socket_in_body =  Transform3D.IDENTITY
var _ghost: Node3D
var _known: Array[FPItem] = []
var _item: FPItem
var _weapon_id =  ""
var _two_handed =  false
var _wear =  false
var _hidden_node =  false
var _bend =  0.0
var _limit =  1.0
var _skel: Skeleton3D
var _bend0 =  1.0
var _against =  false
var _gap_was =  INF
var _gap_t =  0.0
var _pull =  Vector3.ZERO
var _pull_t =  0.0
var _view =  0.0
var _still =  1.0
var _parked =  false
var _park_at =  0.0
var _park_rot =  Basis.IDENTITY


static func _mj(u: float) -> float:
	var x =  clampf(u, 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


func _init(owner_player: Player) -> void :
	player = owner_player


func active() -> bool:
	return _phase != IDLE


func bend_k() -> float:
	return _bend


static func node_at(p: Player, spot: Vector3) -> Node3D:
	if p == null or not p.is_inside_tree():
		return null
	var q =  PhysicsShapeQueryParameters3D.new()
	var s =  SphereShape3D.new()
	s.radius = FIND
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, spot)
	q.collision_mask = 4294967295
	var best: Node3D = null
	var best_d =  INF
	for hit in p.get_world_3d().direct_space_state.intersect_shape(q, 24):
		var c =  hit.collider as Node3D
		if c == null or not c.has_meta("pickup"):
			continue
		var d =  c.global_position.distance_to(spot)
		if d < best_d:
			best_d = d
			best = c
	return best


static func has_room(p: Player, n: Node3D) -> bool:
	if n is DroppedWeapon:
		return p.kit_ctrl.room()
	if n is PropItem:
		return not p.item_full((n as PropItem).kind) and (p.find_item(Inventory.item_of((n as PropItem).kind)) != null or p.kit_ctrl.room())
	if n is PropHeadLamp:
		return not HeadLamp.worn(p.ragdoll)
	if n is PropAmmo:
		return PropAmmo.room_for(p, n)
	return true


func can_play(n: Node3D) -> bool:
	var p =  player
	if n == null or not is_instance_valid(n) or not n.has_meta("pickup") or p.avatar == null or p.avatar.pickup_pose == null:
		return false
	if not HandReach.can_play(p) or not has_room(p, n):
		return false
	return p.prone == Player.Prone.NONE and p.seat == null and not p.flying and not p.swimming and not p.sliding\
	and not p.dance.active() and not p.climb_ctrl.active() and not p.is_down()


func begin(n: Node3D, spot: Vector3, fire: Callable) -> bool:
	if not can_play(n):
		return false
	if active():
		if n == node and _phase != RISE and _phase != GIVE:
			return true
		_hand_over()
	node = n
	at = spot
	_fire = fire
	_auth = fire.is_valid()
	_fired = false
	_took = false
	_parked = false
	_item = null
	_hidden_node = false
	_wear = n is PropArmor or n is PropHeadLamp
	_weapon_id = (n as DroppedWeapon).weapon_id if n is DroppedWeapon else ""
	_two_handed = false
	_known.clear()
	_known.append_array(player.weapons)
	_plan()
	_make_ghost()
	_hook()
	_phase = WALK
	_walk_t = 0.0
	_t = 0.0
	_bend0 = _bend
	_against = false
	_gap_was = INF
	_gap_t = 0.0
	_pull = Vector3.ZERO
	if _gap() <= WALK_SLACK:
		_start_down()
	return true


func _hand_over() -> void :
	if player.reach.gripping():
		player.reach.let_go(true)
	_drop_ghost()
	_release_item()
	if _hidden_node and is_instance_valid(node) and not node.is_queued_for_deletion() and not _took:
		node.visible = true
	_hidden_node = false


func cancel() -> void :
	if _phase == IDLE or (_phase == RISE and not _took):
		return
	if _bend < 0.02:
		stop()
		return
	_hand_over()
	_from = _body().affine_inverse() * _last
	_took = false
	_bend0 = _bend
	_phase = RISE
	_t = 0.0
	if player.reach.gripping():
		player.reach.let_go(true)


func stop() -> void :
	if _phase == IDLE:
		return
	_phase = IDLE
	if player.reach.gripping():
		player.reach.let_go(true)
	_drop_ghost()
	_release_item()
	if _hidden_node and is_instance_valid(node) and not node.is_queued_for_deletion():
		node.visible = true
	_hidden_node = false
	node = null
	_bend = 0.0
	_unhook()
	var pose =  _pose()
	if pose != null:
		pose.end()


func _pose() -> PickupPose:
	return player.avatar.pickup_pose if player.avatar != null else null


func _hook() -> void :
	var sk =  player.avatar.skeleton
	if sk == _skel:
		return
	_unhook()
	_skel = sk
	if _skel != null:
		_skel.skeleton_updated.connect(_on_posed)


func _unhook() -> void :
	if _skel != null and is_instance_valid(_skel) and _skel.skeleton_updated.is_connected(_on_posed):
		_skel.skeleton_updated.disconnect(_on_posed)
	_skel = null


func _on_posed() -> void :
	if _phase == IDLE or _skel == null or player.avatar == null:
		return
	var ik: SkeletonModifier3D = player.avatar.arm_ik
	if ik == null:
		return
	var s: Transform3D = ik.animated_socket(ARM)
	_socket_in_body = player.avatar.global_transform.affine_inverse() * s
	if _ghost != null and _ghost.visible:
		_ghost.global_transform = _pulled(s * _rel_now())


func item_xf() -> Transform3D:
	return _pulled(player.avatar.global_transform * _socket_in_body * _rel_now())


func _pulled(x: Transform3D) -> Transform3D:
	if _pull_t < PULL_TIME and _pull != Vector3.ZERO:
		x.origin += _body().basis * _pull * (1.0 - _mj(_pull_t / PULL_TIME))
	return x


func _rel_now() -> Transform3D:
	match _phase:
		RISE:
			return _rel.interpolate_with(_rel_to, _mj(_t / _rise_len))
		GIVE:
			return _rel_to
	return _rel


func _feet() -> Vector3:
	return player.global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)


func _forward() -> Vector3:
	return Vector3( - sin(player.yaw), 0.0, - cos(player.yaw))


func _left() -> Vector3:
	var f =  _forward()
	return Vector3(f.z, 0.0, - f.x)


func _body() -> Transform3D:
	var f =  _forward()
	return Transform3D(Basis(_left(), Vector3.UP, f), _feet())


func _shoulder() -> Vector3:
	var y =  SHOULDER_LOW if player.crouching else SHOULDER_STAND
	return _feet() + Vector3.UP * y + _left() * 0.19


func _grip_now() -> Transform3D:
	if is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion():
		_last = node.global_transform * _hand_in_node
	return _last


func _plan() -> void :
	var spot =  at
	var top =  at
	var box =  _box_of(node)
	if box.has_volume():
		var inv =  node.global_transform.affine_inverse()
		var want =  inv * at
		var mid =  box.get_center()
		var grab =  _hold_point(box)
		want = grab if grab != Vector3.INF else want.lerp(mid, 0.6)
		want = want.clamp(box.position, box.end)
		spot = node.global_transform * want
		var up =  (inv.basis * Vector3.UP).normalized()
		top = spot + Vector3.UP * _exit(box, want, up)
	var s =  _shoulder()
	var dir =  top - s
	var fwd =  Vector3(dir.x, 0.0, dir.z)
	fwd = fwd.normalized() if fwd.length() > 0.05 else _forward()
	var fingers =  (dir.normalized() + fwd * 0.55).normalized()
	var back =  Vector3.UP - fingers * fingers.y
	back = back.normalized() if back.length_squared() > 0.0001 else fwd
	var z =  - fingers
	var basis =  Basis(back.cross(z), back, z).orthonormalized()
	var grip =  Transform3D(basis, top + back * PALM - fingers * KNUCKLE)
	_hand_in_node = node.global_transform.affine_inverse() * grip
	_last = grip
	_rel = grip.affine_inverse() * node.global_transform
	_rel_to = _rel
	_two_handed = false
	if _weapon_id != "":
		var def =  WeaponDef.load_weapon(_weapon_id)
		if def != null:
			_two_handed = bool(def.sidecar.get("hold", {}).get("two_handed", false))
	var need =  clampf((s.distance_to(top) - NEAR_REACH) / FULL_BEND, 0.0, 1.0)
	_down_len = lerpf(DOWN_TIME.x, DOWN_TIME.y, need)
	_rise_len = lerpf(RISE_TIME.x, RISE_TIME.y, need)


func _hold_point(box: AABB) -> Vector3:
	if _weapon_id == "":
		return Vector3.INF
	var def =  WeaponDef.load_weapon(_weapon_id)
	if def == null or not bool(def.sidecar.get("hold", {}).get("two_handed", false)) or not def.rest.has("IK_Hand_L"):
		return box.get_center()
	var p: Vector3 = (def.rest["weapon"].affine_inverse() * (def.rest["IK_Hand_L"] as Transform3D)).origin
	return p.lerp(box.get_center(), 0.35)


static func _exit(box: AABB, from: Vector3, dir: Vector3) -> float:
	var best =  INF
	for k in 3:
		if absf(dir[k]) < 1e-05:
			continue
		var edge =  box.end[k] if dir[k] > 0.0 else box.position[k]
		best = minf(best, maxf(0.0, (edge - from[k]) / dir[k]))
	return best if best < INF else 0.0


static func _box_of(n: Node3D) -> AABB:
	for c in n.get_children():
		var cs =  c as CollisionShape3D
		if cs != null and cs.shape is BoxShape3D and n is DroppedWeapon:
			var sz =  (cs.shape as BoxShape3D).size
			return AABB(cs.position - sz * 0.5, sz)
	var inv =  n.global_transform.affine_inverse()
	var box =  AABB()
	var first =  true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi =  m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b =  (inv * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _make_ghost() -> void :
	_drop_ghost()
	if not is_instance_valid(node):
		return
	var g =  Node3D.new()
	g.name = "PickupGhost"
	g.top_level = true
	var inv =  node.global_transform.affine_inverse()
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi =  m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var c =  MeshInstance3D.new()
		c.mesh = mi.mesh
		c.material_override = mi.material_override
		for k in mi.get_surface_override_material_count():
			c.set_surface_override_material(k, mi.get_surface_override_material(k))
		c.cast_shadow = mi.cast_shadow
		c.layers = mi.layers
		c.transform = inv * mi.global_transform
		g.add_child(c)
	g.visible = false
	player.add_child(g)
	_ghost = g


func _drop_ghost() -> void :
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null


func _head_room() -> float:
	var world =  player.get_world_3d()
	if world == null or player.camera == null:
		return 1.0
	var q =  PhysicsShapeQueryParameters3D.new()
	var s =  SphereShape3D.new()
	s.radius = HEAD_RADIUS
	q.shape = s
	q.collision_mask = 1
	var ex =  player.self_rids().duplicate()
	if node is CollisionObject3D:
		ex.append((node as CollisionObject3D).get_rid())
	q.exclude = ex
	q.transform = Transform3D(Basis.IDENTITY, _feet() + Vector3.UP * (EYE_LOW if player.crouching else EYE_STAND))
	var low =  clampf(1.0 - (_last.origin.y - _feet().y) / PickupPose.LOW_TOP, 0.0, 1.0)
	var mid =  _forward() * HEAD_AHEAD * 0.75 - Vector3.UP * HEAD_DOWN
	var first =  _sweep(q, mid)
	if first < 1.0 or low < 0.2:
		return clampf(first * (0.5 if low >= 0.2 else 1.0) + 0.1, 0.25, 1.0)
	q.transform.origin += mid
	return clampf(0.5 + 0.5 * _sweep(q, _forward() * HEAD_AHEAD * 0.15 - Vector3.UP * HEAD_LOW * low), 0.25, 1.0)


func _sweep(q: PhysicsShapeQueryParameters3D, motion: Vector3) -> float:
	var world =  player.get_world_3d()
	var ex: Array[RID] = []
	ex.assign(q.exclude)
	var s =  q.shape
	q.motion = motion
	for i in 4:
		var r =  world.direct_space_state.cast_motion(q)
		if r.size() < 2 or r[0] >= 1.0:
			return 1.0
		var hit_q =  PhysicsShapeQueryParameters3D.new()
		hit_q.shape = s
		hit_q.collision_mask = 1
		hit_q.exclude = ex
		hit_q.transform = Transform3D(Basis.IDENTITY, q.transform.origin + q.motion * r[1])
		var info =  world.direct_space_state.get_rest_info(hit_q)
		if info.is_empty() or WeaponObstruction.blocks(instance_from_id(int(info.collider_id))):
			return r[0]
		ex.append(info.rid)
		q.exclude = ex
	return 1.0


func _gap() -> float:
	var g =  _grip_now().origin
	var f =  _feet()
	var low =  clampf(1.0 - (g.y - f.y) / PickupPose.LOW_TOP, 0.0, 1.0)
	var want =  lerpf(WALK_HIGH, WALK_FLOOR, low)
	return Vector2(g.x - f.x, g.z - f.z).length() - want


func steer(want: Vector3) -> Vector3:
	if _phase != WALK and _phase != DOWN:
		return want
	var g =  _last
	var f =  _feet()
	var to =  Vector3(g.origin.x - f.x, 0.0, g.origin.z - f.z)
	var d =  to.length()
	if d < 0.05:
		return want
	to /= d
	if want.length() > 0.4 and want.normalized().dot(to) < AGAINST:
		_against = true
		return want
	_against = false
	var gap =  _gap()
	if gap <= WALK_SLACK:
		return want * SLOW if _phase == DOWN else want
	return to * clampf(gap * WALK_GAIN, 0.5, WALK_SPEED)


func view_pitch() -> float:
	return _view


func _tick_view(dt: float) -> void :
	var want =  0.0
	if (_phase == DOWN or _phase == GRASP) and player.camera != null:
		var to =  _last.origin - player.camera.global_position
		var flat =  Vector2(to.x, to.z).length()
		if flat > 0.05:
			var off =  absf(angle_difference(player.yaw, atan2( - to.x, - to.z)))
			var down =  atan2(to.y, flat) + VIEW_KEEP
			if off < VIEW_YAW and down < player.pitch:
				want = maxf(down - player.pitch, - VIEW_MAX) * smoothstep(0.0, 0.5, _bend)
	_view = lerpf(_view, want, 1.0 - exp( - dt / VIEW_TAU))
	if absf(_view) < 0.0001:
		_view = 0.0


func slow() -> float:
	return lerpf(1.0, SLOW, _bend)


func _start_down() -> void :
	_phase = DOWN
	_t = 0.0
	_plan()
	_limit = _head_room()
	_bend0 = _bend
	if _bend <= 0.0:
		_still = 1.0
	var pose =  _pose()
	if pose != null and _bend <= 0.0:
		pose.begin()
	if player.reach.hold(player, _hand_goal, ARM, _down_len, false) < 0.0:
		stop()


func _hand_goal() -> Transform3D:
	match _phase:
		WALK, DOWN, GRASP:
			return _grip_now() if not _took else _body() * _from
		RISE:
			return _rise_goal(_mj(_t / _rise_len))
		GIVE:
			var follow =  _give_follow()
			if _parked:
				var k =  _mj((_t - _park_at) / PARK_TIME)
				var to =  _holder_left()
				var from_q =  Quaternion((_body().basis * _park_rot).orthonormalized())
				var q =  from_q.slerp(Quaternion(to.basis), k)
				return Transform3D(Basis(q), follow.origin.lerp(to.origin, k))
			return follow
	return _last


func _give_follow() -> Transform3D:
	if _item != null and is_instance_valid(_item) and _item.visible and _item == player.weapon\
	and _item.equip_progress() > _item._grab_k():
		return _item.global_transform * _rel_to.affine_inverse()
	return _rise_goal(1.0)


func _rise_goal(k: float) -> Transform3D:
	var body =  _body()
	var sh =  _shoulder_now()
	var end =  _end_goal(body, sh)
	var start =  body * _from
	var via =  sh + body.basis * VIA
	via.y = maxf(via.y, start.origin.y + 0.1)
	var ctrl =  2.0 * via - 0.5 * (start.origin + end.origin)
	var p =  start.origin * (1.0 - k) * (1.0 - k) + ctrl * 2.0 * (1.0 - k) * k + end.origin * k * k
	var q =  start.basis.get_rotation_quaternion().slerp(end.basis.get_rotation_quaternion(), k)
	return Transform3D(Basis(q), p)


func _shoulder_now() -> Vector3:
	var ik: SkeletonModifier3D = player.avatar.arm_ik
	return ik.animated_shoulder(ARM) if ik != null else _shoulder()


func _end_goal(body: Transform3D, sh: Vector3) -> Transform3D:
	if _weapon_id != "":
		var hand =  sh + body.basis * PRESENT
		var z =  - (body.basis * GUN_AIM).normalized()
		var x =  Vector3.UP.cross(z).normalized()
		var gun =  Transform3D(Basis(x, z.cross(x), z), Vector3.ZERO)
		var s =  gun * _rel_to.affine_inverse()
		return Transform3D(s.basis.orthonormalized(), hand)
	var spot =  sh + body.basis * (CHEST if _wear else POUCH)
	var fingers =  (body.basis * (Vector3(-0.6, 0.35, -0.2) if _wear else Vector3(-0.25, -0.9, -0.25))).normalized()
	var back =  body.basis * (Vector3(0.0, 0.2, 1.0) if _wear else Vector3(1.0, 0.0, 0.2))
	back = (back - fingers * back.dot(fingers)).normalized()
	var fz =  - fingers
	return Transform3D(Basis(back.cross(fz), back, fz).orthonormalized(), spot)


func _contact() -> void :
	_phase = GRASP
	_t = 0.0
	var g =  _grip_now()
	if not HandReach.reaches(player, [ARM], g.origin):
		player.reach.let_go()
		_drop_ghost()
		_took = false
		_phase = RISE
		_t = 0.0
		_bend0 = 1.0
		return
	_from = _body().affine_inverse() * g
	if is_instance_valid(node):
		_rel = g.affine_inverse() * node.global_transform
	_rel_to = _rel
	if _weapon_id != "" and _two_handed:
		var def =  WeaponDef.load_weapon(_weapon_id)
		if def != null and def.rest.has("IK_Hand_L"):
			_rel_to = (def.rest["weapon"].affine_inverse() * (def.rest["IK_Hand_L"] as Transform3D)).affine_inverse()
			_rel_to.basis = _rel_to.basis.orthonormalized()
	elif _weapon_id != "":
		_rel_to = Transform3D(_rel.basis, _rel.origin)
	var was =  node
	if _auth and not _fired:
		_fired = true
		_fire.call()
		_took = not is_instance_valid(was) or was.is_queued_for_deletion() or not was.is_inside_tree()
		if _took:
			_adopt()
	elif not _auth:
		_took = is_instance_valid(was)
		if _took:
			_hidden_node = true
			was.visible = false
	if not _took:
		player.reach.let_go()
		_drop_ghost()
		_phase = RISE
		_t = 0.0
		_bend0 = 1.0
		return
	_pull_t = 0.0
	var real =  player.avatar.global_transform * _socket_in_body
	_pull = _body().basis.inverse() * (g.origin - real.origin)
	if _ghost != null:
		_ghost.visible = true
		_ghost.global_transform = g * _rel


func _adopt() -> void :
	if _item != null or _weapon_id == "" or not _took:
		return
	for w in player.weapons:
		if _known.has(w) or w.def == null or w.def.id != _weapon_id:
			continue
		var c =  _carry_of(w)
		if c == null:
			continue
		_item = w
		c.hand_off = item_xf
		w.draw_cap = 1.0 if _phase == GIVE else 0.0
		if w != player.weapon and w.is_inside_tree():
			w.global_transform = item_xf()
		if w.is_visible_in_tree():
			_drop_ghost()
		return


static func _carry_of(w: FPItem) -> WeaponCarry:
	if w is FPWeapon:
		return (w as FPWeapon).carry
	if w is FPMelee:
		return (w as FPMelee).carry
	return null


func _release_item() -> void :
	if _item != null and is_instance_valid(_item):
		var c =  _carry_of(_item)
		if c != null:
			c.hand_off = Callable()
		_item.draw_cap = 1.0
	_item = null


func _hard_lost() -> bool:
	var p =  player
	return p.is_down() or p.avatar == null or p.prone != Player.Prone.NONE or p.seat != null or p.flying or p.swimming\
	or p.sliding or p.dance.active() or p.climb_ctrl.active()


func _lost() -> bool:
	var p =  player
	if (_phase == DOWN or _phase == GRASP or (_phase == RISE and _took)) and not p.reach.gripping():
		return true
	if _phase == WALK or _phase == DOWN:
		if not is_instance_valid(node) or node.is_queued_for_deletion() or not node.is_inside_tree():
			return true
	return false


func _walked_off() -> bool:
	if _phase != WALK and _phase != DOWN:
		return false
	if _against and _gap() > LEAVE:
		return true
	return player.camera != null and player.camera.global_position.distance_to(_last.origin) > PlayerGrab.REACH + SETTLE_REACH


func _stuck(step: float) -> bool:
	_gap_t += step
	if _gap_t < BLOCK_WINDOW:
		return false
	_gap_t = 0.0
	var g =  _gap()
	var blocked =  _gap_was - g < BLOCK_GAIN
	_gap_was = g
	return blocked


func apply(dt: float) -> void :
	if _phase == IDLE:
		if _view != 0.0:
			_tick_view(dt)
		return
	_tick_view(dt)
	if _hard_lost():
		stop()
		return
	if _walked_off():
		cancel()
		if _phase == IDLE:
			return
	elif _lost():
		cancel()
		if _phase == IDLE:
			return
	var step =  dt * maxf(player.handling_rate(), 0.1)
	_pull_t += step
	_adopt()
	if _item != null and _ghost != null and is_instance_valid(_item) and _item.is_visible_in_tree():
		_drop_ghost()
	match _phase:
		WALK:
			_walk_t += step
			_grip_now()
			if _gap() <= WALK_SLACK or _walk_t >= WALK_MAX or (_stuck(step) and not _against):
				_start_down()
		DOWN:
			_t += step
			if _t >= _down_len and (_t >= _down_len + HandReach.REACH_WAIT or HandReach.reaches(player, [ARM], _grip_now().origin)):
				_contact()
		GRASP:
			_t += step
			if _t >= GRASP_TIME:
				_phase = RISE
				_t = 0.0
				_bend0 = 1.0
		RISE:
			_t += step
			if _t >= _rise_len:
				_after_rise()
		GIVE:
			_t += step
			_give()
	if _phase == IDLE:
		return
	_drive_pose(dt)


func _after_rise() -> void :
	if not _took:
		stop()
		return
	_phase = GIVE
	_t = 0.0
	if _item != null and is_instance_valid(_item):
		_item.draw_cap = 1.0
	if _weapon_id == "":
		_drop_ghost()
		player.reach.let_go()
		_finish()


func _give() -> void :
	if _item == null:
		if _t >= WAIT_NEW:
			player.reach.let_go()
			_finish()
		return
	if not is_instance_valid(_item) or not player.weapons.has(_item) or _t >= HAND_LIMIT:
		player.reach.let_go()
		_finish()
		return
	if _item != player.weapon:
		var next: int = player._switch_to
		if _t >= HAND_IDLE and (next < 0 or next >= player.weapons.size() or player.weapons[next] != _item):
			player.reach.let_go()
			_finish()
		return
	var k =  _item.equip_progress()
	var grab =  maxf(_item._grab_k(), 0.0)
	if k >= lerpf(grab, 1.0, LET_GO_TWO if _two_handed else LET_GO_ONE):
		if not _two_handed and k < 1.0 and _left_k() < 0.999:
			if not _parked:
				_parked = true
				_park_at = _t
				_park_rot = _body().basis.inverse() * _give_follow().basis.orthonormalized()
			return
		player.reach.let_go()
		_finish()


func _left_k() -> float:
	var ik: SkeletonModifier3D = player.avatar.arm_ik
	if ik == null:
		return 1.0
	return clampf(float(ik.arm_weight), 0.0, 1.0) * clampf(float(ik.arm_weights[ARM]), 0.0, 1.0)


func _holder_left() -> Transform3D:
	var ik: SkeletonModifier3D = player.avatar.arm_ik if player.avatar != null else null
	if ik == null:
		return _last
	var x: Transform3D = ik.hand_sockets[ARM]
	return Transform3D(x.basis.orthonormalized(), x.origin)


func _finish() -> void :
	_drop_ghost()
	if _hidden_node and is_instance_valid(node) and not node.is_queued_for_deletion() and _item == null and not _auth:
		node.visible = true
	_hidden_node = false
	_phase = IDLE
	_bend = 0.0
	_unhook()
	var pose =  _pose()
	if pose != null:
		pose.end()
	var it =  _item
	_item = null
	if it != null and is_instance_valid(it):
		it.draw_cap = 1.0
		var c =  _carry_of(it)
		if c != null:
			c.hand_off = Callable()
	node = null


func _drive_pose(dt: float) -> void :
	var pose =  _pose()
	if pose == null:
		return
	var w =  0.0
	match _phase:
		WALK:
			w = _bend0 * (1.0 - _mj(_walk_t / UNBEND))
		DOWN:
			w = lerpf(_bend0, 1.0, _mj(_t / _down_len))
		GRASP:
			w = 1.0
		RISE:
			w = _bend0 * (1.0 - _mj(_t / _rise_len))
	_bend = w
	if w <= 0.0:
		pose.weight = 0.0
		pose.active = false
		return
	pose.active = true
	pose.weight = w
	pose.limit = _limit
	pose.arm = ARM
	var ik: SkeletonModifier3D = player.avatar.arm_ik
	pose.reach = ik.arm_reach[ARM] if ik != null else 0.51
	var g =  _hold_low() if _took or _phase == RISE else _grip_now()
	pose.target = g.origin + g.basis.z.normalized() * WRIST
	var still =  1.0 - clampf(Vector2(player.velocity.x, player.velocity.z).length() / MOVING, 0.0, 1.0)
	if not player.grounded() or player.crouching:
		still = 0.0
	_still = lerpf(_still, still, 1.0 - exp( - dt / STILL_TAU))
	pose.stance = _still


func _hold_low() -> Transform3D:
	return _body() * _from
