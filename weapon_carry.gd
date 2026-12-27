





















class_name WeaponCarry
extends RefCounted

const SLOTS =  {
	"back": {
		"part": "chestU", 
		"draw_time": 0.85, 
		"holster_time": 0.7, 
		"reach": 0.28, 
		"support": 0.62, 


		"hand_via": Vector3(0.36, -0.1, 0.06), 




		"press": Vector3(0.0, 0.0, -1.0), 
		"flat_top": Vector3(0.0, 0.0, 1.0), 
		"against": ["chestU", "chestL", "waist"], 




		"sling_centre": Vector3(0.1, -0.2, 0.23), 
		"keys": [




			{"u": 0.0, "grip": Vector3(0.12, 0.04, 0.23), "muzzle": Vector3(-0.57, -0.82, 0.0), 
				"top": Vector3(0.82, -0.57, 0.0), "pole": Vector3(0.6, 0.6, -0.5)}, 

			{"u": 0.35, "grip": Vector3(0.3, 0.22, 0.2), "muzzle": Vector3(0.0, -1.0, 0.0), 
				"top": Vector3(1.0, 0.0, 0.0), "pole": Vector3(0.7, 0.4, -0.6)}, 

			{"u": 0.65, "grip": Vector3(0.34, 0.06, -0.08), "muzzle": Vector3(0.333, -0.667, -0.667), 
				"top": Vector3(0.667, 0.667, -0.333), "pole": Vector3(0.8, -0.5, 0.3)}, 
		], 
	}, 
	"hip": {
		"part": "pelvis", 
		"draw_time": 0.55, 
		"holster_time": 0.5, 
		"reach": 0.22, 
		"support": 0.55, 
		"hand_via": Vector3(0.3, 0.0, 0.1), 
		"press": Vector3(-1.0, 0.0, 0.0), 
		"against": ["pelvis", "thighR"], 
		"keys": [


			{"u": 0.0, "grip": Vector3(0.28, 0.05, 0.05), "muzzle": Vector3(0.0, -1.0, 0.0), 
				"top": Vector3(0.0, 0.0, -1.0), "pole": Vector3(0.6, -0.4, 0.7)}, 

			{"u": 0.35, "grip": Vector3(0.29, 0.24, 0.04), "muzzle": Vector3(0.0, -1.0, 0.0), 
				"top": Vector3(0.0, 0.0, -1.0), "pole": Vector3(0.7, -0.2, 0.7)}, 

			{"u": 0.65, "grip": Vector3(0.24, 0.4, -0.14), "muzzle": Vector3(0.1, -0.5, -0.86), 
				"top": Vector3(0.0, 0.86, -0.5), "pole": Vector3(0.8, -0.3, 0.5)}, 
		], 
	}, 
}


const TO_FP =  Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))

var slot: Dictionary
var part: String
var draw_time: float
var holster_time: float
var reach: float
var support: float

var _grip_r: Transform3D


var _align =  Basis.IDENTITY
var _centre =  Vector3.ZERO
var _hang_by_centre =  false

var _hand: Transform3D

var _keys: Array[Dictionary] = []
static var _snap_cache =  {}
var _flat =  false
var hand_off =  Callable()
var _off =  Transform3D.IDENTITY
var _off_on =  false
var _off_k =  0.0




static func slot_for(weapon_id: String) -> String:
	if weapon_id == Loadout.FISTS:
		return ""
	if Loadout.PRIMARY.has(weapon_id):
		return "back"
	if Loadout.SECONDARY.has(weapon_id):
		return "hip"
	return ""







static func align_from(length: Vector3, top: Vector3) -> Basis:
	var l =  length.normalized()
	var t =  top - l * top.dot(l)
	if l.length_squared() < 0.5 or t.length_squared() < 1e-08:
		return Basis.IDENTITY
	t = t.normalized()
	return Basis(t.cross( - l), t, - l).transposed()




func _init(slot_name: String, grip_r: Transform3D, hand: Transform3D = Transform3D.IDENTITY) -> void :
	slot = SLOTS[slot_name]
	part = slot.part
	draw_time = slot.draw_time
	holster_time = slot.holster_time
	reach = slot.reach
	support = slot.support
	_grip_r = grip_r
	_hand = hand
	_rebuild_keys()















func fit_long_weapon(length: Vector3, top: Vector3, centre: Vector3) -> void :
	_align = align_from(length, top)
	_centre = centre
	_hang_by_centre = slot.has("sling_centre")
	_keys.clear()
	_rebuild_keys()


func _rebuild_keys() -> void :
	for key: Dictionary in slot["keys"]:
		var z =  - (key.muzzle as Vector3).normalized()
		var top: Vector3 = key.top
		var y =  (top - z * top.dot(z)).normalized()
		var gun =  Basis(y.cross(z), y, z) * _align
		var at: Vector3 = key.grip
		if _hang_by_centre and _keys.is_empty():


			at = (slot.sling_centre as Vector3) + gun * (_grip_r.origin - _centre)
		_keys.append({"u": float(key.u), "grip": Transform3D(gun * _grip_r.basis, at), 
			"pole": (key.pole as Vector3).normalized()})



func frame(avatar: PlayerAvatar) -> Transform3D:
	var mi =  avatar.part(part)
	if mi == null:
		return avatar.global_transform
	var g =  mi.global_transform
	return Transform3D(g.basis.orthonormalized() * TO_FP, g.origin)


func handed() -> bool:
	return hand_off.is_valid() or _off_on


func mount(part_frame: Transform3D) -> Transform3D:
	if hand_off.is_valid():
		return hand_off.call()
	_off_on = false
	return body_mount(part_frame)



func body_mount(part_frame: Transform3D) -> Transform3D:
	return part_frame * _keys[0].grip * _grip_r.affine_inverse()



const SNAP_RANGE =  0.3
const OFF_POLE =  Vector3(0.6, -0.75, 0.28)
const OFF_VIA =  Vector3(0.06, -0.02, -0.03)



const SNAP_STEPS =  120



const PRUNE_SLACK =  1e-05
const BROAD =  1.3



















func snap_to_body(gun: Node3D, avatar: PlayerAvatar) -> bool:
	var host =  avatar.part(part)
	if host == null:
		return false
	var key =  _snap_key(gun, avatar)
	if _snap_cache.has(key):
		var cached: Array = _snap_cache[key]
		if bool(cached[1]):
			_lay_flat()
		var g0: Transform3D = _keys[0].grip
		g0.origin += (slot.press as Vector3).normalized() * float(cached[0])
		_keys[0]["grip"] = g0
		return true



	var seen =  {}
	for mi: MeshInstance3D in CarryRig.meshes(gun):
		if mi.mesh == null:
			continue
		for v in mi.global_transform * mi.mesh.get_faces():
			seen[v] = true
	var world =  PackedVector3Array(seen.keys())
	if world.is_empty():
		return false
	var flat =  _broad(gun, world)
	if flat:
		var pf =  frame(avatar)
		var before =  mount(pf)
		_lay_flat()
		world = (mount(pf) * before.affine_inverse()) * world

	var press_fp: Vector3 = slot.press
	var step =  (host.global_transform.basis.orthonormalized() * (TO_FP * press_fp)).normalized()


	var tests: Array[Dictionary] = []
	for part_name: String in slot.against:
		var mi =  avatar.part(part_name)
		if mi == null:
			continue
		var box =  mi.get_aabb()
		if not box.has_volume():
			continue
		var inv =  mi.global_transform.affine_inverse()
		tests.append({"centre": box.get_center(), "half": box.size * 0.5, "points": inv * world, 
			"step": (inv.basis * step).normalized()})
	if tests.is_empty():
		return false

	var t =  _press_distance(tests)
	_snap_cache[key] = [t, flat]
	var g: Transform3D = _keys[0].grip
	g.origin += press_fp.normalized() * t
	_keys[0]["grip"] = g
	return true


func _broad(gun: Node3D, world: PackedVector3Array) -> bool:
	if not slot.has("flat_top") or _hang_by_centre or _align != Basis.IDENTITY:
		return false
	var local =  gun.global_transform.affine_inverse() * world
	var lo =  local[0]
	var hi =  local[0]
	for p in local:
		lo = lo.min(p)
		hi = hi.max(p)
	var size =  hi - lo
	return size.x > size.y * BROAD


func laid_flat() -> bool:
	return _flat


func _lay_flat() -> void :
	_flat = true
	var g: Transform3D = _keys[0].grip
	var z =  (g.basis * _grip_r.basis.inverse()).z.normalized()
	var top: Vector3 = slot.flat_top
	var y =  (top - z * top.dot(z)).normalized()
	_keys[0]["grip"] = Transform3D(Basis(y.cross(z), y, z) * _grip_r.basis, g.origin)


func _snap_key(gun: Node3D, avatar: PlayerAvatar) -> String:
	var id: String = str(gun.name)
	if "def" in gun and gun.def != null:
		id = str(gun.def.id)
	var sig =  ""
	for part_name: String in slot.against:
		var mi =  avatar.part(part_name)
		if mi != null:
			var s =  mi.get_aabb().size
			sig += "%.3f,%.3f,%.3f;" % [s.x, s.y, s.z]
	return "%s|%s|%s" % [id, part, sig]






func _press_distance(tests: Array[Dictionary]) -> float:
	var lo =  - SNAP_RANGE
	var hi =  SNAP_RANGE


	var pts: Array[PackedVector3Array] = []
	for test in tests:
		pts.append(test.points)
	var at_hi =  _dists(tests, pts, hi)
	if _least(at_hi) <= 0.0:

		var at_lo =  _dists(tests, pts, lo)
		if _least(at_lo) < 0.0:
			return lo
		for _i in range(32):
			_prune(pts, at_lo, at_hi, hi - lo)
			var mid =  (lo + hi) * 0.5
			var at_mid =  _dists(tests, pts, mid)
			if _least(at_mid) > 0.0:
				lo = mid
				at_lo = at_mid
			else:
				hi = mid
				at_hi = at_mid
		return (lo + hi) * 0.5


	var best =  lo
	var best_gap =  INF
	for i in range(SNAP_STEPS + 1):
		var at =  lerpf(lo, hi, float(i) / float(SNAP_STEPS))
		var g =  _least(_dists(tests, pts, at))
		if g < best_gap:
			best_gap = g
			best = at
	return best





static func _dists(tests: Array[Dictionary], pts: Array[PackedVector3Array], t: float) -> Array[PackedFloat64Array]:
	var out: Array[PackedFloat64Array] = []
	for k in tests.size():
		var centre: Vector3 = tests[k].centre
		var half: Vector3 = tests[k].half
		var shift: Vector3 = (tests[k].step as Vector3) * t
		var ds =  PackedFloat64Array()
		ds.resize(pts[k].size())
		var i =  0
		for p in pts[k]:
			var d =  (p + shift - centre).abs() - half
			var outside =  Vector3(maxf(d.x, 0.0), maxf(d.y, 0.0), maxf(d.z, 0.0)).length()
			ds[i] = outside + minf(maxf(d.x, maxf(d.y, d.z)), 0.0)
			i += 1
		out.append(ds)
	return out



static func _least(dists: Array[PackedFloat64Array]) -> float:
	var best =  INF
	for ds in dists:
		for d in ds:
			best = minf(best, d)
	return best













static func _prune(pts: Array[PackedVector3Array], at_lo: Array[PackedFloat64Array], 
		at_hi: Array[PackedFloat64Array], width: float) -> void :
	var ceiling =  INF
	for k in pts.size():
		var a =  at_lo[k]
		var b =  at_hi[k]
		for i in a.size():
			ceiling = minf(ceiling, maxf(a[i], b[i]))
	var limit =  ceiling + PRUNE_SLACK
	for k in pts.size():
		var p =  pts[k]
		var a =  at_lo[k]
		var b =  at_hi[k]
		var keep =  PackedVector3Array()
		var keep_a =  PackedFloat64Array()
		var keep_b =  PackedFloat64Array()
		for i in a.size():
			if (a[i] + b[i] - width) * 0.5 <= limit:
				keep.append(p[i])
				keep_a.append(a[i])
				keep_b.append(b[i])
		pts[k] = keep
		at_lo[k] = keep_a
		at_hi[k] = keep_b






func pose(k: float, part_frame: Transform3D, hold: Transform3D, ik: SkeletonModifier3D, two_handed: bool) -> Transform3D:
	var inv =  part_frame.affine_inverse()
	var u =  smoothstep(0.0, 1.0, clampf((k - reach) / (1.0 - reach), 0.0, 1.0))
	var end =  {"u": 1.0, "grip": inv * (hold * _grip_r), "pole": (inv.basis * ik.pole_dirs[0]).normalized()}
	if hand_off.is_valid() and (k < reach or not _off_on):
		_off = inv * (hand_off.call() as Transform3D)
		_off_on = true
	elif _off_on and not hand_off.is_valid() and k < _off_k - 0.0001:
		_off_on = false
	_off_k = k
	var first: Dictionary = {"u": 0.0, "grip": _off * _grip_r, "pole": OFF_POLE} if _off_on else {}
	var along =  _along(u, end, first)
	var grip: Transform3D = along[0]
	var pole: Vector3 = along[1]
	var gun =  part_frame * grip * _grip_r.affine_inverse()


	var hand_r =  grip * _hand
	if k < reach:
		var s =  smoothstep(0.0, 1.0, k / reach)
		var from: Transform3D = inv * ik.animated_socket(0)
		var to: Transform3D = (first.grip if _off_on else _keys[0].grip) * _hand

		var via: Vector3 = slot.hand_via
		if _off_on:
			via = (from.origin + to.origin) * 0.5 + OFF_VIA
		var ctrl =  2.0 * via - 0.5 * (from.origin + to.origin)
		var p =  from.origin * (1.0 - s) * (1.0 - s) + ctrl * 2.0 * (1.0 - s) * s + to.origin * s * s
		hand_r = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), s)), p)
		pole = (inv.basis * ik.animated_pole(0)).normalized().slerp(OFF_POLE if _off_on else (_keys[0].pole as Vector3), s)
	ik.hand_sockets[0] = part_frame * hand_r
	ik.pole_dirs[0] = part_frame.basis * pole
	ik.arm_weights[0] = smoothstep(0.0, 0.4, k / reach)



	if two_handed:
		ik.hand_sockets[1] = gun * (hold.affine_inverse() * ik.hand_sockets[1])
	ik.arm_weights[1] = smoothstep(support, 1.0, k)

	ik.twist_weight = u if two_handed else 0.0
	return gun




func _along(u: float, end: Dictionary, first =  {}) -> Array:
	var knots: Array = _keys.duplicate() if first.is_empty() else [first]
	knots.append(end)
	var i =  0
	while i < knots.size() - 2 and u > float(knots[i + 1].u):
		i += 1
	var a: Dictionary = knots[i]
	var b: Dictionary = knots[i + 1]
	var ua: float = a.u
	var span: float = float(b.u) - ua
	var w =  clampf((u - ua) / span, 0.0, 1.0) if span > 0.0 else 1.0
	var ga: Transform3D = a.grip
	var gb: Transform3D = b.grip
	var qa =  ga.basis.get_rotation_quaternion()
	var qb =  gb.basis.get_rotation_quaternion()
	if qa.dot(qb) < 0.0:
		qb = - qb

	var pre_p: Vector3
	var pre_q: Quaternion
	var pre_t: float
	if i > 0:
		var g: Transform3D = knots[i - 1].grip
		pre_p = g.origin
		pre_q = g.basis.get_rotation_quaternion()
		pre_t = float(knots[i - 1].u) - ua
	else:
		pre_p = ga.origin * 2.0 - gb.origin
		pre_q = qa * (qb.inverse() * qa)
		pre_t = - span
	if pre_q.dot(qa) < 0.0:
		pre_q = - pre_q
	var post_p: Vector3
	var post_q: Quaternion
	var post_t: float
	if i + 2 < knots.size():
		var g: Transform3D = knots[i + 2].grip
		post_p = g.origin
		post_q = g.basis.get_rotation_quaternion()
		post_t = float(knots[i + 2].u) - ua
	else:
		post_p = gb.origin * 2.0 - ga.origin
		post_q = qb * (qa.inverse() * qb)
		post_t = span * 2.0
	if post_q.dot(qb) < 0.0:
		post_q = - post_q
	var p =  ga.origin.cubic_interpolate_in_time(gb.origin, pre_p, post_p, w, span, pre_t, post_t)
	var q =  qa.spherical_cubic_interpolate_in_time(qb, pre_q, post_q, w, span, pre_t, post_t)
	var pole =  (a.pole as Vector3).lerp(b.pole, w).normalized()
	return [Transform3D(Basis(q.normalized()), p), pole]
