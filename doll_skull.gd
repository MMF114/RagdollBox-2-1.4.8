class_name DollSkull
extends RefCounted

enum {NONE, CORTEX, WHITE, FISSURE, TABLE, DIPLOE, EYE, ORBIT}

const DATA =  "res://resources/anatomy/head_organs.res"
const SKULL_T =  0.014
const SCALP =  0.006
const CORTEX_T =  0.008
const ORBIT_T =  0.008
const ORBIT_FRONT =  0.1
const FISSURE_GAP =  0.0075
const BRAIN_SCALE =  0.75
const HEAD =  8
const FAR =  1e+30

static var _packed =  PackedFloat32Array()


static func pack() -> PackedFloat32Array:
	if not _packed.is_empty():
		return _packed
	var res =  load(DATA) as DollBonesData if ResourceLoader.exists(DATA) else null
	if res == null:
		return _packed
	var parts: Dictionary = res.parts
	var brain: Array = []
	var mid: Vector3 = (parts.get("brain_box", AABB()) as AABB).get_center()
	for planes: PackedFloat32Array in parts.get("brain", []):
		var scaled =  planes.duplicate()
		for k in range(3, scaled.size(), 4):
			var nc =  Vector3(scaled[k], scaled[k + 1], scaled[k + 2]).dot(mid)
			scaled[k + 3] = nc + BRAIN_SCALE * (scaled[k + 3] - nc)
		brain.append(scaled)
	var eyes: Array = []
	var front =  - FAR
	for key in ["eye_l", "eye_r"]:
		var box: AABB = parts.get(key + "_box", AABB())
		var want =  Vector3(DollFace.EYE_ORIGIN.x * signf(box.get_center().x), DollFace.EYE_ORIGIN.y, box.get_center().z)
		var shift =  want - box.get_center()
		front = maxf(front, want.z + box.size.z * 0.5 * ORBIT_FRONT)
		for planes: PackedFloat32Array in parts.get(key, []):
			var moved =  planes.duplicate()
			for k in range(3, moved.size(), 4):
				moved[k + 3] += Vector3(moved[k], moved[k + 1], moved[k + 2]).dot(shift)
			eyes.append(moved)
	var o =  PackedFloat32Array([SKULL_T, SCALP, CORTEX_T, ORBIT_T, front, FISSURE_GAP, float(brain.size()), float(eyes.size())])
	for planes: PackedFloat32Array in brain + eyes:
		o.append(float((planes.size() - 3) >> 2))
		o.append_array(planes)
	_packed = o
	return _packed


static func layer(o: PackedFloat32Array, v: Vector3, depth: float) -> int:
	var i =  HEAD
	var sd1 =  FAR
	var sd2 =  FAR
	var c1 =  0
	for _b in int(o[6]):
		var s =  - FAR
		var n =  int(o[i])
		var c =  i + 1
		i += 4
		for _k in n:
			s = maxf(s, v.x * o[i] + v.y * o[i + 1] + v.z * o[i + 2] - o[i + 3])
			i += 4
		if s < sd1:
			sd2 = sd1
			sd1 = s
			c1 = c
		elif s < sd2:
			sd2 = s
	var se =  FAR
	var inner =  - FAR
	var ce =  0
	for _e in int(o[7]):
		var s =  - FAR
		var n =  int(o[i])
		var c =  i + 1
		i += 4
		for _k in n:
			s = maxf(s, v.x * o[i] + v.y * o[i + 1] + v.z * o[i + 2] - o[i + 3])
			i += 4
		se = minf(se, s)
		if s < 0.0 and s > inner:
			inner = s
			ce = c
	if se < 0.0:
		return EYE | (ce << 4)
	if se < o[3] and v.z < o[4] and depth >= o[1]:
		return ORBIT
	if sd1 < 0.0:
		return (CORTEX if sd1 > - o[2] else WHITE) | (c1 << 4)
	if sd2 < o[5]:
		return FISSURE
	if sd1 < o[0] and depth >= o[1]:
		var t =  sd1 / o[0]
		return DIPLOE if t > 0.3 and t < 0.7 else TABLE
	return NONE


static func in_brain(local: Vector3) -> bool:
	var o =  pack()
	if o.is_empty():
		return false
	var at =  layer(o, local, FAR) & 15
	return at == CORTEX or at == WHITE


static func eye_model(side: float) -> Array:
	var res =  load(DATA) as DollBonesData if ResourceLoader.exists(DATA) else null
	if res == null:
		return []
	for key in ["eye_l", "eye_r"]:
		var box: AABB = res.parts.get(key + "_box", AABB())
		if signf(box.get_center().x) != signf(side):
			continue
		var mid =  box.get_center()
		var tris: PackedVector3Array = res.parts.get(key + "_tris", PackedVector3Array())
		var cols: PackedColorArray = res.parts.get(key + "_cols", PackedColorArray())
		var local =  PackedVector3Array()
		local.resize(tris.size())
		for i in tris.size():
			local[i] = tris[i] - mid
		var at =  Vector3(DollFace.EYE_ORIGIN.x * signf(side), DollFace.EYE_ORIGIN.y, mid.z)
		return [local, cols, at, box.size]
	return []
