class_name DollGuts
extends Node

enum {LOOP = 0, BLOW = 1}

const DATA =  "res://resources/anatomy/guts.res"
const SHADER =  preload("res://resources/fx/shaders/doll_guts.gdshader")
const SHADER_IN =  preload("res://resources/fx/shaders/doll_guts_inside.gdshader")
const NAME =  &"Guts"
const PARTS =  ["waist", "pelvis", "chestL"]
const CELL =  0.01
const EDGE =  0.17
const SIDE =  0.22
const V_LO =  0.92
const V_HI =  1.2
const BACK_SIDE =  0.35
const BRIDGE =  1
const CLEAR_MIN =  0.005
const GAPE_R =  0.02
const GAPE_IN =  0.5
const GAPE_PAD =  0.01
const DEPTH_K =  1.5
const FLAT =  0.3
const SELF_D =  0.024
const OPEN_AT =  [60, 150, 280]
const OPEN_FULL =  260.0
const LOOPS_MAX =  3
const FACE_LOOPS =  2
const BLOW_LOOPS =  2
const SLASH_HALF =  0.015
const SLASH_LEN =  Vector2(0.09, 0.13)
const SLASH_GAPE =  0.4
const BLAST_K =  1.1
const LENGTH =  Vector2(0.4, 0.84)
const SPEED =  Vector2(0.18, 0.75)
const FACE_LENGTH =  0.78
const FACE_SPEED =  0.6
const FACE_IN =  0.03
const SLOW =  1.4
const SPEED_MIN =  0.1
const PIN_IN =  0.015
const PIN_GAP =  0.014
const TRANS =  4
const END_ROOM =  3
const MES_REACH =  0.04
const MES_GAP =  6
const MES_SLACK =  1.4
const MES_K =  0.5
const FTL_DAMP =  0.9
const DAMP =  0.988
const GRAVITY =  9.8
const ITERS =  4
const STEP =  1.0 / 60.0
const STEPS_MAX =  3
const BEND =  1.5
const KICK =  0.7
const FRICTION =  0.75
const BLOW_OUT =  1.6
const PROBES =  6
const PROBE_MOVE =  0.08
const PROBE_UP =  0.3
const PROBE_DOWN =  1.6
const QUIET =  0.0003
const REST_T =  0.8
const WAKE =  0.001
const FAR =  45.0
const MID =  18.0
const MID_EVERY =  3
const SCAN =  0.25
const SKIP_PIN =  3
const COLLIDE =  ["pelvis", "waist", "chestL", "chestU", "thighL", "thighR", "shinL", "shinR"]
const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]
const SPILL_ML =  35.0
const SPILL_DB =  -8.0
const INSIDE_ALPHA =  0.6
const GUT_A =  Color8(176, 86, 86)

static var _tried =  false
static var _ok =  false
static var _seg =  0.02
static var _section =  Vector2(0.0207, 0.0067)
static var _radius =  0.01
static var _mes =  PackedInt32Array()
static var _mes_d =  PackedFloat32Array()
static var _rest_p =  PackedVector3Array()
static var _rest_n =  PackedVector3Array()
static var _rest_b =  PackedVector3Array()
static var _node_part =  PackedByteArray()
static var _slabs: Array = []
static var _mesh: ArrayMesh
static var _rest_tex: ImageTexture
static var _gutless =  {}
static var _originals =  {}
static var _live: Array[WeakRef] = []
static var enabled =  false

var ragdoll: Ragdoll
var loops: Array = []
var holes =  0
var faces =  0
var _open =  PackedByteArray()
var _count =  0
var _pos =  PackedVector3Array()
var _prev =  PackedVector3Array()
var _nrm =  PackedVector3Array()
var _bin =  PackedVector3Array()
var _flag =  PackedByteArray()
var _gp =  PackedVector3Array()
var _gn =  PackedVector3Array()
var _gat =  PackedVector3Array()
var _probe_at =  0
var _buf =  PackedFloat32Array()
var _img: Image
var _tex: ImageTexture
var _out: MeshInstance3D
var _in: MeshInstance3D
var _mat_out: ShaderMaterial
var _mat_in: ShaderMaterial
var _acc =  0.0
var _still =  0.0
var _asleep =  false
var _scan =  0.0
var _skip =  0
var _flip =  false
var _round =  PackedFloat32Array()
var _fixed =  PackedByteArray()
var _pins_seen =  PackedVector3Array()
var _see =  false
var area =  0
var cost_us =  0
var clear =  0.0
var _cuts_done =  {}
var _vis =  false


static func of(rd: Ragdoll) -> DollGuts:
	return rd.get_node_or_null(NodePath(NAME)) as DollGuts if rd != null and is_instance_valid(rd) else null


static func ensure(rd: Ragdoll) -> DollGuts:
	var g =  of(rd)
	if g == null:
		g = DollGuts.new()
		g.name = NAME
		g.ragdoll = rd
		rd.add_child(g)
	return g


static func spilled(rd: Ragdoll) -> bool:
	if not enabled:
		return false
	var g =  of(rd)
	return g != null and not g.loops.is_empty() and shown()


static func shown() -> bool:
	return enabled and GameSettings.gore_live() == 0


static func apply_setting() -> void :
	for w in _live:
		var g =  w.get_ref() as DollGuts
		if g != null and not g.loops.is_empty():
			g._sync()


func _sync() -> void :
	var on =  shown()
	if on == _vis:
		return
	_vis = on
	if Net.dedicated or ragdoll == null or ragdoll.avatar == null:
		return
	if on:
		_reveal()
	else:
		_restore_see()
		if _out != null:
			_out.visible = false
			_in.visible = false
	if ragdoll.limbs != null and ragdoll.limbs.stumps != null:
		ragdoll.limbs.stumps.rebuild_organs()
	_wake()


func _reveal() -> void :
	for i in range(loops.size() - 1, -1, -1):
		if bool(loops[i].free):
			loops.remove_at(i)
	if loops.is_empty():
		return
	_ensure_visual()
	_pins_seen.clear()
	for lp: Dictionary in loops:
		_full(lp, (int(lp.ia) + int(lp.ib)) / 2)
		if bool(lp.gape):
			_gape(str(lp.part), lp.at, lp.n, lp.lat)
		_lay(lp, true)


static func reset_of(rd: Ragdoll) -> void :
	var g =  of(rd)
	if g != null:
		g.reset()


static func clear_loose() -> void :
	for w in _live:
		var g =  w.get_ref() as DollGuts
		if g == null or g.loops.is_empty():
			continue
		var kept: Array = []
		for lp: Dictionary in g.loops:
			if not bool(lp.free):
				kept.append(lp)
		if kept.size() != g.loops.size():
			g.loops = kept
			g._wake()


static func _load() -> bool:
	if _tried:
		return _ok
	_tried = true
	var data =  load(DATA) as DollBonesData if ResourceLoader.exists(DATA) else null
	if data == null:
		return false
	var d =  data.parts
	_seg = float(d.get("seg", 0.02))
	_rest_p = d.get("rest_p", PackedVector3Array())
	_rest_n = d.get("rest_n", PackedVector3Array())
	_rest_b = d.get("rest_b", PackedVector3Array())
	_node_part = d.get("node_part", PackedByteArray())
	_slabs = d.get("slabs", [])
	_section = d.get("section", _section)
	_radius = _section.y * DEPTH_K
	_mes.resize(_rest_p.size())
	_mes_d.resize(_rest_p.size())
	_mes.fill(-1)
	for sl: Array in _slabs:
		for i in range(int(sl[0]), int(sl[1]) + 1):
			var best =  MES_REACH
			for j in range(int(sl[0]), int(sl[1]) + 1):
				if absi(i - j) < MES_GAP:
					continue
				var dd =  _rest_p[i].distance_to(_rest_p[j])
				if dd < best:
					best = dd
					_mes[i] = j
					_mes_d[i] = dd
	_ok = _rest_p.size() > 1 and _rest_p.size() == _node_part.size() and not _slabs.is_empty()
	return _ok


static func _visual_data() -> void :
	if _mesh != null:
		return
	var d =  (load(DATA) as DollBonesData).parts
	var v: PackedVector3Array = d.get("v", PackedVector3Array())
	var n: PackedVector3Array = d.get("n", PackedVector3Array())
	var s: PackedFloat32Array = d.get("s", PackedFloat32Array())
	var pid: PackedByteArray = d.get("pid", PackedByteArray())
	var uv =  PackedVector2Array()
	uv.resize(v.size())
	for i in v.size():
		uv[i] = Vector2(s[i], float(pid[i]))
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var count =  _rest_p.size()
	var buf =  PackedFloat32Array()
	buf.resize(count * 12)
	for i in count:
		_put(buf, count, i, 0, _rest_p[i], 1.0)
		_put(buf, count, i, 1, _rest_n[i], 0.0)
		_put(buf, count, i, 2, _rest_b[i], 0.0)
	_rest_tex = ImageTexture.create_from_image(Image.create_from_data(count, 3, false, Image.FORMAT_RGBAF, buf.to_byte_array()))


static func _put(buf: PackedFloat32Array, count: int, i: int, row: int, v: Vector3, w: float) -> void :
	var k =  (row * count + i) * 4
	buf[k] = v.x
	buf[k + 1] = v.y
	buf[k + 2] = v.z
	buf[k + 3] = w


func _ready() -> void :
	process_priority = 30
	_live.append(weakref(self))
	set_process(false)


func _exit_tree() -> void :
	for i in range(_live.size() - 1, -1, -1):
		var g =  _live[i].get_ref() as DollGuts
		if g == null or g == self:
			_live.remove_at(i)


static func bullet(rd: Ragdoll, part: String, pos: Vector3, power: float, out: Array, fragment: bool) -> void :
	_carved(rd, part)


static func blast(rd: Ragdoll, part: String, pos: Vector3, strength: float) -> void :
	_carved(rd, part)


static func _carved(rd: Ragdoll, part: String) -> void :
	if not enabled:
		return
	if not part in PARTS or rd == null or rd.limbs == null or rd.limbs.structure == null:
		return
	var blk: DollVoxels = rd.limbs.structure.blocks.get(part)
	if blk == null or blk.cuts.is_empty():
		return
	var g =  ensure(rd)
	if g._measure(rd.limbs.structure):
		g._judge()


func _measure(gore: DollGore) -> bool:
	_grid()
	var w =  _gw()
	var h =  _gh()
	var grow =  1.0 + DollVoxels.WOBBLE
	var any =  false
	for part: String in PARTS:
		var blk: DollVoxels = gore.blocks.get(part)
		if blk == null:
			continue
		var done =  int(_cuts_done.get(part, 0))
		if done >= blk.cuts.size():
			continue
		var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
		var rcy: float = (DollGeometry.PARTS[part].rest_center as Vector3).y
		for n in range(done, blk.cuts.size()):
			var cut: Dictionary = blk.cuts[n]
			var a: Vector3 = (cut.a as Vector3) + blk.offset
			var ab: Vector3 = cut.ab
			var ls: float = cut.len_sq
			var r0: float = float(cut.r0) * grow
			var r1: float = float(cut.r1) * grow
			var rm =  maxf(r0, r1)
			var b =  a + ab
			var lo =  a.min(b) - Vector3.ONE * rm
			var hi =  a.max(b) + Vector3.ONE * rm
			var u_lo =  INF
			var u_hi =  - INF
			if hi.z >= half.z:
				u_lo = minf(u_lo, clampf(lo.x / half.x, -1.0, 1.0) * EDGE)
				u_hi = maxf(u_hi, clampf(hi.x / half.x, -1.0, 1.0) * EDGE)
			for sg in [1.0, -1.0]:
				if (sg > 0.0 and hi.x >= half.x) or (sg < 0.0 and lo.x <= - half.x):
					var e0 =  EDGE + (half.z - clampf(hi.z, - half.z, half.z)) / (2.0 * half.z) * SIDE
					var e1 =  EDGE + (half.z - clampf(lo.z, - half.z, half.z)) / (2.0 * half.z) * SIDE
					u_lo = minf(u_lo, minf(e0 * sg, e1 * sg))
					u_hi = maxf(u_hi, maxf(e0 * sg, e1 * sg))
			if u_lo > u_hi:
				continue
			var c0 =  _cell(Vector2(u_lo, lo.y + rcy))
			var c1 =  _cell(Vector2(u_hi, hi.y + rcy))
			for j in range(maxi(0, c0.y), mini(h, c1.y + 1)):
				for i in range(maxi(0, c0.x), mini(w, c1.x + 1)):
					var k =  j * w + i
					if _open[k] == 1:
						continue
					var spot =  _wrap(Vector2((float(i) + 0.5) * CELL - EDGE - SIDE, (float(j) + 0.5) * CELL + V_LO))
					if str(spot[0]) != part:
						continue
					var p: Vector3 = spot[1]
					var tt =  0.0 if ls < 1e-09 else clampf((p - a).dot(ab) / ls, 0.0, 1.0)
					var r =  lerpf(r0, r1, tt)
					if (p - a - ab * tt).length_squared() < r * r:
						_open[k] = 1
						any = true
		_cuts_done[part] = blk.cuts.size()
	return any


static func slash(rd: Ragdoll, part: String, pos: Vector3, swing: Vector3, power: float) -> void :
	if not enabled:
		return
	if not part in PARTS or rd == null:
		return
	var body =  rd.body(part)
	if body == null:
		return
	var inv =  body.global_transform.affine_inverse()
	var at =  inv * pos
	var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var fa =  _face(at, half)
	var d =  inv.basis * swing
	d[fa] = 0.0
	if d.length_squared() < 1e-08:
		return
	d = d.normalized() * lerpf(SLASH_LEN.x, SLASH_LEN.y, clampf(power, 0.0, 1.0)) * 0.5
	var a =  _unwrap(part, at - d)
	var b =  _unwrap(part, at + d)
	if a == Vector2.INF and b == Vector2.INF:
		return
	if a == Vector2.INF:
		a = _unwrap(part, at)
	if b == Vector2.INF:
		b = _unwrap(part, at)
	if a == Vector2.INF or b == Vector2.INF:
		return
	var g =  ensure(rd)
	if g._line(a, b, SLASH_HALF, true) > SLASH_GAPE:
		g._line(a, b, SLASH_HALF * 2.0, false)
	g._judge()


static func cut(rd: Ragdoll, part: String, kind: int, push: Vector3) -> void :
	if not enabled:
		return
	if rd == null or not _load():
		return
	var gone_waist =  rd.gone_parts.has("waist")
	if (kind == DollLimbs.Cut.DESTROY or kind == DollLimbs.Cut.BURST) and part == "waist" and gone_waist:
		var g =  ensure(rd)
		if g.faces & 4 != 0:
			return
		g.faces |= 4
		g._send([{"kind": BLOW, "push": push}])
		return
	if gone_waist or not rd.bodies.has("waist"):
		return
	var top =  false
	if part == "chestL" and (kind == DollLimbs.Cut.SEVER or rd.gone_parts.has("chestL")):
		top = true
	elif part == "waist" and kind == DollLimbs.Cut.SEVER:
		top = false
	elif part == "pelvis" and rd.gone_parts.has("pelvis"):
		top = false
	else:
		return
	var g =  ensure(rd)
	var bit =  1 if top else 2
	if g.faces & bit != 0:
		return
	g.faces |= bit
	var half: Vector3 = (DollGeometry.PARTS["waist"].size as Vector3) * 0.5
	var sgn =  1.0 if top else -1.0
	var at =  Vector3(0.0, sgn * half.y, FACE_IN)
	var n =  Vector3(0.0, sgn, 0.0)
	var recs: Array = []
	var used =  g._used()
	for i in maxi(0, mini(FACE_LOOPS, LOOPS_MAX - g.loops.size())):
		var rec =  g._plan(at + Vector3((float(i) - 0.5) * 0.06, 0.0, 0.0), n, "waist", FACE_LENGTH, FACE_SPEED, used)
		if rec.is_empty():
			break
		used.append(int(rec.slab))
		recs.append(rec)
	g._send(recs)


static func _face(p: Vector3, half: Vector3) -> int:
	var q =  (p / half).abs()
	if q.x >= q.y and q.x >= q.z:
		return 0
	if q.y >= q.z:
		return 1
	return 2


static func _unwrap(part: String, local: Vector3) -> Vector2:
	if not part in PARTS:
		return Vector2.INF
	var spec: Dictionary = DollGeometry.PARTS[part]
	var half: Vector3 = (spec.size as Vector3) * 0.5
	var v =  local.y + (spec.rest_center as Vector3).y
	if v < V_LO or v > V_HI:
		return Vector2.INF
	var fa =  _face(local, half)
	if fa == 0:
		var z =  clampf(local.z, - half.z, half.z)
		if z < - half.z * BACK_SIDE:
			return Vector2.INF
		return Vector2(signf(local.x) * (EDGE + (half.z - z) / (2.0 * half.z) * SIDE), v)
	if local.z <= 0.0:
		return Vector2.INF
	return Vector2(clampf(local.x / half.x, -1.0, 1.0) * EDGE, v)


static func _wrap(uv: Vector2) -> Array:
	var part =  "waist"
	if uv.y < 0.98:
		part = "pelvis"
	elif uv.y > 1.14:
		part = "chestL"
	var spec: Dictionary = DollGeometry.PARTS[part]
	var half: Vector3 = (spec.size as Vector3) * 0.5
	var y =  clampf(uv.y - (spec.rest_center as Vector3).y, - half.y + 0.01, half.y - 0.01)
	if absf(uv.x) <= EDGE:
		return [part, Vector3(uv.x / EDGE * half.x, y, half.z), Vector3.BACK]
	var z =  half.z - (absf(uv.x) - EDGE) / SIDE * 2.0 * half.z
	return [part, Vector3(signf(uv.x) * half.x, y, z), Vector3(signf(uv.x), 0.0, 0.0)]


func _grid() -> void :
	if _open.is_empty():
		_open.resize(_gw() * _gh())


static func _gw() -> int:
	return int(ceil((EDGE + SIDE) * 2.0 / CELL))


static func _gh() -> int:
	return int(ceil((V_HI - V_LO) / CELL))


static func _cell(uv: Vector2) -> Vector2i:
	return Vector2i(int(floor((uv.x + EDGE + SIDE) / CELL)), int(floor((uv.y - V_LO) / CELL)))


func _line(a: Vector2, b: Vector2, half: float, count: bool) -> float:
	_grid()
	var w =  _gw()
	var h =  _gh()
	var ca =  _cell(a)
	var cb =  _cell(b)
	var n =  int(ceil(half / CELL))
	var lo =  Vector2i(mini(ca.x, cb.x) - n, mini(ca.y, cb.y) - n)
	var hi =  Vector2i(maxi(ca.x, cb.x) + n, maxi(ca.y, cb.y) + n)
	var ab =  Vector2(cb - ca)
	var l2 =  ab.length_squared()
	var total =  0
	var had =  0
	for j in range(maxi(0, lo.y), mini(h, hi.y + 1)):
		for i in range(maxi(0, lo.x), mini(w, hi.x + 1)):
			var p =  Vector2(float(i - ca.x), float(j - ca.y))
			var t =  clampf(p.dot(ab) / l2, 0.0, 1.0) if l2 > 0.0 else 0.0
			if (p - ab * t).length() * CELL > half:
				continue
			total += 1
			if _open[j * w + i] == 1:
				had += 1
			_open[j * w + i] = 1
	return float(had) / float(total) if count and total > 0 else 0.0


func _cluster() -> Array:
	_grid()
	var w =  _gw()
	var h =  _gh()
	var seen =  PackedByteArray()
	seen.resize(w * h)
	var best =  PackedInt32Array()
	for start in w * h:
		if _open[start] == 0 or seen[start] == 1:
			continue
		var stack =  PackedInt32Array([start])
		var got =  PackedInt32Array()
		seen[start] = 1
		while not stack.is_empty():
			var at =  stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			got.append(at)
			var x =  at % w
			var y =  at / w
			for dy in range( - BRIDGE, BRIDGE + 1):
				for dx in range( - BRIDGE, BRIDGE + 1):
					var nx =  x + dx
					var ny =  y + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var k =  ny * w + nx
					if _open[k] == 1 and seen[k] == 0:
						seen[k] = 1
						stack.append(k)
		if got.size() > best.size():
			best = got
	return [best.size(), Vector2.ZERO, best]


func _judge() -> void :
	if not _load() or ragdoll.gone_parts.has("waist"):
		return
	var best =  _cluster()
	area = int(best[0])
	var cells: PackedInt32Array = best[2]
	var want =  0
	for k in OPEN_AT.size():
		if float(area) >= float(OPEN_AT[k]):
			want = k + 1
	if want <= holes or cells.is_empty():
		return
	var mouth =  _mouth(cells)
	clear = float(mouth[1])
	if clear < CLEAR_MIN:
		return
	var spot =  _wrap(mouth[0])
	var part: String = spot[0]
	if ragdoll.gone_parts.has(part) or not ragdoll.bodies.has(part):
		return
	var n: Vector3 = spot[2]
	var lat =  _lat_of(cells, mouth[0], spot)
	var k =  clampf((float(area) - float(OPEN_AT[0])) / (OPEN_FULL - float(OPEN_AT[0])), 0.0, 1.0)
	var recs: Array = []
	var used =  _used()
	for i in want - holes:
		if loops.size() + recs.size() >= LOOPS_MAX:
			break
		var rec =  _plan(spot[1], n, part, lerpf(LENGTH.x, LENGTH.y, k), lerpf(SPEED.x, SPEED.y, k), used)
		if rec.is_empty():
			break
		rec["lat"] = lat
		rec["gape"] = true
		used.append(int(rec.slab))
		recs.append(rec)
	holes = want
	_send(recs)


func _mouth(cells: PackedInt32Array) -> Array:
	var w =  _gw()
	var h =  _gh()
	var inside =  {}
	for k in cells:
		inside[k] = true
	var best =  -1
	var best_d =  -1.0
	var reach =  int(ceil(0.06 / CELL))
	for k in cells:
		var x =  k % w
		var y =  k / w
		var d =  float(reach + 1)
		for dy in range( - reach, reach + 1):
			for dx in range( - reach, reach + 1):
				var nx =  x + dx
				var ny =  y + dy
				var dd =  Vector2(float(dx), float(dy)).length()
				if dd >= d:
					continue
				if nx < 0 or ny < 0 or nx >= w or ny >= h or not inside.has(ny * w + nx):
					d = dd
		if d > best_d:
			best_d = d
			best = k
	var uv =  Vector2((float(best % w) + 0.5) * CELL - EDGE - SIDE, (float(best / w) + 0.5) * CELL + V_LO)
	return [uv, (best_d - 0.5) * CELL]


func _lat_of(cells: PackedInt32Array, at: Vector2, spot: Array) -> Vector3:
	var w =  _gw()
	var sxx =  0.0
	var syy =  0.0
	var sxy =  0.0
	for k in cells:
		var d =  Vector2((float(k % w) + 0.5) * CELL - EDGE - SIDE, (float(k / w) + 0.5) * CELL + V_LO) - at
		if d.length() > 0.08:
			continue
		sxx += d.x * d.x
		syy += d.y * d.y
		sxy += d.x * d.y
	var ang =  0.5 * atan2(2.0 * sxy, sxx - syy)
	var dir =  Vector2(cos(ang), sin(ang))
	if absf(sxx - syy) < 1e-06 and absf(sxy) < 1e-06:
		dir = Vector2.RIGHT
	var n: Vector3 = spot[2]
	var along =  Vector3(dir.x, 0.0, 0.0) if absf(n.z) > 0.5 else Vector3(0.0, 0.0, - dir.x * signf(n.x))
	var lat =  along + Vector3(0.0, dir.y, 0.0)
	lat -= n * lat.dot(n)
	return lat.normalized() if lat.length_squared() > 1e-06 else Vector3.UP.cross(n).normalized()


func _used() -> Array:
	var out: Array = []
	for lp: Dictionary in loops:
		out.append(int(lp.slab))
	return out


func _plan(at: Vector3, n: Vector3, part: String, length: float, speed: float, used: Array) -> Dictionary:
	var rc: Vector3 = DollGeometry.PARTS[part].rest_center
	var e =  at - n * PIN_IN + rc
	var best =  -1
	var best_c =  -1
	var best_d =  INF
	for k in _slabs.size():
		if used.has(k):
			continue
		var sl: Array = _slabs[k]
		for i in range(int(sl[0]) + END_ROOM, int(sl[1]) - END_ROOM):
			var d =  _rest_p[i].distance_squared_to(e)
			if d < best_d:
				best_d = d
				best = k
				best_c = i
	if best < 0:
		return {}
	return {"kind": LOOP, "slab": best, "c": best_c, "part": part, "at": at, "n": n, "want": length, "speed": speed}


func _send(recs: Array) -> void :
	if recs.is_empty():
		return
	if not NetHistory.gutted(ragdoll, recs):
		apply(recs, false)


static func write_recs(w: NetWriter, recs: Array) -> void :
	w.u8(recs.size())
	for rec: Dictionary in recs:
		var kind =  int(rec.kind)
		w.u8(kind)
		if kind == BLOW:
			var push: Vector3 = rec.push
			for i in 3:
				w.s16(clampi(roundi(push[i] * 100.0), -32768, 32767))
			continue
		var at: Vector3 = rec.at
		var n: Vector3 = rec.n
		var lat: Vector3 = rec.get("lat", Vector3.ZERO)
		w.u8(int(rec.slab) | (128 if bool(rec.get("gape", false)) else 0))
		w.u16(int(rec.c))
		w.u8(PARTS.find(rec.part))
		for i in 3:
			w.s16(clampi(roundi(at[i] * 10000.0), -32768, 32767))
		for i in 3:
			w.s8(clampi(roundi(n[i] * 127.0), -127, 127))
		for i in 3:
			w.s8(clampi(roundi(lat[i] * 127.0), -127, 127))
		w.u8(clampi(roundi(float(rec.want) * 100.0), 0, 255))
		w.u8(clampi(roundi(float(rec.speed) * 100.0), 0, 255))


static func read_recs(r: NetReader) -> Array:
	var out: Array = []
	var count =  r.u8()
	for _k in count:
		var kind =  r.u8()
		if kind == BLOW:
			out.append({"kind": BLOW, "push": Vector3(r.s16(), r.s16(), r.s16()) / 100.0})
			continue
		var head =  r.u8()
		var c =  r.u16()
		var pi =  r.u8()
		var at =  Vector3(r.s16(), r.s16(), r.s16()) / 10000.0
		var n =  Vector3(r.s8(), r.s8(), r.s8()) / 127.0
		var lat =  Vector3(r.s8(), r.s8(), r.s8()) / 127.0
		var want =  float(r.u8()) / 100.0
		var speed =  float(r.u8()) / 100.0
		if not r.ok or pi >= PARTS.size():
			break
		out.append({"kind": LOOP, "slab": head & 127, "c": c, "part": PARTS[pi], "at": at, "n": n.normalized(), 
			"lat": lat.normalized() if lat.length_squared() > 0.01 else Vector3.ZERO, "gape": head & 128 != 0, 
			"want": want, "speed": speed})
	return out


func apply(recs: Array, instant: bool) -> void :
	if not _load() or ragdoll == null:
		return
	var had =  loops.size()
	for rec: Dictionary in recs:
		if int(rec.kind) == BLOW:
			_blow(rec.push, instant)
		else:
			_add(rec, instant)
	if Net.dedicated or ragdoll.avatar == null:
		return
	if had == 0 and not loops.is_empty() and _vis and ragdoll.limbs != null and ragdoll.limbs.stumps != null:
		ragdoll.limbs.stumps.rebuild_organs()
	_wake()


func _add(rec: Dictionary, instant: bool) -> void :
	var slab =  int(rec.slab)
	if slab < 0 or slab >= _slabs.size() or loops.size() >= LOOPS_MAX:
		return
	for lp: Dictionary in loops:
		if int(lp.slab) == slab:
			return
	var sl: Array = _slabs[slab]
	var first =  int(sl[0])
	var last =  int(sl[1])
	var c =  clampi(int(rec.c), first, last - 1)
	var n: Vector3 = rec.n
	var lat: Vector3 = rec.get("lat", Vector3.ZERO)
	if lat.length_squared() < 0.01:
		lat = Vector3.UP.cross(n)
		if lat.length_squared() < 0.0001:
			lat = Vector3.RIGHT
	lat = lat.normalized()
	var lp =  {"slab": slab, "first": first, "last": last, "part": rec.part, "at": rec.at, "n": n, "lat": lat, 
		"want": float(rec.want), "speed": float(rec.speed), "ia": c, "ib": c + 1, "acc": 0.0, "side": 0, "free": false, 
		"t": 0.0, "gape": bool(rec.get("gape", false))}
	if instant:
		_full(lp, c)
	loops.append(lp)
	if loops.size() == 1:
		_vis = shown()
	if Net.dedicated or ragdoll.avatar == null:
		return
	if bool(lp.gape) and _vis:
		_gape(str(rec.part), rec.at, n, lat)
	_ensure_visual()
	var pins =  _lay(lp, instant)
	if pins.is_empty() or instant or not _vis:
		return
	var ea: Vector3 = pins[0]
	var eb: Vector3 = pins[1]
	var body =  ragdoll.body(str(lp.part))
	var mid =  (ea + eb) * 0.5
	if body != null:
		if GameSettings.blood_on:
			var fx =  BloodFX.of(ragdoll)
			if fx != null:
				fx.spray.gush(mid, SPILL_ML, body)
		Sfx.play_point(body, mid, "gore_chunk", SPILL_DB, "gore", 0.8)


func _full(lp: Dictionary, c: int) -> void :
	var nw =  roundi(float(lp.want) / _seg)
	var first =  int(lp.first)
	var last =  int(lp.last)
	lp.ib = clampi(c + nw - nw / 2, first + 1, last)
	lp.ia = clampi(int(lp.ib) - nw, first, int(lp.ib) - 1)
	lp.ib = clampi(int(lp.ia) + nw, int(lp.ia) + 1, last)
	lp.t = 10.0


func _lay(lp: Dictionary, instant: bool) -> Array:
	var xfs =  _xfs()
	var pins =  _pins(lp, xfs)
	if pins.is_empty():
		return pins
	var ea: Vector3 = pins[0]
	var eb: Vector3 = pins[1]
	var nw: Vector3 = pins[2]
	var a =  int(lp.ia)
	var b =  int(lp.ib)
	var span =  float(b - a) * _seg
	var floor_at =  - INF
	var floor_n =  Vector3.ZERO
	var floor_p =  Vector3.ZERO
	if instant and ragdoll.is_inside_tree():
		var mid =  (ea + eb) * 0.5
		var q =  PhysicsRayQueryParameters3D.create(mid + Vector3.UP * PROBE_UP, mid + Vector3.DOWN * (span + PROBE_DOWN))
		q.exclude = ragdoll.rids()
		q.collision_mask = 1
		var hit =  ragdoll.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			floor_p = hit.position
			floor_n = hit.normal
			floor_at = floor_p.y + _radius
	for i in range(a, b + 1):
		var t =  float(i - a) / float(maxi(b - a, 1))
		var p =  ea.lerp(eb, t)
		if instant:
			p += nw * 0.05 * sin(t * PI) + Vector3.DOWN * span * 0.42 * sin(t * PI)
			p.y = maxf(p.y, floor_at)
		_pos[i] = p
		_prev[i] = p
		_gat[i] = Vector3.INF
		_gn[i] = Vector3.ZERO
		if floor_at > - INF:
			_gat[i] = p
			_gp[i] = Vector3(p.x, floor_p.y, p.z)
			_gn[i] = floor_n
	return pins


func _gape(part: String, at: Vector3, n: Vector3, lat: Vector3) -> void :
	var gore =  ragdoll.avatar.gore
	if gore == null or not shown() or ragdoll.gone_parts.has(part):
		return
	var c =  at - n * (GAPE_R * GAPE_IN)
	var reach =  PIN_GAP + GAPE_PAD
	gore._carve(part, c - lat * reach, c + lat * reach, GAPE_R, GAPE_R)


func _blow(push: Vector3, instant: bool) -> void :
	for lp: Dictionary in loops:
		lp.free = true
	if instant:
		loops.clear()
		return
	if not loops.is_empty() or Net.dedicated or ragdoll.avatar == null:
		return
	var xfs =  _xfs()
	var centre =  _rest_world_of("waist", (DollGeometry.PARTS["waist"].rest_center as Vector3), xfs)
	_ensure_visual()
	var used: Array = []
	for k in BLOW_LOOPS:
		var slab =  (k * 2 + absi(hash(ragdoll.get_instance_id())) % 2) % _slabs.size()
		if used.has(slab):
			continue
		used.append(slab)
		var sl: Array = _slabs[slab]
		var first =  int(sl[0])
		var last =  int(sl[1])
		var nw =  roundi(LENGTH.y * 0.7 / _seg)
		var a =  clampi((first + last) / 2 - nw / 2, first, last - 1)
		var b =  clampi(a + nw, a + 1, last)
		loops.append({"slab": slab, "first": first, "last": last, "part": "waist", "at": Vector3.ZERO, "n": Vector3.UP, 
			"lat": Vector3.RIGHT, "want": float(b - a) * _seg, "speed": 0.0, "ia": a, "ib": b, "acc": 0.0, "side": 0, 
			"free": true, "t": 10.0})
		for i in range(a, b + 1):
			var p =  _rest_world(i, xfs)
			var out =  (p - centre)
			out = out.normalized() if out.length_squared() > 1e-06 else Vector3.UP
			_pos[i] = p
			_prev[i] = p - (push + out * BLOW_OUT) * STEP
			_gat[i] = Vector3.INF
			_gn[i] = Vector3.ZERO


func reset() -> void :
	loops.clear()
	holes = 0
	faces = 0
	clear = 0.0
	_vis = false
	_cuts_done.clear()
	_open = PackedByteArray()
	_restore_see()
	if _out != null:
		_out.visible = false
	if _in != null:
		_in.visible = false
	set_process(false)


func _wake() -> void :
	_asleep = false
	_still = 0.0
	set_process( not loops.is_empty() and not Net.dedicated and ragdoll != null and ragdoll.avatar != null)
	if loops.is_empty():
		reset()


func _ensure_visual() -> void :
	if _out != null:
		return
	_visual_data()
	_count = _rest_p.size()
	for arr: String in ["_pos", "_prev", "_nrm", "_bin", "_gp", "_gn", "_gat"]:
		var a: PackedVector3Array = get(arr)
		a.resize(_count)
		set(arr, a)
	_flag.resize(_count)
	_fixed.resize(_count)
	_round.resize(_count)
	_buf.resize(_count * 12)
	_img = Image.create_from_data(_count, 3, false, Image.FORMAT_RGBAF, _buf.to_byte_array())
	_tex = ImageTexture.create_from_image(_img)
	_mat_out = _material(SHADER)
	_mat_in = _material(SHADER_IN)
	_mat_in.set_shader_parameter("alpha", INSIDE_ALPHA)
	_out = _instance("GutsOut", _mat_out)
	_in = _instance("GutsIn", _mat_in)
	_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_in.visible = false


func _material(shader: Shader) -> ShaderMaterial:
	var m =  ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("live", _tex)
	m.set_shader_parameter("rest", _rest_tex)
	m.set_shader_parameter("seg", _seg)
	m.set_shader_parameter("rc_waist", DollGeometry.PARTS["waist"].rest_center)
	m.set_shader_parameter("rc_pelvis", DollGeometry.PARTS["pelvis"].rest_center)
	m.set_shader_parameter("rc_chest", DollGeometry.PARTS["chestL"].rest_center)
	m.set_shader_parameter("gut_a", GUT_A)
	m.set_shader_parameter("depth_k", DEPTH_K)
	return m


func _instance(label: String, mat: ShaderMaterial) -> MeshInstance3D:
	var mi =  MeshInstance3D.new()
	mi.name = label
	mi.mesh = _mesh
	mi.material_override = mat
	mi.top_level = true
	mi.visibility_range_end = FAR
	mi.custom_aabb = AABB(Vector3(-1.0, -1.0, -1.0), Vector3(2.0, 2.0, 2.0))
	add_child(mi)
	return mi


func _xfs() -> Dictionary:
	var out =  {}
	var av =  ragdoll.avatar
	if av == null:
		return out
	for p in PARTS:
		var mi =  av.part(p)
		if mi != null and not ragdoll.gone_parts.has(p):
			out[p] = mi.global_transform
	return out


func _rest_world_of(part: String, rest: Vector3, xfs: Dictionary) -> Vector3:
	if xfs.has(part):
		return (xfs[part] as Transform3D) * (rest - (DollGeometry.PARTS[part].rest_center as Vector3))
	for p in PARTS:
		if xfs.has(p):
			return (xfs[p] as Transform3D) * (rest - (DollGeometry.PARTS[p].rest_center as Vector3))
	return ragdoll.global_position + rest


func _rest_world(i: int, xfs: Dictionary) -> Vector3:
	return _rest_world_of(PARTS[_node_part[i]], _rest_p[i], xfs)


func _rest_basis(part: String, xfs: Dictionary) -> Basis:
	if xfs.has(part):
		return (xfs[part] as Transform3D).basis.orthonormalized()
	for p in PARTS:
		if xfs.has(p):
			return (xfs[p] as Transform3D).basis.orthonormalized()
	return Basis.IDENTITY


func _pins(lp: Dictionary, xfs: Dictionary) -> Array:
	var part: String = lp.part
	if bool(lp.free) or not xfs.has(part):
		return []
	var xf: Transform3D = xfs[part]
	var at: Vector3 = lp.at
	var n: Vector3 = lp.n
	var lat: Vector3 = lp.lat
	var e =  at - n * PIN_IN
	return [xf * (e + lat * PIN_GAP), xf * (e - lat * PIN_GAP), (xf.basis * n).normalized()]


func report() -> String:
	var parts: PackedStringArray = []
	for lp: Dictionary in loops:
		var lo =  INF
		var far =  0.0
		var at =  ragdoll.part_position("waist") if ragdoll.bodies.has("waist") else Vector3.ZERO
		for i in range(int(lp.ia), int(lp.ib) + 1):
			if i < _pos.size():
				lo = minf(lo, _pos[i].y)
				far = maxf(far, _pos[i].distance_to(at))
		parts.append("slab%d %d..%d %.2f/%.2fm%s low %.3f far %.2f" % [int(lp.slab), int(lp.ia), int(lp.ib), 
			float(int(lp.ib) - int(lp.ia)) * _seg, float(lp.want), " free" if bool(lp.free) else "", lo, far])
	return "%sarea %d cm2, mouth %.1f cm, holes %d, faces %d, loops %d [%s]%s%s, longest link %.3f m at %d, %.2f ms" % ["" if _vis else "HIDDEN ", area, clear * 100.0, holes, faces, 
		loops.size(), "; ".join(parts), " asleep" if _asleep else "", " see" if _see else "", longest_link(), 
		int(_longest()[1]), cost_us / 1000.0]


func longest_link() -> float:
	return float(_longest()[0])


func _longest() -> Array:
	var most =  0.0
	var at =  -1
	for lp: Dictionary in loops:
		for i in range(int(lp.first), int(lp.last)):
			if i + 1 < _flag.size() and (_flag[i] == 1 or _flag[i + 1] == 1):
				var l =  _pos[i].distance_to(_pos[i + 1])
				if l > most:
					most = l
					at = i
	return [most, at]


func _process(dt: float) -> void :
	var t_us =  Time.get_ticks_usec()
	_tick(dt)
	cost_us = Time.get_ticks_usec() - t_us


func _tick(dt: float) -> void :
	if loops.is_empty() or ragdoll == null or ragdoll.avatar == null:
		set_process(false)
		return
	if shown() != _vis:
		_sync()
	if not _vis:
		if _out != null:
			_out.visible = false
			_in.visible = false
		return
	var waist =  ragdoll.avatar.part("waist")
	var hidden =  waist != null and not waist.is_visible_in_tree() and not _all_free()
	_scan -= dt
	if _scan <= 0.0:
		_scan = SCAN
		_see_poll()
	var far =  DollLod.distance(ragdoll.part_position("pelvis"))
	if hidden or far > FAR:
		_out.visible = false
		_in.visible = false
		return
	_out.visible = true
	_in.visible = _see
	if waist != null:
		_out.layers = waist.layers
		_in.layers = waist.layers
	var xfs =  _xfs()
	for lp: Dictionary in loops:
		if not bool(lp.free) and not xfs.has(str(lp.part)):
			lp.free = true
			_asleep = false
	var pins: Array = []
	var moved =  false
	var k =  0
	for lp: Dictionary in loops:
		var p =  _pins(lp, xfs)
		pins.append(p)
		if not p.is_empty():
			for e in 2:
				var at: Vector3 = p[e]
				if k >= _pins_seen.size():
					_pins_seen.append(at)
					moved = true
				elif _pins_seen[k].distance_to(at) > WAKE:
					moved = true
				if k < _pins_seen.size():
					_pins_seen[k] = at
				k += 1
	if moved:
		_asleep = false
	if _asleep and not _see:
		return
	if not _asleep:
		_skip += 1
		var every =  MID_EVERY if far > MID else 1
		_acc += dt
		if _skip >= every:
			_skip = 0
			var grew =  false
			for i in loops.size():
				lp_age(loops[i], _acc)
				if _grow(loops[i], _acc, pins[i]):
					grew = true
			_probe()
			var steps =  clampi(int(floor(_acc / STEP)), 1, STEPS_MAX)
			var h =  minf(_acc / float(steps), STEP)
			var most =  0.0
			for s in steps:
				most = maxf(most, _step(h, pins))
			_acc = 0.0
			if most < QUIET and not grew and not moved:
				_still += dt * float(every)
				if _still > REST_T:
					_asleep = true
			else:
				_still = 0.0
	_upload(xfs, pins)


func lp_age(lp: Dictionary, dt: float) -> void :
	lp.t = float(lp.t) + dt


func _all_free() -> bool:
	for lp: Dictionary in loops:
		if not bool(lp.free):
			return false
	return not loops.is_empty()


func _grow(lp: Dictionary, dt: float, pins: Array) -> bool:
	if bool(lp.free) or pins.is_empty():
		return false
	var want =  roundi(float(lp.want) / _seg)
	if int(lp.ib) - int(lp.ia) >= want:
		return false
	var ea: Vector3 = pins[0]
	var eb: Vector3 = pins[1]
	var nw: Vector3 = pins[2]
	lp.acc = float(lp.acc) + maxf(float(lp.speed) * exp( - float(lp.t) / SLOW), SPEED_MIN) * dt
	var grew =  false
	while float(lp.acc) >= _seg and int(lp.ib) - int(lp.ia) < want:
		lp.acc = float(lp.acc) - _seg
		var side =  int(lp.side)
		var room =  [int(lp.ia) - int(lp.first), int(lp.last) - int(lp.ib)]
		if int(room[side]) <= 0:
			side = 1 - side
		if int(room[side]) <= 0:
			lp.want = float(int(lp.ib) - int(lp.ia)) * _seg
			break
		if side == 0:
			var old =  int(lp.ia)
			lp.ia = old - 1
			_pos[old - 1] = ea
			_prev[old - 1] = ea
			_gat[old - 1] = Vector3.INF
			_prev[old] = _pos[old] - nw * KICK * STEP
		else:
			var old =  int(lp.ib)
			lp.ib = old + 1
			_pos[old + 1] = eb
			_prev[old + 1] = eb
			_gat[old + 1] = Vector3.INF
			_prev[old] = _pos[old] - nw * KICK * STEP
		lp.side = 1 - side
		grew = true
	return grew


func _probe() -> void :
	var space =  ragdoll.get_world_3d().direct_space_state if ragdoll.is_inside_tree() else null
	if space == null:
		return
	var todo: Array[int] = []
	for lp: Dictionary in loops:
		for i in range(int(lp.ia), int(lp.ib) + 1):
			if _gat[i] == Vector3.INF or _gat[i].distance_to(_pos[i]) > PROBE_MOVE:
				todo.append(i)
	if todo.is_empty():
		return
	var exclude =  ragdoll.rids()
	for n in mini(PROBES, todo.size()):
		var i: int = todo[(_probe_at + n) % todo.size()]
		var p =  _pos[i]
		var q =  PhysicsRayQueryParameters3D.create(p + Vector3.UP * PROBE_UP, p + Vector3.DOWN * PROBE_DOWN)
		q.exclude = exclude
		q.collision_mask = 1
		var hit =  space.intersect_ray(q)
		_gat[i] = p
		if hit.is_empty():
			_gn[i] = Vector3.ZERO
		else:
			_gp[i] = hit.position
			_gn[i] = hit.normal
	_probe_at += PROBES


func _boxes() -> Array:
	var out: Array = []
	for p in COLLIDE:
		var body =  ragdoll.body(p)
		if body == null or ragdoll.gone_parts.has(p) or body.get_child_count() == 0:
			continue
		var shape =  body.get_child(0) as CollisionShape3D
		if shape == null or not shape.shape is BoxShape3D:
			continue
		var xf =  body.global_transform
		out.append([xf, xf.affine_inverse(), (shape.shape as BoxShape3D).size * 0.5 + Vector3.ONE * _radius, p in TRUNK])
	return out


func _step(h: float, pins: Array) -> float:
	var g =  Vector3.DOWN * GRAVITY * h * h
	var most =  0.0
	_flip = not _flip
	for li in loops.size():
		var lp: Dictionary = loops[li]
		var held =  not (pins[li] as Array).is_empty()
		var a =  int(lp.ia)
		var b =  int(lp.ib)
		for i in range(a, b + 1):
			_fixed[i] = 1 if held and (i == a or i == b) else 0
		for i in range(a + 1 if held else a, (b - 1 if held else b) + 1):
			var p =  _pos[i]
			var v =  (p - _prev[i]) * DAMP
			_prev[i] = p
			_pos[i] = p + v + g
	var boxes =  _boxes()
	for _it in ITERS:
		for li in loops.size():
			var lp: Dictionary = loops[li]
			var pin: Array = pins[li]
			var held =  not pin.is_empty()
			var a =  int(lp.ia)
			var b =  int(lp.ib)
			if held:
				_pos[a] = pin[0]
				_pos[b] = pin[1]
			for i in range(a, b):
				var wa =  0.0 if held and i == a else 1.0
				var wb =  0.0 if held and i + 1 == b else 1.0
				_link(i, i + 1, _seg, wa, wb, false)
			for i in range(a, b - 1):
				var wa =  0.0 if held and i == a else 1.0
				var wb =  0.0 if held and i + 2 == b else 1.0
				_link(i, i + 2, _seg * BEND, wa * 0.5, wb * 0.5, true)
			for i in range(a, b + 1):
				var j =  _mes[i]
				if j <= i or j > b:
					continue
				var dd =  _pos[j] - _pos[i]
				var l =  dd.length()
				var rest =  _mes_d[i] * MES_SLACK
				if l <= rest or l < 1e-06:
					continue
				var wa =  0.0 if held and i == a else 1.0
				var wb =  0.0 if held and j == b else 1.0
				if wa + wb <= 0.0:
					continue
				var corr =  dd * ((l - rest) / (l * (wa + wb)) * MES_K)
				_pos[i] += corr * wa
				_pos[j] -= corr * wb
	for li in loops.size():
		var lp: Dictionary = loops[li]
		var held =  not (pins[li] as Array).is_empty()
		var a =  int(lp.ia)
		var b =  int(lp.ib)
		if held:
			var m =  (a + b) / 2
			_follow(a, m, 1)
			_follow(b, m + 1, -1)
			_link(m, m + 1, _seg, 1.0 if m > a else 0.0, 1.0 if m + 1 < b else 0.0, false)
		elif _flip:
			_follow(a, b, 1)
		else:
			_follow(b, a, -1)
	_self_collide()
	for li in loops.size():
		var lp: Dictionary = loops[li]
		var held =  not (pins[li] as Array).is_empty()
		var a =  int(lp.ia)
		var b =  int(lp.ib)
		for i in range(a, b + 1):
			if held and (i == a or i == b):
				continue
			var near =  held and (i - a < SKIP_PIN or b - i < SKIP_PIN)
			var p =  _pos[i]
			var hit =  false
			for bx: Array in boxes:
				if near and bool(bx[3]):
					continue
				var q: Vector3 = (bx[1] as Transform3D) * p
				var hf: Vector3 = bx[2]
				var aq =  q.abs()
				if aq.x >= hf.x or aq.y >= hf.y or aq.z >= hf.z:
					continue
				var dx =  hf.x - aq.x
				var dy =  hf.y - aq.y
				var dz =  hf.z - aq.z
				if dx <= dy and dx <= dz:
					q.x = signf(q.x) * hf.x
				elif dy <= dz:
					q.y = signf(q.y) * hf.y
				else:
					q.z = signf(q.z) * hf.z
				p = (bx[0] as Transform3D) * q
				hit = true
			var gn =  _gn[i]
			if gn != Vector3.ZERO:
				var d =  (p - _gp[i]).dot(gn)
				if d < _radius:
					p += gn * (_radius - d)
					hit = true
			if hit:
				_prev[i] = p - (p - _prev[i]) * (1.0 - FRICTION)
			most = maxf(most, p.distance_to(_prev[i]))
			_pos[i] = p
	return most


func _follow(from: int, to: int, dir: int) -> void :
	if (to - from) * dir <= 0:
		return
	var i =  from + dir
	while true:
		var lead =  _pos[i - dir]
		var d =  _pos[i] - lead
		var l =  d.length()
		if l > _seg:
			var np =  lead + d * (_seg / l)
			var corr =  np - _pos[i]
			_pos[i] = np
			if _fixed[i - dir] == 0:
				_prev[i - dir] += corr * FTL_DAMP
		if i == to:
			break
		i += dir


func _self_collide() -> void :
	var keys =  PackedInt64Array()
	for lp: Dictionary in loops:
		for i in range(int(lp.ia), int(lp.ib) + 1):
			keys.append((int((_pos[i].x + 50000.0) * 2048.0) << 10) | i)
	if keys.size() < 4:
		return
	keys.sort()
	var dmin =  SELF_D
	var span =  int(dmin * 2048.0) + 1
	var n =  keys.size()
	for k in n:
		var i =  keys[k] & 1023
		var xi =  keys[k] >> 10
		for k2 in range(k + 1, n):
			if (keys[k2] >> 10) - xi > span:
				break
			var j =  keys[k2] & 1023
			if absi(i - j) <= 2:
				continue
			var d =  _pos[j] - _pos[i]
			var l2 =  d.length_squared()
			if l2 >= dmin * dmin or l2 < 1e-12:
				continue
			var wi =  0.0 if _fixed[i] == 1 else 1.0
			var wj =  0.0 if _fixed[j] == 1 else 1.0
			if wi + wj <= 0.0:
				continue
			var l =  sqrt(l2)
			var corr =  d * ((dmin - l) / (l * (wi + wj)))
			_pos[i] -= corr * wi
			_pos[j] += corr * wj


func _link(i: int, j: int, rest: float, wa: float, wb: float, push_only: bool) -> void :
	var ws =  wa + wb
	if ws <= 0.0:
		return
	var d =  _pos[j] - _pos[i]
	var l =  d.length()
	if l < 1e-06 or (push_only and l >= rest):
		return
	var corr =  d * ((l - rest) / (l * ws))
	_pos[i] += corr * wa
	_pos[j] -= corr * wb


func _upload(xfs: Dictionary, pins: Array) -> void :
	for lp: Dictionary in loops:
		for i in range(int(lp.first), int(lp.last) + 1):
			_flag[i] = 0
			_round[i] = 0.0
	var lo =  Vector3.INF
	var hi =  - Vector3.INF
	for li in loops.size():
		var lp: Dictionary = loops[li]
		var pin: Array = pins[li]
		var part: String = lp.part
		var first =  int(lp.first)
		var last =  int(lp.last)
		var a =  int(lp.ia)
		var b =  int(lp.ib)
		var j0 =  a
		var j1 =  b
		if not pin.is_empty():
			var nw: Vector3 = pin[2]
			for side in 2:
				var e: Vector3 = (pin[0] if side == 0 else pin[1]) - nw * 0.01
				for k in range(1, TRANS + 1):
					var j =  a - k if side == 0 else b + k
					if j < first or j > last:
						break
					var w =  smoothstep(0.0, 1.0, float(k) / float(TRANS))
					_pos[j] = e.lerp(_rest_world_of(part, _rest_p[j], xfs), w)
					_flag[j] = 1 if k < TRANS else 0
					_round[j] = 1.0 - float(k) / float(TRANS)
					if side == 0:
						j0 = j
					else:
						j1 = j
		else:
			for side in 2:
				var j =  a - 1 if side == 0 else b + 1
				if j < first or j > last:
					continue
				var inner =  a if side == 0 else b
				var nxt =  clampi(inner + (1 if side == 0 else -1), a, b)
				var d =  _pos[inner] - _pos[nxt]
				_pos[j] = _pos[inner] + (d.normalized() if d.length_squared() > 1e-10 else Vector3.DOWN) * _seg * 0.5
				_round[j] = 1.0
				if side == 0:
					j0 = j
				else:
					j1 = j
		for i in range(a, b + 1):
			_flag[i] = 1
			_round[i] = 1.0
		_frames(j0, j1, xfs, part, not pin.is_empty() and j0 < a, not pin.is_empty() and j1 > b, 
			(pin[2] as Vector3) if not pin.is_empty() else Vector3.UP)
		for i in range(j0, j1 + 1):
			lo = lo.min(_pos[i])
			hi = hi.max(_pos[i])
	var count =  _count
	for lp: Dictionary in loops:
		for i in range(int(lp.first), int(lp.last) + 1):
			var k =  i * 4
			_buf[k] = _pos[i].x
			_buf[k + 1] = _pos[i].y
			_buf[k + 2] = _pos[i].z
			_buf[k + 3] = float(_flag[i])
			k = (count + i) * 4
			_buf[k] = _nrm[i].x
			_buf[k + 1] = _nrm[i].y
			_buf[k + 2] = _nrm[i].z
			_buf[k + 3] = _round[i]
			k = (count * 2 + i) * 4
			_buf[k] = _bin[i].x
			_buf[k + 1] = _bin[i].y
			_buf[k + 2] = _bin[i].z
	_img.set_data(count, 3, false, Image.FORMAT_RGBAF, _buf.to_byte_array())
	_tex.update(_img)
	var zero =  Projection(Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var keys =  {"waist": "xf_waist", "pelvis": "xf_pelvis", "chestL": "xf_chest"}
	var waist_gone =  ragdoll.gone_parts.has("waist")
	for p: String in keys:
		var v =  Projection(xfs[p]) if xfs.has(p) and not waist_gone else zero
		_mat_out.set_shader_parameter(keys[p], v)
		if _see:
			_mat_in.set_shader_parameter(keys[p], v)
		if xfs.has(p):
			var o =  (xfs[p] as Transform3D).origin
			lo = lo.min(o)
			hi = hi.max(o)
	if lo.x <= hi.x:
		var box =  AABB(lo, hi - lo).grow(0.25)
		_out.custom_aabb = box
		_in.custom_aabb = box


func _frames(j0: int, j1: int, xfs: Dictionary, part: String, rest_a: bool, rest_b: bool, face: Vector3) -> void :
	if j1 <= j0:
		return
	var n =  Vector3.ZERO
	var tans: Array[Vector3] = []
	for j in range(j0, j1 + 1):
		var t =  _pos[mini(j + 1, j1)] - _pos[maxi(j - 1, j0)]
		t = t.normalized() if t.length_squared() > 1e-12 else (tans[tans.size() - 1] if not tans.is_empty() else Vector3.DOWN)
		tans.append(t)
		if j == j0:
			n = _rest_basis(part, xfs) * _rest_n[j]
		var m =  n - t * n.dot(t)
		if m.length_squared() > 1e-10:
			n = m.normalized()
		if _flag[j] == 1:
			var up_t =  absf(t.y)
			var want =  Vector3.UP * (1.0 - up_t) + face * up_t
			var flat =  want.cross(t)
			if flat.length_squared() > 0.0001:
				flat = flat.normalized()
				if flat.dot(n) < 0.0:
					flat = - flat
				n = n.lerp(flat, FLAT)
				n = (n - t * n.dot(t)).normalized()
		_nrm[j] = n
		_bin[j] = t.cross(n)
	if rest_b:
		var t1: Vector3 = tans[tans.size() - 1]
		var want =  _rest_basis(part, xfs) * _rest_n[j1]
		want = want - t1 * want.dot(t1)
		if want.length_squared() > 1e-10:
			want = want.normalized()
			var ang =  atan2(_nrm[j1].cross(want).dot(t1), _nrm[j1].dot(want))
			for j in range(j0, j1 + 1):
				var t: Vector3 = tans[j - j0]
				var f =  float(j - j0) / float(j1 - j0)
				var r =  Basis(t, ang * f)
				_nrm[j] = r * _nrm[j]
				_bin[j] = t.cross(_nrm[j])
	if rest_a:
		var bs =  _rest_basis(part, xfs)
		_nrm[j0] = (bs * _rest_n[j0]).normalized()
		_bin[j0] = (bs * _rest_b[j0]).normalized()
	if rest_b:
		var bs =  _rest_basis(part, xfs)
		_nrm[j1] = (bs * _rest_n[j1]).normalized()
		_bin[j1] = (bs * _rest_b[j1]).normalized()


func _see_poll() -> void :
	var av =  ragdoll.avatar
	_see = av != null and av.has_meta(DollSeeThrough.META)
	if not _see:
		return
	for p in PARTS:
		var mi =  av.part(p)
		var inner =  mi.get_node_or_null(NodePath(DollSeeThrough.NODE)) as MeshInstance3D if mi != null else null
		if inner == null or inner.mesh == null:
			continue
		var id =  inner.mesh.get_instance_id()
		if _originals.has(id):
			continue
		inner.mesh = _gutless_of(inner.mesh as ArrayMesh)


func _restore_see() -> void :
	var av =  ragdoll.avatar if ragdoll != null else null
	if av == null:
		return
	for p in PARTS:
		var mi =  av.part(p)
		var inner =  mi.get_node_or_null(NodePath(DollSeeThrough.NODE)) as MeshInstance3D if mi != null else null
		if inner == null or inner.mesh == null:
			continue
		var back: Variant = _originals.get(inner.mesh.get_instance_id())
		if back is Mesh:
			inner.mesh = back
	_see = false


static func _gutless_of(mesh: ArrayMesh) -> ArrayMesh:
	if mesh == null:
		return null
	var id =  mesh.get_instance_id()
	var hit: Variant = _gutless.get(id)
	if hit is ArrayMesh:
		return hit
	var gut =  DollSeeThrough.ORGAN_COLOURS["gut"].srgb_to_linear() as Color
	var out =  ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays =  mesh.surface_get_arrays(s)
		var cols: Variant = arrays[Mesh.ARRAY_COLOR]
		if arrays[Mesh.ARRAY_INDEX] == null and cols is PackedColorArray and not (cols as PackedColorArray).is_empty():
			var c: PackedColorArray = cols
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var kv =  PackedVector3Array()
			var kn =  PackedVector3Array()
			var kc =  PackedColorArray()
			for t in range(0, v.size(), 3):
				var is_gut =  true
				for k in 3:
					var col =  c[t + k]
					if absf(col.r - gut.r) + absf(col.g - gut.g) + absf(col.b - gut.b) > 0.004:
						is_gut = false
						break
				if is_gut:
					continue
				for k in 3:
					kv.append(v[t + k])
					kn.append(nn[t + k])
					kc.append(c[t + k])
			if kv.is_empty():
				continue
			var keep =  []
			keep.resize(Mesh.ARRAY_MAX)
			keep[Mesh.ARRAY_VERTEX] = kv
			keep[Mesh.ARRAY_NORMAL] = kn
			keep[Mesh.ARRAY_COLOR] = kc
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, keep)
		else:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	_gutless[id] = out
	_originals[out.get_instance_id()] = mesh
	return out
