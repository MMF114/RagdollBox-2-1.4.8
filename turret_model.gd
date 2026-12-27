class_name TurretModel
extends RefCounted

const FLOOR =  -0.25
const DISC_Y =  FLOOR + 0.5
const MAST_DROP =  0.15
const PIVOT =  Vector3(0.0, 0.27, 0.0)
const LENS =  Vector3(0.0, 0.1, -0.284)
const LED =  Vector3(0.0, 0.136, 0.3)
const BARREL_AT =  Vector3(0.09, -0.02, -0.25)
const MUZZLE =  Vector3(0.0, 0.0, -0.63)
const EJECT =  Vector3(0.34, 0.0, -0.08)
const SMOKE_AT =  Vector3(0.0, 0.14, 0.5)

const BASE_PARTS =  [
	[Vector3(0.0, FLOOR + 0.03, 0.0), Vector3(0.84, 0.06, 0.84)], 
	[Vector3(0.0, FLOOR + 0.2, 0.0), Vector3(0.28, 0.28, 0.28)], 
]
const YOKE_SHAPES =  [
	[Vector3(0.0, 0.0, 0.0), Vector3(0.44, 0.05, 0.44)], 
	[Vector3(0.0, 0.15, 0.0), Vector3(0.77, 0.32, 0.16)], 
]
const HEAD_SHAPES =  [
	[Vector3(0.0, 0.02, -0.04), Vector3(0.48, 0.36, 0.52)], 
	[Vector3(0.0, -0.03, 0.02), Vector3(0.66, 0.14, 0.46)], 
	[Vector3(0.0, -0.02, -0.58), Vector3(0.28, 0.11, 0.62)], 
	[Vector3(0.0, -0.01, 0.44), Vector3(0.38, 0.26, 0.5)], 
]

const COLORS =  {
	"dark": [Color("23272d"), 0.45, 0.75], 
	"olive": [Color("5a6b4e"), 0.55, 0.25], 
	"rear": [Color("3e4a36"), 0.6, 0.2], 
	"steel": [Color("8a9099"), 0.35, 0.9], 
	"hazard": [Color("f2c230"), 0.5, 0.0], 
	"rubber": [Color("141516"), 0.9, 0.0], 
	"glass": [Color("1a0606"), 0.08, 0.0], 
}
const CHAR =  0.32

static var _meshes =  {}
static var _mats =  {}


static func material(key: String, charred =  false) -> StandardMaterial3D:
	var id =  key + ("#" if charred else "")
	if _mats.has(id):
		return _mats[id]
	var row: Array = COLORS[key]
	var m =  StandardMaterial3D.new()
	var c: Color = row[0]
	m.albedo_color = c.darkened(1.0 - CHAR) if charred else c
	m.roughness = maxf(float(row[1]), 0.8) if charred else float(row[1])
	m.metallic = float(row[2]) * (0.4 if charred else 1.0)
	_mats[id] = m
	return m


static func _at(pos: Vector3, rot =  Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos)


static func _box(s: Vector3) -> Array:
	var b =  BoxMesh.new()
	b.size = s
	return b.get_mesh_arrays()


static func _cyl(r: float, h: float, seg =  24, r_top =  -1.0) -> Array:
	var c =  CylinderMesh.new()
	c.top_radius = r if r_top < 0.0 else r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c.get_mesh_arrays()


static func _build(parts: Array, charred =  false) -> ArrayMesh:
	var groups =  {}
	var order: Array[String] = []
	for p: Array in parts:
		var key: String = p[1]
		if not groups.has(key):
			groups[key] = MeshBatch.new()
			order.append(key)
		(groups[key] as MeshBatch).add_arrays(p[0], p[2], Vector3.ONE)
	var mesh =  ArrayMesh.new()
	for key in order:
		(groups[key] as MeshBatch).commit(mesh, material(key, charred))
	return mesh


static func _cached(id: String, make: Callable) -> ArrayMesh:
	if not _meshes.has(id):
		_meshes[id] = make.call()
	return _meshes[id]


static func base_mesh() -> ArrayMesh:
	return _cached("base", func() -> ArrayMesh:
		var p =  []
		p.append([_cyl(0.42, 0.06, 8), "dark", _at(Vector3(0.0, FLOOR + 0.03, 0.0), Vector3(0.0, 22.5, 0.0))])
		for i in 4:
			var a =  TAU * (float(i) + 0.5) / 4.0
			var out =  Vector3(cos(a), 0.0, sin(a))
			p.append([_box(Vector3(0.12, 0.05, 0.5)), "dark", 
				_at(out * 0.36 + Vector3(0.0, FLOOR + 0.03, 0.0), Vector3(0.0, - rad_to_deg(a) + 90.0, 0.0))])
			p.append([_box(Vector3(0.14, 0.035, 0.08)), "rubber", 
				_at(out * 0.6 + Vector3(0.0, FLOOR + 0.0175, 0.0), Vector3(0.0, - rad_to_deg(a) + 90.0, 0.0))])
			p.append([_box(Vector3(0.025, 0.12, 0.16)), "dark", 
				_at(out * 0.19 + Vector3(0.0, FLOOR + 0.11, 0.0), Vector3(0.0, - rad_to_deg(a) + 90.0, 0.0))])
		p.append([_cyl(0.12, 0.26, 20), "steel", _at(Vector3(0.0, FLOOR + 0.19, 0.0))])
		p.append([_cyl(0.17, 0.06, 24), "hazard", _at(Vector3(0.0, FLOOR + 0.12, 0.0))])
		p.append([_cyl(0.138, 0.03, 24), "dark", _at(Vector3(0.0, FLOOR + 0.32, 0.0))])
		return _build(p))


static func yoke_mesh(charred =  false) -> ArrayMesh:
	return _cached("yoke" + ("#" if charred else ""), func() -> ArrayMesh:
		var p =  []
		p.append([_cyl(0.085, 0.32, 20), "steel", _at(Vector3(0.0, -0.17, 0.0))])
		p.append([_cyl(0.22, 0.05, 28), "dark", _at(Vector3.ZERO)])
		p.append([_box(Vector3(0.76, 0.04, 0.16)), "dark", _at(Vector3(0.0, 0.02, 0.0))])
		for sx in [-1.0, 1.0]:
			p.append([_box(Vector3(0.045, 0.32, 0.15)), "dark", _at(Vector3(sx * 0.36, 0.17, 0.0))])
			p.append([_cyl(0.055, 0.04, 16), "steel", _at(Vector3(sx * 0.4, PIVOT.y, 0.0), Vector3(0.0, 0.0, 90.0))])
			p.append([_box(Vector3(0.04, 0.12, 0.04)), "hazard", _at(Vector3(sx * 0.36, 0.1, 0.078))])
		return _build(p, charred))


static func _head_parts(p: Array) -> void :
	p.append([_box(Vector3(0.46, 0.3, 0.42)), "olive", _at(Vector3.ZERO)])
	p.append([_box(Vector3(0.48, 0.05, 0.44)), "dark", _at(Vector3(0.0, 0.175, 0.0))])
	p.append([_box(Vector3(0.4, 0.24, 0.04)), "dark", _at(Vector3(0.0, 0.0, -0.23))])
	p.append([_cyl(0.065, 0.05, 20), "dark", _at(Vector3(0.0, LENS.y, -0.255), Vector3(90.0, 0.0, 0.0))])
	for sx in [-1.0, 1.0]:
		p.append([_cyl(0.07, 0.46, 16), "dark", _at(Vector3(sx * 0.26, -0.03, 0.02), Vector3(90.0, 0.0, 0.0))])
		p.append([_cyl(0.074, 0.03, 16), "steel", _at(Vector3(sx * 0.26, -0.03, -0.2), Vector3(90.0, 0.0, 0.0))])
	p.append([_box(Vector3(0.36, 0.24, 0.48)), "rear", _at(Vector3(0.0, -0.01, 0.44))])
	p.append([_box(Vector3(0.37, 0.04, 0.12)), "hazard", _at(Vector3(0.0, 0.12, 0.6))])
	for i in 4:
		p.append([_box(Vector3(0.006, 0.12, 0.03)), "dark", _at(Vector3(0.183, -0.01, 0.3 + 0.06 * float(i)))])
		p.append([_box(Vector3(0.006, 0.12, 0.03)), "dark", _at(Vector3(-0.183, -0.01, 0.3 + 0.06 * float(i)))])
	p.append([_cyl(0.006, 0.22, 6), "steel", _at(Vector3(0.12, 0.22, 0.6))])
	p.append([_cyl(0.012, 0.012, 8), "dark", _at(Vector3(0.12, 0.336, 0.6))])


static func _barrel_parts(p: Array, at: Vector3) -> void :
	var xf =  Transform3D(Basis.IDENTITY, at)
	p.append([_cyl(0.04, 0.56, 16), "dark", xf * _at(Vector3(0.0, 0.0, -0.28), Vector3(90.0, 0.0, 0.0))])
	for i in 3:
		p.append([_cyl(0.046, 0.02, 16), "dark", xf * _at(Vector3(0.0, 0.0, -0.1 - 0.06 * float(i)), Vector3(90.0, 0.0, 0.0))])
	p.append([_cyl(0.052, 0.09, 16), "steel", xf * _at(Vector3(0.0, 0.0, -0.585), Vector3(90.0, 0.0, 0.0))])
	p.append([_cyl(0.022, 0.002, 12), "rubber", xf * _at(Vector3(0.0, 0.0, -0.631), Vector3(90.0, 0.0, 0.0))])


static func head_mesh() -> ArrayMesh:
	return _cached("head", func() -> ArrayMesh:
		var p =  []
		_head_parts(p)
		return _build(p))


static func barrel_mesh() -> ArrayMesh:
	return _cached("barrel", func() -> ArrayMesh:
		var p =  []
		_barrel_parts(p, Vector3.ZERO)
		return _build(p))


static func lens_mesh() -> ArrayMesh:
	return _cached("lens", func() -> ArrayMesh:
		var p =  []
		p.append([_cyl(0.046, 0.008, 20), "glass", _at(Vector3.ZERO, Vector3(90.0, 0.0, 0.0))])
		return _build(p))


static func led_mesh() -> ArrayMesh:
	return _cached("led", func() -> ArrayMesh:
		var p =  []
		p.append([_box(Vector3(0.05, 0.014, 0.03)), "glass", _at(Vector3.ZERO)])
		return _build(p))


static func wreck_mesh() -> ArrayMesh:
	return _cached("wreck", func() -> ArrayMesh:
		var p =  []
		_head_parts(p)
		p.append([_cyl(0.046, 0.008, 20), "glass", _at(LENS, Vector3(90.0, 0.0, 0.0))])
		for sx in [-1.0, 1.0]:
			_barrel_parts(p, Vector3(sx * BARREL_AT.x, BARREL_AT.y, BARREL_AT.z))
		return _build(p, true))


static func wreck_parts() -> Array:
	return HEAD_SHAPES.duplicate(true)
