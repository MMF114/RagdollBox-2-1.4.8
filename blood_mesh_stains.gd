class_name BloodMeshStains
extends RefCounted

const META =  &"blood_stain"
const CHUNK_VERTS =  1200
const CELL =  0.022
const MIN_CELLS =  1
const MAX_CELLS =  6
const LIFT =  0.0009
const SLOPE =  0.84
const TOL =  0.004
const FACING =  0.45
const BACK =  0.14
const PASS =  2.5
const SPREAD_MAX =  0.25
const QUEUE_MAX =  600
const DEPTH_MAX =  2
const WAIT_FRAMES =  90
const EXT =  BloodSpecks.EXT
const SHADER_ABSORB =  preload("res://resources/fx/shaders/blood_speck_mesh_absorb.gdshader")
const SHADER_LIT =  preload("res://resources/fx/shaders/blood_speck_mesh.gdshader")


class Shape:
	var tm: TriangleMesh
	var rest: Array = []
	var idx: Array = []
	var base =  PackedInt32Array()
	var task =  -1
	var done =  false


class Target:
	var geo: MeshInstance3D
	var holder: Node3D
	var root: Node3D
	var at =  Transform3D.IDENTITY
	var src: Mesh
	var seen: Mesh
	var shape: Shape
	var part: Dictionary = {}
	var lift =  LIFT
	var ver =  0
	var chunks: Array = []
	var open: Variant = null


class Chunk:
	var target: Variant
	var mi: MeshInstance3D
	var mesh: ArrayMesh
	var fs =  PackedInt32Array()
	var ft =  PackedInt32Array()
	var bary =  PackedVector2Array()
	var off =  PackedVector3Array()
	var sgn =  PackedFloat32Array()
	var along =  PackedVector3Array()
	var pos =  PackedVector3Array()
	var nrm =  PackedVector3Array()
	var tan =  PackedFloat32Array()
	var uv =  PackedVector2Array()
	var uv2 =  PackedVector2Array()
	var col =  PackedColorArray()
	var cus =  PackedFloat32Array()
	var tri =  PackedInt32Array()
	var box =  AABB()
	var starts =  PackedInt32Array()
	var stains =  0
	var dirty =  false


var fx: BloodFX
var cap =  3072
var count =  0
var view =  60.0
var cost_us =  0
var cost_flush_us =  0
var cost_eval_us =  0
var evals =  0
var _lists =  {}
var _live: Array = []
var _chunks: Array = []
var _dirty =  {}
var _queue: Array = []
var _jobs: Array = []
var _mat: ShaderMaterial
var _pending =  false
var _read_frame =  -1
static var _shapes =  {}


func _init(owner: BloodFX) -> void :
	fx = owner
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER_ABSORB
	_mat.render_priority = BloodSpecks.PRIORITY
	var lit =  ShaderMaterial.new()
	lit.shader = SHADER_LIT
	lit.render_priority = BloodSpecks.LIT_PRIORITY
	_mat.next_pass = lit
	_mat.set_shader_parameter("splat_tex", BloodSpecks.SPLATS)
	lit.set_shader_parameter("splat_tex", BloodSpecks.SPLATS)


static func wants(co: Object) -> bool:
	if co is Vehicle:
		return true
	if co is Node and (co as Node).has_meta(&"blood_mesh"):
		return bool((co as Node).get_meta(&"blood_mesh"))
	if co is MapProp:
		return not MapProp.blood_film((co as MapProp).kind)
	return false


func land(hit: Dictionary, vel: Vector3, ml: float, n: int, flown: float, depth =  0) -> void :
	var co =  hit.collider as Node3D
	if co == null or not is_instance_valid(co) or depth > DEPTH_MAX:
		return
	var inv =  co.global_transform.affine_inverse()
	_queue.append([co.get_instance_id(), inv * (hit.position as Vector3), inv.basis * vel, ml, n, flown, depth, 
		inv.basis * (hit.normal as Vector3), 0])
	if _queue.size() > QUEUE_MAX:
		_queue = _queue.slice(_queue.size() - QUEUE_MAX)


func step(budget_us: int) -> void :
	var t0 =  Time.get_ticks_usec()
	var j =  0
	while j < _jobs.size() and Time.get_ticks_usec() - t0 < budget_us:
		_job(_jobs[j])
		j += 1
	if j > 0:
		_jobs = _jobs.slice(j)
	var done =  0
	var later: Array = []
	while done < _queue.size() and Time.get_ticks_usec() - t0 < budget_us:
		var e: Array = _queue[done]
		done += 1
		if not _lay(e) and int(e[8]) < WAIT_FRAMES:
			e[8] = int(e[8]) + 1
			later.append(e)
		if Time.get_ticks_usec() - t0 > budget_us:
			break
	if done > 0:
		_queue = later + _queue.slice(done)
	cost_us = Time.get_ticks_usec() - t0


func _lay(e: Array) -> bool:
	var co =  instance_from_id(int(e[0])) as Node3D
	if co == null or not co.is_inside_tree():
		return true
	var xf =  co.global_transform
	var hit_w: Vector3 = xf * (e[1] as Vector3)
	var vel_w: Vector3 = xf.basis * (e[2] as Vector3)
	var ml: float = e[3]
	var n: int = e[4]
	var flown: float = e[5]
	var depth: int = e[6]
	var targets =  _targets_of(co)
	if _pending:
		return false
	if targets.is_empty():
		return true
	var waiting =  false
	for each in targets:
		if not _ready((each as Target).shape):
			waiting = true
			break
	if waiting:
		return false
	var speed =  vel_w.length()
	var dir =  vel_w / speed if speed > 0.0001 else - (xf.basis * (e[7] as Vector3)).normalized()
	var h =  _cast(targets, hit_w - dir * BACK, hit_w + dir * PASS, dir)
	if h.is_empty():
		var from =  hit_w + dir * 0.002
		var next =  fx.ray(from, from + dir * PASS, co)
		if not next.is_empty() and next.collider != co:
			fx.land(next, vel_w, ml, n, flown + from.distance_to(next.position), depth + 1)
		return true
	var nrm: Vector3 = h.n
	var at: Vector3 = h.p
	fx.audio.landed(fx, at, co, speed, ml, n)
	var props =  BloodProps.surface(SurfaceFX.of(co))
	var rough =  float(props.get("dry_rough", 0.32))
	var splash =  float(props.get("splash", 110.0))
	var sin_i =  clampf( - vel_w.dot(nrm) / maxf(speed, 0.001), 0.1, 1.0)
	var flat =  vel_w - nrm * vel_w.dot(nrm)
	var x =  flat.normalized() if flat.length() > 0.001 else nrm.cross(Vector3.UP if absf(nrm.y) < 0.9 else Vector3.RIGHT).normalized()
	var y =  nrm.cross(x)
	var k =  BloodProps.splash_k(ml, speed) / splash
	var spines =  clampf(log(k) / log(4.0), 0.0, 1.0) if k > 1.0 else 0.0
	var drops =  maxi(n, 1)
	var r =  clampf(flown * BloodFX.SPREAD, 0.004, SPREAD_MAX) if drops > 1 else 0.0
	var inv =  xf.affine_inverse()
	for i in drops:
		var si =  clampf(sin_i + (randf_range(-0.08, 0.08) if drops > 1 else 0.0), 0.1, 1.0)
		var rb =  minf(BloodProps.drop_radius(ml) * BloodProps.spread_ratio(ml, speed) * fx.foot
			* (randf_range(0.85, 1.1) if drops > 1 else 1.0), BloodFX.FREE_RB_MAX)
		var ra =  minf(rb / maxf(si, BloodFX.SIN_BODY), BloodFX.FREE_RB_MAX * 2.0)
		if fx.blood_type != BloodFX.TYPE_DECALS:
			rb = maxf(rb, BloodProps.CELL * 0.5)
			ra = maxf(ra, rb)
		var c =  at + x * ((ra - rb) * 0.6)
		if drops > 1:
			c += x * (randfn(0.0, 0.55) * r * (1.0 + 0.8 * (1.0 - sin_i))) + y * (randfn(0.0, 0.55) * r)
		var u =  x.rotated(nrm, randf_range(-0.08, 0.08))
		_jobs.append([int(e[0]), inv * c, inv.basis * nrm, inv.basis * u, ra, rb, fx._speck_mm(ml, ra, rb), BloodFX._tail(si), 
			spines, rough])
	return true


func _job(j: Array) -> void :
	var co =  instance_from_id(int(j[0])) as Node3D
	if co == null or not co.is_inside_tree():
		return
	var targets: Array = _lists.get(int(j[0]), [])
	if targets.is_empty():
		return
	var xf =  co.global_transform
	_stain(targets, xf * (j[1] as Vector3), (xf.basis * (j[2] as Vector3)).normalized(), (xf.basis * (j[3] as Vector3)).normalized(), 
		j[4], j[5], j[6], j[7], j[8], j[9])


func _stain(targets: Array, c: Vector3, nrm: Vector3, u: Vector3, ra: float, rb: float, mm: float, 
		tail: float, spines: float, rough: float) -> bool:
	var ch =  _cast(targets, c + nrm * (TOL + 0.012), c - nrm * (TOL + 0.012), - nrm)
	if ch.is_empty():
		return false
	var t: Target = ch.t
	var c0: Vector3 = ch.p
	var n0: Vector3 = ch.n
	var v =  n0.cross(u)
	if v.length_squared() < 1e-08:
		return false
	v = v.normalized()
	u = v.cross(n0)
	var ex =  ra * EXT.x
	var ey =  rb * EXT.y
	var nx =  clampi(ceili(2.0 * ex / CELL), MIN_CELLS, MAX_CELLS)
	var ny =  clampi(ceili(2.0 * ey / CELL), MIN_CELLS, MAX_CELLS)
	var g =  t.geo.global_transform
	var inv =  g.affine_inverse()
	var nl =  (g.basis.transposed() * n0).normalized()
	var ul =  (inv.basis * u).normalized()
	var cl: Vector3 = ch.l
	var c_sgn: float = ch.sgn
	var c_fs: int = ch.fs
	var c_ft: int = ch.ft
	var c_bary: Vector2 = ch.bary
	var chunk =  _open_chunk(t, (nx + 1) * (ny + 1))
	var first =  chunk.fs.size()
	chunk.starts.append(first)
	var inside =  PackedByteArray()
	inside.resize((nx + 1) * (ny + 1))
	var grain =  randf()
	var any =  0
	for j in ny + 1:
		for i in nx + 1:
			var gx =  -1.0 + 2.0 * float(i) / float(nx)
			var gy =  -1.0 + 2.0 * float(j) / float(ny)
			var q =  c0 + u * (gx * ex) + v * (gy * ey)
			var tol =  TOL + SLOPE * q.distance_to(c0)
			var hq =  _hit(t, inv, nl, q + n0 * tol, q - n0 * tol, n0)
			var on =  not hq.is_empty()
			if on:
				chunk.fs.append(int(hq.fs))
				chunk.ft.append(int(hq.ft))
				chunk.bary.append(hq.bary)
				chunk.off.append(Vector3.ZERO)
				chunk.sgn.append(float(hq.sgn))
				inside[j * (nx + 1) + i] = 1
				any += 1
			else:
				chunk.fs.append(c_fs)
				chunk.ft.append(c_ft)
				chunk.bary.append(c_bary)
				chunk.off.append(inv * q - cl)
				chunk.sgn.append(c_sgn)
			chunk.along.append(ul)
			chunk.uv.append(Vector2(gx, gy))
			chunk.uv2.append(Vector2(ra, rb))
			chunk.col.append(Color(tail, spines, rough, 0.0))
			chunk.cus.append_array(PackedFloat32Array([mm, fx.time, grain, 1.0 if on else -1.0]))
	var total =  chunk.fs.size()
	chunk.pos.resize(total)
	chunk.nrm.resize(total)
	chunk.tan.resize(total * 4)
	if any < 3:
		_trim(chunk, first)
		chunk.starts.resize(chunk.starts.size() - 1)
		return false
	for j in ny:
		for i in nx:
			var a =  j * (nx + 1) + i
			var b =  a + 1
			var d =  a + nx + 1
			var e =  d + 1
			if inside[a] + inside[b] + inside[d] + inside[e] == 0:
				continue
			chunk.tri.append_array(PackedInt32Array([first + a, first + d, first + b, first + b, first + d, first + e]))
	_eval(chunk, first, total)
	var reach =  maxf(ex, ey) / maxf(g.basis.get_scale().x, 0.0001)
	var box =  AABB(cl - Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
	chunk.box = box if chunk.stains == 0 else chunk.box.merge(box)
	chunk.stains += 1
	count += 1
	chunk.dirty = true
	_dirty[chunk] = true
	return true


func _trim(chunk: Chunk, n: int) -> void :
	chunk.fs.resize(n)
	chunk.ft.resize(n)
	chunk.bary.resize(n)
	chunk.off.resize(n)
	chunk.sgn.resize(n)
	chunk.along.resize(n)
	chunk.uv.resize(n)
	chunk.uv2.resize(n)
	chunk.col.resize(n)
	chunk.cus.resize(n * 4)
	chunk.pos.resize(n)
	chunk.nrm.resize(n)
	chunk.tan.resize(n * 4)


func _cast(targets: Array, a_w: Vector3, b_w: Vector3, toward: Vector3) -> Dictionary:
	var best =  {}
	var best_d =  INF
	for each in targets:
		var t =  each as Target
		if not _usable(t):
			continue
		var g =  t.geo.global_transform
		var inv =  g.affine_inverse()
		var a =  inv * a_w
		var b =  inv * b_w
		if not t.src.get_aabb().grow(0.02).intersects_segment(a, b):
			continue
		var r =  t.shape.tm.intersect_segment(a, b)
		if r.is_empty():
			continue
		var p: Vector3 = g * (r.position as Vector3)
		var d =  a_w.distance_to(p)
		if d >= best_d:
			continue
		var n =  (inv.basis.transposed() * (r.normal as Vector3)).normalized()
		if n.dot(toward) > 0.0:
			n = - n
		var nl =  (g.basis.transposed() * n).normalized()
		var f =  _face(t, int(r.face_index), r.position as Vector3, nl)
		if f.is_empty():
			continue
		best_d = d
		best = f
		best.t = t
		best.p = p
		best.n = n
		best.l = r.position
	return best


func _hit(t: Target, inv: Transform3D, nl: Vector3, a_w: Vector3, b_w: Vector3, n0: Vector3) -> Dictionary:
	var r =  t.shape.tm.intersect_segment(inv * a_w, inv * b_w)
	if r.is_empty():
		return {}
	var n =  (inv.basis.transposed() * (r.normal as Vector3)).normalized()
	if absf(n.dot(n0)) < FACING:
		return {}
	return _face(t, int(r.face_index), r.position as Vector3, nl)


func _face(t: Target, f: int, p: Vector3, nl: Vector3) -> Dictionary:
	var sh =  t.shape
	var s =  0
	while s + 1 < sh.base.size() and sh.base[s + 1] <= f:
		s += 1
	if s >= sh.idx.size():
		return {}
	var ix: PackedInt32Array = sh.idx[s]
	var ti =  (f - sh.base[s]) * 3
	if ti + 2 >= ix.size():
		return {}
	var vv: PackedVector3Array = sh.rest[s]
	var a =  vv[ix[ti]]
	var b =  vv[ix[ti + 1]]
	var c =  vv[ix[ti + 2]]
	var fn =  (b - a).cross(c - a)
	return {"fs": s, "ft": ti, "bary": _bary(p, a, b, c), "sgn": 1.0 if fn.dot(nl) >= 0.0 else -1.0}


static func _bary(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector2:
	var v0 =  b - a
	var v1 =  c - a
	var v2 =  p - a
	var d00 =  v0.dot(v0)
	var d01 =  v0.dot(v1)
	var d11 =  v1.dot(v1)
	var d20 =  v2.dot(v0)
	var d21 =  v2.dot(v1)
	var den =  d00 * d11 - d01 * d01
	if absf(den) < 1e-18:
		return Vector2.ZERO
	return Vector2((d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den)


func _current(t: Target) -> Array:
	if t.part.is_empty():
		return t.shape.rest
	var out: Array = []
	for s in t.part.surfaces:
		out.append((s as Dictionary).arrays[Mesh.ARRAY_VERTEX])
	return out


func _moved(chunk: Chunk) -> void :
	var t: Target = chunk.target
	var moved: Array = t.part.get("moved", [])
	if moved.size() != t.shape.idx.size():
		_eval(chunk, 0, chunk.fs.size())
		return
	var n =  chunk.starts.size()
	for i in n:
		var a =  chunk.starts[i]
		var b =  chunk.starts[i + 1] if i + 1 < n else chunk.fs.size()
		var hit =  false
		for k in [a, (a + b) / 2, b - 1]:
			var mf: PackedByteArray = moved[chunk.fs[k]]
			var ix: PackedInt32Array = t.shape.idx[chunk.fs[k]]
			var ti =  chunk.ft[k]
			if mf[ix[ti]] != 0 or mf[ix[ti + 1]] != 0 or mf[ix[ti + 2]] != 0:
				hit = true
				break
		if hit:
			_eval(chunk, a, b)


func _eval(chunk: Chunk, from: int, to: int) -> void :
	var t: Target = chunk.target
	var cur =  _current(t)
	var idx: Array = t.shape.idx
	var lift =  t.lift
	evals += to - from
	var fs =  chunk.fs
	var ft =  chunk.ft
	var bary =  chunk.bary
	var off =  chunk.off
	var sgn =  chunk.sgn
	var along =  chunk.along
	var pos =  chunk.pos
	var nrm =  chunk.nrm
	var tan =  chunk.tan
	var last_s =  -1
	var last_t =  -1
	var ix =  PackedInt32Array()
	var vv =  PackedVector3Array()
	var a =  Vector3.ZERO
	var e1 =  Vector3.ZERO
	var e2 =  Vector3.ZERO
	var fn =  Vector3.ZERO
	var flat =  true
	for k in range(from, to):
		var si =  fs[k]
		var ti =  ft[k]
		if si != last_s:
			ix = idx[si]
			vv = cur[si]
			last_s = si
			last_t = -1
		if ti != last_t:
			last_t = ti
			a = vv[ix[ti]]
			e1 = vv[ix[ti + 1]] - a
			e2 = vv[ix[ti + 2]] - a
			fn = e1.cross(e2)
			flat = fn.length_squared() <= 1e-16
			if not flat:
				fn = fn.normalized()
		var nn =  fn * sgn[k]
		if flat:
			nn = nrm[k] if nrm[k] != Vector3.ZERO else Vector3.UP
		var bc =  bary[k]
		pos[k] = a + e1 * bc.x + e2 * bc.y + off[k] + nn * lift
		nrm[k] = nn
		var tg =  along[k]
		tg = tg - nn * tg.dot(nn)
		tg = tg.normalized() if tg.length_squared() > 1e-10 else nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
		var q =  k * 4
		tan[q] = tg.x
		tan[q + 1] = tg.y
		tan[q + 2] = tg.z
		tan[q + 3] = 1.0
	chunk.pos = pos
	chunk.nrm = nrm
	chunk.tan = tan


func _usable(t: Target) -> bool:
	if not is_instance_valid(t.geo) or not is_instance_valid(t.holder) or not is_instance_valid(t.root):
		return false
	if not t.holder.is_visible_in_tree() or not (t.root == t.holder or t.root.is_ancestor_of(t.holder)):
		return false
	if t.part.is_empty() and ( not t.geo.is_visible_in_tree() or t.geo.mesh != t.src):
		return false
	return _ready(t.shape) and t.shape.tm != null


func _targets_of(co: Node3D) -> Array:
	_pending = false
	var id =  co.get_instance_id()
	var list: Array = _lists.get(id, [])
	var stale =  list.is_empty()
	for each in list:
		var t =  each as Target
		if not is_instance_valid(t.geo) or (t.part.is_empty() and t.geo.mesh != t.src and t.geo.mesh != null and t.geo.mesh != t.seen):
			stale = true
			break
	if not stale:
		return list
	var old =  list
	list = []
	var specs: Array = []
	if co is Vehicle:
		if not (co as Vehicle).blood_warm:
			_pending = true
			return list
		specs = (co as Vehicle).blood_targets()
	else:
		specs = _specs_of(co)
	for sp in specs:
		if not _shapes.has((sp.src as Mesh).get_instance_id()) and (sp.part as Dictionary).is_empty():
			var frame =  Engine.get_process_frames()
			if _read_frame == frame:
				_pending = true
				return []
			_read_frame = frame
	for sp in specs:
		var t =  _same(old, sp)
		if t == null:
			t = _target(sp)
			if t != null and not t.part.is_empty():
				_live.append(t)
		if t != null:
			t.seen = t.geo.mesh
			list.append(t)
	for each in old:
		var o =  each as Target
		if not list.has(o) and o.chunks.is_empty():
			_live.erase(o)
	_lists[id] = list
	return list


func _same(old: Array, sp: Dictionary) -> Target:
	for each in old:
		var o =  each as Target
		if is_instance_valid(o.geo) and o.geo == sp.geo and o.src == sp.src and o.holder == sp.holder and is_same(o.part, sp.part):
			return o
	return null


func _specs_of(co: Node3D) -> Array:
	var out: Array = []
	var root =  co
	var found =  co.find_children("*", "MeshInstance3D", true, false)
	if co is MeshInstance3D:
		found.insert(0, co)
	if found.is_empty() and co.get_parent() is Node3D:
		root = co.get_parent() as Node3D
		for c in root.get_children():
			if c is MeshInstance3D:
				found.append(c)
	for n in found:
		var mi =  n as MeshInstance3D
		if mi.mesh == null or mi.has_meta(META):
			continue
		out.append({"geo": mi, "holder": mi, "at": Transform3D.IDENTITY, "part": {}, "src": mi.mesh, "root": root})
	return out


func _target(sp: Dictionary) -> Target:
	var geo =  sp.geo as MeshInstance3D
	var src =  sp.src as Mesh
	if geo == null or src == null:
		return null
	var t =  Target.new()
	t.geo = geo
	t.holder = sp.holder
	t.root = sp.get("root", sp.holder)
	t.at = sp.at
	t.src = src
	t.part = sp.part
	t.shape = shape_for(sp)
	if not t.part.is_empty():
		t.ver = int(t.part.get("ver", 0))
	var sc =  geo.global_transform.basis.get_scale()
	t.lift = LIFT / maxf((sc.x + sc.y + sc.z) / 3.0, 0.0001)
	return t


static func shape_for(sp: Dictionary) -> Shape:
	var src =  sp.src as Mesh
	var key =  src.get_instance_id()
	var sh: Shape = _shapes.get(key)
	if sh != null:
		return sh
	sh = Shape.new()
	var part: Dictionary = sp.part
	if part.is_empty():
		var r =  _rest_of(src)
		sh.rest = r[0]
		sh.idx = r[1]
		sh.base = r[2]
	else:
		var faces =  0
		for s in part.surfaces:
			var sd =  s as Dictionary
			var ix: PackedInt32Array = sd.arrays[Mesh.ARRAY_INDEX]
			sh.rest.append(sd.rest)
			sh.idx.append(ix)
			sh.base.append(faces)
			faces += ix.size() / 3
	sh.task = WorkerThreadPool.add_task(_build.bind(sh), false, "blood mesh")
	_shapes[key] = sh
	return sh


static func _build(sh: Shape) -> void :
	var total =  0
	for ix in sh.idx:
		total += (ix as PackedInt32Array).size()
	var faces =  PackedVector3Array()
	faces.resize(total)
	var w =  0
	for s in sh.idx.size():
		var vv: PackedVector3Array = sh.rest[s]
		var ix: PackedInt32Array = sh.idx[s]
		for k in ix.size():
			faces[w] = vv[ix[k]]
			w += 1
	var tm =  TriangleMesh.new()
	if total >= 3 and tm.create_from_faces(faces):
		sh.tm = tm


static func _ready(sh: Shape) -> bool:
	if sh == null:
		return false
	if sh.done:
		return true
	if sh.task >= 0 and not WorkerThreadPool.is_task_completed(sh.task):
		return false
	if sh.task >= 0:
		WorkerThreadPool.wait_for_task_completion(sh.task)
		sh.task = -1
	sh.done = true
	return true


static func prewarm(car: Vehicle) -> bool:
	for sp in car.blood_targets():
		var src =  (sp as Dictionary).src as Mesh
		if src == null or _shapes.has(src.get_instance_id()):
			continue
		shape_for(sp)
		if ((sp as Dictionary).part as Dictionary).is_empty():
			return false
	return true


static func _rest_of(mesh: Mesh) -> Array:
	var rest: Array = []
	var idx: Array = []
	var base =  PackedInt32Array()
	var faces =  0
	for i in mesh.get_surface_count():
		base.append(faces)
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			rest.append(PackedVector3Array())
			idx.append(PackedInt32Array())
			continue
		var a =  mesh.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if ix.is_empty():
			ix.resize(v.size())
			for k in v.size():
				ix[k] = k
		rest.append(v)
		idx.append(ix)
		faces += ix.size() / 3
	return [rest, idx, base]


func _open_chunk(t: Target, need: int) -> Chunk:
	var c: Chunk = t.open
	if c != null and is_instance_valid(c.mi) and c.fs.size() + need <= CHUNK_VERTS:
		return c
	c = Chunk.new()
	c.target = t
	c.mesh = ArrayMesh.new()
	c.mi = MeshInstance3D.new()
	c.mi.name = "BloodStains"
	BloodFX.layer(c.mi)
	c.mi.set_meta(META, true)
	c.mi.set_meta(GroundDrops.SHADOW_META, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	c.mi.mesh = c.mesh
	c.mi.material_override = _mat
	c.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	c.mi.visibility_range_end = view
	t.holder.add_child(c.mi)
	c.mi.transform = t.at
	t.chunks.append(c)
	t.open = c
	_chunks.append(c)
	return c


func flush() -> void :
	var t0 =  Time.get_ticks_usec()
	var i =  0
	while i < _live.size():
		var t =  _live[i] as Target
		if not is_instance_valid(t.geo):
			_live.remove_at(i)
			continue
		i += 1
		var ver =  int(t.part.get("ver", 0))
		if ver == t.ver:
			continue
		var skipped =  ver != t.ver + 1
		t.ver = ver
		var box: AABB = t.part.get("box", AABB())
		for each in t.chunks:
			var c =  each as Chunk
			if is_instance_valid(c.mi) and (skipped or c.box.intersects(box.grow(0.05))):
				if skipped:
					_eval(c, 0, c.fs.size())
				else:
					_moved(c)
				_dirty[c] = true
	while count > cap and not _chunks.is_empty():
		_drop(_chunks[0])
	cost_eval_us = Time.get_ticks_usec() - t0
	for each in _dirty:
		var c =  each as Chunk
		if is_instance_valid(c.mi):
			_upload(c)
	_dirty.clear()
	cost_flush_us = Time.get_ticks_usec() - t0


func _upload(c: Chunk) -> void :
	c.mesh.clear_surfaces()
	if c.tri.is_empty():
		return
	var arrays =  []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = c.pos
	arrays[Mesh.ARRAY_NORMAL] = c.nrm
	arrays[Mesh.ARRAY_TANGENT] = c.tan
	arrays[Mesh.ARRAY_COLOR] = c.col
	arrays[Mesh.ARRAY_TEX_UV] = c.uv
	arrays[Mesh.ARRAY_TEX_UV2] = c.uv2
	arrays[Mesh.ARRAY_CUSTOM0] = c.cus
	arrays[Mesh.ARRAY_INDEX] = c.tri
	c.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, 
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)


func _drop(c: Chunk) -> void :
	count -= c.stains
	_chunks.erase(c)
	_dirty.erase(c)
	var t =  c.target as Target
	if t != null:
		t.chunks.erase(c)
		if t.open == c:
			t.open = null
	if is_instance_valid(c.mi):
		c.mi.queue_free()


func drop_bodies(on: Dictionary) -> void :
	for id in _lists.keys():
		var co =  instance_from_id(int(id))
		if co == null or not on.has(co):
			continue
		for each in _lists[id]:
			var t =  each as Target
			for c in t.chunks.duplicate():
				_drop(c)
			_live.erase(t)
		_lists.erase(id)


func purge() -> void :
	for c in _chunks.duplicate():
		if not is_instance_valid((c as Chunk).mi):
			_drop(c)
	for id in _lists.keys():
		if instance_from_id(int(id)) == null:
			_lists.erase(id)
	for key in _shapes.keys():
		if instance_from_id(int(key)) == null and _ready(_shapes[key]):
			_shapes.erase(key)


func clear() -> void :
	for c in _chunks:
		if is_instance_valid((c as Chunk).mi):
			(c as Chunk).mi.queue_free()
	_chunks.clear()
	_dirty.clear()
	_queue.clear()
	_jobs.clear()
	_lists.clear()
	_live.clear()
	count = 0


func set_view(dist: float) -> void :
	view = dist
	for c in _chunks:
		if is_instance_valid((c as Chunk).mi):
			(c as Chunk).mi.visibility_range_end = view


func warm_node() -> MeshInstance3D:
	var c =  Chunk.new()
	c.mesh = ArrayMesh.new()
	c.pos = PackedVector3Array([Vector3(0, 0, 0), Vector3(0.01, 0, 0), Vector3(0, 0.01, 0)])
	c.nrm = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	c.tan = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	c.col = PackedColorArray([Color(0.5, 0.5, 0.5, 0), Color(0.5, 0.5, 0.5, 0), Color(0.5, 0.5, 0.5, 0)])
	c.uv = PackedVector2Array([Vector2(-0.1, -0.1), Vector2(0.1, -0.1), Vector2(-0.1, 0.1)])
	c.uv2 = PackedVector2Array([Vector2(0.002, 0.002), Vector2(0.002, 0.002), Vector2(0.002, 0.002)])
	c.cus = PackedFloat32Array([0.05, 0, 0.5, 1, 0.05, 0, 0.5, 1, 0.05, 0, 0.5, 1])
	c.tri = PackedInt32Array([0, 1, 2])
	_upload(c)
	var mi =  MeshInstance3D.new()
	BloodFX.layer(mi)
	mi.mesh = c.mesh
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
