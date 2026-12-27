class_name DollFaceGore
extends Node3D

const TEETH =  7
const TOOTH =  Vector3(0.0085, 0.0105, 0.016)
const TOOTH_GAP =  0.0098
const TOOTH_OUT =  0.65
const TOOTH_LOST =  0.22
const TOOTH_TILT =  0.22
const TOOTH_Y =  Vector2(0.0058, -0.0052)
const GUM_H =  0.0065
const GUM_BACK =  0.005
const RECESS =  0.009
const STEP =  0.003
const TOOTH_C =  Color8(236, 228, 205)
const TOOTH_ROOT =  Color8(150, 70, 58)
const GUM =  Color8(140, 38, 36)
const GUM_DEEP =  Color8(79, 16, 15)
const EYE_SPREAD =  1.15
const EYE_FLAT =  0.32
const EYE_CRUMPLE =  0.006
const EYE_TILT =  0.7
const EYE_BLOOD =  0.35
const EYE_BLOOD_C =  Color8(118, 5, 5)
const EYE_LIFT =  0.002
const CHIP_NEW =  4
const CHIP_PUSH =  1.6
const CHIP_UP =  0.8
const CHIP_SPREAD =  0.012

var _teeth: MeshInstance3D
var _eyes: MeshInstance3D
var _mat: StandardMaterial3D
var _seen =  0
static var _chip: ArrayMesh


func _ready() -> void :
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.roughness = 0.45
	_mat.metallic_specular = 0.35
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_teeth = MeshInstance3D.new()
	_teeth.material_override = _mat
	_teeth.visible = false
	add_child(_teeth)
	_eyes = MeshInstance3D.new()
	_eyes.material_override = _mat
	_eyes.visible = false
	add_child(_eyes)


func seat(cuts: Array, box: Vector3) -> void :
	if _teeth == null:
		return
	if cuts.size() < _seen:
		_seen = 0
	_seat_teeth(cuts, box * 0.5)
	_seat_eyes(cuts, box * 0.5)
	_seen = cuts.size()


func _seat_teeth(cuts: Array, half: Vector3) -> void :
	_teeth.visible = false
	var mouth =  DollFace.MOUTH_ORIGIN
	var hits: Array = []
	var earliest =  -1
	for row in 2:
		for i in TEETH:
			var hit =  _floor(cuts, (i - (TEETH - 1) * 0.5) * TOOTH_GAP, mouth.y + TOOTH_Y[row], half)
			hits.append(hit)
			if not hit.is_empty() and (earliest < 0 or int(hit[0]) < earliest):
				earliest = hit[0]
	if earliest < 0:
		return
	var flung =  0
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any =  false
	for row in 2:
		var down =  row == 1
		for i in TEETH:
			var x =  (i - (TEETH - 1) * 0.5) * TOOTH_GAP
			var y =  mouth.y + TOOTH_Y[row]
			var hit: Array = hits[row * TEETH + i]
			if hit.is_empty():
				continue
			var first: int = hit[0]
			if _die(cuts, first, i * 2 + row, 9203) < TOOTH_LOST:
				if first >= _seen and cuts.size() - _seen <= CHIP_NEW:
					_fling(Vector3(x, y, float(hit[1])), cuts, first, i * 2 + row)
					flung += 1
				continue
			var front =  minf(float(hit[1]) + TOOTH.z * TOOTH_OUT, half.z - RECESS)
			var tilt =  Vector3(
				(_die(cuts, first, i * 2 + row, 9205) - 0.5) * 2.0 * TOOTH_TILT, 
				(_die(cuts, first, i * 2 + row, 9207) - 0.5) * TOOTH_TILT, 
				(_die(cuts, first, i * 2 + row, 9209) - 0.5) * 2.0 * TOOTH_TILT)
			var b =  Basis.from_euler(tilt)
			_box(st, b, Vector3(x, y, front - TOOTH.z * 0.5), TOOTH * 0.5, TOOTH_C, TOOTH_ROOT)
			var gy =  y + (TOOTH.y + GUM_H) * 0.5 * (-1.0 if down else 1.0)
			var gum =  Vector3(TOOTH_GAP * 0.5, GUM_H * 0.5, TOOTH.z * 0.35)
			_box(st, Basis.IDENTITY, Vector3(x, gy, front - GUM_BACK - gum.z), gum, GUM, GUM_DEEP)
			any = true
	if earliest >= _seen and flung == 0 and cuts.size() - _seen <= CHIP_NEW:
		_fling(Vector3(0.0, mouth.y, half.z - RECESS), cuts, earliest, 99)
	if not any:
		return
	_teeth.mesh = st.commit()
	_teeth.visible = true


func _seat_eyes(cuts: Array, half: Vector3) -> void :
	_eyes.visible = false
	var st =  SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any =  false
	for side in [-1.0, 1.0]:
		var model =  DollSkull.eye_model(side)
		if model.is_empty():
			continue
		var at: Vector3 = model[2]
		var hit =  _floor(cuts, at.x, at.y, half)
		if hit.is_empty():
			continue
		var first: int = hit[0]
		var s =  0 if side < 0.0 else 1
		var tris: PackedVector3Array = model[0]
		var cols: PackedColorArray = model[1]
		var size: Vector3 = model[3]
		var thick =  size.z * EYE_FLAT
		var z =  clampf(float(hit[1]) + thick * 0.5 + EYE_LIFT, at.z - size.z * 0.5, half.z - RECESS - thick * 0.5)
		var b =  Basis.from_euler(Vector3((_die(cuts, first, s, 9231) - 0.5) * EYE_TILT, 
			(_die(cuts, first, s, 9233) - 0.5) * EYE_TILT, _die(cuts, first, s, 9235) * TAU))
		var centre =  Vector3(at.x, at.y, z)
		var squash =  Vector3(EYE_SPREAD, EYE_SPREAD, EYE_FLAT)
		var salt =  int(_die(cuts, first, s, 9237) * 65536.0)
		for t in range(0, tris.size(), 3):
			var pts: Array[Vector3] = []
			for k in 3:
				var p =  tris[t + k]
				var key =  Vector3i((p * 4000.0).round())
				var crumple =  Vector3(VoxelMesh.hash3(key.x, key.y, key.z, salt) - 0.5, 
					VoxelMesh.hash3(key.x, key.y, key.z, salt + 1) - 0.5, 
					VoxelMesh.hash3(key.x, key.y, key.z, salt + 2) - 0.5) * 2.0 * EYE_CRUMPLE
				pts.append(centre + b * (p * squash + crumple))
			var n =  (pts[1] - pts[0]).cross(pts[2] - pts[0])
			if n.length_squared() < 1e-14:
				continue
			n = n.normalized()
			var col =  EYE_BLOOD_C if _die(cuts, first, int(t / 3.0), 9239 + s) < EYE_BLOOD else cols[t].linear_to_srgb()
			for k in 3:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(pts[k])
			any = true
	if not any:
		return
	_eyes.mesh = st.commit()
	_eyes.visible = true


func _fling(local: Vector3, cuts: Array, ci: int, salt: int) -> void :
	if not GoreChunks.allowed() or not is_inside_tree():
		return
	if _chip == null:
		var st =  SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_box(st, Basis.IDENTITY, Vector3.ZERO, TOOTH * 0.5, TOOTH_C.srgb_to_linear(), TOOTH_ROOT.srgb_to_linear())
		_chip = st.commit()
	var rng =  RandomNumberGenerator.new()
	rng.seed = int(_die(cuts, ci, salt, 9241) * 2147483647.0)
	var xf =  global_transform
	var jitter =  Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), 0.0) * CHIP_SPREAD
	var push =  xf.basis.z.normalized() * CHIP_PUSH + Vector3.UP * CHIP_UP
	GoreChunks.of(self).fling(_chip, xf * (local + jitter), push, rng)


func _floor(cuts: Array, x: float, y: float, half: Vector3) -> Array:
	if absf(x) > half.x or absf(y) > half.y:
		return []
	var near: Array[int] = []
	for ci in cuts.size():
		var c: Dictionary = cuts[ci]
		var lo: Vector3 = c.lo
		var hi: Vector3 = c.hi
		if x >= lo.x and x <= hi.x and y >= lo.y and y <= hi.y:
			near.append(ci)
	if near.is_empty():
		return []
	var grow =  1.0 + DollVoxels.WOBBLE
	var first =  _inside(cuts, near, Vector3(x, y, half.z), 1.0 - DollVoxels.WOBBLE)
	if first < 0:
		return []
	var z =  half.z
	while _inside(cuts, near, Vector3(x, y, z), grow) >= 0:
		z -= STEP
		if z <= - half.z + STEP:
			return []
	var top =  z + STEP
	for _i in 4:
		var mid =  (z + top) * 0.5
		if _inside(cuts, near, Vector3(x, y, mid), grow) >= 0:
			top = mid
		else:
			z = mid
	return [first, z]


static func _die(cuts: Array, ci: int, a: int, b: int) -> float:
	var roll: float = (cuts[ci] as Dictionary).get("roll", 0.0)
	return VoxelMesh.hash3(int(roll * 16777216.0), a, b, 9101)


static func _inside(cuts: Array, near: Array[int], p: Vector3, k: float) -> int:
	for ci in near:
		var c: Dictionary = cuts[ci]
		var a: Vector3 = c.a
		var ab: Vector3 = c.ab
		var ls: float = c.len_sq
		var t =  0.0 if ls < 1e-09 else clampf((p - a).dot(ab) / ls, 0.0, 1.0)
		var r =  lerpf(c.r0, c.r1, t) * k
		if (p - a - ab * t).length_squared() < r * r:
			return ci
	return -1


static func _box(st: SurfaceTool, b: Basis, c: Vector3, h: Vector3, front: Color, back: Color) -> void :
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n =  Vector3.ZERO
			n[ax] = sg
			var u =  Vector3.ZERO
			u[(ax + 1) % 3] = 1.0
			var v =  Vector3.ZERO
			v[(ax + 2) % 3] = 1.0
			var corners: Array[Vector3] = []
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				corners.append((n + u * q.x + v * q.y) * h)
			var order =  [0, 2, 1, 0, 3, 2] if sg > 0.0 else [0, 1, 2, 0, 2, 3]
			for o in order:
				var p: Vector3 = corners[o]
				st.set_color(front if p.z > 0.0 else back)
				st.set_normal(b * n)
				st.add_vertex(c + b * p)
