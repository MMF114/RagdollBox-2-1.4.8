class_name CarBay
extends RefCounted

const TILE =  0.3
const CELL =  0.2
const REPLACED =  ["nose", "tail", "fender_r_l", "fender_r_r", "bumper_r"]
const SOFT =  ["trunk_floor_a", "trunk_floor_b", "trunk_front", "trunk_side_l", "trunk_side_r", "trunk_arch_l", "trunk_arch_r"]

const CARPET =  Color(0.3, 0.3, 0.31)
const BLACK =  Color(0.075, 0.075, 0.08)
const IRON =  Color(0.24, 0.24, 0.25)
const ALU =  Color(0.6, 0.61, 0.62)
const RUBBER =  Color(0.05, 0.05, 0.05)
const BODY =  Color(0.5, 0.5, 0.5)
const STEEL =  Color(0.62, 0.62, 0.64)

const ARCH_C =  Vector2(1.665, 0.412)
const ARCH_R =  0.49
const FLOOR_Y =  0.53
const TRUNK_FRONT =  1.6
const TRUNK_BACK =  2.46
const TRUNK_HALF =  0.92
const ARCH_IN =  0.62

static var _mesh: ArrayMesh
static var _trunk_mesh: ArrayMesh
static var _hulls: Array = []

var _v =  {}
var _n =  {}
var _c =  {}
var _uv =  {}


static func fits(vid: String) -> bool:
	return vid.to_lower() == "sedan"


static func mesh() -> ArrayMesh:
	if _mesh == null:
		var b =  CarBay.new()
		b._engine_bay()
		_mesh = b._build()
	return _mesh


static func trunk_mesh() -> ArrayMesh:
	if _trunk_mesh == null:
		var b =  CarBay.new()
		b._trunk()
		_trunk_mesh = b._build()
	return _trunk_mesh


static func hulls() -> Array:
	if _hulls.is_empty():
		_hulls = _make_hulls()
	return _hulls


static func inside_trunk(at: Vector3, grow: float) -> bool:
	return absf(at.x) <= TRUNK_HALF + grow and at.y >= FLOOR_Y - grow and at.y <= 1.16\
	and at.z >= TRUNK_FRONT - grow and at.z <= TRUNK_BACK + grow


static func dress(model: Node3D, vid: String) -> void :
	if not fits(vid):
		return
	var inside =  model.get_node_or_null("Inside") as MeshInstance3D
	if inside == null:
		return
	inside.mesh = mesh()
	var trunk =  MeshInstance3D.new()
	trunk.name = "InsideTrunk"
	trunk.mesh = trunk_mesh()
	trunk.transform = inside.transform
	inside.add_sibling(trunk)


static func _box_pts(lo: Vector3, hi: Vector3) -> PackedVector3Array:
	var out =  PackedVector3Array()
	for x in [lo.x, hi.x]:
		for y in [lo.y, hi.y]:
			for z in [lo.z, hi.z]:
				out.append(Vector3(x, y, z))
	return out


static func _sides(name: String, lo: Vector3, hi: Vector3, out: Array) -> void :
	out.append([name + "_l", _box_pts(Vector3( - hi.x, lo.y, lo.z), Vector3( - lo.x, hi.y, hi.z))])
	out.append([name + "_r", _box_pts(lo, hi)])


static func _arch_profile(z0: float, steps: int) -> PackedVector2Array:
	var out =  PackedVector2Array()
	var a0 =  atan2(sqrt(maxf(ARCH_R * ARCH_R - pow(z0 - ARCH_C.x, 2.0), 0.0)), z0 - ARCH_C.x)
	var a1 =  asin(clampf((FLOOR_Y - ARCH_C.y) / ARCH_R, -1.0, 1.0))
	for i in steps + 1:
		var a =  lerpf(a0, a1, float(i) / steps)
		out.append(Vector2(ARCH_C.x + cos(a) * ARCH_R, ARCH_C.y + sin(a) * ARCH_R))
	return out


static func _make_hulls() -> Array:
	var out: Array = []
	out.append(["bay_tray", _box_pts(Vector3(-0.66, 0.26, -2.05), Vector3(0.66, 0.31, -1.28))])
	_sides("bay_apron", Vector3(0.62, 0.31, -2.05), Vector3(0.67, 0.97, -1.28), out)
	_sides("bay_ledge", Vector3(0.62, 0.93, -2.05), Vector3(0.95, 0.97, -1.28), out)
	_sides("bay_lip", Vector3(0.93, 0.95, -2.1), Vector3(0.99, 1.1, -1.12), out)
	_sides("bay_tower", Vector3(0.5, 0.85, -1.76), Vector3(0.7, 1.03, -1.57), out)
	out.append(["radiator", _box_pts(Vector3(-0.6, 0.4, -2.12), Vector3(0.6, 0.97, -1.95))])
	out.append(["nose", _box_pts(Vector3(-0.53, 0.35, -1.88), Vector3(0.47, 0.97, -1.36))])
	out.append(["battery", _box_pts(Vector3(-0.61, 0.57, -2.01), Vector3(-0.35, 0.87, -1.81))])
	out.append(["airbox", _box_pts(Vector3(0.27, 0.75, -2.02), Vector3(0.59, 0.94, -1.7))])
	out.append(["booster", _box_pts(Vector3(-0.56, 0.64, -1.53), Vector3(-0.28, 0.92, -1.3))])
	var cowl =  PackedVector3Array()
	for x in [-0.82, 0.82]:
		for p: Vector3 in [Vector3(0, 0.93, -1.31), Vector3(0, 0.97, -1.31), Vector3(0, 1.08, -1.0), Vector3(0, 1.12, -1.0)]:
			cowl.append(Vector3(x, p.y, p.z))
	out.append(["cowl_trim", cowl])
	out.append(["trunk_floor_a", _box_pts(Vector3( - ARCH_IN, 0.3, 1.4), Vector3(ARCH_IN, FLOOR_Y, 2.14))])
	out.append(["trunk_floor_b", _box_pts(Vector3(-1.0, 0.3, 2.14), Vector3(1.0, FLOOR_Y, 2.62))])
	out.append(["trunk_front", _box_pts(Vector3( - TRUNK_HALF, FLOOR_Y - 0.02, 1.44), Vector3(TRUNK_HALF, 1.15, TRUNK_FRONT))])
	out.append(["trunk_back", _box_pts(Vector3(-1.0, FLOOR_Y - 0.02, TRUNK_BACK), Vector3(1.0, 1.06, 2.62))])
	_sides("trunk_side", Vector3(TRUNK_HALF, 0.84, 1.4), Vector3(1.06, 1.14, 2.6), out)
	_sides("trunk_quarter", Vector3(TRUNK_HALF, 0.3, 2.14), Vector3(1.06, 0.86, 2.6), out)
	var prof =  _arch_profile(TRUNK_FRONT - 0.02, 10)
	for s in [-1.0, 1.0]:
		var pts =  PackedVector3Array()
		for x in [ARCH_IN, TRUNK_HALF + 0.02]:
			for q in prof:
				pts.append(Vector3(x * s, q.y, q.x))
			pts.append(Vector3(x * s, FLOOR_Y - 0.02, prof[0].x))
		out.append(["trunk_arch_" + ("l" if s < 0.0 else "r"), pts])
	return out


func _put(kind: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, ua: Vector2, ub: Vector2, uc: Vector2) -> void :
	if not _v.has(kind):
		_v[kind] = []
		_n[kind] = []
		_c[kind] = []
		_uv[kind] = []
	var v: Array = _v[kind]
	var nn: Array = _n[kind]
	var cc: Array = _c[kind]
	var uu: Array = _uv[kind]
	v.append_array([a, c, b])
	nn.append_array([n, n, n])
	cc.append_array([col, col, col])
	uu.append_array([ua, uc, ub])


func _smooth(kind: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color, 
		ua: Vector2, ub: Vector2, uc: Vector2) -> void :
	if not _v.has(kind):
		_put(kind, a, b, c, na, col, ua, ub, uc)
		var vv: Array = _n[kind]
		vv[vv.size() - 3] = na
		vv[vv.size() - 2] = nc
		vv[vv.size() - 1] = nb
		return
	(_v[kind] as Array).append_array([a, c, b])
	(_n[kind] as Array).append_array([na, nc, nb])
	(_c[kind] as Array).append_array([col, col, col])
	(_uv[kind] as Array).append_array([ua, uc, ub])


func _tri(kind: String, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void :
	var n =  (b - a).cross(c - a)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	var t =  n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var bt =  n.cross(t)
	_put(kind, a, b, c, n, col, Vector2(a.dot(t), a.dot(bt)) / TILE, Vector2(b.dot(t), b.dot(bt)) / TILE, Vector2(c.dot(t), c.dot(bt)) / TILE)


func _quad(kind: String, o: Vector3, u: Vector3, w: Vector3, col: Color, cell =  CELL) -> void :
	var n =  u.cross(w)
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	var nu =  maxi(1, ceili(u.length() / cell))
	var nw =  maxi(1, ceili(w.length() / cell))
	var ud =  u.normalized()
	var wd =  w.normalized()
	for i in nu:
		for j in nw:
			var p0 =  o + u * (float(i) / nu) + w * (float(j) / nw)
			var p1 =  o + u * (float(i + 1) / nu) + w * (float(j) / nw)
			var p2 =  o + u * (float(i + 1) / nu) + w * (float(j + 1) / nw)
			var p3 =  o + u * (float(i) / nu) + w * (float(j + 1) / nw)
			var t0 =  Vector2(p0.dot(ud), p0.dot(wd)) / TILE
			var t1 =  Vector2(p1.dot(ud), p1.dot(wd)) / TILE
			var t2 =  Vector2(p2.dot(ud), p2.dot(wd)) / TILE
			var t3 =  Vector2(p3.dot(ud), p3.dot(wd)) / TILE
			_put(kind, p0, p1, p2, n, col, t0, t1, t2)
			_put(kind, p0, p2, p3, n, col, t0, t2, t3)


func _box(kind: String, c: Vector3, size: Vector3, col: Color, b =  Basis.IDENTITY, skip =  []) -> void :
	var h =  size * 0.5
	var ax =  [b.x, b.y, b.z]
	for a in 3:
		for s in [-1.0, 1.0]:
			if skip.has(Vector2i(a, int(s))):
				continue
			var n: Vector3 = ax[a] * s
			var u: Vector3 = ax[(a + 1) % 3]
			var w: Vector3 = ax[(a + 2) % 3]
			var hu =  h[(a + 1) % 3]
			var hw =  h[(a + 2) % 3]
			if u.cross(w).dot(n) < 0.0:
				var t =  u
				u = w
				w = t
				var th =  hu
				hu = hw
				hw = th
			var o: Vector3 = c + n * h[a] - u * hu - w * hw
			_quad(kind, o, u * hu * 2.0, w * hw * 2.0, col)


func _span(kind: String, lo: Vector3, hi: Vector3, col: Color, skip =  []) -> void :
	_box(kind, (lo + hi) * 0.5, (hi - lo).abs(), col, Basis.IDENTITY, skip)


func _cyl(kind: String, a: Vector3, b: Vector3, r: float, col: Color, sides =  10, caps =  true, r_b =  -1.0) -> void :
	var axis =  b - a
	if axis.length_squared() < 1e-10:
		return
	var d =  axis.normalized()
	var x =  d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var y =  d.cross(x)
	var rb =  r if r_b < 0.0 else r_b
	var length =  axis.length()
	for i in sides:
		var a0 =  TAU * i / sides
		var a1 =  TAU * (i + 1) / sides
		var e0 =  x * cos(a0) + y * sin(a0)
		var e1 =  x * cos(a1) + y * sin(a1)
		var p0 =  a + e0 * r
		var p1 =  a + e1 * r
		var q0 =  b + e0 * rb
		var q1 =  b + e1 * rb
		var u0 =  float(i) / sides * TAU * r / TILE
		var u1 =  float(i + 1) / sides * TAU * r / TILE
		var vl =  length / TILE
		_smooth(kind, p0, q1, q0, e0, e1, e0, col, Vector2(u0, 0.0), Vector2(u1, vl), Vector2(u0, vl))
		_smooth(kind, p0, p1, q1, e0, e1, e1, col, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, vl))
		if caps:
			_tri(kind, a, p1, p0, col)
			_tri(kind, b, q0, q1, col)


func _tube(kind: String, pts: Array, r: float, col: Color, sides =  7) -> void :
	for i in pts.size() - 1:
		_cyl(kind, pts[i], pts[i + 1], r, col, sides, i == 0 or i == pts.size() - 2)
		if i > 0:
			_ball(kind, pts[i], r, col, 6)


func _ball(kind: String, c: Vector3, r: float, col: Color, sides =  7) -> void :
	var rings =  maxi(3, sides / 2)
	for i in rings:
		var t0 =  PI * i / rings
		var t1 =  PI * (i + 1) / rings
		for j in sides:
			var p0 =  TAU * j / sides
			var p1 =  TAU * (j + 1) / sides
			var d00 =  Vector3(sin(t0) * cos(p0), cos(t0), sin(t0) * sin(p0))
			var d01 =  Vector3(sin(t0) * cos(p1), cos(t0), sin(t0) * sin(p1))
			var d10 =  Vector3(sin(t1) * cos(p0), cos(t1), sin(t1) * sin(p0))
			var d11 =  Vector3(sin(t1) * cos(p1), cos(t1), sin(t1) * sin(p1))
			var g00 =  Vector2(float(j) / sides, float(i) / rings)
			var g01 =  Vector2(float(j + 1) / sides, float(i) / rings)
			var g10 =  Vector2(float(j) / sides, float(i + 1) / rings)
			var g11 =  Vector2(float(j + 1) / sides, float(i + 1) / rings)
			_smooth(kind, c + d00 * r, c + d01 * r, c + d11 * r, d00, d01, d11, col, g00, g01, g11)
			_smooth(kind, c + d00 * r, c + d11 * r, c + d10 * r, d00, d11, d10, col, g00, g11, g10)


func _bolt(at: Vector3, up: Vector3, r =  0.012) -> void :
	_cyl("chrome", at, at + up * r * 0.9, r, STEEL, 6)


func _engine_bay() -> void :
	_span("bay_plastic", Vector3(-0.66, 0.28, -2.04), Vector3(0.66, 0.31, -1.29), BLACK, [Vector2i(1, -1)])
	for s in [-1.0, 1.0]:
		var sx: float = s
		_span("paint", Vector3(0.62, 0.31, -2.04) * Vector3(sx, 1, 1), Vector3(0.66, 0.95, -1.29) * Vector3(sx, 1, 1), BODY)
		_span("paint", Vector3(0.62, 0.94, -2.04) * Vector3(sx, 1, 1), Vector3(0.94, 0.97, -1.29) * Vector3(sx, 1, 1), BODY)
		_span("paint", Vector3(0.92, 0.95, -2.09) * Vector3(sx, 1, 1), Vector3(0.97, 1.012, -1.13) * Vector3(sx, 1, 1), BODY)
		var tc =  Vector3(0.6 * sx, 0.0, -1.665)
		_cyl("paint", Vector3(tc.x, 0.84, tc.z), Vector3(tc.x, 1.0, tc.z), 0.095, BODY, 10, false, 0.085)
		_cyl("paint", Vector3(tc.x, 1.0, tc.z), Vector3(tc.x, 1.012, tc.z), 0.085, BODY, 10)
		_cyl("bay_rubber", Vector3(tc.x, 1.012, tc.z), Vector3(tc.x, 1.03, tc.z), 0.045, RUBBER, 12)
		_cyl("chrome", Vector3(tc.x, 1.03, tc.z), Vector3(tc.x, 1.045, tc.z), 0.014, STEEL, 6)
		for k in 3:
			var a =  TAU * k / 3.0 + 0.4
			_bolt(Vector3(tc.x + cos(a) * 0.06, 1.012, tc.z + sin(a) * 0.06), Vector3.UP)
		for z in [-1.95, -1.6, -1.35]:
			_bolt(Vector3(0.8 * sx, 0.97, z), Vector3.UP, 0.009)
		_span("bay_plastic", Vector3(0.6, 0.64, -2.3) * Vector3(sx, 1, 1), Vector3(0.93, 0.95, -2.04) * Vector3(sx, 1, 1), Color(0.06, 0.06, 0.065))
		_cyl("bay_plastic", Vector3(0.76 * sx, 0.8, -2.04), Vector3(0.76 * sx, 0.8, -2.0), 0.06, Color(0.1, 0.1, 0.105), 12)
		_span("paint", Vector3(0.6, 0.31, -2.1) * Vector3(sx, 1, 1), Vector3(0.98, 0.64, -2.04) * Vector3(sx, 1, 1), BODY)
		_tube("bay_rubber", [Vector3(0.7 * sx, 0.66, -2.04), Vector3(0.66 * sx, 0.6, -1.96), Vector3(0.64 * sx, 0.62, -1.85)], 0.007, RUBBER, 5)
	_span("paint", Vector3(-0.72, 0.9, -2.11), Vector3(0.72, 0.96, -2.02), BODY)
	_span("paint", Vector3(-0.6, 0.4, -2.11), Vector3(-0.54, 0.9, -2.04), BODY)
	_span("paint", Vector3(0.54, 0.4, -2.11), Vector3(0.6, 0.9, -2.04), BODY)
	_span("bay_fins", Vector3(-0.5, 0.43, -2.065), Vector3(0.5, 0.88, -2.03), Color(0.32, 0.33, 0.34))
	_span("bay_plastic", Vector3(-0.54, 0.42, -2.07), Vector3(-0.5, 0.89, -2.02), BLACK)
	_span("bay_plastic", Vector3(0.5, 0.42, -2.07), Vector3(0.54, 0.89, -2.02), BLACK)
	_span("bay_plastic", Vector3(-0.46, 0.45, -2.02), Vector3(0.46, 0.86, -1.995), BLACK, [Vector2i(2, -1)])
	_cyl("bay_plastic", Vector3(0.0, 0.64, -1.995), Vector3(0.0, 0.64, -1.97), 0.19, BLACK, 12, false)
	_cyl("bay_plastic", Vector3(0.0, 0.64, -1.99), Vector3(0.0, 0.64, -1.955), 0.05, Color(0.12, 0.12, 0.13), 10)
	for k in 7:
		var a =  TAU * k / 7.0
		var e =  Vector3(cos(a), sin(a), 0.0)
		_box("bay_plastic", Vector3(0.0, 0.64, -1.975) + e * 0.115, Vector3(0.12, 0.035, 0.006), Color(0.1, 0.1, 0.11), 
			Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.35))
	_span("chrome", Vector3(-0.05, 0.93, -2.1), Vector3(0.05, 0.965, -2.06), STEEL)
	_cyl("bay_metal", Vector3(0.0, 0.96, -2.08), Vector3(0.0, 0.96, -2.04), 0.012, IRON, 6)
	_span("bay_metal", Vector3(-0.15, 0.36, -1.78), Vector3(0.38, 0.45, -1.48), Color(0.18, 0.18, 0.19))
	_span("bay_metal", Vector3(-0.2, 0.45, -1.8), Vector3(0.42, 0.76, -1.46), IRON)
	for x in [-0.12, 0.03, 0.18, 0.33]:
		_span("bay_metal", Vector3(x - 0.012, 0.47, -1.815), Vector3(x + 0.012, 0.74, -1.8), IRON)
	_span("bay_metal", Vector3(-0.18, 0.76, -1.78), Vector3(0.4, 0.84, -1.47), ALU)
	_span("bay_plastic", Vector3(-0.15, 0.84, -1.74), Vector3(0.37, 0.905, -1.5), Color(0.1, 0.1, 0.105))
	for z in [-1.71, -1.53]:
		_span("bay_plastic", Vector3(-0.14, 0.905, z - 0.01), Vector3(0.36, 0.915, z + 0.01), Color(0.13, 0.13, 0.14))
	for x in [-0.08, 0.04, 0.16, 0.28]:
		_span("bay_plastic", Vector3(x - 0.03, 0.905, -1.65), Vector3(x + 0.03, 0.95, -1.59), Color(0.06, 0.06, 0.065))
		_cyl("bay_rubber", Vector3(x, 0.95, -1.62), Vector3(x, 0.95, -1.55), 0.008, RUBBER, 5)
		_bolt(Vector3(x + 0.02, 0.95, -1.635), Vector3.UP, 0.007)
	_tube("bay_rubber", [Vector3(-0.08, 0.95, -1.55), Vector3(0.1, 0.958, -1.54), Vector3(0.3, 0.95, -1.55), Vector3(0.44, 0.9, -1.52)], 0.012, RUBBER, 6)
	_cyl("bay_plastic", Vector3(0.24, 0.905, -1.58), Vector3(0.24, 0.94, -1.58), 0.03, Color(0.85, 0.68, 0.08), 12)
	for x in [-0.13, 0.35]:
		for z in [-1.72, -1.52]:
			_bolt(Vector3(x, 0.905, z), Vector3.UP, 0.008)
	_cyl("bay_metal", Vector3(-0.14, 0.8, -1.37), Vector3(0.36, 0.8, -1.37), 0.055, ALU, 12)
	for x in [-0.08, 0.06, 0.2, 0.32]:
		_tube("bay_metal", [Vector3(x, 0.77, -1.47), Vector3(x, 0.8, -1.42), Vector3(x, 0.8, -1.38)], 0.022, ALU, 8)
	_cyl("bay_metal", Vector3(0.36, 0.8, -1.37), Vector3(0.44, 0.8, -1.37), 0.042, ALU, 12)
	_cyl("bay_plastic", Vector3(0.44, 0.8, -1.37), Vector3(0.46, 0.8, -1.37), 0.046, BLACK, 12)
	_span("bay_metal", Vector3(-0.14, 0.54, -1.875), Vector3(0.38, 0.78, -1.815), Color(0.48, 0.42, 0.37))
	for y in [0.6, 0.66, 0.72]:
		_span("bay_metal", Vector3(-0.13, y - 0.008, -1.885), Vector3(0.37, y + 0.008, -1.875), Color(0.44, 0.39, 0.34))
	_span("bay_plastic", Vector3(0.42, 0.45, -1.8), Vector3(0.465, 0.88, -1.46), BLACK)
	_cyl("bay_metal", Vector3(0.465, 0.52, -1.68), Vector3(0.5, 0.52, -1.68), 0.055, STEEL, 10)
	_cyl("bay_rubber", Vector3(0.47, 0.52, -1.68), Vector3(0.49, 0.52, -1.68), 0.06, RUBBER, 14, false)
	_cyl("bay_metal", Vector3(-0.24, 0.6, -1.63), Vector3(-0.2, 0.6, -1.63), 0.18, ALU, 12)
	_span("bay_metal", Vector3(-0.52, 0.42, -1.76), Vector3(-0.24, 0.7, -1.5), ALU)
	for z in [-1.7, -1.6, -1.56]:
		_span("bay_metal", Vector3(-0.53, 0.45, z - 0.008), Vector3(-0.23, 0.68, z + 0.008), Color(0.55, 0.56, 0.57))
	_tube("bay_rubber", [Vector3(-0.4, 0.7, -1.62), Vector3(-0.42, 0.78, -1.5), Vector3(-0.45, 0.82, -1.42)], 0.01, Color(0.08, 0.08, 0.08), 6)
	_span("bay_metal", Vector3(-0.62, 0.56, -2.02), Vector3(-0.34, 0.58, -1.8), Color(0.12, 0.12, 0.12))
	_span("bay_plastic", Vector3(-0.6, 0.58, -2.0), Vector3(-0.36, 0.8, -1.82), Color(0.09, 0.09, 0.1))
	_span("bay_plastic", Vector3(-0.595, 0.8, -1.995), Vector3(-0.365, 0.83, -1.825), Color(0.22, 0.22, 0.24))
	_span("bay_plastic", Vector3(-0.58, 0.83, -1.97), Vector3(-0.38, 0.835, -1.85), Color(0.75, 0.75, 0.72))
	_cyl("bay_plastic", Vector3(-0.39, 0.83, -1.86), Vector3(-0.39, 0.865, -1.86), 0.018, Color(0.72, 0.08, 0.06), 10)
	_cyl("bay_plastic", Vector3(-0.57, 0.83, -1.86), Vector3(-0.57, 0.86, -1.86), 0.018, Color(0.06, 0.06, 0.06), 10)
	_span("bay_metal", Vector3(-0.49, 0.83, -2.0), Vector3(-0.47, 0.84, -1.82), STEEL)
	_tube("bay_rubber", [Vector3(-0.39, 0.865, -1.86), Vector3(-0.36, 0.88, -1.8), Vector3(-0.25, 0.84, -1.76)], 0.009, Color(0.55, 0.08, 0.06), 6)
	_tube("bay_rubber", [Vector3(-0.57, 0.86, -1.86), Vector3(-0.6, 0.85, -1.75), Vector3(-0.6, 0.75, -1.6)], 0.009, RUBBER, 6)
	_span("bay_plastic", Vector3(0.28, 0.76, -2.0), Vector3(0.58, 0.86, -1.72), Color(0.08, 0.08, 0.085))
	_span("bay_plastic", Vector3(0.275, 0.86, -2.005), Vector3(0.585, 0.885, -1.715), Color(0.1, 0.1, 0.105))
	for k in 6:
		var z =  -1.97 + k * 0.045
		_span("bay_plastic", Vector3(0.3, 0.885, z - 0.006), Vector3(0.56, 0.9, z + 0.006), Color(0.12, 0.12, 0.125))
	for p: Vector3 in [Vector3(0.28, 0.86, -1.95), Vector3(0.28, 0.86, -1.77), Vector3(0.58, 0.86, -1.95), Vector3(0.58, 0.86, -1.77)]:
		_span("chrome", p + Vector3(-0.008, -0.03, -0.012), p + Vector3(0.008, 0.012, 0.012), STEEL)
	_span("bay_plastic", Vector3(0.36, 0.78, -2.1), Vector3(0.5, 0.84, -2.0), Color(0.08, 0.08, 0.085))
	_tube("bay_rubber", [Vector3(0.43, 0.83, -1.72), Vector3(0.44, 0.86, -1.6), Vector3(0.46, 0.84, -1.48), Vector3(0.47, 0.8, -1.39)], 0.045, RUBBER, 10)
	for k in 5:
		var z =  -1.68 + k * 0.05
		_cyl("bay_rubber", Vector3(0.44, 0.86, z - 0.006), Vector3(0.44, 0.86, z + 0.006), 0.05, Color(0.07, 0.07, 0.07), 10, false)
	_tube("bay_rubber", [Vector3(-0.2, 0.86, -2.02), Vector3(-0.19, 0.9, -1.95), Vector3(-0.15, 0.86, -1.86), Vector3(-0.12, 0.8, -1.8)], 0.024, RUBBER, 8)
	_cyl("bay_metal", Vector3(-0.12, 0.79, -1.82), Vector3(-0.12, 0.79, -1.78), 0.03, ALU, 8)
	_tube("bay_rubber", [Vector3(0.3, 0.45, -2.03), Vector3(0.32, 0.42, -1.9), Vector3(0.3, 0.48, -1.8)], 0.022, RUBBER, 8)
	_cyl("bay_plastic", Vector3(-0.42, 0.78, -1.3), Vector3(-0.42, 0.78, -1.4), 0.13, Color(0.07, 0.07, 0.075), 12)
	for k in 3:
		_cyl("bay_metal", Vector3(-0.42, 0.78, -1.318 - k * 0.03), Vector3(-0.42, 0.78, -1.322 - k * 0.03), 0.133, Color(0.1, 0.1, 0.1), 12, false)
	_cyl("bay_metal", Vector3(-0.42, 0.78, -1.4), Vector3(-0.42, 0.78, -1.53), 0.03, ALU, 10)
	_span("bay_plastic", Vector3(-0.46, 0.81, -1.5), Vector3(-0.38, 0.87, -1.42), Color(0.78, 0.72, 0.5))
	_span("bay_plastic", Vector3(-0.459, 0.83, -1.499), Vector3(-0.381, 0.845, -1.421), Color(0.62, 0.52, 0.2))
	_cyl("bay_plastic", Vector3(-0.42, 0.87, -1.46), Vector3(-0.42, 0.89, -1.46), 0.022, Color(0.06, 0.06, 0.06), 10)
	_tube("bay_metal", [Vector3(-0.44, 0.76, -1.52), Vector3(-0.5, 0.7, -1.55), Vector3(-0.58, 0.66, -1.5)], 0.005, STEEL, 5)
	_tube("bay_metal", [Vector3(-0.4, 0.76, -1.52), Vector3(-0.46, 0.66, -1.58), Vector3(-0.58, 0.6, -1.55)], 0.005, STEEL, 5)
	_span("bay_plastic", Vector3(0.48, 0.78, -1.44), Vector3(0.6, 0.93, -1.31), Color(0.82, 0.82, 0.78))
	_span("bay_plastic", Vector3(0.481, 0.82, -1.439), Vector3(0.599, 0.84, -1.311), Color(0.85, 0.45, 0.6))
	_cyl("bay_plastic", Vector3(0.54, 0.93, -1.375), Vector3(0.54, 0.955, -1.375), 0.028, Color(0.12, 0.12, 0.12), 12)
	_tube("bay_rubber", [Vector3(0.5, 0.8, -1.44), Vector3(0.46, 0.76, -1.5), Vector3(0.43, 0.72, -1.56)], 0.009, RUBBER, 6)
	_span("bay_plastic", Vector3(0.44, 0.78, -1.56), Vector3(0.56, 0.88, -1.42), Color(0.06, 0.06, 0.065))
	_span("bay_plastic", Vector3(0.438, 0.88, -1.562), Vector3(0.562, 0.895, -1.418), Color(0.09, 0.09, 0.095))
	_tube("bay_plastic", [Vector3(0.44, 0.8, -1.49), Vector3(0.3, 0.72, -1.42), Vector3(0.0, 0.7, -1.4), Vector3(-0.3, 0.72, -1.42), Vector3(-0.56, 0.62, -1.8)], 0.013, Color(0.04, 0.04, 0.04), 6)
	_cyl("bay_metal", Vector3(0.1, 0.84, -1.84), Vector3(0.1, 0.9, -1.84), 0.006, STEEL, 5)
	_cyl("bay_plastic", Vector3(0.1, 0.9, -1.84), Vector3(0.1, 0.92, -1.84), 0.02, Color(0.95, 0.55, 0.05), 10)
	_span("bay_plastic", Vector3(-0.66, 0.4, -1.31), Vector3(0.66, 0.93, -1.29), Color(0.06, 0.06, 0.06))
	var cb =  Basis(Vector3.RIGHT, atan2(0.15, 0.31))
	_box("bay_plastic", Vector3(0.0, 0.995, -1.155), Vector3(1.4, 0.025, 0.345), Color(0.07, 0.07, 0.075), cb)
	for k in 8:
		var x =  -0.525 + k * 0.15
		_box("bay_plastic", Vector3(x, 1.01, -1.155), Vector3(0.1, 0.01, 0.2), Color(0.025, 0.025, 0.025), cb)


func _trunk() -> void :
	_span("bay_carpet", Vector3( - TRUNK_HALF, FLOOR_Y - 0.03, TRUNK_FRONT), Vector3(TRUNK_HALF, FLOOR_Y, TRUNK_BACK), CARPET, [Vector2i(1, -1)])
	_span("bay_carpet", Vector3(-0.5, FLOOR_Y, 1.75), Vector3(0.5, FLOOR_Y + 0.004, 2.4), Color(0.17, 0.17, 0.18), [Vector2i(1, -1)])
	_span("bay_rubber", Vector3(-0.08, FLOOR_Y + 0.004, 2.36), Vector3(0.08, FLOOR_Y + 0.012, 2.4), Color(0.04, 0.04, 0.04))
	var prof =  _arch_profile(TRUNK_FRONT, 12)
	for s in [-1.0, 1.0]:
		var sx: float = s
		_span("bay_carpet", Vector3(TRUNK_HALF - 0.02, FLOOR_Y, TRUNK_FRONT) * Vector3(sx, 1, 1), Vector3(TRUNK_HALF, 1.015, TRUNK_BACK) * Vector3(sx, 1, 1), CARPET)
		_span("paint", Vector3(TRUNK_HALF - 0.02, 1.015, TRUNK_FRONT) * Vector3(sx, 1, 1), Vector3(0.945, 1.025, TRUNK_BACK + 0.04) * Vector3(sx, 1, 1), BODY)
		_cyl("bay_rubber", Vector3(TRUNK_HALF - 0.01, 1.031, TRUNK_FRONT + 0.06) * Vector3(sx, 1, 1), Vector3(TRUNK_HALF - 0.01, 1.031, TRUNK_BACK + 0.02) * Vector3(sx, 1, 1), 0.006, RUBBER, 6)
		var x0 =  ARCH_IN * sx
		var x1 =  TRUNK_HALF * sx
		for i in prof.size() - 1:
			var a =  prof[i]
			var b =  prof[i + 1]
			var o =  Vector3(x0, a.y, a.x)
			var u =  Vector3(0.0, b.y - a.y, b.x - a.x)
			var w =  Vector3(x1 - x0, 0.0, 0.0)
			if sx < 0.0:
				_quad("bay_carpet", o + w, u, - w, CARPET, 0.1)
			else:
				_quad("bay_carpet", o, u, w, CARPET, 0.1)
		var base =  Vector3(x0, FLOOR_Y, prof[0].x)
		for i in prof.size() - 1:
			var a =  Vector3(x0, prof[i].y, prof[i].x)
			var b =  Vector3(x0, prof[i + 1].y, prof[i + 1].x)
			if sx > 0.0:
				_tri("bay_carpet", base, b, a, CARPET)
			else:
				_tri("bay_carpet", base, a, b, CARPET)
		for z in [TRUNK_FRONT + 0.08, TRUNK_BACK - 0.08]:
			var at =  Vector3((TRUNK_HALF - 0.02) * sx, FLOOR_Y + 0.05, z) if z > 2.14 else Vector3((ARCH_IN - 0.02) * sx, FLOOR_Y + 0.05, z)
			_span("bay_metal", at + Vector3(-0.012, -0.03, -0.02), at + Vector3(0.012, 0.0, 0.02), STEEL)
			_cyl("chrome", at + Vector3(0.0, 0.0, -0.015), at + Vector3(0.0, 0.0, 0.015), 0.012, STEEL, 6, false)
	_span("bay_carpet", Vector3( - TRUNK_HALF, FLOOR_Y, TRUNK_FRONT - 0.03), Vector3(TRUNK_HALF, 1.1, TRUNK_FRONT), CARPET)
	_span("paint", Vector3( - TRUNK_HALF, 1.1, TRUNK_FRONT - 0.06), Vector3(TRUNK_HALF, 1.12, TRUNK_FRONT), BODY)
	_span("paint", Vector3( - TRUNK_HALF, FLOOR_Y - 0.03, TRUNK_BACK), Vector3(TRUNK_HALF, 0.95, TRUNK_BACK + 0.09), BODY)
	_span("bay_carpet", Vector3( - TRUNK_HALF, FLOOR_Y - 0.03, TRUNK_BACK + 0.09), Vector3(TRUNK_HALF, 0.95, TRUNK_BACK + 0.096), Color(0.11, 0.1, 0.1))
	_span("bay_plastic", Vector3( - TRUNK_HALF, 0.95, TRUNK_BACK - 0.03), Vector3(TRUNK_HALF, 0.985, TRUNK_BACK + 0.09), Color(0.07, 0.07, 0.075))
	_cyl("bay_rubber", Vector3( - TRUNK_HALF + 0.01, 0.995, TRUNK_BACK + 0.06), Vector3(TRUNK_HALF - 0.01, 0.995, TRUNK_BACK + 0.06), 0.009, RUBBER, 6)
	_span("bay_plastic", Vector3(-0.06, 0.91, TRUNK_BACK - 0.05), Vector3(0.06, 0.95, TRUNK_BACK), Color(0.1, 0.1, 0.1))
	_tube("chrome", [Vector3(-0.025, 0.985, TRUNK_BACK + 0.01), Vector3(-0.025, 1.015, TRUNK_BACK + 0.01), Vector3(0.025, 1.015, TRUNK_BACK + 0.01), Vector3(0.025, 0.985, TRUNK_BACK + 0.01)], 0.005, STEEL, 6)
	for s in [-1.0, 1.0]:
		var sx: float = s
		_span("bay_plastic", Vector3(0.54, 0.66, TRUNK_BACK - 0.07) * Vector3(sx, 1, 1), Vector3(0.84, 0.9, TRUNK_BACK) * Vector3(sx, 1, 1), Color(0.06, 0.06, 0.065))
		for k in 3:
			_bolt(Vector3((0.58 + k * 0.11) * sx, 0.72 + (k % 2) * 0.12, TRUNK_BACK - 0.07), Vector3.BACK * -1.0, 0.01)
		_span("bay_plastic", Vector3(0.66, 0.74, TRUNK_BACK - 0.1) * Vector3(sx, 1, 1), Vector3(0.72, 0.79, TRUNK_BACK - 0.07) * Vector3(sx, 1, 1), Color(0.35, 0.35, 0.36))
		_tube("bay_rubber", [Vector3(0.69 * sx, 0.765, TRUNK_BACK - 0.1), Vector3(0.75 * sx, 0.7, TRUNK_BACK - 0.14), Vector3(0.86 * sx, 0.68, TRUNK_BACK - 0.2)], 0.007, RUBBER, 5)
	var tb =  Basis(Vector3.UP, 0.04)
	_box("bay_plastic", Vector3(0.885, 0.75, 2.3), Vector3(0.05, 0.3, 0.48), Color(0.6, 0.07, 0.06), tb)
	_box("bay_plastic", Vector3(0.858, 0.75, 2.3), Vector3(0.006, 0.2, 0.06), Color(0.85, 0.85, 0.82), tb)
	_span("bay_rubber", Vector3(0.84, 0.88, 2.2), Vector3(0.92, 0.9, 2.23), Color(0.08, 0.08, 0.08))
	_span("bay_rubber", Vector3(0.84, 0.88, 2.37), Vector3(0.92, 0.9, 2.4), Color(0.08, 0.08, 0.08))


func _build() -> ArrayMesh:
	var m =  ArrayMesh.new()
	for kind: String in _v:
		var src_v: Array = _v[kind]
		var src_n: Array = _n[kind]
		var src_c: Array = _c[kind]
		var src_uv: Array = _uv[kind]
		var seen =  {}
		var pv =  PackedVector3Array()
		var pn =  PackedVector3Array()
		var pc =  PackedColorArray()
		var pu =  PackedVector2Array()
		var idx =  PackedInt32Array()
		for i in src_v.size():
			var key =  [src_v[i], src_n[i], src_c[i], src_uv[i]]
			var at: int = seen.get(key, -1)
			if at < 0:
				at = pv.size()
				seen[key] = at
				pv.append(src_v[i])
				pn.append(src_n[i])
				pc.append(src_c[i])
				pu.append(src_uv[i])
			idx.append(at)
		var arr =  []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pv
		arr[Mesh.ARRAY_NORMAL] = pn
		arr[Mesh.ARRAY_COLOR] = pc
		arr[Mesh.ARRAY_TEX_UV] = pu
		arr[Mesh.ARRAY_INDEX] = idx
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var tag =  StandardMaterial3D.new()
		tag.resource_name = kind
		m.surface_set_material(m.get_surface_count() - 1, tag)
	return m
