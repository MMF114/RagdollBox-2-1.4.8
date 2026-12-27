class_name DollStumps
extends RefCounted

const RED =  Color8(118, 5, 5)
const RED2 =  Color8(109, 28, 27)
const FLESH =  Color8(79, 16, 15)
const DEEP =  Color8(63, 13, 18)
const SEGMENTS =  8
const LIFT =  0.0015
const EDGE =  0.0015
const SLEEVE =  0.0012
const JUT =  0.035
const DOME =  Vector2(0.006, 0.028)
const DOME_K =  0.35
const BAND_K =  0.16
const BAND =  Vector2(0.018, 0.07)
const RIM_K =  0.5
const RIM =  Vector2(0.012, 0.045)
const BAND_INNER =  0.45
const WOBBLE =  0.55
const STEP =  0.008
const JITTER =  0.1
const BONE_INSET =  0.015
const SNAP =  0.001
const FIT =  0.025
const LONG_BONES =  ["uarm", "farm", "thigh", "shin", "foot", "neck"]
const GONE_VOTES =  2
const PIERCE_TILT =  0.6
const PIERCE_OUT =  0.03
const PIERCE_JUT =  0.025
const HALF_DOME =  0.3
const HALF_INSET =  0.05
const HALF_JUT =  0.025
const ORGAN_DATA =  "res://resources/anatomy/organs.res"
const ORGAN_JUT =  0.02
const ORGAN_LIFT =  0.9
const ORGAN_DOME =  0.012
const ORGAN_COLOURS =  {
	"gut": [Color8(176, 86, 86), Color8(150, 60, 62)], 
	"liver": [Color8(92, 22, 24), Color8(74, 16, 18)], 
	"stomach": [Color8(168, 108, 104), Color8(140, 84, 82)], 
	"lung": [Color8(150, 70, 78), Color8(128, 56, 64)], 
	"heart": [Color8(120, 20, 26), Color8(96, 14, 20)], 
	"kidney": [Color8(110, 30, 34), Color8(90, 22, 26)], 
}

const ORGAN_WALL =  0.02
const ORGAN_SINK =  0.012
const ORGAN_TILT =  0.32
const ORGAN_FLOOR =  0.01
const ORGAN_HOLLOW =  ["gut", "colon", "stomach"]
const TORN_COLOURS =  {
	"gut": [Color8(176, 86, 86), Color8(150, 60, 62), Color8(124, 44, 48)], 
	"colon": [Color8(150, 94, 84), Color8(126, 72, 66), Color8(104, 52, 50)], 
	"liver": [Color8(124, 38, 32), Color8(102, 28, 26), Color8(142, 56, 42)], 
	"stomach": [Color8(168, 108, 104), Color8(140, 84, 82), Color8(116, 60, 60)], 
	"lung": [Color8(150, 70, 78), Color8(128, 56, 64), Color8(104, 34, 42)], 
	"heart": [Color8(120, 20, 26), Color8(96, 14, 20), Color8(70, 10, 16)], 
	"kidney": [Color8(110, 30, 34), Color8(90, 22, 26), Color8(128, 48, 44)], 
}
const FACES =  {
	"pelvis>waist": [
		{"o": "gut", "y": Vector2(0.94, 1.07), "flat": true, "scale": Vector3(0.85, 1.3, 1.0), "at": Vector2(0.0, 0.012), 
			"rise": 0.032, "warp": 0.012}, 
		{"o": "colon", "pair": true, "scale": Vector3(0.86, 1.0, 1.2), "cut": 0.03}, 
	], 
	"waist>waist": [
		{"o": "gut", "y": Vector2(1.02, 1.15), "flat": true, "scale": Vector3(0.8, 1.3, 1.0), "at": Vector2(0.0, 0.012), 
			"rise": 0.03, "warp": 0.012}, 
		{"o": "colon", "pair": true, "scale": Vector3(0.86, 1.0, 1.2), "cut": 0.028}, 
	], 
	"waist>chestL": [
		{"o": "gut", "y": Vector2(1.05, 1.175), "flat": true, "scale": Vector3(0.8, 1.3, 0.8), "at": Vector2(0.0, 0.028), 
			"rise": 0.028, "warp": 0.012}, 
		{"o": "kidney", "pair": true, "scale": Vector3(0.8, 1.0, 1.0), "rise": 0.04, "cut": 0.02}, 
		{"o": "colon", "pair": true, "scale": Vector3(0.86, 1.0, 1.2), "cut": 0.013}, 
	], 
	"chestL>chestL": [
		{"o": "liver", "scale": Vector3(0.95, 1.0, 0.75), "at": Vector2(-0.07, -0.025), "rise": 0.05, "cut": 0.03}, 
		{"o": "stomach", "scale": Vector3(0.9, 1.0, 1.8), "at": Vector2(0.075, -0.01), "rise": 0.045, "cut": 0.03}, 
		{"o": "colon", "y": Vector2(1.13, 1.215), "flip": true, "scale": Vector3(0.9, 1.0, 1.0), 
			"at": Vector2(0.0, 0.045), "rise": 0.03}, 
	], 
	"chestL>chestU": [
		{"o": "lung", "pair": true, "scale": Vector3(0.94, 1.0, 0.94), "cut": 0.03, "tilt": 0.3, "warp": 0.006}, 
		{"o": "heart", "scale": Vector3(1.25, 1.25, 1.25), "at": Vector2(0.008, 0.03), "rise": 0.055, "cut": 0.036}, 
	], 
	"chestU>chestU": [
		{"o": "lung", "pair": true, "scale": Vector3(0.94, 1.0, 0.94), "cut": 0.03, "tilt": 0.3, "warp": 0.006}, 
		{"o": "heart", "scale": Vector3(1.25, 1.25, 1.25), "at": Vector2(0.008, 0.03), "rise": 0.034}, 
	], 
}
const ARTERY =  [Color8(150, 24, 28), Color8(126, 18, 22)]
const VEIN =  [Color8(84, 22, 44), Color8(66, 16, 36)]
const GULLET =  [Color8(170, 98, 92), Color8(142, 76, 72)]
const VESSELS =  {
	"waist": [[0.022, -0.04, 0.007, 0.022, ARTERY], [-0.02, -0.042, 0.007, 0.017, ARTERY], 
		[0.035, -0.03, 0.008, 0.013, VEIN], [-0.034, -0.032, 0.008, 0.02, VEIN]], 
	"chestL": [[0.013, -0.04, 0.0095, 0.026, ARTERY], [-0.02, -0.036, 0.011, 0.016, VEIN]], 
	"chestU": [[0.014, -0.046, 0.0095, 0.024, ARTERY], [-0.028, -0.012, 0.01, 0.015, VEIN], 
		[-0.004, -0.03, 0.008, 0.03, GULLET]], 
}
const VESSEL_SIDES =  6
const VESSEL_LEAN =  0.35
const TORN_STEP =  0.028
const TORN_WALL =  Vector2(0.02, 0.032)
const TORN_SPINE =  0.026
const TORN_SPINE_W =  0.09
const TORN_CREST =  Vector2(0.005, 0.024)
const TORN_FLAP =  Vector2(0.016, 0.042)
const TORN_FLOOR =  Vector2(0.002, 0.008)
const BONE_STAIN =  Color8(140, 36, 32)
const TRUNK_BONE_IN =  0.06
const TRUNK_BONE_CUT =  0.016
const TRUNK_BONE_JUT =  0.046
const TRUNK_BONE_TILT =  0.22
const TRUNK_SPINE =  Vector2(0.05, -0.02)
const TRUNK_RIB_IN =  0.03
const TRUNK_RIB_JUT =  0.01
const TRUNK_RIB_TILT =  0.06

const TORN_DATA =  "res://resources/anatomy/organs_torn.res"

static var torn =  true
static var _torn_res: DollBonesData
static var _torn_parts =  {}
static var _torn_task =  -1
static var _mat: StandardMaterial3D
static var _bone_cache =  {}
static var _organ_res: DollBonesData
static var _organ_cache =  {}
static var _organ_parts =  {}
static var _organ_lock =  Mutex.new()
static var _organ_task =  -1

static var threaded =  true

var ragdoll: Ragdoll
var seeds: Dictionary = {}
var _faces: Dictionary = {}
var _jobs: Dictionary = {}
var _again: Dictionary = {}
var _short: Dictionary = {}
var _skin_seen: Dictionary = {}
var _buf: DollBones.Buf
var _skin: Array = []
var _eu =  Vector3.ZERO
var _ev =  Vector3.ZERO
var _ax =  0
var _d =  0.0
var _sgn =  1.0


func _init(doll: Ragdoll) -> void :
	ragdoll = doll
	_warm_organs()
	if torn:
		_warm_torn()


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.85
		_mat.metallic_specular = 0.12
	return _mat


static func clean() -> bool:
	return GameSettings.gore_live() == 2


func _mesh(part: String) -> MeshInstance3D:
	return ragdoll.avatar.part(part) if ragdoll.avatar != null else null


func needed() -> Dictionary:
	var out =  {}
	for child in ragdoll.cut_at:
		var parent: String = DollRig.PARENT.get(child, "")
		if parent != "" and not ragdoll.gone_parts.has(parent) and not ragdoll.stump_keep.has(parent) and not _hidden(parent, child):
			out[parent + ">" + child] = [parent, child]
		if not ragdoll.gone_parts.has(child) and not _hidden(child, child):
			out[child + ">" + child] = [child, child]
	for child in ragdoll.half_at:
		var parent: String = DollRig.PARENT.get(child, "")
		if parent != "" and not ragdoll.gone_parts.has(parent):
			out[parent + ">" + child] = [parent, child]
		if not _pierced(child):
			out[child + ">" + child] = [child, child]
	for part in ragdoll.stump_keep:
		if not ragdoll.gone_parts.has(part):
			out[part + ">"] = [part, ""]
	return out


func sync() -> void :
	var want =  needed()
	for key in _faces.keys():
		if not want.has(key):
			_free(_faces[key])
			_faces.erase(key)
	for part in ragdoll.stump_keep:
		if not _short.has(part):
			_shorten(part)
	if Net.dedicated:
		return
	for key in want:
		var f: Array = want[key]
		var mi =  _mesh(f[0])
		if mi == null or (_faces.has(key) and is_instance_valid(_faces[key])):
			continue
		var node =  MeshInstance3D.new()
		node.name = "Stump_" + str(key).replace(">", "_")
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_skin_seen[key] = _serial(f[0])
		node.material_override = material()
		mi.add_child(node)
		_faces[key] = node
		_build(key)


func poll() -> void :
	land()
	if _faces.is_empty():
		return
	for key in _faces.keys():
		var node =  _faces[key] as MeshInstance3D
		if not is_instance_valid(node):
			continue
		var part: String = (key as String).get_slice(">", 0)
		var s =  _serial(part)
		if int(_skin_seen.get(key, -1)) == s:
			continue
		_skin_seen[key] = s
		_build(key)


func busy() -> bool:
	return not _jobs.is_empty()


func rebuild_organs() -> void :
	for key: String in _faces.keys():
		if key.get_slice(">", 0) in DollLimbs.TRUNK and key.get_slice(">", 1) in DollLimbs.TRUNK:
			_build(key)


func _build(key: String) -> void :
	if _jobs.has(key):
		_again[key] = true
		return
	var node =  _faces.get(key) as MeshInstance3D
	if not is_instance_valid(node):
		return
	var job =  _prepare(key.get_slice(">", 0), key.get_slice(">", 1))
	job.key = key
	job.node = node
	if not threaded:
		job.run()
		node.mesh = job.out.commit()
		return
	job.task = WorkerThreadPool.add_task(job.run, true, "DollStumps " + key)
	_jobs[key] = job
	if ragdoll != null and ragdoll.limbs != null:
		ragdoll.limbs.set_process(true)


func land() -> void :
	if _jobs.is_empty():
		return
	for key in _jobs.keys():
		var job: Cap = _jobs[key]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		_finish(key, job)


func _finish(key: String, job: Cap) -> void :
	WorkerThreadPool.wait_for_task_completion(job.task)
	_jobs.erase(key)
	if is_instance_valid(job.node) and _faces.get(key) == job.node:
		job.node.mesh = job.out.commit()
	if _again.has(key):
		_again.erase(key)
		_build(key)


func flush() -> void :
	poll()
	while not _jobs.is_empty():
		for key in _jobs.keys():
			if _jobs.has(key):
				_finish(key, _jobs[key])


func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE:
		for key in _jobs:
			WorkerThreadPool.wait_for_task_completion((_jobs[key] as Cap).task)
		_jobs.clear()


func _gore() -> DollGore:
	return ragdoll.avatar.gore if ragdoll.avatar != null else null


func _serial(part: String) -> int:
	var g =  _gore()
	return int(g.skin_serial.get(part, 0)) if g != null else 0


static func _free(node: Variant) -> void :
	if node is Node and is_instance_valid(node):
		(node as Node).queue_free()


func clear() -> void :
	for key in _faces:
		_free(_faces[key])
	_faces.clear()
	for part in _short:
		var mi =  _mesh(part)
		if mi != null and ragdoll.avatar != null:
			mi.mesh = ragdoll.avatar.rebuild_part_mesh(part)
	_short.clear()
	_skin_seen.clear()


func reset() -> void :
	clear()
	seeds.clear()


func _seed(part: String, toward: String) -> int:
	var s: int = seeds.get(toward if toward != "" else part, hash(part))
	return hash([s, part, toward])


func face(part: String, toward: String) -> Dictionary:
	var full =  ragdoll.full_box(part)
	var half =  full * 0.5
	var f =  {}
	if toward == "":
		var keep: float = ragdoll.stump_keep.get(part, 1.0)
		var u =  ragdoll.stump_axis(part)
		var ax =  _dominant(u)
		var sgn =  signf(u[ax])
		f = {"ax": ax, "sgn": sgn, "d": - sgn * half[ax] + sgn * full[ax] * keep, "half": half, "len": full[ax] * keep, 
			"shaft": true}
	elif toward == part:
		var up =  ragdoll.rest_offset(part).affine_inverse().origin
		var sgn =  1.0 if up.y >= 0.0 else -1.0
		f = {"ax": 1, "sgn": sgn, "d": sgn * half.y, "half": half, "len": full.y, "shaft": false}
	else:
		var rel =  ragdoll.rest_offset(toward)
		var hc =  ragdoll.full_box(toward) * 0.5
		var ax =  0
		var best =  - INF
		for a in 3:
			var reach =  absf(rel.basis.x[a]) * hc.x + absf(rel.basis.y[a]) * hc.y + absf(rel.basis.z[a]) * hc.z
			var gap =  absf(rel.origin[a]) - half[a] - reach
			if gap > best:
				best = gap
				ax = a
		var sgn =  1.0 if rel.origin[ax] >= 0.0 else -1.0
		f = {"ax": ax, "sgn": sgn, "d": sgn * half[ax], "half": half, "len": full[ax], "shaft": false}
	var ua =  (int(f.ax) + 1) % 3
	var va =  (int(f.ax) + 2) % 3
	var fh =  Vector2(half[ua], half[va])
	var centre =  Vector2.ZERO
	var ph =  fh
	if toward != "" and toward != part:
		var cs =  ragdoll.full_box(toward) * 0.5
		var cross =  Vector2(cs[int(f.ax)] if ua == 1 else cs[ua], cs[int(f.ax)] if va == 1 else cs[va])
		ph = Vector2(minf(cross.x, fh.x), minf(cross.y, fh.y))
		var jp =  ragdoll.joint_offset(toward, part)
		centre = Vector2(clampf(jp[ua], - fh.x + ph.x, fh.x - ph.x), clampf(jp[va], - fh.y + ph.y, fh.y - ph.y))
		var lo =  centre - ph
		var hi =  centre + ph
		for a in 2:
			if fh[a] - hi[a] < FIT:
				hi[a] = fh[a]
			if lo[a] + fh[a] < FIT:
				lo[a] = - fh[a]
		centre = (lo + hi) * 0.5
		ph = (hi - lo) * 0.5
	f.ua = ua
	f.va = va
	f.centre = centre
	f.ph = ph
	f.edges = [centre.x + ph.x >= fh.x - SNAP, centre.y + ph.y >= fh.y - SNAP, 
		centre.x - ph.x <= - fh.x + SNAP, centre.y - ph.y <= - fh.y + SNAP]
	return f


func sawn_face(on: String, joint: String) -> Array:
	var cells =  ragdoll.limbs.cells if ragdoll.limbs != null else null
	if cells == null:
		return []
	for f: Array in cells.faces.get(joint, []):
		if f[0] == on:
			return [f[1], f[2]]
	return []


func _hidden(part: String, joint: String) -> bool:
	var cells =  ragdoll.limbs.cells if ragdoll.limbs != null else null
	return cells != null and cells.covered(part, joint)


func face_of(part: String, toward: String) -> Array:
	if not ragdoll.bodies.has(part):
		return []
	var f =  face(part, toward)
	var n =  Vector3.ZERO
	n[f.ax] = f.sgn
	var at =  Vector3.ZERO
	at[f.ax] = float(f.d)
	at[f.ua] = (f.centre as Vector2).x
	at[f.va] = (f.centre as Vector2).y
	return [at, n]


static func _dominant(u: Vector3) -> int:
	var ax =  0
	for a in 3:
		if absf(u[a]) > absf(u[ax]):
			ax = a
	return ax


func _prepare(part: String, toward: String) -> Cap:
	var job =  Cap.new()
	job.part = part
	job.toward = toward
	job.fleshed = _fleshed(part, toward)
	if not job.fleshed:
		return job
	var f =  face(part, toward)
	job.f = f
	job.cap_seed = _seed(part, toward)
	job.skin = _skin_masks(part)
	job.vol = _volume(part)
	job.clean = clean()
	job.whole = part in DollLimbs.TRUNK and toward in DollLimbs.TRUNK
	job.half = _half(toward)
	var gutless =  DollGuts.spilled(ragdoll)
	if job.clean:
		job.colour = ragdoll.avatar.part_colour(part) if ragdoll.avatar != null else Color.WHITE
	elif torn and job.whole and not job.half and int(f.ax) == 1:
		job.torn_organs = _torn_organs(part, toward, float(f.sgn), gutless)
	else:
		DollBones.triangles(part)
		if job.whole and not job.half:
			job.organs = _organs(part, f, _dome(f.ph, job.half, job.whole), gutless)
	var need =  _bone_need(part, toward)
	if not need.is_empty():
		_organ_lock.lock()
		var known =  _bone_cache.has(need[0])
		job.bone = _bone_cache.get(need[0])
		_organ_lock.unlock()
		if not known:
			job.bone_need = need
		if toward != "" and toward != part and _pierced(toward):
			job.pierce = _pierce(part, toward)
	return job


static func _dome(ph: Vector2, half: bool, whole: bool) -> float:
	var dome =  clampf(DOME_K * minf(ph.x, ph.y), DOME.x, DOME.y) * (HALF_DOME if half else 1.0)
	if whole and not half:
		dome = minf(dome, ORGAN_DOME)
	return dome


func _fleshed(part: String, toward: String) -> bool:
	var g =  _gore()
	if g == null:
		return true
	var block: DollVoxels = g.blocks.get(part)
	if block == null or block is DollFacets or block.removed == 0:
		return true
	var cells =  DollIslands.anchor(ragdoll, block, part, toward)
	return cells.is_empty() or DollIslands.any(block, cells)


func _half(toward: String) -> bool:
	return toward != "" and ragdoll.half_at.has(toward)


func _pierced(child: String) -> bool:
	return ragdoll.limbs != null and ragdoll.limbs.pierced.has(child)


func drop_faces(child: String) -> void :
	for key in _faces.keys():
		if str(key).get_slice(">", 1) == child:
			_free(_faces[key])
			_faces.erase(key)


func _pierce(part: String, toward: String) -> Array:
	var f =  face(part, toward)
	var n =  Vector3.ZERO
	n[f.ax] = f.sgn
	var at =  Vector3.ZERO
	at[f.ax] = float(f.d)
	at[f.ua] = (f.centre as Vector2).x
	at[f.va] = (f.centre as Vector2).y
	var d_child: Vector3 = ragdoll.half_at.get(toward, Vector3.ZERO)
	var side =  ragdoll.rest_offset(toward).basis * d_child
	var e =  - (side - n * side.dot(n))
	if e.length() < 0.0001:
		var t =  Vector3.ZERO
		t[f.ua] = 1.0
		e = t
	e = e.normalized()
	var axis =  n.cross(e).normalized()
	var turn =  Basis(axis, PIERCE_TILT)
	var xf =  Transform3D(Basis.IDENTITY, at + e * PIERCE_OUT + n * PIERCE_JUT) * Transform3D(turn, Vector3.ZERO) * Transform3D(Basis.IDENTITY, - at)
	return [xf, turn]


static func _pierce_apply(bone: DollBones.Buf, xf: Transform3D, turn: Basis) -> DollBones.Buf:
	var out =  DollBones.Buf.new()
	for i in bone.v.size():
		out.v.append(xf * bone.v[i])
	for i in bone.n.size():
		out.n.append((turn * bone.n[i]).normalized())
	out.c = bone.c.duplicate()
	return out


func _organs(part: String, f: Dictionary, dome: float, gutless =  false) -> DollBones.Buf:
	var data =  _organ_data()
	if data == null:
		return null
	var box =  ragdoll.full_box(part)
	var lift =  dome * ORGAN_LIFT
	var key =  [part, box, f.ax, f.sgn, f.d, lift, gutless]
	if _organ_task >= 0 and WorkerThreadPool.is_task_completed(_organ_task):
		WorkerThreadPool.wait_for_task_completion(_organ_task)
		_organ_task = -1
	if not _organ_cache.has(key):
		_organ_cache[key] = _build_organs(part, box, f, lift, gutless)
	return _organ_cache[key]


func _build_organs(part: String, box: Vector3, f: Dictionary, lift: float, gutless =  false) -> DollBones.Buf:
	var ax: int = f.ax
	var sgn: float = f.sgn
	var n =  Vector3.ZERO
	n[ax] = sgn
	var dn: float = float(f.d) * sgn
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([part, "organs"])
	var out =  DollBones.Buf.new()
	var inside =  _organs_in(part, box, ax, sgn)
	for key in inside:
		if gutless and key == "gut":
			continue
		var tris: PackedVector3Array = inside[key]
		var moved =  PackedVector3Array()
		moved.resize(tris.size())
		for i in tris.size():
			moved[i] = tris[i] + n * lift
		var res =  DollBones.clip(moved, [[n, dn + lift + ORGAN_JUT, true]])
		var kept: PackedVector3Array = res[0]
		if kept.is_empty():
			continue
		var cols: Array = ORGAN_COLOURS.get(key, ORGAN_COLOURS["gut"])
		_emit_organ(out, kept, cols, rng)
		for loop in res[1]:
			_cap_organ(out, loop[2], loop[0], cols[1])
	return out


func _warm_organs() -> void :
	if Net.dedicated or _organ_data() == null:
		return
	var jobs: Array = []
	for p in DollLimbs.TRUNK:
		if not ragdoll.bodies.has(p):
			return
		var box =  ragdoll.full_box(p)
		for sgn in [-1.0, 1.0]:
			_organ_lock.lock()
			var known =  _organ_parts.has([p, box, 1, sgn])
			_organ_lock.unlock()
			if not known:
				jobs.append([p, box, sgn])
	if jobs.is_empty():
		return
	_organ_task = WorkerThreadPool.add_task( func() -> void :
		for j in jobs:
			_organs_in(j[0], j[1], 1, float(j[2])))


static func _organs_in(part: String, box: Vector3, ax: int, sgn: float) -> Dictionary:
	var key =  [part, box, ax, sgn]
	_organ_lock.lock()
	var hit: Variant = _organ_parts.get(key)
	_organ_lock.unlock()
	if hit != null:
		return hit
	var out =  {}
	var data =  _organ_data()
	if data != null:
		var planes =  DollBones.box_planes(box * 0.5, [Vector2i(ax, int(sgn))])
		var shift: Vector3 = - (DollGeometry.PARTS[part].rest_center as Vector3)
		for organ in data.parts:
			var tris: PackedVector3Array = data.parts[organ]
			var moved =  PackedVector3Array()
			moved.resize(tris.size())
			for i in tris.size():
				moved[i] = tris[i] + shift
			var kept: PackedVector3Array = DollBones.clip(moved, planes)[0]
			if not kept.is_empty():
				out[organ] = kept
	_organ_lock.lock()
	_organ_parts[key] = out
	_organ_lock.unlock()
	return out


static func _organ_data() -> DollBonesData:
	if _organ_res == null and ResourceLoader.exists(ORGAN_DATA):
		_organ_res = load(ORGAN_DATA) as DollBonesData
	return _organ_res


static func _emit_organ(buf: DollBones.Buf, tris: PackedVector3Array, cols: Array, rng: RandomNumberGenerator) -> void :
	for t in range(0, tris.size(), 3):
		var a =  tris[t]
		var b =  tris[t + 1]
		var c =  tris[t + 2]
		var nrm =  (b - a).cross(c - a)
		if nrm.length_squared() < 1e-14:
			continue
		buf.tri(a, b, c, - nrm, _pick(cols, rng))


static func _cap_organ(buf: DollBones.Buf, edges: PackedVector3Array, n: Vector3, col: Color) -> void :
	if edges.size() < 6:
		return
	var c =  Vector3.ZERO
	for e in edges:
		c += e
	c /= float(edges.size())
	for i in range(0, edges.size(), 2):
		buf.tri(edges[i], edges[i + 1], c, n, col)


static func _facet(buf: DollBones.Buf, a: Vector3, b: Vector3, cc: Vector3, out: Vector3, lin: Color) -> void :
	var nrm =  (b - a).cross(cc - a)
	if nrm.length_squared() < 1e-14:
		return
	if nrm.dot(out) > 0.0:
		buf.v.append(a)
		buf.v.append(cc)
		buf.v.append(b)
	else:
		buf.v.append(a)
		buf.v.append(b)
		buf.v.append(cc)
		nrm = - nrm
	nrm = nrm.normalized()
	for i in 3:
		buf.n.append(nrm)
		buf.c.append(lin)


static func _inset(p: Vector2, ph: Vector2, by: float) -> Vector2:
	return Vector2(p.x * (ph.x - by) / ph.x, p.y * (ph.y - by) / ph.y)


func _torn_organs(part: String, toward: String, sgn: float, gutless =  false) -> DollBones.Buf:
	if _torn_data() == null:
		return null
	if _torn_task >= 0 and WorkerThreadPool.is_task_completed(_torn_task):
		WorkerThreadPool.wait_for_task_completion(_torn_task)
		_torn_task = -1
	return _organ_buf(part, ragdoll.full_box(part), sgn, toward, gutless)


func _warm_torn() -> void :
	if Net.dedicated or _torn_data() == null:
		return
	var jobs: Array = []
	var trunk: Array = DollLimbs.TRUNK
	for i in trunk.size():
		var p: String = trunk[i]
		if not ragdoll.bodies.has(p):
			return
		var box =  ragdoll.full_box(p)
		for sgn: float in [-1.0, 1.0]:
			var k =  i if sgn < 0.0 else i + 1
			if k < 1 or k >= trunk.size():
				continue
			var plane: String = trunk[k]
			_organ_lock.lock()
			var known =  _torn_parts.has([p, box, sgn, plane, false])
			_organ_lock.unlock()
			if not known:
				jobs.append([p, box, sgn, plane])
	if jobs.is_empty():
		return
	_torn_task = WorkerThreadPool.add_task( func() -> void :
		for j in jobs:
			_organ_buf(j[0], j[1], float(j[2]), j[3]))


static func _organ_buf(part: String, box: Vector3, sgn: float, plane: String, gutless =  false) -> DollBones.Buf:
	var key =  [part, box, sgn, plane, gutless]
	_organ_lock.lock()
	var hit: Variant = _torn_parts.get(key)
	_organ_lock.unlock()
	if hit != null:
		return hit
	var out =  DollBones.Buf.new()
	var data =  _torn_data()
	var n =  Vector3(0.0, sgn, 0.0)
	var dn =  box.y * 0.5
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([part, plane, "organs"])
	if data != null:
		var entries: Array = FACES.get(part + ">" + plane, [])
		var shift: Vector3 = - (DollGeometry.PARTS[part].rest_center as Vector3)
		var half =  box * 0.5 - Vector3(ORGAN_WALL, 0.0, ORGAN_WALL)
		var planes =  DollBones.box_planes(half, [Vector2i(1, int(sgn))])
		planes.append([ - n, - (dn - ORGAN_SINK), false])
		for e: Dictionary in entries:
			if gutless and str(e.o) == "gut":
				continue
			if data.parts.has(e.o):
				_place(out, data.parts[e.o], e, shift, planes, n, dn, rng)
	var vessels: Array = VESSELS.get(plane, [])
	for v in vessels:
		_vessel(out, Vector3(float(v[0]), sgn * dn, float(v[1])), n, float(v[2]), float(v[3]), v[4], rng)
	_organ_lock.lock()
	_torn_parts[key] = out
	_organ_lock.unlock()
	return out


static func _place(out: DollBones.Buf, src: PackedVector3Array, e: Dictionary, shift: Vector3, planes: Array, 
		n: Vector3, dn: float, rng: RandomNumberGenerator) -> void :
	var organ: String = e.o
	var cols: Array = TORN_COLOURS.get(organ, TORN_COLOURS["gut"])
	var hollow =  organ in ORGAN_HOLLOW
	var core_col: Color = cols[2]
	if hollow:
		core_col = DEEP
	var body =  src
	var rim =  PackedVector3Array()
	var core =  PackedVector3Array()
	if e.has("y"):
		var win: Vector2 = e.y
		var res =  DollBones.clip(src, [[Vector3.UP, win.y, true], [Vector3.DOWN, - win.x, true]])
		body = res[0]
		for loop: Array in res[1]:
			_cap_soup(rim, core, loop[2], loop[0], hollow)
	if body.is_empty():
		return
	var lo =  Vector3.INF
	var hi =  - Vector3.INF
	for v in body:
		lo = lo.min(v)
		hi = hi.max(v)
	var mid =  (lo + hi) * 0.5
	var turn =  1 if bool(e.get("flat", false)) else (2 if bool(e.get("flip", false)) else 0)
	var scale: Vector3 = e.get("scale", Vector3.ONE)
	var ext =  (hi - lo) * 0.5
	if turn == 1:
		ext = Vector3(ext.x, ext.z, ext.y)
	ext *= scale
	var centre =  mid + shift
	if e.has("at"):
		var at: Vector2 = e.at
		centre.x = at.x
		centre.z = at.y
	if e.has("rise"):
		centre.y = n.y * (dn + float(e.rise) - ext.y)
	var warp: float = e.get("warp", 0.0)
	var ph1 =  rng.randf() * TAU
	var ph2 =  rng.randf() * TAU
	body = DollBones.clip(_moved(body, mid, turn, scale, centre, n, warp, ph1, ph2), planes)[0]
	rim = DollBones.clip(_moved(rim, mid, turn, scale, centre, n, warp, ph1, ph2), planes)[0]
	core = DollBones.clip(_moved(core, mid, turn, scale, centre, n, warp, ph1, ph2), planes)[0]
	var sides: Array = [0.0]
	if bool(e.get("pair", false)):
		sides = [-1.0, 1.0]
	for side: float in sides:
		var b =  _side(body, side)
		var r =  _side(rim, side)
		var c =  _side(core, side)
		if b.is_empty():
			continue
		var cut: float = float(e.get("cut", 0.0)) * rng.randf_range(0.8, 1.2)
		if cut > 0.0:
			var a2 =  Vector2.INF
			var b2 =  - Vector2.INF
			for v in b:
				var q =  Vector2(v.x, v.z)
				a2 = a2.min(q)
				b2 = b2.max(q)
			var m2 =  (a2 + b2) * 0.5
			var rad =  maxf(maxf(b2.x - a2.x, b2.y - a2.y) * 0.5, 0.01)
			var tilt =  minf(float(e.get("tilt", ORGAN_TILT)), maxf(cut - ORGAN_FLOOR, 0.0) / rad)
			var ang =  rng.randf() * TAU
			var tn =  (n + Vector3(cos(ang), 0.0, sin(ang)) * tilt).normalized()
			var pl =  [[tn, tn.dot(Vector3(m2.x, n.y * (dn + cut), m2.y)), true]]
			var res =  DollBones.clip(b, pl)
			b = res[0]
			r = DollBones.clip(r, pl)[0]
			c = DollBones.clip(c, pl)[0]
			_cap_loops(out, res[1][0][2], tn, (cols[1] as Color).srgb_to_linear(), core_col.srgb_to_linear(), hollow, 
				rng)
		_emit_organ(out, b, [cols[0], cols[1]], rng)
		_emit_organ(out, r, [cols[1]], rng)
		_emit_organ(out, c, [core_col], rng)


static func _moved(tris: PackedVector3Array, mid: Vector3, turn: int, scale: Vector3, centre: Vector3, n: Vector3, 
		warp: float, ph1: float, ph2: float) -> PackedVector3Array:
	var out =  PackedVector3Array()
	out.resize(tris.size())
	for i in tris.size():
		var p =  tris[i] - mid
		if turn == 1:
			p = Vector3(p.x, p.z, - p.y)
		elif turn == 2:
			p = Vector3( - p.x, - p.y, p.z)
		p = p * scale + centre
		if warp > 0.0:
			p += n * (warp * sin(p.x * 41.0 + p.z * 23.0 + ph1))
			p.z += warp * 0.9 * sin(p.x * 33.0 + p.z * 17.0 + ph2)
		out[i] = p
	return out


static func _side(tris: PackedVector3Array, side: float) -> PackedVector3Array:
	if side == 0.0:
		return tris
	var out =  PackedVector3Array()
	for t in range(0, tris.size(), 3):
		if (tris[t].x + tris[t + 1].x + tris[t + 2].x) * side > 0.0:
			out.append(tris[t])
			out.append(tris[t + 1])
			out.append(tris[t + 2])
	return out


static func _cap_soup(rim: PackedVector3Array, core: PackedVector3Array, edges: PackedVector3Array, n: Vector3, 
		hollow: bool) -> void :
	for loop: Array in _loops(edges):
		var cc =  Vector3.ZERO
		for s: int in loop:
			cc += edges[s * 2] + edges[s * 2 + 1]
		cc /= float(loop.size() * 2)
		var top =  cc + n * (-0.008 if hollow else 0.003)
		for s: int in loop:
			var a =  edges[s * 2]
			var b =  edges[s * 2 + 1]
			var ia =  cc.lerp(a, 0.5)
			var ib =  cc.lerp(b, 0.5)
			_wind(rim, a, b, ib, n)
			_wind(rim, a, ib, ia, n)
			_wind(core, ia, ib, top, n)


static func _wind(soup: PackedVector3Array, a: Vector3, b: Vector3, cc: Vector3, out: Vector3) -> void :
	soup.append(a)
	if (b - a).cross(cc - a).dot(out) > 0.0:
		soup.append(cc)
		soup.append(b)
	else:
		soup.append(b)
		soup.append(cc)


static func _cap_loops(out: DollBones.Buf, edges: PackedVector3Array, n: Vector3, rim: Color, core: Color, 
		hollow: bool, rng: RandomNumberGenerator) -> void :
	for loop: Array in _loops(edges):
		var cc =  Vector3.ZERO
		for s: int in loop:
			cc += edges[s * 2] + edges[s * 2 + 1]
		cc /= float(loop.size() * 2)
		var top =  cc + n * (-0.008 if hollow else 0.006)
		for s: int in loop:
			var a =  edges[s * 2]
			var b =  edges[s * 2 + 1]
			var ia =  _mid(cc, a, n, hollow)
			var ib =  _mid(cc, b, n, hollow)
			if hollow:
				_facet(out, a, b, ib, n, rim)
				_facet(out, a, ib, ia, n, rim)
				_facet(out, ia, ib, top, n, core)
			else:
				_facet(out, a, b, ib, n, rim.lerp(core, rng.randf()))
				_facet(out, a, ib, ia, n, rim.lerp(core, rng.randf()))
				_facet(out, ia, ib, top, n, rim.lerp(core, rng.randf()))


static func _mid(cc: Vector3, a: Vector3, n: Vector3, hollow: bool) -> Vector3:
	if hollow:
		return cc.lerp(a, 0.5)
	var h =  hash(Vector3i((a * 5000.0).round()))
	return cc.lerp(a, 0.4 + 0.35 * float(h & 255) / 255.0) + n * (0.007 * float((h >> 8) & 255) / 255.0 - 0.002)


static func _cap_shards(out: DollBones.Buf, edges: PackedVector3Array, n: Vector3, shift: Vector3, col_a: Color, 
		col_b: Color, rng: RandomNumberGenerator) -> void :
	var eu =  n.cross(Vector3.RIGHT).normalized()
	var ev =  n.cross(eu)
	for loop: Array in _loops(edges):
		var ring =  _chain(edges, loop)
		var flat =  PackedVector2Array()
		for p in ring:
			flat.append(Vector2(p.dot(eu), p.dot(ev)))
		var idx =  Geometry2D.triangulate_polygon(flat) if ring.size() >= 3 else PackedInt32Array()
		if idx.is_empty():
			var cc =  Vector3.ZERO
			for s: int in loop:
				cc += edges[s * 2] + edges[s * 2 + 1]
			cc = cc / float(loop.size() * 2) + shift
			for s: int in loop:
				_facet(out, edges[s * 2] + shift, edges[s * 2 + 1] + shift, cc, n, col_a.lerp(col_b, rng.randf()))
			continue
		for t in range(0, idx.size(), 3):
			_facet(out, ring[idx[t]] + shift, ring[idx[t + 1]] + shift, ring[idx[t + 2]] + shift, n, 
				col_a.lerp(col_b, rng.randf()))


static func _chain(edges: PackedVector3Array, loop: Array) -> PackedVector3Array:
	var at =  {}
	for s: int in loop:
		for k in 2:
			var key =  Vector3i((edges[s * 2 + k] * 5000.0).round())
			if not at.has(key):
				at[key] = []
			(at[key] as Array).append(s * 2 + k)
	var used =  {}
	var out =  PackedVector3Array()
	var cur: int = int(loop[0]) * 2
	for _i in loop.size():
		used[cur >> 1] = true
		out.append(edges[cur])
		var ends: Array = at[Vector3i((edges[cur ^ 1] * 5000.0).round())]
		var next =  -1
		for e: int in ends:
			if not used.has(e >> 1):
				next = e
				break
		if next < 0:
			break
		cur = next
	return out if out.size() == loop.size() else PackedVector3Array()


static func _loops(edges: PackedVector3Array) -> Array:
	var segs =  edges.size() >> 1
	var root =  PackedInt32Array()
	root.resize(segs)
	for i in segs:
		root[i] = i
	var seen =  {}
	for i in segs * 2:
		var key =  Vector3i((edges[i] * 5000.0).round())
		if seen.has(key):
			var a =  _root(root, i >> 1)
			var b =  _root(root, int(seen[key]))
			if a != b:
				root[a] = b
		else:
			seen[key] = i >> 1
	var groups =  {}
	for s in segs:
		var r =  _root(root, s)
		if not groups.has(r):
			groups[r] = []
		(groups[r] as Array).append(s)
	var out: Array = []
	for r in groups:
		if (groups[r] as Array).size() >= 3:
			out.append(groups[r])
	return out


static func _root(root: PackedInt32Array, i: int) -> int:
	while root[i] != i:
		i = root[i]
	return i


static func _vessel(out: DollBones.Buf, at: Vector3, n: Vector3, r: float, length: float, cols: Array, 
		rng: RandomNumberGenerator) -> void :
	var ang =  rng.randf() * TAU
	var dir =  (n + Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(0.1, VESSEL_LEAN)).normalized()
	var wall: Color = (cols[0] as Color).srgb_to_linear()
	var cut: Color = (cols[1] as Color).srgb_to_linear()
	var hole =  DEEP.srgb_to_linear()
	var foot =  at - n * ORGAN_SINK
	var tip =  at + dir * length
	var pit =  tip - dir * 0.006
	var base: Array[Vector3] = []
	var top: Array[Vector3] = []
	var turn =  rng.randf() * TAU
	for i in VESSEL_SIDES:
		var a =  turn + TAU * float(i) / float(VESSEL_SIDES)
		var radial =  Vector3(cos(a), 0.0, sin(a)) * r
		base.append(foot + radial * 1.15)
		top.append(tip + radial + dir * length * rng.randf_range(-0.2, 0.15))
	for i in VESSEL_SIDES:
		var j =  (i + 1) % VESSEL_SIDES
		var side =  (base[i] + base[j]) * 0.5 - foot
		_facet(out, base[i], base[j], top[j], side, wall)
		_facet(out, base[i], top[j], top[i], side, wall)
		var ia =  tip.lerp(top[i], 0.55)
		var ib =  tip.lerp(top[j], 0.55)
		_facet(out, top[i], top[j], ib, dir, cut)
		_facet(out, top[i], ib, ia, dir, cut)
		_facet(out, ia, ib, pit, dir, hole)


static func _torn_data() -> DollBonesData:
	if _torn_res == null and ResourceLoader.exists(TORN_DATA):
		_torn_res = load(TORN_DATA) as DollBonesData
	return _torn_res


func _skin_masks(part: String) -> Array:
	var g =  _gore()
	if g == null:
		return []
	var block: DollVoxels = g.blocks.get(part)
	if block == null or block.skin_gone.size() != 6:
		return []
	var out: Array = []
	var any =  false
	for fi in 6:
		var mask: PackedByteArray = block.skin_gone[fi]
		if mask.is_empty():
			out.append([])
			continue
		var lat =  BloodSurface.lattice(block.size * 0.5, fi)
		out.append([mask, (lat[0] as Transform3D).affine_inverse(), int(lat[2]), int(lat[3]), block.offset])
		any = true
	return out if any else []


func _volume(part: String) -> Array:
	var g =  _gore()
	if g == null:
		return []
	var block: DollVoxels = g.blocks.get(part)
	if block == null or block is DollFacets or block.removed == 0 or not DollGore.flesh_checks:
		return []
	return [block.present.duplicate(), block.dims, block.vox, block.size, block.offset]


static func _over_hole(skin: Array, vol: Array, face: int, a: Vector3, b: Vector3, cc: Vector3) -> bool:
	var s: Array = skin[face] if not skin.is_empty() else []
	if s.is_empty() and vol.is_empty():
		return false
	var votes =  _bare(s, vol, a) + _bare(s, vol, b) + _bare(s, vol, cc) + _bare(s, vol, (a + b + cc) / 3.0)
	return votes >= GONE_VOTES


static func _bare(s: Array, vol: Array, p: Vector3) -> int:
	if not vol.is_empty() and not DollVoxels.solid_in(vol, p):
		return 1
	return 0 if s.is_empty() else _gone(s, p)


static func _gone(s: Array, p: Vector3) -> int:
	var q: Vector3 = (s[1] as Transform3D) * (p - (s[4] as Vector3))
	var nu: int = s[2]
	var nv: int = s[3]
	var i =  clampi(floori(q.x / BloodSurface.CELL), 0, nu - 1)
	var j =  clampi(floori(q.y / BloodSurface.CELL), 0, nv - 1)
	var mask: PackedByteArray = s[0]
	return 1 if mask[j * nu + i] != 0 else 0


static func _pick(cols: Array, rng: RandomNumberGenerator) -> Color:
	var col: Color = cols[rng.randi() % cols.size()]
	return col.lerp(DEEP, rng.randf() * 0.18)


static func _plane(ax: int, d: float, sgn: float, h: float) -> Vector3:
	var v =  Vector3.ZERO
	v[ax] = d + sgn * h
	return v


static func _ring(i: int, ph: Vector2, whole: bool) -> Vector2:
	if not whole:
		return _rect(i, ph.x, ph.y)
	var ang =  TAU * float(i) / float(SEGMENTS)
	return Vector2(clampf(cos(ang) * 1.5, -1.0, 1.0) * ph.x, clampf(sin(ang) * 1.5, -1.0, 1.0) * ph.y)


static func _rect(i: int, a: float, b: float) -> Vector2:
	var ang =  TAU * float(i) / float(SEGMENTS)
	var c =  cos(ang)
	var s =  sin(ang)
	var t =  1.0 / maxf(absf(c) / a, absf(s) / b)
	return Vector2(c, s) * t


static func _shows_bone(part: String, toward: String) -> bool:
	var base =  DollLimbs.base(part)
	if base in LONG_BONES or part == "head":
		return true
	return part in DollLimbs.TRUNK and (toward == "" or toward in DollLimbs.TRUNK or toward == part)


static func _bone_centre(part: String, toward: String, f: Dictionary) -> Vector2:
	if not _shows_bone(part, toward):
		return Vector2.ZERO
	var tris =  DollBones.triangles(part)
	if tris.is_empty():
		return Vector2.ZERO
	var ax: int = f.ax
	var ua: int = f.ua
	var va: int = f.va
	var d: float = f.d
	var c0: Vector2 = f.centre
	var ph: Vector2 = f.ph
	var sum =  Vector2.ZERO
	var k =  0
	for v in tris:
		var q =  Vector2(v[ua], v[va]) - c0
		if absf(q.x) > ph.x or absf(q.y) > ph.y:
			continue
		if absf(v[ax] - d) < 0.04 or float(f.sgn) * (v[ax] - d) > 0.0:
			sum += q
			k += 1
	return sum / float(k) if k > 0 else Vector2.ZERO


func _bone_need(part: String, toward: String) -> Array:
	if clean() or not _shows_bone(part, toward):
		return []
	if DollBones.triangles(part).is_empty():
		return []
	var f =  face(part, toward)
	var box =  ragdoll.full_box(part)
	var halfway =  _half(toward)
	return [[part, toward, box, f.ax, f.sgn, f.d, f.centre, f.ph, f.shaft, halfway, torn], part, toward, f, box, halfway]


static func _bone_built(need: Array) -> DollBones.Buf:
	_organ_lock.lock()
	var known =  _bone_cache.has(need[0])
	var hit: DollBones.Buf = _bone_cache.get(need[0])
	_organ_lock.unlock()
	if known:
		return hit
	var buf =  _build_bone(need[1], need[2], need[3], need[4], need[5])
	_organ_lock.lock()
	_bone_cache[need[0]] = buf
	_organ_lock.unlock()
	return buf


static func _build_bone(part: String, toward: String, f: Dictionary, box: Vector3, halfway: bool) -> DollBones.Buf:
	if torn and not halfway and part in DollLimbs.TRUNK and toward in DollLimbs.TRUNK and int(f.ax) == 1:
		return _trunk_bone(part, toward, f, box)
	var tris =  DollBones.triangles(part)
	var ax: int = f.ax
	var sgn: float = f.sgn
	var n =  Vector3.ZERO
	n[ax] = sgn
	var dn: float = float(f.d) * sgn
	var half =  box * 0.5
	var planes =  DollBones.box_planes(half, [Vector2i(ax, int(sgn))])
	planes.append([ - n, - (dn - (HALF_INSET if halfway else BONE_INSET)), false])
	var c: Vector2 = f.centre
	var ph: Vector2 = f.ph
	var ua: int = f.ua
	var va: int = f.va
	for pair in [[ua, c.x, ph.x], [va, c.y, ph.y]]:
		var e =  Vector3.ZERO
		e[int(pair[0])] = 1.0
		planes.append([e, float(pair[1]) + float(pair[2]), false])
		planes.append([ - e, - (float(pair[1]) - float(pair[2])), false])
	var dome =  clampf(DOME_K * minf(ph.x, ph.y), DOME.x, DOME.y)
	if bool(f.shaft):
		planes.append([n, dn + dome + JUT, true])
	var res =  DollBones.clip(tris, planes)
	var kept: PackedVector3Array = res[0]
	if kept.is_empty():
		return null
	var shift =  Vector3.ZERO
	if not bool(f.shaft) and DollLimbs.base(part) in LONG_BONES:
		var need =  dn + (HALF_JUT if halfway else JUT + dome)
		var top =  DollBones.extent(kept, n)
		if top < need:
			shift = n * (need - top)
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([part, toward])
	var buf =  DollBones.Buf.new()
	DollBones.emit(buf, kept, shift, rng)
	for loop in res[1]:
		DollBones.cap(buf, loop[2], loop[0], shift)
	return buf


static func _trunk_bone(part: String, toward: String, f: Dictionary, box: Vector3) -> DollBones.Buf:
	var sgn: float = f.sgn
	var n =  Vector3(0.0, sgn, 0.0)
	var dn: float = float(f.d) * sgn
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([part, toward, "bone"])
	var tris =  DollBones.triangles(part)
	var closed =  DollBones.box_planes(box * 0.5, [Vector2i(1, int(sgn))])
	var w =  TRUNK_SPINE.x
	var z =  TRUNK_SPINE.y
	var zones =  [
		[[Vector3.RIGHT, w, false], [Vector3.LEFT, w, false], [Vector3.BACK, z, false]], 
		[[Vector3.LEFT, - w, false]], 
		[[Vector3.RIGHT, - w, false]], 
		[[Vector3.RIGHT, w, false], [Vector3.LEFT, w, false], [Vector3.FORWARD, - z, false]], 
	]
	var buf =  DollBones.Buf.new()
	for i in zones.size():
		var spine =  i == 0
		var ang =  rng.randf() * TAU
		var tn =  (n + Vector3(cos(ang), 0.0, sin(ang)) * (TRUNK_BONE_TILT if spine else TRUNK_RIB_TILT)).normalized()
		var planes =  closed.duplicate()
		planes.append_array(zones[i])
		planes.append([ - n, - (dn - (TRUNK_BONE_IN if spine else TRUNK_RIB_IN)), false])
		planes.append([tn, tn.dot(n * (dn - TRUNK_BONE_CUT if spine else dn + TRUNK_RIB_JUT)), true])
		var res =  DollBones.clip(tris, planes)
		var kept: PackedVector3Array = res[0]
		if kept.is_empty():
			continue
		var shift =  n * TRUNK_BONE_JUT if spine else Vector3.ZERO
		for t in range(0, kept.size(), 3):
			var col =  DollBones.BONE.lerp(DollBones.BONE_DARK, rng.randf() * 0.5).lerp(BONE_STAIN, rng.randf() * 0.45)
			buf.tri(kept[t] + shift, kept[t + 1] + shift, kept[t + 2] + shift, 
				- (kept[t + 1] - kept[t]).cross(kept[t + 2] - kept[t]), col)
		_cap_shards(buf, res[1][0][2], tn, shift, DollBones.MARROW.srgb_to_linear(), 
			DollBones.MARROW.lerp(DollBones.BONE, 0.45).srgb_to_linear(), rng)
	return buf if not buf.v.is_empty() else null


func _shorten(part: String) -> void :
	var mi =  _mesh(part)
	if mi == null or ragdoll.avatar == null:
		return
	var keep: float = ragdoll.stump_keep[part]
	var full =  ragdoll.full_box(part)
	var u =  ragdoll.stump_axis(part)
	var ax =  _dominant(u)
	var size =  full
	size[ax] = full[ax] * keep
	var spec: Dictionary = DollGeometry.PARTS[part]
	var vox: Vector3i = spec.voxels
	vox[ax] = maxi(1, roundi(float(vox[ax]) * keep))
	var box =  VoxelMesh.build(size, vox, ragdoll.avatar.part_colour(part), hash(part))
	var off =  Vector3.ZERO
	off[ax] = - signf(u[ax]) * full[ax] * 0.5 * (1.0 - keep)
	var arrays =  box.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += off
	arrays[Mesh.ARRAY_VERTEX] = verts
	var m =  ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var g =  _gore()
	if g == null or DollGore.facets or not g.blocks.has(part) or g.blocks[part] is DollFacets:
		mi.mesh = m
	_short[part] = true
	if g != null:
		g.shorten(part, size, off, ax, keep)


func burst_bits(part: String, kind: int, push: Vector3, rng: RandomNumberGenerator) -> void :
	if clean() or ragdoll.avatar == null or not GoreChunks.allowed():
		return
	var body =  ragdoll.body(part)
	if body == null:
		return
	var fx =  BloodFX.of(ragdoll)
	if BloodSpray.defer and fx != null:
		var r2 =  RandomNumberGenerator.new()
		r2.state = rng.state
		fx.spray.later.append(fx.spray.burst_later.bind(GoreChunks.of(ragdoll), ragdoll, part, kind, body.global_transform, push, 
			r2))
		return
	GoreChunks.of(ragdoll).burst(ragdoll, part, kind, body.global_transform, push, rng)


func splash(part: String, kind: int, faces: Array, at: Vector3, push: Vector3, rng: RandomNumberGenerator) -> void :
	if not GameSettings.blood_on:
		return
	var fx =  BloodFX.of(ragdoll)
	if fx == null:
		return
	var big =  kind == DollLimbs.Cut.DESTROY or kind == DollLimbs.Cut.BURST
	for f in faces:
		var body =  ragdoll.body(f[0])
		if body == null or ragdoll.gone_parts.has(f[0]):
			continue
		var fo =  sawn_face(f[0], part)
		if fo.is_empty():
			if ragdoll.limbs.cells != null and ragdoll.limbs.cells.faces.has(part):
				continue
			fo = face_of(f[0], f[1])
		var xf =  body.global_transform
		var p: Vector3 = xf * (fo[0] as Vector3)
		var n: Vector3 = (xf.basis * (fo[1] as Vector3)).normalized()
		fx.spray.stump(p, n, 1.4 if big else 1.0, body.linear_velocity, body)
	if big:
		fx.spray.stump(at, Vector3.UP, 1.8, push, ragdoll.body(part))
	rng.randi()


class Cap extends RefCounted:
	var part =  ""
	var toward =  ""
	var key =  ""
	var node: MeshInstance3D
	var fleshed =  true
	var f: Dictionary = {}
	var cap_seed =  0
	var skin: Array = []
	var vol: Array = []
	var clean =  false
	var colour =  Color.WHITE
	var whole =  false
	var half =  false
	var organs: DollBones.Buf
	var torn_organs: DollBones.Buf
	var bone: DollBones.Buf
	var bone_need: Array = []
	var pierce: Array = []
	var out: DollBones.Buf
	var task =  -1

	var _buf: DollBones.Buf
	var _skin: Array = []
	var _eu =  Vector3.ZERO
	var _ev =  Vector3.ZERO
	var _ax =  0
	var _d =  0.0
	var _sgn =  1.0


	func run() -> void :
		out = DollBones.Buf.new()
		if not fleshed:
			return
		_cap(out)
		if not bone_need.is_empty():
			bone = DollStumps._bone_built(bone_need)
		if bone != null:
			out.add(DollStumps._pierce_apply(bone, pierce[0], pierce[1]) if not pierce.is_empty() else bone)


	func _p3(x: float, y: float, h: float) -> Vector3:
		return _eu * x + _ev * y + DollStumps._plane(_ax, _d, _sgn, h)


	func _tri(a: Vector3, b: Vector3, cc: Vector3, out: Vector3, col: Color, on_face: int) -> void :
		if ( not _skin.is_empty() or not vol.is_empty()) and DollStumps._over_hole(_skin, vol, on_face, a, b, cc):
			return
		_buf.tri(a, b, cc, out, col)


	func _cap(buf: DollBones.Buf) -> void :
		var rng =  RandomNumberGenerator.new()
		rng.seed = cap_seed
		_ax = f.ax
		_sgn = f.sgn
		_d = f.d
		var n =  Vector3.ZERO
		n[_ax] = _sgn
		_eu = Vector3.ZERO
		_eu[int(f.ua)] = 1.0
		_ev = Vector3.ZERO
		_ev[int(f.va)] = 1.0
		var c: Vector2 = f.centre
		var ph: Vector2 = f.ph
		var edges: Array = f.edges
		_buf = buf
		_skin = skin
		var end_face =  _ax * 2 + (0 if _sgn > 0.0 else 1)
		var r0: Array[Vector3] = []
		for i in SEGMENTS:
			var p =  DollStumps._ring(i, ph, whole)
			p += Vector2(EDGE * signf(p.x) if (edges[0] if p.x > 0.0 else edges[2]) and absf(p.x) >= ph.x - 1e-05 else 0.0, 
				EDGE * signf(p.y) if (edges[1] if p.y > 0.0 else edges[3]) and absf(p.y) >= ph.y - 1e-05 else 0.0)
			r0.append(_p3(c.x + p.x, c.y + p.y, LIFT))
		if clean:
			var col =  colour
			var mid =  _p3(c.x, c.y, LIFT * 1.5)
			for i in SEGMENTS:
				buf.tri(r0[i], r0[(i + 1) % SEGMENTS], mid, n, col)
			return
		if DollStumps.torn and whole and not half and _ax == 1:
			_torn(c, ph, int(f.ua), n, rng, end_face)
			var spill =  minf(clampf(BAND_K * float(f.len), BAND.x, BAND.y), float(f.len) * 0.8)
			_band(c, ph, Vector2((f.half as Vector3)[int(f.ua)], (f.half as Vector3)[int(f.va)]), edges, n, spill, 
				clampf(RIM_K * minf(ph.x, ph.y), RIM.x, RIM.y), rng, end_face)
			if torn_organs != null:
				buf.add(torn_organs)
			return
		var dome =  DollStumps._dome(ph, half, whole)
		var bone_c =  DollStumps._bone_centre(part, toward, f).clamp( - ph * 0.6, ph * 0.6)
		var rings: Array = [r0]
		for spec in [[0.72, 0.65], [0.4, 0.95]]:
			var ring: Array[Vector3] = []
			for i in SEGMENTS:
				var p =  DollStumps._ring(i, ph, whole) * float(spec[0]) * (1.0 + rng.randf_range( - JITTER, JITTER))
				p = p.lerp(bone_c, 0.25 * (1.0 - float(spec[0])))
				ring.append(_p3(c.x + p.x, c.y + p.y, dome * float(spec[1]) * rng.randf_range(0.8, 1.1)))
			rings.append(ring)
		var apex =  _p3(c.x + bone_c.x, c.y + bone_c.y, dome * (0.55 if DollStumps._shows_bone(part, toward) else 0.9))
		var layer =  [[RED, RED2, RED], [FLESH, RED2, FLESH], [DEEP, FLESH, DEEP]]
		for k in 2:
			var ra: Array = rings[k]
			var rb: Array = rings[k + 1]
			for i in SEGMENTS:
				var j =  (i + 1) % SEGMENTS
				_tri(ra[i], ra[j], rb[j], n, DollStumps._pick(layer[k], rng), end_face)
				_tri(ra[i], rb[j], rb[i], n, DollStumps._pick(layer[k], rng), end_face)
		var last: Array = rings[2]
		for i in SEGMENTS:
			_tri(last[i], last[(i + 1) % SEGMENTS], apex, n, DollStumps._pick(layer[2], rng), end_face)
		var fold =  clampf(BAND_K * float(f.len), BAND.x, BAND.y)
		fold = minf(fold, float(f.len) * 0.8)
		var flat =  clampf(RIM_K * minf(ph.x, ph.y), RIM.x, RIM.y)
		_band(c, ph, Vector2((f.half as Vector3)[int(f.ua)], (f.half as Vector3)[int(f.va)]), edges, n, fold, flat, rng, 
			end_face)
		if organs != null:
			buf.add(organs)


	func _band(c: Vector2, ph: Vector2, fh: Vector2, edges: Array, n: Vector3, fold: float, flat: float, 
			rng: RandomNumberGenerator, end_face: int) -> void :
		var waves: Array = []
		for k in 2:
			waves.append([rng.randf(), rng.randf(), rng.randf(), rng.randi_range(2, 3), rng.randi_range(4, 6)])
		var corners =  [Vector2(ph.x, - ph.y), Vector2(ph.x, ph.y), Vector2( - ph.x, ph.y), Vector2( - ph.x, - ph.y)]
		var outs =  [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)]
		var perim =  4.0 * (ph.x + ph.y)
		var t0 =  0.0
		var wa: Array = waves[0]
		var wb: Array = waves[1]
		var a0 =  float(wa[0])
		var a1 =  float(wa[1])
		var a2 =  float(wa[2])
		var af1: int = wa[3]
		var af2: int = wa[4]
		var b0 =  float(wb[0])
		var b1 =  float(wb[1])
		var b2 =  float(wb[2])
		var bf1: int = wb[3]
		var bf2: int = wb[4]
		var p0 =  DollStumps._plane(_ax, _d, _sgn, 0.0)
		var p6 =  DollStumps._plane(_ax, _d, _sgn, LIFT * 0.6)
		var eu =  _eu
		var ev =  _ev
		var red =  RED.srgb_to_linear()
		var red2 =  RED2.srgb_to_linear()
		for e in 4:
			var a: Vector2 = corners[e]
			var b: Vector2 = corners[(e + 1) % 4]
			var on_edge: bool = edges[e]
			var out2: Vector2 = outs[e]
			var length =  a.distance_to(b)
			var steps =  maxi(4, ceili(length / STEP))
			var top =  PackedVector3Array()
			var mid =  PackedVector3Array()
			var bot =  PackedVector3Array()
			top.resize(steps + 1)
			mid.resize(steps + 1)
			bot.resize(steps + 1)
			var o3n =  ((eu * out2.x + ev * out2.y + p0) - (eu * 0.0 + ev * 0.0 + p0)).normalized()
			var lo =  out2 + (outs[(e + 3) % 4] as Vector2)
			var hi =  out2 + (outs[(e + 1) % 4] as Vector2)
			for i in steps + 1:
				var k =  float(i) / float(steps)
				var p =  a.lerp(b, k)
				var t =  (t0 + length * k) / perim
				var sa =  0.55 * sin(TAU * (t + a0)) + 0.3 * sin(TAU * (af1 * t + a1)) + 0.15 * sin(TAU * (af2 * t + a2))
				var w =  maxf(0.15, 1.0 + WOBBLE * sa)
				var sb =  0.55 * sin(TAU * (t + b0)) + 0.3 * sin(TAU * (bf1 * t + b1)) + 0.15 * sin(TAU * (bf2 * t + b2))
				var inner =  BAND_INNER * (1.0 + 0.35 * (maxf(0.15, 1.0 + WOBBLE * sb) - 1.0) / WOBBLE)
				if on_edge:
					var base =  (eu * (c.x + p.x) + ev * (c.y + p.y) + p0) + o3n * SLEEVE
					top[i] = base + n * LIFT
					mid[i] = base - n * fold * w * inner
					bot[i] = base - n * fold * w
				else:
					var o =  lo if k <= 0.0 else (hi if k >= 1.0 else out2)
					top[i] = eu * (c.x + p.x) + ev * (c.y + p.y) + p6
					var pm =  (c + p + o * flat * w * inner).clamp( - fh, fh) - c
					var pb =  (c + p + o * flat * w).clamp( - fh, fh) - c
					mid[i] = eu * (c.x + pm.x) + ev * (c.y + pm.y) + p6
					bot[i] = eu * (c.x + pb.x) + ev * (c.y + pb.y) + p6
			var face_n =  n
			var on_face =  end_face
			if on_edge:
				face_n = o3n
				var sa =  DollStumps._dominant(face_n)
				on_face = sa * 2 + (0 if face_n[sa] > 0.0 else 1)
			var fnorm =  face_n.normalized()
			var holes =  not vol.is_empty() or ( not _skin.is_empty() and not (_skin[on_face] as Array).is_empty())
			for i in steps:
				_put(top[i], top[i + 1], mid[i + 1], face_n, fnorm, red, on_face, holes)
				_put(top[i], mid[i + 1], mid[i], face_n, fnorm, red, on_face, holes)
				_put(mid[i], mid[i + 1], bot[i + 1], face_n, fnorm, red2, on_face, holes)
				_put(mid[i], bot[i + 1], bot[i], face_n, fnorm, red2, on_face, holes)
			t0 += length


	func _put(a: Vector3, b: Vector3, cc: Vector3, out: Vector3, face: Vector3, lin: Color, on_face: int, 
			holes: bool) -> void :
		if holes and DollStumps._over_hole(_skin, vol, on_face, a, b, cc):
			return
		var nrm =  (b - a).cross(cc - a)
		if nrm.length_squared() < 1e-14:
			return
		if nrm.dot(out) > 0.0:
			_buf.v.append(a)
			_buf.v.append(cc)
			_buf.v.append(b)
		else:
			_buf.v.append(a)
			_buf.v.append(b)
			_buf.v.append(cc)
		for i in 3:
			_buf.n.append(face)
			_buf.c.append(lin)


	func _torn(c: Vector2, ph: Vector2, ua: int, n: Vector3, rng: RandomNumberGenerator, end_face: int) -> void :
		var corners =  [Vector2(ph.x, - ph.y), Vector2(ph.x, ph.y), Vector2( - ph.x, ph.y), Vector2( - ph.x, - ph.y)]
		var pts: Array[Vector2] = []
		for e in 4:
			var a: Vector2 = corners[e]
			var b: Vector2 = corners[(e + 1) % 4]
			var steps =  maxi(3, roundi(a.distance_to(b) / TORN_STEP))
			for i in steps:
				var k =  (float(i) + (rng.randf_range(-0.28, 0.28) if i > 0 else 0.0)) / float(steps)
				pts.append(a.lerp(b, k))
		var count =  pts.size()
		var wave: Array[float] = []
		for k in 5:
			wave.append(rng.randf())
		var f1 =  rng.randi_range(2, 3)
		var f2 =  rng.randi_range(5, 7)
		var crest =  PackedFloat32Array()
		var thick =  PackedFloat32Array()
		crest.resize(count)
		thick.resize(count)
		for i in count:
			var t =  float(i) / float(count)
			var wa =  0.5 + 0.5 * (0.5 * sin(TAU * (t + wave[0])) + 0.3 * sin(TAU * (f1 * t + wave[1]))
				+ 0.2 * sin(TAU * (f2 * t + wave[2])))
			var wb =  0.5 + 0.5 * (0.6 * sin(TAU * (2.0 * t + wave[3])) + 0.4 * sin(TAU * (f2 * t + wave[4])))
			crest[i] = lerpf(TORN_CREST.x, TORN_CREST.y, wa) * rng.randf_range(0.75, 1.2)
			thick[i] = lerpf(TORN_WALL.x, TORN_WALL.y, wb)
			var p =  pts[i]
			if ua == 2 and p.x <= - ph.x + 1e-05:
				thick[i] += TORN_SPINE * (1.0 - smoothstep(0.0, 1.0, absf(p.y + c.y) / TORN_SPINE_W))
		for k in rng.randi_range(4, 7):
			var i =  rng.randi() % count
			var h =  rng.randf_range(TORN_FLAP.x, TORN_FLAP.y)
			crest[i] += h
			if rng.randf() < 0.5:
				var j =  (i + (1 if rng.randf() < 0.5 else count - 1)) % count
				crest[j] += h * rng.randf_range(0.3, 0.7)
		for k in rng.randi_range(2, 4):
			crest[rng.randi() % count] = TORN_FLOOR.x
		var mid =  _p3(c.x, c.y, 0.0)
		var r_out: Array[Vector3] = []
		var r_lip: Array[Vector3] = []
		var r_crest: Array[Vector3] = []
		var r_foot: Array[Vector3] = []
		var r_a: Array[Vector3] = []
		var inner =  PackedVector2Array()
		for i in count:
			var p =  pts[i]
			var po =  DollStumps._inset(p, ph, - SLEEVE)
			r_out.append(_p3(c.x + po.x, c.y + po.y, 0.0))
			r_lip.append(_p3(c.x + po.x, c.y + po.y, crest[i] * rng.randf_range(0.4, 0.9)))
			var pc =  DollStumps._inset(p, ph, thick[i] * rng.randf_range(0.3, 0.55))
			r_crest.append(_p3(c.x + pc.x, c.y + pc.y, crest[i]))
			var pf =  DollStumps._inset(p, ph, thick[i])
			r_foot.append(_p3(c.x + pf.x, c.y + pf.y, rng.randf_range(TORN_FLOOR.x, TORN_FLOOR.y)))
			var pa =  pf * rng.randf_range(0.5, 0.66)
			r_a.append(_p3(c.x + pa.x, c.y + pa.y, rng.randf_range(TORN_FLOOR.x, TORN_FLOOR.y)))
			inner.append(pa)
		var skirt =  [RED, RED2, RED]
		var bands =  [[RED, RED2, RED], [FLESH, RED2, FLESH], [DEEP, FLESH, DEEP]]
		var rings =  [r_lip, r_crest, r_foot, r_a]
		for i in count:
			var j =  (i + 1) % count
			var side =  (r_out[i] + r_out[j]) * 0.5 - mid
			_quad(r_out[i], r_out[j], r_lip[j], r_lip[i], side, skirt, rng, end_face)
			for k in 3:
				var ra: Array = rings[k]
				var rb: Array = rings[k + 1]
				_quad(ra[i], ra[j], rb[j], rb[i], n, bands[k], rng, end_face)
		var shards =  Geometry2D.triangulate_polygon(inner)
		for t in range(0, shards.size(), 3):
			_ftri(r_a[shards[t]], r_a[shards[t + 1]], r_a[shards[t + 2]], n, DollStumps._pick(bands[2], rng), end_face)


	func _quad(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, out: Vector3, cols: Array, rng: RandomNumberGenerator, 
			on_face: int) -> void :
		if rng.randf() < 0.5:
			_ftri(a, b, cc, out, DollStumps._pick(cols, rng), on_face)
			_ftri(a, cc, d, out, DollStumps._pick(cols, rng), on_face)
		else:
			_ftri(a, b, d, out, DollStumps._pick(cols, rng), on_face)
			_ftri(b, cc, d, out, DollStumps._pick(cols, rng), on_face)


	func _ftri(a: Vector3, b: Vector3, cc: Vector3, out: Vector3, col: Color, on_face: int) -> void :
		if ( not _skin.is_empty() or not vol.is_empty()) and DollStumps._over_hole(_skin, vol, on_face, a, b, cc):
			return
		DollStumps._facet(_buf, a, b, cc, out, col.srgb_to_linear())
