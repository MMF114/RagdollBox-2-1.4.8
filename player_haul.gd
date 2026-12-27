class_name PlayerHaul
extends RefCounted

enum {IDLE, REACH, DOWN, HOLD, LET, THROW}

const WALK_MAX =  2.5
const WALK_SPEED =  1.6
const WALK_GAIN =  4.0
const WALK_SLACK =  0.06
const WALK_GIVE_UP =  0.35
const STUCK =  0.25
const STRETCH =  0.6
const CLOSER_LOW =  0.15
const PROGRESS =  0.02
const STOW_MAX =  1.2
const AGAINST =  -0.35
const LEAVE =  0.6
const DOWN_TIME =  Vector2(0.34, 0.6)
const LET_TIME =  0.34
const LOW =  0.8
const CARRY_KG =  25.0
const LIMB_KG =  15.0
const SMALL_KG =  8.0
const SMALL_SIZE =  0.7
const LIMB_DOWN =  Vector2(0.26, 0.5)
const HOLD_LIMB =  Vector3(-0.24, 0.95, 0.3)
const NEAR_LOW =  0.6
const NEAR_HIGH =  0.48
const HOLD_LOW =  Vector2(0.42, 0.6)
const HOLD_CARRY =  Vector2(1.0, 0.42)
const HOLD_HIGH =  Vector2(0.75, 1.25)
const HOLD_HIGH_FWD =  0.5
const ONE_SIDE =  0.17
const APART =  0.07
const LIFT_TIME =  0.55
const FORCE_TWO =  1600.0
const FORCE_ONE =  700.0
const PACE_K =  0.72
const PACE =  Vector2(0.3, 1.7)
const STRAINED =  0.45
const TURN_K =  1.8
const TURN =  Vector2(0.9, 8.0)
const BODY_KG =  70.0
const TAU_MAX =  0.6
const DOWN_SLOW =  0.25
const WEIGHT_IN =  0.25
const POLE =  Vector3(-0.5, -0.8, 0.25)
const WRIST =  0.068
const PALM =  0.03
const KNUCKLE =  0.02
const FIND =  0.25
const REFIND =  0.35
const REFIND_EVERY =  0.25
const STILL_TAU =  0.12
const MOVING =  0.6
const STAND_WALK =  4.5
const STAND_NEAR =  0.7
const STAND_DOWN =  0.16
const STAND_SLACK =  0.2
const STAND_GAIN =  8.0
const STAND_BEND =  0.2
const STAND_LIFT =  0.3
const STAND_FORCE =  1300.0
const STAND_PACE =  2.6
const STAND_HOLD =  Vector3(-0.45, 1.05, 0.62)
const STAND_HIGH =  Vector2(0.7, 1.35)
const YANK_SPEED =  3.5
const YANK_TIME =  0.05
const YANK_K =  0.45
const YANK_MAX =  3.2
const YANK_UP =  0.3
const GHOST_CLEAR =  0.03
const GHOST_MAX =  2.0
const THROW_TIMES =  Vector3(0.28, 0.13, 0.22)
const THROW_BACK =  0.26
const THROW_KG =  4.0
const THROW_KEYS: Array[Vector3] = [Vector3(-0.1, 0.22, -0.2), Vector3(-0.03, 0.26, 0.4), Vector3(0.18, -0.36, 0.34)]
const THROW_FINGERS: Array[Vector3] = [Vector3(0.0, 0.85, -0.5), Vector3(0.05, 0.35, 1.0), Vector3(0.3, -0.75, 0.55)]
const THROW_BACKS: Array[Vector3] = [Vector3(-0.25, 0.0, -1.0), Vector3(0.0, 1.0, -0.3), Vector3(-0.4, 0.3, 0.85)]
const THROW_BODY: Array[Vector3] = [Vector3(0.5, -0.1, 0.2), Vector3(-0.35, 0.12, -0.15), Vector3(-0.3, 0.22, -0.12)]
const THROW_CLAV: Array[Vector3] = [Vector3(-0.1, 0.3, 0.0), Vector3(0.25, 0.15, 0.0), Vector3(0.2, -0.05, 0.0)]
const THROW_POLES: Array[Vector3] = [Vector3(-1.0, 0.15, 0.2), Vector3(-0.6, -0.3, 0.6), Vector3(-0.3, -0.9, 0.3)]
const THROW_HAND =  7.0
const THROW_HANDOFF =  0.06
const THROW_E =  170.0
const THROW_ARM =  1.5
const THROW_SPEED =  14.0
const THROW_LOFT =  0.1
const THROW_AIM =  30.0
const THROW_AIM_MIN =  3.0
const THROW_SPIN =  9.0
const THROW_FORCE =  2600.0
const THROW_TOP =  12.0
const SNAP_GAP =  0.9
const SNAP_TIME =  0.1

var player: Player
var phase =  IDLE
var hands =  2
var crouch =  false
var carry =  false
var light =  false
var stand =  false
var mass =  80.0
var friction =  0.9
var pace =  INF
var heading =  0.0
var net =  {}

var _t =  0.0
var _len =  0.4
var _target: Node3D
var _local =  Vector3.ZERO
var _point =  Vector3.ZERO
var _from =  Vector3.ZERO
var _hold =  Vector3.ZERO
var _anchor =  Vector3.ZERO
var _lift =  0.0
var _walk_t =  0.0
var _best =  INF
var _stuck_t =  0.0
var _against =  false
var _redraw: FPItem
var _stowed =  false
var _head_prev =  0.0
var _shown =  IDLE
var _rt =  0.0
var _let_from =  0.0
var _blend =  0.0
var _still =  1.0
var _posed =  false
var _mt: Node3D
var _ml =  Vector3.ZERO
var _find_t =  0.0
var _yank_t =  0.0
var _hand_was =  Vector3.ZERO
var _ghost: Array[PhysicsBody3D] = []
var _ghost_held =  false
var _ghost_t =  0.0
var _k =  1.0
var _sh =  Vector3.ZERO
var _p0 =  Vector3.ZERO
var _f0 =  Vector3.FORWARD
var _d0 =  Vector3.UP
var _cap =  false
var _pw0 =  0.0
var _hand_g =  Vector3.ZERO
var _body_add =  Vector3.ZERO
var _body_left =  Vector3.ZERO
var _steady_add =  0.0
var _steady_left =  0.0
var _clav_on =  false
var _thrown =  false
var released_v =  Vector3.ZERO
var _snap_t =  0.0


func _init(owner_player: Player) -> void :
	player = owner_player


static func _mj(u: float) -> float:
	var x =  clampf(u, 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


func active() -> bool:
	return phase != IDLE


func holding() -> bool:
	return phase == HOLD


func turning() -> bool:
	return phase == DOWN or phase == HOLD


func throwing() -> bool:
	return phase == THROW and not _thrown


func held_part() -> DollPart:
	if not (phase == HOLD or throwing()) or _target == null or not is_instance_valid(_target):
		return null
	return _target as DollPart


func can_throw() -> bool:
	return phase == HOLD and light and not player.is_down() and (Net.is_client() or (_lift >= LIFT_TIME and player.grab.held_ok()))


func blocks_move() -> bool:
	return active() and not ((light or stand) and (phase == HOLD or phase == LET or phase == THROW))


func wants_crouch() -> bool:
	return crouch and (phase == DOWN or phase == HOLD)


func force() -> float:
	if stand:
		return STAND_FORCE
	return FORCE_TWO if hands == 2 else FORCE_ONE


static func one_hand_ok(w: FPItem) -> bool:
	if not (w is FPWeapon) or w.def == null or w.def.is_melee():
		return false
	return Loadout.SECONDARY.has(w.def.id)


func can_play() -> bool:
	var p =  player
	if p.avatar == null or p.avatar.arm_ik == null or p.avatar.pickup_pose == null or p.is_down() or p.zombie:
		return false
	if not p.support_hand() or p.toss.active() or (p.hand_hold != null and p.hand_hold.active()):
		return false
	return p.prone == Player.Prone.NONE and p.seat == null and not p.flying and not p.swimming and not p.sliding\
	and not p.dance.active() and not p.climb_ctrl.active() and p.grounded()


static func hauls(c: Object) -> bool:
	if c == null or not is_instance_valid(c) or c.has_meta("hinged"):
		return false
	return c is DollPart or PropGrip.grabbable(c)


func begin(c: Object, at: Vector3) -> bool:
	if phase != IDLE or not hauls(c) or not can_play():
		return false
	var part =  c as DollPart
	light = false
	stand = part != null and _upright(part)
	if part != null:
		mass = _piece_mass(part)
		light = part.ragdoll != null and part.ragdoll.piece_root(part.part_name) != "pelvis" and mass <= LIMB_KG
		carry = light
		friction = sqrt(Ragdoll.FRICTION)
	else:
		var rb =  c as RigidBody3D
		mass = maxf(rb.mass, 0.05)
		light = mass <= SMALL_KG and _size(rb) <= SMALL_SIZE
		carry = mass < CARRY_KG
		friction = sqrt(rb.physics_material_override.friction if rb.physics_material_override != null else 1.0)
	var p =  player
	_target = c as Node3D
	_local = _target.global_transform.affine_inverse() * at
	_point = at
	var want =  _wanted()
	hands = 1 if light or stand or (want != null and one_hand_ok(want)) or not p.trigger_hand() else 2
	_redraw = null
	_stowed = false
	if not light and not stand:
		_stow()
	p.pickup.stop()
	p.reach.stop(p.avatar.arm_ik)
	heading = p.yaw
	_head_prev = heading
	_set_pace()
	crouch = false
	_walk_t = 0.0
	_best = INF
	_stuck_t = 0.0
	_against = false
	_t = 0.0
	phase = REACH
	return true


func _wanted() -> FPItem:
	var p =  player
	if p._switch_to >= 0 and p._switch_to < p.weapons.size():
		return p.weapons[p._switch_to]
	if p.weapon != null and p.weapon.equipped:
		return p.weapon
	return null


func _stow() -> void :
	var p =  player
	if hands != 2 or _stowed:
		return
	var w =  p.weapon
	if w != null and w.equipped and w.stop_clip():
		w.trigger = false
		w.ads = false
		return
	_stowed = true
	if w == null:
		return
	p._switch_to = -1
	if w.equipped:
		_redraw = w
		w.toggle_equip()
	w.trigger = false
	w.ads = false


static func _ctrl(part: DollPart) -> RagdollController:
	var o: Node = part.ragdoll.get_parent() if part != null and part.ragdoll != null else null
	if o is TrainingDummy:
		return (o as TrainingDummy).controller
	if o is Player:
		return (o as Player).ragdoll_ctrl
	return null


static func _upright(part: DollPart) -> bool:
	var c =  _ctrl(part)
	return c != null and not c.dead and c.upright() and part.ragdoll.piece_root(part.part_name) == "pelvis"


static func _size(rb: RigidBody3D) -> float:
	var box =  AABB()
	var any =  false
	for n in rb.find_children("*", "CollisionShape3D", true, false):
		var cs =  n as CollisionShape3D
		if cs.shape == null or cs.disabled:
			continue
		var local =  rb.global_transform.affine_inverse() * cs.global_transform
		var b =  local * cs.shape.get_debug_mesh().get_aabb()
		box = b if not any else box.merge(b)
		any = true
	return box.get_longest_axis_size() if any else INF


static func _piece_mass(part: DollPart) -> float:
	var r =  part.ragdoll
	if r == null:
		return maxf(part.mass, 0.05)
	var root =  r.piece_root(part.part_name)
	var m =  0.0
	for k: String in r.bodies:
		var b =  r.bodies[k] as DollPart
		if b != null and not r.gone_parts.has(k) and r.piece_root(k) == root:
			m += b.mass
	return maxf(m, part.mass)


func _set_pace() -> void :
	if carry:
		pace = INF
		return
	if stand:
		pace = STAND_PACE
		return
	pace = clampf(PACE_K * sqrt(force() / (mass * 9.81 * friction)), PACE.x, PACE.y)


func turn_rate() -> float:
	if carry or pace == INF:
		return TURN.y
	return clampf(TURN_K * pace, TURN.x, TURN.y)


func speed_cap() -> float:
	match phase:
		DOWN:
			return Player.SPEED_CROUCH * DOWN_SLOW
		HOLD:
			return pace
	return INF


func haul_pace(load: float) -> float:
	return pace * lerpf(1.0, STRAINED, load)


func tau_k() -> float:
	if phase != HOLD or carry or stand or pace == INF:
		return 1.0
	var spare =  maxf(force() - friction * mass * 9.81, 50.0)
	return clampf(pace * (mass + BODY_KG) / spare, Player.TAU_GROUND, TAU_MAX) / Player.TAU_GROUND


func heading_now() -> float:
	return lerp_angle(_head_prev, heading, Engine.get_physics_interpolation_fraction())


func _feet() -> Vector3:
	return player.global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)


static func _frame(h: float) -> Basis:
	return Basis(Vector3(cos(h), 0.0, - sin(h)), Vector3.UP, Vector3( - sin(h), 0.0, - cos(h)))


func _to_body(w: Vector3) -> Vector3:
	var d =  w - _feet()
	var b =  _frame(heading)
	return Vector3(d.dot(b.x), d.y, d.dot(b.z))


func anchor_world() -> Vector3:
	return _feet() + _frame(heading) * _anchor


func physics(dt: float) -> void :
	_head_prev = heading
	if Net.is_client():
		_mirror(dt)
	elif phase != IDLE:
		_tick(dt)
	_turn(dt)
	_ghost_tick(dt)


func _turn(dt: float) -> void :
	if not turning() or stand:
		heading = player.yaw
		return
	var d =  angle_difference(heading, player.yaw)
	var step =  turn_rate() * dt
	heading = wrapf(heading + clampf(d, - step, step), - PI, PI)
	var lag =  angle_difference(heading, player.yaw)
	if absf(lag) > HeadLook.YAW_MAX:
		heading = wrapf(player.yaw - signf(lag) * HeadLook.YAW_MAX, - PI, PI)


func _lost() -> bool:
	var p =  player
	return p.is_down() or p.is_dead() or p.avatar == null or p.zombie or p.prone != Player.Prone.NONE or p.seat != null\
	or p.flying or p.swimming or p.sliding or p.dance.active() or p.climb_ctrl.active()


func _alive() -> bool:
	if _target == null or not is_instance_valid(_target) or not _target.is_inside_tree() or _target.is_queued_for_deletion():
		return false
	var part =  _target as DollPart
	if part != null and part.ragdoll != null and part.ragdoll.gone_parts.has(part.part_name):
		return false
	return true


func _gap() -> float:
	var f =  _feet()
	var want =  STAND_NEAR if stand else (NEAR_LOW if _point.y - f.y < LOW else NEAR_HIGH)
	return Vector2(_point.x - f.x, _point.z - f.z).length() - want


func _closer() -> bool:
	var f =  _feet()
	var from =  Vector3(f.x, maxf(_point.y, f.y + CLOSER_LOW), f.z)
	var q =  PhysicsRayQueryParameters3D.create(from, _point)
	q.exclude = player.self_rids()
	var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var c =  hit.collider as Node3D
	if c != _target:
		var a =  c as DollPart
		var b =  _target as DollPart
		if a == null or b == null or a.ragdoll != b.ragdoll or not hauls(a) or a.ragdoll.gone_parts.has(a.part_name) or a.ragdoll.piece_root(a.part_name) != b.ragdoll.piece_root(b.part_name):
			return false
		mass = _piece_mass(a)
		_set_pace()
	_target = c
	_point = hit.position
	_local = c.global_transform.affine_inverse() * _point
	_best = INF
	return true


func _stowed_ok() -> bool:
	var w =  player.weapon
	if w != null and w.equipped and w.stop_clip() and _walk_t < STOW_MAX:
		return false
	return hands == 1 or w == null or w.is_stowed() or _walk_t >= STOW_MAX


func _tick(dt: float) -> void :
	if _lost():
		stop(false)
		return
	_weapons()
	match phase:
		REACH:
			if not _alive():
				_let()
				return
			_point = _target.global_transform * _local
			_walk_t += dt
			var gap =  _gap()
			var ready =  _stowed_ok()
			if gap < _best - PROGRESS:
				_best = gap
				_stuck_t = 0.0
			else:
				_stuck_t += dt
			if _stuck_t >= STUCK and gap > STRETCH and not _against and _closer():
				gap = _gap()
			if (gap <= (STAND_SLACK if stand else WALK_SLACK) or (_stuck_t >= STUCK and gap <= STRETCH)) and ready:
				_start_down()
			elif _stuck_t >= STUCK and gap > STRETCH and not _against:
				_let()
			elif _against and gap > LEAVE:
				_let()
			elif _walk_t >= WALK_MAX and (gap > WALK_GIVE_UP or _walk_t >= WALK_MAX + STOW_MAX):
				_let()
			elif _walk_t >= WALK_MAX and ready:
				_start_down()
		DOWN:
			if not _alive():
				_let()
				return
			_point = _target.global_transform * _local
			_t += dt
			if _t >= _len and (_t >= _len + HandReach.REACH_WAIT or HandReach.reaches(player, [0, 1] if hands == 2 else [1], _point)):
				_contact()
		THROW:
			_t += dt
			if not _thrown and not player.grab.held_ok():
				_let()
				return
			_anchor = _throw_point(_t)
			if not _thrown:
				_point = player.grab.grip_point()
			if not _thrown and _t >= _knots().y:
				_throw_now()
			if _t >= _len:
				_finish()
		HOLD:
			if not player.grab.held_ok():
				_let()
				return
			_snap_t = _snap_t + dt if player.grab.grip_point().distance_to(anchor_world()) > SNAP_GAP else 0.0
			if _snap_t >= SNAP_TIME:
				_let()
				return
			_t += dt
			_lift += dt
			_anchor = _from.lerp(_hold, _mj(_lift / (STAND_LIFT if stand else LIFT_TIME)))
			_point = player.grab.grip_point()
			if stand:
				_tick_stand(dt)
		LET:
			_t += dt
			if _t >= LET_TIME:
				_finish()


func _tick_stand(dt: float) -> void :
	var part =  _target as DollPart
	var c =  _ctrl(part)
	var hand =  anchor_world()
	var v =  (hand - _hand_was) / dt if _t > dt else Vector3.ZERO
	_hand_was = hand
	v.y = 0.0
	if c == null or c.dead or not c.upright():
		_let()
		return
	_yank_t = _yank_t + dt if v.length() >= YANK_SPEED else 0.0
	if _yank_t < YANK_TIME:
		return
	var m =  _piece_mass(part)
	var rd =  part.ragdoll
	_let()
	if c.trip():
		rd.push_body((v.normalized() * minf(v.length() * YANK_K, YANK_MAX) + Vector3.UP * YANK_UP) * m)


func _weapons() -> void :
	if phase == LET or phase == IDLE or light or stand:
		return
	var want =  _wanted()
	if hands == 2:
		if want == null:
			return
		if not _stowed:
			_stow()
		elif one_hand_ok(want):
			_set_hands(1)
		else:
			_let()
	elif want == null:
		if player.trigger_hand():
			_set_hands(2)
	elif not one_hand_ok(want):
		_let()


func _set_hands(n: int) -> void :
	if n == hands:
		return
	hands = n
	_stowed = n == 2
	_set_pace()
	if phase == HOLD:
		player.grab.set_haul_force(force())
		_from = _anchor
		_hold = _hold_spot(_from)
		_lift = 0.0


func _start_down() -> void :
	phase = DOWN
	_t = 0.0
	var h =  _point.y - _feet().y
	crouch = h < LOW and not light and not stand
	if stand:
		_len = STAND_DOWN
		return
	var span =  LIMB_DOWN if light else DOWN_TIME
	_len = lerpf(span.x, span.y, clampf(1.0 - h / LOW, 0.0, 1.0))


func _contact() -> void :
	if not HandReach.reaches(player, [0, 1] if hands == 2 else [1], _point)\
	or not player.grab.attach_haul(_target, _point, force()):
		_let()
		return
	phase = HOLD
	_t = 0.0
	_snap_t = 0.0
	_lift = 0.0
	_yank_t = 0.0
	_from = _to_body(_point)
	_hold = _hold_spot(_from)
	_anchor = _from
	_hand_was = anchor_world()
	if carry:
		crouch = false
	if light:
		_ghost_on(_target)


func _hold_spot(from: Vector3) -> Vector3:
	if light:
		return HOLD_LIMB
	if stand:
		return Vector3(STAND_HOLD.x, clampf(from.y, STAND_HIGH.x, STAND_HIGH.y), STAND_HOLD.z)
	var side =  - ONE_SIDE if hands == 1 else 0.0
	if carry:
		return Vector3(side, HOLD_CARRY.x, HOLD_CARRY.y)
	if crouch:
		return Vector3(side, maxf(HOLD_LOW.x, minf(from.y, LOW)), HOLD_LOW.y)
	return Vector3(side, clampf(from.y, HOLD_HIGH.x, HOLD_HIGH.y), HOLD_HIGH_FWD)


func steer(want: Vector3) -> Vector3:
	match phase:
		REACH:
			var f =  _feet()
			var to =  Vector3(_point.x - f.x, 0.0, _point.z - f.z)
			var d =  to.length()
			if d < 0.05:
				return want
			to /= d
			if want.length() > 0.4 and want.normalized().dot(to) < AGAINST:
				_against = true
				return want
			_against = false
			var gap =  _gap()
			if gap <= (STAND_SLACK if stand else WALK_SLACK):
				return want * DOWN_SLOW
			return to * clampf(gap * (STAND_GAIN if stand else WALK_GAIN), 0.5, STAND_WALK if stand else WALK_SPEED)
		DOWN:
			return want * DOWN_SLOW
	return want


func let_go() -> void :
	_let()


func throw() -> bool:
	if not can_throw() or Net.is_client():
		return false
	_k = sqrt(1.0 + mass / THROW_KG)
	_len = _knots().z + THROW_BACK
	phase = THROW
	_t = 0.0
	_thrown = false
	_cap = false
	_capture()
	player.grab.set_haul_force(THROW_FORCE)
	player.grab.set_haul_top(THROW_TOP)
	return true


func _knots() -> Vector3:
	var d =  THROW_TIMES * _k
	return Vector3(d.x, d.x + d.y, d.x + d.y + d.z)


func _capture() -> void :
	if _cap:
		return
	var ik: SkeletonModifier3D = player.avatar.arm_ik if player.avatar != null else null
	if ik == null:
		return
	_cap = true
	_sh = _to_body(ik.animated_shoulder(1))
	_p0 = _anchor
	var inv =  _frame(heading).inverse()
	var hs: Transform3D = ik.hand_sockets[1]
	_f0 = (inv * - hs.basis.z).normalized()
	_d0 = (inv * hs.basis.y).normalized()
	var pose =  player.avatar.pickup_pose
	_pw0 = pose.weight if pose != null and pose.active else 0.0


static func _herm(a: Vector3, b: Vector3, ma: Vector3, mb: Vector3, h: float, u: float) -> Vector3:
	var u2 =  u * u
	var u3 =  u2 * u
	return a * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (h * (u3 - 2.0 * u2 + u)) + b * (-2.0 * u3 + 3.0 * u2) + mb * (h * (u3 - u2))


func _track(keys: Array[Vector3], t: float, m2 =  Vector3.INF) -> Vector3:
	var kn =  _knots()
	var ts: Array[float] = [0.0, kn.x, kn.y, kn.z]
	if t >= ts[3]:
		return keys[3]
	var m: Array[Vector3] = [Vector3.ZERO, (keys[2] - keys[0]) / ts[2], (keys[3] - keys[1]) / (ts[3] - ts[1]), Vector3.ZERO]
	if m2 != Vector3.INF:
		m[2] = m2
	var i =  0 if t < ts[1] else (1 if t < ts[2] else 2)
	var h =  ts[i + 1] - ts[i]
	return _herm(keys[i], keys[i + 1], m[i], m[i + 1], h, clampf((t - ts[i]) / h, 0.0, 1.0))


func _throw_point(t: float) -> Vector3:
	var keys: Array[Vector3] = [_p0, _sh + THROW_KEYS[0], _sh + THROW_KEYS[1], _sh + THROW_KEYS[2]]
	var dir =  ((keys[2] - keys[1]).normalized() * 0.65 + (keys[3] - keys[2]).normalized() * 0.35).normalized()
	return _track(keys, maxf(t, 0.0), dir * THROW_HAND / _k)


func _throw_hand(t: float) -> Basis:
	var fk: Array[Vector3] = [_f0, THROW_FINGERS[0], THROW_FINGERS[1], THROW_FINGERS[2]]
	var dk: Array[Vector3] = [_d0, THROW_BACKS[0], THROW_BACKS[1], THROW_BACKS[2]]
	for i in range(1, 4):
		fk[i] = fk[i].normalized()
		dk[i] = dk[i].normalized()
	var fr =  _frame(heading)
	var f =  (fr * _track(fk, t)).normalized()
	var d =  fr * _track(dk, t)
	var y =  (d - f * d.dot(f)).normalized()
	if y.length_squared() < 0.5:
		y = (fr * Vector3.UP - f * f.y).normalized()
	var z =  - f
	return Basis(y.cross(z), y, z).orthonormalized()


func _throw_speed() -> float:
	return minf(sqrt(2.0 * THROW_E / (mass + THROW_ARM)), THROW_SPEED)


func _throw_bodies() -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	var g =  player.grab
	if g.grip != null and is_instance_valid(g.grip.part):
		var part =  g.grip.part
		var r =  part.ragdoll
		var root =  r.piece_root(part.part_name)
		for n: String in r.bodies:
			if r.piece_root(n) == root and not r.gone_parts.has(n):
				out.append(r.bodies[n] as RigidBody3D)
	elif g.prop != null and is_instance_valid(g.prop.body):
		out.append(g.prop.body)
	return out


func _throw_now() -> void :
	_thrown = true
	var bodies =  _throw_bodies()
	var at =  player.grab.grip_point()
	var eye =  player.camera.global_position if player.camera != null else at
	var look =  Basis.from_euler(Vector3(player.pitch, player.yaw, 0.0)) * Vector3.FORWARD
	var q =  PhysicsRayQueryParameters3D.create(eye, eye + look * THROW_AIM)
	var skip =  player.self_rids()
	for b in bodies:
		skip.append(b.get_rid())
	q.exclude = skip
	var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
	var goal: Vector3 = hit.position if not hit.is_empty() else eye + look * THROW_AIM
	if goal.distance_to(eye) < THROW_AIM_MIN:
		goal = eye + look * THROW_AIM_MIN
	var dir =  (goal - at).normalized()
	var side =  dir.cross(Vector3.UP)
	if side.length_squared() > 0.0001:
		dir = dir.rotated(side.normalized(), THROW_LOFT)
	var v =  dir * _throw_speed()
	var spin =  _frame(heading).x * ( - THROW_SPIN / _k)
	released_v = v
	var gr =  player.grab
	if gr.grip != null:
		gr.grip.let_go()
	if gr.prop != null:
		gr.prop.let_go()
	gr.release()
	for b in bodies:
		if not is_instance_valid(b):
			continue
		b.sleeping = false
		b.linear_velocity = v + spin.cross(b.global_position - at)
		b.angular_velocity = spin


func dropped() -> void :
	if phase == REACH or phase == DOWN or phase == HOLD:
		_let()


func _let() -> void :
	if phase == IDLE or phase == LET:
		return
	var out =  phase == DOWN or phase == HOLD
	phase = LET
	_t = 0.0 if out else LET_TIME
	crouch = false
	_target = null
	if player.grab.holding():
		player.grab.release()


func _finish() -> void :
	phase = IDLE
	crouch = false
	stand = false
	_target = null
	_thrown = false
	_redraw_now()


func stop(redraw =  true) -> void :
	if phase == IDLE:
		return
	phase = IDLE
	_thrown = false
	crouch = false
	stand = false
	_target = null
	if player.grab.holding():
		player.grab.release()
	if redraw:
		_redraw_now()
	else:
		_redraw = null
		_stowed = false
	drop_pose()


func _redraw_now() -> void :
	var p =  player
	var w =  _redraw
	_redraw = null
	_stowed = false
	if w == null or not is_instance_valid(w) or p.is_down() or p.is_dead() or w != p.weapon or w.equipped or p._switch_to >= 0:
		return
	if w.can_draw() and p.can_hold_now(w):
		w.equipped = true


func _phase_len(ph: int) -> float:
	match ph:
		REACH:
			return WALK_MAX
		DOWN:
			return _len
		HOLD:
			return LIFT_TIME
		LET:
			return LET_TIME
		THROW:
			return _len
	return 1.0


func write_net(w: NetWriter) -> void :
	w.u8(phase | (8 if hands == 1 else 0) | (16 if crouch else 0) | (32 if carry else 0) | (64 if light else 0) | (128 if stand else 0))
	if phase == IDLE:
		return
	var tt =  _lift if phase == HOLD else _t
	w.u8(clampi(roundi(tt / maxf(_phase_len(phase), 0.01) * 255.0), 0, 255))
	w.u8(clampi(roundi(_len * 100.0), 0, 255))
	w.pos(_point)
	w.u8(clampi(roundi(minf(pace, 2.55) * 100.0), 0, 255))
	w.s16(clampi(roundi(_anchor.x * 1000.0), -32767, 32767))
	w.s16(clampi(roundi(_anchor.y * 1000.0), -32767, 32767))
	w.s16(clampi(roundi(_anchor.z * 1000.0), -32767, 32767))


static func read_net(r: NetReader) -> Dictionary:
	var f =  r.u8()
	var d =  {"phase": f & 7, "hands": 1 if f & 8 != 0 else 2, "crouch": f & 16 != 0, "carry": f & 32 != 0, "light": f & 64 != 0, "stand": f & 128 != 0}
	if f & 7 == IDLE:
		return d
	d["progress"] = float(r.u8()) / 255.0
	d["len"] = float(r.u8()) / 100.0
	d["point"] = r.pos()
	var pc =  r.u8()
	d["pace"] = INF if pc >= 255 else float(pc) / 100.0
	d["anchor"] = Vector3(float(r.s16()), float(r.s16()), float(r.s16())) / 1000.0
	return d


func _take_net(d: Dictionary) -> void :
	var ph: int = int(d.get("phase", IDLE))
	hands = int(d.get("hands", 2))
	crouch = bool(d.get("crouch", false))
	carry = bool(d.get("carry", false))
	light = bool(d.get("light", false))
	stand = bool(d.get("stand", false))
	if ph == IDLE:
		return
	_len = maxf(float(d.get("len", 0.4)), 0.01)
	if ph == THROW:
		_k = maxf((_len - THROW_BACK) / (THROW_TIMES.x + THROW_TIMES.y + THROW_TIMES.z), 0.1)
	pace = float(d.get("pace", INF))
	_anchor = d.get("anchor", Vector3.ZERO)
	if ph != phase:
		var tt =  float(d.get("progress", 0.0)) * _phase_len(ph)
		if ph == HOLD:
			_lift = tt
			_t = 0.0
		else:
			_t = tt


func _mirror(dt: float) -> void :
	var d =  net
	var ph: int = int(d.get("phase", IDLE))
	var was =  phase
	_take_net(d)
	if ph != IDLE:
		_point = d.get("point", _point)
	if ph != was:
		phase = ph
		if was == IDLE:
			_redraw = null
			_stowed = false
		if ph == IDLE:
			if was != LET:
				_redraw = null
			_finish()
			drop_pose()
			return
		if ph == DOWN or ph == HOLD:
			_mt = null
	else:
		_t += dt
	if phase != IDLE and phase != LET and hands == 2 and not _stowed:
		_stow()
	_refind(dt)
	if light and phase == HOLD and not _ghost_held and _mt != null and is_instance_valid(_mt):
		_ghost_on(_mt)


func show_net(a: Dictionary, b: Dictionary, k: float) -> void :
	var ph: int = int(a.get("phase", IDLE))
	var was =  phase
	_take_net(a)
	if ph != IDLE:
		var pa: Vector3 = a.get("point", _point)
		var pb: Vector3 = pa
		if int(b.get("phase", IDLE)) == ph:
			pb = b.get("point", pa)
		_point = pa.lerp(pb, k)
	if ph != was:
		phase = ph
		if ph == DOWN or ph == HOLD:
			_mt = null
	heading = player._body_yaw
	_head_prev = heading
	_refind(player.get_process_delta_time())


func _refind(dt: float) -> void :
	if phase != DOWN and phase != HOLD and phase != THROW:
		_mt = null
		return
	_find_t -= dt
	if _mt != null and is_instance_valid(_mt) and _mt.is_inside_tree():
		if (_mt.global_transform * _ml).distance_to(_point) < REFIND or _find_t > 0.0:
			return
	_find_t = REFIND_EVERY
	_mt = null
	var world =  player.get_world_3d()
	if world == null:
		return
	var q =  PhysicsShapeQueryParameters3D.new()
	var sp =  SphereShape3D.new()
	sp.radius = FIND
	q.shape = sp
	q.transform = Transform3D(Basis.IDENTITY, _point)
	q.exclude = player.self_rids()
	var best: Node3D = null
	var best_d =  INF
	for hit in world.direct_space_state.intersect_shape(q, 16):
		var c =  hit.collider as Node3D
		if c == null or not (c is DollPart or c is RigidBody3D):
			continue
		var dd =  c.global_position.distance_to(_point)
		if dd < best_d:
			best_d = dd
			best = c
	_mt = best
	if best != null:
		_ml = best.global_transform.affine_inverse() * _point


func _ghost_on(c: Node3D) -> void :
	_ghost_off()
	var mine: Array[PhysicsBody3D] = []
	if player.ragdoll != null:
		for n: String in player.ragdoll.bodies:
			mine.append(player.ragdoll.bodies[n])
	var part =  c as DollPart
	if part != null and part.ragdoll != null:
		var r =  part.ragdoll
		var root =  r.piece_root(part.part_name)
		for n: String in r.bodies:
			if r.piece_root(n) == root and not r.gone_parts.has(n):
				_ghost.append(r.bodies[n])
	elif c is PhysicsBody3D:
		_ghost.append(c as PhysicsBody3D)
	for b in _ghost:
		b.add_collision_exception_with(player)
		player.add_collision_exception_with(b)
		for o in mine:
			b.add_collision_exception_with(o)
			o.add_collision_exception_with(b)
	_ghost_held = not _ghost.is_empty()
	_ghost_t = 0.0


func _ghost_tick(dt: float) -> void :
	if _ghost.is_empty():
		return
	if _ghost_held and (phase == HOLD or (phase == THROW and _t < _knots().y)) and (light or Net.is_client()):
		return
	_ghost_held = false
	_ghost_t += dt
	if _ghost_t < GHOST_MAX and _ghost_touching():
		return
	_ghost_off()


func _ghost_touching() -> bool:
	if player._shape == null or not player.is_inside_tree():
		return false
	var cap =  CapsuleShape3D.new()
	var now =  player._shape.shape as CapsuleShape3D
	if now == null:
		return false
	cap.radius = now.radius + GHOST_CLEAR
	cap.height = now.height + GHOST_CLEAR * 2.0
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = player._shape.global_transform
	var rids =  {}
	for b in _ghost:
		if is_instance_valid(b):
			rids[b.get_rid()] = true
	for hit in player.get_world_3d().direct_space_state.intersect_shape(q, 32):
		if rids.has(hit.rid):
			return true
	return false


func _ghost_off() -> void :
	var mine: Array[PhysicsBody3D] = []
	if player.ragdoll != null:
		for n: String in player.ragdoll.bodies:
			mine.append(player.ragdoll.bodies[n])
	for b in _ghost:
		if not is_instance_valid(b):
			continue
		b.remove_collision_exception_with(player)
		player.remove_collision_exception_with(b)
		for o in mine:
			if is_instance_valid(o):
				b.remove_collision_exception_with(o)
				o.remove_collision_exception_with(b)
	_ghost.clear()
	_ghost_held = false


func _grip_shown() -> Vector3:
	if not Net.is_client() and player.role != Player.Role.PUPPET:
		match phase:
			REACH, DOWN:
				if _alive():
					return _target.global_transform * _local
			HOLD, THROW:
				return player.grab.grip_point()
		return _point
	if (phase == DOWN or phase == HOLD or phase == THROW) and _mt != null and is_instance_valid(_mt) and _mt.is_inside_tree():
		return _mt.global_transform * _ml
	return _point


func apply(dt: float) -> void :
	if phase != _shown:
		_let_from = _blend if phase == LET else 1.0
		_shown = phase
		_rt = _lift if phase == HOLD else _t
		if phase == THROW:
			_capture()
		else:
			_cap = false
	else:
		_rt += dt
	if phase == THROW:
		_pose_throw(dt)
		return
	_throw_body_off()
	var w =  0.0
	match phase:
		DOWN:
			w = _mj(_rt / maxf(_len, 0.01))
		HOLD:
			w = 1.0
		LET:
			w = _let_from * (1.0 - _mj(_rt / LET_TIME))
	_blend = w
	if w <= 0.0 or player.avatar == null or player.avatar.arm_ik == null or player.avatar.pickup_pose == null:
		drop_pose()
		return
	_pose(_grip_shown(), w, dt)


func drop_pose() -> void :
	_blend = 0.0
	_throw_body_off()
	if not _posed:
		return
	_posed = false
	var pose =  player.avatar.pickup_pose if player.avatar != null else null
	if pose != null and not player.pickup.active():
		pose.both = false
		pose.end()


func _throw_body(ik: SkeletonModifier3D, v: Vector3, c: Vector3, steady: float) -> void :
	var now =  Vector3(float(ik.body_twist), float(ik.body_lean), float(ik.body_hips))
	var base =  now
	if now.is_equal_approx(_body_left):
		base -= _body_add
	_body_add = v
	_body_left = base + v
	ik.body_twist = _body_left.x
	ik.body_lean = _body_left.y
	ik.body_hips = _body_left.z
	var hs =  float(ik.head_steady)
	if is_equal_approx(hs, _steady_left):
		hs -= _steady_add
	_steady_add = maxf(steady - hs, 0.0)
	_steady_left = hs + _steady_add
	ik.head_steady = _steady_left
	ik.reach_clav = Vector2(c.x, c.y)
	_clav_on = true


func _throw_body_off() -> void :
	if _body_add == Vector3.ZERO and _steady_add == 0.0 and not _clav_on:
		return
	var ik: SkeletonModifier3D = player.avatar.arm_ik if player.avatar != null else null
	if ik != null:
		var now =  Vector3(float(ik.body_twist), float(ik.body_lean), float(ik.body_hips))
		if now.is_equal_approx(_body_left):
			now -= _body_add
			ik.body_twist = now.x
			ik.body_lean = now.y
			ik.body_hips = now.z
		if is_equal_approx(float(ik.head_steady), _steady_left):
			ik.head_steady = float(ik.head_steady) - _steady_add
		if _clav_on and not player.reach.active():
			ik.reach_clav = Vector2.ZERO
	_body_add = Vector3.ZERO
	_body_left = Vector3.ZERO
	_steady_add = 0.0
	_steady_left = 0.0
	_clav_on = false


func _pose_throw(dt: float) -> void :
	var ik: SkeletonModifier3D = player.avatar.arm_ik if player.avatar != null else null
	var pose =  player.avatar.pickup_pose if player.avatar != null else null
	if ik == null or pose == null:
		drop_pose()
		return
	_capture()
	var kn =  _knots()
	var t =  _rt
	var s =  1.0 - _mj((t - kn.z) / THROW_BACK)
	if not ik.active:
		ik.active = true
		ik.arm_weight = 0.0
		ik.twist_weight = 0.0
	var k_arm =  clampf(float(ik.arm_weight), 0.0, 1.0)
	var k_now: Array[float] = [k_arm * float(ik.arm_weights[0]), k_arm * float(ik.arm_weights[1])]
	var fr =  _frame(heading)
	var feet =  _feet()
	var curve =  feet + fr * _throw_point(t)
	var g =  curve
	if t < kn.y:
		g = _grip_shown()
		_hand_g = g
	else:
		g = _hand_g.lerp(curve, _mj((t - kn.y) / THROW_HANDOFF))
	var b =  _throw_hand(t)
	var touch =  Transform3D(b, g + b.y * PALM + b.z * KNUCKLE)
	var home: Transform3D = ik.hand_sockets[1]
	var home_pole: Vector3 = ik.pole_dirs[1]
	if k_now[1] < 0.999:
		home = ik.animated_socket(1).interpolate_with(home, k_now[1])
		home_pole = ik.animated_pole(1).lerp(home_pole, k_now[1])
	var q =  Quaternion(home.basis.orthonormalized()).slerp(Quaternion(touch.basis), s)
	ik.hand_sockets[1] = Transform3D(Basis(q), home.origin.lerp(touch.origin, s))
	var pk: Array[Vector3] = [Vector3(POLE.x, POLE.y, POLE.z), THROW_POLES[0], THROW_POLES[1], THROW_POLES[2]]
	var pole =  (fr * _track(pk, t)).normalized()
	var pl =  home_pole.lerp(pole, s)
	ik.pole_dirs[1] = pl.normalized() if pl.length_squared() > 1e-06 else pole
	ik.arm_weight = 1.0
	ik.arm_weights[0] = k_now[0]
	ik.arm_weights[1] = lerpf(k_now[1], 1.0, s)
	var bk: Array[Vector3] = [Vector3.ZERO, THROW_BODY[0], THROW_BODY[1], THROW_BODY[2]]
	var ck: Array[Vector3] = [Vector3.ZERO, THROW_CLAV[0], THROW_CLAV[1], THROW_CLAV[2]]
	_throw_body(ik, _track(bk, t) * s, _track(ck, t) * s, s)
	if _posed:
		var pw =  _pw0 * (1.0 - _mj(t / maxf(kn.x, 0.01)))
		if pw <= 0.001:
			_posed = false
			pose.both = false
			pose.end()
		else:
			pose.weight = pw
	_blend = s


func _touch(g: Vector3, body: Basis, sh: Vector3, a: int) -> Transform3D:
	var fwd =  Vector3(g.x - sh.x, 0.0, g.z - sh.z)
	fwd = fwd.normalized() if fwd.length() > 0.05 else body * Vector3.FORWARD
	var fingers =  (fwd * 0.55 + Vector3.DOWN * 0.85).normalized()
	var back =  (Vector3.UP - fingers * fingers.y).normalized()
	var z =  - fingers
	var basis =  Basis(back.cross(z), back, z).orthonormalized()
	var across =  body * Vector3.RIGHT * (APART * (1.0 if a == 0 else -1.0)) if hands == 2 else Vector3.ZERO
	return Transform3D(basis, g + across + back * PALM - fingers * KNUCKLE)


func _pose(g: Vector3, s: float, dt: float) -> void :
	var ik: SkeletonModifier3D = player.avatar.arm_ik
	var pose =  player.avatar.pickup_pose
	if not _posed:
		_posed = true
		pose.begin()
	if not ik.active:
		ik.active = true
		ik.arm_weight = 0.0
		ik.twist_weight = 0.0
		ik.recoil_lean = 0.0
		ik.recoil_twist = 0.0
	var k_arm =  clampf(float(ik.arm_weight), 0.0, 1.0)
	var k_now: Array[float] = [k_arm * float(ik.arm_weights[0]), k_arm * float(ik.arm_weights[1])]
	var face =  player.avatar.global_basis.z
	var body =  Basis(Vector3.UP, atan2( - face.x, - face.z))
	var arms: Array[int] = [1]
	if hands == 2:
		arms = [0, 1]
	var s0: Vector3 = ik.animated_shoulder(0)
	var s1: Vector3 = ik.animated_shoulder(1)
	var sh =  (s0 + s1) * 0.5 if hands == 2 else s1
	var wrist =  Vector3.ZERO
	for a in arms:
		var k_a: float = k_now[a]
		var home: Transform3D = ik.hand_sockets[a]
		var home_pole: Vector3 = ik.pole_dirs[a]
		if k_a < 0.999:
			var anim: Transform3D = ik.animated_socket(a)
			home = anim.interpolate_with(home, k_a)
			var anim_pole: Vector3 = ik.animated_pole(a)
			home_pole = anim_pole.lerp(home_pole, k_a)
		var side =  -1.0 if a == 1 else 1.0
		var pole =  (body * Vector3(POLE.x * - side, POLE.y, POLE.z)).normalized()
		var touch =  _touch(g, body, sh, a)
		wrist += touch.origin + touch.basis.z * WRIST
		var q =  Quaternion(home.basis.orthonormalized()).slerp(Quaternion(touch.basis), s)
		ik.hand_sockets[a] = Transform3D(Basis(q), home.origin.lerp(touch.origin, s))
		var pl =  home_pole.lerp(pole, s)
		ik.pole_dirs[a] = pl.normalized() if pl.length_squared() > 1e-06 else pole
	wrist /= float(arms.size())
	ik.arm_weight = 1.0
	for a in 2:
		ik.arm_weights[a] = lerpf(k_now[a], 1.0, _mj(s / WEIGHT_IN)) if arms.has(a) else k_now[a]
	pose.active = true
	pose.weight = s
	pose.limit = STAND_BEND if stand else 1.0
	pose.arm = 1
	pose.both = hands == 2
	pose.reach = float(ik.arm_reach[1])
	pose.target = wrist
	var v =  Vector2(player.velocity.x, player.velocity.z).length()
	var still =  1.0 - clampf(v / MOVING, 0.0, 1.0)
	if not player.grounded() or player.crouching:
		still = 0.0
	_still = lerpf(_still, still, 1.0 - exp( - dt / STILL_TAU))
	pose.stance = _still
