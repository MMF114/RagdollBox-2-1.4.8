class_name ZombieLook
extends RefCounted

const PARTS =  ["pelvis", "waist", "chestL", "chestU", "neck", "head", "uarmL", "farmL", "handL", 
	"uarmR", "farmR", "handR", "thighL", "shinL", "footL", "thighR", "shinR", "footR"]

const BARE =  9.0
const SLEEVE_TEAR =  [0.25, 0.4, 0.55]
const SHORT_TEAR =  [0.1, 0.2, 0.3]
const LEG_TEAR =  [0.2, 0.35, 0.5]
const HEM_TEAR =  [0.3, 0.5, 0.7]
const TEAR_AMP =  Vector2(0.012, 0.02)
const HEM_AMP =  Vector2(0.02, 0.03)
const HOLES =  [Vector2i(2, 4), Vector2i(3, 6), Vector2i(5, 9)]
const HOLE_R =  Vector2(0.03, 0.07)
const HOLE_MIN_R =  0.014
const SORES =  [Vector2i(1, 2), Vector2i(3, 5), Vector2i(5, 8)]
const SORE_R =  [Vector2(0.015, 0.04), Vector2(0.02, 0.05), Vector2(0.03, 0.07)]
const SORE_UNDER_HOLE =  0.3
const SORE_UNDER_K =  Vector2(0.6, 0.9)
const DROOL =  [0.5, 0.7, 0.85]
const BALD =  [0.0, 0.1, 0.3]
const MAX_PER_PART =  3
const SHORT_HEM =  0.0
const SHORTS_HEM =  -0.095
const NECKLINE =  0.07
const FAT_BARE =  0.05

const HOLE_W =  {"chestU": 3.0, "chestL": 3.0, "waist": 2.0, "pelvis": 1.5, "thighL": 2.0, "thighR": 2.0, 
	"shinL": 1.5, "shinR": 1.5, "uarmL": 1.0, "uarmR": 1.0, "farmL": 1.0, "farmR": 1.0}
const TORSO =  ["pelvis", "waist", "chestL", "chestU"]

static var _cache =  {}


static func stage_of(a: Dictionary) -> int:
	return clampi(int(a.get("zombie", 0)), 0, Appearance.ZOMBIE_STAGES)


static func expand(a: Dictionary) -> Dictionary:
	var s =  stage_of(a)
	if s == 0:
		return {}
	var key =  [s, int(a.get("zseed", 0)), str(a.get("top_sleeve", "short")), bool(a.get("pants_long", true))]
	if _cache.has(key):
		return _cache[key]
	if _cache.size() > 256:
		_cache.clear()
	var rng =  RandomNumberGenerator.new()
	rng.seed = int(a.get("zseed", 0))
	var out =  {}
	for pn in PARTS:
		out[pn] = {"a": Vector4(float(s), rng.randf(), 0.0, 0.0), "tear": Vector4.ZERO, "holes": [], "sores": []}
	_tears(out, s, key[2], key[3], rng)
	_holes(out, s, key[2], key[3], rng)
	_sores(out, s, key[2], key[3], rng)
	_blood(out, s, rng)
	_cache[key] = out
	return out


static func half(pn: String) -> Vector3:
	return (DollGeometry.PARTS[pn].size as Vector3) * 0.5


static func bare_part(a: Dictionary, pn: String) -> bool:
	var z =  expand(a)
	if not z.has(pn):
		return false
	var t: Vector4 = z[pn].tear
	return t.z > 0.5 and t.x >= half(pn).y - FAT_BARE


static func _tears(out: Dictionary, s: int, sleeve: String, long_pants: bool, rng: RandomNumberGenerator) -> void :
	var i =  s - 1
	if sleeve == "long" and rng.randf() < SLEEVE_TEAR[i]:
		var side =  "L" if rng.randf() < 0.5 else "R"
		if rng.randf() < 0.5:
			_tear(out, "farm" + side, rng.randf_range(-0.09, 0.09), TEAR_AMP, rng)
		else:
			_tear(out, "uarm" + side, rng.randf_range(-0.1, 0.06), TEAR_AMP, rng)
			_strip(out, "farm" + side)
	elif sleeve == "short" and rng.randf() < SHORT_TEAR[i]:
		var side =  "L" if rng.randf() < 0.5 else "R"
		var pn =  "uarm" + side
		_tear(out, pn, half(pn).y - rng.randf_range(0.02, 0.035), Vector2(0.008, 0.012), rng)
	if long_pants and rng.randf() < LEG_TEAR[i]:
		var side =  "L" if rng.randf() < 0.5 else "R"
		if rng.randf() < 0.6:
			_tear(out, "shin" + side, rng.randf_range(0.0, 0.13), TEAR_AMP, rng)
		else:
			_tear(out, "thigh" + side, rng.randf_range(-0.15, -0.06), TEAR_AMP, rng)
			_strip(out, "shin" + side)
	if rng.randf() < HEM_TEAR[i]:
		_tear(out, "waist", rng.randf_range(-0.07, -0.03), HEM_AMP, rng)


static func _tear(out: Dictionary, pn: String, cut: float, amp: Vector2, rng: RandomNumberGenerator) -> void :
	out[pn].tear = Vector4(cut, rng.randf_range(amp.x, amp.y), 1.0, rng.randf())


static func _strip(out: Dictionary, pn: String) -> void :
	out[pn].tear = Vector4(BARE, 0.0, 1.0, 0.0)


static func _cloth_span(out: Dictionary, pn: String, sleeve: String, long_pants: bool) -> Vector2:
	var h =  half(pn)
	var lo =  - h.y
	var hi =  h.y
	match pn:
		"uarmL", "uarmR":
			if sleeve == "vest":
				return Vector2.ZERO
			if sleeve == "short":
				lo = SHORT_HEM
		"farmL", "farmR":
			if sleeve != "long":
				return Vector2.ZERO
		"thighL", "thighR":
			if not long_pants:
				lo = SHORTS_HEM
		"shinL", "shinR":
			if not long_pants:
				return Vector2.ZERO
		"chestU":
			hi = h.y - NECKLINE
		"pelvis":
			hi = h.y - 0.035
	var t: Vector4 = out[pn].tear
	if t.z > 0.5:
		lo = maxf(lo, t.x + t.y)
	return Vector2(lo, hi) if hi > lo else Vector2.ZERO


static func _bare_span(out: Dictionary, pn: String, sleeve: String, long_pants: bool) -> Vector2:
	var h =  half(pn)
	match pn:
		"head", "neck", "handL", "handR":
			return Vector2( - h.y, h.y)
		"uarmL", "uarmR":
			if sleeve == "vest":
				return Vector2( - h.y, h.y)
			if sleeve == "short":
				return _below_tear(out, pn, Vector2( - h.y, SHORT_HEM - 0.01))
		"farmL", "farmR":
			if sleeve != "long":
				return Vector2( - h.y, h.y)
		"thighL", "thighR":
			if not long_pants:
				return _below_tear(out, pn, Vector2( - h.y, SHORTS_HEM - 0.01))
		"shinL", "shinR":
			if not long_pants:
				return Vector2( - h.y, h.y)
	return _below_tear(out, pn, Vector2.ZERO)


static func _below_tear(out: Dictionary, pn: String, base: Vector2) -> Vector2:
	var t: Vector4 = out[pn].tear
	var h =  half(pn)
	if t.z > 0.5:
		var top =  minf(t.x - t.y, h.y)
		base = Vector2( - h.y, maxf(top, base.y))
	return base if base.y > base.x else Vector2.ZERO


static func _pick(rng: RandomNumberGenerator, weights: Dictionary) -> String:
	var names: Array = weights.keys()
	var w =  PackedFloat32Array()
	for n in names:
		w.append(float(weights[n]))
	return names[rng.rand_weighted(w)]


static func _side_face(rng: RandomNumberGenerator, pn: String) -> Vector2i:
	if pn in TORSO:
		var r =  rng.randf()
		if r < 0.4:
			return Vector2i(2, 1)
		if r < 0.8:
			return Vector2i(2, -1)
		return Vector2i(0, 1 if rng.randf() < 0.5 else -1)
	return Vector2i(0 if rng.randf() < 0.5 else 2, 1 if rng.randf() < 0.5 else -1)


static func _spot(rng: RandomNumberGenerator, pn: String, face: Vector2i, span: Vector2, r_range: Vector2) -> Vector4:
	var h =  half(pn)
	var across =  h.z if face.x == 0 else h.x
	var room =  minf(across, (span.y - span.x) * 0.5)
	var r =  minf(rng.randf_range(r_range.x, r_range.y), room * 0.9)
	if r < HOLE_MIN_R:
		return Vector4.ZERO
	var c =  Vector3.ZERO
	c.y = rng.randf_range(span.x + r * 0.6, span.y - r * 0.6)
	var u =  rng.randf_range( - across + r * 0.5, across - r * 0.5)
	if face.x == 0:
		c.x = h.x * face.y
		c.z = u
	else:
		c.z = h.z * face.y
		c.x = u
	return Vector4(c.x, c.y, c.z, float(face.x) + r)


static func _holes(out: Dictionary, s: int, sleeve: String, long_pants: bool, rng: RandomNumberGenerator) -> void :
	var span =  {}
	var weights =  {}
	for pn in HOLE_W:
		var sp =  _cloth_span(out, pn, sleeve, long_pants)
		if sp != Vector2.ZERO:
			span[pn] = sp
			weights[pn] = HOLE_W[pn]
	var n =  rng.randi_range(HOLES[s - 1].x, HOLES[s - 1].y)
	for _i in n:
		if weights.is_empty():
			return
		var pn =  _pick(rng, weights)
		var spot =  _spot(rng, pn, _side_face(rng, pn), span[pn], HOLE_R)
		if spot == Vector4.ZERO:
			continue
		var list: Array = out[pn].holes
		list.append(spot)
		if list.size() >= MAX_PER_PART:
			weights.erase(pn)


static func _sores(out: Dictionary, s: int, sleeve: String, long_pants: bool, rng: RandomNumberGenerator) -> void :
	for pn in PARTS:
		for hole in out[pn].holes:
			if rng.randf() < SORE_UNDER_HOLE and (out[pn].sores as Array).size() < MAX_PER_PART:
				var h: Vector4 = hole
				var r =  fmod(h.w, 1.0) * rng.randf_range(SORE_UNDER_K.x, SORE_UNDER_K.y)
				out[pn].sores.append(Vector4(h.x, h.y, h.z, floorf(h.w) + r))
	var span =  {}
	var weights =  {}
	for pn in PARTS:
		if pn.begins_with("foot"):
			continue
		var sp =  _bare_span(out, pn, sleeve, long_pants)
		if sp == Vector2.ZERO:
			continue
		span[pn] = sp
		var w =  1.0
		if pn == "head":
			w = 2.0 if s >= 2 else 1.0
		elif pn.begins_with("farm") or pn.begins_with("shin"):
			w = 2.0
		elif pn.begins_with("uarm") or pn.begins_with("thigh"):
			w = 1.5
		weights[pn] = w
	var n =  rng.randi_range(SORES[s - 1].x, SORES[s - 1].y)
	for _i in n:
		if weights.is_empty():
			return
		var pn =  _pick(rng, weights)
		var spot =  Vector4.ZERO
		if pn == "head":
			spot = _head_spot(rng, s)
		else:
			spot = _spot(rng, pn, _side_face(rng, pn), span[pn], SORE_R[s - 1])
		if spot == Vector4.ZERO:
			continue
		var list: Array = out[pn].sores
		list.append(spot)
		if list.size() >= MAX_PER_PART:
			weights.erase(pn)


static func _head_spot(rng: RandomNumberGenerator, s: int) -> Vector4:
	var h =  half("head")
	var r_range: Vector2 = SORE_R[s - 1]
	var r =  rng.randf_range(r_range.x, minf(r_range.y, 0.05))
	var pick =  rng.randi_range(0, 4 if s >= 2 else 3)
	match pick:
		0, 1:
			var sx =  1.0 if pick == 0 else -1.0
			return Vector4(h.x * sx, rng.randf_range(-0.09, 0.07), rng.randf_range(-0.09, 0.09), 0.0 + r)
		2:
			return Vector4(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.09, 0.07), - h.z, 2.0 + r)
		3:
			return Vector4(rng.randf_range(-0.08, 0.08), h.y, rng.randf_range(-0.08, 0.08), 1.0 + minf(r, 0.04))
	var sx =  1.0 if rng.randf() < 0.5 else -1.0
	return Vector4(sx * rng.randf_range(0.085, 0.105), rng.randf_range(-0.1, -0.04), h.z, 2.0 + minf(r, 0.026))


static func _blood(out: Dictionary, s: int, rng: RandomNumberGenerator) -> void :
	var drool: bool = rng.randf() < DROOL[s - 1]
	var bs =  rng.randf() * 0.99
	for pn in ["head", "neck", "chestU"]:
		var v: Vector4 = out[pn].a
		if drool:
			v.z = 2.0 + bs
		elif pn == "head":
			v.z = 1.0 + bs
		out[pn].a = v
	var hv: Vector4 = out["head"].a
	hv.w = BALD[s - 1]
	out["head"].a = hv
