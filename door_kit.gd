class_name DoorKit
extends RefCounted

const DEFAULT_SIZE =  Vector3(0.9, 2.1, 0.045)
const MIN_SIZE =  Vector3(0.3, 0.5, 0.02)
const MAX_SIZE =  Vector3(4.0, 5.0, 0.3)
const HANDLE_Y =  1.0
const TILE =  1.0
const RAIL_H =  0.12
const RAIL_T =  0.012
const RAIL_GAP =  0.04
const RAIL_AT =  [0.18, 0.82]
const RAIL_TINT =  Color(0.72, 0.68, 0.64)
const METAL =  Color(0.48, 0.48, 0.47)
const LEVER_LEN =  0.12
const LEVER_BAR =  Vector3(0.12, 0.018, 0.022)
const NECK_R =  0.009
const NECK =  0.05
const ROSE_R =  0.027
const ROSE_T =  0.008

static var _cyl =  {}


static func clamp_size(s: Vector3) -> Vector3:
	return s.abs().clamp(MIN_SIZE, MAX_SIZE)


static func pivot(size: Vector3) -> Vector3:
	var inset =  clampf(size.x * 0.13, 0.06, 0.2)
	return Vector3(size.x - inset, minf(HANDLE_Y, size.y * 0.5), - size.z * 0.5)


static func def_for(size: Vector3) -> Dictionary:
	var p =  pivot(size)
	return {"size": [size.x, size.y, size.z], "pivot": [p.x, p.y, p.z], "turn": 1, 
		"slab": {"kit": "slab"}, "lever": {"kit": "lever"}}


static func mesh_of(size: Vector3) -> Callable:
	return func(md: Variant, _k: float) -> ArrayMesh:
		if not (md is Dictionary):
			return null
		match str((md as Dictionary).get("kit", "")):
			"slab":
				return slab(size)
			"lever":
				return lever(size)
		return null


static func slab(size: Vector3) -> ArrayMesh:
	var mesh =  ArrayMesh.new()
	var body =  MeshBatch.new()
	body.add_box(Transform3D(Basis.IDENTITY, Vector3(size.x * 0.5, size.y * 0.5, - size.z * 0.5)), size, 
		Vector2(size.x / TILE, size.y / TILE))
	body.commit(mesh, MapTextures.plain(Color.WHITE, 0.82, 0.0, "wood"))
	var rails =  MeshBatch.new()
	var rw =  maxf(size.x - RAIL_GAP * 2.0, 0.05)
	for k in RAIL_AT:
		var y =  size.y * float(k)
		for side in [1.0, -1.0]:
			var z =  RAIL_T * 0.5 if side > 0.0 else - size.z - RAIL_T * 0.5
			rails.add_box(Transform3D(Basis.IDENTITY, Vector3(size.x * 0.5, y, z)), Vector3(rw, RAIL_H, RAIL_T), 
				Vector2(rw / TILE, RAIL_H / TILE))
	rails.commit(mesh, MapTextures.plain(RAIL_TINT, 0.82, 0.0, "wood"))
	return mesh


static func lever(size: Vector3) -> ArrayMesh:
	var b =  MeshBatch.new()
	var half =  size.z * 0.5
	var turn =  Basis(Vector3.RIGHT, PI * 0.5)
	for side in [1.0, -1.0]:
		b.add_arrays(_cylinder(ROSE_R, ROSE_T), Transform3D(turn, Vector3(0.0, 0.0, side * (half + ROSE_T * 0.5))), Vector3.ONE)
		b.add_arrays(_cylinder(NECK_R, NECK), Transform3D(turn, Vector3(0.0, 0.0, side * (half + NECK * 0.5))), Vector3.ONE)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3( - LEVER_LEN * 0.5 + NECK_R, 0.0, side * (half + NECK))), LEVER_BAR)
	var mesh =  ArrayMesh.new()
	b.commit(mesh, MapTextures.plain(METAL, 0.38, 0.7))
	return mesh


static func _cylinder(r: float, h: float) -> Array:
	var key =  "%f|%f" % [r, h]
	if not _cyl.has(key):
		var c =  CylinderMesh.new()
		c.top_radius = r
		c.bottom_radius = r
		c.height = h
		c.radial_segments = 20
		c.rings = 0
		_cyl[key] = c.get_mesh_arrays()
	return _cyl[key]


static func build(entry: Dictionary) -> Door:
	var raw: Variant = entry.get("size")
	var size =  DEFAULT_SIZE
	if raw is Array and (raw as Array).size() >= 3:
		size = Vector3(float(raw[0]), float(raw[1]), float(raw[2]))
	size = clamp_size(size)
	var basis =  Basis.IDENTITY
	if entry.get("q") is Array and (entry.q as Array).size() == 4:
		var q: Array = entry.q
		basis = Basis(Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3])).normalized())
	var p: Vector3 = MapBuilder.vec3_of(entry.get("p"), Vector3.ZERO)
	var frame =  Transform3D(basis, p + basis * Vector3( - size.x * 0.5, 0.0, size.z * 0.5))
	var door =  Door.build(def_for(size), frame, 1.0, mesh_of(size))
	door.start_bolt = MapBuilder.flag(entry.get("locked"), false)
	door.bolt = door.start_bolt
	return door
