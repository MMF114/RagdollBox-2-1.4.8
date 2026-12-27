class_name CarTrunk
extends Node

const NODE_NAME =  "CarTrunk"
const BLEND =  0.55
const OPEN_NEED =  0.8
const REACH =  1.35
const CAR_STILL =  1.0
const FLOOR_DROP =  0.47
const FRONT_GAP =  0.13
const PELVIS_X =  0.3
const LIE_UP =  0.17
const EJECT_OPEN =  0.5
const EJECT_BACK =  1.6
const EJECT_UP =  2.4
const EJECT_SPIN =  3.0
const THUMP_EVERY =  Vector2(1.1, 1.9)
const THUMP_DB =  -9.0
const THUMP_KICK =  18.0
const CLEAR_MAX =  3.0
const CLEAR_BACK =  0.25
const FLOOR_GAP =  0.01
const CAGE_LAYER =  1 << 20
const CAGE_GROW =  0.7
const CAGE_INSET =  0.004
const REL_MAX =  1.2
const FRAME_K =  0.85
const OUT_LEAVE =  0.6
const STILL_V =  0.05
const EASE_IN =  0.18
const FADE =  0.5
const DRIVE_TAU =  0.07
const DRIVE_TOP =  8.0
const SPIN_TOP =  16.0

const CURL =  {
	"waist": 15.0, "chestL": 30.0, "chestU": 45.0, "neck": 55.0, "head": 65.0, 
	"thighL": -105.0, "thighR": -105.0, "shinL": 25.0, "shinR": 25.0, "footL": 10.0, "footR": 10.0, 
	"uarmL": -75.0, "uarmR": -75.0, "farmL": -150.0, "farmR": -150.0, "handL": -150.0, "handR": -150.0, 
}
const SPLAY =  {"uarmL": -12.0, "uarmR": 12.0, "thighL": -4.0, "thighR": 4.0}
const LOOSE =  {"handL": 0.35, "handR": 0.35, "farmL": 0.6, "farmR": 0.6, "footL": 0.6, "footR": 0.6}

static var _all: Array[CarTrunk] = []

var car: Vehicle
var _bodies: Array[Dictionary] = []
var _out: Array[Dictionary] = []
var _cage: RigidBody3D
var _cage_shapes =  {}

static var _shrunk =  {}


static func of(v: Vehicle, make =  false) -> CarTrunk:
	if v == null or not is_instance_valid(v):
		return null
	var t =  v.get_node_or_null(NODE_NAME) as CarTrunk
	if t == null and make:
		t = CarTrunk.new()
		t.name = NODE_NAME
		t.car = v
		v.add_child(t)
	return t


static func holder(rd: Ragdoll) -> CarTrunk:
	if rd == null:
		return null
	for t in _all:
		if is_instance_valid(t) and t._find(rd) >= 0:
			return t
	return null


static func lid_of(v: Vehicle) -> String:
	if v == null or not is_instance_valid(v):
		return ""
	for n: String in v.panels:
		var p: Dictionary = v.panels[n]
		if not bool(p.door) and n.to_lower().contains("trunk"):
			return n
	return ""


static func lip(v: Vehicle) -> Vector3:
	var n =  lid_of(v)
	if n == "":
		return Vector3.ZERO
	var p: Dictionary = v.panels[n]
	var h: Vector3 = p.hinge
	var box: AABB = p.aabb
	return Vector3(0.0, h.y + box.position.y, h.z + box.end.z)


static func _space(v: Vehicle) -> Dictionary:
	var n =  lid_of(v)
	var p: Dictionary = v.panels[n]
	var h: Vector3 = p.hinge
	var box: AABB = p.aabb
	var floor_y =  h.y + box.position.y - FLOOR_DROP
	return {"front": h.z + box.position.z, "back": h.z + box.end.z, "floor": floor_y, "half": box.size.x * 0.5}


static func body_frame(v: Vehicle) -> Transform3D:
	var s =  _space(v)
	var basis =  Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)
	return Transform3D(basis, Vector3(PELVIS_X, float(s.floor) + LIE_UP, float(s.front) + FRONT_GAP))


static func curl(rd: Ragdoll) -> Dictionary:
	var rel =  {}
	for n: String in CURL:
		var q =  Quaternion(Vector3.RIGHT, deg_to_rad(float(CURL[n])))
		if SPLAY.has(n):
			q = Quaternion(Vector3.BACK, deg_to_rad(float(SPLAY[n]))) * q
		rel[n] = q
	return fk(rd, rel)


static func fk(rd: Ragdoll, rel: Dictionary) -> Dictionary:
	var out =  {"pelvis": Transform3D(Basis(rel.get("pelvis", Quaternion.IDENTITY) as Quaternion), Vector3.ZERO)}
	var todo: Array = DollRig.PARENT.keys()
	var guard =  0
	while not todo.is_empty() and guard < 32:
		guard += 1
		for c: String in todo.duplicate():
			var par: String = DollRig.PARENT[c]
			if not rd.bodies.has(c):
				todo.erase(c)
				continue
			if not out.has(par):
				continue
			var b =  Basis(rel.get(c, Quaternion.IDENTITY) as Quaternion)
			var pxf: Transform3D = out[par]
			var pivot =  pxf * rd.joint_offset(c, par)
			out[c] = Transform3D(b, pivot - b * rd.joint_offset(c, c))
			todo.erase(c)
	return out


static func waist_spot(v: Vehicle, rd: Ragdoll) -> Transform3D:
	var pose =  curl(rd)
	return body_frame(v) * (pose["waist"] as Transform3D)


static func occupant(v: Vehicle) -> Ragdoll:
	if v == null or not is_instance_valid(v) or lid_of(v) == "":
		return null
	var t =  of(v)
	if t != null:
		for e in t._bodies:
			var rd: Ragdoll = e.rd
			if is_instance_valid(rd):
				return rd
	if not Net.is_client():
		return null
	var s =  _space(v)
	var box =  BoxShape3D.new()
	box.size = Vector3(float(s.half) * 2.0, 0.5, float(s.back) - float(s.front))
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = v.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, float(s.floor) + 0.25, (float(s.front) + float(s.back)) * 0.5))
	q.exclude = [v.get_rid()]
	for h in v.get_world_3d().direct_space_state.intersect_shape(q, 12):
		var dp =  h.collider as DollPart
		if dp != null and dp.ragdoll != null and not (dp.ragdoll.get_parent() is Player and not (dp.ragdoll.get_parent() as Player).is_dead()):
			return dp.ragdoll
	return null


static func near_trunk(p: Player) -> Vehicle:
	var best: Vehicle = null
	var best_d =  REACH
	var feet =  p.global_position - Vector3.UP * Player.FOOT_DROP
	for n in p.get_tree().get_nodes_in_group("vehicles"):
		var v =  n as Vehicle
		if v == null or lid_of(v) == "":
			continue
		var at =  v.global_transform * lip(v)
		var d =  Vector2(at.x - feet.x, at.z - feet.z).length()
		if d < best_d:
			best_d = d
			best = v
	return best


static func _common(v: Vehicle, p: Player) -> String:
	var n =  lid_of(v)
	if n == "":
		return "这辆车没有后备箱"
	if not v.upright() or v.velocity().length() > CAR_STILL:
		return "车辆还在移动"
	if not v.panel_gone(n) and v.panel_k(n) < OPEN_NEED:
		return "后备箱没开"
	var at =  v.global_transform * lip(v)
	var feet =  p.global_position - Vector3.UP * Player.FOOT_DROP
	if Vector2(at.x - feet.x, at.z - feet.z).length() > REACH:
		return "离后备箱太远"
	return ""


static func refuse(v: Vehicle, p: Player) -> String:
	var why =  _common(v, p)
	if why != "":
		return why
	var t =  of(v)
	if t != null and not t._bodies.is_empty():
		return "后备箱已满"
	return ""


static func refuse_take(v: Vehicle, p: Player) -> String:
	return _common(v, p)


func _enter_tree() -> void :
	if not _all.has(self):
		_all.append(self)


func _exit_tree() -> void :
	_all.erase(self)
	for e in _bodies.duplicate():
		_free_body(e, true)
	_bodies.clear()
	for e in _out:
		_unghost(e)
	_out.clear()
	_drop_cage()


func _find(rd: Ragdoll) -> int:
	for i in _bodies.size():
		if _bodies[i].rd == rd:
			return i
	return -1


static func _parts(rd: Ragdoll) -> Array[String]:
	var out: Array[String] = []
	var root =  rd.piece_root("pelvis")
	for n: String in rd.bodies:
		if not rd.gone_parts.has(n) and not rd.free_parts.has(n) and rd.piece_root(n) == root:
			out.append(n)
	return out


func stow(rd: Ragdoll, ghost: Array[PhysicsBody3D]) -> void :
	if rd == null or not is_instance_valid(rd) or _find(rd) >= 0:
		return
	var inv =  car.global_transform.affine_inverse()
	var frame =  body_frame(car)
	var pose =  curl(rd)
	var parts =  _parts(rd)
	var from =  {}
	var to =  {}
	for n in parts:
		to[n] = frame * (pose.get(n, Transform3D.IDENTITY) as Transform3D)
	var floor_y =  CarBay.FLOOR_Y if CarBay.fits(car.vid) else float(_space(car).floor)
	var lift =  maxf(0.0, floor_y + FLOOR_GAP - _lowest(rd, to))
	for n in parts:
		var b =  rd.body(n)
		from[n] = inv * b.global_transform.orthonormalized()
		to[n] = (to[n] as Transform3D).translated(Vector3.UP * lift)
		if b.freeze and rd.is_dynamic(n):
			b.freeze = false
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
	var rel_a =  {}
	var rel_b =  {}
	for n in parts:
		var par: String = DollRig.PARENT.get(n, "")
		if from.has(par):
			rel_a[n] = ((from[par] as Transform3D).basis.inverse() * (from[n] as Transform3D).basis).get_rotation_quaternion()
			rel_b[n] = ((to[par] as Transform3D).basis.inverse() * (to[n] as Transform3D).basis).get_rotation_quaternion()
	for n: String in rd.bodies:
		var b =  rd.bodies[n] as PhysicsBody3D
		if not ghost.has(b):
			b.add_collision_exception_with(car)
			car.add_collision_exception_with(b)
			ghost.append(b)
	rd.nail("pelvis", true)
	rd.close_off = true
	rd.wake()
	_bodies.append({"rd": rd, "parts": parts, "rel_a": rel_a, "rel_b": rel_b, "root_a": from.get("pelvis", Transform3D.IDENTITY), 
		"root_b": to.get("pelvis", Transform3D.IDENTITY), "t": 0.0, "ghost": ghost, "prev": {}, 
		"thump": randf_range(THUMP_EVERY.x, THUMP_EVERY.y), "live": false, "caged": false, "keep": {}})


static func _lowest(rd: Ragdoll, to: Dictionary) -> float:
	var low =  INF
	for n: String in to:
		for c in rd.body(n).get_children():
			var cs =  c as CollisionShape3D
			if cs == null or not cs.shape is BoxShape3D:
				continue
			var h =  (cs.shape as BoxShape3D).size * 0.5
			var xf: Transform3D = (to[n] as Transform3D) * cs.transform
			for k in 8:
				var corner =  Vector3(h.x if k & 1 else - h.x, h.y if k & 2 else - h.y, h.z if k & 4 else - h.z)
				low = minf(low, (xf * corner).y)
	return low


func take(rd: Ragdoll) -> Array[PhysicsBody3D]:
	var i =  _find(rd)
	if i < 0:
		return []
	var e =  _bodies[i]
	_bodies.remove_at(i)
	var ghost: Array[PhysicsBody3D] = e.ghost
	for n: String in rd.bodies:
		var b =  rd.bodies[n] as PhysicsBody3D
		if not ghost.has(b):
			b.add_collision_exception_with(car)
			car.add_collision_exception_with(b)
			ghost.append(b)
	_free_body(e, false)
	return ghost


func _cage_on(e: Dictionary) -> void :
	var rd: Ragdoll = e.rd
	e.caged = true
	var keep: Dictionary = e.keep
	for n: String in e.parts:
		if not rd.bodies.has(n) or rd.gone_parts.has(n):
			continue
		var b =  rd.body(n)
		if keep.has(b):
			continue
		keep[b] = [b.collision_layer, b.collision_mask]
		b.collision_layer |= CAGE_LAYER
		b.collision_mask |= CAGE_LAYER


func _go_live(e: Dictionary) -> void :
	var rd: Ragdoll = e.rd
	e.live = true
	rd.close_off = true
	if not bool(e.caged):
		_cage_on(e)
	for n: String in e.parts:
		if not rd.bodies.has(n) or rd.gone_parts.has(n):
			continue
		var b =  rd.body(n)
		if rd.is_dynamic(n) and b.freeze:
			b.freeze = false
			b.linear_velocity = car.linear_velocity + car.angular_velocity.cross(b.global_position - car.global_transform * car.center_of_mass)
			b.angular_velocity = car.angular_velocity
	rd.wake()


func _drive(e: Dictionary, cx: Transform3D, dt: float) -> void :
	var rd: Ragdoll = e.rd
	var t =  float(e.t)
	var k =  PlayerCarry._mj(t / BLEND)
	var w =  PlayerCarry._mj(t / EASE_IN) if t < BLEND else 1.0 - PlayerCarry._mj((t - BLEND) / FADE)
	if t >= BLEND and not bool(e.caged):
		_cage_on(e)
	var local =  pose_at(rd, e, k)
	var com =  cx * car.center_of_mass
	var prev: Dictionary = e.prev
	var now =  {}
	for n: String in e.parts:
		if not rd.bodies.has(n) or rd.gone_parts.has(n) or not local.has(n):
			continue
		var b =  rd.body(n)
		if b.freeze:
			continue
		var loc: Transform3D = local[n]
		now[n] = loc
		var want =  cx * loc
		var v =  car.linear_velocity + car.angular_velocity.cross(want.origin - com)
		var spin =  car.angular_velocity
		if prev.has(n):
			var was: Transform3D = prev[n]
			v += cx.basis * ((loc.origin - was.origin) / dt)
			spin += cx.basis * (_turn(was.basis, loc.basis) / dt)
		v += ((want.origin - b.global_position) / DRIVE_TAU).limit_length(DRIVE_TOP)
		spin += (_turn(b.global_basis, want.basis) / DRIVE_TAU).limit_length(SPIN_TOP)
		var wk =  w * float(LOOSE.get(n, 1.0))
		b.linear_velocity = b.linear_velocity.lerp(v, wk)
		b.angular_velocity = b.angular_velocity.lerp(spin, wk)
		b.sleeping = false
	e.prev = now
	rd.stir()
	if t >= BLEND + FADE:
		_go_live(e)


static func pose_at(rd: Ragdoll, e: Dictionary, k: float) -> Dictionary:
	var rel_a: Dictionary = e.rel_a
	var rel_b: Dictionary = e.rel_b
	var rel =  {}
	for n: String in rel_a:
		rel[n] = (rel_a[n] as Quaternion).slerp(rel_b[n] as Quaternion, k)
	var absq =  {}
	for n: String in rel:
		_abs_of(n, rel, absq)
	var pose =  fk(rd, absq)
	var root =  (e.root_a as Transform3D).interpolate_with(e.root_b as Transform3D, k)
	var out =  {}
	for n: String in pose:
		out[n] = root * (pose[n] as Transform3D)
	return out


static func _abs_of(n: String, rel: Dictionary, absq: Dictionary) -> Quaternion:
	if absq.has(n):
		return absq[n]
	var par: String = DollRig.PARENT.get(n, "")
	var q: Quaternion = rel.get(n, Quaternion.IDENTITY)
	if rel.has(par):
		q = _abs_of(par, rel, absq) * q
	absq[n] = q
	return q


static func _turn(from: Basis, to: Basis) -> Vector3:
	var q =  (to.orthonormalized() * from.orthonormalized().inverse()).get_rotation_quaternion()
	var a =  q.get_angle()
	if a > PI:
		a -= TAU
	if absf(a) < 1e-06:
		return Vector3.ZERO
	return q.get_axis().normalized() * a


func _unkeep(e: Dictionary) -> void :
	var rd: Ragdoll = e.rd
	if is_instance_valid(rd):
		rd.close_off = false
	var keep: Dictionary = e.keep
	for b: Object in keep:
		if is_instance_valid(b):
			var rb =  b as RigidBody3D
			rb.collision_layer = int(keep[b][0])
			rb.collision_mask = int(keep[b][1])
	keep.clear()


func _free_body(e: Dictionary, unghost: bool) -> void :
	var rd: Ragdoll = e.rd
	if not is_instance_valid(rd):
		return
	_unkeep(e)
	var live =  rd.is_dynamic("pelvis")
	if live:
		for n: String in e.parts:
			if rd.bodies.has(n):
				rd.body(n).freeze = not rd.is_dynamic(n)
	rd.nail("pelvis", false)
	if unghost:
		_unghost(e)


func _unghost(e: Dictionary) -> void :
	for b: PhysicsBody3D in e.ghost:
		if is_instance_valid(b) and is_instance_valid(car):
			b.remove_collision_exception_with(car)
			car.remove_collision_exception_with(b)
	(e.ghost as Array).clear()


func _physics_process(dt: float) -> void :
	if Net.is_client():
		return
	var cx =  car.global_transform
	var moving =  car.linear_velocity.length() > STILL_V or car.angular_velocity.length() > STILL_V
	if not _bodies.is_empty():
		_move_cage()
	for e in _bodies.duplicate():
		var rd: Ragdoll = e.rd
		if not is_instance_valid(rd) or not rd.is_inside_tree() or not rd.is_dynamic("pelvis"):
			_bodies.erase(e)
			_unkeep(e)
			_unghost(e)
			if is_instance_valid(rd):
				rd.nail("pelvis", false)
			continue
		e.t = float(e.t) + dt
		if not bool(e.live):
			_drive(e, cx, dt)
		else:
			if moving:
				if rd.asleep:
					rd.wake()
				rd.stir()
				_hold_in(e)
			else:
				e.erase("frame")
			if _left(rd):
				_bodies.erase(e)
				_free_body(e, false)
				e.t = 0.0
				_out.append(e)
				continue
		var c =  PlayerCarry.ctrl_of(rd)
		if c != null and not c.dead and not c.unconscious():
			_awake(e, dt)
	if _bodies.is_empty() and _cage != null:
		_drop_cage()
	for e in _out.duplicate():
		e.t = float(e.t) + dt
		var rd: Ragdoll = e.rd
		if not is_instance_valid(rd) or float(e.t) > CLEAR_MAX or _clear(rd):
			_unghost(e)
			_out.erase(e)


func _hold_in(e: Dictionary) -> void :
	var rd: Ragdoll = e.rd
	var xf =  car.global_transform
	var com =  xf * car.center_of_mass
	var last: Dictionary = e.get("frame", {})
	var now =  {}
	for n: String in e.parts:
		if not rd.bodies.has(n) or rd.gone_parts.has(n):
			continue
		var b =  rd.body(n)
		if b.freeze:
			continue
		var lp =  xf.affine_inverse() * b.global_position
		var base =  car.linear_velocity + car.angular_velocity.cross(b.global_position - com)
		now[n] = [lp, base, car.angular_velocity]
		if last.has(n):
			var was: Array = last[n]
			var pb: Vector3 = car.linear_velocity + car.angular_velocity.cross(xf * (was[0] as Vector3) - com)
			b.linear_velocity += (pb - (was[1] as Vector3)) * FRAME_K
			b.angular_velocity += (car.angular_velocity - (was[2] as Vector3)) * FRAME_K
		var rel =  b.linear_velocity - base
		if rel.length_squared() > REL_MAX * REL_MAX:
			b.linear_velocity = base + rel.normalized() * REL_MAX
	e.frame = now


func _left(rd: Ragdoll) -> bool:
	var l =  car.global_transform.affine_inverse() * rd.body("pelvis").global_position
	var s =  _space(car)
	return l.z > float(s.back) + OUT_LEAVE or l.z < float(s.front) - OUT_LEAVE or absf(l.x) > float(s.half) + OUT_LEAVE\
	or l.y < float(s.floor) - OUT_LEAVE or l.y > float(s.floor) + 1.0 + OUT_LEAVE


func _cage_box() -> AABB:
	var s =  _space(car)
	var lo =  Vector3( - float(s.half), float(s.floor), float(s.front))
	var hi =  Vector3(float(s.half), float(s.floor) + 1.0, float(s.back))
	return AABB(lo, hi - lo).grow(CAGE_GROW)


static func _hull_box(cs: CollisionShape3D) -> AABB:
	var cp =  cs.shape as ConvexPolygonShape3D
	if cp == null or cp.points.is_empty():
		return AABB(cs.transform.origin, Vector3.ZERO)
	var b =  AABB(cs.transform * cp.points[0], Vector3.ZERO)
	for q in cp.points:
		b = b.expand(cs.transform * q)
	return b


static func _inset(shape: Shape3D) -> Shape3D:
	var cp =  shape as ConvexPolygonShape3D
	if cp == null or cp.points.is_empty():
		return shape
	if _shrunk.has(cp):
		return _shrunk[cp]
	var lo =  cp.points[0]
	var hi =  cp.points[0]
	for q in cp.points:
		lo = lo.min(q)
		hi = hi.max(q)
	var c =  (lo + hi) * 0.5
	var half =  (hi - lo) * 0.5
	var k =  Vector3.ONE
	for a in 3:
		if half[a] > CAGE_INSET * 2.0:
			k[a] = (half[a] - CAGE_INSET) / half[a]
	var pts =  PackedVector3Array()
	for q in cp.points:
		pts.append(c + (q - c) * k)
	var out =  ConvexPolygonShape3D.new()
	out.points = pts
	_shrunk[cp] = out
	return out


func _ahead() -> Transform3D:
	var dt =  1.0 / Engine.physics_ticks_per_second
	var xf =  car.global_transform
	var w =  car.angular_velocity
	var com =  xf * car.center_of_mass
	var turn =  Basis(w.normalized(), w.length() * dt) if w.length_squared() > 1e-10 else Basis.IDENTITY
	return Transform3D(turn * xf.basis, com + car.linear_velocity * dt + turn * (xf.origin - com))


func _move_cage() -> void :
	if _cage == null:
		_cage = RigidBody3D.new()
		_cage.name = "TrunkCage"
		_cage.top_level = true
		_cage.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		_cage.freeze = true
		_cage.collision_layer = CAGE_LAYER
		_cage.collision_mask = 0
		_cage.physics_material_override = car.physics_material_override
		var box =  _cage_box()
		for id: String in car.shapes:
			var cs =  car.shapes[id] as CollisionShape3D
			if cs == null or cs.shape == null or not box.intersects(_hull_box(cs)):
				continue
			var c =  CollisionShape3D.new()
			c.shape = _inset(cs.shape)
			c.transform = cs.transform
			_cage.add_child(c)
			_cage_shapes[cs] = c
		add_child(_cage)
		_cage.global_transform = car.global_transform
		return
	for cs: Object in _cage_shapes.keys():
		var c =  _cage_shapes[cs] as CollisionShape3D
		if not is_instance_valid(cs) or not (cs as CollisionShape3D).is_inside_tree() or (cs as CollisionShape3D).disabled:
			c.disabled = true
			continue
		c.disabled = false
		c.transform = (cs as CollisionShape3D).transform
	_cage.global_transform = _ahead()


func _drop_cage() -> void :
	if _cage != null and is_instance_valid(_cage):
		_cage.queue_free()
	_cage = null
	_cage_shapes.clear()


func _awake(e: Dictionary, dt: float) -> void :
	var n =  lid_of(car)
	if car.panel_gone(n) or car.panel_k(n) >= EJECT_OPEN:
		_eject(e)
		return
	e.thump = float(e.thump) - dt
	if float(e.thump) > 0.0:
		return
	e.thump = randf_range(THUMP_EVERY.x, THUMP_EVERY.y)
	Sfx.play_at(car, Shove.SOUND, THUMP_DB, "impact")
	var at =  car.global_transform * lip(car)
	car.apply_impulse(car.global_basis.y * THUMP_KICK, at - car.global_position)


func _eject(e: Dictionary) -> void :
	var rd: Ragdoll = e.rd
	_bodies.erase(e)
	if not bool(e.live):
		_go_live(e)
	_free_body(e, false)
	var out =  car.global_basis.z * EJECT_BACK + Vector3.UP * EJECT_UP + car.velocity()
	var spin =  car.global_basis.x * EJECT_SPIN
	var c =  rd.body("pelvis").global_position
	for n: String in e.parts:
		var b =  rd.body(n)
		if b == null or b.freeze:
			continue
		b.linear_velocity = out + spin.cross(b.global_position - c)
		b.angular_velocity = spin
	e.t = 0.0
	_out.append(e)


func _clear(rd: Ragdoll) -> bool:
	var inv =  car.global_transform.affine_inverse()
	var s =  _space(car)
	for n: String in ["pelvis", "chestU", "head"]:
		if not rd.bodies.has(n):
			continue
		var l =  inv * rd.body(n).global_position
		if l.z < float(s.back) + CLEAR_BACK and l.z > float(s.front) - 0.2 and absf(l.x) < float(s.half) + 0.2:
			return false
	return true
