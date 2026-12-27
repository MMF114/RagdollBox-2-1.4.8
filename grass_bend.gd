class_name GrassBend
extends RefCounted

const SIZE =  256
const CELL =  0.2
const HOLD =  1.2
const RECOVER =  6.0
const REACH =  22.0
const MARGIN =  0.14
const MAX_HITS =  256
const RESTAMP =  0.5
const MOVE =  0.05
const DRIFT =  0.12
const DRIFT_MAX =  0.6

var texture: ImageTexture
var center =  Vector2.ZERO

var _image: Image
var _bytes =  PackedByteArray()
var _s =  PackedFloat32Array()
var _dx =  PackedFloat32Array()
var _dz =  PackedFloat32Array()
var _hold =  PackedFloat32Array()
var _ci =  PackedInt32Array()
var _cj =  PackedInt32Array()
var _active =  {}
var _dirty =  false
var _query =  PhysicsShapeQueryParameters3D.new()
var _box =  BoxShape3D.new()
var _seen =  {}
var _clock =  0.0

static var _shape_boxes =  {}


func _init() -> void :
	var n =  SIZE * SIZE
	var row =  PackedByteArray()
	row.resize(SIZE * 4)
	for i in SIZE:
		row[i * 4] = 128
		row[i * 4 + 1] = 128
	for j in SIZE:
		_bytes.append_array(row)
	_s.resize(n)
	_dx.resize(n)
	_dz.resize(n)
	_hold.resize(n)
	_ci.resize(n)
	_cj.resize(n)
	_image = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, _bytes)
	texture = ImageTexture.create_from_image(_image)
	_query.shape = _box
	_query.collision_mask = 1 | 2
	_query.collide_with_areas = false
	_query.collide_with_bodies = true


func follow(at: Vector3) -> void :
	center = Vector2(snappedf(at.x, CELL), snappedf(at.z, CELL))


func scan(space: PhysicsDirectSpaceState3D, field: GrassField, dt: float) -> void :
	_clock += dt
	var tall =  GrassField.HEIGHT * GrassField.TALL * field.height_scale
	_box.size = Vector3(REACH * 2.0 + 2.0, field.y_hi - field.y_lo + tall * 2.0 + 0.6, REACH * 2.0 + 2.0)
	_query.transform = Transform3D(Basis.IDENTITY, 
		Vector3(center.x, (field.y_lo + field.y_hi) * 0.5 + tall * 0.5, center.y))
	var hits =  space.intersect_shape(_query, MAX_HITS)
	for h in hits:
		var co =  h.collider as CollisionObject3D
		if co == null or co is StaticBody3D:
			continue
		var owner_id =  co.shape_find_owner(int(h.shape))
		var holder =  co.shape_owner_get_owner(owner_id) as Node3D
		if holder == null or co.shape_owner_get_shape_count(owner_id) == 0:
			continue
		var box =  holder.global_transform * _local_box(co.shape_owner_get_shape(owner_id, 0))
		var bottom =  box.position.y
		var mid =  box.get_center()
		var c =  Vector2(mid.x, mid.z)
		var g =  field.ground_at(c.x, c.y)
		if g.a <= 0.0:
			continue
		var hg =  GrassField.HEIGHT * g.b * GrassField.TALL * field.height_scale
		var pen =  (g.r + hg - bottom) / maxf(hg, 0.05)
		if pen <= 0.0:
			continue
		var key =  (h.rid as RID).get_id() * 64 + int(h.shape)
		var last = _seen.get(key)
		if last != null and _clock - float(last[0]) < RESTAMP and c.distance_to(last[1]) < MOVE\
		and absf(bottom - float(last[2])) < MOVE:
			continue
		_seen[key] = [_clock, c, bottom]
		var v =  Vector3.ZERO
		if co is RigidBody3D:
			v = (co as RigidBody3D).linear_velocity
		elif co is CharacterBody3D:
			v = (co as CharacterBody3D).velocity
		stamp(c, Vector2(box.size.x, box.size.z) * 0.5, clampf(pen * 1.3, 0.0, 1.0), 
			(Vector2(v.x, v.z) * DRIFT).limit_length(DRIFT_MAX), HOLD)
	if _seen.size() > 4096:
		_seen.clear()


func blast(at: Vector3, radius: float, ground_y: float) -> void :
	var s =  clampf(1.0 - (at.y - ground_y) / maxf(radius, 0.1), 0.0, 1.0)
	stamp(Vector2(at.x, at.z), Vector2.ONE * radius * 1.2, s, Vector2.ZERO, HOLD * 3.0, 0.15)


func stamp(c: Vector2, half: Vector2, strength: float, drift: Vector2, hold: float, inner =  0.55) -> void :
	if strength <= 0.01:
		return
	var rx =  half.x + MARGIN
	var rz =  half.y + MARGIN
	var i0 =  floori((c.x - rx) / CELL)
	var i1 =  floori((c.x + rx) / CELL)
	var j0 =  floori((c.y - rz) / CELL)
	var j1 =  floori((c.y + rz) / CELL)
	for j in range(j0, j1 + 1):
		var dz =  ((float(j) + 0.5) * CELL - c.y) / rz
		for i in range(i0, i1 + 1):
			var dx =  ((float(i) + 0.5) * CELL - c.x) / rx
			var q =  sqrt(dx * dx + dz * dz)
			if q >= 1.0:
				continue
			var s =  strength * (1.0 - smoothstep(inner, 1.0, q))
			var idx =  posmod(i, SIZE) + posmod(j, SIZE) * SIZE
			var mine =  _ci[idx] == i and _cj[idx] == j and _active.has(idx)
			var cur =  _s[idx] if mine else 0.0
			if s <= cur:
				if s >= cur * 0.9:
					_hold[idx] = maxf(_hold[idx], hold)
				continue
			var dir =  Vector2(dx, dz) / maxf(q, 0.0001) * smoothstep(0.0, 0.35, q) + drift
			dir = dir.limit_length(1.0)
			_s[idx] = s
			_dx[idx] = dir.x
			_dz[idx] = dir.y
			_hold[idx] = hold
			_ci[idx] = i
			_cj[idx] = j
			_active[idx] = true
			_write(idx)
			_dirty = true


func decay(dt: float) -> void :
	if _active.is_empty():
		if _dirty:
			_upload()
		return
	var half =  SIZE * CELL * 0.5
	var gone: Array[int] = []
	for idx: int in _active:
		if _hold[idx] > 0.0:
			_hold[idx] -= dt
		else:
			_s[idx] -= dt / RECOVER
		var away =  absf((float(_ci[idx]) + 0.5) * CELL - center.x) > half\
		or absf((float(_cj[idx]) + 0.5) * CELL - center.y) > half
		if _s[idx] <= 0.0 or away:
			_s[idx] = 0.0
			gone.append(idx)
		_write(idx)
	for idx in gone:
		_active.erase(idx)
	_upload()


func active_cells() -> int:
	return _active.size()


func _write(idx: int) -> void :
	var s =  _s[idx]
	var o =  idx * 4
	_bytes[o] = clampi(roundi(128.0 + 127.0 * _dx[idx] * s), 1, 255)
	_bytes[o + 1] = clampi(roundi(128.0 + 127.0 * _dz[idx] * s), 1, 255)
	_bytes[o + 2] = clampi(roundi(s * 255.0), 0, 255)


func _upload() -> void :
	_image = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, _bytes)
	texture.update(_image)
	_dirty = false


static func _local_box(shape: Shape3D) -> AABB:
	if shape is BoxShape3D:
		var s =  (shape as BoxShape3D).size
		return AABB( - s * 0.5, s)
	if shape is SphereShape3D:
		var r =  (shape as SphereShape3D).radius
		return AABB( - Vector3.ONE * r, Vector3.ONE * r * 2.0)
	if shape is CapsuleShape3D:
		var cap =  shape as CapsuleShape3D
		return AABB(Vector3( - cap.radius, - cap.height * 0.5, - cap.radius), 
			Vector3(cap.radius * 2.0, cap.height, cap.radius * 2.0))
	if shape is CylinderShape3D:
		var cyl =  shape as CylinderShape3D
		return AABB(Vector3( - cyl.radius, - cyl.height * 0.5, - cyl.radius), 
			Vector3(cyl.radius * 2.0, cyl.height, cyl.radius * 2.0))
	var id =  shape.get_instance_id()
	if _shape_boxes.has(id):
		return _shape_boxes[id]
	var box =  AABB()
	if shape is ConvexPolygonShape3D:
		var pts =  (shape as ConvexPolygonShape3D).points
		if not pts.is_empty():
			box = AABB(pts[0], Vector3.ZERO)
			for p in pts:
				box = box.expand(p)
	else:
		var dm =  shape.get_debug_mesh()
		if dm != null:
			box = dm.get_aabb()
	_shape_boxes[id] = box
	return box
