class_name PlayerCarry
extends RefCounted

enum {IDLE, REACH, DOWN, LIFT, CARRY, PUT, STOW, TAKE}
enum Op{CARRY, USE}

const SPEED =  2.3
const REACH_MAX =  2.0
const NEAR =  0.6
const SLACK =  0.1
const WALK_SPEED =  1.6
const WALK_GAIN =  4.0
const STUCK =  0.5
const STUCK_FROM =  0.2
const PROGRESS =  0.02
const DOWN_TIME =  0.55
const LIFT_TIME =  1.75
const PUT_TIME =  0.95
const STOW_TIME =  1.5
const TAKE_REACH =  0.45
const SIDE =  0.24
const ABOVE =  0.21
const AHEAD =  0.04
const TILT =  deg_to_rad(12.0)
const THIGH_AHEAD =  0.34
const THIGH_DROP =  0.22
const THIGH_APART =  0.095
const THIGH_FORCE =  650.0
const THIGH_TOP =  4.0
const THIGH_FROM =  0.7
const FOLD =  Vector3(0.1, 1.02, 0.38)
const KEY_T: Array[float] = [0.0, 0.22, 0.46, 0.6, 0.74, 1.0]
const BREAK_UP =  0.12
const BREAK_IN =  0.3
const BREAK_TURN =  0.35
const LAND_DROP =  0.07
const LAND_ROLL =  deg_to_rad(12.0)
const LIFT_BACK =  0.12
const LAND_SAG =  0.16
const HEAVE_MID =  Vector3(0.36, 0.02, 0.26)
const TRUNK_UP =  0.45
const SEAT_AT =  0.8
const UNDER =  0.1
const UNDER_SIDE =  0.13
const TOP =  0.09
const DUMP_AT =  0.32
const DUMP_EASE =  1.6
const DUMP_OFF =  Vector3(0.08, -0.05, 0.3)
const DUMP_PITCH =  deg_to_rad(38.0)
const DUMP_V =  Vector3(0.0, -0.2, 0.2)
const DUMP_SPIN =  Vector3(2.6, 0.0, 0.0)
const STOW_IN =  0.55
const FADE_TIME =  0.3
const BACK_SPEED =  0.8
const BACK_MAX =  0.7
const GHOST_KEEP =  0.6
const GHOST_MAX =  2.0
const STRUGGLE_TIME =  1.15
const KICK_EVERY =  0.19
const KICK_SPIN =  7.0
const ARM_PUSH =  2.6
const ARCH =  3.5
const FIGHT_HOLD =  0.3
const OFF_BACK =  1.3
const OFF_UP =  1.7
const OFF_SIDE =  0.9
const OFF_SPIN =  5.0
const SHOVE_PUSH =  2.6
const SHOVE_REDRAW =  0.7
const WRAP_POLE =  Vector3(0.75, -0.55, 0.45)
const PICK_POLE =  Vector3(-0.5, -0.8, 0.25)
const WRIST =  0.068
const PALM =  0.03
const KNUCKLE =  0.02
const APART =  0.09
const WEIGHT_IN =  0.25
const LEAN =  0.07
const UPPER =  ["chestL", "chestU", "neck", "head", "uarmL", "uarmR", "farmL", "farmR", "handL", "handR"]
const BACKS =  ["pelvis", "waist", "chestL", "chestU", "thighL", "thighR"]
const DANGLE =  ["shinL", "shinR", "footL", "footR"]
const LEGS =  ["thighL", "thighR", "shinL", "shinR"]

static var _busy =  {}

var player: Player
var phase =  IDLE
var net =  {}
var fight =  false

var _rd: Ragdoll
var _t =  0.0
var _len =  1.0
var _from =  Transform3D.IDENTITY
var _from_car =  false
var _car: Vehicle
var _shackles: Array[DollShackle] = []
var _frozen =  false
var _ghost: Array[PhysicsBody3D] = []
var _ghost_pairs: Array = []
var _ghost_t =  -1.0
var _ghost_rd: Ragdoll
var _car_ghost: Array[PhysicsBody3D] = []
var _walk_t =  0.0
var _best =  INF
var _stuck_t =  0.0
var _fight_t =  0.0
var _kick_t =  0.0
var _kick_side =  1.0
var _last_xf =  Transform3D.IDENTITY
var _last_v =  Vector3.ZERO
var _redraw: FPItem
var _redraw_t =  0.0
var _stowed =  false
var _posed =  false
var _wrap =  0.0
var _pick =  0.0
var _lean_add =  0.0
var _lean_left =  0.0
var _crouch =  false
var _ground_y =  0.0
var _side =  1.0
var _seated =  false
var _dumped =  false
var _handed =  false
var _net_rd: Ragdoll
var _cache: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D.IDENTITY]
var _cache_aim =  Vector3.ZERO
var _back_from =  Vector3.INF


func _init(owner_player: Player) -> void :
	player = owner_player


static func _mj(u: float) -> float:
	var x =  clampf(u, 0.0, 1.0)
	return x * x * x * (10.0 + x * (-15.0 + 6.0 * x))


func active() -> bool:
	return phase != IDLE


func carrying() -> bool:
	return phase == CARRY


func target() -> Ragdoll:
	return _rd if _rd != null and is_instance_valid(_rd) else null


func ghost_rids() -> Array[RID]:
	var out: Array[RID] = []
	for b in _ghost:
		if is_instance_valid(b):
			out.append(b.get_rid())
	return out


func ignores(rd: Ragdoll) -> bool:
	return rd != null and (rd == target() or rd == _ghost_rd)


func blocks_move() -> bool:
	return active()


func wants_crouch() -> bool:
	return _crouch


func speed_cap() -> float:
	match phase:
		IDLE, REACH:
			return INF
		CARRY:
			return 0.4 if fight else SPEED
	return 0.25


func steer(want: Vector3) -> Vector3:
	if (phase == TAKE or phase == CARRY) and not _car_ghost.is_empty() and (phase == CARRY or _lift_k() >= KEY_T[1]):
		var back =  _backing()
		if back != Vector3.ZERO:
			return back
	if phase != REACH or target() == null:
		return want
	var w =  _rd.body("waist").global_position
	var f =  _feet()
	var to =  Vector3(w.x - f.x, 0.0, w.z - f.z)
	var d =  to.length()
	if d < 0.05:
		return want * 0.25
	var gap =  d - NEAR
	if gap <= SLACK:
		return want * 0.25
	return to / d * clampf(gap * WALK_GAIN, 0.5, WALK_SPEED)


static func ctrl_of(rd: Ragdoll) -> RagdollController:
	var o: Node = rd.get_parent() if rd != null and is_instance_valid(rd) else null
	if o is TrainingDummy:
		return (o as TrainingDummy).controller
	if o is Player:
		return (o as Player).ragdoll_ctrl
	return null


static func limp(rd: Ragdoll) -> bool:
	var c =  ctrl_of(rd)
	return c != null and (c.dead or c.unconscious())


static func whole(rd: Ragdoll) -> bool:
	if rd == null or not is_instance_valid(rd) or not rd.bodies.has("waist") or not rd.bodies.has("pelvis"):
		return false
	if rd.gone_parts.has("waist") or rd.gone_parts.has("pelvis"):
		return false
	return rd.piece_root("waist") == rd.piece_root("pelvis") and rd.is_dynamic("waist") and rd.is_dynamic("pelvis")


static func carriable(c: Object) -> bool:
	var part =  c as DollPart
	if part == null or part.ragdoll == null or not is_instance_valid(part.ragdoll):
		return false
	var rd =  part.ragdoll
	if rd.replica or not whole(rd) or rd.piece_root(part.part_name) != rd.piece_root("waist"):
		return false
	if rd.held() or rd.gib_grip != "" or CarTrunk.holder(rd) != null or taken(rd):
		return false
	return limp(rd)


static func taken(rd: Ragdoll) -> bool:
	var p: Object = _busy.get(rd.get_instance_id())
	return p != null and is_instance_valid(p) and (p as Player).carry_ctrl.target() == rd


func can_play() -> bool:
	var p =  player
	if p.avatar == null or p.avatar.arm_ik == null or p.avatar.pickup_pose == null or p.is_down() or p.is_dead() or p.zombie:
		return false
	if p.toss.active() or (p.hand_hold != null and p.hand_hold.active()) or p.haul.active() or p.pickup.active():
		return false
	if ChokeHold.busy(p) or Shove.busy(p) or p.car_door.busy() or p.door_hand.busy():
		return false
	return p.prone == Player.Prone.NONE and p.seat == null and not p.flying and not p.swimming and not p.sliding\
	and not p.dance.active() and not p.climb_ctrl.active() and p.grounded()


func aimed() -> DollPart:
	var hit =  player.grab._aim()
	if hit.is_empty():
		return null
	return hit.collider as DollPart


func aims_at_carriable() -> bool:
	if active():
		return false
	var part =  aimed()
	if part != null and (_client_carriable(part) if Net.is_client() else (carriable(part) or CarTrunk.holder(part.ragdoll) != null)):
		return true
	return _trunk_body() != null


func trunk_ready() -> bool:
	if phase != CARRY or fight:
		return false
	var v =  CarTrunk.near_trunk(player)
	return v != null and CarTrunk.refuse(v, player) == ""


func _trunk_body() -> Ragdoll:
	var v =  CarTrunk.near_trunk(player)
	if v == null:
		return null
	var n =  CarTrunk.lid_of(v)
	if not v.panel_gone(n) and v.panel_k(n) < CarTrunk.OPEN_NEED:
		return null
	return CarTrunk.occupant(v)


func _client_carriable(part: DollPart) -> bool:
	var o =  part.ragdoll.get_parent()
	if o is Player:
		return (o as Player).is_dead() or not (o as Player).is_down_awake()
	return Bodies.dead(o) or Bodies.down(o)


func press(op: int) -> void :
	if Net.is_client():
		var w =  NetWriter.new(Net.Msg.CARRY)
		w.u8(op)
		Net.send_server(w.bytes(), true)
		return
	if not RoomRules.can(player, "grab"):
		return
	_press(op)


static func on_request(from: int, r: NetReader) -> void :
	var op =  r.u8()
	if not r.ok or not Net.is_host():
		return
	var np =  NetPlayers.current
	var p: Player = np.player_of(from) if is_instance_valid(np) else null
	if p == null or not RoomRules.allowed(from, "grab"):
		return
	p.carry_ctrl._press(op)


func _press(op: int) -> void :
	match op:
		Op.CARRY:
			if phase == CARRY:
				if not fight:
					var v =  CarTrunk.near_trunk(player)
					if v != null and CarTrunk.refuse(v, player) == "":
						_use_trunk()
					else:
						_start_put()
				return
			if active():
				return
			var part =  aimed()
			if part != null and CarTrunk.holder(part.ragdoll) != null:
				_start_take(part.ragdoll)
			elif part != null and carriable(part) and player.grab._may_haul(part):
				begin(part)
			elif _trunk_body() != null:
				_start_take(_trunk_body())
			elif part != null and part.ragdoll != null and not limp(part.ragdoll) and player.role == Player.Role.LOCAL:
				player._show_hint("只能背起尸体或昏迷的人")
		Op.USE:
			if phase == CARRY and not fight:
				_use_carrying()
			elif phase == IDLE:
				var part =  aimed()
				if part != null and CarTrunk.holder(part.ragdoll) != null:
					_start_take(part.ragdoll)


func _use_carrying() -> void :
	var hit =  player.grab._aim()
	var car =  hit.get("collider") as Vehicle if not hit.is_empty() else null
	if car != null:
		var n =  car.panel_at(player, hit.position)
		if n != "" and CarLidMotion.lid(car, n):
			car.use_at(player, hit.position)
			return
		if n != "":
			return
		if car == CarTrunk.near_trunk(player) and CarTrunk.refuse(car, player) == "":
			_use_trunk()
			return
	_start_put()


func takes_from(hit: Dictionary) -> bool:
	if hit.is_empty() or phase != IDLE:
		return false
	var car =  hit.collider as Vehicle
	if car == null or car != CarTrunk.near_trunk(player) or car.panel_at(player, hit.position) != "":
		return false
	var rd =  CarTrunk.occupant(car)
	if rd == null or CarTrunk.holder(rd) == null:
		return false
	_start_take(rd)
	return true


func use_pressed() -> void :
	if Net.is_client():
		return
	_press(Op.USE)


func begin(part: DollPart) -> bool:
	if phase != IDLE or not carriable(part) or not can_play():
		return false
	_rd = part.ragdoll
	_busy[_rd.get_instance_id()] = player
	_stow_weapons()
	_ghost_on(true)
	player.pickup.stop()
	player.reach.stop(player.avatar.arm_ik)
	_walk_t = 0.0
	_best = INF
	_stuck_t = 0.0
	_t = 0.0
	_ground_y = _feet().y
	_seated = false
	fight = false
	phase = REACH
	return true


func _feet() -> Vector3:
	return player.global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)


func _chest() -> Transform3D:
	var b =  player.ragdoll.body("chestU") if player.ragdoll != null else null
	if b == null:
		var yb =  Basis(Vector3.UP, player.yaw)
		return Transform3D(Basis( - yb.x, Vector3.UP, - yb.z), player.global_position + Vector3.UP * 0.6)
	return b.global_transform.orthonormalized()


func _flat() -> Basis:
	var yb =  Basis(Vector3.UP, player.yaw)
	return Basis( - yb.x, Vector3.UP, - yb.z)


func _carry_xf() -> Transform3D:
	var ch =  _chest()
	var cx =  ch.basis.x
	var cy =  ch.basis.y
	var cz =  ch.basis.z
	var yb =  ( - cz * cos(TILT) - cy * sin(TILT)).normalized()
	var xb =  - cx
	var zb =  xb.cross(yb).normalized()
	xb = yb.cross(zb).normalized()
	return Transform3D(Basis(xb, yb, zb), ch.origin + cx * (SIDE * _side) + cy * ABOVE + cz * AHEAD)


func _thigh_spot(name: String, carry: Transform3D) -> Vector3:
	var ch =  _chest()
	var side =  - THIGH_APART if name == "thighR" else THIGH_APART
	return carry.origin + ch.basis.z * THIGH_AHEAD - ch.basis.y * THIGH_DROP + ch.basis.x * side


func _spine_belly(spine: Vector3, belly: Vector3) -> Basis:
	var y =  spine.normalized()
	var z =  (belly - y * belly.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


func _mirror_x(v: Vector3) -> Vector3:
	return Vector3(v.x * _side, v.y, v.z)


func wrap_hand() -> int:
	return 1 if _side > 0.0 else 0


func free_hand() -> int:
	return 1 - wrap_hand()


func _pick_side() -> void :
	var w =  _rd.body("waist").global_position
	var up =  _rd.body("chestL").global_position - w if _rd.bodies.has("chestL") and not _rd.gone_parts.has("chestL")\
	else w - _rd.body("pelvis").global_position
	_side = 1.0 if up.dot(_flat().x) >= 0.0 else -1.0


func _fold_xf() -> Transform3D:
	var f =  _flat()
	var o =  Vector3(player.global_position.x, _ground_y, player.global_position.z) + f * _mirror_x(FOLD)
	return Transform3D(_spine_belly(f.x * _side, Vector3.DOWN), o)


func _lift_xf(k: float, from: Transform3D, over =  Vector3.INF) -> Transform3D:
	var fold =  _fold_xf()
	var qf =  from.basis.get_rotation_quaternion()
	var qb =  qf.slerp(fold.basis.get_rotation_quaternion(), 0.5 if over.is_finite() else BREAK_TURN)
	var lifted =  over if over.is_finite() else from.origin.lerp(Vector3(fold.origin.x, from.origin.y, fold.origin.z), BREAK_IN) + Vector3.UP * BREAK_UP
	var ch =  _chest()
	var mid =  Transform3D(_spine_belly(ch.basis.x * _side - ch.basis.z, - ch.basis.y), ch.origin + ch.basis * _mirror_x(HEAVE_MID))
	var c =  _carry_xf()
	var land =  Transform3D(Basis(ch.basis.x, - LAND_ROLL) * c.basis, c.origin - Vector3.UP * LAND_DROP)
	return _spline([from, Transform3D(Basis(qb), lifted), fold, mid, land, c], k)


func _spline(keys: Array[Transform3D], k: float) -> Transform3D:
	var n =  keys.size()
	var i =  0
	while i < n - 2 and k >= KEY_T[i + 1]:
		i += 1
	var t0 =  KEY_T[i]
	var span =  KEY_T[i + 1] - t0
	var w =  clampf((k - t0) / span, 0.0, 1.0)
	if i == 0:
		w = w * w * (2.0 - w)
	elif i == n - 2:
		w = 1.0 - (1.0 - w) * (1.0 - w) * (1.0 + w)
	var pi =  maxi(i - 1, 0)
	var qi =  mini(i + 2, n - 1)
	var pre_t =  KEY_T[pi] - t0 if pi < i else - span
	var post_t =  KEY_T[qi] - t0 if qi > i + 1 else span * 2.0
	var a =  keys[i]
	var b =  keys[i + 1]
	var o =  a.origin.cubic_interpolate_in_time(b.origin, keys[pi].origin, keys[qi].origin, w, span, pre_t, post_t)
	var qa =  a.basis.get_rotation_quaternion()
	var q =  qa.spherical_cubic_interpolate_in_time(b.basis.get_rotation_quaternion(), keys[pi].basis.get_rotation_quaternion(), 
		keys[qi].basis.get_rotation_quaternion(), w, span, pre_t, post_t)
	return Transform3D(Basis(q.normalized()), o)


func _lift_k() -> float:
	if phase == LIFT:
		return _t / _len
	if phase == TAKE and _t >= TAKE_REACH:
		return (_t - TAKE_REACH) / LIFT_TIME
	return -1.0


static func _bump(k: float, a: float, top: float, b: float) -> float:
	return _mj((k - a) / (top - a)) * (1.0 - _mj((k - top) / (b - top)))


func _dump_xf(k: float) -> Transform3D:
	var c =  _carry_xf()
	var ch =  _chest()
	var off =  Transform3D(Basis(ch.basis.x, DUMP_PITCH) * c.basis, c.origin + ch.basis * _mirror_x(DUMP_OFF))
	return c.interpolate_with(off, pow(clampf(k, 0.0, 1.0), DUMP_EASE))


func _path(a: Transform3D, mid: Vector3, b: Transform3D, k: float) -> Transform3D:
	var e =  _mj(k)
	var p0 =  a.origin.lerp(mid, e)
	var p1 =  mid.lerp(b.origin, e)
	var q =  a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), e)
	return Transform3D(Basis(q), p0.lerp(p1, e))


func physics(dt: float) -> void :
	if _redraw_t > 0.0:
		_redraw_t -= dt
		if _redraw_t <= 0.0:
			_redraw_now()
	if Net.is_client():
		_mirror(dt)
	elif phase != IDLE:
		_tick(dt)
	_ghost_tick(dt)


func _lost() -> bool:
	var p =  player
	return p.is_down() or p.is_dead() or p.avatar == null or p.zombie or p.prone != Player.Prone.NONE or p.seat != null\
	or p.flying or p.swimming or p.sliding or p.dance.active() or p.climb_ctrl.active() or ChokeHold.busy(p)


func _tick(dt: float) -> void :
	if _lost():
		stop()
		return
	if phase == STOW and _handed:
		_t += dt
		if _t >= _len:
			_finish()
		return
	if target() == null or not whole(_rd) or (_frozen and not _rd.is_dynamic("waist")):
		stop()
		return
	_t += dt
	var awake =  not limp(_rd)
	match phase:
		REACH:
			_tick_reach(dt)
		DOWN:
			if awake:
				stop()
				return
			if _t >= DOWN_TIME:
				_start_lift()
		LIFT:
			var k =  _t / _len
			_move(_lift_xf(k, _from), dt)
			_lift_common(k, dt, awake)
			if _t >= _len:
				phase = CARRY
				_t = 0.0
		CARRY:
			_move(_carry_xf(), dt)
			_car_clear()
			if fight:
				_tick_fight(dt)
				return
			_drive_thighs(dt, 1.0)
			if awake:
				_begin_fight()
		PUT:
			_car_clear()
			if not _dumped:
				_move(_dump_xf(_t / _len / DUMP_AT), dt)
				_drive_thighs(dt, 1.0)
				if _t >= _len * DUMP_AT:
					_dump()
			if _t >= _len:
				_finish()
		STOW:
			if _car == null or not is_instance_valid(_car):
				stop()
				return
			var ks =  _t / (_len * STOW_IN)
			var to =  _car.global_transform * CarTrunk.waist_spot(_car, _rd)
			var lip =  _car.global_transform * CarTrunk.lip(_car) + Vector3.UP * 0.35
			_move(_path(_from, lip, to, ks), dt)
			if ks < 0.7:
				_drive_thighs(dt, 1.0)
			elif not _shackles.is_empty():
				_free_thighs()
			if ks >= 1.0:
				_hand_to_trunk()
		TAKE:
			if _car == null or not is_instance_valid(_car):
				stop()
				return
			var from =  _car.global_transform * _from if _from_car else _from
			if _t < TAKE_REACH:
				_move(from, dt)
			else:
				var k =  (_t - TAKE_REACH) / LIFT_TIME
				var over =  _car.global_transform * CarTrunk.lip(_car) + Vector3.UP * TRUNK_UP
				_move(_lift_xf(k, from, over), dt)
				_lift_common(k, dt, awake)
				if k >= KEY_T[2]:
					_car_clear()
			if _t >= _len:
				phase = CARRY
				_t = 0.0
				_car_ghost_later()


func _lift_common(k: float, dt: float, awake: bool) -> void :
	if k >= THIGH_FROM and _shackles.is_empty():
		_hold_thighs()
	_drive_thighs(dt, 1.0)
	if k >= SEAT_AT and not _seated:
		_seated = true
		_ghost_on()
	if awake and k > 0.5:
		_begin_fight()


func _tick_reach(dt: float) -> void :
	_walk_t += dt
	var w =  _rd.body("waist").global_position
	var f =  _feet()
	var gap =  Vector2(w.x - f.x, w.z - f.z).length() - NEAR
	if gap < _best - PROGRESS:
		_best = gap
		_stuck_t = 0.0
	elif _walk_t > STUCK_FROM:
		_stuck_t += dt
	if not limp(_rd):
		stop()
		return
	if gap <= SLACK or (_stuck_t >= STUCK and gap <= 0.4):
		phase = DOWN
		_t = 0.0
	elif _walk_t >= REACH_MAX or (_stuck_t >= STUCK and gap > 0.4):
		stop()


func _start_lift() -> void :
	var waist =  _rd.body("waist")
	_from = waist.global_transform.orthonormalized()
	_pick_side()
	_freeze()
	_seated = false
	phase = LIFT
	_t = 0.0
	_len = LIFT_TIME


func _freeze() -> void :
	var waist =  _rd.body("waist")
	_last_xf = waist.global_transform.orthonormalized()
	_last_v = Vector3.ZERO
	waist.freeze = true
	_rd.nail("waist", true)
	_rd.wake()
	_frozen = true


func _move(xf: Transform3D, dt: float) -> void :
	var waist =  _rd.body("waist")
	_last_v = (xf.origin - _last_xf.origin) / maxf(dt, 0.0001)
	_last_xf = xf
	waist.global_transform = xf
	_rd.stir()


func _hold_thighs() -> void :
	for n: String in ["thighL", "thighR"]:
		if not _rd.bodies.has(n) or _rd.gone_parts.has(n) or _rd.piece_root(n) != _rd.piece_root("pelvis"):
			continue
		var s =  DollShackle.new(_rd.body(n), Basis.IDENTITY)
		player.grab.add_child(s)
		_shackles.append(s)


func _drive_thighs(dt: float, k: float) -> void :
	if _shackles.is_empty():
		return
	var carry =  _last_xf
	var vel =  player.velocity
	for s: DollShackle in _shackles.duplicate():
		if not is_instance_valid(s) or not s.alive():
			_shackles.erase(s)
			continue
		var want =  _thigh_spot(s.part.part_name, carry)
		var err =  want - s.point()
		var lim =  THIGH_FORCE * k
		s.drive(Basis.IDENTITY, vel + DollShackle.toward(err, THIGH_TOP), Vector3(lim, lim, lim))


func _free_thighs() -> void :
	for s in _shackles:
		if is_instance_valid(s):
			s.queue_free()
	_shackles.clear()


func _begin_fight() -> void :
	if fight:
		return
	fight = true
	_fight_t = 0.0
	_kick_t = 0.0
	if phase != CARRY:
		phase = CARRY
		_t = 0.0


func _tick_fight(dt: float) -> void :
	_fight_t += dt
	_drive_thighs(dt, FIGHT_HOLD)
	_kick_t -= dt
	if _kick_t <= 0.0:
		_kick_t = KICK_EVERY
		_kick_side = - _kick_side
		var wb =  _rd.body("waist").global_basis.orthonormalized()
		var back =  - _chest().basis.z
		for n: String in LEGS:
			if not _rd.bodies.has(n) or _rd.gone_parts.has(n):
				continue
			var s =  _kick_side * (1.0 if n.ends_with("L") else -1.0) * (1.4 if n.begins_with("shin") else 1.0)
			_rd.body(n).angular_velocity += wb.x * KICK_SPIN * s
		for n: String in ["farmL", "farmR", "handL", "handR"]:
			if _rd.bodies.has(n) and not _rd.gone_parts.has(n):
				_rd.body(n).linear_velocity += ( - back + Vector3.UP * 0.4).normalized() * ARM_PUSH * randf_range(0.7, 1.2)
		for n: String in ["chestU", "head"]:
			if _rd.bodies.has(n) and not _rd.gone_parts.has(n):
				_rd.body(n).angular_velocity += wb.x * ARCH * randf_range(-0.4, 1.0)
	if _fight_t >= STRUGGLE_TIME:
		_shove_off()


func _shove_off() -> void :
	var ch =  _chest()
	var rd =  _rd
	var off =  - ch.basis.z * OFF_BACK + Vector3.UP * OFF_UP + ch.basis.x * (OFF_SIDE * _side)
	var spin =  - ch.basis.x * OFF_SPIN
	_release(off, spin)
	var fwd =  ch.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else _flat().z
	if rd != null and rd.bodies.has("chestU"):
		NpcEvents.struck(rd.get_parent() as Node3D, player.ragdoll.body("chestU"), rd.part_position("chestU"))
	Sfx.play_at(player, Shove.SOUND, Shove.SOUND_DB, "impact")
	if player.role == Player.Role.LOCAL:
		player.shake.add(Shove.SHAKE * 2.0)
	_finish(SHOVE_REDRAW)
	player.velocity += fwd * SHOVE_PUSH


func _release(add_v: Vector3, spin: Vector3) -> void :
	_free_thighs()
	if target() == null:
		_frozen = false
		return
	if _frozen:
		var waist =  _rd.body("waist")
		waist.freeze = not _rd.is_dynamic("waist")
		_rd.nail("waist", false)
		_frozen = false
		if not waist.freeze:
			waist.linear_velocity = _last_v
			waist.angular_velocity = Vector3.ZERO
	if add_v != Vector3.ZERO or spin != Vector3.ZERO:
		var c =  _rd.body("waist").global_position
		for n in _rd.attached_parts():
			var b =  _rd.bodies[n] as DollPart
			if b == null or b.freeze:
				continue
			b.linear_velocity += add_v + spin.cross(b.global_position - c)
			b.angular_velocity += spin
	_ghost_t = 0.0
	_ghost_rd = _rd


func _start_put() -> void :
	if phase != CARRY or target() == null:
		return
	_from = _last_xf
	_dumped = false
	phase = PUT
	_t = 0.0
	_len = PUT_TIME


func _dump() -> void :
	_dumped = true
	var ch =  _chest()
	_release(ch.basis * DUMP_V, ch.basis * DUMP_SPIN)


func _use_trunk() -> void :
	var hit =  player.grab._aim()
	var car =  hit.get("collider") as Vehicle if not hit.is_empty() else null
	if car == null:
		car = CarTrunk.near_trunk(player)
	if car == null:
		return
	var why =  CarTrunk.refuse(car, player)
	if why != "":
		if player.role == Player.Role.LOCAL:
			player._show_hint(why)
		return
	_car = car
	_from = _last_xf
	_handed = false
	_car_ghost_on()
	phase = STOW
	_t = 0.0
	_len = STOW_TIME


func _hand_to_trunk() -> void :
	var rd =  _rd
	var car =  _car
	_free_thighs()
	if _frozen:
		_rd.nail("waist", false)
		_frozen = false
	var keep =  _car_ghost.duplicate()
	_car_ghost.clear()
	_ghost_on(true)
	_ghost_t = 0.0
	_ghost_rd = rd
	_busy.erase(rd.get_instance_id())
	_net_rd = rd
	_rd = null
	_handed = true
	CarTrunk.of(car, true).stow(rd, keep)


func _start_take(rd: Ragdoll) -> void :
	if phase != IDLE or not can_play():
		return
	var tr =  CarTrunk.holder(rd)
	if tr == null or not is_instance_valid(tr.car):
		return
	var why =  CarTrunk.refuse_take(tr.car, player)
	if why != "":
		if player.role == Player.Role.LOCAL:
			player._show_hint(why)
		return
	_rd = rd
	_busy[_rd.get_instance_id()] = player
	_car = tr.car
	_stow_weapons()
	player.pickup.stop()
	player.reach.stop(player.avatar.arm_ik)
	_car_ghost = tr.take(rd)
	_from = _car.global_transform.affine_inverse() * rd.body("waist").global_transform.orthonormalized()
	_from_car = true
	_back_from = Vector3.INF
	_pick_side()
	_freeze()
	_ghost_on(true)
	_ground_y = _feet().y
	_seated = false
	fight = false
	phase = TAKE
	_t = 0.0
	_len = TAKE_REACH + LIFT_TIME


func _car_ghost_on() -> void :
	_car_ghost.clear()
	if _car == null or target() == null:
		return
	for n: String in _rd.bodies:
		var b =  _rd.bodies[n] as PhysicsBody3D
		b.add_collision_exception_with(_car)
		_car.add_collision_exception_with(b)
		_car_ghost.append(b)


func _car_ghost_later() -> void :
	_from_car = false
	_car_clear()


func _backing() -> Vector3:
	if _car == null or not is_instance_valid(_car) or not _overlaps_car():
		return Vector3.ZERO
	var at =  player.global_position
	if not _back_from.is_finite():
		_back_from = at
	if Vector2(at.x - _back_from.x, at.z - _back_from.z).length() >= BACK_MAX:
		return Vector3.ZERO
	var lip =  _car.global_transform * CarTrunk.lip(_car)
	var away =  Vector3(at.x - lip.x, 0.0, at.z - lip.z)
	if away.length() < 0.05:
		away = - _flat().z
	return away.normalized() * BACK_SPEED


func _car_clear() -> void :
	if _car_ghost.is_empty():
		return
	if _car == null or not is_instance_valid(_car) or not _car.is_inside_tree():
		_car_ghost_off()
		return
	for b in _car_ghost.duplicate():
		if not is_instance_valid(b):
			_car_ghost.erase(b)
		elif not _hits_car(b):
			b.remove_collision_exception_with(_car)
			_car.remove_collision_exception_with(b)
			_car_ghost.erase(b)


func _overlaps_car() -> bool:
	if _car == null or not is_instance_valid(_car) or not _car.is_inside_tree():
		return false
	for b in _car_ghost:
		if is_instance_valid(b) and _hits_car(b):
			return true
	return false


func _hits_car(b: PhysicsBody3D) -> bool:
	var space =  _car.get_world_3d().direct_space_state
	var q =  PhysicsShapeQueryParameters3D.new()
	q.collision_mask = _car.collision_layer
	var ex =  player.self_rids()
	for rd: Ragdoll in [_rd, _ghost_rd]:
		if rd != null and is_instance_valid(rd):
			ex.append_array(rd.rids())
	q.exclude = ex
	for c in b.get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.disabled or cs.shape == null:
			continue
		q.shape = cs.shape
		q.transform = cs.global_transform
		for h in space.intersect_shape(q, 16):
			if h.collider == _car:
				return true
	return false


func _car_ghost_off() -> void :
	if _car != null and is_instance_valid(_car):
		for b in _car_ghost:
			if is_instance_valid(b):
				b.remove_collision_exception_with(_car)
				_car.remove_collision_exception_with(b)
	_car_ghost.clear()


func _finish(delay =  0.0) -> void :
	if _rd != null:
		_busy.erase(_rd.get_instance_id())
	phase = IDLE
	fight = false
	_crouch = false
	_t = 0.0
	_from_car = false
	_back_from = Vector3.INF
	_dumped = false
	_handed = false
	_net_rd = null
	if delay > 0.0 and _redraw != null:
		_redraw_t = delay
	else:
		_redraw_now()


func stop() -> void :
	if phase == IDLE:
		return
	_release(Vector3.ZERO, Vector3.ZERO)
	if _car_ghost.size() > 0 and _ghost_rd == null:
		_car_ghost_off()
	_finish()
	_rd = null
	drop_pose()


func _ghost_on(full =  false) -> void :
	_ghost_off()
	if target() == null:
		return
	var mine =  player.ragdoll.bodies if player.ragdoll != null else {}
	for n: String in _rd.bodies:
		var b =  _rd.bodies[n] as PhysicsBody3D
		b.add_collision_exception_with(player)
		player.add_collision_exception_with(b)
		_ghost.append(b)
		for m: String in mine:
			if not full and ((UPPER.has(n) and BACKS.has(m)) or (DANGLE.has(n) and LEGS.has(m))):
				continue
			var o =  mine[m] as PhysicsBody3D
			b.add_collision_exception_with(o)
			o.add_collision_exception_with(b)
			_ghost_pairs.append([b, o])
	_ghost_t = -1.0
	_ghost_rd = _rd


func _ghost_tick(dt: float) -> void :
	if _ghost_t < 0.0:
		return
	_ghost_t += dt
	if not _car_ghost.is_empty():
		if _ghost_t >= GHOST_MAX:
			_car_ghost_off()
		else:
			_car_clear()
	if _ghost_t < GHOST_KEEP:
		return
	if _ghost_t < GHOST_MAX and _touching():
		return
	_ghost_off()
	_car_ghost_off()


func _touching() -> bool:
	if player._shape == null or not player.is_inside_tree() or _ghost_rd == null or not is_instance_valid(_ghost_rd):
		return false
	var now =  player._shape.shape as CapsuleShape3D
	if now == null:
		return false
	var cap =  CapsuleShape3D.new()
	cap.radius = now.radius + 0.04
	cap.height = now.height + 0.08
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.transform = player._shape.global_transform
	q.collide_with_areas = false
	for hit in player.get_world_3d().direct_space_state.intersect_shape(q, 24):
		var dp =  hit.collider as DollPart
		if dp != null and dp.ragdoll == _ghost_rd:
			return true
		if _car != null and hit.collider == _car and not _car_ghost.is_empty():
			return true
	return false


func _ghost_off() -> void :
	for b in _ghost:
		if is_instance_valid(b):
			b.remove_collision_exception_with(player)
			player.remove_collision_exception_with(b)
	for pr: Array in _ghost_pairs:
		var a =  pr[0] as PhysicsBody3D
		var o =  pr[1] as PhysicsBody3D
		if is_instance_valid(a) and is_instance_valid(o):
			a.remove_collision_exception_with(o)
			o.remove_collision_exception_with(a)
	_ghost.clear()
	_ghost_pairs.clear()
	_ghost_t = -1.0
	_ghost_rd = null


func _stow_weapons() -> void :
	var p =  player
	_redraw = _redraw if _redraw_t > 0.0 else null
	_redraw_t = 0.0
	_stowed = true
	var w =  p.weapon
	if w == null:
		return
	p._switch_to = -1
	if w.equipped:
		w.stop_clip()
		_redraw = w
		w.toggle_equip()
	w.trigger = false
	w.ads = false


func _redraw_now() -> void :
	var p =  player
	_redraw_t = 0.0
	var w =  _redraw
	_redraw = null
	_stowed = false
	if w == null or not is_instance_valid(w) or p.is_down() or p.is_dead() or w != p.weapon or w.equipped or p._switch_to >= 0:
		return
	if w.can_draw() and p.can_hold_now(w):
		w.equipped = true


func keep_stowed() -> void :
	if not _stowed:
		return
	var w =  player.weapon
	if w != null and w.equipped:
		w.toggle_equip()
	player._switch_to = -1


func _phase_len() -> float:
	match phase:
		REACH:
			return REACH_MAX
		DOWN:
			return DOWN_TIME
		CARRY:
			return STRUGGLE_TIME
	return maxf(_len, 0.01)


func write_net(w: NetWriter) -> void :
	var rd =  target() if target() != null else _net_rd
	var id =  Net.entity_of(rd.get_parent()) if rd != null else 0
	if phase == IDLE or id == 0:
		w.u8(0)
		return
	w.u8(phase | (8 if fight else 0) | (16 if _crouch else 0) | (32 if _side < 0.0 else 0))
	w.u16(id)
	var tt =  _fight_t if phase == CARRY else _t
	w.u8(clampi(roundi(tt / _phase_len() * 255.0), 0, 255))
	w.u8(clampi(roundi(_len * 50.0), 0, 255))


static func read_net(r: NetReader) -> Dictionary:
	var f =  r.u8()
	var d =  {"phase": f & 7, "fight": f & 8 != 0, "crouch": f & 16 != 0, "side": -1.0 if f & 32 != 0 else 1.0}
	if f & 7 == IDLE:
		return d
	d["id"] = r.u16()
	d["progress"] = float(r.u8()) / 255.0
	d["len"] = float(r.u8()) / 50.0
	return d


func _take_net(d: Dictionary, dt: float) -> int:
	var ph: int = int(d.get("phase", IDLE))
	var was =  phase
	fight = bool(d.get("fight", false))
	_crouch = bool(d.get("crouch", false))
	_side = float(d.get("side", 1.0))
	if ph == IDLE:
		if phase != IDLE:
			phase = IDLE
			_rd = null
			drop_pose()
		return was
	var e: NetEntity = Net.entities.get(int(d.get("id", 0)))
	var o: Node = e.node if e != null and is_instance_valid(e.node) else null
	var rd: Ragdoll = null
	if o is TrainingDummy:
		rd = (o as TrainingDummy).ragdoll
	elif o is Player:
		rd = (o as Player).ragdoll
	_rd = rd
	_len = maxf(float(d.get("len", 1.0)), 0.01)
	if ph != phase:
		phase = ph
		_t = float(d.get("progress", 0.0)) * _phase_len()
	else:
		_t += dt
	return was


func _mirror(dt: float) -> void :
	var was_fight =  fight
	var was =  _take_net(net, dt)
	if was == IDLE and phase != IDLE:
		_stow_weapons()
	elif was != IDLE and phase == IDLE:
		if was_fight and _redraw != null:
			_redraw_t = SHOVE_REDRAW
		else:
			_redraw_now()
	if phase != IDLE:
		keep_stowed()


func show_net(a: Dictionary, _b: Dictionary, _k: float) -> void :
	_take_net(a, player.get_process_delta_time())


func apply(dt: float) -> void :
	var av =  player.avatar
	if av == null or av.arm_ik == null or av.pickup_pose == null:
		drop_pose()
		return
	if phase == IDLE or (target() == null and not _cached()):
		_fade(dt)
		return
	var w =  _weights()
	_pick = float(w.pick)
	_wrap = float(w.wrap)
	var sup: Array = w.sup
	var top: Array = w.top
	if _pick <= 0.0 and _wrap <= 0.0 and float(sup[0]) + float(sup[1]) + float(top[0]) + float(top[1]) <= 0.0:
		_fade(dt)
		return
	_pose(dt, w)


func _cached() -> bool:
	var k =  _t / maxf(_len, 0.01)
	return (phase == PUT and k >= DUMP_AT) or (phase == STOW and k >= STOW_IN)


func _weights() -> Dictionary:
	var w =  {"pick": 0.0, "sup": [0.0, 0.0], "top": [0.0, 0.0], "wrap": 0.0}
	var k =  _t / maxf(_len, 0.01)
	match phase:
		DOWN:
			var e =  _mj(_t / DOWN_TIME)
			w.pick = e
			w.sup = [e, e]
		LIFT:
			_lift_w(w, _t / LIFT_TIME)
		TAKE:
			if _t < TAKE_REACH:
				var e =  _mj(_t / TAKE_REACH)
				w.pick = e
				w.sup = [e, e]
			else:
				_lift_w(w, (_t - TAKE_REACH) / LIFT_TIME)
		CARRY:
			w.wrap = 1.0
		PUT:
			w.wrap = 1.0 - _mj((k - DUMP_AT) / 0.4)
		STOW:
			var out =  1.0 - _mj((k - STOW_IN) / (0.95 - STOW_IN))
			w.pick = 0.8 * _mj(k / 0.3) * out
			var first =  _mj(k / 0.25) * out
			var second =  _mj((k - 0.3) / 0.2) * out
			w.top = [second, first] if wrap_hand() == 0 else [first, second]
			w.wrap = 1.0 - _mj((k - 0.22) / 0.2)
	return w


func _lift_w(w: Dictionary, k: float) -> void :
	w.pick = 1.0 - _mj((k - 0.4) / 0.22)
	var early =  1.0 - _mj((k - 0.64) / 0.14)
	var late =  1.0 - _mj((k - 0.7) / 0.14)
	w.sup = [late, early] if wrap_hand() == 0 else [early, late]
	w.wrap = _mj((k - 0.64) / 0.16)


func _fade(dt: float) -> void :
	_lean_off()
	if not _posed:
		return
	var pose =  player.avatar.pickup_pose
	if player.pickup.active() or player.haul.active():
		_posed = false
		return
	pose.weight = move_toward(pose.weight, 0.0, dt / FADE_TIME)
	if pose.weight <= 0.0:
		drop_pose()


func drop_pose() -> void :
	_lean_off()
	if not _posed:
		return
	_posed = false
	var pose =  player.avatar.pickup_pose if player.avatar != null else null
	if pose != null and not player.pickup.active() and not player.haul.active():
		pose.both = false
		pose.end()


func _hand_at(g: Vector3, body: Basis, sh: Vector3, a: int) -> Transform3D:
	var fwd =  Vector3(g.x - sh.x, 0.0, g.z - sh.z)
	fwd = fwd.normalized() if fwd.length() > 0.05 else body.z
	var fingers =  (fwd * 0.55 + Vector3.DOWN * 0.85).normalized()
	var back =  (Vector3.UP - fingers * fingers.y).normalized()
	var z =  - fingers
	var basis =  Basis(back.cross(z), back, z).orthonormalized()
	var across =  body.x * (APART * (1.0 if a == 1 else -1.0))
	return Transform3D(basis, g + across + back * PALM - fingers * KNUCKLE)


func _hand_under(g: Vector3, body: Basis, sh: Vector3) -> Transform3D:
	var fwd =  Vector3(g.x - sh.x, 0.0, g.z - sh.z)
	fwd = fwd.normalized() if fwd.length() > 0.05 else body.z
	var fingers =  (fwd + Vector3.UP * 0.2).normalized()
	var back =  (Vector3.DOWN - fingers * fingers.dot(Vector3.DOWN)).normalized()
	var z =  - fingers
	return Transform3D(Basis(back.cross(z), back, z).orthonormalized(), g + back * PALM - fingers * KNUCKLE)


func _under(a: int, body: Basis) -> Vector3:
	var side =  -1.0 if a == 0 else 1.0
	return _rd.body("waist").global_position + body.x * (UNDER_SIDE * side) + Vector3.DOWN * UNDER


func _wrap_at() -> Transform3D:
	var ch =  _chest()
	var cx =  ch.basis.x
	var cy =  ch.basis.y
	var cz =  ch.basis.z
	var n =  "thighR" if _side > 0.0 else "thighL"
	var inner =  _rd.body(n) if _rd.bodies.has(n) and not _rd.gone_parts.has(n) else _rd.body("pelvis")
	var at =  inner.global_position + cz * 0.11 - cy * 0.03
	var basis =  Basis(cy, cz, cx) if _side > 0.0 else Basis( - cy, cz, - cx)
	return Transform3D(basis.orthonormalized(), at)


func _pose(dt: float, w: Dictionary) -> void :
	var ik: SkeletonModifier3D = player.avatar.arm_ik
	var pose =  player.avatar.pickup_pose
	if not ik.active:
		ik.active = true
		ik.arm_weight = 0.0
		ik.twist_weight = 0.0
		ik.recoil_lean = 0.0
		ik.recoil_twist = 0.0
	var k_arm =  clampf(float(ik.arm_weight), 0.0, 1.0)
	var k_now: Array[float] = [k_arm * float(ik.arm_weights[0]), k_arm * float(ik.arm_weights[1])]
	var body =  _flat()
	var frame =  Transform3D(body, _feet())
	var inv =  frame.affine_inverse()
	var s0: Vector3 = ik.animated_shoulder(0)
	var s1: Vector3 = ik.animated_shoulder(1)
	var sh =  (s0 + s1) * 0.5
	var live =  target() != null and not _cached()
	var wrap =  float(w.wrap)
	var wrap_xf =  _wrap_at() if live and wrap > 0.0 else Transform3D.IDENTITY
	var aim =  Vector3.ZERO
	var aim_w =  0.0
	var used: Array[float] = [0.0, 0.0]
	for a in 2:
		var home: Transform3D = ik.hand_sockets[a]
		var home_pole: Vector3 = ik.pole_dirs[a]
		if k_now[a] < 0.999:
			home = ik.animated_socket(a).interpolate_with(home, k_now[a])
			home_pole = ik.animated_pole(a).lerp(home_pole, k_now[a])
		var side =  -1.0 if a == 1 else 1.0
		var sw =  float((w.sup as Array)[a])
		var tw =  float((w.top as Array)[a])
		var rw =  wrap if a == wrap_hand() else 0.0
		var hw =  maxf(maxf(sw, tw), rw)
		var want =  home
		var pole =  home_pole
		if hw > 0.0:
			var grip: Transform3D
			if live:
				grip = _hand_under(_under(a, body), body, sh) if sw > 0.0 else Transform3D.IDENTITY
				if tw > 0.0:
					var t =  _hand_at(_rd.body("waist").global_position + Vector3.UP * TOP, body, sh, a)
					grip = t if sw <= 0.0 else grip.interpolate_with(t, tw / (sw + tw))
				if rw > 0.0:
					grip = wrap_xf if sw + tw <= 0.0 else grip.interpolate_with(wrap_xf, rw / (sw + tw + rw))
				_cache[a] = inv * grip
			else:
				grip = frame * _cache[a]
			var wp =  (body * _mirror_x(WRAP_POLE)).normalized()
			var pp =  (body * Vector3(PICK_POLE.x * - side, PICK_POLE.y, PICK_POLE.z)).normalized()
			var gp =  pp.lerp(wp, rw / maxf(sw + tw + rw, 0.001)) if rw > 0.0 else pp
			want = Transform3D(Basis(Quaternion(home.basis.orthonormalized()).slerp(Quaternion(grip.basis.orthonormalized()), hw)), home.origin.lerp(grip.origin, hw))
			pole = home_pole.lerp(gp, hw)
			if sw + tw > 0.0:
				aim += (grip.origin + grip.basis.z * WRIST) * (sw + tw)
				aim_w += sw + tw
		ik.hand_sockets[a] = want
		ik.pole_dirs[a] = pole.normalized() if pole.length_squared() > 1e-06 else home_pole
		used[a] = hw
	ik.arm_weight = 1.0
	for a in 2:
		ik.arm_weights[a] = lerpf(k_now[a], 1.0, _mj(used[a] / WEIGHT_IN))
	var lk =  _lift_k()
	var lean =  LEAN * wrap
	if lk >= 0.0:
		lean += LAND_SAG * _bump(lk, 0.66, 0.78, 1.0) - LIFT_BACK * _bump(lk, 0.22, 0.46, 0.66)
	_lean(ik, lean)
	var pick =  float(w.pick)
	if aim_w > 0.0:
		_cache_aim = inv * (aim / aim_w)
	if pick <= 0.0:
		if _posed and pose.weight > 0.0:
			pose.weight = move_toward(pose.weight, 0.0, dt / FADE_TIME)
			if pose.weight > 0.0:
				return
		if _posed:
			_posed = false
			if not player.pickup.active() and not player.haul.active():
				pose.both = false
				pose.end()
		return
	if not _posed:
		_posed = true
		pose.begin()
	pose.active = true
	pose.weight = pick
	pose.limit = 1.0
	pose.arm = 1
	pose.both = true
	pose.reach = float(ik.arm_reach[1])
	pose.target = frame * _cache_aim
	pose.stance = 0.0


func _lean(ik: SkeletonModifier3D, v: float) -> void :
	var now =  float(ik.body_lean)
	if is_equal_approx(now, _lean_left):
		now -= _lean_add
	_lean_add = v
	_lean_left = now + v
	ik.body_lean = _lean_left


func _lean_off() -> void :
	if _lean_add == 0.0:
		return
	var ik: SkeletonModifier3D = player.avatar.arm_ik if player.avatar != null else null
	if ik != null and is_equal_approx(float(ik.body_lean), _lean_left):
		ik.body_lean = float(ik.body_lean) - _lean_add
	_lean_add = 0.0
	_lean_left = 0.0
