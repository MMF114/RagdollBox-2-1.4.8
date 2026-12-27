class_name CarMotion
extends RefCounted

enum Kind{ENTER, EXIT, BAIL, OPEN_OUT, CLOSE_OUT, CLOSE_IN, SHIFT}
enum Door{SHUT, OPEN, GONE}

const DEG =  PI / 180.0
const H_STAND =  0.915
const ANKLE =  0.092
const STANCE =  0.105
const CADENCE =  0.4
const SWING =  0.36
const STRIDE =  0.48
const LIFT =  0.085
const ENTRY_OUT =  0.3
const ENTRY_FWD =  0.1
const ENTRY_FWD_REAR =  -0.1
const ENTRY_YAW =  -20.0
const ENTRY_YAW_REAR =  -8.0
const DOOR_CLEAR =  0.36
const BODY_CLEAR =  0.3
const HEAD_CLEAR =  0.3
const LEG_CLEAR =  0.26
const OPEN_OUT =  0.26
const OPEN_BACK =  0.3
const ARC_CLEAR =  0.2
const EXIT_OUT =  0.16
const EXIT_BACK =  0.45
const S_PULL =  0.3
const S_LEVER =  0.42
const S_FRAME =  0.6
const S_EDGE =  0.94
const LAUNCH =  Vector3(2.8, 0.15, -0.3)
const BAIL_DUCK =  Vector3(8.0, 18.0, 20.0)
const KNEE_UP =  Vector3(0.0, 0.75, 0.66)
const OPEN_K =  0.92
const SEAT_FEET =  ["fo", "fi"]
const FADE_IN =  0.22
const FADE_IN_MOVING =  0.16
const DUCK =  5.0
const DUCK_LEAN =  8.0
const DUCK_DROP =  0.03
const RAIL_LET_GO =  0.84
const RAIL_LET_GO_REAR =  0.56

var kind =  Kind.ENTER
var door_mode: int = Door.SHUT
var T =  0.0
var free_at =  INF
var seat_on_at =  -1.0
var seat_off_at =  -1.0
var fade_in =  0.0
var fade_out =  INF
var launch_at =  INF
var launch_v =  Vector3.ZERO
var in_at =  INF
var out_at =  INF
var mirror =  false
var door =  ""
var drives_door =  false
var end_root =  Transform3D.IDENTITY
var tracks =  {}
var a =  {}

var _inv_seat =  Transform3D.IDENTITY
var _seat_world =  Transform3D.IDENTITY
var _hinge =  Vector3.ZERO
var _open =  0.0
var _side =  -1.0
var _handle =  Vector3.ZERO
var _len =  1.0
var _x_in =  0.0
var _x_out =  0.0
var _top =  0.0
var _belt =  0.0
var _glass_top =  0.4
var _glass_x =  0.0
var _grips: Array = []
var _lap: Array = []
var _seat_name =  ""
var _rear =  false
var _driver =  false
var _car: Vehicle
var _st =  {}
var _att: Array = [[], []]
var _baked =  {}
var _sp =  {}
var _geo_cache =  {}
var _k_static =  1.0
var live_k =  -1.0
var stride_len =  STRIDE
var glide =  false
var glide_v =  Vector2(-1.0, -1.0)


static func seat_frame(car: Vehicle, seat: String) -> Transform3D:
	return car.seat_local(seat) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


func _canon(p_seat: Vector3) -> Vector3:
	return Vector3( - p_seat.x, p_seat.y, p_seat.z) if mirror else p_seat


func _from_car(p_car: Vector3) -> Vector3:
	return _canon(_inv_seat * p_car)


func _dir_from_car(d_car: Vector3) -> Vector3:
	return _canon(_inv_seat.basis * d_car)


static func _hull(car: Vehicle, nm: String) -> PackedVector3Array:
	for h in car.def.hulls():
		if String(h["name"]) == nm:
			return VehicleDef.points(h["points"])
	return PackedVector3Array()


func _setup(car: Vehicle, seat: String) -> void :
	_car = car
	_seat_name = seat
	_rear = VehicleDef.rear_seat(seat)
	_driver = seat == "driver"
	door = car.door_of(seat)
	var p: Dictionary = car.panels[door]
	_side = float(p.side)
	mirror = _side > 0.0
	_inv_seat = seat_frame(car, seat).affine_inverse()
	_hinge = p.hinge
	_open = float(p.open)
	_handle = p.handle
	var dd =  {}
	for d in car.def.doors():
		if String(d["name"]) == door:
			dd = d
	var zmax =  0.0
	var xin =  - INF
	var xout =  - INF
	var ytop =  - INF
	for q in VehicleDef.points(dd.get("points", [])):
		zmax = maxf(zmax, q.z)
		xin = maxf(xin, - _side * q.x)
		xout = maxf(xout, _side * q.x)
		ytop = maxf(ytop, q.y)
	_len = zmax if zmax > 0.1 else 1.0
	var gy =  - INF
	var gpts =  PackedVector3Array()
	for gl in dd.get("glass", []):
		gpts.append_array(VehicleDef.points(gl["points"]))
	for q in gpts:
		gy = maxf(gy, q.y)
	var gx =  0.0
	var gn =  0
	for q in gpts:
		if q.y > gy - 0.06:
			gx += q.x
			gn += 1
	_glass_top = gy if gy > - INF else 0.8
	_glass_x = gx / gn if gn > 0 else 0.0
	_x_in = - _side * xin if xin > - INF else - _side * 0.1
	_x_out = _side * xout if xout > - INF else 0.0
	_top = ytop if ytop > - INF else 0.35
	var tag =  "_l" if _side < 0.0 else "_r"
	var sill =  _hull(car, "sill" + tag)
	var rail =  _hull(car, "roof_rail" + tag)
	var roof_side =  _hull(car, "roof" + tag)
	var floor_h =  _hull(car, "floor_rear" if _rear else "floor_front")
	var fpost =  _hull(car, ("b_post" if _rear else "a_post") + tag)
	var bpost =  _hull(car, ("c_post" if _rear else "b_post") + tag)
	var flow =  _hull(car, ("b_pillar" if _rear else "hinge_post") + tag)
	var blow =  _hull(car, ("quarter" if _rear else "b_pillar") + tag)
	var sx =  []
	var sy =  - INF
	for q in sill:
		sx.append(_from_car(q).x)
		sy = maxf(sy, _from_car(q).y)
	a["sill_in"] = sx.min() if not sx.is_empty() else 0.4
	a["sill_out"] = sx.max() if not sx.is_empty() else 0.55
	a["sill_y"] = sy if sy > - INF else -0.1
	var ry =  INF
	var rx =  - INF
	var rin =  INF
	for q in rail:
		var c =  _from_car(q)
		ry = minf(ry, c.y)
		rx = maxf(rx, c.x)
		rin = minf(rin, c.x)
	a["roof"] = ry if ry < INF else 1.1
	a["rail_x"] = rx if rx > - INF else 0.45
	var hin =  rin if rin < INF else 0.25
	for q in roof_side:
		hin = minf(hin, _from_car(q).x)
	a["head_in"] = hin
	var fy =  - INF
	for q in floor_h:
		fy = maxf(fy, _from_car(q).y)
	a["floor"] = fy if fy > - INF else -0.28
	var wy =  INF
	for q in fpost:
		wy = minf(wy, _from_car(q).y)
	a["win_y"] = wy if wy < INF else 0.65
	a["post_f"] = _post(fpost, true, false)
	a["top_f"] = _post(fpost, true, true)
	a["post_b"] = _post(bpost, false, false)
	a["top_b"] = _post(bpost, false, true)
	var lf =  INF
	for q in flow:
		lf = minf(lf, _from_car(q).z)
	var lb =  - INF
	for q in blow:
		lb = maxf(lb, _from_car(q).z)
	a["low_f"] = lf if lf < INF else 0.7
	a["low_b"] = lb if lb > - INF else -0.35
	a["hinge"] = _from_car(_hinge)
	a["edge"] = _from_car(_hinge + Vector3(0.0, 0.0, _len))
	a["edge_open"] = _from_car(_hinge + Basis(Vector3.UP, _open) * Vector3(0.0, 0.0, _len))
	a["ground"] = _from_car(Vector3.ZERO).y
	a["g"] = float(a.ground)
	_belt = float(a.win_y) - (a.hinge as Vector3).y
	var ez =  ENTRY_FWD_REAR if _rear else ENTRY_FWD
	var upper =  PackedVector2Array()
	var lower =  PackedVector2Array()
	var high =  PackedVector2Array()
	var dxf =  _door_xf(1.0)
	var all_pts =  VehicleDef.points(dd.get("points", []))
	for gl in dd.get("glass", []):
		all_pts.append_array(VehicleDef.points(gl["points"]))
	for q in all_pts:
		var c =  _from_car(dxf * q)
		if c.y > 1.0:
			high.append(Vector2(c.x, c.z))
		elif c.y > 0.3:
			upper.append(Vector2(c.x, c.z))
		else:
			lower.append(Vector2(c.x, c.z))
	var hu =  Geometry2D.convex_hull(upper)
	var hl =  Geometry2D.convex_hull(lower)
	var hh =  Geometry2D.convex_hull(high)
	var stand =  Vector2(float(a.sill_out) + ENTRY_OUT, ez)
	var best =  stand
	var best_m =  - INF
	for i in 24:
		for dx in [0.0, 0.05]:
			var c2 =  Vector2(float(a.sill_out) + ENTRY_OUT + dx, ez - 0.025 * i)
			var m =  minf(minf(_poly_dist(c2, hu) - BODY_CLEAR, _poly_dist(c2, hl) - LEG_CLEAR), _poly_dist(c2, hh) - HEAD_CLEAR)
			if m >= 0.0:
				best = c2
				best_m = m
				break
			if m > best_m:
				best_m = m
				best = c2
		if best_m >= 0.0:
			break
	stand = best
	a["stand"] = Vector3(stand.x, 0.0, stand.y)
	a["exit_end"] = Vector3(stand.x + EXIT_OUT, 0.0, stand.y - EXIT_BACK)
	a["entry_yaw"] = ENTRY_YAW_REAR if _rear else ENTRY_YAW


static func _poly_dist(p: Vector2, hull: PackedVector2Array) -> float:
	if hull.size() < 3:
		return INF
	if Geometry2D.is_point_in_polygon(p, hull):
		return 0.0
	var best =  INF
	for i in hull.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, hull[i], hull[i + 1]).distance_to(p))
	return best


func _post(pts: PackedVector3Array, front: bool, top: bool) -> float:
	if pts.is_empty():
		return 0.5 if front else -0.3
	var ys =  []
	for q in pts:
		ys.append(_from_car(q).y)
	var lo: float = ys.min()
	var hi: float = ys.max()
	var want =  hi if top else lo
	var best =  INF if front else - INF
	for q in pts:
		var c =  _from_car(q)
		if absf(c.y - want) > 0.05:
			continue
		best = minf(best, c.z) if front else maxf(best, c.z)
	return best


static func stand_local(car: Vehicle, seat: String, end =  false) -> Vector3:
	var m =  CarMotion.new()
	m._setup(car, seat)
	var s: Vector3 = m.a.exit_end if end else m.a.stand
	return seat_frame(car, seat) * m._canon(Vector3(s.x, float(m.a.ground), s.z))


static func door_state(car: Vehicle, n: String) -> int:
	if not car.panels.has(n) or car.panel_gone(n):
		return Door.GONE
	return Door.OPEN if car.panel_k(n) >= OPEN_K else Door.SHUT


func _world(p: Vector3) -> Vector3:
	return _seat_world * _canon(p)


func _probe_y(x: float, z: float, from_y: float, down: bool, fallback: float) -> float:
	if _car == null or not _car.is_inside_tree():
		return fallback
	var space =  _car.get_world_3d().direct_space_state
	var a0 =  _world(Vector3(x, from_y, z))
	var a1 =  _world(Vector3(x, from_y + (-1.0 if down else 1.0), z))
	var q =  PhysicsRayQueryParameters3D.create(a0, a1)
	q.collision_mask = _car.collision_layer
	var skip: Array[RID] = []
	for i in 6:
		q.exclude = skip
		var hit =  space.intersect_ray(q)
		if hit.is_empty():
			return fallback
		if hit["collider"] == _car:
			var owner =  _car.shape_owner_get_owner(_car.shape_find_owner(int(hit["shape"]))) as Node
			var nm =  String(owner.name) if owner != null else ""
			if not nm.contains("Door") and not nm.contains("Glass"):
				return _canon(_seat_world.affine_inverse() * (hit["position"] as Vector3)).y
		skip.append(hit["rid"])
	return fallback


func _floor_at(x: float, z: float) -> float:
	return _probe_y(x, z, 0.25, true, float(a.floor))


func _key(nm: String, t: float, v: Variant, hold =  false) -> void :
	if not tracks.has(nm):
		tracks[nm] = []
	(tracks[nm] as Array).append([t, v, hold])
	if t >= float(_st.get("@" + nm, - INF)):
		_st["@" + nm] = t
		_st[nm] = v


func _k(nm: String, t: float, v: Variant, hold =  false) -> void :
	_key(nm, t, v, hold)


func _cur(nm: String, def_v: Variant) -> Variant:
	return _st.get(nm, def_v)


func _hold_all(t: float, names: Array) -> void :
	for nm in names:
		if _st.has(nm):
			_key(nm, t, _st[nm], true)


static func _zero(v: Variant) -> Variant:
	return Vector3.ZERO if v is Vector3 else 0.0


static func _comp(v: Variant, i: int) -> float:
	return (v as Vector3)[i] if v is Vector3 else float(v)


static func _steffen(s0: float, s1: float, h0: float, h1: float) -> float:
	if s0 * s1 <= 0.0:
		return 0.0
	var p =  (s0 * h1 + s1 * h0) / (h0 + h1)
	return (signf(s0) + signf(s1)) * minf(minf(absf(s0), absf(s1)), 0.5 * absf(p))


func _bake() -> void :
	_baked.clear()
	for nm in tracks:
		var raw: Array = tracks[nm]
		var order =  range(raw.size())
		order.sort_custom( func(x, y): return float(raw[x][0]) < float(raw[y][0]) or (float(raw[x][0]) == float(raw[y][0]) and x < y))
		var keys: Array = []
		for idx in order:
			var k: Array = raw[idx]
			if not keys.is_empty() and absf(float(keys[-1][0]) - float(k[0])) < 0.0001:
				keys[-1] = [float(k[0]), k[1], bool(k[2]) or bool(keys[-1][2])]
			else:
				keys.append([float(k[0]), k[1], bool(k[2])])
		var ts =  PackedFloat32Array()
		var vs: Array = []
		var ms: Array = []
		for k in keys:
			ts.append(k[0])
			vs.append(k[1])
		var n =  keys.size()
		for i in n:
			var v: Variant = vs[i]
			if i == 0 or i == n - 1 or bool(keys[i][2]):
				ms.append(_zero(v))
				continue
			var h0 =  ts[i] - ts[i - 1]
			var h1 =  ts[i + 1] - ts[i]
			if h0 <= 1e-05 or h1 <= 1e-05:
				ms.append(_zero(v))
				continue
			if v is Vector3:
				var m =  Vector3.ZERO
				for c in 3:
					m[c] = _steffen((_comp(vs[i], c) - _comp(vs[i - 1], c)) / h0, (_comp(vs[i + 1], c) - _comp(vs[i], c)) / h1, h0, h1)
				ms.append(m)
			else:
				ms.append(_steffen((float(vs[i]) - float(vs[i - 1])) / h0, (float(vs[i + 1]) - float(vs[i])) / h1, h0, h1))
		_baked[nm] = [ts, vs, ms]


func val(nm: String, t: float, def_v: Variant = 0.0) -> Variant:
	var b: Array = _baked.get(nm, [])
	if b.is_empty():
		return def_v
	var ts: PackedFloat32Array = b[0]
	var vs: Array = b[1]
	var ms: Array = b[2]
	var n =  ts.size()
	if n == 1 or t <= ts[0]:
		return vs[0]
	if t >= ts[n - 1]:
		return vs[n - 1]
	var i =  ts.bsearch(t, true) - 1
	i = clampi(i, 0, n - 2)
	var h =  ts[i + 1] - ts[i]
	if h <= 1e-06:
		return vs[i + 1]
	var u =  (t - ts[i]) / h
	var u2 =  u * u
	var u3 =  u2 * u
	return vs[i] * (2.0 * u3 - 3.0 * u2 + 1.0) + ms[i] * (h * (u3 - 2.0 * u2 + u))\
	+ vs[i + 1] * (3.0 * u2 - 2.0 * u3) + ms[i + 1] * (h * (u3 - u2))


func _door_xf(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, smoothstep(0.0, 1.0, clampf(k, 0.0, 1.0)) * _open), _hinge)


func door_point(k: float, local: Vector3) -> Vector3:
	return _from_car(_door_xf(k) * local)


func _door_dir(k: float, local: Vector3) -> Vector3:
	return _dir_from_car(_door_xf(k).basis * local)


func _pt_handle() -> Array:
	return [_handle + Vector3(_side * 0.06, -0.015, 0.0), Vector3(0.0, -0.25, -1.0), Vector3(_side, 0.0, 0.0)]


func _pt_inner(s: float, dy: float) -> Array:
	return [Vector3(_x_in - _side * 0.045, _belt + dy, s * _len), Vector3(0.0, -0.3, -1.0), Vector3( - _side, 0.1, 0.0)]


func _pt_frame() -> Array:
	return [Vector3(_glass_x - _side * 0.1, _glass_top - 0.035, S_FRAME * _len), Vector3(_side * 0.75, -0.6, 0.15), 
		Vector3( - _side * 0.6, 0.75, 0.0)]


func _pt_edge() -> Array:
	return [Vector3(_x_in - _side * 0.035, _belt + 0.16, S_EDGE * _len), Vector3(_side * 0.35, -0.2, 1.0), 
		Vector3( - _side, 0.25, 0.0)]


func _attach(j: int, t0: float, t1: float, pt: Array) -> void :
	(_att[j] as Array).append([t0, t1, pt[0], pt[1], pt[2]])


func _att_at(j: int, t: float) -> Array:
	var best: Array = []
	var best_d =  INF
	for seg in _att[j]:
		var d =  0.0
		if t < float(seg[0]):
			d = float(seg[0]) - t
		elif t > float(seg[1]):
			d = t - float(seg[1])
		if d < best_d:
			best_d = d
			best = seg
	return best


static func socket(fingers: Vector3, back: Vector3) -> Basis:
	var z =  - fingers.normalized()
	var y =  back - z * back.dot(z)
	if y.length_squared() < 1e-06:
		y = Vector3.UP - z * z.y
	y = y.normalized()
	return Basis(y.cross(z), y, z)


func _yaw_dir(deg: float) -> Vector3:
	return Vector3(sin(deg * DEG), 0.0, cos(deg * DEG))


func _lat(deg: float) -> Vector3:
	return Vector3(cos(deg * DEG), 0.0, - sin(deg * DEG))


func _head_est(f: Dictionary) -> Vector3:
	var b =  Basis(Vector3.UP, float(f.yaw)) * Basis(Vector3.RIGHT, float(f.pitch) * 0.5 + float(f.flex) * 0.9)\
	* Basis(Vector3.BACK, float(f.lean) * 0.9)
	return (f.hips as Vector3) + b * Vector3(0.0, 0.78, 0.04)


func frame(t: float) -> Dictionary:
	var k =  float(val("door", t, -1.0))
	var f =  {}
	f.hips = val("hips", t, Vector3.ZERO)
	f.yaw = (float(val("yaw", t)) + float(val("wy", t))) * DEG
	f.pitch = float(val("pitch", t)) * DEG
	f.roll = float(val("roll", t)) * DEG
	f.flex = float(val("flex", t)) * DEG
	f.lean = float(val("lean", t)) * DEG
	f.twist = (float(val("twist", t)) + float(val("wt", t))) * DEG
	var head =  float(val("head", t)) * DEG
	var head_yaw =  float(val("head_yaw", t)) * DEG
	var gw =  clampf(float(val("gz_w", t, 0.0)), 0.0, 1.0)
	if gw > 0.0:
		var hp =  _head_est(f)
		var d: Vector3 = (val("gz", t, Vector3.FORWARD) as Vector3) - hp
		var flat =  Vector2(d.x, d.z).length()
		if flat > 0.05 or absf(d.y) > 0.05:
			var gy =  angle_difference(float(f.yaw) + float(f.twist), atan2(d.x, d.z))
			var gp =  atan2( - d.y, maxf(flat, 0.01))
			head_yaw = lerpf(head_yaw, clampf(gy, -75.0 * DEG, 75.0 * DEG), gw)
			head = lerpf(head, clampf(gp, -35.0 * DEG, 55.0 * DEG), gw)
	f.head = head
	f.head_yaw = head_yaw
	f.head_roll = float(val("head_roll", t)) * DEG
	f.swing = float(val("swing", t))
	var fo: Vector3 = val("fo", t, Vector3.ZERO)
	var fi: Vector3 = val("fi", t, Vector3.ZERO)
	var ko: Vector3 = val("ko", t, Vector3.BACK)
	var ki: Vector3 = val("ki", t, Vector3.BACK)
	var fo_y =  float(val("fo_yaw", t)) * DEG
	var fi_y =  float(val("fi_yaw", t)) * DEG
	var fo_p =  float(val("fo_pitch", t)) * DEG
	var fi_p =  float(val("fi_pitch", t)) * DEG
	var hands: Array = []
	for j in 2:
		var nm =  "ho" if j == 0 else "hi"
		var pos: Vector3 = val(nm, t, Vector3.ZERO)
		var hf: Vector3 = val(nm + "_f", t, Vector3.FORWARD)
		var hb: Vector3 = val(nm + "_b", t, Vector3.UP)
		var dw =  clampf(float(val(nm + "_d", t, 0.0)), 0.0, 1.0)
		if not _baked.has(nm) and not (_att[j] as Array).is_empty():
			dw = 1.0
		if dw > 0.0:
			var seg =  _att_at(j, t)
			if not seg.is_empty():
				var kd =  live_k if live_k >= 0.0 else (k if k >= 0.0 else _k_static)
				pos = pos.lerp(door_point(kd, seg[2]), dw)
				hf = hf.lerp(_door_dir(kd, seg[3]), dw)
				hb = hb.lerp(_door_dir(kd, seg[4]), dw)
		var w =  clampf(float(val(nm + "_w", t, 0.0)), 0.0, 1.0)
		var pole: Vector3 = val("p" + nm.substr(1), t, Vector3(1, -1, 0) if j == 0 else Vector3(-1, -1, 0))
		hands.append([pos, hf, hb, w, pole])
	var sg =  -1.0 if mirror else 1.0
	f.hips = _canon(f.hips)
	f.yaw = float(f.yaw) * sg
	f.roll = float(f.roll) * sg
	f.lean = float(f.lean) * sg
	f.twist = float(f.twist) * sg
	f.head_yaw = float(f.head_yaw) * sg
	f.head_roll = float(f.head_roll) * sg
	f.swing = float(f.swing) * sg
	var feet =  [_canon(fo), _canon(fi)]
	var knees =  [_canon(ko), _canon(ki)]
	var fyaw =  [fo_y * sg, fi_y * sg]
	var fpitch =  [fo_p, fi_p]
	var o =  1 if mirror else 0
	f.foot = [feet[o], feet[1 - o]]
	f.knee = [knees[o], knees[1 - o]]
	f.foot_yaw = [fyaw[o], fyaw[1 - o]]
	f.foot_pitch = [fpitch[o], fpitch[1 - o]]
	var hs: Array = []
	for j in 2:
		var hd: Array = hands[j]
		hs.append([_canon(hd[0]), socket(_canon(hd[1]), _canon(hd[2])), hd[3], _canon(hd[4])])
	var right: Array = hs[0] if mirror else hs[1]
	var left: Array = hs[1] if mirror else hs[0]
	f.hand_pos = [right[0], left[0]]
	f.hand_basis = [right[1], left[1]]
	f.hand_w = [right[2], left[2]]
	f.pole = [right[3], left[3]]
	f.door = k
	return f


static func reframe(f: Dictionary, r: Transform3D) -> Dictionary:
	var z =  r.basis * Vector3.BACK
	var turn =  atan2(z.x, z.z)
	var out =  f.duplicate()
	out.hips = r * (f.hips as Vector3)
	out.yaw = float(f.yaw) + turn
	var feet =  []
	var fy =  []
	var knees =  []
	for k in 2:
		feet.append(r * ((f.foot as Array)[k] as Vector3))
		fy.append(float((f.foot_yaw as Array)[k]) + turn)
		knees.append(r.basis * ((f.knee as Array)[k] as Vector3))
	out.foot = feet
	out.foot_yaw = fy
	out.knee = knees
	var hp =  []
	var hb =  []
	var pl =  []
	for k in 2:
		hp.append(r * ((f.hand_pos as Array)[k] as Vector3))
		hb.append(r.basis * ((f.hand_basis as Array)[k] as Basis))
		pl.append(r.basis * ((f.pole as Array)[k] as Vector3))
	out.hand_pos = hp
	out.hand_basis = hb
	out.pole = pl
	return out


func _socket_of(hand_bone: Transform3D, part: String) -> Array:
	var spec: Dictionary = DollGeometry.PARTS[part]
	var box =  hand_bone * Transform3D(Basis(spec.bone_basis), spec.bone_offset)
	var s =  box * Transform3D(ArmIK.BOX_FROM_SOCKET.inverse(), Vector3.ZERO)
	return [_canon(s.origin), _canon( - s.basis.z), _canon(s.basis.y)]


func _read_seated(av: PlayerAvatar) -> void :
	av.seat_pose.use(_rear)
	var s =  av.seat_pose.sample(av.skeleton)
	var out =  {}
	out.hips = _canon((s.Hips as Transform3D).origin)
	var feet =  []
	var yaws =  []
	var pitches =  []
	for nm in ["LeftFoot", "RightFoot"]:
		var g: Transform3D = s[nm]
		var q: Basis = g.basis * (s[nm + "_rest"] as Basis).inverse()
		var fwd =  _canon(q * Vector3.BACK)
		feet.append(_canon(g.origin))
		yaws.append(atan2(fwd.x, fwd.z) / DEG)
		pitches.append(asin(clampf(fwd.y, -1.0, 1.0)) / DEG)
	var o =  1 if mirror else 0
	var i =  0 if mirror else 1
	out.fo = feet[o]
	out.fi = feet[i]
	out.fo_yaw = yaws[o]
	out.fi_yaw = yaws[i]
	out.fo_pitch = pitches[o]
	out.fi_pitch = pitches[i]
	out.pitch = float(av.seat_pose.pose.pelvis)
	out.flex = float(av.seat_pose.pose.thorax) - float(av.seat_pose.pose.pelvis)
	var lh =  _socket_of(s.LeftHand, "handR")
	var rh =  _socket_of(s.RightHand, "handL")
	_lap = [rh, lh] if mirror else [lh, rh]
	_sp = out
	_grips.clear()
	if _driver:
		var inv =  _seat_world.affine_inverse()
		var gs =  _car.wheel_grips()
		for j in 2:
			var g: Transform3D = inv * gs[1 - j if not mirror else j]
			_grips.append([_canon(g.origin), _canon( - g.basis.z), _canon(g.basis.y)])


func _rest_hand(j: int) -> Array:
	if _driver and _grips.size() == 2:
		return _grips[j]
	return _lap[j]


func _start_standing(av: PlayerAvatar) -> void :
	var inv =  _seat_world.affine_inverse()
	var rel =  inv * av.global_transform
	var fwd =  _canon(rel.basis.z)
	var root =  _canon(rel.origin)
	a["g"] = root.y
	var feet =  []
	var fy =  []
	for nm in ["mixamorig_LeftFoot", "mixamorig_RightFoot"]:
		var i =  av.skeleton.find_bone(nm)
		var gp =  av.skeleton.global_transform * av.skeleton.get_bone_global_pose(i)
		feet.append(_canon(inv * gp.origin))
		var d =  _canon(inv.basis * (gp.basis * Vector3.BACK))
		fy.append(atan2(d.x, d.z) / DEG)
	var o =  1 if mirror else 0
	var yaw =  atan2(fwd.x, fwd.z) / DEG
	var h =  root + Vector3.UP * H_STAND
	for j in 2:
		var f: Vector3 = feet[o if j == 0 else 1 - o]
		f.y = root.y + ANKLE
		_k(SEAT_FEET[j], 0.0, f, true)
		_k(SEAT_FEET[j] + "_yaw", 0.0, yaw, true)
		_k(SEAT_FEET[j] + "_pitch", 0.0, 0.0, true)
	_k("hips", 0.0, h, true)
	_k("yaw", 0.0, yaw, true)
	for nm in ["pitch", "roll", "flex", "lean", "twist", "head", "head_yaw", "head_roll", "swing"]:
		_k(nm, 0.0, 0.0, true)
	for nm in ["ho_w", "hi_w", "ho_d", "hi_d", "gz_w"]:
		_k(nm, 0.0, 0.0, true)
	_k("ko", 0.0, _yaw_dir(yaw), true)
	_k("ki", 0.0, _yaw_dir(yaw), true)


func _start_seated() -> void :
	_k("hips", 0.0, _sp.hips, true)
	_k("yaw", 0.0, 0.0, true)
	_k("pitch", 0.0, _sp.pitch, true)
	_k("flex", 0.0, _sp.flex, true)
	for nm in ["roll", "lean", "twist", "head", "head_yaw", "head_roll", "swing", "ho_d", "hi_d", "gz_w"]:
		_k(nm, 0.0, 0.0, true)
	for j in 2:
		var f: String = SEAT_FEET[j]
		_k(f, 0.0, _sp[f], true)
		_k(f + "_yaw", 0.0, _sp[f + "_yaw"], true)
		_k(f + "_pitch", 0.0, _sp[f + "_pitch"], true)
	_k("ko", 0.0, KNEE_UP, true)
	_k("ki", 0.0, KNEE_UP, true)
	for j in 2:
		_hand_at(j, 0.0, _rest_hand(j), 1.0, true)
	_k("po", 0.0, Vector3(1.0, -1.0, 0.3))
	_k("pi", 0.0, Vector3(-1.0, -1.0, 0.3))


func _hand_at(j: int, t: float, h: Array, w: float, hold =  false) -> void :
	var nm =  "ho" if j == 0 else "hi"
	_k(nm, t, h[0], hold)
	_k(nm + "_f", t, h[1], hold)
	_k(nm + "_b", t, h[2], hold)
	_k(nm + "_w", t, w, hold)


func _hand_pos(j: int, t: float, h: Array, hold =  false) -> void :
	var nm =  "ho" if j == 0 else "hi"
	_k(nm, t, h[0], hold)
	_k(nm + "_f", t, h[1], hold)
	_k(nm + "_b", t, h[2], hold)


func _w(j: int, t: float, w: float, hold =  true) -> void :
	_k(("ho" if j == 0 else "hi") + "_w", t, w, hold)


func _d(j: int, t: float, w: float, hold =  true) -> void :
	_k(("ho" if j == 0 else "hi") + "_d", t, w, hold)


func _gaze(t: float, p: Vector3, w =  1.0) -> void :
	_k("gz", t, p)
	_k("gz_w", t, w)


func _body(t: float, vals: Dictionary, hold =  false) -> void :
	for nm in vals:
		_k(nm, t, vals[nm], hold)


func _stance(h: Vector3, yaw: float, g: float) -> Array:
	var l =  _lat(yaw)
	var base =  Vector3(h.x, g + ANKLE, h.z)
	return [base + l * STANCE - _yaw_dir(yaw) * 0.01, base - l * STANCE + _yaw_dir(yaw) * 0.01]


func _walk(t0: float, to: Vector3, to_yaw: float, pace =  1.0, stop_end =  true, stop_start =  true, free_foot =  -1) -> float:
	var g =  float(a.g)
	var h0: Vector3 = _cur("hips", Vector3.ZERO)
	var y0 =  float(_cur("yaw", 0.0))
	var h1 =  Vector3(to.x, g + H_STAND, to.z)
	var y1 =  y0 + angle_difference(y0 * DEG, to_yaw * DEG) / DEG
	var goal =  _stance(h1, y1, g)
	var feet: Array = [_cur("fo", goal[0]), _cur("fi", goal[1])]
	var fy: Array = [float(_cur("fo_yaw", y0)), float(_cur("fi_yaw", y0))]
	var d =  Vector2(h1.x - h0.x, h1.z - h0.z).length()
	var turn =  y1 - y0
	var far =  maxf((feet[0] as Vector3).distance_to(goal[0]), (feet[1] as Vector3).distance_to(goal[1]))
	_k("hips", t0, h0, stop_start)
	_k("yaw", t0, y0, stop_start)
	for j in 2:
		_k(SEAT_FEET[j], t0, feet[j], true)
		_k(SEAT_FEET[j] + "_yaw", t0, fy[j], true)
		_k(SEAT_FEET[j] + "_pitch", t0, 0.0, true)
	if d < 0.04 and absf(turn) < 8.0 and far < 0.05:
		var te =  t0 + 0.3
		_k("hips", te, h1, true)
		_k("yaw", te, y1, true)
		for j in 2:
			_k(SEAT_FEET[j], te, goal[j], true)
			_k(SEAT_FEET[j] + "_yaw", te, y1, true)
		return te
	var cad =  CADENCE * pace
	var sw =  SWING * pace
	var n =  maxi(1, maxi(ceili(d / stride_len), ceili(absf(turn) / 45.0)))
	var dir =  Vector3(h1.x - h0.x, 0.0, h1.z - h0.z)
	var lat =  dir.dot(_lat(y0))
	var lead =  0
	if d > 0.05 and absf(lat) > 0.45 * d:
		lead = 0 if lat > 0.0 else 1
	elif absf(turn) > 20.0:
		lead = 0 if turn > 0.0 else 1
	elif (feet[1] as Vector3).distance_to(goal[1]) > (feet[0] as Vector3).distance_to(goal[0]):
		lead = 1
	if free_foot >= 0:
		lead = posmod(1 - free_foot - (n - 1), 2)
	var plan: Array = []
	var cur =  [feet[0], feet[1]]
	for s in n:
		var j =  (lead + s) % 2
		var frac =  float(s + 1) / float(n)
		var hy =  lerpf(y0, y1, frac)
		var dest: Vector3 = _stance(h0.lerp(h1, frac), hy, g)[j] if s < n - 1 else goal[j]
		plan.append([j, dest, hy if s < n - 1 else y1])
		cur[j] = dest
	var last_j: int = plan[-1][0]
	var other =  1 - last_j
	if other != free_foot and not (glide and not stop_end) and ((cur[other] as Vector3).distance_to(goal[other]) > 0.03
			or absf(angle_difference(fy[other] * DEG, y1 * DEG)) > 6.0 * DEG):
		plan.append([other, goal[other], y1])
	var steps =  plan.size()
	var t_last =  t0 + (steps - 1) * cad + sw
	var span =  maxf((t_last + (0.14 if stop_end else 0.04) if glide else t_last) - t0, 0.01)
	var vm =  d / span
	var m0 =  (0.0 if stop_start else 1.0) if glide_v.x < 0.0 else clampf(glide_v.x / maxf(vm, 0.01), 0.0, 2.5)
	var m1 =  (0.0 if stop_end else 1.0) if glide_v.y < 0.0 else clampf(glide_v.y / maxf(vm, 0.01), 0.0, 2.5)
	var pos =  [feet[0], feet[1]]
	var pyaw =  [fy[0], fy[1]]
	for s in steps:
		var j: int = plan[s][0]
		var dest: Vector3 = plan[s][1]
		var dy: float = plan[s][2]
		var ts =  t0 + s * cad
		var te =  ts + sw
		var p0: Vector3 = pos[j]
		var step =  Vector2(dest.x - p0.x, dest.z - p0.z).length()
		var nm: String = SEAT_FEET[j]
		var lift =  minf(LIFT, 0.03 + step * 0.16)
		var tilt =  clampf(step / 0.35, 0.0, 1.0)
		_k(nm, ts, p0, true)
		_k(nm, ts + 0.16 * sw, p0 + Vector3.UP * (0.028 * tilt) + (dest - p0) * 0.03)
		_k(nm, ts + 0.52 * sw, p0.lerp(dest, 0.5) + Vector3.UP * lift)
		_k(nm, ts + 0.86 * sw, dest + Vector3.UP * (0.014 * tilt) - (dest - p0) * 0.04)
		_k(nm, te, dest, true)
		_k(nm + "_yaw", ts, pyaw[j], true)
		_k(nm + "_yaw", te, dy, true)
		_k(nm + "_pitch", ts, 0.0, true)
		_k(nm + "_pitch", ts + 0.16 * sw, -12.0 * tilt)
		_k(nm + "_pitch", ts + 0.6 * sw, 4.0 * tilt)
		_k(nm + "_pitch", ts + 0.86 * sw, 8.0 * tilt)
		_k(nm + "_pitch", te, 0.0, true)
		var kn =  "k" + nm.substr(1)
		_k(kn, ts + 0.5 * sw, (_yaw_dir(lerpf(pyaw[j], dy, 0.5)) + Vector3.UP * 0.3).normalized())
		_k(kn, te, _yaw_dir(dy), true)
		var um =  _ease(clampf((ts + 0.5 * sw - t0) / span, 0.0, 1.0), m0, m1)
		var ul =  _ease(clampf((te - t0) / span, 0.0, 1.0), m0, m1)
		var stance_foot: Vector3 = pos[1 - j]
		var hm =  h0.lerp(h1, um)
		var sway =  Vector3(stance_foot.x - hm.x, 0.0, stance_foot.z - hm.z) * 0.2
		var half =  Vector2(dest.x - stance_foot.x, dest.z - stance_foot.z).length() * 0.5
		var dip =  maxf(0.008, (H_STAND - ANKLE - 0.07) - sqrt(maxf(0.0, 0.745 * 0.745 - half * half)))
		_k("hips", ts + 0.5 * sw, hm + sway - Vector3.UP * 0.004)
		_k("hips", te, h0.lerp(h1, ul) - Vector3.UP * dip)
		var osc =  (2.5 if j == 0 else -2.5) * tilt
		_k("yaw", ts + 0.5 * sw, lerpf(y0, y1, um))
		_k("yaw", te, lerpf(y0, y1, ul))
		_k("wy", ts + 0.5 * sw, - osc)
		_k("wy", te, 0.0)
		_k("wt", ts + 0.5 * sw, osc * 0.8)
		_k("wt", te, 0.0)
		_k("swing", ts + 0.5 * sw, (-0.26 if j == 0 else 0.26) * tilt * (1.0 if s < steps - 2 else 0.35))
		_k("swing", te, 0.0)
		pos[j] = dest
		pyaw[j] = dy
	var t_end =  t_last + (0.14 if stop_end else 0.04)
	if free_foot >= 0:
		var fp: Vector3 = pos[free_foot]
		var off =  Vector3(fp.x - (goal[free_foot] as Vector3).x, 0.0, fp.z - (goal[free_foot] as Vector3).z)
		var half =  off.length() * 0.5
		var dip =  maxf(0.0, (H_STAND - ANKLE - 0.07) - sqrt(maxf(0.0, 0.745 * 0.745 - half * half)))
		h1 = h1 + off * 0.4 - Vector3.UP * dip
	_k("hips", t_end, h1, stop_end)
	_k("yaw", t_end, y1, stop_end)
	_k("wy", t_end, 0.0, true)
	_k("wt", t_end, 0.0, true)
	_k("swing", t_end, 0.0, true)
	for j in 2:
		if j == free_foot:
			continue
		_k(SEAT_FEET[j], t_end, goal[j], true)
		_k(SEAT_FEET[j] + "_yaw", t_end, y1, true)
		_k(SEAT_FEET[j] + "_pitch", t_end, 0.0, true)
		_k("k" + SEAT_FEET[j].substr(1), t_end, _yaw_dir(y1), true)
	return t_end


func _level_head(t0: float, t1: float) -> void :
	for e in tracks.get("lean", []):
		var tt =  float(e[0])
		if tt >= t0 - 0.0001 and tt <= t1 + 0.0001:
			_k("head_roll", tt, -0.4 * float(e[1]), tt <= t0 + 0.0001 or tt >= t1 - 0.0001)


func _ease(x: float, m0: float, m1: float) -> float:
	if not glide:
		return smoothstep(0.0, 1.0, x)
	var x2 =  x * x
	var x3 =  x2 * x
	return (x3 - 2.0 * x2 + x) * m0 + (3.0 * x2 - 2.0 * x3) + (x3 - x2) * m1


func _upright(t: float, hold =  true) -> void :
	for nm in ["pitch", "roll", "flex", "lean", "twist", "head", "head_yaw", "head_roll"]:
		_k(nm, t, 0.0, hold)


static func enter(car: Vehicle, seat: String, av: PlayerAvatar) -> CarMotion:
	var m =  CarMotion.new()
	m.kind = Kind.ENTER
	m._setup(car, seat)
	m._seat_world = car.global_transform * seat_frame(car, seat)
	m._read_seated(av)
	m._build_enter(av)
	return m


static func leave(car: Vehicle, seat: String, av: PlayerAvatar, face_yaw: float, end_ok =  true) -> CarMotion:
	var m =  CarMotion.new()
	m.kind = Kind.EXIT
	m._setup(car, seat)
	if not end_ok:
		m.a["exit_end"] = m.a["stand"]
	m._seat_world = car.global_transform * seat_frame(car, seat)
	m._read_seated(av)
	var d =  m._canon(m._seat_world.basis.inverse() * Vector3( - sin(face_yaw), 0.0, - cos(face_yaw)))
	m._build_exit(atan2(d.x, d.z) / DEG)
	return m


static func bail(car: Vehicle, seat: String, av: PlayerAvatar) -> CarMotion:
	var m =  CarMotion.new()
	m.kind = Kind.BAIL
	m._setup(car, seat)
	m._seat_world = car.global_transform * seat_frame(car, seat)
	m._read_seated(av)
	m._build_bail()
	return m


func _geo() -> Dictionary:
	var g =  float(a.g)
	var so =  float(a.sill_out)
	var si =  float(a.sill_in)
	var sy =  float(a.sill_y)
	var hs: Vector3 = _sp.hips
	var e: Vector3 = a.stand
	var ey =  float(a.entry_yaw)
	var eh =  Vector3(e.x, g + H_STAND, e.z)
	var fin =  Vector3(si - 0.085, 0.0, hs.z + (0.22 if _rear else 0.42))
	fin.y = _floor_at(fin.x, fin.z) + ANKLE
	var hc =  hs.y - (0.07 if _rear else 0.05)
	var st =  _stance(eh, ey, g)
	return {
		"g": g, "so": so, "si": si, "sy": sy, "hs": hs, "eh": eh, "ey": ey, "fin": fin, 
		"fo0": st[0], "fi0": st[1], 
		"fin_up": Vector3(so - 0.06, sy + 0.13, e.z + 0.22), 
		"hc": Vector3(e.x + 0.03, hc, e.z - 0.02), 
		"hs1": Vector3(e.x - 0.3, hc, lerpf(e.z - 0.03, hs.z, 0.45 if _rear else 0.0)), 
		"hs2": Vector3(hs.x + 0.26, hs.y + 0.01, hs.z + 0.04), 
		"hl": Vector3(hs.x + 0.09, hs.y + 0.004, hs.z + 0.02), 
		"fo1": Vector3(e.x - 0.06, g + ANKLE, e.z + 0.1), 
		"fo2": Vector3(e.x - 0.1, g + ANKLE, e.z + 0.12), 
		"l1": Vector3(so + 0.12, sy + 0.05, e.z + 0.24), 
		"l2": Vector3(so - 0.08, sy + 0.15, hs.z + (0.16 if _rear else 0.42)), 
		"l3": (_sp.fo as Vector3) + (Vector3(0.1, 0.05, -0.22) if _rear else Vector3(0.12, 0.13, -0.08)), 
		"gr": Vector3(float(a.rail_x) + 0.04, float(a.roof) - 0.075, clampf(e.z - 0.04, float(a.top_b) + 0.1, 
			_gap_front(float(a.roof)) - 0.1)), 
	}


func _gap_front(y: float) -> float:
	var wy =  float(a.win_y)
	var rf =  float(a.roof)
	if y <= wy:
		return float(a.low_f)
	return lerpf(float(a.post_f), float(a.top_f), clampf((y - wy) / maxf(rf - wy, 0.05), 0.0, 1.0))


func _rail_grip() -> Array:
	var p: Vector3 = _geo_cache.gr
	return [p, Vector3(-0.3, 0.95, 0.1), Vector3(0.95, 0.3, 0.0)]



func _build_enter(av: PlayerAvatar) -> void :
	_start_standing(av)
	_geo_cache = _geo()
	var G =  _geo_cache
	door_mode = door_state(_car, door)
	_k_static = _car.panel_k(door)
	drives_door = door_mode == Door.SHUT
	fade_in = FADE_IN + FADE_IN_MOVING * clampf(_car.velocity().length() / Vehicle.ENTER_SPEED_MAX, 0.0, 1.0)
	var t =  0.0
	if door_mode == Door.SHUT:
		t = _open_outside(t, _car.panel_k(door))
	else:
		t = _walk_to_entry(t, true)
	_upright(t, false)
	var t_in =  t
	in_at = t_in + 0.64
	T = _ingress(t_in, door_mode)
	fade_out = T - 0.3
	seat_on_at = fade_out - 0.05
	_bake()


func _open_outside(t0: float, k0: float) -> float:
	var G =  _geo_cache
	var o =  _open_stand(k0)
	var hp =  door_point(k0, _pt_handle()[0])
	var yaw_h =  atan2(hp.x - o.x, hp.z - o.z) / DEG
	var t =  _walk(t0, o, yaw_h - 38.0, 1.0, false)
	var tg =  _open_pull(t, t0, o, k0)
	_gaze(tg + 0.45, G.fin, 1.0)
	return _walk_to_entry(tg + 0.3, false)


func _open_stand(k0: float) -> Vector3:
	var hp =  door_point(k0, _pt_handle()[0])
	var h2 =  Vector2((a.hinge as Vector3).x, (a.hinge as Vector3).z)
	var o2 =  Vector2(hp.x + OPEN_OUT, hp.z - OPEN_BACK)
	var rel =  o2 - h2
	if rel.length() < _len + ARC_CLEAR:
		o2 = h2 + rel.normalized() * (_len + ARC_CLEAR)
	return Vector3(o2.x, 0.0, o2.y)


func _open_pull(t: float, t0: float, o: Vector3, k0: float, j =  0, brace =  true) -> float:
	var hd =  _pt_handle()
	var hp =  door_point(k0, hd[0])
	var g =  float(a.g)
	var oh =  Vector3(o.x, g + H_STAND, o.z)
	var tr =  maxf(t0 + 0.05, t - 0.24)
	var tg =  t + 0.1
	_attach(j, tr, tg + 0.6, hd)
	_d(j, tr, 1.0)
	_w(j, tr, 0.0)
	_w(j, tg, 1.0)
	_gaze(tr - 0.25, hp, 0.0)
	_gaze(tr, hp, 1.0)
	_body(t, {"flex": 6.0, "lean": -2.0, "twist": 5.0, "pitch": 4.0})
	_k("hips", t, oh + Vector3(0.0, -0.06, 0.0))
	_k("hips", tg, oh + Vector3(0.01, -0.09, 0.0))
	_body(tg, {"flex": 13.0, "lean": -4.0, "twist": 8.0, "pitch": 6.0})
	_body(tg + 0.12, {"flex": 2.0, "lean": -6.0, "twist": 12.0, "pitch": 1.0})
	_k("hips", tg + 0.12, oh + Vector3(0.04, -0.07, -0.04))
	_k("po" if j == 0 else "pi", tr, Vector3(1.0, -1.0, 0.1) if j == 0 else Vector3(-0.2, -1.0, 0.0))
	var k1 =  maxf(k0, 0.5)
	_k("door", tg - 0.02, k0, true)
	_k("door", tg + 0.3, k1)
	_k("door", tg + 0.52, minf(1.0, k1 + 0.3))
	_k("door", tg + 0.82, 1.0, true)
	_w(j, tg + 0.34, 1.0)
	_w(j, tg + 0.56, 0.0)
	_d(j, tg + 0.38, 1.0)
	_d(j, tg + 0.52, 0.0)
	_body(tg + 0.28, {"flex": 1.0, "lean": -6.0, "twist": 14.0, "pitch": 0.0})
	_k("hips", tg + 0.28, oh + Vector3(0.06, -0.04, -0.07))
	if brace:
		var lean_on =  [Vector3(float(a.sill_out) + 0.035, float(a.win_y) + 0.02, o.z - 0.1), Vector3(-0.35, -0.5, 0.75), 
			Vector3(0.1, 1.0, 0.1)]
		_hand_pos(1, tr, lean_on, true)
		_w(1, tr, 0.0)
		_w(1, tg, 1.0)
		_w(1, tg + 0.32, 1.0)
		_w(1, tg + 0.62, 0.0)
		_k("pi", tr, Vector3(-0.3, -1.0, -0.6))
	_upright(tg + 0.8, false)
	return tg


func _walk_to_entry(t0: float, rest_start: bool) -> float:
	var G =  _geo_cache
	var eh: Vector3 = G.eh
	var h0: Vector3 = _cur("hips", eh)
	var hg =  Vector2((a.hinge as Vector3).x, (a.hinge as Vector3).z)
	var k =  _k_static if door_mode != Door.SHUT else 1.0
	var tip =  door_point(k, Vector3(0.0, 0.0, _len))
	var eg =  Vector2(tip.x, tip.z)
	var p0 =  Vector2(h0.x, h0.z)
	var p1 =  Vector2(eh.x, eh.z)
	var t =  t0
	if door_mode != Door.GONE and k > 0.2:
		var c =  Geometry2D.get_closest_points_between_segments(p0, p1, hg, eg)
		if (c[0] as Vector2).distance_to(c[1]) < 0.34 and p0.distance_to(p1) > 0.3:
			var along =  (eg - hg).normalized()
			var nrm =  Vector2( - along.y, along.x)
			if nrm.dot(p1 - hg) < 0.0:
				nrm = - nrm
			var wp =  eg + along * 0.22 + nrm * 0.38
			var wyaw =  atan2(p1.x - wp.x, p1.y - wp.y) / DEG
			t = _walk(t, Vector3(wp.x, 0.0, wp.y), wyaw, 1.0, false, rest_start, -1)
			rest_start = false
	return _walk(t, eh, float(G.ey), 1.0, false, rest_start, 1)


func _ingress(t0: float, mode: int) -> float:
	var G =  _geo_cache
	var hs: Vector3 = G.hs
	var eh: Vector3 = G.eh
	var ey =  float(G.ey)
	var fi0: Vector3 = _cur("fi", G.fi0)
	var fo0: Vector3 = _cur("fo", G.fo0)
	var fin: Vector3 = G.fin
	var hc: Vector3 = G.hc
	_k("hips", (t0 + 0.0), _cur("hips", eh))
	_k("hips", (t0 + 0.178), eh + Vector3(0.035, -0.018, 0.01))
	_k("hips", (t0 + 0.312), eh + Vector3(0.04, -0.04, 0.01))
	_k("hips", (t0 + 0.46), eh + Vector3(0.03, -0.09, 0.0))
	_k("hips", (t0 + 0.68), hc)
	_k("hips", (t0 + 0.86), G.hs1)
	_k("hips", (t0 + 1.02), (G.hs2 as Vector3) + Vector3.DOWN * DUCK_DROP)
	_k("hips", (t0 + 1.16), (G.hl as Vector3) + Vector3.DOWN * DUCK_DROP * 0.5)
	_k("hips", (t0 + 1.58), hs, true)
	var yb =  ey
	_k("yaw", (t0 + 0.0), yb)
	_k("yaw", (t0 + 0.312), yb - 2.0)
	_k("yaw", (t0 + 0.46), yb + 2.0)
	_k("yaw", (t0 + 0.68), yb + 6.0)
	_k("yaw", (t0 + 0.86), yb + 6.0)
	_k("yaw", (t0 + 1.02), yb + 8.0)
	_k("yaw", (t0 + 1.16), yb + 11.0)
	_k("yaw", (t0 + 1.58), 0.0, true)
	_k("pitch", (t0 + 0.0), 0.0)
	_k("pitch", (t0 + 0.46), 3.0)
	_k("pitch", (t0 + 0.68), 4.0)
	_k("pitch", (t0 + 0.86), 3.0)
	_k("pitch", (t0 + 1.16), -4.0)
	_k("pitch", (t0 + 1.58), float(_sp.pitch), true)
	var fx =  (22.0 if _rear else 5.0) + DUCK
	_k("flex", (t0 + 0.0), 0.0)
	_k("flex", (t0 + 0.178), 3.0)
	_k("flex", (t0 + 0.46), 7.0)
	_k("flex", (t0 + 0.68), fx)
	_k("flex", (t0 + 0.86), fx)
	_k("flex", (t0 + 1.02), fx - 1.0)
	_k("flex", (t0 + 1.16), 5.0 + DUCK * 0.5)
	_k("flex", (t0 + 1.58), float(_sp.flex), true)
	_k("lean", (t0 + 0.0), 0.0)
	_k("lean", (t0 + 0.178), -2.0)
	_k("lean", (t0 + 0.46), 1.0)
	_k("lean", (t0 + 0.56), 7.0)
	_k("lean", (t0 + 0.68), 22.0)
	_k("lean", (t0 + 0.86), 28.0)
	_k("lean", (t0 + 1.02), 22.0 + DUCK_LEAN)
	_k("lean", (t0 + 1.16), 12.0 + DUCK_LEAN)
	_k("lean", (t0 + 1.36), 3.0 + DUCK_LEAN * 0.5)
	_k("lean", (t0 + 1.58), 0.0, true)
	_level_head(t0 + 0.46, t0 + 1.58)
	_k("twist", (t0 + 0.0), 0.0)
	_k("twist", (t0 + 0.68), -4.0)
	_k("twist", (t0 + 1.02), 0.0)
	_k("twist", (t0 + 1.58), 0.0, true)
	_k("fi", (t0 + 0.0), fi0, true)
	_k("fi", (t0 + 0.178), fi0, true)
	_k("fi", (t0 + 0.267), fi0.lerp(fin, 0.15) + Vector3.UP * 0.15)
	_k("fi", (t0 + 0.356), G.fin_up)
	_k("fi", (t0 + 0.46), fin, true)
	_k("fi", (t0 + 1.14), fin, true)
	_k("fi", (t0 + 1.46), _sp.fi, true)
	_k("fi_yaw", (t0 + 0.0), float(_cur("fi_yaw", ey)), true)
	_k("fi_yaw", (t0 + 0.178), float(_cur("fi_yaw", ey)), true)
	_k("fi_yaw", (t0 + 0.46), ey - 5.0, true)
	_k("fi_yaw", (t0 + 1.14), ey - 5.0, true)
	_k("fi_yaw", (t0 + 1.46), float(_sp.fi_yaw), true)
	_k("fi_pitch", (t0 + 0.178), 0.0, true)
	_k("fi_pitch", (t0 + 0.23), -10.0)
	_k("fi_pitch", (t0 + 0.334), 14.0)
	_k("fi_pitch", (t0 + 0.46), 0.0, true)
	_k("fi_pitch", (t0 + 1.14), 0.0, true)
	_k("fi_pitch", (t0 + 1.46), float(_sp.fi_pitch), true)
	_k("ki", (t0 + 0.178), _yaw_dir(ey), true)
	_k("ki", (t0 + 0.312), (_yaw_dir(ey) + Vector3.UP * 0.9).normalized())
	_k("ki", (t0 + 0.46), (_yaw_dir(ey) * 0.5 + Vector3.UP).normalized())
	_k("ki", (t0 + 1.14), (_yaw_dir(ey + 10.0) * 0.5 + Vector3.UP).normalized())
	_k("ki", (t0 + 1.46), KNEE_UP, true)
	_k("fo", (t0 + 0.0), fo0, true)
	_k("fo", (t0 + 0.72), fo0, true)
	_k("fo", (t0 + 0.83), fo0.lerp(G.fo1, 0.5) + Vector3.UP * 0.035)
	_k("fo", (t0 + 0.92), G.fo1, true)
	_k("fo", (t0 + 1.02), G.fo1, true)
	_k("fo", (t0 + 1.15), G.l1)
	_k("fo", (t0 + 1.28), G.l2)
	_k("fo", (t0 + 1.42), G.l3)
	_k("fo", (t0 + 1.56), _sp.fo, true)
	_k("fo_yaw", (t0 + 0.0), float(_cur("fo_yaw", ey)), true)
	_k("fo_yaw", (t0 + 0.72), float(_cur("fo_yaw", ey)), true)
	_k("fo_yaw", (t0 + 0.92), ey, true)
	_k("fo_yaw", (t0 + 1.02), ey, true)
	_k("fo_yaw", (t0 + 1.28), ey + 8.0)
	_k("fo_yaw", (t0 + 1.56), float(_sp.fo_yaw), true)
	_k("fo_pitch", (t0 + 0.0), 0.0, true)
	_k("fo_pitch", (t0 + 1.02), 0.0, true)
	_k("fo_pitch", (t0 + 1.09), -10.0)
	_k("fo_pitch", (t0 + 1.28), 16.0)
	_k("fo_pitch", (t0 + 1.56), float(_sp.fo_pitch), true)
	_k("ko", (t0 + 0.0), _yaw_dir(ey), true)
	_k("ko", (t0 + 0.92), (_yaw_dir(ey) + Vector3.UP * 0.2).normalized(), true)
	_k("ko", (t0 + 1.04), (_yaw_dir(ey) * 0.4 + Vector3(0.3, 1.0, 0.0)).normalized())
	_k("ko", (t0 + 1.22), Vector3(0.35, 0.85, 0.4).normalized())
	_k("ko", (t0 + 1.56), KNEE_UP, true)
	var gr =  _rail_grip()
	_hand_pos(1, (t0 + 0.0), gr)
	_w(1, (t0 + 0.03), 0.0)
	_w(1, (t0 + 0.237), 1.0)
	_w(1, (t0 + (RAIL_LET_GO_REAR if _rear else RAIL_LET_GO)), 1.0)
	var free_o =  true
	if false:
		var fr =  _pt_frame()
		_attach(0, (t0 + 0.0), (t0 + 0.79), fr)
		_k("po", (t0 + 0.0), Vector3(-0.2, -1.0, -0.5))
		_k("po", (t0 + 0.79), Vector3(-0.2, -1.0, -0.5))
		_d(0, (t0 + 0.0), 1.0)
		_d(0, (t0 + 0.74), 1.0)
		_d(0, (t0 + 0.86), 0.0)
		_w(0, (t0 + 0.015), 0.0)
		_w(0, (t0 + 0.223), 1.0)
		_w(0, (t0 + 0.7), 1.0)
		_w(0, (t0 + 0.86), 0.0)
		free_o = false
	if free_o:
		_w(0, (t0 + 0.0), 0.0)
	var ho_end =  (t0 + 1.79)
	var early =  _rear
	var tl =  t0 + (RAIL_LET_GO_REAR if early else RAIL_LET_GO)
	var gp: Vector3 = gr[0]
	var drop1 =  [gp + Vector3(-0.01, -0.19, 0.06), gr[1], gr[2]]
	var drop2 =  [gp + Vector3(-0.13, -0.38, 0.24), Vector3(-0.2, -0.6, 0.75).normalized(), Vector3(0.1, 0.9, 0.4).normalized()]
	_hand_pos(1, tl, gr)
	if not early:
		_hand_pos(1, tl + 0.08, drop1)
		_hand_pos(1, tl + 0.18, drop2)
	if _driver and _grips.size() == 2:
		_hand_pos(1, tl + 0.46, _grips[1], true)
		_w(1, tl + 0.46, 1.0)
		_k("pi", (t0 + 0.0), Vector3(-0.6, -1.0, 0.2))
		_k("pi", tl + 0.46, Vector3(-1.0, -1.0, 0.3), true)
	else:
		var cush =  [Vector3(hs.x - 0.14, -0.012 + 0.06, hs.z + 0.14), Vector3(-0.2, -0.35, 0.9), Vector3(0.0, 1.0, 0.3)]
		var tc =  0.3 if early else 0.44
		_hand_pos(1, tl + tc, cush, true)
		_w(1, tl + tc, 1.0)
		_hand_pos(1, maxf(tl + 0.56, t0 + 1.1) if early else tl + 0.56, cush, true)
		_hand_pos(1, (t0 + 1.64), _lap[1], true)
		_w(1, (t0 + 1.64), 1.0)
		_k("pi", (t0 + 0.0), Vector3(-0.6, -1.0, 0.0))
	if true:
		var rest: Array = _rest_hand(0)
		var start: Vector3 = (rest[0] as Vector3) + Vector3(0.12, -0.05, -0.1)
		_hand_pos(0, (t0 + 1.14), [start, rest[1], rest[2]])
		_hand_pos(0, ho_end, rest, true)
		_w(0, (t0 + 1.14), 0.0)
		_w(0, ho_end, 1.0)
		_k("po", (t0 + 1.14), Vector3(1.0, -1.0, 0.2))
	_gaze((t0 + 0.0), fin, 1.0)
	_gaze((t0 + 0.445), hs + Vector3(-0.1, 0.1, 0.35), 0.5)
	_gaze((t0 + 0.94), hs + Vector3(0.0, 0.7, 2.0), 0.6)
	_gaze((t0 + 1.54), hs + Vector3(0.0, 0.75, 4.0), 0.0)
	return ho_end


func _build_exit(_face: float) -> void :
	_start_seated()
	_geo_cache = _geo()
	var G =  _geo_cache
	var ee: Vector3 = a.stand
	var probe =  Vector3(ee.x, 0.5, ee.z)
	var gv: Variant = _probe_ground(probe)
	if gv != null:
		a["g"] = float(gv)
	_geo_cache = _geo()
	G = _geo_cache
	door_mode = door_state(_car, door)
	_k_static = _car.panel_k(door)
	drives_door = door_mode == Door.SHUT
	fade_in = 0.25
	seat_off_at = 0.27
	var t_leg =  0.1
	if door_mode == Door.SHUT:
		_open_inside(0.0, _car.panel_k(door), false)
		t_leg = 0.42
	var t_up =  _egress(t_leg)
	out_at = t_leg + 1.5
	free_at = t_up - 0.1
	T = t_up + 0.05
	fade_out = INF
	_bake()
	var g =  float(a.g)
	var hp: Vector3 = _cur("hips", G.eh)
	var root =  _canon(Vector3(hp.x, g, hp.z))
	var yaw =  float(_cur("yaw", 0.0)) * DEG * (-1.0 if mirror else 1.0)
	end_root = _seat_world * Transform3D(Basis(Vector3.UP, yaw), root)


func _probe_ground(p: Vector3) -> Variant:
	if _car == null or not _car.is_inside_tree():
		return null
	var none: Array[RID] = []
	var gv: Variant = _car.ground_at(_world(p), none)
	if gv == null:
		return null
	return _canon(_seat_world.affine_inverse() * (gv as Vector3)).y


func _open_inside(t0: float, k0: float, shove: bool) -> float:
	var lever =  _pt_inner(S_LEVER, -0.12)
	var lp =  door_point(k0, lever[0])
	var reach =  0.15 if shove else 0.28
	var tg =  t0 + reach
	_attach(0, t0, tg + 1.0, lever)
	_d(0, t0, 0.0)
	_d(0, tg, 1.0)
	_k("po", t0, Vector3(1.0, -0.8, 0.2))
	_gaze(t0, lp, 0.0)
	_gaze(t0 + 0.12, lp, 1.0)
	var push =  0.15 if shove else 0.26
	var k_rel =  maxf(k0, 0.36)
	_k("door", tg, k0, true)
	_k("door", tg + 0.05, k0 + 0.02)
	_k("door", tg + 0.05 + push, k_rel)
	_k("door", tg + 0.05 + push * 2.0, minf(1.0, k_rel + 0.4))
	_k("door", tg + 0.05 + push * 3.6, 1.0, true)
	var rel =  tg + 0.05 + push
	_d(0, rel, 1.0)
	_d(0, rel + 0.12, 0.0)
	_body(tg, {"flex": float(_sp.flex) + 6.0, "twist": -6.0})
	return rel


func _egress(t0: float) -> float:
	var G =  _geo_cache
	var hs: Vector3 = G.hs
	var eh: Vector3 = G.eh
	var ey =  float(G.ey)
	var fin: Vector3 = G.fin
	_k("hips", (t0 + 0.0), hs, true)
	_k("hips", (t0 + 0.38), hs + Vector3(0.03, -0.002, 0.02))
	_k("hips", (t0 + 0.58), (G.hl as Vector3) + Vector3.DOWN * DUCK_DROP)
	_k("hips", (t0 + 0.76), (G.hs2 as Vector3) + Vector3.DOWN * DUCK_DROP)
	_k("hips", (t0 + 0.94), G.hs1)
	_k("hips", (t0 + 1.12), G.hc)
	_k("hips", (t0 + 1.36), (G.hc as Vector3) + Vector3(0.0, 0.03, 0.01))
	_k("hips", (t0 + 1.6), eh + Vector3(0.02, -0.11, 0.0))
	_k("hips", (t0 + 1.86), eh)
	_k("yaw", (t0 + 0.0), 0.0, true)
	_k("yaw", (t0 + 0.58), ey + 11.0)
	_k("yaw", (t0 + 0.76), ey + 8.0)
	_k("yaw", (t0 + 0.94), ey + 6.0)
	_k("yaw", (t0 + 1.12), ey + 6.0)
	_k("yaw", (t0 + 1.6), ey + 2.0)
	_k("yaw", (t0 + 1.86), ey)
	_k("pitch", (t0 + 0.0), float(_sp.pitch), true)
	_k("pitch", (t0 + 0.38), float(_sp.pitch) + 6.0)
	_k("pitch", (t0 + 0.58), -2.0)
	_k("pitch", (t0 + 0.94), 3.0)
	_k("pitch", (t0 + 1.12), 4.0)
	_k("pitch", (t0 + 1.6), 5.0)
	_k("pitch", (t0 + 1.86), 0.0, true)
	var fx =  (22.0 if _rear else 5.0) + DUCK
	var fo =  12.0 if _rear else fx - DUCK
	_k("flex", (t0 + 0.0), float(_sp.flex), true)
	_k("flex", (t0 + 0.38), float(_sp.flex) + 8.0)
	_k("flex", (t0 + 0.58), 5.0 + DUCK)
	_k("flex", (t0 + 0.76), fx - 1.0)
	_k("flex", (t0 + 1.12), fo)
	_k("flex", (t0 + 1.36), fo)
	_k("flex", (t0 + 1.6), 8.0)
	_k("flex", (t0 + 1.86), 0.0, true)
	_k("lean", (t0 + 0.0), 0.0, true)
	_k("lean", (t0 + 0.38), 3.0)
	_k("lean", (t0 + 0.58), 12.0 + DUCK_LEAN)
	_k("lean", (t0 + 0.76), 22.0 + DUCK_LEAN)
	_k("lean", (t0 + 0.94), 27.0)
	_k("lean", (t0 + 1.12), 21.0)
	_k("lean", (t0 + 1.26), 11.0)
	_k("lean", (t0 + 1.4), 5.0)
	_k("lean", (t0 + 1.86), 0.0, true)
	_level_head(t0, t0 + 1.86)
	_k("twist", (t0 + 0.0), 0.0, true)
	_k("twist", (t0 + 1.12), -4.0)
	_k("twist", (t0 + 1.86), 0.0, true)
	var l3: Vector3 = G.l3
	_k("fo", (t0 + 0.0), _sp.fo, true)
	_k("fo", (t0 + 0.04), _sp.fo, true)
	_k("fo", (t0 + 0.16), l3)
	_k("fo", (t0 + 0.28), G.l2)
	_k("fo", (t0 + 0.42), G.l1)
	_k("fo", (t0 + 0.62), (G.fo2 as Vector3) + Vector3.UP * 0.05)
	_k("fo", (t0 + 0.74), G.fo2, true)
	_k("fo", (t0 + 1.5), G.fo2, true)
	_k("fo", (t0 + 1.86), G.fo0, true)
	_k("fo_yaw", (t0 + 0.04), float(_sp.fo_yaw), true)
	_k("fo_yaw", (t0 + 0.28), ey + 8.0)
	_k("fo_yaw", (t0 + 0.74), ey, true)
	_k("fo_yaw", (t0 + 1.86), ey, true)
	_k("fo_pitch", (t0 + 0.04), float(_sp.fo_pitch), true)
	_k("fo_pitch", (t0 + 0.28), 14.0)
	_k("fo_pitch", (t0 + 0.6), 6.0)
	_k("fo_pitch", (t0 + 0.74), 0.0, true)
	_k("ko", (t0 + 0.04), KNEE_UP, true)
	_k("ko", (t0 + 0.26), Vector3(0.35, 0.85, 0.4).normalized())
	_k("ko", (t0 + 0.74), (_yaw_dir(ey) * 0.4 + Vector3(0.3, 1.0, 0.0)).normalized(), true)
	_k("ko", (t0 + 1.2), (_yaw_dir(ey) * 0.6 + Vector3(0.2, 1.0, 0.0)).normalized())
	_k("ko", (t0 + 1.86), _yaw_dir(ey), true)
	_k("fi", (t0 + 0.0), _sp.fi, true)
	_k("fi", (t0 + 0.3), _sp.fi, true)
	_k("fi", (t0 + 0.62), fin, true)
	_k("fi", (t0 + 1.44), fin, true)
	_k("fi", (t0 + 1.56), G.fin_up)
	_k("fi", (t0 + 1.7), (G.fi0 as Vector3).lerp(fin, 0.1) + Vector3.UP * 0.1)
	_k("fi", (t0 + 1.86), G.fi0, true)
	_k("fi_yaw", (t0 + 0.3), float(_sp.fi_yaw), true)
	_k("fi_yaw", (t0 + 0.62), ey - 5.0, true)
	_k("fi_yaw", (t0 + 1.44), ey - 5.0, true)
	_k("fi_yaw", (t0 + 1.86), ey, true)
	_k("fi_pitch", (t0 + 0.3), float(_sp.fi_pitch), true)
	_k("fi_pitch", (t0 + 0.62), 0.0, true)
	_k("fi_pitch", (t0 + 1.44), 0.0, true)
	_k("fi_pitch", (t0 + 1.52), -10.0)
	_k("fi_pitch", (t0 + 1.7), 8.0)
	_k("fi_pitch", (t0 + 1.86), 0.0, true)
	_k("ki", (t0 + 0.3), KNEE_UP, true)
	_k("ki", (t0 + 0.62), (_yaw_dir(ey + 10.0) * 0.5 + Vector3.UP).normalized())
	_k("ki", (t0 + 1.44), (_yaw_dir(ey) * 0.5 + Vector3.UP).normalized(), true)
	_k("ki", (t0 + 1.6), (_yaw_dir(ey) + Vector3.UP * 0.9).normalized())
	_k("ki", (t0 + 1.86), _yaw_dir(ey), true)
	var gr =  _rail_grip()
	var t_rail =  t0 + 0.78
	_hand_pos(0, t_rail, gr, true)
	_w(0, t0 + 1.55, 1.0)
	_w(0, t0 + 1.78, 0.0)
	_k("po", t_rail, Vector3(0.6, -1.0, -0.2), true)
	if _driver and _grips.size() == 2:
		_hand_pos(1, 0.0, _grips[1], true)
		_w(1, 0.0, 1.0)
		_w(1, (t0 + 0.6), 1.0)
		_w(1, (t0 + 0.86), 0.0)
	else:
		var cush =  [Vector3(hs.x - 0.12, -0.012 + 0.06, hs.z + 0.14), Vector3(-0.2, -0.35, 0.9), Vector3(0.0, 1.0, 0.3)]
		_hand_pos(1, 0.0, _lap[1], true)
		_w(1, 0.0, 1.0)
		_hand_pos(1, (t0 + 0.5), cush, true)
		_hand_pos(1, (t0 + 0.82), cush, true)
		_w(1, (t0 + 0.82), 1.0)
		_w(1, (t0 + 1.05), 0.0)
	_k("pi", 0.0, Vector3(-1.0, -1.0, 0.3))
	_gaze((t0 + 0.0), hs + Vector3(0.6, -0.4, 0.6), 0.0)
	_gaze((t0 + 0.3), (G.fo2 as Vector3) + Vector3(0.1, 0.3, 0.6), 0.3)
	_gaze((t0 + 0.7), (G.fo2 as Vector3) + Vector3(0.3, 0.5, 0.8), 0.25)
	_gaze((t0 + 1.25), eh + Vector3(0.3, -0.5, 1.2), 0.8)
	_gaze((t0 + 1.86), eh + Vector3(0.0, 0.7, 3.0), 0.6)
	_upright(t0 + 1.86, false)
	return t0 + 1.86


func _build_bail() -> void :
	_start_seated()
	_geo_cache = _geo()
	var G =  _geo_cache
	door_mode = door_state(_car, door)
	_k_static = _car.panel_k(door)
	drives_door = door_mode == Door.SHUT
	fade_in = 0.12
	seat_off_at = 0.1
	var tb =  0.0
	if door_mode == Door.SHUT:
		_open_inside(0.0, _car.panel_k(door), true)
		tb = 0.12
	var hs: Vector3 = G.hs
	var so =  float(G.so)
	var sy =  float(G.sy)
	var e: Vector3 = a.stand
	var out =  Vector3(so - 0.05, hs.y, e.z - 0.02)
	_k("hips", tb, hs, true)
	_k("hips", tb + 0.12, hs + Vector3(0.05, -0.01, 0.03))
	_k("hips", tb + 0.26, G.hs2)
	_k("hips", tb + 0.4, out)
	_k("yaw", tb, 0.0, true)
	_k("yaw", tb + 0.2, 4.0)
	_k("yaw", tb + 0.4, 8.0)
	_k("pitch", tb, float(_sp.pitch), true)
	_k("pitch", tb + 0.12, float(_sp.pitch) + BAIL_DUCK.x)
	_k("pitch", tb + 0.4, BAIL_DUCK.x + 2.0)
	_k("flex", tb, float(_sp.flex), true)
	_k("flex", tb + 0.12, float(_sp.flex) + BAIL_DUCK.y)
	_k("flex", tb + 0.26, BAIL_DUCK.y + 4.0)
	_k("flex", tb + 0.4, BAIL_DUCK.y)
	_k("lean", tb, 0.0, true)
	_k("lean", tb + 0.12, 6.0)
	_k("lean", tb + 0.26, 18.0)
	_k("lean", tb + 0.4, 26.0)
	_k("head", tb, 0.0, true)
	_k("head", tb + 0.12, BAIL_DUCK.z)
	_k("head", tb + 0.4, BAIL_DUCK.z * 0.6)
	_k("head_roll", tb + 0.4, -8.0)
	_k("fo", tb, _sp.fo, true)
	_k("fo", tb + 0.1, G.l3)
	_k("fo", tb + 0.2, G.l2)
	_k("fo", tb + 0.32, Vector3(so + 0.16, sy - 0.08, e.z + 0.12))
	_k("fo", tb + 0.42, Vector3(so + 0.24, sy - 0.18, e.z + 0.06))
	_k("fo_pitch", tb, float(_sp.fo_pitch), true)
	_k("fo_pitch", tb + 0.2, 16.0)
	_k("fo_pitch", tb + 0.42, -10.0)
	_k("fo_yaw", tb, float(_sp.fo_yaw), true)
	_k("fo_yaw", tb + 0.3, 10.0)
	_k("ko", tb, KNEE_UP, true)
	_k("ko", tb + 0.2, Vector3(0.35, 0.85, 0.4).normalized())
	_k("ko", tb + 0.42, Vector3(0.6, 0.3, 0.6).normalized())
	_k("fi", tb, _sp.fi, true)
	_k("fi", tb + 0.3, G.fin, true)
	_k("fi_yaw", tb + 0.3, -10.0, true)
	_k("fi_pitch", tb + 0.3, 0.0, true)
	_k("fi_pitch", tb + 0.42, -14.0)
	_k("ki", tb + 0.3, (_yaw_dir(-10.0) + Vector3.UP * 0.5).normalized())
	var brace =  [Vector3(so + 0.02, sy + 0.08, e.z + 0.16), Vector3(0.25, -0.9, 0.35), Vector3(0.9, 0.3, 0.0)]
	var tuck =  [Vector3(hs.x + 0.3, hs.y + 0.36, hs.z + 0.3), Vector3(0.7, 0.2, 0.6), Vector3(0.0, 1.0, 0.2)]
	var tuck_end =  [out + Vector3(0.08, 0.34, 0.26), Vector3(0.7, 0.1, 0.6), Vector3(0.0, 1.0, 0.2)]
	if door_mode == Door.SHUT:
		_hand_pos(0, tb + 0.2, brace)
		_hand_pos(0, tb + 0.4, brace, true)
		_w(0, tb + 0.4, 1.0)
	else:
		_hand_pos(0, tb + 0.24, brace)
		_hand_pos(0, tb + 0.4, brace, true)
		_w(0, tb + 0.4, 1.0)
	_k("po", tb + 0.2, Vector3(0.6, 0.2, -0.8))
	_hand_pos(1, tb + 0.2, tuck)
	_hand_pos(1, tb + 0.4, tuck_end, true)
	_w(1, tb + 0.4, 1.0)
	_k("pi", tb + 0.2, Vector3(-0.4, -1.0, -0.3))
	_gaze(tb, hs + Vector3(1.0, -0.4, 0.4), 1.0)
	launch_at = tb + 0.4
	launch_v = LAUNCH
	T = launch_at + 0.05
	fade_out = INF
	_bake()
