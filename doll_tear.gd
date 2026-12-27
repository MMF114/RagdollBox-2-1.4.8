class_name DollTear
extends RefCounted

const SHADER =  preload("res://resources/fx/shaders/doll_tear.gdshader")
const SIDES =  6
const RINGS =  7
const FAR =  45.0
const ROOT_IN =  0.004
const SKIN_SHOW =  0.3
const SINEW =  Color8(128, 44, 46)
const GUT =  [Color8(176, 86, 86), Color8(150, 60, 62)]
const RECOIL =  0.75
const VESSEL =  [Color8(150, 24, 28), Color8(84, 22, 44)]
const WINDPIPE =  Color8(170, 98, 92)
const NECK =  0.34
const NECK_K =  0.1
const NECK_MAX =  0.8
const SNAP_FIRST =  0.03
const HOLD =  2
const DAMP =  0.9
const GRAVITY =  9.8
const SWING =  0.75
const REST =  0.6
const SNAP_ML =  2.5
const SNAP_GAP =  0.07
const SNAP_DB =  -7.0
const TRUNK_KIT =  {
	"waist": [["gut", 3]], 
	"chestL": [["gut", 2], ["vessel", 1]], 
	"chestU": [["vessel", 2], ["pipe", 1]], 
	"neck": [["vessel", 2], ["pipe", 1]], 
	"head": [["vessel", 2], ["pipe", 1]], 
}

static var _unit: ArrayMesh
static var _mat: ShaderMaterial

var ragdoll: Ragdoll
var _joints: Dictionary = {}
var _calm =  0.0
var _last_snap =  -1.0
var _clock =  0.0


func _init(doll: Ragdoll) -> void :
	ragdoll = doll


static func unit() -> ArrayMesh:
	if _unit != null:
		return _unit
	var rng =  RandomNumberGenerator.new()
	rng.seed = 7421
	var rings: Array = []
	for r in RINGS:
		var t =  float(r) / float(RINGS - 1)
		var k =  rng.randf_range(0.82, 1.12) if r > 0 and r < RINGS - 1 else 1.0
		var off =  Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07)) if r > 0 and r < RINGS - 1 else Vector2.ZERO
		var ring: PackedVector3Array = []
		for s in SIDES:
			var a =  TAU * float(s) / float(SIDES)
			ring.append(Vector3(cos(a) * 0.5 * k + off.x, t, sin(a) * 0.5 * k + off.y))
		rings.append(ring)
	var v =  PackedVector3Array()
	var n =  PackedVector3Array()
	var uv =  PackedVector2Array()
	var col =  PackedColorArray()
	for r in RINGS - 1:
		var t0 =  float(r) / float(RINGS - 1)
		var t1 =  float(r + 1) / float(RINGS - 1)
		var a: PackedVector3Array = rings[r]
		var b: PackedVector3Array = rings[r + 1]
		for s in SIDES:
			var s1 =  (s + 1) % SIDES
			var shade =  1.0 - 0.22 * sin((t0 + t1) * 0.5 * PI) - (0.1 if (r + s) % 2 == 0 else 0.0)
			var c =  Color(shade, shade, shade)
			var quad =  [a[s], b[s], b[s1], a[s], b[s1], a[s1]]
			var ts =  [t0, t1, t1, t0, t1, t0]
			var fn =  ((b[s] - a[s]).cross(a[s1] - a[s])).normalized()
			for i in 6:
				v.append(quad[i])
				n.append(fn)
				uv.append(Vector2(0.0, ts[i]))
				col.append(c)
	for cap in 2:
		var ring: PackedVector3Array = rings[0 if cap == 0 else RINGS - 1]
		var y =  0.0 if cap == 0 else 1.0
		var fn =  Vector3.DOWN if cap == 0 else Vector3.UP
		for s in SIDES:
			var s1 =  (s + 1) % SIDES
			var tri =  [Vector3(0.0, y, 0.0), ring[s1], ring[s]] if cap == 0 else [Vector3(0.0, y, 0.0), ring[s], ring[s1]]
			for p: Vector3 in tri:
				v.append(p)
				n.append(fn)
				uv.append(Vector2(0.0, y))
				col.append(Color(0.7, 0.7, 0.7))
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = col
	_unit = ArrayMesh.new()
	_unit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_unit.custom_aabb = AABB(Vector3(-2.0, -2.0, -2.0), Vector3(4.0, 4.0, 4.0))
	return _unit


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	return _mat


func any() -> bool:
	return not _joints.is_empty()


func stir() -> void :
	_calm = 0.0


func clear() -> void :
	for child in _joints:
		var node: Node = _joints[child].node
		if is_instance_valid(node):
			node.queue_free()
	_joints.clear()


func drop(child: String) -> void :
	if not _joints.has(child):
		return
	var node: Node = _joints[child].node
	if is_instance_valid(node):
		node.queue_free()
	_joints.erase(child)


func sync() -> bool:
	if ragdoll == null or ragdoll.limbs == null or Net.dedicated or ragdoll.avatar == null or DollStumps.clean():
		clear()
		return false
	for child: String in _joints.keys():
		var parent: String = _joints[child].parent
		if ragdoll.gone_parts.has(child) or ragdoll.gone_parts.has(parent) or not ragdoll.bodies.has(child)\
		or not (ragdoll.half_at.has(child) or ragdoll.cut_at.has(child)):
			var node: Node = _joints[child].node
			if is_instance_valid(node):
				node.queue_free()
			_joints.erase(child)
	for child: String in ragdoll.half_at:
		if not _joints.has(child) and (int(ragdoll.limbs.stumps.seeds.get(child, 0)) & 2) == 0:
			_open(child)
	_calm = 0.0
	return not _joints.is_empty()


func rip(child: String) -> void :
	if ragdoll == null or ragdoll.limbs == null or Net.dedicated or ragdoll.avatar == null or DollStumps.clean():
		return
	if _joints.has(child) or not ragdoll.cut_at.has(child) or ragdoll.gone_parts.has(child):
		return
	var parent: String = DollRig.PARENT.get(child, "")
	if parent == "" or ragdoll.gone_parts.has(parent):
		return
	_open(child)
	_calm = 0.0


func _point(f: Dictionary, u: float, v: float, inset: float) -> Vector3:
	var p =  Vector3.ZERO
	p[int(f.ax)] = float(f.d) - float(f.sgn) * inset
	p[int(f.ua)] = (f.centre as Vector2).x + u * (f.ph as Vector2).x
	p[int(f.va)] = (f.centre as Vector2).y + v * (f.ph as Vector2).y
	return p


func _onto(f: Dictionary, p: Vector3, inset: float, margin: float) -> Vector3:
	var c: Vector2 = f.centre
	var ph: Vector2 = f.ph
	var out =  p
	out[int(f.ax)] = float(f.d) - float(f.sgn) * inset
	out[int(f.ua)] = clampf(p[int(f.ua)], c.x - ph.x + margin, c.x + ph.x - margin)
	out[int(f.va)] = clampf(p[int(f.va)], c.y - ph.y + margin, c.y + ph.y - margin)
	return out


func _open(child: String) -> void :
	var parent: String = DollRig.PARENT.get(child, "")
	var mp =  ragdoll.avatar.part(parent) if parent != "" else null
	var mc =  ragdoll.avatar.part(child)
	if mp == null or mc == null:
		return
	var stumps =  ragdoll.limbs.stumps
	var fp =  stumps.face(parent, child)
	var fc =  stumps.face(child, child)
	var rel =  ragdoll.rest_offset(child).affine_inverse()
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([int(stumps.seeds.get(child, 0)), child, "tear"])
	var ph: Vector2 = fp.ph
	var size =  minf(ph.x, ph.y)
	var base =  DollLimbs.base(child)
	var travel =  float(DollLimbs.TEAR_TRAVEL.get(base, 0.06))
	var trunk =  TRUNK_KIT.has(child)
	var skin =  DollStumps.RED2.lerp(ragdoll.avatar.part_colour(parent), SKIN_SHOW)
	var skin_c =  DollStumps.RED2.lerp(ragdoll.avatar.part_colour(child), SKIN_SHOW)
	var plan: Array = []
	var flaps =  7 if trunk else (4 if size < 0.035 else 5)
	for i in flaps:
		var side =  (i + rng.randi_range(0, 3)) % 4
		var along =  rng.randf_range(-0.8, 0.8)
		var uv =  Vector2(along, 1.0) if side == 0 else (Vector2(1.0, along) if side == 1 else (Vector2(along, -1.0) if side == 2 else Vector2(-1.0, along)))
		var span =  (ph.x if side % 2 == 0 else ph.y)
		plan.append({"kind": "skin", "uv": uv, "w": clampf(span * rng.randf_range(0.5, 0.9), 0.014, 0.07), "th": rng.randf_range(0.007, 0.011), 
			"rest": rng.randf_range(0.014, 0.024), "col": skin, "col_b": skin_c, "edge": side})
	var bands =  5 if trunk else (3 if size < 0.035 else 4)
	for i in bands:
		var uv =  Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6))
		var w =  clampf(size * rng.randf_range(0.45, 0.75), 0.01, 0.05)
		var col: Color = [DollStumps.RED, DollStumps.RED2, DollStumps.FLESH][rng.randi_range(0, 2)]
		plan.append({"kind": "muscle", "uv": uv, "w": w, "th": w * rng.randf_range(0.6, 0.9), "rest": rng.randf_range(0.012, 0.02), 
			"col": col, "col_b": col})
	for i in (3 if size < 0.035 else 4):
		var uv =  Vector2(rng.randf_range(-0.75, 0.75), rng.randf_range(-0.75, 0.75))
		var w =  rng.randf_range(0.005, 0.008)
		plan.append({"kind": "sinew", "uv": uv, "w": w, "th": w, "rest": rng.randf_range(0.018, 0.03), "col": SINEW, "col_b": SINEW})
	for kit: Array in TRUNK_KIT.get(child, []):
		for i in int(kit[1]):
			var uv =  Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.2, 0.55))
			match str(kit[0]):
				"gut":
					var w =  rng.randf_range(0.02, 0.026)
					var col: Color = GUT[i % 2]
					plan.append({"kind": "gut", "uv": uv, "w": w, "th": w, "rest": rng.randf_range(0.1, 0.16), "col": col, "col_b": col})
				"vessel":
					var w =  rng.randf_range(0.007, 0.01)
					var col: Color = VESSEL[i % 2]
					plan.append({"kind": "vessel", "uv": uv * 0.5, "w": w, "th": w, "rest": rng.randf_range(0.03, 0.045), "col": col, "col_b": col})
				"pipe":
					plan.append({"kind": "pipe", "uv": Vector2(0.0, 0.25), "w": 0.016, "th": 0.014, "rest": 0.03, "col": WINDPIPE, "col_b": WINDPIPE})
	var order: Array = range(plan.size())
	for i in range(order.size() - 1, 0, -1):
		var k =  rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[k]
		order[k] = tmp
	var hinge =  rng.randi_range(0, flaps - 1)
	var rank =  0
	var breakable =  0
	for idx in plan.size():
		if idx != hinge and str(plan[idx].kind) != "gut":
			breakable += 1
	var strands: Array = []
	for idx: int in order:
		var s: Dictionary = plan[idx]
		var uv: Vector2 = s.uv
		var a =  _point(fp, uv.x, uv.y, ROOT_IN)
		var b =  _onto(fc, rel * a, ROOT_IN, 0.0)
		var l0 =  (rel * a).distance_to(b)
		s.rest = maxf(float(s.rest), l0 * 1.1)
		var keeps =  idx == hinge or str(s.kind) == "gut"
		var q =  (float(rank) + rng.randf_range(0.2, 0.8)) / float(maxi(breakable, 1))
		if not keeps:
			rank += 1
		var ref =  Vector3.ZERO
		if str(s.kind) == "skin":
			ref[int(fp.ua) if int(s.edge) % 2 == 0 else int(fp.va)] = 1.0
		else:
			ref = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			ref[int(fp.ax)] = 0.0
			if ref.length() < 0.1:
				ref[int(fp.ua)] = 1.0
			ref = ref.normalized()
		strands.append({
			"a": a, "b": b, "w": s.w, "th": s.th, "rest": s.rest, "col": s.col, "col_b": s.col_b, "ref": ref, 
			"limit": l0 + (travel * 2.5 + 0.1 if str(s.kind) == "gut" else SNAP_FIRST + (travel * 1.3 + 0.05) * 1.5) if keeps else l0 + SNAP_FIRST + (travel * 1.3 + 0.05) * pow(q, 0.85) * (1.4 if str(s.kind) == "sinew" else 1.0), 
			"cut": false, "snap": 0.0, "share": rng.randf_range(0.3, 0.7), "tip": [Vector3.ZERO, Vector3.ZERO], "was": [Vector3.ZERO, Vector3.ZERO], 
			"long": str(s.kind) == "gut" or str(s.kind) == "vessel", "lost": [false, false], 
		})
	var mm =  MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = unit()
	mm.instance_count = strands.size() * 2
	mm.visible_instance_count = 0
	var node =  MultiMeshInstance3D.new()
	node.name = "Tear_" + child
	node.multimesh = mm
	node.material_override = material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	node.layers = mp.layers
	node.visibility_range_end = FAR
	node.custom_aabb = AABB(Vector3(-1.2, -1.2, -1.2), Vector3(2.4, 2.4, 2.4))
	ragdoll.add_child(node)
	var n =  Vector3.ZERO
	n[int(fp.ax)] = float(fp.sgn)
	var nc =  Vector3.ZERO
	nc[int(fc.ax)] = float(fc.sgn)
	_joints[child] = {"parent": parent, "node": node, "strands": strands, "n": n, "nc": nc, "fresh": true, 
		"seen": [Transform3D.IDENTITY, Transform3D.IDENTITY], "skin": [-1, -1], 
		"fa": int(fp.ax) * 2 + (0 if float(fp.sgn) > 0.0 else 1), "fb": int(fc.ax) * 2 + (0 if float(fc.sgn) > 0.0 else 1)}
	poll()


func poll() -> bool:
	if _joints.is_empty() or ragdoll == null or ragdoll.avatar == null:
		return false
	var g =  ragdoll.avatar.gore
	if g == null:
		return false
	var changed =  false
	for child: String in _joints:
		var j: Dictionary = _joints[child]
		var seen: Array = j.skin
		var sp =  int(g.skin_serial.get(j.parent, 0))
		var sc =  int(g.skin_serial.get(child, 0))
		if int(seen[0]) == sp and int(seen[1]) == sc:
			continue
		seen[0] = sp
		seen[1] = sc
		if _trim(child, j, g):
			changed = true
	if changed:
		_calm = 0.0
	return changed


func _trim(child: String, j: Dictionary, g: DollGore) -> bool:
	var parent: String = j.parent
	var mp =  ragdoll.avatar.part(parent)
	var mc =  ragdoll.avatar.part(child)
	if mp == null or mc == null:
		return false
	var xp =  mp.global_transform
	var xc =  mc.global_transform
	var any =  false
	for s: Dictionary in j.strands:
		var lost: Array = s.lost
		var was_a: bool = lost[0]
		var was_b: bool = lost[1]
		if not was_a and not g.flesh_at(parent, s.a, int(j.fa)):
			lost[0] = true
		if not was_b and not g.flesh_at(child, s.b, int(j.fb)):
			lost[1] = true
		if bool(lost[0]) == was_a and bool(lost[1]) == was_b:
			continue
		any = true
		if bool(s.cut):
			continue
		var a: Vector3 = xp * (s.a as Vector3)
		var b: Vector3 = xc * (s.b as Vector3)
		var at =  a.lerp(b, float(s.share))
		s.cut = true
		s.snap = a.distance_to(b)
		var tips: Array = s.tip
		var was: Array = s.was
		tips[0] = at
		tips[1] = at
		was[0] = at
		was[1] = at
	return any


func moved() -> bool:
	for child: String in _joints:
		var j: Dictionary = _joints[child]
		var mp =  ragdoll.avatar.part(j.parent)
		var mc =  ragdoll.avatar.part(child)
		if mp == null or mc == null:
			continue
		var seen: Array = j.seen
		if not mp.global_transform.is_equal_approx(seen[0]) or not mc.global_transform.is_equal_approx(seen[1]):
			return true
	return false


func frame(dt: float) -> bool:
	if _joints.is_empty() or ragdoll == null or ragdoll.avatar == null:
		return false
	_clock += dt
	var still =  true
	var step =  minf(dt, 1.0 / 30.0)
	for child: String in _joints:
		var j: Dictionary = _joints[child]
		var node =  j.node as MultiMeshInstance3D
		var mp =  ragdoll.avatar.part(j.parent)
		var mc =  ragdoll.avatar.part(child)
		if not is_instance_valid(node) or mp == null or mc == null:
			continue
		var xp =  mp.global_transform
		var xc =  mc.global_transform
		var seen: Array = j.seen
		if not xp.is_equal_approx(seen[0]) or not xc.is_equal_approx(seen[1]):
			still = false
		seen[0] = xp
		seen[1] = xc
		node.visible = mp.visible or mc.visible
		var strands: Array = j.strands
		var origin: Vector3 = xp * (strands[0].a as Vector3) if not strands.is_empty() else xp.origin
		node.global_transform = Transform3D(Basis.IDENTITY, origin)
		var mm =  node.multimesh
		var np =  (xp.basis * (j.n as Vector3)).normalized()
		var nc =  (xc.basis * (j.nc as Vector3)).normalized()
		var used =  0
		var quiet: bool = j.fresh
		for s: Dictionary in strands:
			var a: Vector3 = xp * (s.a as Vector3)
			var b: Vector3 = xc * (s.b as Vector3)
			var d =  b - a
			var l =  d.length()
			var rest =  float(s.rest)
			if not bool(s.cut) and l > float(s.limit):
				s.cut = true
				s.snap = l
				var cut_at =  a + d * float(s.share)
				var tips: Array = s.tip
				var was: Array = s.was
				tips[0] = cut_at
				tips[1] = cut_at
				was[0] = cut_at - d * 0.04
				was[1] = cut_at + d * 0.04
				if not quiet:
					_snapped(child, cut_at, l)
			if bool(s.cut):
				var whole =  maxf(rest * 1.25, float(s.snap) * RECOIL)
				var lost: Array = s.lost
				for h in 2:
					if bool(lost[h]):
						continue
					var root =  a if h == 0 else b
					var out =  np if h == 0 else nc
					var len =  maxf(whole * (float(s.share) if h == 0 else 1.0 - float(s.share)), 0.014)
					var tips: Array = s.tip
					var was: Array = s.was
					var tip: Vector3 = tips[h]
					var vel =  (tip - (was[h] as Vector3)) * DAMP
					was[h] = tip
					tip += vel + Vector3.DOWN * GRAVITY * SWING * step * step
					var r =  tip - root
					var out_d =  r.dot(out)
					if out_d < len * 0.25:
						r += out * (len * 0.25 - out_d)
					r = r.normalized() * len if r.length() > 1e-05 else out * len
					tip = root + r
					if tip.distance_to(was[h]) > 0.0015:
						still = false
					tips[h] = tip
					mm.set_instance_transform(used, _basis(root - origin, r, (xp.basis if h == 0 else xc.basis) * (s.ref as Vector3), float(s.w), float(s.th)))
					mm.set_instance_color(used, ((s.col if h == 0 else s.col_b) as Color).srgb_to_linear())
					mm.set_instance_custom_data(used, Color(0.0, 0.0, len * 0.35, 0.72))
					used += 1
			else:
				var slack =  maxf(rest * rest - l * l, 0.0)
				var sag =  sqrt(slack) * 0.45
				var neck =  clampf(NECK + (l / rest - 1.0) * NECK_K, 0.0, NECK_MAX) if not bool(s.long) else clampf((l / rest - 1.0) * 0.3, 0.0, 0.5)
				mm.set_instance_transform(used, _basis(a - origin, d, xp.basis * (s.ref as Vector3), float(s.w), float(s.th)))
				mm.set_instance_color(used, (s.col as Color).lerp(s.col_b, 0.5).srgb_to_linear())
				mm.set_instance_custom_data(used, Color(sag, neck, 0.0, 0.0))
				used += 1
		mm.visible_instance_count = used
		j.fresh = false
	if still:
		_calm += dt
	else:
		_calm = 0.0
	return _calm < REST


static func _basis(at: Vector3, along: Vector3, ref: Vector3, w: float, th: float) -> Transform3D:
	var y =  along
	var yn =  y.normalized() if y.length() > 1e-06 else Vector3.UP
	var x =  ref - yn * ref.dot(yn)
	if x.length() < 0.0001:
		x = yn.cross(Vector3.RIGHT if absf(yn.x) < 0.9 else Vector3.UP)
	x = x.normalized()
	var z =  x.cross(yn).normalized()
	return Transform3D(Basis(x * w, y, z * th), at)


func _snapped(child: String, at: Vector3, stretch: float) -> void :
	if _clock - _last_snap < SNAP_GAP:
		return
	_last_snap = _clock
	var body =  ragdoll.body(child)
	if body == null:
		return
	if GameSettings.blood_on:
		var fx =  BloodFX.of(ragdoll)
		if fx != null:
			fx.spray.gush(at, SNAP_ML * clampf(stretch / 0.05, 0.6, 2.0), body)
	Sfx.play_point(body, at, "gore_chunk", SNAP_DB, "gore", 1.25)
