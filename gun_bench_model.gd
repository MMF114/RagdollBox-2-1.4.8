class_name GunBenchModel
extends RefCounted

const FLOOR =  -0.9
const TOP =  FLOOR + 0.92
const LAMP_AT =  Vector3(-0.38, FLOOR + 1.47, -0.02)

const PARTS =  [
	[Vector3(0.0, FLOOR + 0.46, 0.0), Vector3(1.5, 0.92, 0.7)], 
	[Vector3(0.0, FLOOR + 1.36, -0.32), Vector3(1.5, 0.88, 0.06)], 
]

const COLORS =  {
	"frame": [Color("1e2227"), 0.5, 0.7], 
	"wood": [Color("b08455"), 0.72, 0.0], 
	"edge": [Color("7d5a36"), 0.75, 0.0], 
	"panel": [Color("2c3137"), 0.82, 0.1], 
	"drawer": [Color("46505a"), 0.55, 0.45], 
	"front": [Color("353d45"), 0.5, 0.5], 
	"steel": [Color("9aa0a8"), 0.35, 0.9], 
	"mat": [Color("2b5648"), 0.9, 0.0], 
	"yellow": [Color("e8b92a"), 0.6, 0.0], 
	"red": [Color("b83a2c"), 0.6, 0.0], 
	"blue": [Color("2c66a8"), 0.6, 0.0], 
	"rubber": [Color("141516"), 0.92, 0.0], 
	"olive": [Color("596848"), 0.65, 0.2], 
	"white": [Color("d8dade"), 0.5, 0.1], 
	"bulb": [Color("fff1c8"), 0.4, 0.0], 
}

static var _mesh: ArrayMesh
static var _mats =  {}


static func material(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var row: Array = COLORS[key]
	var m =  StandardMaterial3D.new()
	m.resource_name = "GunBench_" + key
	m.albedo_color = row[0]
	m.roughness = float(row[1])
	m.metallic = float(row[2])
	if key == "bulb":
		m.emission_enabled = true
		m.emission = Color(1.0, 0.9, 0.68)
		m.emission_energy_multiplier = 2.4
	_mats[key] = m
	return m


static func _at(pos: Vector3, rot =  Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos)


static func _box(s: Vector3) -> Array:
	var b =  BoxMesh.new()
	b.size = s
	return b.get_mesh_arrays()


static func _cyl(r: float, h: float, seg =  16, r_top =  -1.0) -> Array:
	var c =  CylinderMesh.new()
	c.top_radius = r if r_top < 0.0 else r_top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c.get_mesh_arrays()


static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var p =  []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			p.append([_box(Vector3(0.05, 0.86, 0.05)), "frame", _at(Vector3(sx * 0.7, FLOOR + 0.43, sz * 0.3))])
		p.append([_box(Vector3(0.04, 0.04, 0.6)), "frame", _at(Vector3(sx * 0.7, FLOOR + 0.15, 0.0))])
		p.append([_box(Vector3(0.04, 0.88, 0.04)), "frame", _at(Vector3(sx * 0.71, FLOOR + 1.36, -0.32))])
	for sz in [-1.0, 1.0]:
		p.append([_box(Vector3(1.4, 0.04, 0.04)), "frame", _at(Vector3(0.0, FLOOR + 0.15, sz * 0.3))])
		p.append([_box(Vector3(1.4, 0.08, 0.035)), "frame", _at(Vector3(0.0, FLOOR + 0.82, sz * 0.3))])
	p.append([_box(Vector3(1.36, 0.02, 0.56)), "panel", _at(Vector3(0.0, FLOOR + 0.18, 0.0))])
	p.append([_box(Vector3(1.5, 0.055, 0.7)), "wood", _at(Vector3(0.0, TOP - 0.0275, 0.0))])
	p.append([_box(Vector3(1.504, 0.02, 0.704)), "edge", _at(Vector3(0.0, TOP - 0.065, 0.0))])

	p.append([_box(Vector3(0.46, 0.62, 0.58)), "drawer", _at(Vector3(0.45, FLOOR + 0.53, 0.0))])
	for i in 3:
		var y =  FLOOR + 0.33 + i * 0.2
		p.append([_box(Vector3(0.42, 0.17, 0.014)), "front", _at(Vector3(0.45, y, 0.296))])
		p.append([_box(Vector3(0.2, 0.018, 0.022)), "steel", _at(Vector3(0.45, y + 0.035, 0.312))])
	p.append([_box(Vector3(0.36, 0.3, 0.3)), "olive", _at(Vector3(-0.38, FLOOR + 0.34, 0.02))])
	p.append([_box(Vector3(0.3, 0.02, 0.022)), "steel", _at(Vector3(-0.38, FLOOR + 0.43, 0.176))])
	p.append([_box(Vector3(0.24, 0.2, 0.34)), "frame", _at(Vector3(0.02, FLOOR + 0.29, 0.0))])

	p.append([_box(Vector3(1.42, 0.8, 0.02)), "panel", _at(Vector3(0.0, FLOOR + 1.36, -0.32))])
	p.append([_box(Vector3(1.5, 0.03, 0.2)), "edge", _at(Vector3(0.0, FLOOR + 1.785, -0.25))])
	for y in [FLOOR + 1.18, FLOOR + 1.52]:
		p.append([_box(Vector3(1.36, 0.014, 0.012)), "steel", _at(Vector3(0.0, y, -0.304))])

	var bins =  ["yellow", "red", "blue", "yellow", "blue"]
	for i in bins.size():
		var x =  -0.58 + i * 0.145
		p.append([_box(Vector3(0.12, 0.075, 0.1)), bins[i], _at(Vector3(x, FLOOR + 1.565, -0.255), Vector3(-12.0, 0.0, 0.0))])
		p.append([_box(Vector3(0.1, 0.012, 0.08)), "rubber", _at(Vector3(x, FLOOR + 1.6, -0.247), Vector3(-12.0, 0.0, 0.0))])

	p.append([_box(Vector3(0.028, 0.22, 0.01)), "steel", _at(Vector3(0.2, FLOOR + 1.34, -0.3))])
	p.append([_box(Vector3(0.062, 0.05, 0.012)), "steel", _at(Vector3(0.2, FLOOR + 1.46, -0.3))])
	p.append([_box(Vector3(0.03, 0.26, 0.022)), "wood", _at(Vector3(0.33, FLOOR + 1.33, -0.297))])
	p.append([_box(Vector3(0.11, 0.04, 0.036)), "steel", _at(Vector3(0.33, FLOOR + 1.47, -0.292))])
	var grips =  ["red", "yellow", "blue"]
	for i in grips.size():
		var x =  0.46 + i * 0.07
		p.append([_cyl(0.014, 0.09, 10), grips[i], _at(Vector3(x, FLOOR + 1.43, -0.295))])
		p.append([_cyl(0.004, 0.13, 6), "steel", _at(Vector3(x, FLOOR + 1.32, -0.295))])
	p.append([_box(Vector3(0.012, 0.16, 0.012)), "red", _at(Vector3(0.08, FLOOR + 1.36, -0.3), Vector3(0.0, 0.0, 8.0))])
	p.append([_box(Vector3(0.012, 0.16, 0.012)), "red", _at(Vector3(0.11, FLOOR + 1.36, -0.3), Vector3(0.0, 0.0, -8.0))])
	p.append([_box(Vector3(0.02, 0.07, 0.012)), "steel", _at(Vector3(0.095, FLOOR + 1.47, -0.3))])

	p.append([_box(Vector3(0.72, 0.004, 0.44)), "mat", _at(Vector3(-0.08, TOP + 0.002, 0.04))])
	for x in [-0.3, 0.14]:
		p.append([_box(Vector3(0.05, 0.03, 0.13)), "frame", _at(Vector3(x, TOP + 0.019, 0.04))])
		for sz in [-1.0, 1.0]:
			p.append([_box(Vector3(0.05, 0.1, 0.02)), "rubber", _at(Vector3(x, TOP + 0.075, 0.04 + sz * 0.045), Vector3(sz * 14.0, 0.0, 0.0))])

	p.append([_box(Vector3(0.13, 0.05, 0.16)), "frame", _at(Vector3(-0.62, TOP + 0.025, 0.2))])
	p.append([_box(Vector3(0.11, 0.09, 0.03)), "steel", _at(Vector3(-0.62, TOP + 0.095, 0.15))])
	p.append([_box(Vector3(0.11, 0.09, 0.03)), "steel", _at(Vector3(-0.62, TOP + 0.095, 0.24))])
	p.append([_cyl(0.012, 0.2, 10), "steel", _at(Vector3(-0.62, TOP + 0.075, 0.26), Vector3(90.0, 0.0, 0.0))])
	p.append([_cyl(0.006, 0.15, 8), "steel", _at(Vector3(-0.62, TOP + 0.075, 0.355), Vector3(0.0, 0.0, 90.0))])

	p.append([_cyl(0.035, 0.012, 16), "frame", _at(Vector3(-0.64, TOP + 0.006, -0.2))])
	p.append([_box(Vector3(0.018, 0.4, 0.018)), "white", _at(Vector3(-0.6, TOP + 0.2, -0.17), Vector3(8.0, 0.0, -12.0))])
	p.append([_box(Vector3(0.018, 0.3, 0.018)), "white", _at(Vector3(-0.47, TOP + 0.44, -0.08), Vector3(40.0, 0.0, -62.0))])
	p.append([_cyl(0.075, 0.09, 16, 0.028), "white", _at(LAMP_AT)])
	p.append([_cyl(0.05, 0.006, 16), "bulb", _at(LAMP_AT + Vector3(0.0, -0.043, 0.0))])

	p.append([_box(Vector3(0.11, 0.065, 0.075)), "olive", _at(Vector3(0.5, TOP + 0.0325, -0.14), Vector3(0.0, 14.0, 0.0))])
	p.append([_box(Vector3(0.11, 0.065, 0.075)), "olive", _at(Vector3(0.62, TOP + 0.0325, -0.1), Vector3(0.0, -8.0, 0.0))])
	p.append([_cyl(0.03, 0.15, 14), "blue", _at(Vector3(0.36, TOP + 0.075, -0.2))])
	p.append([_cyl(0.018, 0.03, 12), "white", _at(Vector3(0.36, TOP + 0.165, -0.2))])
	p.append([_cyl(0.017, 0.2, 12), "rubber", _at(Vector3(0.52, TOP + 0.03, 0.14), Vector3(0.0, 20.0, 90.0))])
	p.append([_cyl(0.024, 0.05, 12), "rubber", _at(Vector3(0.6, TOP + 0.03, 0.111), Vector3(0.0, 20.0, 90.0))])
	p.append([_box(Vector3(0.05, 0.014, 0.03)), "frame", _at(Vector3(0.52, TOP + 0.007, 0.14), Vector3(0.0, 20.0, 0.0))])
	p.append([_box(Vector3(0.14, 0.008, 0.021)), "frame", _at(Vector3(0.26, TOP + 0.004, 0.2), Vector3(0.0, -24.0, 0.0))])

	var groups =  {}
	var order: Array[String] = []
	for row: Array in p:
		var key: String = row[1]
		if not groups.has(key):
			groups[key] = MeshBatch.new()
			order.append(key)
		(groups[key] as MeshBatch).add_arrays(row[0], row[2], Vector3.ONE)
	_mesh = ArrayMesh.new()
	for key in order:
		(groups[key] as MeshBatch).commit(_mesh, material(key))
	return _mesh
