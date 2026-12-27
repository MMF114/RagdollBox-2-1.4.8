class_name WeaponOptic
extends RefCounted

const TAG =  "rd"
const SOURCE =  "res://resources/weapons/attachments/RMR.scn"
const RED_DOT =  preload("res://resources/fx/shaders/red_dot.gdshader")
const BUILTIN_MOUNTS =  {
	"DesertEagle": {"parent": "Bolt", "surface": 0.0265, "seat": Vector3(0.0, 0.03, 0.066), 
		"jaw": Vector2(0.015, 0.019), "hide": [], "skin": ["Slide_Mesh", "Black oxide | slide"]}, 
	"MP7": {"parent": "", "surface": 0.0501, "seat": Vector3(0.0, 0.0535, 0.1), 
		"jaw": Vector2(0.0105, 0.044), "hide": ["FrontSight", "RearSight"], "skin": ["Body_Mesh", "Dark machined steel"]}, 
}
static var MOUNTS: Dictionary = BUILTIN_MOUNTS.duplicate(true)
const JAW =  0.003
const PLATE_OVER =  0.002
const BOLT_HEAD =  Vector3(0.002, 0.004, 0.004)

static var _measured =  false
static var _optic_xf =  Transform3D.IDENTITY
static var _seat =  Vector3.ZERO
static var _axis =  Vector3.ZERO


static func can_mount(id: String) -> bool:
	return MOUNTS.has(id)


static func sight_for(id: String, iron: Transform3D) -> Transform3D:
	if not can_mount(id) or not _measure():
		return iron
	var seat: Vector3 = MOUNTS[id].seat
	return Transform3D(iron.basis, Vector3(iron.origin.x, seat.y + _axis.y - _seat.y, iron.origin.z))


static func mount(weapon: Node3D, id: String) -> void :
	if not can_mount(id):
		return
	var optic =  _take_optic()
	if optic == null:
		return
	var m: Dictionary = MOUNTS[id]
	var at =  Transform3D(_optic_xf.basis, _optic_xf.origin + (m.seat as Vector3) - _seat)
	var parent: Node3D = weapon
	if str(m.parent) != "":
		var p =  weapon.find_child(str(m.parent), true, false) as Node3D
		if p != null:
			parent = p
	parent.add_child(optic)
	var to_parent =  _in(weapon, parent).affine_inverse()
	optic.transform = to_parent * at
	for n in optic.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat =  mi.get_active_material(s)
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader == RED_DOT:
				mi.set_surface_override_material(s, mat.duplicate())
	var base =  MeshInstance3D.new()
	base.name = "OpticMount"
	base.mesh = _mount_mesh(m, _optic_box(optic, weapon), _skin(weapon, m.skin))
	parent.add_child(base)
	base.transform = to_parent
	for h in m.hide:
		var n =  weapon.find_child(str(h), true, false) as Node3D
		if n != null:
			n.visible = false


static func _skin(weapon: Node3D, skin: Array) -> Material:
	var mi =  weapon.find_child(str(skin[0]), true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return null
	for s in mi.mesh.get_surface_count():
		var mat =  mi.get_active_material(s)
		if mat != null and mat.resource_name == str(skin[1]):
			return mat
	return mi.get_active_material(0)


static func _optic_box(optic: Node3D, weapon: Node3D) -> AABB:
	var box =  AABB()
	var first =  true
	for n in optic.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		var b =  _in(weapon, mi) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func _mount_mesh(m: Dictionary, optic: AABB, mat: Material) -> ArrayMesh:
	var seat: Vector3 = m.seat
	var jaw: Vector2 = m.jaw
	var surface =  float(m.surface)
	var z0 =  optic.position.z - PLATE_OVER
	var z1 =  optic.end.z + PLATE_OVER
	var zc =  (z0 + z1) * 0.5
	var length =  z1 - z0
	var half =  maxf(jaw.x + JAW, optic.size.x * 0.5 + 0.0005)
	var batch =  MeshBatch.new()
	batch.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, (surface + seat.y) * 0.5, zc)), 
		Vector3(half * 2.0, seat.y - surface, length))
	var jaw_h =  seat.y - jaw.y
	for side in [-1.0, 1.0]:
		batch.add_box(Transform3D(Basis.IDENTITY, Vector3(side * (jaw.x + JAW * 0.5), jaw.y + jaw_h * 0.5, zc)), 
			Vector3(JAW, jaw_h, length))
	for dz in [ - length * 0.25, length * 0.25]:
		batch.add_box(Transform3D(Basis.IDENTITY, Vector3(jaw.x + JAW + BOLT_HEAD.x * 0.5, jaw.y + jaw_h * 0.5, zc + dz)), 
			BOLT_HEAD)
	var mesh =  ArrayMesh.new()
	batch.commit(mesh, mat)
	return mesh


static func _measure() -> bool:
	if _measured:
		return true
	var optic =  _take_optic()
	if optic == null:
		return false
	optic.free()
	return _measured


static func _take_optic() -> Node3D:
	var ps =  load(SOURCE) as PackedScene
	if ps == null:
		return null
	var inst =  ps.instantiate()
	var w =  inst as Node3D
	var optic =  w.find_child("Optic", true, false) as Node3D if w != null else null
	if optic == null:
		inst.free()
		return null
	if not _measured:
		_optic_xf = _in(w, optic)
		var mesh =  optic.find_child("Optic_Mesh", true, false) as MeshInstance3D
		var axis =  optic.find_child("OpticAxis", true, false) as Node3D
		if mesh != null and axis != null:
			var box =  _in(w, mesh) * mesh.mesh.get_aabb()
			_seat = Vector3(0.0, box.position.y, box.end.z)
			_axis = _in(w, axis).origin
			_measured = true
	_unown(optic)
	optic.get_parent().remove_child(optic)
	inst.free()
	return optic


static func _in(ancestor: Node3D, n: Node3D) -> Transform3D:
	var t =  Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != ancestor:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


static func _unown(n: Node) -> void :
	n.owner = null
	for c in n.get_children():
		_unown(c)
