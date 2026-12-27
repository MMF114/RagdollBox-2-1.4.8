class_name ClimbProbe
extends RefCounted

enum Kind{SOLID, PASS, PERSON}
enum Tier{NONE, LOW, MID, HIGH}

const MIN_RISE =  0.43
const HANDS_RISE =  0.96
const HIGH_RISE =  1.5
const MAX_RISE =  1.99
const WATER_LIP =  1.05
const WATER_LOW =  0.3
const REACH =  0.59
const STEP =  0.1
const ROOM =  1.0
const TOP_Y =  0.64
const SAME_TOP =  0.08
const BISECT =  6
const STAND_IN =  0.03
const STAND_SIDE =  0.15
const STAND_TOL =  0.3
const SIDE_TOL =  0.15
const NARROW =  0.25
const OBLIQUE =  0.64
const SQUARE =  0.97
const MIN_KG =  15.0
const MIN_SIZE =  0.35
const STILL_V =  0.6
const STILL_W =  1.0
const TUCK_R =  0.25
const TUCK_H =  1.1
const HAND_X =  [0.2, 0.15, 0.1]
const HAND_IN =  0.06
const HAND_TOL =  0.1
const WALL_DOWN =  0.5
const WALL_FLOOR =  0.15
const TRIES =  6
const FIT_LIFT =  0.03
const OVER_STEP =  0.01
const FINE_STEP =  0.025
const OVER_DROP =  2.6
const STEP_DOWN =  0.6
const DROP_FEET =  0.55
const SIZE_META =  &"climb_aabb"
const LEAN_REACH =  1.2
const LEAN_MIN =  0.03
const LEAN_MAX =  0.75
const EDGE_OUT =  0.04
const EDGE_SIDE =  0.15
const FAT_W =  0.14
const FAT_T =  0.02
const FAT_Z =  [0.004, 0.02, 0.04, 0.07]
const FAT_X =  [0.0, -0.035, 0.035, -0.07, 0.07]
const FAT_SAME =  0.03
const HEAD =  1.6
const LAND_DROP =  7.0
const LAND_STEP =  1.25
const OVER_SIDE =  [0.16, 0.195, 0.23, 0.265]
const THIN_MAX =  0.31
const OVER_UNDER =  0.1
const THIN_WALL =  0.03
const NEAR_TRIES =  3
const SIDE =  [0.25, -0.25, 0.5, -0.5]
const SIDE_MAX =  0.6
const SKEW =  0.8
const SIDE_WHY =  ["stand side", "narrow", "no grip", "oblique", "no landing", "path", "no fit", "path over"]

static var _ray: PhysicsRayQueryParameters3D
static var _q: PhysicsShapeQueryParameters3D
static var _stand: CapsuleShape3D
static var _crouch: CapsuleShape3D
static var _tuck: CapsuleShape3D
static var _area: BoxShape3D
static var _slab: BoxShape3D
static var _cyl: CylinderShape3D
static var why =  ""
static var debug =  false
static var trail =  ""


static func _no(reason: String) -> Dictionary:
	why = reason
	if debug:
		trail += reason + " > "
	return {}


static func kind(c: Object) -> int:
	if c == null or not is_instance_valid(c):
		return Kind.PASS
	if c is CharacterBody3D:
		return Kind.PERSON
	if c is MapGlass:
		return Kind.PASS
	if c is DollPart:
		return Kind.PERSON if (c as RigidBody3D).freeze else Kind.PASS
	var rb =  c as RigidBody3D
	if rb == null:
		return Kind.SOLID
	if rb.is_queued_for_deletion() or not rb.is_inside_tree() or PropGrip.held(rb):
		return Kind.PASS
	if footprint(rb) < MIN_SIZE:
		return Kind.PASS
	if rb.freeze:
		return Kind.SOLID
	if rb.mass < MIN_KG or rb.linear_velocity.length() > STILL_V or rb.angular_velocity.length() > STILL_W:
		return Kind.PASS
	return Kind.SOLID


static func footprint(rb: RigidBody3D) -> float:
	var box: AABB
	if rb.has_meta(SIZE_META):
		box = rb.get_meta(SIZE_META)
	else:
		var first =  true
		for ch in rb.get_children():
			var cs =  ch as CollisionShape3D
			if cs == null or cs.shape == null:
				continue
			var mesh =  cs.shape.get_debug_mesh()
			if mesh == null:
				continue
			var a =  cs.transform * mesh.get_aabb()
			box = a if first else box.merge(a)
			first = false
		rb.set_meta(SIZE_META, box)
	if box.size == Vector3.ZERO:
		return 0.0
	var b =  rb.global_basis
	var lo =  Vector2(INF, INF)
	var hi =  Vector2( - INF, - INF)
	for i in 8:
		var p =  b * box.get_endpoint(i)
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
	return minf(hi.x - lo.x, hi.y - lo.y)


static func ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> Dictionary:
	if _ray == null:
		_ray = PhysicsRayQueryParameters3D.new()
		_ray.collision_mask = 1
	_ray.from = from
	_ray.to = to
	var ex =  exclude.duplicate()
	for i in TRIES:
		_ray.exclude = ex
		var hit =  space.intersect_ray(_ray)
		if hit.is_empty():
			return {}
		var k =  kind(hit.collider)
		if k != Kind.PASS:
			hit["kind"] = k
			return hit
		ex.append(hit.rid)
	return {}


static func _down(space: PhysicsDirectSpaceState3D, at: Vector3, top: float, bottom: float, exclude: Array[RID]) -> Dictionary:
	return ray(space, Vector3(at.x, top, at.z), Vector3(at.x, bottom, at.z), exclude)


static func _is_top(h: Dictionary, lo: float, hi: float) -> bool:
	if h.is_empty() or int(h.kind) != Kind.SOLID or (h.normal as Vector3).y < TOP_Y:
		return false
	var y: float = (h.position as Vector3).y
	return y >= lo and y <= hi


static func _plane_y(ref: Dictionary, at: Vector3) -> float:
	var n: Vector3 = ref.normal
	var p: Vector3 = ref.position
	if n.y < 0.2:
		return p.y
	return p.y - (n.x * (at.x - p.x) + n.z * (at.z - p.z)) / n.y


static func _on(h: Dictionary, ref: Dictionary, tol: float) -> bool:
	if h.is_empty() or int(h.kind) != Kind.SOLID or (h.normal as Vector3).y < TOP_Y:
		return false
	return absf((h.position as Vector3).y - _plane_y(ref, h.position)) <= tol


static func _near_y(h: Dictionary, ref: Dictionary, tol: float) -> bool:
	if h.is_empty() or int(h.kind) != Kind.SOLID:
		return false
	return absf((h.position as Vector3).y - _plane_y(ref, h.position)) <= tol


static func _probe(space: PhysicsDirectSpaceState3D, at: Vector3, ref: Dictionary, up: float, down: float, 
		exclude: Array[RID]) -> Dictionary:
	var y =  _plane_y(ref, at)
	return _down(space, at, y + up, y - down, exclude)


static func _lift(n: Vector3, radius: float) -> float:
	return radius * (1.0 / clampf(n.y, TOP_Y, 1.0) - 1.0)


static func fits(space: PhysicsDirectSpaceState3D, feet: Vector3, crouch: bool, exclude: Array[RID]) -> bool:
	if _stand == null:
		_stand = CapsuleShape3D.new()
		_stand.radius = Player.RADIUS
		_stand.height = Player.FOOT_DROP * 2.0
		_crouch = CapsuleShape3D.new()
		_crouch.radius = Player.RADIUS
		_crouch.height = (Player.CROUCH_HALF + Player.RADIUS) * 2.0
	var shape =  _crouch if crouch else _stand
	var h =  shape.height * 0.5
	return clear(space, shape, Transform3D(Basis.IDENTITY, feet + Vector3.UP * (h + FIT_LIFT)), exclude)


static func clear(space: PhysicsDirectSpaceState3D, shape: Shape3D, xf: Transform3D, exclude: Array[RID]) -> bool:
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		_q.collision_mask = 1
	_q.shape = shape
	_q.transform = xf
	_q.exclude = exclude
	_q.motion = Vector3.ZERO
	for r in space.intersect_shape(_q, 16):
		if kind(r.get("collider")) != Kind.PASS:
			return false
	return true


static func _passers(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, top: float, exclude: Array[RID]) -> Array[RID]:
	if _area == null:
		_area = BoxShape3D.new()
	var lo =  Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z)) - Vector3(0.6, 0.2, 0.6)
	var hi =  Vector3(maxf(a.x, b.x), maxf(top, maxf(a.y, b.y)), maxf(a.z, b.z)) + Vector3(0.6, 0.8, 0.6)
	_area.size = hi - lo
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		_q.collision_mask = 1
	_q.shape = _area
	_q.transform = Transform3D(Basis.IDENTITY, (lo + hi) * 0.5)
	_q.exclude = exclude
	_q.motion = Vector3.ZERO
	var out =  exclude.duplicate()
	for r in space.intersect_shape(_q, 32):
		if kind(r.get("collider")) == Kind.PASS:
			out.append(r.get("rid"))
	return out


static func _sweep(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array[RID]) -> bool:
	if a.distance_squared_to(b) < 1e-06:
		return true
	if _tuck == null:
		_tuck = CapsuleShape3D.new()
		_tuck.radius = TUCK_R
		_tuck.height = TUCK_H
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		_q.collision_mask = 1
	_q.shape = _tuck
	_q.transform = Transform3D(Basis.IDENTITY, a)
	_q.exclude = exclude
	_q.motion = b - a
	var f =  space.cast_motion(_q)
	_q.motion = Vector3.ZERO
	return f.size() == 0 or f[0] >= 0.98


static func find(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, face: Vector3, exclude: Array[RID], 
		opt: Dictionary = {}) -> Dictionary:
	var dir =  Vector3(face.x, 0.0, face.z)
	if dir.length_squared() < 1e-06:
		return {}
	dir = dir.normalized()
	why = ""
	trail = ""
	var plan =  _try(space, center, feet_y, dir, dir, exclude, opt)
	if not plan.is_empty() or opt.get("water", false):
		return plan
	if why == "none":
		var to =  _toward(space, center, feet_y, dir, exclude, opt)
		if to != Vector3.ZERO and to.dot(dir) <= SQUARE:
			plan = _try(space, center, feet_y, to, dir, exclude, opt)
			if not plan.is_empty():
				return plan
	var wide: bool = why == "none" and opt.get("wide", false)
	if not wide and not SIDE_WHY.has(why):
		return {}
	var keep =  why
	var left =  Vector3.UP.cross(dir)
	var shifted =  opt.duplicate()
	shifted["from"] = center
	for shift: float in SIDE:
		if wide and absf(shift) > 0.3:
			break
		plan = _try(space, center + left * shift, feet_y, dir, dir, exclude, shifted)
		if not plan.is_empty():
			plan["side"] = true
			return plan
	why = keep
	return {}


static func _try(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, view: Vector3, 
		exclude: Array[RID], opt: Dictionary) -> Dictionary:
	var water: bool = opt.get("water", false)
	var res =  _scan_any(space, center, feet_y, dir, exclude, opt)
	if res.is_empty():
		return {}
	var n =  _wall_normal(space, center, res, dir, exclude)
	var into =  dir
	if n != Vector3.ZERO and ( - n).dot(view) >= OBLIQUE:
		into = - n
	elif water:
		if n != Vector3.ZERO:
			return _no("oblique")
	else:
		var e =  _edge_dir(space, center, feet_y, dir, view, res, exclude, opt)
		if e != Vector3.ZERO and e.dot(view) >= OBLIQUE:
			into = e
		elif n != Vector3.ZERO or dir.dot(view) < OBLIQUE:
			return _no("oblique")
	if into.dot(dir) >= SQUARE:
		return _complete(space, center, feet_y, dir, res, exclude, opt)
	var turned =  _scan_any(space, center, feet_y, into, exclude, opt)
	var plan =  {}
	if not turned.is_empty():
		plan = _complete(space, center, feet_y, into, turned, exclude, opt)
	if not plan.is_empty() or water or opt.has("from"):
		return plan
	var keep =  why
	var lip: Vector3 = res.lip
	var off =  Vector3(lip.x - center.x, 0.0, lip.z - center.z)
	var delta =  off - into * off.dot(into)
	if delta.length() > 0.05 and delta.length() <= SIDE_MAX:
		var shifted =  opt.duplicate()
		shifted["from"] = center
		var moved =  _scan_any(space, center + delta, feet_y, into, exclude, shifted)
		if not moved.is_empty():
			plan = _complete(space, center + delta, feet_y, into, moved, exclude, shifted)
			if not plan.is_empty():
				plan["side"] = true
				return plan
	if into.dot(dir) >= SKEW and dir.dot(view) >= SQUARE:
		plan = _complete(space, center, feet_y, dir, res, exclude, opt)
		if not plan.is_empty():
			return plan
	why = keep
	return {}


static func _complete(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, res: Dictionary, 
		exclude: Array[RID], opt: Dictionary) -> Dictionary:
	var plan =  _finish(space, center, feet_y, dir, res, exclude, opt)
	if plan.is_empty() and not opt.get("water", false) and not res.get("thin", false) and (why == "path" or why == "no fit"):
		var keep =  why
		var thin =  _scan_fat(space, center, feet_y, dir, exclude, opt)
		if not thin.is_empty() and float(thin.back) < float(res.back) - 0.05:
			plan = _finish(space, center, feet_y, dir, thin, exclude, opt)
		else:
			why = keep
	return plan


static func _scan_any(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, exclude: Array[RID], 
		opt: Dictionary) -> Dictionary:
	var res =  _scan(space, center, feet_y, dir, exclude, opt)
	if res.is_empty() and why == "none" and not opt.get("water", false):
		res = _scan_fat(space, center, feet_y, dir, exclude, opt)
	return res


static func _band(feet_y: float, opt: Dictionary) -> Vector2:
	if opt.get("water", false):
		var s: float = opt.get("surface", feet_y)
		return Vector2(s - WATER_LOW, s + WATER_LIP)
	return Vector2(feet_y + MIN_RISE, feet_y + MAX_RISE)


static func _flat(h: Dictionary) -> Dictionary:
	return {"position": h.position, "normal": Vector3.UP, "kind": Kind.SOLID}


static func _scan(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, exclude: Array[RID], 
		opt: Dictionary) -> Dictionary:
	var band =  _band(feet_y, opt)
	var water: bool = opt.get("water", false)
	var top =  band.y + 0.35
	var bottom =  band.x - 0.15
	var here =  _down(space, center, center.y + 0.2, bottom, exclude)
	var prev_s =  0.0
	var s =  Player.RADIUS + 0.05
	var limit =  Player.RADIUS + REACH
	var leaning =  false
	var hit =  {}
	while s <= limit + 0.001:
		var at =  center + dir * s
		var h =  _down(space, at, top, bottom, exclude)
		if not h.is_empty():
			if int(h.kind) == Kind.PERSON:
				return _no("person")
			if _is_top(h, band.x, band.y):
				if not _room(space, h.position, exclude):
					return _no("room")
				hit = h
				break
			if (h.position as Vector3).y > band.y:
				return _no("too high")
			if not water and (h.normal as Vector3).y < TOP_Y and (h.position as Vector3).y > feet_y + WALL_FLOOR:
				leaning = true
				limit = Player.RADIUS + REACH + LEAN_REACH
			elif leaning:
				break
		elif leaning:
			break
		prev_s = s
		s += STEP
	if hit.is_empty():
		return _no("none")
	if water:
		var fine =  prev_s + FINE_STEP
		while fine < s - 0.001:
			var hf =  _down(space, center + dir * fine, top, bottom, exclude)
			if _is_top(hf, (hit.position as Vector3).y + SAME_TOP, band.y) and _room(space, hf.position, exclude):
				hit = hf
				s = fine
				break
			if _is_top(hf, (hit.position as Vector3).y - SAME_TOP, (hit.position as Vector3).y + SAME_TOP):
				break
			prev_s = fine
			fine += FINE_STEP
	var ref =  _flat(hit) if water else hit
	if _on(here, ref, SAME_TOP):
		return _no("same level")
	var lo =  prev_s
	var hi =  s
	for i in BISECT:
		var mid =  (lo + hi) * 0.5
		var h =  _down(space, center + dir * mid, top, bottom, exclude)
		if _on(h, ref, SAME_TOP):
			hi = mid
			hit = h
		else:
			lo = mid
	var edge =  (lo + hi) * 0.5
	var lip =  center + dir * edge
	lip.y = _plane_y(ref, lip)
	if not water:
		if _on(_down(space, lip - dir * EDGE_OUT, top, bottom, exclude), ref, SAME_TOP):
			return _no("no edge")
		if lip.y < band.x - 0.005:
			return _no("low")
		if lip.y > band.y + 0.005:
			return _no("too high")
	return {"lip": lip, "back": edge, "body": hit.collider, "n": Vector3.UP if water else (ref.normal as Vector3)}


static func _scan_fat(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, exclude: Array[RID], 
		opt: Dictionary) -> Dictionary:
	var band =  _band(feet_y, opt)
	var left =  Vector3.UP.cross(dir)
	var reach =  Player.RADIUS + REACH
	var ex =  _passers(space, center, center + dir * reach, band.y, exclude)
	if _slab == null:
		_slab = BoxShape3D.new()
	var head =  clampf(feet_y + HEAD, band.x + 0.1, band.y)
	var d =  -1.0
	for part in 2:
		var lo =  band.x if part == 0 else head
		var hi =  head if part == 0 else band.y
		if hi - lo < 0.02:
			continue
		_slab.size = Vector3(FAT_W, hi - lo, FAT_T)
		_q.shape = _slab
		_q.transform = Transform3D(Basis(left, Vector3.UP, dir), Vector3(center.x, (lo + hi) * 0.5, center.z))
		_q.exclude = ex
		_q.motion = dir * reach
		var f =  space.cast_motion(_q)
		_q.motion = Vector3.ZERO
		if f.size() == 2 and f[1] < 1.0 and f[1] > 0.0:
			d = f[1] * reach + FAT_T * 0.5
			break
	if d < 0.0:
		return _no("none")
	var top =  band.y + 0.35
	var best =  {}
	var best_y =  - INF
	var front =  d
	for dz: float in FAT_Z:
		for dx: float in FAT_X:
			var h =  _down(space, center + dir * (d + dz) + left * dx, top, band.x - 0.02, ex)
			if h.is_empty():
				continue
			if int(h.kind) == Kind.PERSON:
				return _no("person")
			var y: float = (h.position as Vector3).y
			if y > band.y:
				return _no("too high")
			if y < band.x:
				continue
			if y > best_y + FAT_SAME:
				front = d + dz
			if y > best_y:
				best_y = y
				best = h
	if best.is_empty():
		return _no("none")
	var at =  center + dir * front
	at.y = best_y
	if not _room(space, Vector3((best.position as Vector3).x, best_y, (best.position as Vector3).z), ex):
		return _no("room")
	return {"lip": at, "back": front, "body": best.collider, "n": Vector3.UP, "thin": true}


static func _room(space: PhysicsDirectSpaceState3D, at: Vector3, exclude: Array[RID]) -> bool:
	var h =  ray(space, at + Vector3.UP * 0.02, at + Vector3.UP * ROOM, exclude)
	return h.is_empty() or int(h.kind) == Kind.PERSON


static func _wall_normal(space: PhysicsDirectSpaceState3D, center: Vector3, res: Dictionary, dir: Vector3, 
		exclude: Array[RID]) -> Vector3:
	var lip: Vector3 = res.lip
	var a =  Vector3(center.x, lip.y - (THIN_WALL if res.get("thin", false) else 0.12), center.z)
	var h =  ray(space, a, a + dir * (float(res.back) + 0.3), exclude)
	if h.is_empty() or int(h.kind) != Kind.SOLID:
		return Vector3.ZERO
	var n: Vector3 = h.normal
	if absf(n.y) >= OBLIQUE:
		return Vector3.ZERO
	n.y = 0.0
	return n.normalized() if n.length_squared() > 1e-06 else Vector3.ZERO


static func _edge_dir(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, view: Vector3, 
		res: Dictionary, exclude: Array[RID], opt: Dictionary) -> Vector3:
	var left =  Vector3.UP.cross(dir)
	var lip: Vector3 = res.lip
	var thin: bool = res.get("thin", false)
	var keep =  why
	var best =  Vector3.ZERO
	var best_dot =  -2.0
	for sgn: float in [-1.0, 1.0]:
		var from =  center + left * EDGE_SIDE * sgn
		var r =  _scan_fat(space, from, feet_y, dir, exclude, opt) if thin else _scan(space, from, feet_y, dir, exclude, opt)
		if r.is_empty():
			continue
		var p: Vector3 = r.lip
		if absf(p.y - lip.y) > STAND_TOL:
			continue
		var t =  Vector3(p.x - lip.x, 0.0, p.z - lip.z)
		if t.length() < 0.05:
			continue
		var n =  Vector3.UP.cross(t).normalized()
		if n.dot(dir) < 0.0:
			n = - n
		var dot =  n.dot(view)
		if dot > best_dot:
			best = n
			best_dot = dot
	why = keep
	return best


static func _toward(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, view: Vector3, exclude: Array[RID], 
		opt: Dictionary) -> Vector3:
	var band =  _band(feet_y, opt)
	if _cyl == null:
		_cyl = CylinderShape3D.new()
	if _q == null:
		_q = PhysicsShapeQueryParameters3D.new()
		_q.collision_mask = 1
	_cyl.radius = Player.RADIUS + REACH
	_cyl.height = band.y - band.x
	_q.shape = _cyl
	_q.transform = Transform3D(Basis.IDENTITY, Vector3(center.x, (band.x + band.y) * 0.5, center.z))
	_q.motion = Vector3.ZERO
	var ex =  exclude.duplicate()
	for i in NEAR_TRIES:
		_q.exclude = ex
		var info =  space.get_rest_info(_q)
		if info.is_empty():
			return Vector3.ZERO
		var p: Vector3 = info.point
		var to =  Vector3(p.x - center.x, 0.0, p.z - center.z)
		if kind(instance_from_id(int(info.collider_id))) == Kind.SOLID and to.length() > 0.05:
			var out =  to.normalized()
			var n: Vector3 = info.normal
			var into =  Vector3( - n.x, 0.0, - n.z)
			if into.length() > 0.5 and into.normalized().dot(out) > 0.3:
				out = into.normalized()
			if out.dot(view) >= OBLIQUE:
				return out
		ex.append(info.rid)
	return Vector3.ZERO


static func _lean(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, lip: Vector3, back: float, 
		exclude: Array[RID]) -> float:
	var out =  0.0
	var rise =  lip.y - feet_y
	for k: float in [0.25, 0.5, 0.75, 1.0]:
		var depth =  minf(0.25 + (rise - 0.4) * k, rise - WALL_FLOOR)
		if depth < 0.2:
			continue
		var a =  Vector3(center.x, lip.y - depth, center.z)
		var h =  ray(space, a, a + dir * (back + 0.05), exclude)
		if h.is_empty() or int(h.kind) != Kind.SOLID:
			continue
		out = maxf(out, (back - a.distance_to(h.position)) / depth)
	return out if out >= LEAN_MIN else 0.0


static func _finish(space: PhysicsDirectSpaceState3D, center: Vector3, feet_y: float, dir: Vector3, res: Dictionary, 
		exclude: Array[RID], opt: Dictionary) -> Dictionary:
	var lip: Vector3 = res.lip
	var left =  Vector3.UP.cross(dir)
	var rise =  lip.y - feet_y
	var water: bool = opt.get("water", false)
	var thin: bool = res.get("thin", false)
	var tier =  Tier.LOW
	if water:
		tier = Tier.HIGH
	elif rise >= HIGH_RISE:
		tier = Tier.HIGH
	elif rise >= HANDS_RISE:
		tier = Tier.MID
	if tier != Tier.LOW and not opt.get("hands", true):
		return _no("no hands")
	if tier == Tier.HIGH and not water and not opt.get("high", true):
		return _no("no high")
	var ref =  {"position": lip, "normal": res.n, "kind": Kind.SOLID}
	var sz =  Player.RADIUS + STAND_IN
	var stand_y =  lip.y
	var stand_n =  Vector3.UP
	var over =  {}
	var st =  {} if thin else _probe(space, lip + dir * sz, ref, 0.5, STAND_TOL, exclude)
	if _on(st, ref, STAND_TOL):
		stand_y = (st.position as Vector3).y
		stand_n = st.normal
		ref = st
	else:
		var depth =  0.0
		var d =  0.05
		while d <= sz and not thin:
			if not _on(_probe(space, lip + dir * d, ref, 0.5, 0.1, exclude), ref, SAME_TOP):
				break
			depth = d
			d += 0.05
		if depth >= NARROW:
			sz = depth * 0.5
			stand_y = _plane_y(ref, lip + dir * sz)
			stand_n = res.n
		else:
			over = _over(space, lip, dir, left, exclude, feet_y, opt)
			if over.is_empty():
				return _no("thin water" if water else why)
			sz = float(over.z)
			stand_y = float(over.y)
	if over.is_empty():
		stand_y += _lift(stand_n, Player.RADIUS)
	var stand =  lip + dir * sz
	stand.y = stand_y
	if over.is_empty() or not bool(over.drop):
		var side_ref =  ref if over.is_empty() else {"position": Vector3(stand.x, float(over.land), stand.z), "normal": Vector3.UP, 
			"kind": Kind.SOLID}
		for sgn in [-1.0, 1.0]:
			var sh =  _probe(space, stand + left * STAND_SIDE * sgn, side_ref, 0.5, 0.3, exclude)
			if not _on(sh, side_ref, SIDE_TOL):
				return _no("stand side")
	var ex =  exclude
	var crouch =  false
	if not fits(space, stand, false, ex):
		if not over.is_empty() or not fits(space, stand, true, ex):
			return _no("no fit")
		crouch = true
	var lean =  0.0
	if not water and not thin:
		lean = _lean(space, center, feet_y, dir, lip, float(res.back), exclude)
		if lean > LEAN_MAX:
			return _no("lean")
		if float(res.back) > Player.RADIUS + REACH + lean * rise + 0.05:
			return _no("far")
	var path_ex =  _passers(space, center, stand, lip.y + 1.2, exclude)
	var hang =  lip - dir * (TUCK_R * sqrt(1.0 + lean * lean) + 0.03 + lean * maxf(0.0, lip.y - (center.y - TUCK_H * 0.5 + TUCK_R)))
	hang.y = center.y
	var start: Vector3 = opt.get("from", center)
	if (hang - center).dot(dir) <= 0.0:
		hang = Vector3(center.x, center.y, center.z)
	var high_y =  maxf(center.y, maxf(lip.y, stand_y) + TUCK_H * 0.5 + 0.05)
	var top_at =  Vector3(hang.x, high_y, hang.z)
	var above =  Vector3(stand.x, high_y, stand.z)
	if not _sweep(space, start, hang, path_ex) or not _sweep(space, hang, top_at, path_ex)\
	or not _sweep(space, top_at, above, path_ex):
		return _no("path")
	if not over.is_empty() and not _sweep(space, above, stand + Vector3.UP * (TUCK_H * 0.5 + 0.05), path_ex):
		return _no("path over")
	var hand_in =  HAND_IN if over.is_empty() else minf(HAND_IN, float(over.wt) * 0.5)
	var hands =  Vector2(-1.0, -1.0)
	var hand_y =  Vector2.ZERO
	var grip_ref =  {"position": lip, "normal": res.n, "kind": Kind.SOLID}
	for side in 2:
		var sgn =  1.0 if side == 0 else -1.0
		for x: float in HAND_X:
			var hp =  lip + dir * hand_in + left * x * sgn
			var hh =  _probe(space, hp, grip_ref, 0.4, 0.2, exclude)
			var ok =  _on(hh, grip_ref, HAND_TOL)
			if not ok and not over.is_empty() and not water:
				for dx: float in [0.0, -0.04, 0.04]:
					hh = _probe(space, hp + left * dx, grip_ref, 0.4, 0.2, exclude)
					ok = _near_y(hh, grip_ref, HAND_TOL)
					if ok:
						break
			if ok:
				hands[side] = x
				hand_y[side] = (hh.position as Vector3).y - lip.y
				break
	if tier != Tier.LOW and hands.x < 0.0 and hands.y < 0.0:
		return _no("no grip")
	if hands.x < 0.0:
		hands.x = HAND_X[2]
	if hands.y < 0.0:
		hands.y = HAND_X[2]
	var wy =  maxf(feet_y + WALL_FLOOR, lip.y - WALL_DOWN)
	var wa =  Vector3(center.x, wy, center.z)
	var wh =  ray(space, wa, wa + dir * (float(res.back) + 0.15), exclude)
	var wall =  not wh.is_empty() and int(wh.kind) == Kind.SOLID and absf((wh.normal as Vector3).y) < OBLIQUE
	return {"tier": tier, "lip": lip, "dir": dir, "rise": rise, "back": float(res.back), "stand": stand, 
		"stand_z": sz, "stand_y": stand_y - lip.y, "crouch": crouch, "wall": wall, "hands": hands, 
		"body": res.body, "over": not over.is_empty(), "wall_t": float(over.get("wt", 0.0)), 
		"drop": float(over.get("land", lip.y)) - lip.y, "lean": lean, "hand_y": hand_y}


static func _over(space: PhysicsDirectSpaceState3D, lip: Vector3, dir: Vector3, left: Vector3, exclude: Array[RID], 
		feet_y: float, opt: Dictionary) -> Dictionary:
	var water: bool = opt.get("water", false)
	var wt =  0.0
	var d =  OVER_STEP
	var thick =  NARROW if water else THIN_MAX
	while d < thick:
		var solid =  false
		if water:
			solid = _is_top(_down(space, lip + dir * d, lip.y + 0.5, lip.y - 0.1, exclude), lip.y - SAME_TOP, lip.y + SAME_TOP)
		else:
			for dx: float in FAT_X:
				var hw =  _down(space, lip + dir * d + left * dx, lip.y + 0.5, lip.y - OVER_UNDER, exclude)
				if not hw.is_empty() and int(hw.kind) != Kind.PASS:
					solid = true
					break
		if not solid:
			break
		wt = d
		d += OVER_STEP
	if d >= thick:
		return _no("narrow")
	if not water:
		for sgn: float in [-1.0, 1.0]:
			var wide =  false
			for dz: float in [0.0, wt * 0.5, wt]:
				for dx: float in OVER_SIDE:
					var hs =  _down(space, lip + dir * (dz + 0.004) + left * dx * sgn, lip.y + 0.3, lip.y - 0.2, exclude)
					if not hs.is_empty() and int(hs.kind) == Kind.SOLID:
						wide = true
						break
				if wide:
					break
			if not wide:
				return _no("narrow")
	var max_drop =  OVER_DROP if water else float(opt.get("drop", LAND_DROP))
	var z =  wt + Player.RADIUS + STAND_IN
	var at =  lip + dir * z
	var h =  _down(space, at, lip.y + 0.5, lip.y - max_drop, exclude)
	var land =  - INF
	if not h.is_empty():
		if int(h.kind) != Kind.SOLID or (h.position as Vector3).y > lip.y - SAME_TOP:
			return _no("no landing")
		land = (h.position as Vector3).y
	var wet =  false
	var w =  Waters.body_at(Vector3(at.x, maxf(land, lip.y - OVER_DROP) + 0.02, at.z), OVER_DROP)
	if w != null and w.surface_y() > land and w.surface_y() < lip.y - SAME_TOP:
		land = w.surface_y()
		wet = true
	if land == - INF or ( not wet and (h.normal as Vector3).y < TOP_Y):
		return _no("no landing")
	var drop =  wet or land < lip.y - (STEP_DOWN if water else LAND_STEP)
	if drop and not wet:
		var spot =  Vector3(at.x, land, at.z)
		for sgn in [-1.0, 1.0]:
			var sh =  _down(space, spot + left * STAND_SIDE * sgn, land + 0.5, land - 0.3, exclude)
			if not _is_top(sh, land - SIDE_TOL, land + SIDE_TOL):
				return _no("no landing")
		if not fits(space, spot, false, exclude):
			return _no("no landing")
	return {"z": z, "wt": maxf(wt, OVER_STEP), "land": land, "drop": drop, "wet": wet, 
		"y": lip.y - DROP_FEET if drop else land}


static func clear_small(space: PhysicsDirectSpaceState3D, feet: Vector3, exclude: Array[RID], place: bool) -> void :
	if not Net.authority():
		return
	if _stand == null:
		fits(space, feet, false, exclude)
	_q.shape = _stand
	_q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (_stand.height * 0.5 + FIT_LIFT))
	_q.exclude = exclude
	_q.motion = Vector3.ZERO
	var i =  0
	for r in space.intersect_shape(_q, 16):
		var rb =  r.get("collider") as RigidBody3D
		if rb == null or rb is DollPart or rb.freeze or PropGrip.held(rb) or kind(rb) != Kind.PASS:
			continue
		var d =  rb.global_position - feet
		d.y = 0.0
		if d.length_squared() < 0.0001:
			d = Basis(Vector3.UP, TAU * 0.37 * float(i)) * Vector3.RIGHT * 0.01
		i += 1
		var dir =  d.normalized()
		var need =  Player.RADIUS + footprint(rb) * 0.5 + 0.04 - d.length()
		if need <= 0.0:
			continue
		rb.sleeping = false
		if place:
			rb.global_position += dir * need
		rb.linear_velocity = dir * clampf(need / 0.12, 1.0, 4.0) + Vector3.UP * 0.4
