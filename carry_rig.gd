















class_name CarryRig
extends Node3D


const LEATHER =  Color8(57, 42, 29)
const STRAP =  Color8(38, 28, 19)



const COVER =  0.58



const MOUTH =  0.34


const SLACK =  0.004
const WALL =  0.006


const STRAP_H =  0.03
const STRAP_OUT =  0.004
const LOOP_BACK =  0.07

var avatar: PlayerAvatar
var weapons: Array[FPItem] = []

var _built =  false


func _process(_dt: float) -> void :
	if _built:
		return


	_built = _try_build()


func _try_build() -> bool:
	if avatar == null:
		return true
	var gun =  _holstered()
	if gun == null:
		return true
	var fw =  gun as FPWeapon
	if fw != null and ( not fw.snapped() or fw.clip != ""):


		return false
	var host =  avatar.part("pelvis")
	if host == null:
		return true



	var bounds =  _body_bounds(gun)
	if not bounds.has_volume():
		return false



	var rig =  Node3D.new()
	rig.name = "Holster"
	host.add_child(rig)
	var at =  fw.carry.body_mount(fw.carry.frame(avatar)) if fw != null else gun.global_transform
	rig.transform = host.global_transform.affine_inverse() * at



	var pad =  SLACK + WALL
	var lo =  bounds.position - Vector3.ONE * pad
	var hi =  bounds.end + Vector3.ONE * pad
	if fw != null and NpcSquads.kind_of(fw.def.id) != "pistol":
		var z =  bounds.end.z - LOOP_BACK
		var loop_lo =  Vector3(lo.x - STRAP_OUT, bounds.position.y + bounds.size.y * MOUTH, z - STRAP_H * 0.5)
		var loop_hi =  Vector3(hi.x + STRAP_OUT, hi.y + STRAP_OUT, z + STRAP_H * 0.5)
		rig.add_child(_box((loop_lo + loop_hi) * 0.5, loop_hi - loop_lo, STRAP, 23))
		return true
	hi.z = bounds.position.z + bounds.size.z * COVER
	lo.y = bounds.position.y + bounds.size.y * MOUTH

	rig.add_child(_box((lo + hi) * 0.5, hi - lo, LEATHER, 11))


	var strap_lo =  Vector3(lo.x - STRAP_OUT, lo.y - STRAP_OUT, hi.z - STRAP_H * 0.5)
	var strap_hi =  Vector3(hi.x + STRAP_OUT, hi.y + STRAP_OUT, hi.z + STRAP_H * 0.5)
	rig.add_child(_box((strap_lo + strap_hi) * 0.5, strap_hi - strap_lo, STRAP, 23))
	return true



func _holstered() -> FPItem:
	for w in weapons:
		var fw =  w as FPWeapon
		if fw != null and fw.carry != null and fw.carry.part == "pelvis":
			return fw if fw.visible else null
	return null



static func _bounds_in(node: Node3D, host: Node3D) -> AABB:
	var inv =  host.global_transform.affine_inverse()
	var out =  AABB()
	var first =  true
	for mi: MeshInstance3D in meshes(node):
		var xf =  inv * mi.global_transform
		var local =  mi.get_aabb()
		for c in range(8):
			var v: Vector3 = xf * local.get_endpoint(c)
			if first:
				out = AABB(v, Vector3.ZERO)
				first = false
			else:
				out = out.expand(v)
	return out






const NOT_GEOMETRY =  ["Flame", "Tracer", "Smoke", "Spark", "LaserBeam", "LaserDot", "Flare", "ScopeLens", 
	"StringHalf0", "StringHalf1", "StringServing0", "StringServing1"]


static func _body_bounds(gun: Node3D) -> AABB:
	var skip =  {}
	var fw =  gun as FPWeapon
	if fw != null:
		for n in [fw._mag, fw._mag_new]:
			if n != null:
				skip[n] = true
		if fw.rig != null:
			for n in fw.rig.nodes.values():
				if n is Node:
					skip[n] = true
			for n in fw.rig.adapters:
				skip[n] = true
			if fw.rig.gadget != null:
				skip[fw.rig.gadget] = true
	var inv =  gun.global_transform.affine_inverse()
	var out =  AABB()
	var first =  true
	for mi: MeshInstance3D in meshes(gun):
		var n: Node = mi
		var cut =  false
		while n != null and n != gun:
			if skip.has(n) or String(n.name).containsn("stock"):
				cut = true
				break
			n = n.get_parent()
		if cut:
			continue
		var xf =  inv * mi.global_transform
		var local =  mi.get_aabb()
		for c in range(8):
			var v: Vector3 = xf * local.get_endpoint(c)
			if first:
				out = AABB(v, Vector3.ZERO)
				first = false
			else:
				out = out.expand(v)
	return _bounds_in(gun, gun) if first else out


static func meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree() and not NOT_GEOMETRY.has(n.name):
		out.append(n as MeshInstance3D)
	for c in n.get_children():
		out.append_array(meshes(c))
	return out




static func _box(centre: Vector3, size: Vector3, colour: Color, seed_value: int) -> MeshInstance3D:
	var mi =  MeshInstance3D.new()
	mi.name = "Holster"
	var voxels =  Vector3i(maxi(1, int(size.x / 0.02)), maxi(1, int(size.y / 0.02)), 
		maxi(1, int(size.z / 0.02)))
	mi.mesh = VoxelMesh.build(size, voxels, colour, seed_value)
	var mat =  StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.75
	mi.material_override = mat
	mi.position = centre
	return mi
