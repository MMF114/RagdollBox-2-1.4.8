




















class_name DollGore
extends RefCounted

const ENTRY_R =  0.05
const EXIT_R =  0.09
const PISTOL_K =  0.55
const RIFLE_K =  0.7
const PATCH_IN =  Vector2i(4, 7)
const PATCH_OUT =  Vector2i(5, 8)
const PATCH_R_IN =  Vector2(0.6, 0.9)
const PATCH_R_OUT =  Vector2(0.45, 0.75)
const PATCH_STEP =  Vector2(0.55, 0.85)
const PATCH_TURN =  1.1
const PATCH_CHAIN =  0.6
const PATCH_REACH_IN =  3.2
const PATCH_REACH_OUT =  2.6
const PATCH_SINK =  Vector2(0.0, 0.35)
const PATCH_TAPER =  0.8
const ATTACH =  0.03
const BRAIN_BITS_IN =  Vector2i(1, 2)
const BRAIN_BITS_OUT =  Vector2i(3, 5)
const BRAIN_PUSH =  2.5


const MIN_R =  0.58



const MIN_CELLS =  3.0

const ENTRY_DEEP =  1.1
const EXIT_DEEP =  1.5




const CAP_BULLET =  0.42
const CAP_BLAST =  0.55

const BLAST_R =  Vector2(0.045, 0.075)
const BLAST_DEEP =  Vector2(0.05, 0.09)
const BITE_FACE_MIN =  0.15
const BITE_DENSITY =  70.0
const BITES_MAX =  7
const BITE_SURE =  0.2
const BITE_SPREAD =  0.85
const BITE_R =  Vector2(0.012, 0.03)
const BITE_SKEW =  1.6
const BITE_GROW =  Vector2(0.75, 1.3)
const BITE_WIDE =  0.3
const BITE_REACH =  0.36
const BITE_DEPTH_K =  1.2
const BITE_SINK =  0.35
const BITE_TAPER =  0.65
const BITE_LIFT =  0.3
const BITE_TEAR =  Vector2i(1, 3)
const BITE_TEAR_REACH =  2.2
const FRAGMENT_K =  0.32
const SLASH_LEN =  Vector2(0.09, 0.13)
const SLASH_MOUTH =  Vector2(0.006, 0.008)
const SLASH_TIP =  0.3
const SLASH_DEEP =  Vector2(0.3, 1.0)
const SLASH_DEPTH =  Vector2(0.02, 0.04)
const SLASH_SPACING =  0.006
const SLASH_WOBBLE =  0.4
const BLADE_BOTTOM =  0.25
const BLADE_LIFT =  0.3
const BLADE_PAD =  0.4
const STAB_MOUTH =  Vector2(0.006, 0.008)
const STAB_SLIT =  0.03
const STAB_CONES =  6
const STAB_MIN_IN =  0.35
const CAVE_R =  Vector2(0.9, 1.2)
const CAVE_DEEP =  Vector2(0.35, 1.2)
const CAVE_BOTTOM =  0.6
const CAVE_LIFT =  0.3
const CAP_CAVE =  0.45
const SPLIT_LEN =  Vector2(0.012, 0.03)
const SPLIT_MOUTH =  Vector2(0.003, 0.006)
const SPLIT_DEPTH =  Vector2(0.008, 0.02)
const SPLIT_SPACING =  0.005
const SPLIT_JAG =  0.8
const SPLIT_ARM_TURN =  0.4
const SPLIT_ARM_LEN =  Vector2(0.7, 1.15)
const SPLIT_TIP =  0.35
const SPLIT_FORK =  0.5
const SPLIT_FORK_ANGLE =  Vector2(1.0, 2.1)
static var max_rebuilds =  clampi(OS.get_processor_count() / 4, 1, 4)
static var facets =  false

static var _running =  0
var _roll =  -1.0
var _frames: Array = []
var _pristine: Dictionary = {}
var _rec: Array = []
var _recording =  false
var _later: Array = []
static var defer =  true
static var _later_frame =  -1
static var _later_us =  0
const LATER_BUDGET_US =  2000
static var _waiting: Array = []
static var _plan_key: Array = []
static var fast =  true
static var share_frames =  false
static var share =  true
static var _shared =  {}
static var native_plan =  true
static var _gc: Object = Native.make(&"GoreCore") if Native.voxels else null
static var _plan: Array = []

const PIECE_KICK =  0.6
const PIECE_LIFT =  0.4
const PIECE_FILL =  0.8
const PIECE_MIN =  0.015
const SAW_CRUMB =  9e-05
const SAW_REBUILD_MS =  180
const BARE_SLACK =  0.002

var avatar: PlayerAvatar
var ragdoll: Ragdoll
var structure =  false
var dirty: Dictionary = {}

var blocks: Dictionary = {}
var sawing: Dictionary = {}
var _saw_t: Dictionary = {}
var _saw_due: Dictionary = {}
var _saw_skin: Dictionary = {}
var _saw_runs: Dictionary = {}
var blocked: Dictionary = {}
var shortened: Dictionary = {}
static var flesh_checks =  true
var skin_serial: Dictionary = {}

var last_rebuild_ms =  0.0


var _task: Dictionary = {}

var _snap: Dictionary = {}

var _again: Dictionary = {}
var _queued: Dictionary = {}


func _init(body: PlayerAvatar) -> void :
	avatar = body


static func of(body: Object) -> DollGore:
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return null
	var g =  part.ragdoll.avatar.gore
	if g != null:
		g.ragdoll = part.ragdoll
	return g


static func roll_of(mark_seed: int) -> int:
	var r =  RandomNumberGenerator.new()
	r.seed = mark_seed
	return r.randi()




func bullet(part: String, pos: Vector3, dir: Vector3, power: float, out: Array, fragment =  false, 
		rng_seed =  -1) -> void :
	var mi =  avatar.part(part)
	if mi == null or blocked.has(part):
		return
	if facets:
		_carve_facets(part, DollFacets.bullet_cuts(part, mi.global_transform.affine_inverse(), 
			pos, dir, power, out))
		return
	var through =  BloodSpray.exits(part, power) if structure else BloodSpray.exit_marks(part, power)
	if not structure and rng_seed >= 0 and ( not _later.is_empty() or (defer and BloodSpray.hold)):
		_later.append(["bullet", part, pos, dir, power, out, fragment, rng_seed, through, _snapshot()])
		return
	_frames = []
	_bullet_now(part, mi.global_transform, pos, dir, power, out, fragment, rng_seed, through)


func _bullet_now(part: String, xf: Transform3D, pos: Vector3, dir: Vector3, power: float, out: Array, fragment: bool, 
		rng_seed: int, through: bool) -> void :
	var inv =  xf.affine_inverse()
	var a =  inv * pos
	var d =  (inv.basis * dir).normalized()
	var k: float = RIFLE_K if power >= BloodSpray.RIFLE_POWER else PISTOL_K
	if fragment:
		k = FRAGMENT_K
	var cap =  _cap(part, CAP_BULLET)
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi() if rng_seed < 0 else rng_seed
	_roll = rng.randf()
	var touched =  {}
	var r_in: float = minf(ENTRY_R * k, cap)
	_spread(xf * (a - d * r_in * 0.4), xf * (a + d * r_in * ENTRY_DEEP), r_in, r_in * 0.65, touched)
	_patch(part, a, r_in, PATCH_IN, PATCH_R_IN, PATCH_REACH_IN, rng, touched)
	if not out.is_empty() and through and not fragment:
		var b: Vector3 = inv * (out[0] as Vector3)
		var r_out: float = minf(EXIT_R * k, cap)
		_spread(xf * (b - d * r_out * EXIT_DEEP), xf * (b + d * r_out * 0.3), r_out * 0.5, r_out, touched)
		_patch(part, b, r_out, PATCH_OUT, PATCH_R_OUT, PATCH_REACH_OUT, rng, touched)
		if part == "head":
			_brain_bits(xf, b - d * r_out * EXIT_DEEP * 0.5, d, BRAIN_BITS_OUT, rng)
	if part == "head":
		_brain_bits(xf, a + d * r_in * ENTRY_DEEP, - d, BRAIN_BITS_IN, rng)
	_roll = -1.0
	_frames = []
	for p in touched:
		_rebuild(p)


func _brain_bits(xf: Transform3D, local: Vector3, dir: Vector3, count: Vector2i, rng: RandomNumberGenerator) -> void :
	if not GoreChunks.allowed() or not DollSkull.in_brain(local) or not avatar.is_inside_tree():
		return
	GoreChunks.of(avatar).bits("brain", [GoreChunks.BRAIN, GoreChunks.BRAIN.darkened(0.15), GoreChunks.FLESH_COLS[0]], 
		xf * local, (xf.basis * dir).normalized() * BRAIN_PUSH, rng.randi_range(count.x, count.y), rng)


func _patch(part: String, at: Vector3, r: float, count: Vector2i, size: Vector2, reach: float, 
		rng: RandomNumberGenerator, touched: Dictionary) -> void :
	var xf =  _xf_of(part)
	var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var fa =  _face_axis(at, half)
	var sn =  1.0 if at[fa] >= 0.0 else -1.0
	var au =  (fa + 1) % 3
	var av =  (fa + 2) % 3
	var base =  at
	base[fa] = sn * half[fa]
	var n0 =  Vector3.ZERO
	n0[fa] = sn
	var spots: Array[Vector2] = [Vector2.ZERO]
	var radii: Array[float] = [r]
	var ends: Array[Vector3] = [xf * (base - n0 * r * PATCH_SINK.y)]
	var heading =  rng.randf() * TAU
	for i in rng.randi_range(count.x, count.y):
		var last =  spots.size() - 1
		var from =  last if rng.randf() < PATCH_CHAIN else rng.randi_range(0, last)
		heading = heading + rng.randf_range( - PATCH_TURN, PATCH_TURN) if from == last else rng.randf() * TAU
		var rb =  r * rng.randf_range(size.x, size.y)
		var step =  (radii[from] + rb) * rng.randf_range(PATCH_STEP.x, PATCH_STEP.y)
		var s: Vector2 = spots[from] + Vector2.from_angle(heading) * step
		if s.length() > r * reach:
			from = 0
			heading = rng.randf() * TAU
			s = Vector2.from_angle(heading) * (r + rb) * rng.randf_range(PATCH_STEP.x, PATCH_STEP.y)
		var p =  base
		p[au] += s.x
		p[av] += s.y
		var land =  _land(part, p, half, fa, sn)
		var end: Vector3 = land[0] - (land[1] as Vector3) * rb * rng.randf_range(PATCH_SINK.x, PATCH_SINK.y)
		_spread(ends[from], end, radii[from] * PATCH_TAPER, rb, touched)
		spots.append(s)
		radii.append(rb)
		ends.append(end)


func _land(part: String, p: Vector3, half: Vector3, fa: int, sn: float) -> Array:
	var xf =  _xf_of(part)
	var host =  part
	var host_xf =  xf
	var sp =  p
	var nn =  Vector3.ZERO
	var over =  _outside(p, half)
	if over > 0.0:
		var best =  over
		var w =  xf * p
		for f: Array in _frame_all():
			var other: String = f[0]
			if other == part:
				continue
			var oh: Vector3 = f[3]
			var l: Vector3 = (f[1] as Transform3D) * w
			var dist =  _outside(l, oh)
			if dist < ATTACH and dist < best:
				best = dist
				host = other
				host_xf = f[6]
				sp = l
	if host == part:
		var face =  fa
		var fs =  sn
		var deepest =  0.0
		for ax: int in [(fa + 1) % 3, (fa + 2) % 3]:
			var o =  absf(sp[ax]) - half[ax]
			if o <= 0.0:
				continue
			var sg =  1.0 if sp[ax] >= 0.0 else -1.0
			sp[ax] = sg * half[ax]
			sp[fa] -= sn * o
			if o > deepest:
				deepest = o
				face = ax
				fs = sg
		sp[fa] = clampf(sp[fa], - half[fa], half[fa])
		nn[face] = fs
	else:
		var oh: Vector3 = (DollGeometry.PARTS[host].size as Vector3) * 0.5
		var e =  Vector3(absf(sp.x) - oh.x, absf(sp.y) - oh.y, absf(sp.z) - oh.z)
		var ax =  0
		for i in 3:
			if e[i] > e[ax]:
				ax = i
		var sg =  1.0 if sp[ax] >= 0.0 else -1.0
		sp = sp.clamp( - oh, oh)
		sp[ax] = sg * oh[ax]
		nn[ax] = sg
	return [host_xf * sp, (host_xf.basis * nn).normalized()]


func _xf_of(part: String) -> Transform3D:
	for f: Array in _frame_all():
		if f[0] == part:
			return f[6]
	return avatar.part(part).global_transform


func _snapshot() -> Array:
	_frames = []
	var fr =  _frame_all()
	_frames = []
	return fr


func _frame_all() -> Array:
	if _frames.is_empty():
		if share_frames:
			var key =  avatar.get_instance_id()
			var hit: Variant = _shared.get(key)
			if hit == null:
				hit = _build_frames()
				_shared[key] = hit
			_frames = hit
		else:
			_frames = _build_frames()
	return _frames


func _build_frames() -> Array:
	var out: Array = []
	for other in avatar.part_names():
		var mi =  avatar.part(other)
		if mi == null:
			continue
		var xf =  mi.global_transform
		var oh: Vector3 = (DollGeometry.PARTS[other].size as Vector3) * 0.5
		var sc =  xf.basis.get_scale()
		var k =  maxf(absf(sc.x), maxf(absf(sc.y), absf(sc.z)))
		out.append([other, xf.affine_inverse(), xf.origin, oh, oh.length() * k, k, xf])
	return out


func _spread(from: Vector3, to: Vector3, r_from: float, r_to: float, touched: Dictionary, draw =  Vector2(-1.0, -1.0)) -> void :
	var r_max =  maxf(r_from, r_to)
	var seg =  to - from
	var seg_sq =  maxf(seg.length_squared(), 1e-12)
	for f: Array in _frame_all():
		var centre: Vector3 = f[2]
		var k: float = f[5]
		var along =  clampf((centre - from).dot(seg) / seg_sq, 0.0, 1.0)
		if centre.distance_to(from + seg * along) > float(f[4]) + r_max * k + 0.0001:
			continue
		var other: String = f[0]
		var inv: Transform3D = f[1]
		var l0 =  inv * from
		var l1 =  inv * to
		var oh: Vector3 = f[3]
		var near =  false
		for i in 5:
			var t =  i / 4.0
			if _outside(l0.lerp(l1, t), oh) < lerpf(r_from, r_to, t):
				near = true
				break
		if not near:
			continue
		var cap =  _cap(other, CAP_BULLET)
		if _recording:
			_rec.append([other, l0, l1, minf(r_from, cap), minf(r_to, cap), _roll])
		elif _cut(other, l0, l1, minf(r_from, cap), minf(r_to, cap), draw):
			touched[other] = true


static func _outside(p: Vector3, half: Vector3) -> float:
	return Vector3(maxf(absf(p.x) - half.x, 0.0), maxf(absf(p.y) - half.y, 0.0), 
		maxf(absf(p.z) - half.z, 0.0)).length()


static func _face_axis(p: Vector3, half: Vector3) -> int:
	var best =  0
	for i in 3:
		if half[i] - absf(p[i]) < half[best] - absf(p[best]):
			best = i
	return best



func blast(part: String, pos: Vector3, normal: Vector3, strength: float, rng_seed =  -1) -> void :
	var mi =  avatar.part(part)
	if mi == null or blocked.has(part):
		return
	if facets:
		_carve_facets(part, DollFacets.blast_cuts(part, mi.global_transform.affine_inverse(), 
			pos, normal, strength))
		return
	var blk: DollVoxels = blocks.get(part)
	if blk == null:
		blk = _fresh_block(part)
	var key: Array = [avatar.get_instance_id(), part, pos, normal, strength, rng_seed, blk.offset, blk.size, blk.vox, blk.dims, 
		Engine.get_physics_frames(), Engine.get_process_frames()] if rng_seed >= 0 and fast else []
	var shared =  not key.is_empty() and key == _plan_key
	if not structure and defer and rng_seed >= 0:
		_later.append(["blast", part, pos, normal, strength, rng_seed, blk, _plan if shared else null, 
			null if shared else _snapshot()])
		return
	var plan: Array
	if shared:
		plan = _plan
	else:
		_frames = []
		plan = _blast_plan(part, mi.global_transform, pos, normal, strength, rng_seed, blk)
		_plan_key = key
		_plan = plan
	_apply_plan(plan)


func blade(part: String, pos: Vector3, normal: Vector3, dir: Vector3, power: float, depth: float, slash: bool, 
		rng_seed =  -1) -> void :
	var mi =  avatar.part(part)
	if mi == null or blocked.has(part) or facets:
		return
	_frames = []
	var xf =  mi.global_transform
	var inv =  xf.affine_inverse()
	var box: Vector3 = DollGeometry.PARTS[part].size
	var half =  box * 0.5
	var a =  inv * pos
	var fa =  _face_axis(a, half)
	var ln =  (inv.basis * normal).normalized()
	if absf(ln[fa]) < 0.3:
		fa = 0
		for i in 3:
			if absf(ln[i]) > absf(ln[fa]):
				fa = i
	var sn =  1.0 if a[fa] >= 0.0 else -1.0
	a = a.clamp( - half, half)
	a[fa] = sn * half[fa]
	var n =  Vector3.ZERO
	n[fa] = sn
	var s =  clampf(power, 0.0, 1.0)
	var reach =  BITE_REACH * box[fa]
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi() if rng_seed < 0 else rng_seed
	var blk: DollVoxels = blocks.get(part)
	if blk == null:
		blk = _fresh_block(part)
	var vox =  maxf(blk.vox.x, maxf(blk.vox.y, blk.vox.z))
	var touched =  {}
	var au =  (fa + 1) % 3
	var av =  (fa + 2) % 3
	if slash:
		var t =  inv.basis * dir
		t[fa] = 0.0
		if t.length_squared() < 1e-08:
			t = Vector3.ZERO
			t[au] = 1.0
		t = t.normalized()
		var side =  n.cross(t).normalized()
		var length =  lerpf(SLASH_LEN.x, SLASH_LEN.y, s)
		var mouth =  lerpf(SLASH_MOUTH.x, SLASH_MOUTH.y, s)
		var deep =  clampf(depth, SLASH_DEPTH.x, SLASH_DEPTH.y)
		var wobble =  rng.randf_range( - SLASH_WOBBLE, SLASH_WOBBLE) * mouth
		var count =  maxi(2, ceili(length / SLASH_SPACING) + 1)
		for i in count:
			var f =  float(i) / (count - 1)
			var shape =  sqrt(sin(PI * f))
			var p =  a + t * (f - 0.5) * length + side * wobble * sin(PI * f)
			var land =  _land(part, p, half, fa, sn)
			_cone(land[0], land[1], - (land[1] as Vector3), mouth * lerpf(SLASH_TIP, 1.0, shape), 
				minf(deep, reach) * lerpf(SLASH_DEEP.x, SLASH_DEEP.y, shape), vox, rng, touched)
	else:
		var d =  (inv.basis * dir).normalized()
		if d.dot(n) > - STAB_MIN_IN:
			d = (d - n * (d.dot(n) + 0.6)).normalized()
		var mouth =  lerpf(STAB_MOUTH.x, STAB_MOUTH.y, s)
		var into =  clampf(depth, mouth, maxf(reach, mouth))
		var ang =  rng.randf() * TAU
		var slit =  Vector3.ZERO
		slit[au] = cos(ang)
		slit[av] = sin(ang)
		var wd =  (xf.basis * d).normalized()
		for i in STAB_CONES:
			var f =  float(i) / (STAB_CONES - 1)
			var shape =  sqrt(sin(PI * f))
			var p =  a + slit * (f - 0.5) * STAB_SLIT
			_cone(xf * p, (xf.basis * n).normalized(), wd, mouth * lerpf(SLASH_TIP, 1.0, shape), 
				into * lerpf(SLASH_DEEP.x, SLASH_DEEP.y, shape), vox, rng, touched)
	_roll = -1.0
	_frames = []
	for p in touched:
		_rebuild(p)


func blunt(part: String, pos: Vector3, normal: Vector3, dir: Vector3, cave: float, lac: float, face: float, 
		rng_seed =  -1) -> void :
	if (cave <= 0.0 and lac <= 0.0) or face <= 0.0:
		return
	var mi =  avatar.part(part)
	if mi == null or blocked.has(part) or facets:
		return
	_frames = []
	var xf =  mi.global_transform
	var inv =  xf.affine_inverse()
	var box: Vector3 = DollGeometry.PARTS[part].size
	var half =  box * 0.5
	var a =  inv * pos
	var fa =  _face_axis(a, half)
	var ln =  (inv.basis * normal).normalized()
	if absf(ln[fa]) < 0.3:
		fa = 0
		for i in 3:
			if absf(ln[i]) > absf(ln[fa]):
				fa = i
	var sn =  1.0 if a[fa] >= 0.0 else -1.0
	a = a.clamp( - half, half)
	a[fa] = sn * half[fa]
	var n =  Vector3.ZERO
	n[fa] = sn
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi() if rng_seed < 0 else rng_seed
	var blk: DollVoxels = blocks.get(part)
	if blk == null:
		blk = _fresh_block(part)
	var vox =  maxf(blk.vox.x, maxf(blk.vox.y, blk.vox.z))
	var touched =  {}
	var r =  0.0
	if cave > 0.0:
		r = minf(face * lerpf(CAVE_R.x, CAVE_R.y, cave), _cap(part, CAP_CAVE))
		var sink =  minf(r * lerpf(CAVE_DEEP.x, CAVE_DEEP.y, cave), BITE_REACH * box[fa])
		var at =  xf * a
		var wn =  (xf.basis * n).normalized()
		var pad =  vox * BLADE_PAD
		_roll = rng.randf()
		_spread(at + wn * r * CAVE_LIFT, at - wn * sink, r + pad, r * CAVE_BOTTOM + pad, touched, 
			Vector2(r, r * CAVE_BOTTOM))
	if lac > 0.0:
		var au =  (fa + 1) % 3
		var t =  inv.basis * dir
		t[fa] = 0.0
		if t.length_squared() < 1e-08:
			t = Vector3.ZERO
			t[au] = 1.0
		t = t.normalized()
		var along =  n.cross(t).normalized().rotated(n, rng.randf_range( - SPLIT_ARM_TURN, SPLIT_ARM_TURN))
		var arms: Array[Vector3] = [along, - along]
		if part == "head" and lac >= SPLIT_FORK:
			arms.append(along.rotated(n, rng.randf_range(SPLIT_FORK_ANGLE.x, SPLIT_FORK_ANGLE.y)
				* (1.0 if rng.randf() < 0.5 else -1.0)))
		var length =  lerpf(SPLIT_LEN.x, SPLIT_LEN.y, lac)
		var mouth =  lerpf(SPLIT_MOUTH.x, SPLIT_MOUTH.y, lac)
		var deep =  minf(lerpf(SPLIT_DEPTH.x, SPLIT_DEPTH.y, lac), BITE_REACH * box[fa])
		for arm in arms:
			var side =  n.cross(arm).normalized()
			var reach =  r + length * rng.randf_range(SPLIT_ARM_LEN.x, SPLIT_ARM_LEN.y)
			var count =  maxi(2, ceili(reach / SPLIT_SPACING) + 1)
			var jag =  0.0
			for i in count:
				var f =  float(i) / (count - 1)
				jag = clampf(jag + rng.randf_range( - SPLIT_JAG, SPLIT_JAG) * mouth, - mouth * 1.5, mouth * 1.5)
				var land =  _land(part, a + arm * f * reach + side * jag, half, fa, sn)
				var shape =  lerpf(1.0, SPLIT_TIP, f)
				_cone(land[0], land[1], - (land[1] as Vector3), mouth * shape * rng.randf_range(0.8, 1.2), deep * shape, 
					vox, rng, touched)
	_roll = -1.0
	_frames = []
	for p in touched:
		_rebuild(p)


func saw(part: String, pts: PackedVector3Array, axis: Vector3, rng_seed: int) -> void :
	var mi =  avatar.part(part)
	if mi == null or blocked.has(part) or facets or ragdoll == null:
		return
	var k =  (DollGeometry.PARTS[part].size as Vector3) / ragdoll.full_box(part)
	var blk: DollVoxels = blocks.get(part)
	if blk == null:
		blk = _fresh_block(part)
	var rng =  RandomNumberGenerator.new()
	rng.seed = rng_seed
	var rem =  maxf(DollSaw.KERF_R, _layer(blk, axis))
	var did =  false
	for i in pts.size() - 1:
		_roll = rng.randf()
		var had: DollVoxels = blocks.get(part)
		var kept =  had.cuts.size() if had != null else 0
		if _cut(part, pts[i] * k, pts[i + 1] * k, rem, rem, Vector2.ONE * DollSaw.KERF_R):
			did = true
			var now_blk: DollVoxels = blocks.get(part)
			if now_blk != null:
				for c in range(kept, now_blk.cuts.size()):
					(now_blk.cuts[c] as Dictionary)["saw"] = true
				if not _saw_runs.has(part):
					_saw_runs[part] = []
				(_saw_runs[part] as Array).append([pts[i] * k, pts[i + 1] * k, rem])
	_roll = -1.0
	if did:
		sawing[part] = true
		if structure:
			return
		var now =  Time.get_ticks_msec()
		if now - int(_saw_t.get(part, 0)) >= SAW_REBUILD_MS:
			_saw_t[part] = now
			_saw_due.erase(part)
			_rebuild(part)
		else:
			_saw_due[part] = true


static func _layer(blk: DollVoxels, n: Vector3) -> float:
	return 0.5 * maxf(absf(n.x) * blk.vox.x, maxf(absf(n.y) * blk.vox.y, absf(n.z) * blk.vox.z)) + 0.001


static func mask(block: DollVoxels, part: String, doll: Ragdoll, cells: Array) -> void :
	var k =  (DollGeometry.PARTS[part].size as Vector3) / doll.full_box(part)
	for i in block.dims.x:
		for j in block.dims.y:
			for kk in block.dims.z:
				var id =  block.idx(i, j, kk)
				if block.present[id] == 0:
					continue
				var p =  (block.centre(i, j, kk) + block.offset) / k
				var in_cell =  false
				for c: DollCells.Cell in cells:
					if c.has(p):
						in_cell = true
						break
				if not in_cell:
					block.present[id] = 0
					block.removed += 1
	block.anchors.clear()


func keep_cells(part: String, own: Array) -> void :
	if own.is_empty():
		return
	if structure:
		var sb: DollVoxels = blocks.get(part)
		if sb != null:
			mask(sb, part, ragdoll, own)
		return
	if avatar.part(part) == null or blocked.has(part):
		return
	_bare_side(part, own)


func _bare_side(part: String, own: Array) -> void :
	var half =  (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var k =  (DollGeometry.PARTS[part].size as Vector3) / ragdoll.full_box(part)
	var cell =  BloodProps.CELL
	var block: DollVoxels = blocks.get(part)
	var gone: Array = _saw_skin.get(part, [PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray()])
	_saw_skin[part] = gone
	var fresh: Array = []
	for f in 6:
		var lat =  BloodSurface.lattice(half, f)
		var frame: Transform3D = lat[0]
		var nu: int = lat[2]
		var nv: int = lat[3]
		var m: PackedByteArray = gone[f]
		if m.is_empty():
			m.resize(nu * nv)
		var lost =  PackedInt32Array()
		var base =  (frame.origin + (frame.basis.x + frame.basis.y) * (cell * 0.5)) / k
		var bx =  frame.basis.x * cell / k
		var by =  frame.basis.y * cell / k
		for y in nv:
			var spans =  PackedVector2Array()
			for c: DollCells.Cell in own:
				var x0 =  0.0
				var x1 =  float(nu - 1)
				for pl: Array in c.planes:
					var n: Vector3 = pl[0]
					var al =  n.dot(bx)
					var be =  float(pl[1]) + BARE_SLACK - n.dot(base) - n.dot(by) * y
					if absf(al) < 1e-09:
						if be < 0.0:
							x1 = -1.0
						continue
					if al > 0.0:
						x1 = minf(x1, be / al)
					else:
						x0 = maxf(x0, be / al)
				if x1 >= x0:
					spans.append(Vector2(x0, x1))
			var keep =  PackedInt32Array()
			keep.resize(nu)
			for sp in spans:
				for x in range(maxi(0, ceili(sp.x)), mini(nu - 1, floori(sp.y)) + 1):
					keep[x] = 1
			var row =  y * nu
			for x in nu:
				if keep[x] == 0 and m[row + x] == 0:
					m[row + x] = 1
					lost.append(row + x)
		gone[f] = m
		fresh.append(lost)
	var show =  gone
	if block != null:
		_merge_skin(block, gone)
		show = block.skin_gone
	_share_skin(part, show, fresh)


static func _merge_skin(block: DollVoxels, gone: Array) -> void :
	if block.skin_gone.size() != 6:
		block.skin_gone = [PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray(), PackedByteArray()]
	for f in 6:
		var src: PackedByteArray = gone[f]
		var dst: PackedByteArray = block.skin_gone[f]
		if src.is_empty():
			continue
		if dst.size() != src.size():
			block.skin_gone[f] = src.duplicate()
			continue
		for i in src.size():
			if src[i] != 0:
				dst[i] = 1
		block.skin_gone[f] = dst


func _cone(at: Vector3, out: Vector3, into: Vector3, r: float, deep: float, vox: float, rng: RandomNumberGenerator, 
		touched: Dictionary) -> void :
	var rem =  r + vox * BLADE_PAD
	_roll = rng.randf()
	_spread(at + out * r * BLADE_LIFT, at + into * deep, rem, rem, touched, Vector2(r, r * BLADE_BOTTOM))


func _apply_plan(plan: Array) -> void :
	var touched =  {}
	for c: Array in plan:
		_roll = c[5]
		if _cut(c[0], c[1], c[2], c[3], c[4]):
			touched[c[0]] = true
	_roll = -1.0
	for t in touched:
		_rebuild(t)


func _run_later(all: bool) -> void :
	var frame =  Engine.get_process_frames()
	if frame != _later_frame:
		_later_frame = frame
		_later_us = 0
	while not _later.is_empty():
		if not all and not BloodFX.repeatable and _later_us >= LATER_BUDGET_US:
			return
		var t0 =  Time.get_ticks_usec()
		var e: Array = _later.pop_front()
		if e[0] == "blast":
			var plan: Variant = e[7]
			if plan == null:
				_frames = e[8]
				plan = _blast_plan(e[1], _xf_of(e[1]), e[2], e[3], e[4], e[5], e[6])
				_frames = []
			_apply_plan(plan)
		else:
			_frames = e[9]
			_bullet_now(e[1], _xf_of(e[1]), e[2], e[3], e[4], e[5], e[6], e[7], e[8])
			_frames = []
		_later_us += Time.get_ticks_usec() - t0


func _blast_plan(part: String, xf: Transform3D, pos: Vector3, normal: Vector3, strength: float, rng_seed: int, 
		blk: DollVoxels) -> Array:
	if _gc != null and native_plan and rng_seed >= 0:
		var fr =  _frame_all()
		for i in fr.size():
			if fr[i][0] == part:
				var plan: Array = _gc.blast_plan(fr, i, pos, normal, strength, rng_seed, blk.offset, blk.size, blk.vox, blk.dims)
				_frames = []
				return plan
	var s =  clampf(strength, 0.0, 1.0)
	var inv =  xf.affine_inverse()
	var toward =  (inv.basis * normal).normalized()
	var box: Vector3 = DollGeometry.PARTS[part].size
	var half =  box * 0.5
	var faces: Array[int] = []
	var weights: Array[float] = []
	var facing =  0.0
	for f in 6:
		var ax =  f >> 1
		var sg =  1.0 if f & 1 == 0 else -1.0
		var c =  toward[ax] * sg
		if c <= BITE_FACE_MIN:
			continue
		var w =  c * box[(ax + 1) % 3] * box[(ax + 2) % 3]
		faces.append(f)
		weights.append(w)
		facing += w
	if faces.is_empty():
		return []
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi() if rng_seed < 0 else rng_seed
	var count =  mini(BITES_MAX, int(s * BITE_DENSITY * facing + rng.randf()))
	if count == 0 and s >= BITE_SURE:
		count = 1
	var thin =  minf(box.x, minf(box.y, box.z))
	var touched =  {}
	_rec = []
	_recording = true
	for _b in count:
		var pick =  rng.randf() * facing
		var fi =  0
		while fi < faces.size() - 1 and pick > weights[fi]:
			pick -= weights[fi]
			fi += 1
		var ax =  faces[fi] >> 1
		var sg =  1.0 if faces[fi] & 1 == 0 else -1.0
		var au =  (ax + 1) % 3
		var av =  (ax + 2) % 3
		var p =  Vector3.ZERO
		p[ax] = sg * half[ax]
		p[au] = rng.randf_range( - half[au], half[au]) * BITE_SPREAD
		p[av] = rng.randf_range( - half[av], half[av]) * BITE_SPREAD
		var n =  Vector3.ZERO
		n[ax] = sg
		var r =  lerpf(BITE_R.x, BITE_R.y, pow(rng.randf(), BITE_SKEW)) * lerpf(BITE_GROW.x, BITE_GROW.y, s)
		r = minf(r, BITE_WIDE * thin)
		r = minf(r, BITE_REACH * box[ax] / BITE_DEPTH_K)
		var ci =  Vector3i.ZERO
		for a in 3:
			ci[a] = clampi(int(floor((p[a] - blk.offset[a] + blk.size[a] * 0.5) / blk.vox[a])), 0, blk.dims[a] - 1)
		var core =  blk.centre(ci.x, ci.y, ci.z) + blk.offset
		var to =  p - n * r * BITE_SINK
		if (core - p).dot( - n) > (to - p).dot( - n):
			to = core
		_roll = rng.randf()
		_spread(xf * (p + n * r * BITE_LIFT), xf * to, r, r * BITE_TAPER, touched)
		_patch(part, p, r, BITE_TEAR, PATCH_R_OUT, BITE_TEAR_REACH, rng, touched)
	_recording = false
	_roll = -1.0
	_frames = []
	var out =  _rec
	_rec = []
	return out




func _notification(what: int) -> void :
	if what == NOTIFICATION_PREDELETE:
		for part in _task.keys():
			WorkerThreadPool.wait_for_task_completion(_task[part])
		_running -= _task.size()
		_task.clear()
		_snap.clear()
		_queued.clear()










const LAND_BUDGET_US =  2000
static var _land_frame =  -1
static var _land_us =  0
static var land_cap =  true


func poll() -> void :
	DollSection.land()
	if not _saw_due.is_empty():
		_saw_late()
	if not _later.is_empty():
		_run_later(false)
	if _task.is_empty() and _waiting.is_empty():
		return
	var frame =  Engine.get_process_frames()
	if frame != _land_frame:
		_land_frame = frame
		_land_us = 0
	for part in _task.keys():
		var id: int = _task[part]
		if not WorkerThreadPool.is_task_completed(id):
			continue
		if land_cap and _land_us > LAND_BUDGET_US and not BloodFX.repeatable:
			break
		var t0 =  Time.get_ticks_usec()
		WorkerThreadPool.wait_for_task_completion(id)
		_task.erase(part)
		_running -= 1
		_apply(part)
		_land_us += Time.get_ticks_usec() - t0
		if _again.has(part):
			_again.erase(part)
			_start(part)
	_pump()


static func _pump() -> void :
	while _running < max_rebuilds and not _waiting.is_empty():
		var w: Array = _waiting.pop_front()
		var g: DollGore = (w[0] as WeakRef).get_ref()
		if g != null and g._queued.has(w[1]):
			g._launch(w[1])





func flush() -> void :
	_finish_all()
	if ragdoll != null and is_instance_valid(ragdoll) and ragdoll.limbs != null and ragdoll.limbs.stumps != null:
		ragdoll.limbs.stumps.flush()


func _finish_all() -> void :
	_run_later(true)
	for part in _queued.keys():
		_launch(part)
	while not _task.is_empty():
		for part in _task.keys():

			WorkerThreadPool.wait_for_task_completion(_task[part])
			_task.erase(part)
			_running -= 1
			_apply(part)
			if _again.has(part):
				_again.erase(part)
				_launch(part)



func block(part: String) -> void :
	blocked[part] = true


func flesh_at(part: String, p: Vector3, face =  -1) -> bool:
	if not flesh_checks:
		return true
	if blocked.has(part):
		return false
	var b: DollVoxels = blocks.get(part)
	return b == null or b.flesh_at(p, face)


func shorten(part: String, box: Vector3, off: Vector3, axis: int, keep: float) -> void :
	shortened[part] = [box, off, axis, keep]
	_pristine.erase(part)
	var old: DollVoxels = blocks.get(part)
	if old == null or facets or old is DollFacets:
		return
	var block =  _block_for(part)
	for c in old.cuts:
		var a: Vector3 = (c.a as Vector3) + old.offset - off
		block.carve(a, a + (c.ab as Vector3), float(c.r0), float(c.r1), float(c.roll))
	if old.removed > 0:
		var g =  old.grid()
		for i in block.dims.x:
			for j in block.dims.y:
				for k in block.dims.z:
					var id =  block.idx(i, j, k)
					if block.present[id] != 0 and not DollVoxels.solid_in(g, block.centre(i, j, k) + block.offset):
						block.present[id] = 0
						block.removed += 1
	blocks[part] = block
	if structure:
		dirty[part] = true
		return
	var mi =  avatar.part(part)
	if mi == null or blocked.has(part):
		return
	_show(part, block, mi)


func _block_for(part: String) -> DollVoxels:
	var spec: Dictionary = DollGeometry.PARTS[part]
	var size: Vector3 = spec.size
	var off =  Vector3.ZERO
	var short: Array = shortened.get(part, [])
	if not short.is_empty():
		size = short[0]
		off = short[1]
	var cell =  _voxel_size(spec.size, GameSettings.GORE_VOXEL_DEFAULT if structure else GameSettings.gore_voxel)
	var block =  DollVoxels.new(part, size, cell, avatar.part_colour(part), avatar.appearance)
	block.offset = off
	if not short.is_empty():
		var ax: int = short[2]
		block.skin_dims[ax] = maxi(1, roundi(float(block.skin_dims[ax]) * float(short[3])))
	if _saw_skin.has(part):
		_merge_skin(block, _saw_skin[part])
	return block


func _saw_late() -> void :
	var now =  Time.get_ticks_msec()
	for part: String in _saw_due.keys():
		if now - int(_saw_t.get(part, 0)) >= SAW_REBUILD_MS:
			_saw_t[part] = now
			_saw_due.erase(part)
			_rebuild(part)


func unsaw(part: String) -> void :
	var runs: Array = _saw_runs.get(part, [])
	_saw_runs.erase(part)
	_saw_due.erase(part)
	var block: DollVoxels = blocks.get(part)
	if runs.is_empty() or block == null or block is DollFacets:
		return
	var keep: Array = []
	for c: Dictionary in block.cuts:
		if not c.get("saw", false):
			keep.append(c)
	block.cuts = keep
	var back =  0
	for run: Array in runs:
		var a: Vector3 = (run[0] as Vector3) - block.offset
		var b: Vector3 = (run[1] as Vector3) - block.offset
		var r: float = run[2]
		var ab =  b - a
		var len_sq =  ab.length_squared()
		var lo =  a.min(b) - Vector3.ONE * r * 1.4
		var hi =  a.max(b) + Vector3.ONE * r * 1.4
		var i0 =  maxi(0, floori((lo.x + block.size.x * 0.5) / block.vox.x))
		var i1 =  mini(block.dims.x - 1, ceili((hi.x + block.size.x * 0.5) / block.vox.x))
		var j0 =  maxi(0, floori((lo.y + block.size.y * 0.5) / block.vox.y))
		var j1 =  mini(block.dims.y - 1, ceili((hi.y + block.size.y * 0.5) / block.vox.y))
		var k0 =  maxi(0, floori((lo.z + block.size.z * 0.5) / block.vox.z))
		var k1 =  mini(block.dims.z - 1, ceili((hi.z + block.size.z * 0.5) / block.vox.z))
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				for kk in range(k0, k1 + 1):
					var id =  block.idx(i, j, kk)
					if block.present[id] != 0:
						continue
					var c =  block.centre(i, j, kk)
					var t =  0.0 if len_sq < 1e-09 else clampf((c - a).dot(ab) / len_sq, 0.0, 1.0)
					if (c - (a + ab * t)).length() < r:
						block.present[id] = 1
						back += 1
	block.removed = maxi(0, block.removed - back)
	_rebuild(part)


func clear() -> void :
	_saw_due.clear()
	_saw_runs.clear()
	_saw_skin.clear()
	sawing.clear()
	blocked.clear()
	shortened.clear()
	skin_serial.clear()
	dirty.clear()
	_pristine.clear()
	_later.clear()
	if structure:
		blocks.clear()
		return
	_finish_all()
	_snap.clear()
	_again.clear()
	for part in blocks.keys():
		var mi =  avatar.part(part)
		if mi != null:
			mi.mesh = avatar.rebuild_part_mesh(part)
			mi.visible = true
		_share_skin(part, [], [])
	blocks.clear()
	if avatar.face != null:
		avatar.face.seat_gore([], DollGeometry.PARTS["head"].size)


func removed_voxels() -> int:
	var n =  0
	for part in blocks:
		n += (blocks[part] as DollVoxels).removed
	return n



static func _cap(part: String, share: float) -> float:
	var box: Vector3 = DollGeometry.PARTS[part].size
	return share * minf(box.x, minf(box.y, box.z))


func _carve(part: String, from: Vector3, to: Vector3, r_from: float, r_to: float) -> void :
	if _cut(part, from, to, r_from, r_to):
		_rebuild(part)


func _cut(part: String, from: Vector3, to: Vector3, r_from: float, r_to: float, draw =  Vector2(-1.0, -1.0)) -> bool:
	var block: DollVoxels = blocks.get(part)
	var fresh =  block == null
	if fresh:
		block = _fresh_block(part)
		blocks[part] = block
	var floor_r =  MIN_R * minf(block.vox.x, minf(block.vox.y, block.vox.z))
	var kept =  block.cuts.size()
	if block.carve(from - block.offset, to - block.offset, maxf(r_from, floor_r), maxf(r_to, floor_r), _roll, 
			draw.x, draw.y, draw.x >= 0.0) > 0 or block.cuts.size() > kept:
		if fresh:
			_pristine.erase(part)
		return true
	if fresh:
		blocks.erase(part)
		_pristine[part] = [block, _block_key(part)]
	return false


func _fresh_block(part: String) -> DollVoxels:
	if not fast:
		return _block_for(part)
	var spare: Array = _pristine.get(part, [])
	if not spare.is_empty() and spare[1] == _block_key(part):
		return spare[0]
	return _block_for(part)


func _block_key(part: String) -> Array:
	return [GameSettings.gore_voxel, GameSettings.gore_smooth, avatar.part_colour(part), avatar.appearance.get("skin_color"), 
		DollTissue.cloth(avatar.appearance, part)]


func _rebuild(part: String) -> void :
	var block: DollVoxels = blocks.get(part)
	if structure:
		if block != null and not blocked.has(part):
			dirty[part] = true
		return
	var mi =  avatar.part(part)
	if block == null or mi == null or blocked.has(part):
		return
	_settle(part, block)
	_show(part, block, mi)


func resettle(rd: Ragdoll, parts: Array) -> void :
	ragdoll = rd
	if structure:
		return
	for part in parts:
		var block: DollVoxels = blocks.get(part)
		var mi =  avatar.part(part)
		if block == null or mi == null or blocked.has(part):
			continue
		if _settle(part, block):
			_show(part, block, mi)


func _settle(part: String, block: DollVoxels) -> bool:
	if ragdoll == null or block is DollFacets or block.removed == 0 or not ragdoll.bodies.has(part):
		return false
	var lab =  DollIslands.label(block)
	var labels: PackedInt32Array = lab[0]
	var sizes: PackedInt32Array = lab[1]
	if sizes.size() <= 2:
		return false
	var keep =  {}
	for joint in DollIslands.joints_of(part):
		if DollIslands.linked(ragdoll, part, joint):
			keep.merge(DollIslands.comps(labels, DollIslands.anchor(ragdoll, block, part, joint)))
	if keep.is_empty():
		keep[DollIslands.largest(sizes)] = true
	if sawing.has(part):
		var cell =  block.vox.x * block.vox.y * block.vox.z
		for id in range(1, sizes.size()):
			if sizes[id] * cell > SAW_CRUMB:
				keep[id] = true
	var lo: Array[Vector3i] = []
	var hi: Array[Vector3i] = []
	var sum: Array[Vector3] = []
	lo.resize(sizes.size())
	hi.resize(sizes.size())
	sum.resize(sizes.size())
	var seen =  PackedByteArray()
	seen.resize(sizes.size())
	var dropped =  0
	for i in block.dims.x:
		for j in block.dims.y:
			for k in block.dims.z:
				var idx =  block.idx(i, j, k)
				var id =  labels[idx]
				if id == 0 or keep.has(id):
					continue
				block.present[idx] = 0
				block.removed += 1
				dropped += 1
				var at =  Vector3i(i, j, k)
				if seen[id] == 0:
					seen[id] = 1
					lo[id] = at
					hi[id] = at
				lo[id] = Vector3i(mini(lo[id].x, i), mini(lo[id].y, j), mini(lo[id].z, k))
				hi[id] = Vector3i(maxi(hi[id].x, i), maxi(hi[id].y, j), maxi(hi[id].z, k))
				sum[id] += block.centre(i, j, k) + block.offset
	if dropped == 0:
		return false
	block.anchors.clear()
	if not GoreChunks.allowed() or Net.catching_up():
		return true
	var mi =  avatar.part(part)
	if mi == null or not mi.is_inside_tree():
		return true
	var xf =  mi.global_transform
	var axes =  xf.basis.orthonormalized()
	var scale =  xf.basis.get_scale()
	var body =  ragdoll.body(part)
	var chunks =  GoreChunks.of(avatar)
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([part, block.removed, block.cuts.size()])
	for id in range(1, sizes.size()):
		if keep.has(id):
			continue
		var span =  Vector3(hi[id] - lo[id] + Vector3i.ONE) * block.vox * scale * PIECE_FILL
		span = span.max(Vector3.ONE * PIECE_MIN)
		var at =  xf * (sum[id] / float(sizes[id]))
		var v =  Vector3.ZERO
		if body != null:
			v = body.linear_velocity + body.angular_velocity.cross(at - body.global_position)
		var out =  (at - xf.origin)
		out = out.normalized() if out.length_squared() > 1e-08 else Vector3.UP
		v += out * PIECE_KICK * rng.randf() + Vector3.UP * PIECE_LIFT * rng.randf()
		chunks.piece(rng.randi() % GoreChunks.PIECE_SHAPES, span, axes, at, avatar.part_colour(part), v, rng)
	return true


func _show(part: String, block: DollVoxels, mi: MeshInstance3D) -> void :
	if block.empty():

		mi.visible = false
		return
	if _task.has(part):


		_again[part] = true
		return
	_start(part)


func _carve_facets(part: String, list: Array) -> void :
	var block: DollVoxels = blocks.get(part)
	if block == null:
		var spec: Dictionary = DollGeometry.PARTS[part]
		block = DollFacets.new(part, spec.size, avatar.part_colour(part), avatar.appearance)
		blocks[part] = block
	var facet =  block as DollFacets
	if facet == null or facet.add(list) <= 0:
		return
	var mi =  avatar.part(part)
	if mi == null:
		return
	if block.empty():
		mi.visible = false
		return
	if _task.has(part):
		_again[part] = true
		return
	_start(part)


func _start(part: String) -> void :
	if _queued.has(part):
		return
	if _running >= max_rebuilds:
		_queued[part] = true
		_waiting.append([weakref(self), part])
		return
	_launch(part)


func _launch(part: String) -> void :
	_queued.erase(part)
	var block: DollVoxels = blocks.get(part)
	if block == null or block.empty():
		return
	var snap: DollVoxels = DollFacets.copy_facets(block) if block is DollFacets else DollVoxels.copy_of(block)
	_snap[part] = snap
	_task[part] = WorkerThreadPool.add_task(snap.build_task, true, 
		"DollGore rebuild " + part)
	_running += 1


func _apply(part: String) -> void :
	var snap: DollVoxels = _snap.get(part)
	_snap.erase(part)
	var mi =  avatar.part(part)
	if snap == null or mi == null or blocked.has(part):
		return
	if snap.offset != Vector3.ZERO and not snap.built.is_empty() and not snap.shifted:
		var verts: PackedVector3Array = snap.built[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] += snap.offset
		snap.built[Mesh.ARRAY_VERTEX] = verts
	mi.mesh = DollVoxels.mesh_of(snap.built)
	if ragdoll != null and ragdoll.limbs != null and ragdoll.limbs.cells != null:
		ragdoll.limbs.cells.remesh(part, mi.mesh)
	skin_serial[part] = int(skin_serial.get(part, 0)) + 1
	last_rebuild_ms = snap.build_ms
	if snap is DollFacets:
		var mat =  mi.material_override as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("facet_flesh", true)
	elif part == "head" and avatar.face != null:
		avatar.face.seat_gore(snap.cuts, snap.size)


	var block: DollVoxels = blocks.get(part)
	if block != null:
		block.skin_gone = snap.skin_gone
		block.skin_done = snap.skin_done
	var opened =  false
	for f in snap.skin_fresh:
		opened = opened or not (f as PackedInt32Array).is_empty()
	if opened:
		_share_skin(part, snap.skin_gone, snap.skin_fresh)




func _share_skin(part: String, skin: Array, fresh: Array) -> void :
	var mi =  avatar.part(part)
	if mi == null or not mi.is_inside_tree():
		return
	var fx =  mi.get_tree().get_first_node_in_group(BloodFX.GROUP) as BloodFX
	if fx != null:
		fx.skin_changed(mi, skin, fresh)




static func _voxel_size(box: Vector3, setting =  -1) -> float:
	var pick =  GameSettings.gore_voxel if setting < 0 else setting
	var level: float = DollVoxels.SIZES[clampi(pick, 0, DollVoxels.SIZES.size() - 1)]
	return minf(level, minf(box.x, minf(box.y, box.z)) / MIN_CELLS)
