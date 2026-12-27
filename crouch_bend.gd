class_name CrouchBend
extends RefCounted

const MAX =  deg_to_rad(30.0)
const FROM =  deg_to_rad(15.0)
const FULL =  deg_to_rad(75.0)
const TAU =  0.15
const REACH =  0.34
const HEAD_RADIUS =  0.12
const MAX_SKIPS =  4

var amount =  0.0

var _q =  PhysicsShapeQueryParameters3D.new()


func _init() -> void :
	var s =  SphereShape3D.new()
	s.radius = HEAD_RADIUS
	_q.shape = s
	_q.collision_mask = 1
	_q.margin = 0.004


func reset(look: SkeletonModifier3D) -> void :
	amount = 0.0
	if look != null:
		look.set(&"bend", 0.0)


func update(dt: float, look: SkeletonModifier3D, on: bool, pitch: float, yaw: float, eye: Vector3, 
		world: World3D, exclude: Array) -> void :
	if look == null:
		return
	var want =  0.0
	if on:
		want = MAX * smoothstep(FROM, FULL, - pitch)
		if want > 0.0001 and world != null:
			var shift: Variant = look.get(&"shift")
			want = minf(want, MAX * _room(world.direct_space_state, exclude, eye - (shift as Vector3 if shift is Vector3 else Vector3.ZERO), yaw))
	amount += (want - amount) * (1.0 - exp( - maxf(dt, 0.0) / TAU))
	if want <= 0.0 and amount < 0.0001:
		amount = 0.0
	look.set(&"bend", amount)


func _room(space: PhysicsDirectSpaceState3D, exclude: Array, from: Vector3, yaw: float) -> float:
	var ex: Array[RID] = []
	ex.assign(exclude)
	_q.exclude = ex
	_q.motion = Vector3( - sin(yaw), 0.0, - cos(yaw)) * REACH
	for i in MAX_SKIPS:
		_q.transform = Transform3D(Basis.IDENTITY, from)
		var r =  space.cast_motion(_q)
		if r.size() < 2 or r[0] >= 1.0:
			return 1.0
		_q.transform = Transform3D(Basis.IDENTITY, from + _q.motion * r[1])
		var info =  space.get_rest_info(_q)
		if info.is_empty() or WeaponObstruction.blocks(instance_from_id(int(info.collider_id))):
			return r[0]
		ex.append(info.rid)
		_q.exclude = ex
	return 1.0
