class_name CrossbowRig
extends RefCounted

const LATCH_Z =  0.0294
const BRACE_Z =  -0.197
const PIVOT =  Vector3(0.09, -0.0095, -0.276)
const TIP =  Vector3(0.3175, 0.0, -0.1427)
const BRACE_DEG =  13.0
const HOOK_X =  0.075
const STRING_R =  0.0017
const SERVE_R =  0.0022
const SERVE_HALF =  0.035
const SNAP_HZ =  21.0
const SNAP_ZETA =  0.14
const SNAP_KICK =  -0.12
const SNAP_TIME =  0.5
const LIMB_LAG =  0.6

static var _cyl: CylinderMesh
static var _serve: CylinderMesh

var weapon: Node3D
var cocked =  true
var loaded =  true
var draw =  1.0
var _limbs: Array[Node3D] = []
var _strings: Array[MeshInstance3D] = []
var _serving: Array[MeshInstance3D] = []
var _snap_t =  -1.0


static func draw_of(nock_z: float) -> float:
	return (nock_z - BRACE_Z) / (LATCH_Z - BRACE_Z)


static func nock_at(u: float) -> Vector3:
	return Vector3(0.0, 0.0, lerpf(BRACE_Z, LATCH_Z, u))


static func limb_turn(u: float) -> float:
	return deg_to_rad(BRACE_DEG) * (1.0 - u)


static func limb_xf(u: float, side: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, limb_turn(u) * side), Vector3(PIVOT.x * side, PIVOT.y, PIVOT.z))


static func tip_at(u: float, side: float) -> Vector3:
	var local =  Vector3((TIP.x - PIVOT.x) * side, TIP.y - PIVOT.y, TIP.z - PIVOT.z)
	return limb_xf(u, side) * local


static func hook_at(u: float) -> Vector3:
	var tip =  tip_at(u, -1.0)
	var nock =  nock_at(u)
	var k =  HOOK_X / maxf(absf(tip.x), 0.0001)
	return nock.lerp(tip, k)


func setup(w: Node3D) -> void :
	weapon = w
	for key in ["LeftLimb", "RightLimb"]:
		_limbs.append(w.get_node_or_null(key) as Node3D)
	var model =  w.get_node_or_null("Bowstring") as Node3D
	var mat: Material = null
	var fleck: Material = null
	if model != null:
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			var m =  (mi as MeshInstance3D).mesh
			if m != null and m.get_surface_count() > 0:
				mat = m.surface_get_material(0)
				fleck = m.surface_get_material(mini(1, m.get_surface_count() - 1))
		model.visible = false
	if _cyl == null:
		_cyl = CylinderMesh.new()
		_cyl.top_radius = STRING_R
		_cyl.bottom_radius = STRING_R
		_cyl.height = 1.0
		_cyl.radial_segments = 6
		_cyl.rings = 1
		_serve = CylinderMesh.new()
		_serve.top_radius = SERVE_R
		_serve.bottom_radius = SERVE_R
		_serve.height = 1.0
		_serve.radial_segments = 8
		_serve.rings = 1
	for i in 2:
		var mi =  MeshInstance3D.new()
		mi.name = "StringHalf%d" % i
		mi.mesh = _cyl
		mi.material_override = mat
		w.add_child(mi)
		_strings.append(mi)
	for i in 2:
		var sv =  MeshInstance3D.new()
		sv.name = "StringServing%d" % i
		sv.mesh = _serve
		sv.material_override = fleck if fleck != null else mat
		w.add_child(sv)
		_serving.append(sv)


func fired() -> void :
	cocked = false
	loaded = false
	_snap_t = 0.0


func latched() -> void :
	cocked = true


func seated() -> void :
	cocked = true
	loaded = true


func set_state(is_cocked: bool, is_loaded: bool) -> void :
	cocked = is_cocked or is_loaded
	loaded = is_loaded
	_snap_t = -1.0


func pose(dt: float, clip_nock: Variant) -> void :
	if weapon == null:
		return
	var u =  1.0 if cocked else 0.0
	if clip_nock is Vector3:
		u = draw_of((clip_nock as Vector3).z)
		_snap_t = -1.0
	elif _snap_t >= 0.0:
		_snap_t += dt
		var w =  TAU * SNAP_HZ
		var wd =  w * sqrt(1.0 - SNAP_ZETA * SNAP_ZETA)
		u = SNAP_KICK * exp( - SNAP_ZETA * w * _snap_t) * cos(wd * _snap_t)
		if _snap_t > SNAP_TIME:
			_snap_t = -1.0
			u = 0.0
	draw = u
	var limb_u =  u * LIMB_LAG if _snap_t >= 0.0 else u
	var nock =  nock_at(u)
	for i in 2:
		var side =  -1.0 if i == 0 else 1.0
		if _limbs[i] != null:
			_limbs[i].transform = limb_xf(limb_u, side)
		var tip =  tip_at(limb_u, side)
		_span(_strings[i], tip, nock)
		_span(_serving[i], nock, nock + (tip - nock).normalized() * SERVE_HALF)


static func _along(at: Vector3, dir: Vector3, length: float) -> Transform3D:
	var y =  dir.normalized()
	var ref =  Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.UP
	var x =  ref.cross(y).normalized()
	var z =  x.cross(y)
	return Transform3D(Basis(x, y * length, z), at)


static func _span(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void :
	var d =  b - a
	var len =  maxf(d.length(), 0.0001)
	mi.transform = _along((a + b) * 0.5, d / len, len)
