extends SkeletonModifier3D

var grad =  Vector2.ZERO
var at =  Vector2.ZERO
var lift =  0.0
var weight =  0.0

const LIMBS =  [["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"], 
	["LeftArm", "LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm", "RightHand"]]
const NEAR =  Vector2(0.12, 0.45)

var _tried =  false
var _hips =  -1
var _order: PackedInt32Array = []
var _limbs: Array[PackedInt32Array] = []


func _setup(skel: Skeleton3D) -> void :
	_tried = true
	_hips = skel.find_bone("mixamorig_Hips")
	if _hips < 0:
		return
	var open: Array[int] = [_hips]
	while not open.is_empty():
		var b: int = open.pop_front()
		_order.append(b)
		for c in skel.get_bone_children(b):
			open.append(c)
	for names: Array in LIMBS:
		var ids =  PackedInt32Array()
		for n: String in names:
			ids.append(skel.find_bone("mixamorig_" + n))
		if not ids.has(-1):
			_limbs.append(ids)


func set_plane(world_grad: Vector2, origin_xz: Vector2, up: float) -> void :
	grad = world_grad
	at = origin_xz
	lift = up
	weight = 1.0


func clear() -> void :
	weight = 0.0


func height(p: Vector3) -> float:
	return (lift + grad.dot(Vector2(p.x - at.x, p.z - at.y))) * weight


static func _upright(m: Basis) -> Basis:
	var y =  m.y.normalized()
	var x =  (m.x - y * m.x.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


func _process_modification_with_delta(_delta: float) -> void :
	if weight <= 0.0:
		return
	var skel =  get_skeleton()
	if skel == null:
		return
	if not _tried:
		_setup(skel)
	if _hips < 0:
		return
	var g =  skel.global_transform
	var gi =  g.affine_inverse()
	var k =  grad * weight
	var shear =  Basis(Vector3(1.0, k.x, 0.0), Vector3.UP, Vector3(0.0, k.y, 1.0))
	var s =  gi.basis * shear * g.basis
	var orig: Array[Transform3D] = []
	orig.resize(_order.size())
	var made =  {}
	for i in _order.size():
		orig[i] = skel.get_bone_global_pose(_order[i])
	for i in _order.size():
		var b =  _order[i]
		var nb =  _upright(s * orig[i].basis)
		made[b] = nb
		var par =  skel.get_bone_parent(b)
		var pb: Basis = made[par] if made.has(par) else (skel.get_bone_global_pose(par).basis if par >= 0 else Basis())
		skel.set_bone_pose_rotation(b, (pb.inverse() * nb).get_rotation_quaternion())
	var hw =  g * orig[0].origin
	var lifted =  orig[0].origin + gi.basis * (Vector3.UP * height(hw))
	var hp =  skel.get_bone_parent(_hips)
	var hl =  skel.get_bone_global_pose(hp).affine_inverse() * lifted if hp >= 0 else lifted
	skel.set_bone_pose_position(_hips, hl)
	if _limbs.is_empty():
		return
	var ends =  {}
	var floor_y =  INF
	for ids in _limbs:
		var e =  skel.get_bone_global_pose(ids[2])
		ends[ids[2]] = Transform3D(made.get(ids[2], e.basis), _orig_of(ids[2], orig).origin)
		floor_y = minf(floor_y, _orig_of(ids[2], orig).origin.y)
		floor_y = minf(floor_y, _orig_of(ids[1], orig).origin.y)
	for ids in _limbs:
		var e: Transform3D = ends[ids[2]]
		var mo =  _orig_of(ids[1], orig).origin
		var en =  1.0 - smoothstep(NEAR.x, NEAR.y, e.origin.y - floor_y)
		var mn =  1.0 - smoothstep(NEAR.x, NEAR.y, mo.y - floor_y)
		if en <= 0.0 and mn <= 0.0:
			continue
		var now =  skel.get_bone_global_pose(ids[2]).origin
		var goal =  now.lerp(e.origin + gi.basis * (Vector3.UP * height(g * e.origin)), en)
		if en > 0.0:
			_reach(skel, ids, goal, e.basis)
		if mn > 0.0:
			var pm =  skel.get_bone_global_pose(ids[1]).origin
			var hw2 =  g * skel.get_bone_global_pose(ids[0]).origin
			var touch =  _contact(hw2, g * mo + Vector3.UP * height(g * mo), hw2.distance_to(g * pm))
			_aim(skel, ids[0], pm, pm.lerp(gi * touch, mn))
			_aim(skel, ids[1], skel.get_bone_global_pose(ids[2]).origin, goal)
			_set_global(skel, ids[2], e.basis)


func _contact(root: Vector3, goal: Vector3, reach: float) -> Vector3:
	var n =  Vector3( - grad.x * weight, 1.0, - grad.y * weight).normalized()
	var h =  n.dot(root - goal)
	if absf(h) >= reach:
		return goal
	var c =  root - n * h
	var u =  goal - c
	if u.length_squared() < 1e-08:
		return goal
	return c + u.normalized() * sqrt(reach * reach - h * h)


func _orig_of(bone: int, orig: Array[Transform3D]) -> Transform3D:
	var i =  _order.find(bone)
	return orig[i] if i >= 0 else Transform3D()


func _aim(skel: Skeleton3D, bone: int, tip: Vector3, goal: Vector3) -> void :
	var t =  skel.get_bone_global_pose(bone)
	var from =  tip - t.origin
	var to =  goal - t.origin
	if from.length_squared() < 1e-08 or to.length_squared() < 1e-08:
		return
	from = from.normalized()
	to = to.normalized()
	if from.dot(to) < 0.99999:
		_set_global(skel, bone, Basis(Quaternion(from, to)) * t.basis.orthonormalized())


func _set_global(skel: Skeleton3D, bone: int, b: Basis) -> void :
	var par =  skel.get_bone_parent(bone)
	var pb =  skel.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
	skel.set_bone_pose_rotation(bone, (pb.inverse() * b.orthonormalized()).get_rotation_quaternion())


func _reach(skel: Skeleton3D, ids: PackedInt32Array, target: Vector3, end_basis: Basis) -> void :
	var a =  skel.get_bone_global_pose(ids[0])
	var pb =  skel.get_bone_global_pose(ids[1]).origin
	var pc =  skel.get_bone_global_pose(ids[2]).origin
	var pa =  a.origin
	var l1 =  pa.distance_to(pb)
	var l2 =  pb.distance_to(pc)
	var d =  target - pa
	if d.length_squared() < 1e-08 or l1 < 0.0001 or l2 < 0.0001:
		return
	var dist =  clampf(d.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir =  d.normalized()
	var pole =  (pb - pa) - dir * (pb - pa).dot(dir)
	if pole.length_squared() < 1e-08:
		pole = (pc - pa).cross(dir).cross(dir)
		if pole.length_squared() < 1e-08:
			return
	pole = pole.normalized()
	var x =  (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var knee =  pa + dir * x + pole * sqrt(maxf(l1 * l1 - x * x, 0.0))
	var from_a =  (pb - pa).normalized()
	var to_a =  (knee - pa).normalized()
	if from_a.dot(to_a) < 0.99999:
		_set_global(skel, ids[0], Basis(Quaternion(from_a, to_a)) * a.basis.orthonormalized())
	var b2 =  skel.get_bone_global_pose(ids[1])
	var c2 =  skel.get_bone_global_pose(ids[2]).origin
	var from_b =  (c2 - b2.origin).normalized()
	var to_b =  (pa + dir * dist - b2.origin).normalized()
	if from_b.dot(to_b) < 0.99999:
		_set_global(skel, ids[1], Basis(Quaternion(from_b, to_b)) * b2.basis.orthonormalized())
	_set_global(skel, ids[2], end_basis)
