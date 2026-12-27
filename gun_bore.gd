class_name GunBore
extends RefCounted

const SHADER =  preload("res://resources/fx/shaders/gun_bore.gdshader")
const NAME =  "GunBore"
const OUT =  Vector3(0.0, 0.0, -1.0)
const SIDE =  Vector3(1.0, 0.0, 0.0)
const LIP =  0.12
const LIP_MIN =  0.00025
const LIP_MAX =  0.0008
const LIFT =  5e-05
const FAR_PER_M =  5000.0
const FAR_MIN =  12.0
const FAR_MAX =  100.0

const GUNS =  {
	"AK47": ["Body", [[Vector3(0.0001, 0.0003, -0.4326), 0.00396, 4]]], 
	"M16": ["Muzzle", [[Vector3(0.0, 0.0, -0.4707), 0.00285, 6]]], 
	"AUG": ["Barrel", [[Vector3(-0.0002, 0.0002, -0.46059), 0.00285, 6]]], 
	"Glock17": ["Body", [[Vector3(-0.0001, 0.0012, -0.1002), 0.0045, 6, 0.00035]]], 
	"ColtPython": ["Body", [[Vector3(0.0, 0.01205, -0.1444), 0.00454, 6]]], 
	"DesertEagle": ["Barrel", [[Vector3(0.0, 0.0155, -0.13631), 0.00635, 6, 0.002]]], 
	"Beretta92FS": ["Bolt", [[Vector3(0.0, 0.0, -0.10038), 0.0045, 6]]], 
	"M1911": ["Barrel", [[Vector3(0.0002, 0.0005, -0.10352), 0.00574, 6]]], 
	"SVD": ["Muzzle", [[Vector3(-0.0002, -0.0001, -0.54139), 0.00396, 4]]], 
	"AWM": ["Muzzle", [[Vector3(0.0, 0.0, -0.495), 0.0043, 6]]], 
	"ASVal": ["Suppressor", [[Vector3(0.0, 0.0, -0.4963), 0.0056, 0, 0.0001]]], 
	"M870": ["Body", [[Vector3(0.0, 0.0003, -0.4703), 0.00925, 0]]], 
	"CoachGun": ["Barrels/BarrelTubes", [[Vector3(-0.0117, 0.00104, -0.4583), 0.0091, 0, 0.00045], [Vector3(0.0117, 0.00099, -0.4583), 0.0091, 0, 0.00045]]], 
	"AA12": ["Barrel", [[Vector3(-0.0003, 0.0, -0.4311), 0.0069, 0, 0.0004]]], 
	"MP7": ["Body", [[Vector3(-0.0003, 0.0, -0.1775), 0.00233, 6]]], 
	"MAC10": ["MuzzleExterior", [[Vector3(0.0, 0.0, -0.16608), 0.00574, 6]]], 
	"RPK": ["Barrel", [[Vector3(0.0, 0.0, -0.5149), 0.00396, 4]]], 
	"M249": ["Barrel", [[Vector3(0.0, 0.0, -0.5175), 0.00285, 6]]], 
	"MP5K": ["MuzzleExterior", [[Vector3(0.0, -0.00423, -0.1575), 0.0045, 6]]], 
	"M32A1": ["CylinderSwing/Barrel", [[Vector3(0.0, 0.0, -0.3648), 0.02, 6]]], 
}

const PARTS =  {
	"m16_flash": [[Vector3(0.0, 0.0, -0.043), 0.0041, 0]], 
	"m16_brake": [[Vector3(0.0, 0.0, -0.062), 0.0041, 0]], 
	"m16_sup": [[Vector3(0.0, 0.0, -0.165), 0.00385, 0]], 
	"ak_flash": [[Vector3(0.0, 0.0, -0.056), 0.0052, 0]], 
	"ak_brake": [[Vector3(0.0, 0.0, -0.0112), 0.0052, 0]], 
	"ak_sup": [[Vector3(0.0, 0.0, -0.19), 0.00496, 0]], 
	"rpk_flash": [[Vector3(0.0, 0.0, -0.061), 0.0052, 0]], 
	"rpk_brake": [[Vector3(0.0, 0.0, -0.078), 0.0052, 0]], 
	"rpk_sup": [[Vector3(0.0, 0.0, -0.218), 0.00496, 0]], 
	"aug_flash": [[Vector3(0.0, 0.0, -0.072), 0.0041, 0]], 
	"aug_brake": [[Vector3(0.0, 0.0, -0.058), 0.0041, 0]], 
	"aug_sup": [[Vector3(0.0, 0.0, -0.142), 0.00385, 0]], 
	"svd_flash": [[Vector3(0.0, 0.0, -0.079), 0.0052, 0]], 
	"svd_brake": [[Vector3(0.0, 0.0, -0.086), 0.0052, 0]], 
	"svd_sup": [[Vector3(0.0, 0.0, -0.242), 0.00496, 0]], 
	"glock_sup": [[Vector3(0.0, 0.0, -0.19435), 0.0055, 0, 0.0003]], 
}

static var _mat: ShaderMaterial
static var _meshes =  {}


static func fit(weapon: Node3D, weapon_id: String, rig: GunsmithRig) -> void :
	if weapon == null:
		return
	var muzzle =  str(rig.parts.get("muzzle", "")) if rig != null else ""
	if muzzle != "":
		var holder: Node3D = rig.nodes.get("muzzle")
		if holder != null and PARTS.has(muzzle):
			_attach(holder, Transform3D.IDENTITY, "part/" + muzzle, PARTS[muzzle])
		return
	var spec: Array = GUNS.get(weapon_id, [])
	if spec.is_empty():
		return
	var host =  weapon.get_node_or_null(NodePath(str(spec[0]))) as Node3D
	if host == null:
		return
	_attach(host, Gunsmith._in(weapon, host).affine_inverse(), "gun/" + weapon_id, spec[1])


static func _attach(host: Node3D, xf: Transform3D, key: String, bores: Array) -> void :
	if host.get_node_or_null(NAME) != null:
		return
	var widest =  0.0
	for b: Array in bores:
		widest = maxf(widest, float(b[1]))
	var mi =  MeshInstance3D.new()
	mi.name = NAME
	mi.mesh = _mesh(key, bores)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = clampf(widest * FAR_PER_M, FAR_MIN, FAR_MAX)
	mi.transform = xf
	mi.set_meta("bores", bores)
	host.add_child(mi)


static func _material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


static func _mesh(key: String, bores: Array) -> ArrayMesh:
	if _meshes.has(key):
		var known: ArrayMesh = _meshes[key]
		return known
	var up =  OUT.cross(SIDE)
	var verts =  PackedVector3Array()
	var normals =  PackedVector3Array()
	var tangents =  PackedFloat32Array()
	var uvs =  PackedVector2Array()
	var uv2s =  PackedVector2Array()
	var colors =  PackedColorArray()
	var idx =  PackedInt32Array()
	for b: Array in bores:
		var c: Vector3 = b[0]
		var r =  float(b[1])
		var grooves =  int(b[2])
		var lip =  float(b[3]) if b.size() > 3 else clampf(r * LIP, LIP_MIN, LIP_MAX)
		var h =  (r + lip) * 1.08
		var base =  verts.size()
		for k in 4:
			var u =  h if k == 1 or k == 2 else - h
			var v =  h if k >= 2 else - h
			verts.append(c + OUT * LIFT + SIDE * u + up * v)
			normals.append(OUT)
			tangents.append_array([SIDE.x, SIDE.y, SIDE.z, 1.0])
			uvs.append(Vector2(u, v))
			uv2s.append(Vector2(r, lip))
			colors.append(Color(grooves / 8.0, 0.0, 0.0, 1.0))
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var arr =  []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh =  ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, _material())
	_meshes[key] = mesh
	return mesh
