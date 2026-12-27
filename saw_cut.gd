class_name SawCut
extends RefCounted

const BITS =  [20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 18, 17, 16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6]
const ARC_STEP =  0.014
const STEP =  0.012
const STEPS_MAX =  5
const SEG =  0.11
const SAME_PLANE =  0.02
const TOUCH =  0.002
const LOOSE_GAP =  0.1
const LEAVE_GAP =  0.03
const LEAVE_TIME =  0.15
const CORE =  0.06
const IN_MIN =  0.002
const REACH =  1.2
const POSES_MAX =  48
const RECENT =  6
const THROUGH_MAX =  0.03
const THROUGH_SHARE =  0.15
const KERF_NEAR =  0.04
const KERF_TILT =  0.92
const FRICTION =  0.25
const WALL_DEPTH =  0.02
const WALL_FORCE =  150.0

static var _used =  {}


class Solid extends RefCounted:
	var part =  ""
	var id =  0
	var cell: DollCells.Cell
	var rel =  Transform3D.IDENTITY
	var poses: Array = []
	var flat =  PackedVector2Array()
	var hub =  Vector3.ZERO
	var axis =  Vector3.RIGHT
	var u =  Vector3.UP
	var v =  Vector3.BACK
	var d =  INF
	var far =  0.0
	var fresh =  0
	var deep =  0.0
	var bone =  false
	var runs: Array = []
	var bites =  0
	var tries =  0
	var kerf: Array = []


var rd: Ragdoll
var part: String
var body: DollPart
var solids: Array[Solid] = []
var hard =  false
var fresh =  0
var length =  0.0
var deep =  0.0
var at =  Vector3.ZERO
var out =  Vector3.UP
var exit_at =  Vector3.ZERO
var exit_dir =  Vector3.UP
var bone =  false
var bites =  0
var gone_t =  0.0
var idle =  0.0

var _front: StaticBody3D
var _drum: CylinderShape3D
var _bit =  -1
var _r =  0.5
var _d =  INF
var _rim =  INF
var _far =  0.0
var _serial =  -1


func _init(ragdoll: Ragdoll, name: String) -> void :
	rd = ragdoll
	part = name
	body = rd.body(name)


func alive() -> bool:
	return is_instance_valid(rd) and is_instance_valid(body) and body.is_inside_tree() and not rd.gone_parts.has(part)


func engaged() -> bool:
	for s in solids:
		if not s.poses.is_empty():
			return true
	return false


static func box_of(body: DollPart) -> Array:
	var cs =  body.get_child(0) as CollisionShape3D
	var box =  cs.shape as BoxShape3D
	return [box.size * 0.5, cs.position]


static func frame(axis: Vector3) -> Array:
	var u =  axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	return [u, axis.cross(u)]


static func section(half: Vector3, off: Vector3, planes: Array, hub: Vector3, axis: Vector3, u: Vector3, v: Vector3, plane =  0.0) -> PackedVector2Array:
	var c =  off - hub
	var mid =  axis.dot(c) - plane
	var ext =  absf(axis.x) * half.x + absf(axis.y) * half.y + absf(axis.z) * half.z
	if absf(mid) > ext - IN_MIN:
		return PackedVector2Array()
	var poly =  PackedVector2Array([Vector2( - REACH, - REACH), Vector2(REACH, - REACH), Vector2(REACH, REACH), Vector2( - REACH, REACH)])
	var base =  hub + axis * plane
	for a in 3:
		poly = _clip(poly, u[a], v[a], off[a] + half[a] - base[a])
		if poly.size() < 3:
			return PackedVector2Array()
		poly = _clip(poly, - u[a], - v[a], half[a] - off[a] + base[a])
		if poly.size() < 3:
			return PackedVector2Array()
	for pl: Array in planes:
		var n: Vector3 = pl[0]
		poly = _clip(poly, n.dot(u), n.dot(v), float(pl[1]) - n.dot(base))
		if poly.size() < 3:
			return PackedVector2Array()
	return poly


static func _clip(poly: PackedVector2Array, nx: float, ny: float, d: float) -> PackedVector2Array:
	var n =  poly.size()
	var all =  true
	for p in poly:
		if nx * p.x + ny * p.y > d:
			all = false
			break
	if all:
		return poly
	var res =  PackedVector2Array()
	var p =  poly[n - 1]
	var hp =  nx * p.x + ny * p.y - d
	for q in poly:
		var hq =  nx * q.x + ny * q.y - d
		if (hp < 0.0 and hq > 0.0) or (hp > 0.0 and hq < 0.0):
			res.append(p.lerp(q, hp / (hp - hq)))
		if hq <= 0.0:
			res.append(q)
		p = q
		hp = hq
	return res


static func reach(poly: PackedVector2Array) -> float:
	var n =  poly.size()
	if n < 3:
		return INF
	if Geometry2D.is_point_in_polygon(Vector2.ZERO, poly):
		return 0.0
	var best =  INF
	var p =  poly[n - 1]
	for q in poly:
		var pq =  q - p
		var l =  pq.length_squared()
		var t =  clampf( - p.dot(pq) / l, 0.0, 1.0) if l > 1e-12 else 0.0
		best = minf(best, (p + pq * t).length_squared())
		p = q
	return sqrt(best)


func _sync() -> void :
	var cells =  rd.limbs.cells if rd.limbs != null else null
	var now =  -1 if cells == null else cells.version
	if now == _serial and not solids.is_empty():
		return
	_serial = now
	var was =  {}
	for s in solids:
		was[[s.part, s.id]] = s
	solids.clear()
	var list: Array = []
	if cells == null:
		var b =  box_of(body)
		var c =  DollCells.Cell.new()
		c.part = part
		c.half = b[0]
		c.off = b[1]
		c.host = part
		list = [c]
	else:
		list = cells.carried(part)
	var kin =  {}
	for old: Solid in was.values():
		kin[old.part] = old
	for c: DollCells.Cell in list:
		var s: Solid = was.get([c.part, c.id])
		if s == null:
			s = Solid.new()
			s.part = c.part
			s.id = c.id
			var parent: Solid = kin.get(c.part)
			if parent != null:
				var shift =  c.rel.affine_inverse() * parent.rel
				for q: Array in parent.poses:
					s.poses.append([shift * (q[0] as Vector3), (shift.basis * (q[1] as Vector3)).normalized(), q[2]])
				for k: Array in parent.kerf:
					var n =  (shift.basis * (k[0] as Vector3)).normalized()
					s.kerf.append([n, float(k[1]) + n.dot(shift.origin)])
		s.cell = c
		s.rel = c.rel
		solids.append(s)


func look(hub_w: Vector3, axis_w: Vector3, r: float, thick: float) -> bool:
	_sync()
	_r = r
	_d = INF
	_rim = INF
	_far = 0.0
	hard = false
	fresh = 0
	var xf =  body.global_transform
	for s in solids:
		var inv =  (xf * s.rel).affine_inverse()
		s.hub = inv * hub_w
		s.axis = (inv.basis * axis_w).normalized()
		var f =  frame(s.axis)
		s.u = f[0]
		s.v = f[1]
		s.flat = section(s.cell.half, s.cell.off, s.cell.planes, s.hub, s.axis, s.u, s.v)
		s.d = reach(s.flat)
		s.far = 0.0
		for p in s.flat:
			s.far = maxf(s.far, p.length())
		_d = minf(_d, s.d)
		_rim = minf(_rim, s.d)
		_far = maxf(_far, s.far)
		if s.d < r + LEAVE_GAP:
			for side in [ - thick, thick]:
				_rim = minf(_rim, reach(section(s.cell.half, s.cell.off, s.cell.planes, s.hub, s.axis, s.u, s.v, float(side))))
	for i in range(1, body.get_child_count()):
		var cs =  body.get_child(i) as CollisionShape3D
		if cs != null and not cs.has_meta("solid"):
			_look_extra(cs, hub_w, axis_w)
	return _rim < r + LEAVE_GAP


func _look_extra(cs: CollisionShape3D, hub_w: Vector3, axis_w: Vector3) -> void :
	if cs.disabled or cs.is_queued_for_deletion():
		return
	var half =  Vector3.ZERO
	var off =  Vector3.ZERO
	if cs.shape is BoxShape3D:
		half = (cs.shape as BoxShape3D).size * 0.5
	elif cs.shape is ConvexPolygonShape3D:
		var ab =  AABB()
		var pts =  (cs.shape as ConvexPolygonShape3D).points
		for i in pts.size():
			ab = AABB(pts[i], Vector3.ZERO) if i == 0 else ab.expand(pts[i])
		half = ab.size * 0.5
		off = ab.get_center()
	else:
		return
	var inv =  (body.global_transform * cs.transform).affine_inverse()
	var axis =  (inv.basis * axis_w).normalized()
	var f =  frame(axis)
	var poly =  section(half, off, [], inv * hub_w, axis, f[0], f[1])
	var d =  reach(poly)
	if d == INF:
		return
	var far =  0.0
	for p in poly:
		far = maxf(far, p.length())
	_rim = minf(_rim, d)
	if d < _r and far > _r:
		hard = true


func in_kerf() -> bool:
	for s in solids:
		for pl: Array in s.cell.planes:
			if absf((pl[0] as Vector3).dot(s.axis)) > 0.9 and absf((pl[0] as Vector3).dot(s.hub) - float(pl[1])) < 0.03:
				return true
		for k: Array in s.kerf:
			if absf((k[0] as Vector3).dot(s.axis)) > 0.9 and absf((k[0] as Vector3).dot(s.hub) - float(k[1])) < 0.03:
				return true
	return false


func seat() -> void :
	for s in solids:
		if s.poses.is_empty():
			s.poses.append([s.hub, s.axis, _r])


func touching() -> bool:
	return _rim < _r


func depth_now() -> float:
	return maxf(0.0, _r - _d)


func scan() -> void :
	fresh = 0
	bone = false
	deep = 0.0
	length = 0.0
	var sum =  Vector3.ZERO
	var hub_sum =  Vector3.ZERO
	var last =  Vector3.INF
	var last_dir =  Vector3.UP
	var xf =  body.global_transform
	for s in solids:
		s.fresh = 0
		s.deep = 0.0
		s.runs = []
		if s.d >= _r or s.far <= _r:
			continue
		var bone_r =  DollTissue.bone_radius(s.part)
		var bone_axis =  DollTissue.bone_axis(s.part)
		s.bone = false
		s.runs = _arcs(s, s.hub, s.axis, s.u, s.v, s.flat)
		var place =  xf * s.rel
		for run: Array in s.runs:
			for p: Vector3 in run:
				sum += place * p
				s.fresh += 1
				s.deep = maxf(s.deep, _beyond(s, p))
				if bone_r > 0.0 and (p - bone_axis * p.dot(bone_axis)).length() < bone_r:
					s.bone = true
			last = place * (run[run.size() - 1] as Vector3)
			last_dir = (place.basis * s.axis.cross((run[run.size() - 1] as Vector3) - s.hub)).normalized()
		if s.fresh > 0:
			hub_sum += place * s.hub * s.fresh
		fresh += s.fresh
		deep = maxf(deep, s.deep)
		bone = bone or s.bone
	if fresh == 0:
		return
	length = maxf(fresh * ARC_STEP, ARC_STEP)
	at = sum / fresh
	out = (at - hub_sum / fresh).normalized()
	exit_at = last
	exit_dir = last_dir


func _beyond(s: Solid, p: Vector3) -> float:
	if s.poses.is_empty():
		return maxf(0.0, _r - s.d)
	var best =  INF
	for i in range(maxi(0, s.poses.size() - RECENT), s.poses.size()):
		var q: Array = s.poses[i]
		var to =  p - (q[0] as Vector3)
		var h =  to.dot(q[1])
		if absf(h) < SAME_PLANE:
			best = minf(best, (to - (q[1] as Vector3) * h).length() - float(q[2]))
	return best if best < INF else STEP


func _arcs(s: Solid, hub: Vector3, axis: Vector3, u: Vector3, v: Vector3, poly: PackedVector2Array) -> Array:
	var out_runs =  []
	if poly.size() < 3:
		return out_runs
	var lo =  - PI
	var hi =  PI
	var base =  0.0
	if not Geometry2D.is_point_in_polygon(Vector2.ZERO, poly):
		var c =  Vector2.ZERO
		for p in poly:
			c += p
		base = (c / poly.size()).angle()
		lo = 0.0
		hi = 0.0
		for p in poly:
			var a =  angle_difference(base, p.angle())
			lo = minf(lo, a)
			hi = maxf(hi, a)
	var n =  maxi(2, ceili((hi - lo) / (ARC_STEP / _r)))
	var run =  []
	for i in n + 1:
		var q =  Vector2.from_angle(base + lerpf(lo, hi, float(i) / n)) * _r
		var keep =  Geometry2D.is_point_in_polygon(q, poly)
		if keep:
			var p =  hub + u * q.x + v * q.y
			if s.poses.is_empty() or _beyond(s, p) > - TOUCH:
				run.append(p)
				continue
		if not run.is_empty():
			out_runs.append(run)
			run = []
	if not run.is_empty():
		out_runs.append(run)
	return out_runs


func advance() -> Array:
	var lines =  []
	for s in solids:
		if s.fresh == 0 or s.deep < (STEP if not s.poses.is_empty() else STEP * 0.4):
			continue
		var from_hub =  s.hub
		var from_axis =  s.axis
		if s.poses.is_empty():
			var away =  Vector3.ZERO
			for run: Array in s.runs:
				for p: Vector3 in run:
					away += p - s.hub
			from_hub = s.hub - away.normalized() * maxf(0.0, s.deep - STEP * 0.5)
		else:
			var last: Array = s.poses[s.poses.size() - 1]
			from_hub = last[0]
			from_axis = last[1]
		var n =  clampi(ceili(s.deep / STEP), 1, 40)
		for i in mini(n, STEPS_MAX):
			var k =  float(i + 1) / n
			var hub =  from_hub.lerp(s.hub, k)
			var axis =  from_axis.lerp(s.axis, k).normalized()
			var f =  frame(axis)
			var poly =  section(s.cell.half, s.cell.off, s.cell.planes, hub, axis, f[0], f[1])
			for run: Array in _arcs(s, hub, axis, f[0], f[1], poly):
				var kp =  kerf_plane(s, hub, axis)
				lines.append([s, on_kerf(s, _chords(run), axis, hub), kp[0]])
			s.poses.append([hub, axis, _r])
			if s.poses.size() > POSES_MAX:
				s.poses.pop_front()
		s.bites += 1
		bites += 1
	return lines


func kerf_plane(s: Solid, hub: Vector3, axis: Vector3) -> Array:
	var d =  axis.dot(hub)
	var centre =  s.cell.off
	for k: Array in s.kerf:
		var n: Vector3 = k[0]
		if absf(n.dot(axis)) < KERF_TILT:
			continue
		var p =  centre - axis * (axis.dot(centre) - d)
		if absf(n.dot(p) - float(k[1])) < KERF_NEAR:
			return k
	var made =  [axis, d]
	s.kerf.append(made)
	return made


func on_kerf(s: Solid, pts: PackedVector3Array, axis: Vector3, hub: Vector3) -> PackedVector3Array:
	var k =  kerf_plane(s, hub, axis)
	var n: Vector3 = k[0]
	for i in pts.size():
		pts[i] -= n * (n.dot(pts[i]) - float(k[1]))
	return pts


static func _chords(run: Array) -> PackedVector3Array:
	var pts =  PackedVector3Array()
	var n =  maxi(1, ceili((run.size() - 1) * ARC_STEP / SEG))
	for i in n + 1:
		pts.append(run[roundi(float(i) / n * (run.size() - 1))])
	if run.size() == 1:
		pts = PackedVector3Array([run[0], run[0]])
	return pts


func finished() -> Array[Solid]:
	var res: Array[Solid] = []
	for s in solids:
		if not s.poses.is_empty() and s.d < INF and s.far < _r + minf(THROUGH_MAX, (s.far - s.d) * THROUGH_SHARE) and s.tries < 3:
			res.append(s)
	return res


func hold(machine: CollisionObject3D, hub_local: Vector3, size: float, feed: float, thick: float, stand: Array) -> void :
	if not rd.is_dynamic(part) or body.freeze:
		drop(machine)
		return
	if _front == null:
		_take(machine, hub_local, thick, stand)
		if _front == null:
			return
	var layer =  1 << int(BITS[_bit])
	if body.collision_mask & layer == 0:
		body.collision_mask |= layer
	var want =  maxf(CORE, _rim - (feed if fresh > 0 or hard else LOOSE_GAP)) / size
	if absf(_drum.radius - want) > 1e-05:
		_drum.radius = want
	body.sleeping = false


func wall(axis_w: Vector3, dt: float) -> void :
	if fresh == 0 or not rd.is_dynamic(part) or body.freeze or depth_now() < WALL_DEPTH:
		return
	var arm =  at - body.global_position
	var v =  (body.linear_velocity + body.angular_velocity.cross(arm)).dot(axis_w)
	var push =  clampf( - v * body.mass, - WALL_FORCE * dt, WALL_FORCE * dt)
	body.apply_impulse(axis_w * push, arm)


func away(hub_w: Vector3, axis_w: Vector3) -> Vector3:
	var to =  Vector3.ZERO
	for s in solids:
		for p in s.flat:
			to += (body.global_basis * s.rel.basis) * (s.u * p.x + s.v * p.y)
	if to.length_squared() < 1e-06:
		to = body.global_position - hub_w
	to -= axis_w * to.dot(axis_w)
	return to.normalized() if to.length_squared() > 1e-06 else Vector3.UP


func _take(machine: CollisionObject3D, hub_local: Vector3, thick: float, stand: Array) -> void :
	_bit = -1
	for i in BITS.size():
		if not _used.has(i):
			_bit = i
			break
	if _bit < 0:
		return
	_used[_bit] = true
	_front = StaticBody3D.new()
	_front.name = "SawFront"
	_front.collision_layer = 1 << int(BITS[_bit])
	_front.collision_mask = 0
	var grip =  PhysicsMaterial.new()
	grip.friction = FRICTION
	_front.physics_material_override = grip
	_front.set_meta("surface", "metal")
	_drum = CylinderShape3D.new()
	_drum.height = thick * 2.0
	_drum.radius = CORE
	var cs =  CollisionShape3D.new()
	cs.shape = _drum
	cs.position = hub_local
	cs.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_front.add_child(cs)
	for s: Shape3D in stand:
		var c =  CollisionShape3D.new()
		c.shape = s
		_front.add_child(c)
	machine.add_child(_front)
	(machine as PhysicsBody3D).add_collision_exception_with(body)


func drop(machine: CollisionObject3D) -> void :
	if _front == null:
		return
	if is_instance_valid(body):
		body.collision_mask &= ~ (1 << int(BITS[_bit]))
		if is_instance_valid(machine):
			(machine as PhysicsBody3D).remove_collision_exception_with(body)
	if is_instance_valid(_front):
		_front.queue_free()
	_front = null
	_used.erase(_bit)
	_bit = -1
