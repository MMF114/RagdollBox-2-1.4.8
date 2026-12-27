class_name MapShapes
extends RefCounted

const TYPES =  ["cylinder", "sphere", "cone", "hex", "ramp", "triangle", 
	"torus", "capsule", "stairs", "arch", "halfarch", "tube", "halfcyl", "pyramid"]
const SPECS =  {
	"cylinder": {"seg": [24, 3, 128], "top": [1.0, 0.0, 1.0], "bottom": [1.0, 0.0, 1.0], "arc": [360.0, 1.0, 360.0]}, 
	"cone": {"seg": [24, 3, 128], "arc": [360.0, 1.0, 360.0]}, 
	"sphere": {"seg": [24, 3, 128], "rings": [16, 2, 64]}, 
	"torus": {"seg": [32, 3, 128], "sides": [12, 3, 64], "thick": [0.4, 0.05, 1.0], "arc": [360.0, 1.0, 360.0]}, 
	"capsule": {"seg": [24, 3, 128], "rings": [8, 1, 32], "cap": [0.25, 0.01, 0.5]}, 
	"stairs": {"steps": [4, 1, 64]}, 
	"arch": {"seg": [16, 2, 128], "thick": [0.3, 0.02, 0.98]}, 
	"halfarch": {"seg": [8, 1, 64], "thick": [0.3, 0.02, 0.98]}, 
	"tube": {"seg": [24, 3, 128], "thick": [0.2, 0.02, 0.98], "arc": [360.0, 1.0, 360.0]}, 
	"halfcyl": {"seg": [16, 2, 128]}, 
	"pyramid": {"sides": [4, 3, 64], "top": [0.0, 0.0, 1.0]}, 
}
const FULL =  359.999

static var _cache =  {}


static func has(type: String) -> bool:
	return TYPES.has(type)


static func params(obj: Dictionary) -> Dictionary:
	return params_of(str(obj.get("type", "")), obj.get("shape"))


static func params_of(type: String, raw: Variant) -> Dictionary:
	var spec: Dictionary = SPECS.get(type, {})
	var given: Dictionary = raw if raw is Dictionary else {}
	var out =  {}
	for k in spec:
		var s: Array = spec[k]
		var v =  clampf(MapBuilder.num_of(given.get(k), float(s[0])), float(s[1]), float(s[2]))
		out[k] = roundi(v) if s[0] is int else v
	return out


static func arrays(type: String, p: Dictionary) -> Array:
	var key =  type + JSON.stringify(p)
	if _cache.has(key):
		return _cache[key]
	var a: Array
	match type:
		"cylinder":
			a = _cylinder(0.5 * p.top, 0.5 * p.bottom, p.seg, p.arc)
		"cone":
			a = _cylinder(0.0, 0.5, p.seg, p.arc)
		"hex":
			a = _cylinder(0.5, 0.5, 6, 360.0)
		"sphere":
			a = _sphere(0.5, p.seg, p.rings)
		"ramp":
			a = _prism([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5)])
		"triangle":
			a = _prism([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.0, 0.5)])
		"torus":
			a = _torus(p.seg, p.sides, p.thick, p.arc).arrays()
		"capsule":
			a = _capsule(p.seg, p.rings, p.cap).arrays()
		"stairs":
			a = _stairs(p.steps).arrays()
		"arch":
			a = _arch(p.seg, p.thick).arrays()
		"halfarch":
			a = _halfarch(p.seg, p.thick).arrays()
		"tube":
			a = _tube(p.seg, p.thick, p.arc).arrays()
		"halfcyl":
			a = _halfcyl(p.seg).arrays()
		"pyramid":
			a = _pyramid(p.sides, p.top).arrays()
	_cache[key] = a
	return a


static func faceted(type: String, p: Dictionary) -> Array:
	var key =  "flat|" + type + JSON.stringify(p)
	if _cache.has(key):
		return _cache[key]
	var src =  arrays(type, p)
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var suv: PackedVector2Array = src[Mesh.ARRAY_TEX_UV]
	var si: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var uv =  PackedVector2Array()
	for t in range(0, si.size(), 3):
		var a =  sv[si[t]]
		var f =  (sv[si[t + 1]] - a).cross(sv[si[t + 2]] - a)
		if f.length_squared() < 1e-12:
			continue
		f = f.normalized()
		if f.dot(sn[si[t]] + sn[si[t + 1]] + sn[si[t + 2]]) < 0.0:
			f = - f
		for k in 3:
			v.append(sv[si[t + k]])
			n.append(f)
			uv.append(suv[si[t + k]])
	var out =  []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = PackedInt32Array()
	_cache[key] = out
	return out


static func hulls(type: String, p: Dictionary) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	match type:
		"cylinder", "cone":
			var arc =  float(p.arc)
			if arc < 180.0 + 0.001:
				out.append(arrays(type, p)[Mesh.ARRAY_VERTEX])
				return out
			var rt =  0.5 * float(p.top) if type == "cylinder" else 0.0
			var rb =  0.5 * float(p.bottom) if type == "cylinder" else 0.5
			for i in int(p.seg):
				var pts =  PackedVector3Array([Vector3(0, 0.5, 0), Vector3(0, -0.5, 0)])
				for t in [_theta(i, p.seg, arc), _theta(i + 1, p.seg, arc)]:
					pts.append(Vector3(rt * sin(t), 0.5, rt * cos(t)))
					pts.append(Vector3(rb * sin(t), -0.5, rb * cos(t)))
				out.append(pts)
		"tube":
			var ri =  0.5 * (1.0 - float(p.thick))
			for i in int(p.seg):
				var pts =  PackedVector3Array()
				for t in [_theta(i, p.seg, p.arc), _theta(i + 1, p.seg, p.arc)]:
					for r in [ri, 0.5]:
						pts.append(Vector3(r * sin(t), 0.5, r * cos(t)))
						pts.append(Vector3(r * sin(t), -0.5, r * cos(t)))
				out.append(pts)
		"torus":
			var rh =  0.25 * float(p.thick)
			var rc =  0.5 - rh
			for j in int(p.seg):
				var pts =  PackedVector3Array()
				for t in [_theta(j, p.seg, p.arc), _theta(j + 1, p.seg, p.arc)]:
					for i in int(p.sides):
						var f =  float(i) / int(p.sides) * TAU
						var r =  rc + rh * cos(f)
						pts.append(Vector3(r * sin(t), 0.5 * sin(f), r * cos(t)))
				out.append(pts)
		"arch":
			var rix =  0.5 * (1.0 - float(p.thick))
			var riy =  1.0 - float(p.thick)
			for k in int(p.seg):
				var pts =  PackedVector3Array()
				for f in [float(k) / int(p.seg) * PI, float(k + 1) / int(p.seg) * PI]:
					for e in [Vector2(0.5, 1.0), Vector2(rix, riy)]:
						for z in [0.5, -0.5]:
							pts.append(Vector3(e.x * cos(f), -0.5 + e.y * sin(f), z))
				out.append(pts)
		"halfarch":
			var k =  1.0 - float(p.thick)
			for i in int(p.seg):
				var pts =  PackedVector3Array()
				for f in [float(i) / int(p.seg) * PI * 0.5, float(i + 1) / int(p.seg) * PI * 0.5]:
					for r in [1.0, k]:
						for z in [0.5, -0.5]:
							pts.append(Vector3(-0.5 + r * cos(f), -0.5 + r * sin(f), z))
				out.append(pts)
		"stairs":
			var n =  int(p.steps)
			for i in n:
				var x0 =  -0.5 + float(i) / n
				var x1 =  -0.5 + float(i + 1) / n
				var top =  -0.5 + float(i + 1) / n
				var pts =  PackedVector3Array()
				for x in [x0, x1]:
					for y in [-0.5, top]:
						for z in [-0.5, 0.5]:
							pts.append(Vector3(x, y, z))
				out.append(pts)
		_:
			out.append(arrays(type, p)[Mesh.ARRAY_VERTEX])
	return out


static func volume(type: String, p: Dictionary) -> float:
	match type:
		"sphere":
			return PI / 6.0
		"cylinder":
			var rt =  0.5 * float(p.top)
			var rb =  0.5 * float(p.bottom)
			return PI / 3.0 * (rt * rt + rt * rb + rb * rb) * float(p.arc) / 360.0
		"hex":
			return PI / 4.0
		"cone":
			return PI / 12.0 * float(p.arc) / 360.0
		"ramp", "triangle":
			return 0.5
		"torus":
			var rh =  0.25 * float(p.thick)
			return 2.0 * PI * PI * (0.5 - rh) * rh * 0.5 * float(p.arc) / 360.0
		"capsule":
			var hc =  float(p.cap)
			return PI / 4.0 * (1.0 - 2.0 * hc) + PI / 3.0 * hc
		"stairs":
			return float(int(p.steps) + 1) / (2.0 * int(p.steps))
		"arch", "halfarch":
			var k =  1.0 - float(p.thick)
			return PI / 4.0 * (1.0 - k * k)
		"tube":
			var k =  1.0 - float(p.thick)
			return PI / 4.0 * (1.0 - k * k) * float(p.arc) / 360.0
		"halfcyl":
			return PI / 4.0
		"pyramid":
			var t =  float(p.top)
			return _area(_base(p.sides)) * (1.0 + t + t * t) / 3.0
	return 1.0


static func inside(type: String, p: Dictionary, u: Vector3) -> bool:
	var r =  Vector2(u.x, u.z).length()
	var ang =  fposmod(atan2(u.x, u.z), TAU)
	match type:
		"sphere":
			return u.length() <= 0.5
		"cylinder":
			return r <= lerpf(0.5 * float(p.bottom), 0.5 * float(p.top), u.y + 0.5) and ang <= deg_to_rad(p.arc)
		"hex":
			return r <= 0.5
		"cone":
			return r <= 0.5 * (0.5 - u.y) and ang <= deg_to_rad(p.arc)
		"ramp":
			return u.y <= u.x
		"triangle":
			return u.y <= 0.5 - 2.0 * absf(u.x)
		"torus":
			var rh =  0.25 * float(p.thick)
			var dr =  (r - (0.5 - rh)) / rh
			return dr * dr + 4.0 * u.y * u.y <= 1.0 and ang <= deg_to_rad(p.arc)
		"capsule":
			var half =  0.5 - float(p.cap)
			if absf(u.y) <= half:
				return r <= 0.5
			var dy =  (absf(u.y) - half) / float(p.cap)
			return 4.0 * r * r + dy * dy <= 1.0
		"stairs":
			return u.y <= -0.5 + float(floori((u.x + 0.5) * int(p.steps)) + 1) / int(p.steps)
		"arch":
			var k =  1.0 - float(p.thick)
			var o =  4.0 * u.x * u.x + (u.y + 0.5) * (u.y + 0.5)
			return o <= 1.0 and o >= k * k
		"halfarch":
			var k =  1.0 - float(p.thick)
			var o =  (u.x + 0.5) * (u.x + 0.5) + (u.y + 0.5) * (u.y + 0.5)
			return o <= 1.0 and o >= k * k
		"tube":
			return r >= 0.5 * (1.0 - float(p.thick)) and r <= 0.5 and ang <= deg_to_rad(p.arc)
		"halfcyl":
			return 4.0 * u.x * u.x + (u.y + 0.5) * (u.y + 0.5) <= 1.0
		"pyramid":
			var s =  0.5 * lerpf(1.0, float(p.top), u.y + 0.5)
			return absf(u.x) <= s and absf(u.z) <= s and (int(p.sides) == 4 or r <= s)
	return true


static func _theta(i: int, seg: int, arc: float) -> float:
	return float(i) / seg * deg_to_rad(arc)


static func _cylinder(top: float, bottom: float, segs: int, arc_deg: float) -> Array:
	var arc =  deg_to_rad(arc_deg)
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var uv =  PackedVector2Array()
	var idx =  PackedInt32Array()
	var slope =  bottom - top
	for row in 2:
		var r =  lerpf(top, bottom, float(row))
		for i in segs + 1:
			var u =  float(i) / segs
			var t =  u * arc
			v.append(Vector3(r * sin(t), 0.5 - row, r * cos(t)))
			n.append(Vector3(sin(t), slope, cos(t)).normalized())
			uv.append(Vector2(u, float(row)))
	for i in segs:
		var a =  i
		var b =  segs + 1 + i
		var c =  b + 1
		var d =  a + 1
		if top > 0.0:
			idx.append_array([a, d, b])
		if bottom > 0.0:
			idx.append_array([b, d, c])
	for cap in [[top, 1.0], [bottom, -1.0]]:
		var r: float = cap[0]
		var sign: float = cap[1]
		if r <= 0.0:
			continue
		var centre =  v.size()
		for i in segs:
			v.append(Vector3(0.0, 0.5 * sign, 0.0))
			n.append(Vector3(0.0, sign, 0.0))
			uv.append(Vector2(0.5, 0.5))
		var rim =  v.size()
		for i in segs + 1:
			var t =  float(i) / segs * arc
			v.append(Vector3(r * sin(t), 0.5 * sign, r * cos(t)))
			n.append(Vector3(0.0, sign, 0.0))
			uv.append(Vector2(cos(t) * 0.5 + 0.5, 0.5 - sin(t) * 0.5 * sign))
		for i in segs:
			if sign > 0.0:
				idx.append_array([rim + i, centre + i, rim + i + 1])
			else:
				idx.append_array([rim + i + 1, centre + i, rim + i])
	var m =  Builder.new()
	m.v = v
	m.n = n
	m.uv = uv
	m.idx = idx
	if arc_deg < FULL:
		_cut(m, 0.0, top, bottom, 0.0, -1.0)
		_cut(m, 0.0, top, bottom, arc, 1.0)
	return m.arrays()


static func _sphere(radius: float, w: int, h: int) -> Array:
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var uv =  PackedVector2Array()
	var idx =  PackedInt32Array()
	for iy in h + 1:
		var fv =  float(iy) / h
		var shift =  0.0
		if iy == 0:
			shift = 0.5 / w
		elif iy == h:
			shift = -0.5 / w
		for ix in w + 1:
			var fu =  float(ix) / w
			var p =  Vector3( - cos(fu * TAU) * sin(fv * PI), cos(fv * PI), sin(fu * TAU) * sin(fv * PI))
			v.append(p * radius)
			n.append(p.normalized() if p.length() > 0.0 else Vector3(0.0, signf(p.y), 0.0))
			uv.append(Vector2(fu + shift, fv))
	for iy in h:
		for ix in w:
			var a =  iy * (w + 1) + ix + 1
			var b =  iy * (w + 1) + ix
			var c =  (iy + 1) * (w + 1) + ix
			var d =  (iy + 1) * (w + 1) + ix + 1
			if iy != 0:
				idx.append_array([a, d, b])
			if iy != h - 1:
				idx.append_array([b, d, c])
	var m =  Builder.new()
	m.v = v
	m.n = n
	m.uv = uv
	m.idx = idx
	return m.arrays()


static func _prism(profile: Array) -> Array:
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var uv =  PackedVector2Array()
	var idx =  PackedInt32Array()
	for side in [1.0, -1.0]:
		var base =  v.size()
		for p in profile:
			v.append(Vector3(p.x, p.y, 0.5 * side))
			n.append(Vector3(0, 0, side))
			uv.append(Vector2(p.x + 0.5, 0.5 - p.y))
		for k in range(1, profile.size() - 1):
			if side > 0.0:
				idx.append_array([base, base + k + 1, base + k])
			else:
				idx.append_array([base, base + k, base + k + 1])
	for k in range(profile.size()):
		var a: Vector2 = profile[k]
		var b: Vector2 = profile[(k + 1) % profile.size()]
		var out =  Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		var len =  a.distance_to(b)
		var base =  v.size()
		for c in [[a, -0.5, 0.0], [b, -0.5, len], [b, 0.5, len], [a, 0.5, 0.0]]:
			v.append(Vector3(c[0].x, c[0].y, c[1]))
			n.append(out)
			uv.append(Vector2(c[2], 0.5 - c[1]))
		idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	var m =  Builder.new()
	m.v = v
	m.n = n
	m.uv = uv
	m.idx = idx
	return m.arrays()


class Builder:
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var uv =  PackedVector2Array()
	var idx =  PackedInt32Array()

	func vert(p: Vector3, nrm: Vector3, u: float, w: float) -> int:
		v.append(p)
		n.append(nrm)
		uv.append(Vector2(u, 1.0 - w))
		return v.size() - 1

	func quad(a: int, b: int, c: int, d: int) -> void :
		idx.append_array([a, c, b, a, d, c])

	func tri(a: int, b: int, c: int) -> void :
		idx.append_array([a, c, b])

	func arrays() -> Array:
		var out =  []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = v
		out[Mesh.ARRAY_NORMAL] = n
		out[Mesh.ARRAY_TEX_UV] = uv
		out[Mesh.ARRAY_INDEX] = idx
		return out


static func _cut(m: Builder, rin: float, rt: float, rb: float, t: float, sign: float) -> void :
	var s =  sin(t)
	var c =  cos(t)
	var nrm =  Vector3(c, 0.0, - s) * sign
	var a =  m.vert(Vector3(rin * s, 0.5, rin * c), nrm, rin * 2.0, 1.0)
	var b =  m.vert(Vector3(rt * s, 0.5, rt * c), nrm, rt * 2.0, 1.0)
	var cc =  m.vert(Vector3(rb * s, -0.5, rb * c), nrm, rb * 2.0, 0.0)
	var d =  m.vert(Vector3(rin * s, -0.5, rin * c), nrm, rin * 2.0, 0.0)
	if sign > 0.0:
		m.quad(a, b, cc, d)
	else:
		m.quad(a, d, cc, b)


static func _torus(seg: int, sides: int, thick: float, arc_deg: float) -> Builder:
	var m =  Builder.new()
	var arc =  deg_to_rad(arc_deg)
	var rh =  0.25 * thick
	var rc =  0.5 - rh
	for j in seg + 1:
		var t =  float(j) / seg * arc
		var s =  sin(t)
		var c =  cos(t)
		for i in sides + 1:
			var f =  float(i) / sides * TAU
			var r =  rc + rh * cos(f)
			var nn =  Vector2(cos(f) / rh, sin(f) / 0.5).normalized()
			m.vert(Vector3(r * s, 0.5 * sin(f), r * c), Vector3(nn.x * s, nn.y, nn.x * c), float(j) / seg, float(i) / sides)
	for j in seg:
		for i in sides:
			var a =  j * (sides + 1) + i
			var b =  (j + 1) * (sides + 1) + i
			m.quad(a, b, b + 1, a + 1)
	if arc_deg < FULL:
		for end in [[0.0, -1.0], [arc, 1.0]]:
			var t: float = end[0]
			var sign: float = end[1]
			var s =  sin(t)
			var c =  cos(t)
			var nrm =  Vector3(c, 0.0, - s) * sign
			var centre =  m.vert(Vector3(rc * s, 0.0, rc * c), nrm, 0.5, 0.5)
			var ring =  -1
			for i in sides + 1:
				var f =  float(i) / sides * TAU
				var r =  rc + rh * cos(f)
				var k =  m.vert(Vector3(r * s, 0.5 * sin(f), r * c), nrm, 0.5 + 0.5 * cos(f), 0.5 + 0.5 * sin(f))
				if i == 0:
					ring = k
			for i in sides:
				if sign > 0.0:
					m.tri(centre, ring + i + 1, ring + i)
				else:
					m.tri(centre, ring + i, ring + i + 1)
	return m


static func _capsule(seg: int, rings: int, cap: float) -> Builder:
	var m =  Builder.new()
	var half =  0.5 - cap
	var rows =  0
	for hemi in 2:
		for k in rings + 1:
			var al =  (float(k) / rings + hemi) * PI * 0.5
			var r =  0.5 * sin(al)
			var y =  (half if hemi == 0 else - half) + cap * cos(al)
			var nn =  Vector2(sin(al) / 0.5, cos(al) / cap).normalized()
			for i in seg + 1:
				var t =  float(i) / seg * TAU
				m.vert(Vector3(r * sin(t), y, r * cos(t)), Vector3(nn.x * sin(t), nn.y, nn.x * cos(t)), float(i) / seg, y + 0.5)
			rows += 1
	for row in rows - 1:
		for i in seg:
			var a =  row * (seg + 1) + i
			var b =  (row + 1) * (seg + 1) + i
			m.quad(a, b, b + 1, a + 1)
	return m


static func _tube(seg: int, thick: float, arc_deg: float) -> Builder:
	var m =  Builder.new()
	var arc =  deg_to_rad(arc_deg)
	var ri =  0.5 * (1.0 - thick)
	for wall in [[0.5, 1.0], [ri, -1.0]]:
		var r: float = wall[0]
		var out: float = wall[1]
		var base =  m.v.size()
		for row in 2:
			for i in seg + 1:
				var t =  float(i) / seg * arc
				m.vert(Vector3(r * sin(t), 0.5 - row, r * cos(t)), Vector3(sin(t), 0.0, cos(t)) * out, float(i) / seg, 1.0 - row)
		for i in seg:
			var a =  base + i
			var b =  base + seg + 1 + i
			if out > 0.0:
				m.quad(a, b, b + 1, a + 1)
			else:
				m.quad(a, a + 1, b + 1, b)
	for cap in [0.5, -0.5]:
		var base =  m.v.size()
		for i in seg + 1:
			var t =  float(i) / seg * arc
			for r: float in [0.5, ri]:
				var x =  r * sin(t)
				var z =  r * cos(t)
				m.vert(Vector3(x, cap, z), Vector3(0.0, signf(cap), 0.0), x + 0.5, 0.5 - z if cap > 0.0 else z + 0.5)
		for i in seg:
			var o0 =  base + i * 2
			var o1 =  o0 + 2
			if cap > 0.0:
				m.quad(o0, o1, o1 + 1, o0 + 1)
			else:
				m.quad(o0, o0 + 1, o1 + 1, o1)
	if arc_deg < FULL:
		_cut(m, ri, 0.5, 0.5, 0.0, -1.0)
		_cut(m, ri, 0.5, 0.5, arc, 1.0)
	return m


static func _curve(m: Builder, seg: int, rx: float, ry: float, out: float, cx: float = 0.0, span: float = PI) -> int:
	var base =  m.v.size()
	for k in seg + 1:
		var f =  float(k) / seg * span
		var nn =  Vector2(cos(f) / rx, sin(f) / ry).normalized() * out
		for z in [0.5, -0.5]:
			m.vert(Vector3(cx + rx * cos(f), -0.5 + ry * sin(f), z), Vector3(nn.x, nn.y, 0.0), float(k) / seg, z + 0.5)
	for k in seg:
		var f0 =  base + k * 2
		var f1 =  f0 + 2
		if out > 0.0:
			m.quad(f0, f0 + 1, f1 + 1, f1)
		else:
			m.quad(f0, f1, f1 + 1, f0 + 1)
	return base


static func _floor(m: Builder, x0: float, x1: float) -> void :
	var nrm =  Vector3.DOWN
	m.quad(m.vert(Vector3(x1, -0.5, 0.5), nrm, x1 + 0.5, 1.0), m.vert(Vector3(x0, -0.5, 0.5), nrm, x0 + 0.5, 1.0), 
		m.vert(Vector3(x0, -0.5, -0.5), nrm, x0 + 0.5, 0.0), m.vert(Vector3(x1, -0.5, -0.5), nrm, x1 + 0.5, 0.0))


static func _halfcyl(seg: int) -> Builder:
	var m =  Builder.new()
	_curve(m, seg, 0.5, 1.0, 1.0)
	_floor(m, -0.5, 0.5)
	for z in [0.5, -0.5]:
		var nrm =  Vector3(0.0, 0.0, signf(z))
		var centre =  m.vert(Vector3(0.0, -0.5, z), nrm, 0.5, 0.0)
		var rim =  -1
		for k in seg + 1:
			var f =  float(k) / seg * PI
			var x =  0.5 * cos(f)
			var y =  -0.5 + sin(f)
			var i =  m.vert(Vector3(x, y, z), nrm, x + 0.5, y + 0.5)
			if k == 0:
				rim = i
		for k in seg:
			if z > 0.0:
				m.tri(centre, rim + k, rim + k + 1)
			else:
				m.tri(centre, rim + k + 1, rim + k)
	return m


static func _arch(seg: int, thick: float) -> Builder:
	var m =  Builder.new()
	var rix =  0.5 * (1.0 - thick)
	var riy =  1.0 - thick
	_curve(m, seg, 0.5, 1.0, 1.0)
	_curve(m, seg, rix, riy, -1.0)
	_floor(m, rix, 0.5)
	_floor(m, -0.5, - rix)
	for z in [0.5, -0.5]:
		var nrm =  Vector3(0.0, 0.0, signf(z))
		var base =  m.v.size()
		for k in seg + 1:
			var f =  float(k) / seg * PI
			for e: Vector2 in [Vector2(rix, riy), Vector2(0.5, 1.0)]:
				var x =  e.x * cos(f)
				var y =  -0.5 + e.y * sin(f)
				m.vert(Vector3(x, y, z), nrm, x + 0.5, y + 0.5)
		for k in seg:
			var i0 =  base + k * 2
			var i1 =  i0 + 2
			if z > 0.0:
				m.quad(i0, i0 + 1, i1 + 1, i1)
			else:
				m.quad(i0, i1, i1 + 1, i0 + 1)
	return m


static func _halfarch(seg: int, thick: float) -> Builder:
	var m =  Builder.new()
	var k =  1.0 - thick
	_curve(m, seg, 1.0, 1.0, 1.0, -0.5, PI * 0.5)
	_curve(m, seg, k, k, -1.0, -0.5, PI * 0.5)
	_floor(m, -0.5 + k, 0.5)
	var lo =  -0.5 + k
	var side =  Vector3.LEFT
	m.quad(m.vert(Vector3(-0.5, lo, -0.5), side, 0.0, lo + 0.5), m.vert(Vector3(-0.5, lo, 0.5), side, 1.0, lo + 0.5), 
		m.vert(Vector3(-0.5, 0.5, 0.5), side, 1.0, 1.0), m.vert(Vector3(-0.5, 0.5, -0.5), side, 0.0, 1.0))
	for z in [0.5, -0.5]:
		var nrm =  Vector3(0.0, 0.0, signf(z))
		var base =  m.v.size()
		for i in seg + 1:
			var f =  float(i) / seg * PI * 0.5
			for r: float in [k, 1.0]:
				var x =  -0.5 + r * cos(f)
				var y =  -0.5 + r * sin(f)
				m.vert(Vector3(x, y, z), nrm, x + 0.5, y + 0.5)
		for i in seg:
			var i0 =  base + i * 2
			var i1 =  i0 + 2
			if z > 0.0:
				m.quad(i0, i0 + 1, i1 + 1, i1)
			else:
				m.quad(i0, i1, i1 + 1, i0 + 1)
	return m


static func _stairs(n: int) -> Builder:
	var m =  Builder.new()
	for i in n:
		var x0 =  -0.5 + float(i) / n
		var x1 =  -0.5 + float(i + 1) / n
		var top =  -0.5 + float(i + 1) / n
		var low =  -0.5 + float(i) / n
		var up =  Vector3.UP
		m.quad(m.vert(Vector3(x0, top, 0.5), up, 0.0, 1.0), m.vert(Vector3(x1, top, 0.5), up, x1 - x0, 1.0), 
			m.vert(Vector3(x1, top, -0.5), up, x1 - x0, 0.0), m.vert(Vector3(x0, top, -0.5), up, 0.0, 0.0))
		var fwd =  Vector3.LEFT
		m.quad(m.vert(Vector3(x0, low, -0.5), fwd, 0.0, 0.0), m.vert(Vector3(x0, low, 0.5), fwd, 0.0, 1.0), 
			m.vert(Vector3(x0, top, 0.5), fwd, top - low, 1.0), m.vert(Vector3(x0, top, -0.5), fwd, top - low, 0.0))
		for z in [0.5, -0.5]:
			var nrm =  Vector3(0.0, 0.0, signf(z))
			var a =  m.vert(Vector3(x0, -0.5, z), nrm, x0 + 0.5, 0.0)
			var b =  m.vert(Vector3(x1, -0.5, z), nrm, x1 + 0.5, 0.0)
			var c =  m.vert(Vector3(x1, top, z), nrm, x1 + 0.5, top + 0.5)
			var d =  m.vert(Vector3(x0, top, z), nrm, x0 + 0.5, top + 0.5)
			if z > 0.0:
				m.quad(a, b, c, d)
			else:
				m.quad(a, d, c, b)
	var back =  Vector3.RIGHT
	m.quad(m.vert(Vector3(0.5, -0.5, 0.5), back, 0.0, 1.0), m.vert(Vector3(0.5, -0.5, -0.5), back, 0.0, 0.0), 
		m.vert(Vector3(0.5, 0.5, -0.5), back, 1.0, 0.0), m.vert(Vector3(0.5, 0.5, 0.5), back, 1.0, 1.0))
	_floor(m, -0.5, 0.5)
	return m


static func _base(sides: int) -> PackedVector2Array:
	var pts =  PackedVector2Array()
	var mx =  0.0
	var mz =  0.0
	for i in sides:
		var f =  (float(i) + 0.5) / sides * TAU
		var p =  Vector2(sin(f), cos(f))
		mx = maxf(mx, absf(p.x))
		mz = maxf(mz, absf(p.y))
		pts.append(p)
	for i in sides:
		pts[i] = Vector2(pts[i].x * 0.5 / mx, pts[i].y * 0.5 / mz)
	return pts


static func _area(pts: PackedVector2Array) -> float:
	var a =  0.0
	for i in pts.size():
		var p =  pts[i]
		var q =  pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5


static func _pyramid(sides: int, top: float) -> Builder:
	var m =  Builder.new()
	var base =  _base(sides)
	for i in sides:
		var p0 =  base[i]
		var p1 =  base[(i + 1) % sides]
		var b0 =  Vector3(p0.x, -0.5, p0.y)
		var b1 =  Vector3(p1.x, -0.5, p1.y)
		var t0 =  Vector3(p0.x * top, 0.5, p0.y * top)
		var t1 =  Vector3(p1.x * top, 0.5, p1.y * top)
		var nrm =  (b1 - b0).cross((t0 + t1) * 0.5 - b0).normalized()
		var mid =  (b0 + b1) * 0.5
		if nrm.x * mid.x + nrm.z * mid.z < 0.0:
			nrm = - nrm
		m.quad(m.vert(t0, nrm, 0.0, 1.0), m.vert(b0, nrm, 0.0, 0.0), m.vert(b1, nrm, 1.0, 0.0), m.vert(t1, nrm, 1.0, 1.0))
	for cap in [-0.5, 0.5]:
		var k =  1.0 if cap < 0.0 else top
		if k <= 0.0:
			continue
		var nrm =  Vector3(0.0, signf(cap), 0.0)
		var centre =  m.vert(Vector3(0.0, cap, 0.0), nrm, 0.5, 0.5)
		var ring =  -1
		for i in sides:
			var x =  base[i].x * k
			var z =  base[i].y * k
			var j =  m.vert(Vector3(x, cap, z), nrm, x + 0.5, z + 0.5 if cap < 0.0 else 0.5 - z)
			if i == 0:
				ring = j
		for i in sides:
			var a =  ring + i
			var b =  ring + (i + 1) % sides
			if cap < 0.0:
				m.tri(centre, b, a)
			else:
				m.tri(centre, a, b)
	return m
