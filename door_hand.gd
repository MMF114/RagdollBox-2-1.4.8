class_name DoorHand
extends RefCounted

enum Act{PUSH, PULL, CLOSE, LOCKED}
enum Result{NONE, OPENED, LOCKED, BUSY, LOST, CUT}
enum Phase{NONE, GO, HOLD, AFTER}

const RANGE =  1.6
const ARM_PARTS =  [["uarmL", "farmL", "handL"], ["uarmR", "farmR", "handR"]]
const PROBE_R =  0.28
const PROBE_H =  1.2
const CANCEL_MOVE =  0.6
const IDLE_MOVE =  0.2
const GO_MAX =  4.0
const HOLD_MAX =  2.5
const ARRIVE =  0.05
const SLOW_IN =  0.5
const STEER_K =  0.85
const NEAR_STAND =  0.3
const REACH_FROM =  0.3
const GRIP_ON =  0.14
const LET_OVER =  0.14
const BODY_R =  0.42
const BODY_R_NPC =  0.52
const CLEAR =  0.34
const KEEP =  0.3
const LOOK =  0.18
const AFTER_T =  1.6
const PUSH_RATE =  Vector2(1.6, 2.9)
const PUSH_LET =  deg_to_rad(60.0)
const PUSH_SIDE =  0.06
const PULL_RATE =  1.5
const PULL_MAX =  deg_to_rad(35.0)
const CLOSE_RATE =  3.2
const CLOSE_PULL_RATE =  2.6
const CLOSE_ARC =  deg_to_rad(40.0)
const CLOSE_LET =  deg_to_rad(9.0)
const EXIT_V =  1.4
const FOLLOW_D =  0.42
const FOLLOW_LEAD =  deg_to_rad(14.0)
const EXIT_PAD =  0.12
const ROOM_T =  0.12
const LOCK_BACK =  0.5
const LEAD_T =  0.1
const LEAD_BIAS =  deg_to_rad(1.2)
const FOLLOW_AHEAD =  0.02
const LAG_MAX =  1.2
const MOVED =  deg_to_rad(1.0)
const ENTER_WAIT =  2.0

var door: Door
var act =  Act.PUSH
var inside =  false
var right =  false
var spot =  0
var phase =  Phase.NONE
var t =  0.0
var ai =  false
var result =  Result.NONE
var last: Door
var hold_at =  -1.0
var drive_at =  -1.0
var let_at =  -1.0
var _shown =  false
var _driving =  false
var _th0 =  0.0
var _rate =  0.0
var _lag =  0.0
var _face_set =  false
var _free =  false
var _from_out =  false
var _g_kind =  Door.GRIP_LEVER
var _g_fin =  false
var _tl: DoorMotion
var _tt =  0.0
var _tl_on =  false
var _wait =  0.0
var _lock_door: Door
var _lock_t =  -1.0
var _probe: PhysicsShapeQueryParameters3D


static func opener(by: Object) -> Player:
	if by is Player:
		return by as Player
	if by is Npc:
		return (by as Npc).hands
	return null


static func body_of(p: Player) -> Node3D:
	if p is NpcHands:
		return (p as NpcHands).npc
	return p


func busy() -> bool:
	return phase != Phase.NONE


func touching() -> bool:
	return (phase == Phase.HOLD and _driving) or (_tl != null and _tl_on)


func owns_body() -> bool:
	return _tl != null


static func _armed(p: Player) -> bool:
	var w =  p.weapon
	return w != null and w.equipped and not (w is FPFists)


static func choose(p: Player, d: Door) -> Dictionary:
	if p == null or d == null or not is_instance_valid(d) or not d.hung() or not d.is_inside_tree():
		return {}
	var b =  body_of(p)
	if b == null or p.is_down() or p.avatar == null:
		return {}
	var pos =  b.global_position
	var in_side =  d.inside(pos)
	var a =  Act.PULL if in_side else Act.PUSH
	var near: Array = [d.grip_closed(in_side)]
	if d.closing_use():
		a = Act.CLOSE
		var lp =  d._closed.affine_inverse() * pos
		var room =  in_side
		in_side = room and Vector2(lp.x, lp.z).dot(Vector2( - sin(d.angle()), cos(d.angle()))) + d.size.z * 0.5 > 0.0
		near = [d.grip_xf(Door.GRIP_LEVER, in_side).origin, d.grip_xf(Door.GRIP_EDGE, in_side).origin]
		if not room:
			near.append(d.grip_closed(false))
	elif d.latched and d.locked() and not in_side:
		a = Act.LOCKED
	var best =  INF
	for g in near:
		best = minf(best, Vector2(pos.x - (g as Vector3).x, pos.z - (g as Vector3).z).length())
	if best > RANGE:
		return {}
	var r =  false
	if not HandReach.hand_ok(p, 1):
		if HandReach.hand_ok(p, 0) and not _armed(p):
			r = true
		else:
			return {}
	return {"act": a, "inside": in_side, "right": r}


static func polar(r: float, deg: float) -> Vector3:
	return Vector3(r * cos(deg_to_rad(deg)), 0.0, r * sin(deg_to_rad(deg)))


static func push_lane(d: Door, gx: float) -> float:
	return clampf(gx - PUSH_SIDE, d.size.x * 0.45, d.size.x * 0.75)


func _clear_at(p: Player, d: Door, local: Vector3) -> bool:
	if _probe == null:
		_probe = PhysicsShapeQueryParameters3D.new()
		var cap =  CapsuleShape3D.new()
		cap.radius = PROBE_R
		cap.height = PROBE_H
		_probe.shape = cap
		_probe.collision_mask = 1
	var at =  d._closed.orthonormalized() * local
	_probe.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.25 + PROBE_H * 0.5))
	var ex =  p.self_rids()
	ex.append(d.get_rid())
	_probe.exclude = ex
	return p.get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()


func _spot(p: Player, d: Door, ch: Dictionary) -> int:
	var a =  int(ch.act)
	var g =  d._closed.affine_inverse() * d.grip_closed(bool(ch.inside))
	if a == Act.PUSH:
		return 0 if _clear_at(p, d, Vector3(push_lane(d, g.x), 0.0, 0.7)) else -1
	if a == Act.PULL and p is NpcHands:
		for at in DoorMotion.pull_spots(d, g):
			if not _clear_at(p, d, at):
				return -1
	return 0


func can_use(p: Player, d: Door) -> bool:
	var ch =  choose(p, d)
	return not ch.is_empty() and _spot(p, d, ch) >= 0


func rows(p: Player, d: Door) -> Array:
	if p == null or d == null or not d.hung() or busy():
		return []
	var b =  body_of(p)
	var in_side =  d.inside(b.global_position)
	var out: Array = []
	var ch =  choose(p, d)
	if not ch.is_empty() and _spot(p, d, ch) >= 0:
		match int(ch.act):
			Act.CLOSE:
				out.append([Keys.short("use"), "关门"])
			Act.LOCKED:
				out.append([Keys.short("use"), "已上锁"])
			_:
				out.append([Keys.short("use"), "开门"])
	if in_side and d.latched and not d.strike_broken and can_lock(p, d):
		out.append([Keys.short("launch"), "开锁" if d.bolt else "锁门"])
	return out


static func can_lock(p: Player, d: Door) -> bool:
	if p == null or d == null or not d.hung() or p.is_down():
		return false
	var b =  body_of(p)
	var at =  d.thumb_point(true) if d.inside(b.global_position) else d.handle_point(false)
	return Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() < 0.9


func use(p: Player, d: Door) -> bool:
	if phase == Phase.GO or phase == Phase.HOLD:
		if Net.authority():
			abort(p)
		return true
	return begin(p, d, false)


func begin(p: Player, d: Door, by_ai: bool) -> bool:
	if not Net.authority() or phase == Phase.GO or phase == Phase.HOLD:
		return false
	var ch =  choose(p, d)
	if ch.is_empty() or (by_ai and int(ch.act) == Act.CLOSE):
		return false
	var sp =  _spot(p, d, ch)
	if sp < 0:
		return false
	_start(p, d, int(ch.act), bool(ch.inside), bool(ch.right), sp)
	if _free and not _armed(p) and HandReach.hand_ok(p, 0) and HandReach.hand_ok(p, 1):
		right = _near_arm(p) == 0
	ai = by_ai
	NetItems.door_hand(p, d, act, inside, right, true, spot)
	return true


func _start(p: Player, d: Door, a: int, in_side: bool, r: bool, sp =  0) -> void :
	if p.reach.gripping():
		p.reach.let_go(true)
	door = d
	last = d
	act = a
	inside = in_side
	right = r
	spot = sp
	phase = Phase.GO
	t = 0.0
	hold_at = -1.0
	drive_at = -1.0
	let_at = -1.0
	_driving = false
	_rate = 0.0
	_lag = 0.0
	_th0 = d.angle()
	_shown = false
	result = Result.NONE
	_free = not (p is NpcHands) and (a == Act.PULL or a == Act.CLOSE)
	_from_out = (d._closed.affine_inverse() * body_of(p).global_position).z < 0.0
	_g_kind = Door.GRIP_LEVER
	_g_fin = a == Act.PULL or (a == Act.LOCKED and in_side) or (a == Act.CLOSE and in_side)
	if a == Act.CLOSE:
		var bp =  body_of(p).global_position
		var lv =  d.grip_xf(Door.GRIP_LEVER, _g_fin).origin
		var ed =  d.grip_xf(Door.GRIP_EDGE, _g_fin).origin
		var edge_near =  Vector2(ed.x - bp.x, ed.z - bp.z).length() < Vector2(lv.x - bp.x, lv.z - bp.z).length() - 0.1
		if edge_near or ( not _g_fin and not _from_out):
			_g_kind = Door.GRIP_EDGE
	_tl = null
	if a == Act.PULL and p is NpcHands:
		var b =  body_of(p)
		var vel =  (b as CharacterBody3D).velocity if b is CharacterBody3D else Vector3.ZERO
		_tl = DoorMotion.build(d, p.avatar, in_side, DoorMotion.Act.PULL, r, sp, DoorMotion.NPC_SPEED, vel)
		_tt = 0.0
		_tl_on = false
		_wait = 0.0
		p.reach.stop(p.avatar.arm_ik)


func _near_arm(p: Player) -> int:
	var ik =  p.avatar.arm_ik if p.avatar != null else null
	if ik == null:
		return 1
	var g =  grip_now().origin
	var d0 =  (ik.animated_shoulder(0) as Vector3).distance_to(g)
	var d1 =  (ik.animated_shoulder(1) as Vector3).distance_to(g)
	return 0 if d0 < d1 - 0.02 else 1


func show(p: Player, d: Door, a: int, in_side: bool, r: bool, on: bool, sp =  0) -> void :
	if not on:
		if phase == Phase.GO or phase == Phase.HOLD:
			_let(p)
		return
	if d == null or not is_instance_valid(d) or p.avatar == null:
		return
	_start(p, d, a, in_side, r, sp)
	_shown = true


func abort(p: Player) -> void :
	if phase == Phase.NONE:
		return
	result = Result.CUT
	if not _shown and door != null and (phase == Phase.GO or phase == Phase.HOLD):
		NetItems.door_hand(p, door, act, inside, right, false, spot)
	_end(p)


func _end(p: Player) -> void :
	if _tl != null and p.avatar != null and p.avatar.car_transit != null:
		p.avatar.car_transit.weight = 0.0
	_tl = null
	var b =  body_of(p)
	if door != null and is_instance_valid(door) and b != null and not _shown:
		door.hand_off(b)
	if p.reach.gripping():
		p.reach.let_go(true)
	_unface(p)
	phase = Phase.NONE
	door = null
	_shown = false
	_driving = false
	_rate = 0.0


func _arm() -> int:
	return 0 if right else 1


func _lead() -> float:
	var face =  1.0 if _g_fin else -1.0
	var r =  maxf(door.angular_velocity.dot(door.axis()) * face, _rate * face)
	if r <= 0.0:
		return 0.0
	return (r * LEAD_T + LEAD_BIAS) * face


func grip_now() -> Transform3D:
	if door == null or not is_instance_valid(door):
		return Transform3D.IDENTITY
	var xf =  door.grip_xf(_g_kind, _g_fin)
	var ld =  _lead()
	if ld == 0.0:
		return xf
	var c =  door._closed.orthonormalized()
	return c * Transform3D(Basis(Vector3.DOWN, ld), Vector3.ZERO) * c.affine_inverse() * xf


func _local(w: Vector3) -> Vector3:
	return door._closed.affine_inverse() * w


func _dir() -> float:
	return -1.0 if act == Act.CLOSE else 1.0


func _goal(c: Vector3) -> Vector3:
	var g =  _local(door.grip_closed(_g_fin))
	match act:
		Act.PUSH:
			return Vector3(push_lane(door, g.x), 0.0, 0.9)
		Act.LOCKED:
			return Vector3(g.x - PUSH_SIDE, 0.0, g.z + (LOCK_BACK if inside else - LOCK_BACK))
	var gp =  _local(grip_now().origin)
	return Vector3(gp.x, 0.0, gp.z)


func _leaf_near(q: Vector2, th: float) -> Array:
	var dir =  Vector2(cos(th), sin(th))
	var nin =  Vector2( - sin(th), cos(th))
	var u =  clampf(q.dot(dir), 0.0, door.size.x)
	var v =  clampf(q.dot(nin), - door.size.z, 0.0)
	var d =  q - (dir * u + nin * v)
	var dl =  d.length()
	if dl < 0.0001:
		return [0.0, nin * (1.0 if q.dot(nin) > - door.size.z * 0.5 else -1.0)]
	return [dl, d / dl]


func _keep_out(c: Vector3, v: Vector3, body_r: float) -> Vector3:
	var th =  door.angle()
	var w =  door.angular_velocity.dot(door.axis())
	var q =  Vector2(c.x, c.z)
	var out =  Vector2(v.x, v.z)
	var side =  q.dot(Vector2( - sin(th), cos(th))) + door.size.z * 0.5
	var ahead =  clampf(th + w * LOOK, 0.0, Door.OPEN_MAX)
	var angles =  [th, ahead] if w * side > 0.0 else [ahead]
	for a in angles:
		var r =  _leaf_near(q, a)
		var g: float = float(r[0]) - body_r
		if g >= KEEP:
			continue
		var n: Vector2 = r[1]
		var ap =  out.dot(n)
		if ap < 0.0:
			out -= n * ap * (1.0 - clampf(g / KEEP, 0.0, 1.0))
	return Vector3(out.x, 0.0, out.y)


func _limit(c: Vector3, th: float, dir: float) -> float:
	var q =  Vector2(c.x, c.z)
	var r =  q.length()
	var phi =  atan2(q.y, q.x)
	var clr =  CLEAR
	var open =  Door.OPEN_MAX if dir > 0.0 else -0.05
	if r - clr > door.size.x + 0.02:
		return open
	var half =  asin(clampf(clr / maxf(r, 0.01), 0.0, 1.0))
	if dir > 0.0:
		if phi <= th or phi - half > Door.OPEN_MAX:
			return open
		return maxf(th, phi - half)
	if phi >= th or c.z < - door.size.z - clr:
		return open
	return minf(th, phi + half)


func _trailing() -> bool:
	return act == Act.CLOSE and not _g_fin and _from_out


func _follow(th: float) -> Vector3:
	var a =  maxf(th - FOLLOW_LEAD, 0.0)
	var gl =  door.global_transform.affine_inverse() * door.grip_xf(_g_kind, _g_fin).origin
	var gp =  Basis(Vector3.DOWN, a) * Vector3(gl.x, 0.0, gl.z)
	var at =  gp + Basis(Vector3.DOWN, a) * Vector3(0.0, 0.0, - FOLLOW_D)
	if absf(at.z) < 0.45:
		at.x = clampf(at.x, CLEAR, door.size.x - CLEAR)
	return Vector3(at.x, 0.0, at.z)


func _in_sweep(c: Vector3, th: float) -> bool:
	var d =  _dir()
	return not is_equal_approx(_limit(c, th, d), Door.OPEN_MAX if d > 0.0 else -0.05)


func _exit(c: Vector3) -> Vector3:
	var q =  Vector2(c.x, c.z)
	var r =  maxf(q.length(), 0.05)
	var best =  q / r * (door.size.x + CLEAR + EXIT_PAD)
	if _dir() < 0.0 and q.x > 0.05 and q.x < door.size.x - 0.05:
		var out =  Vector2(clampf(q.x, CLEAR, door.size.x - CLEAR), - (door.size.z + CLEAR + EXIT_PAD))
		if _from_out or out.distance_to(q) < best.distance_to(q):
			best = out
	return Vector3(best.x, 0.0, best.y)


func steer(p: Player, want: Vector3, speed: float) -> Vector3:
	if phase == Phase.NONE or door == null or not is_instance_valid(door) or _tl != null:
		return want
	var b =  body_of(p)
	var basis =  door._closed.basis.orthonormalized()
	var c =  _local(b.global_position)
	var v =  basis.inverse() * Vector3(want.x, 0.0, want.z)
	var npc =  p is NpcHands
	var idle =  p._cmd == null or p._cmd.move.length() < IDLE_MOVE
	if _free:
		var th =  door.angle()
		if phase == Phase.GO or (phase == Phase.HOLD and not _driving):
			if idle or phase == Phase.HOLD:
				var gap =  _shoulder_gap(p)
				var gp =  _goal(c)
				var d =  Vector2(gp.x - c.x, gp.z - c.z)
				v = Vector3(d.x, 0.0, d.y).normalized() * speed * STEER_K * clampf(gap / 0.4, 0.3, 1.0)\
				if gap > GRIP_ON - 0.03 else Vector3.ZERO
		elif phase == Phase.HOLD and _trailing() and idle:
			var fp =  _follow(th)
			var d =  Vector2(fp.x - c.x, fp.z - c.z)
			v = Vector3(d.x, 0.0, d.y).normalized() * minf(EXIT_V, d.length() / 0.12)
		elif (phase == Phase.HOLD and idle) or (phase == Phase.AFTER and idle):
			if _in_sweep(c, th):
				var ex =  _exit(c)
				var d =  Vector2(ex.x - c.x, ex.z - c.z)
				v = Vector3(d.x, 0.0, d.y).normalized() * minf(EXIT_V, d.length() / 0.15)
			elif phase == Phase.HOLD:
				v = Vector3.ZERO
	elif phase == Phase.GO or phase == Phase.HOLD:
		var stand =  act == Act.LOCKED
		if phase == Phase.HOLD and stand and _driving:
			v = Vector3.ZERO
		elif stand or idle or npc:
			var tg =  _goal(c)
			var d =  Vector2(tg.x - c.x, tg.z - c.z)
			var dist =  d.length()
			var sp =  speed * STEER_K
			if stand:
				sp *= clampf(dist / SLOW_IN, 0.3, 1.0)
			v = Vector3(d.x, 0.0, d.y).normalized() * sp if dist > ARRIVE else Vector3.ZERO
		_face(p, stand)
	v = _keep_out(c, v, BODY_R_NPC if npc else BODY_R)
	var out =  basis * v
	return Vector3(out.x, want.y, out.z)


func steer_npc(p: Player, want: Vector2) -> Vector2:
	var n =  (p as NpcHands).npc
	var o =  steer(p, Vector3(want.x, 0.0, want.y), n.pace() if n != null else want.length())
	return Vector2(o.x, o.z)


func _face(p: Player, stand: bool) -> void :
	if not (p is NpcHands) or not stand:
		return
	var n =  (p as NpcHands).npc
	if n == null:
		return
	var c =  _local(n.global_position)
	var tg =  _goal(c)
	if Vector2(tg.x - c.x, tg.z - c.z).length() > NEAR_STAND * 2.0:
		return
	n.face_at = grip_now().origin
	_face_set = true


func _unface(p: Player) -> void :
	if _face_set and p is NpcHands and (p as NpcHands).npc != null:
		(p as NpcHands).npc.face_at = Vector3.INF
	_face_set = false


func _arm_loose(ctrl: RagdollController, arm: int) -> bool:
	if ctrl == null:
		return false
	for part in ARM_PARTS[arm]:
		if ctrl.part_loose(part) > 0.0:
			return true
	return false


func _ok(p: Player) -> bool:
	if door == null or not is_instance_valid(door) or not door.hung() or not door.is_inside_tree():
		return false
	if p.is_down() or (p.bleeding != null and p.bleeding.dead):
		return false
	var arm =  _arm()
	if not HandReach.hand_ok(p, arm):
		return false
	if p is NpcHands:
		var n =  (p as NpcHands).npc
		if n == null or not is_instance_valid(n) or not n.hands_free():
			return false
		if ai and n.pilot != null:
			return false
		if n.controller != null and n.controller.reacting() and not n.controller.clutching_only():
			return false
		if _arm_loose(n.controller, arm) or Shove.locks(n) or n.posture == Npc.Posture.SWIM:
			return false
		return true
	if p.seat != null or p.flying or p.sliding or p.swimming or p.zombie or p.dance.active() or p.climb_ctrl.active():
		return false
	if p.grab != null and p.grab.holding():
		return false
	if p.ragdoll_ctrl != null and (p.ragdoll_ctrl.reacting() and not p.ragdoll_ctrl.clutching_only()\
	or _arm_loose(p.ragdoll_ctrl, arm)):
		return false
	if phase == Phase.GO and p.role != Player.Role.PUPPET and p._cmd != null and p._cmd.move.length() > CANCEL_MOVE:
		var mw =  Basis(Vector3.UP, p.yaw) * Vector3(p._cmd.move.x, 0.0, p._cmd.move.y)
		var to =  door._closed * _goal(_local(p.global_position)) - p.global_position
		if Vector2(to.x, to.z).length() < 0.25:
			to = door.global_position - p.global_position
		if Vector2(mw.x, mw.z).normalized().dot(Vector2(to.x, to.z).normalized()) < -0.2:
			return false
	return true


func tick(p: Player, dt: float) -> void :
	_tick_lock(p, dt)
	if phase == Phase.NONE:
		return
	if door == null or not is_instance_valid(door):
		_end(p)
		return
	t += dt
	if phase == Phase.AFTER:
		var still =  t - let_at > 0.3 and absf(door.angular_velocity.dot(door.axis())) < 0.05
		var c =  _local(body_of(p).global_position)
		if t - let_at > AFTER_T * 2.0 or ((t - let_at > AFTER_T or still) and not (_free and _in_sweep(c, door.angle()))):
			_end(p)
		return
	if not _shown and not _ok(p):
		abort(p)
		return
	if _tl != null:
		_tick_tl(p, dt)
		return
	if phase == Phase.GO:
		_go(p)
	elif phase == Phase.HOLD:
		_hold(p, dt)


func present(p: Player, dt: float) -> void :
	if _shown and p.role == Player.Role.PUPPET:
		tick(p, dt)
	if _tl != null:
		_tl_present(p)


func _tick_tl(p: Player, dt: float) -> void :
	var b =  body_of(p)
	var step =  dt
	if not _shown:
		step = _tl_door(p, b, dt)
		if _tl == null:
			return
		_tl_root(b)
	_tt = minf(_tt + step, _tl.T)
	if _tt >= _tl.T:
		if not _shown:
			NetItems.door_hand(p, door, act, inside, right, false, spot)
		_end(p)


func _tl_door(p: Player, b: Node3D, dt: float) -> float:
	var g =  _tl.grab_at(_tt)
	var on =  not g.is_empty() and _tt >= _tl.touch_at
	if on and not _tl_on:
		_tl_on = true
		_driving = true
		drive_at = t
		var r =  door.hand_open(b, int(g[3]))
		if r == Door.TAKE_LOCKED:
			result = Result.LOCKED
		elif r == Door.TAKE_OK:
			result = Result.OPENED
		else:
			result = Result.BUSY if r == Door.TAKE_BUSY else Result.LOST
	if on and result == Result.OPENED:
		var want =  _tl.door_at(_tt)
		var rate =  _tl.door_rate(_tt)
		door.hand_follow(b, want, rate)
		if absf(rate) > 0.01 and (want - door.angle()) * signf(rate) > deg_to_rad(10.0):
			_lag += dt
			if _lag > LAG_MAX:
				abort(p)
			return 0.0
		_lag = 0.0
	elif _tl_on and not on:
		_tl_on = false
		_driving = false
		let_at = t
		door.hand_off(b)
	if _tt >= _tl.enter_at and _tt < _tl.enter_at + dt * 1.5:
		if result != Result.OPENED or absf(door.angle()) < _tl.enter_ang:
			_wait += dt
			if _wait > ENTER_WAIT or result != Result.OPENED:
				_tl.T = minf(_tl.T, _tt + 0.3)
				_tl.fade_out = _tt
				return dt
			return 0.0
	return dt


func _tl_root(b: Node3D) -> void :
	if not (b is Npc):
		return
	var n =  b as Npc
	var r =  _tl.root_at(_tt)
	var y =  _tl.yaw_at(_tt)
	n.global_position = Vector3(r.x, n.global_position.y, r.z)
	n.yaw = y
	n.rotation.y = y
	n.velocity = Vector3.ZERO


func _tl_present(p: Player) -> void :
	var av =  p.avatar
	if av == null:
		return
	var f =  _tl.live_frame(_tt)
	var w =  _tl.weight_at(_tt)
	av.car_transit.frame = CarMotion.reframe(f, av.global_transform.affine_inverse() * _tl.space)
	av.car_transit.weight = w
	if av.head_look != null:
		av.head_look.weight = (1.0 - w) * av.head_look.weight
	var ik =  av.arm_ik
	if ik == null:
		return
	var idx =  1 if _tl.hand == 0 else 0
	var o =  1 - idx
	var hw =  float((f.hand_w as Array)[idx]) * w
	if not ik.active:
		ik.active = true
		ik.arm_weight = 1.0
		ik.twist_weight = 0.0
		ik.recoil_lean = 0.0
		ik.recoil_twist = 0.0
		ik.arm_weights[o] = 0.0
		ik.arm_weights[idx] = 0.0
		ik.hand_sockets[idx] = ik.animated_socket(idx)
	var sock =  _tl.space * Transform3D((f.hand_basis as Array)[idx], (f.hand_pos as Array)[idx])
	var cur: Transform3D = ik.hand_sockets[idx]
	ik.hand_sockets[idx] = Transform3D(Basis(Quaternion(cur.basis.orthonormalized()).slerp(Quaternion(sock.basis.orthonormalized()), hw)), 
		cur.origin.lerp(sock.origin, hw))
	var pl: Vector3 = _tl.space.basis * ((f.pole as Array)[idx] as Vector3)
	ik.pole_dirs[idx] = (ik.pole_dirs[idx] as Vector3).lerp(pl, hw).normalized()
	ik.arm_weights[idx] = maxf(float(ik.arm_weights[idx]), hw)
	if ik.arm_weight < 0.999:
		ik.arm_weight = 1.0


func _shoulder_gap(p: Player) -> float:
	var ik =  p.avatar.arm_ik if p.avatar != null else null
	if ik == null:
		return INF
	var a =  _arm()
	var sh: Vector3 = ik.animated_shoulder(a)
	return sh.distance_to(grip_now().origin) - float(ik.arm_reach[a])


func _go(p: Player) -> void :
	if t > GO_MAX:
		if not _shown:
			abort(p)
		return
	if act == Act.LOCKED:
		var c =  _local(body_of(p).global_position)
		var tg =  _goal(c)
		if Vector2(tg.x - c.x, tg.z - c.z).length() > NEAR_STAND:
			return
	if _shoulder_gap(p) > REACH_FROM:
		return
	if p.reach.hold(p, grip_now, _arm()) < 0.0:
		return
	phase = Phase.HOLD
	hold_at = t


func _hold(p: Player, dt: float) -> void :
	var b =  body_of(p)
	var gap =  _shoulder_gap(p)
	if t - hold_at > HOLD_MAX:
		_release(p)
		return
	if not _driving:
		if not p.reach.holding() or gap > GRIP_ON:
			return
		_driving = true
		drive_at = t
		_th0 = door.angle()
		if not _shown:
			var r =  door.hand_open(b, _g_kind)
			if r == Door.TAKE_LOCKED:
				result = Result.LOCKED
			elif r == Door.TAKE_OK:
				result = Result.OPENED
			else:
				result = Result.BUSY if r == Door.TAKE_BUSY else Result.LOST
				_release(p)
				return
		else:
			result = Result.LOCKED if act == Act.LOCKED else Result.OPENED
	var th =  door.angle()
	var c =  _local(b.global_position)
	var done =  false
	var room =  1.0
	match act:
		Act.PUSH:
			var vz =  0.0
			if b is CharacterBody3D:
				vz = (door._closed.basis.orthonormalized().inverse() * (b as CharacterBody3D).velocity).z
			_rate = clampf(1.25 * maxf(vz, 0.0) + 0.8, PUSH_RATE.x, PUSH_RATE.y)
			done = th > MOVED * 2.0 and (gap > LET_OVER + 0.04 or th >= PUSH_LET or c.z > 0.1)
		Act.PULL, Act.CLOSE:
			var d =  _dir()
			var swept =  _in_sweep(c, th)
			var top =  PULL_RATE if d > 0.0 else (CLOSE_RATE if _g_fin else CLOSE_PULL_RATE)
			room = (_limit(c, th, d) - th) * d
			_rate = d * clampf(room / ROOM_T, 0.0, top)
			var moved =  (th - _th0) * d
			if d > 0.0:
				done = moved > MOVED * 2.0 and ((gap > LET_OVER and not swept) or gap > LET_OVER + 0.12 or (th >= PULL_MAX and not swept))
			elif _trailing():
				done = moved > MOVED * 2.0 and (th <= CLOSE_LET or gap > LET_OVER + 0.2)
			else:
				done = moved > MOVED * 2.0 and ((gap > LET_OVER and not swept) or gap > LET_OVER + 0.12\
				or (moved >= CLOSE_ARC and not swept) or th <= CLOSE_LET)
		Act.LOCKED:
			_rate = 0.0
	if result == Result.LOCKED:
		_rate = 0.0
		done = t - drive_at > Door.RATTLE + 0.1
	if not _shown and result == Result.OPENED:
		door.hand_follow(b, clampf(th + _rate * FOLLOW_AHEAD, -0.05, Door.OPEN_MAX), _rate)
		if room > 0.05 and absf(door.angular_velocity.dot(door.axis())) < absf(_rate) * 0.3 and t - drive_at > 0.35:
			_lag += dt
			if _lag > LAG_MAX:
				done = true
		else:
			_lag = 0.0
	if done:
		_release(p)


func _release(p: Player) -> void :
	if not _shown and door != null:
		NetItems.door_hand(p, door, act, inside, right, false, spot)
	_let(p)


func _let(p: Player) -> void :
	var b =  body_of(p)
	if not _shown and door != null and is_instance_valid(door) and b != null:
		door.hand_off(b)
	if p.reach.gripping():
		p.reach.let_go()
	_unface(p)
	_rate = 0.0
	_driving = false
	let_at = t
	phase = Phase.AFTER


func lock(p: Player, d: Door) -> bool:
	if not Net.authority() or not can_lock(p, d) or busy():
		return false
	var b =  body_of(p)
	var at =  d.thumb_point(true) if d.inside(b.global_position) else d.handle_point(false)
	var wait =  p.reach.begin(p, at)
	if wait >= 0.0:
		NetItems.reached(p, at)
	_lock_door = d
	_lock_t = maxf(wait, 0.0)
	if _lock_t <= 0.0:
		_tick_lock(p, 0.0)
	return true


func _tick_lock(p: Player, dt: float) -> void :
	if _lock_door == null:
		return
	_lock_t -= dt
	if _lock_t > 0.0:
		return
	var d =  _lock_door
	_lock_door = null
	if is_instance_valid(d) and not p.is_down():
		d.lock_by(body_of(p))
