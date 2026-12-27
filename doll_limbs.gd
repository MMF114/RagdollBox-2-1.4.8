class_name DollLimbs
extends Node

signal changed
signal cut(part: String, kind: int)
signal maimed(part: String, kind: int)

enum Cut{NONE, SEVER, DESTROY, BURST, HALF}
enum Kind{BULLET, BLADE, BLUNT}
enum Stage{HEALTHY, GRAZED, DAMAGED, MAJOR, MANGLED, DESTROYED, SEVERED}

const CAP =  {
	"handL": 101.0, "handR": 101.0, "farmL": 124.0, "farmR": 124.0, "uarmL": 135.0, "uarmR": 135.0, 
	"thighL": 169.0, "thighR": 169.0, "shinL": 147.0, "shinR": 147.0, "footL": 129.0, "footR": 129.0, 
	"neck": 158.0, "head": 316.0, "pelvis": 309.0, "waist": 285.0, "chestL": 326.0, "chestU": 358.0, 
}
const STAGE_LEFT =  [0.75, 0.5, 0.2]
const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]
const KEEP =  {"uarm": 0.35, "farm": 0.35, "thigh": 0.35, "shin": 0.35}
const SOCKET_R =  {
	"uarm": 0.08, "thigh": 0.08, "farm": 0.06, "shin": 0.06, "neck": 0.06, "head": 0.06, 
	"hand": 0.04, "foot": 0.04, "waist": 0.08, "chestL": 0.08, "chestU": 0.08, 
}
const FRACTURE =  0.5
const MANGLE =  0.8
const ONE_SHOT =  0.5
const REF_CAP =  135.0
const SOCKET =  REF_CAP / 3.0
const GRAZE_K =  0.35
const CENTRE_K =  2.0
const TYPE_K =  {Kind.BULLET: 1.0, Kind.BLADE: 0.66, Kind.BLUNT: 0.375}
const BLUNT_FLOOR =  2.5
const BLUNT_K =  1.5
const BLUNT_MAX =  18.0
const IMPACT_LIMBS =  ["hand", "farm", "uarm", "foot", "shin", "thigh"]
const IMPACT_FLOOR =  6.5
const IMPACT_K =  101.0 / (2.0 * 9.8 * 15.0 - IMPACT_FLOOR * IMPACT_FLOOR)
const HALF_HIT =  0.3
const HALF_LEFT =  0.4
const TEARS_AT_ONCE =  2
const TEAR_UNCAPPED =  4.0
const TEAR_WINDOW =  0.25
const HALF_GAP =  0.04
const HALF_SIDE =  0.025
const PIERCE_GAP =  0.008
const PIERCE_SIDE =  0.05
const HALF_SHOCK =  0.35
const TEAR_MORE =  1.5
const TEAR_MIN_T =  0.25
const SHOT_SHARE =  0.5
const TEAR_GUARD =  0.2
const TEAR_STEP =  0.005
const TEAR_TRAVEL =  {"hand": 0.04, "foot": 0.045, "farm": 0.06, "uarm": 0.07, "shin": 0.07, "thigh": 0.085, 
	"head": 0.06, "neck": 0.06, "waist": 0.11, "chestL": 0.11, "chestU": 0.1}
const BLAST_LOSE =  0.5
const BLAST_DESTROY =  0.8
const THROUGH_JOINT =  0.224
const CHOP_K =  3.0
const CHOP_JOINTS =  ["hand", "farm", "uarm", "foot", "shin", "thigh", "neck", "head"]
const CHOP_NEAR =  0.03
const CHOP_FAR =  0.5
const CHOP_MARGIN =  0.02
const CHOP_TRUNK_R =  0.05
const CHOP_REACH_MAX =  {"head": 0.06}
const CHOP_SKIN =  0.03
const CHOP_HALF =  0.5
const CHOP_DANGLE =  0.7
const CHOP_PUSH =  1.5
const ENERGY =  [[0.0, 0.0], [0.318, 300.0], [0.5, 460.0], [0.545, 500.0], [0.773, 800.0], 
	[0.864, 1750.0], [1.0, 2030.0], [1.636, 3700.0], [3.0, 7000.0]]
const BLOOD_PER_KG =  20.0
const PUSH_MAX =  6.0
const ARMS =  {"L": ["uarmL", "farmL", "handL"], "R": ["uarmR", "farmR", "handR"]}
const LEGS =  {"L": ["thighL", "shinL", "footL"], "R": ["thighR", "shinR", "footR"]}

static var enabled =  true

var ragdoll: Ragdoll
var load_of: Dictionary = {}
var _tears: Array[float] = []
var _halves: Array[float] = []
var pierced: Dictionary = {}
var tear: DollTear
var torn: Dictionary = {}
var _open_load: Dictionary = {}
var _open_t: Dictionary = {}
var _open_pull: Dictionary = {}
var socket_of: Dictionary = {}
var shot_of: Dictionary = {}
var shot_socket: Dictionary = {}
var lost: Dictionary = {}
var cuts: Array = []
var shock =  0.0
var serial =  0

var stumps: DollStumps
var structure: DollGore
var _gaps: Dictionary = {}
var _pending: Dictionary = {}
var cells: DollCells
var _look =  -1
var _rng =  RandomNumberGenerator.new()


func _init(doll: Ragdoll) -> void :
	ragdoll = doll
	name = "Limbs"
	process_physics_priority = 120
	_rng.randomize()


func _ready() -> void :
	stumps = DollStumps.new(ragdoll)
	tear = DollTear.new(ragdoll)
	process_priority = 20
	set_process(false)


func _process(dt: float) -> void :
	var busy =  stumps != null and stumps.busy()
	if busy:
		stumps.land()
	var live =  tear != null and tear.frame(dt)
	if not busy and not live:
		set_process(false)


static func of(body: Object) -> DollLimbs:
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return null
	return part.ragdoll.limbs


func _bleeding() -> DollBleeding:
	return ragdoll.bleeding


func _authority() -> bool:
	var b =  _bleeding()
	return b == null or b.authority


func active() -> bool:
	var bl =  _bleeding()
	return _authority() and DollLimbs.allowed() and (bl == null or not bl.immortal)


static func allowed() -> bool:
	if Net.active():
		return RoomRules.dismember and not FpsRules.on
	return GameSettings.dismember


static func base(part: String) -> String:
	if part.ends_with("L") or part.ends_with("R"):
		var stem =  part.substr(0, part.length() - 1)
		if stem in ["uarm", "farm", "hand", "thigh", "shin", "foot"]:
			return stem
	return part


static func energy_of(power: float) -> float:
	return DollBleeding._curve(ENERGY, power)


static func mag_of(power: float) -> float:
	return 9.0 * sqrt(maxf(energy_of(power), 0.0) / 500.0)


func directness(part: String, pos: Vector3, dir: Vector3) -> float:
	var body =  ragdoll.body(part)
	if body == null:
		return 0.0
	var inv =  body.global_transform.affine_inverse()
	var o =  inv * pos
	var d =  (inv.basis * dir).normalized()
	var u =  ragdoll.stump_axis(part).normalized()
	var size =  ragdoll.full_box(part)
	var ax =  0
	for a in 3:
		if absf(u[a]) > absf(u[ax]):
			ax = a
	var hw =  0.0
	for a in 3:
		if a != ax:
			hw += size[a] * 0.25
	var b =  d.dot(u)
	var den =  1.0 - b * b
	var dist =  0.0
	if den < 1e-06:
		dist = (o - u * o.dot(u)).length()
	else:
		var dd =  d.dot(o)
		var e =  u.dot(o)
		var sc =  (b * e - dd) / den
		var tc =  (e - b * dd) / den
		dist = (o + d * sc - u * tc).length()
	return clampf(1.0 - dist / maxf(hw, 0.01), 0.0, 1.0)


func hit(part: String, pos: Vector3, dir: Vector3, power: float, kind: int, exit_at =  Vector3.INF, 
		impulse =  0.0) -> void :
	if not active() or not CAP.has(part) or ragdoll.gone_parts.has(part):
		return
	var through =  exit_at != Vector3.INF and kind == Kind.BULLET
	var e =  energy_of(power)
	var mag =  9.0 * sqrt(e / 500.0)
	var k: float = TYPE_K.get(kind, 1.0)
	var direct =  directness(part, pos, dir)
	var l =  mag * lerpf(GRAZE_K, CENTRE_K, direct) * k
	var p =  _pend(part)
	_add(part, l)
	if kind == Kind.BULLET:
		shot_of[part] = float(shot_of.get(part, 0.0)) + l
	elif kind == Kind.BLADE:
		p["blade"] = true
	p.sum = float(p.sum) + l
	var body =  ragdoll.body(part)
	if body != null and impulse > 0.0:
		p.push = (p.push as Vector3) + dir.normalized() * impulse
	var to =  exit_at if through else pos + dir.normalized() * 0.04
	for child in _joints_of(part):
		var r: float = SOCKET_R.get(base(child), 0.06)
		var jp =  ragdoll.joint_position(child)
		var dist =  _seg_dist(jp, pos, to)
		if dist >= r:
			continue
		socket_of[child] = float(socket_of.get(child, 0.0)) + mag * (1.0 - dist / r) * k
		if kind == Kind.BULLET:
			shot_socket[child] = float(shot_socket.get(child, 0.0)) + mag * (1.0 - dist / r) * k
		(p.sockets as Dictionary)[child] = true


func chop(part: String, pos: Vector3, swing: Vector3, power: float, normal =  Vector3.ZERO) -> void :
	if active() and not ragdoll.gone_parts.has(part) and swing.length_squared() >= 1e-08:
		DollGuts.slash(ragdoll, part, pos, swing, power)
	if not active() or not CAP.has(part) or ragdoll.gone_parts.has(part) or swing.length_squared() < 1e-08:
		return
	_pend(part)["blade"] = true
	var sw =  swing.normalized()
	var best =  ""
	var best_f =  0.0
	for j: String in _joints_of(part):
		var f =  _chop_reach(part, j, pos, normal)
		if f > best_f:
			best = j
			best_f = f
	if best == "":
		return
	var axis =  (ragdoll.body(best).global_transform.basis * ragdoll.stump_axis(best)).normalized()
	var cross =  sqrt(maxf(0.0, 1.0 - pow(sw.dot(axis), 2.0)))
	var l =  mag_of(power) * float(TYPE_K[Kind.BLADE]) * CHOP_K * cross * best_f
	if l <= 0.0:
		return
	var got =  float(socket_of.get(best, 0.0))
	if ragdoll.half_at.has(best) or torn.has(best):
		got = maxf(got, CHOP_DANGLE * _chop_need(best))
	socket_of[best] = got + l
	serial += 1
	var p =  _pend(part)
	(p.sockets as Dictionary)[best] = true
	var chops: Dictionary = p.get("chops", {})
	chops[best] = sw
	p["chops"] = chops


func _chop_reach(part: String, joint: String, pos: Vector3, normal: Vector3) -> float:
	if not base(joint) in CHOP_JOINTS or not ragdoll.bodies.has(joint) or not DollRig.PARENT.has(joint):
		return 0.0
	if ragdoll.cut_at.has(joint) or ragdoll.gone_parts.has(joint) or ragdoll.gone_parts.has(DollRig.PARENT[joint]):
		return 0.0
	var at =  ragdoll.joint_position(joint)
	var axis =  (ragdoll.body(joint).global_transform.basis * ragdoll.stump_axis(joint)).normalized()
	var delta =  pos - at
	var along =  absf(delta.dot(axis))
	var box =  ragdoll.full_box(joint)
	var ax =  DollStumps._dominant(ragdoll.stump_axis(joint))
	var thick =  0.0
	for i in 3:
		if i != ax:
			thick = maxf(thick, box[i] * 0.5)
	var side =  delta - axis * delta.dot(axis)
	var n =  normal - axis * normal.dot(axis)
	if n.length_squared() > 1e-06:
		n = n.normalized()
		side -= n * side.dot(n)
	if side.length() > thick + CHOP_SKIN:
		return 0.0
	var reach =  CHOP_TRUNK_R
	if part == joint:
		reach = minf(ragdoll.full_box(joint)[ax] * 0.5 + CHOP_MARGIN, float(CHOP_REACH_MAX.get(base(joint), INF)))
	elif not part in TRUNK:
		reach = ragdoll.full_box(part)[DollStumps._dominant(ragdoll.stump_axis(part))] * 0.5 + CHOP_MARGIN
	if along > reach:
		return 0.0
	return 1.0 - CHOP_FAR * smoothstep(CHOP_NEAR, maxf(reach, CHOP_NEAR + 0.001), along)


func socket_need(joint: String) -> float:
	return SOCKET * float(CAP.get(joint, REF_CAP)) / REF_CAP


func _chop_need(joint: String) -> float:
	return minf(socket_need(joint), socket_need("neck")) if base(joint) == "head" else socket_need(joint)


func blast(part: String, s: float, carry: Vector3) -> void :
	if not active() or not CAP.has(part) or ragdoll.gone_parts.has(part):
		return
	var p =  _pend(part)
	p.blast = maxf(float(p.blast), s)
	p.carry = carry


func blunt(part: String, dv: float) -> void :
	if not active() or not CAP.has(part) or ragdoll.gone_parts.has(part):
		return
	var l =  minf(BLUNT_MAX, maxf(0.0, (dv - BLUNT_FLOOR) * BLUNT_K)) * float(TYPE_K[Kind.BLUNT])
	if l <= 0.0:
		return
	var p =  _pend(part)
	_add(part, l)
	p.sum = float(p.sum) + l


func blunt_hit(part: String, l: float, pos: Vector3) -> void :
	if l <= 0.0 or not active() or not CAP.has(part) or ragdoll.gone_parts.has(part):
		return
	var p =  _pend(part)
	_add(part, l)
	p.sum = float(p.sum) + l
	p["blunt"] = float(p.get("blunt", 0.0)) + l


func worn(part: String) -> float:
	var cap: float = float(CAP.get(part, REF_CAP)) * float(ragdoll.stump_keep.get(part, 1.0))
	return clampf(float(load_of.get(part, 0.0)) / maxf(cap, 1.0), 0.0, 1.0)


static func impact_damage(dv: float) -> float:
	return IMPACT_K * maxf(0.0, dv * dv - IMPACT_FLOOR * IMPACT_FLOOR)


func impact(part: String, dv: float) -> void :
	if not active() or not CAP.has(part) or ragdoll.gone_parts.has(part) or ragdoll.cut_at.has(part):
		return
	var d =  impact_damage(dv)
	if d <= 0.0:
		return
	var p =  _pend(part)
	_add(part, d)
	p.knock = maxf(float(p.knock), d)


func crush(part: String, l: float) -> void :
	if l <= 0.0 or not active() or not CAP.has(part) or ragdoll.gone_parts.has(part):
		return
	_add(part, l)
	_pend(part)


func grind(part: String, l: float) -> void :
	if l <= 0.0 or not active() or not CAP.has(part) or ragdoll.gone_parts.has(part):
		return
	_add(part, l)
	_pend(part)["grind"] = true


func shear(joint: String, push: Vector3) -> void :
	if active() and ragdoll.bodies.has(joint) and DollRig.PARENT.has(joint) and not ragdoll.cut_at.has(joint)\
	and not ragdoll.gone_parts.has(joint):
		_cut(joint, Cut.SEVER, push, false, false, true)


func strain(part: String, l: float, pull =  true) -> void :
	if l <= 0.0 or not active() or not CAP.has(part) or not DollRig.PARENT.has(part) or ragdoll.cut_at.has(part) or ragdoll.gone_parts.has(part):
		return
	if torn.has(part) and ragdoll.half_at.has(part):
		_open_load[part] = float(_open_load.get(part, 0.0)) + l
		_open_pull[part] = 0.0
		return
	for c: String in torn:
		if ragdoll.half_at.has(c) and float(_open_pull.get(c, INF)) < TEAR_GUARD and ragdoll.piece_root(c) == ragdoll.piece_root(part):
			return
	socket_of[part] = float(socket_of.get(part, 0.0)) + l
	serial += 1
	var p =  _pend(part)
	(p.sockets as Dictionary)[part] = true
	if pull:
		p["pulled"] = true


func tear_step(part: String, split_in: float, sever_in: float, dt: float) -> void :
	if not active() or not CAP.has(part) or not DollRig.PARENT.has(part) or ragdoll.cut_at.has(part) or ragdoll.gone_parts.has(part):
		return
	var half =  ragdoll.half_at.has(part)
	if torn.has(part) and half:
		var need =  TEAR_MORE * SOCKET * float(CAP.get(part, REF_CAP)) / REF_CAP
		_open_load[part] = _tear_toward(float(_open_load.get(part, 0.0)), need, sever_in, dt)
		_open_pull[part] = 0.0
		return
	socket_of[part] = _tear_toward(float(socket_of.get(part, 0.0)), socket_need(part), sever_in if half else split_in, dt)
	serial += 1
	var p =  _pend(part)
	(p.sockets as Dictionary)[part] = true
	p["pulled"] = true


static func _tear_toward(have: float, need: float, left: float, dt: float) -> float:
	if have >= need or left <= dt:
		return maxf(have, need + 0.001)
	return have + (need - have) * dt / left


func _slacken(dt: float) -> void :
	for child: String in torn.keys():
		if not ragdoll.half_at.has(child) or ragdoll.cut_at.has(child) or ragdoll.gone_parts.has(child):
			continue
		var t =  float(_open_t.get(child, 0.0)) + dt
		_open_t[child] = t
		_open_pull[child] = float(_open_pull.get(child, INF)) + dt
		var need =  TEAR_MORE * SOCKET * float(CAP.get(child, REF_CAP)) / REF_CAP
		var got =  float(_open_load.get(child, 0.0))
		if got >= need and t >= TEAR_MIN_T:
			_cut(child, Cut.SEVER, Vector3.ZERO, true)
			continue
		var want =  float(TEAR_TRAVEL.get(base(child), 0.06)) * clampf(minf(got / need, t / TEAR_MIN_T), 0.0, 1.0)
		if want - float(ragdoll.slack.get(child, 0.0)) < TEAR_STEP:
			continue
		ragdoll.set_slack(child, want)
		GoreAudio.tearing(ragdoll.body(child), ragdoll.joint_position(child), got / need)
		if tear != null:
			tear.stir()
			set_process(true)


static func _allow(recent: Array[float]) -> bool:
	var now =  Time.get_ticks_msec() / 1000.0
	while not recent.is_empty() and now - recent[0] > TEAR_WINDOW:
		recent.pop_front()
	if recent.size() >= TEARS_AT_ONCE:
		return false
	recent.append(now)
	return true


func _half_offset(part: String, rng: RandomNumberGenerator, pierce: bool) -> Vector3:
	var u =  ragdoll.stump_axis(part).normalized()
	var side =  Vector3.RIGHT - u * u.dot(Vector3.RIGHT)
	if side.length() < 0.3:
		side = Vector3.BACK - u * u.dot(Vector3.BACK)
	side = side.normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
	if pierce:
		return u * PIERCE_GAP + side * PIERCE_SIDE
	return u * HALF_GAP + side * HALF_SIDE


func _pend(part: String) -> Dictionary:
	if not _pending.has(part):
		_pending[part] = {"sum": 0.0, "knock": 0.0, "blast": 0.0, "push": Vector3.ZERO, 
			"carry": Vector3.ZERO, "sockets": {}}
	return _pending[part]


func _add(part: String, l: float) -> void :
	load_of[part] = float(load_of.get(part, 0.0)) + l
	serial += 1


func _joints_of(part: String) -> Array:
	var out =  []
	if DollRig.PARENT.has(part):
		out.append(part)
	for child in DollRig.PARENT:
		if DollRig.PARENT[child] == part:
			out.append(child)
	return out


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab =  b - a
	var t =  clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-09), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _physics_process(dt: float) -> void :
	shock = maxf(0.0, shock - dt * 1.5)
	var look =  GameSettings.gore_live()
	if look != _look:
		_look = look
		if not cuts.is_empty():
			refresh_look()
	if stumps != null:
		stumps.poll()
	if tear != null and tear.poll():
		set_process(true)
	if not torn.is_empty() and _authority():
		_slacken(dt)
	if tear != null and tear.any() and not is_processing() and tear.moved():
		set_process(true)
	if structure != null and not structure.dirty.is_empty():
		_find_gaps(structure)
	if _pending.is_empty() and _gaps.is_empty():
		return
	var list =  _pending
	_pending = {}
	var gaps =  _gaps
	_gaps = {}
	if not active():
		return
	for part in DollGeometry.PARTS:
		if list.has(part):
			_judge(part, list[part])
	for part in DollGeometry.PARTS:
		if not gaps.has(part) or not ragdoll.bodies.has(part):
			continue
		if not ragdoll.cut_at.has(part) and not ragdoll.gone_parts.has(part):
			_cut(part, Cut.SEVER, Vector3.ZERO, false, true)


func saw_split(part: String, id: int, n: Vector3, d: float) -> bool:
	if not active() or ragdoll.gone_parts.has(part):
		return false
	if cells != null and cells.of(part).size() >= DollCells.CELLS_MAX:
		return false
	if not NetHistory.sawn(ragdoll.body(part), id, n, d):
		split_at(part, id, n, d, false)
	return true


func split_at(part: String, id: int, n: Vector3, d: float, rest: bool) -> void :
	if cells == null:
		cells = DollCells.new(ragdoll)
	var joints =  cells.split(part, id, n, d, rest)
	serial += 1
	if not rest and _authority():
		for j in joints:
			_cut(j, Cut.SEVER, Vector3.ZERO, false, true)
	stumps.sync()


func carve_bullet(part: String, pos: Vector3, dir: Vector3, power: float, out: Array, fragment: bool, 
		rng_seed: int) -> void :
	var g =  _structure()
	if g == null:
		return
	g.bullet(part, pos, dir, power, out, fragment, rng_seed)
	DollGuts.bullet(ragdoll, part, pos, power, out, fragment)


func carve_blast(part: String, pos: Vector3, normal: Vector3, strength: float, rng_seed: int) -> void :
	var g =  _structure()
	if g == null:
		return
	g.blast(part, pos, normal, strength, rng_seed)
	DollGuts.blast(ragdoll, part, pos, strength)


func _structure() -> DollGore:
	if not active() or ragdoll.avatar == null:
		return null
	if structure == null:
		structure = DollGore.new(ragdoll.avatar)
		structure.structure = true
		structure.ragdoll = ragdoll
	return structure


func _find_gaps(g: DollGore) -> void :
	for part in g.dirty:
		for cut_part in DollIslands.gaps(ragdoll, g.blocks.get(part), part):
			_gaps[cut_part] = true
	g.dirty.clear()


func _judge(part: String, p: Dictionary) -> void :
	if ragdoll.gone_parts.has(part) or not ragdoll.bodies.has(part):
		return
	var cap: float = float(CAP[part]) * float(ragdoll.stump_keep.get(part, 1.0))
	var trunk =  part in TRUNK
	var push =  ((p.push as Vector3) / maxf(_piece_mass(part), 0.5)).limit_length(PUSH_MAX) + (p.carry as Vector3)
	var s: float = p.blast
	if s >= BLAST_DESTROY:
		load_of[part] = maxf(float(load_of.get(part, 0.0)), cap)
		if trunk:
			_split(part, push)
		else:
			_cut(part, Cut.BURST if part == "head" else Cut.DESTROY, push)
		return
	if s >= BLAST_LOSE and not trunk:
		load_of[part] = maxf(float(load_of.get(part, 0.0)), cap)
		if _rng.randf() < THROUGH_JOINT:
			_cut(part, Cut.SEVER, push)
		else:
			_cut(part, Cut.BURST if part == "head" else Cut.DESTROY, push)
		return
	if s > 0.0:
		var bl =  cap * pow(s / (BLAST_DESTROY if trunk else BLAST_LOSE), 2.0)
		_add(part, bl)
		shot_of[part] = float(shot_of.get(part, 0.0)) + bl
	var knock: float = p.knock
	var blunt_l =  float(p.get("blunt", 0.0))
	var blunt_only =  blunt_l > 0.0 and blunt_l >= float(p.sum) - 0.001 and s <= 0.0 and knock <= 0.0
	if knock > 0.0 and float(load_of.get(part, 0.0)) >= cap and not ragdoll.cut_at.has(part):
		if trunk and _trunk_cut():
			return
		if knock < cap * TEAR_UNCAPPED and not _allow(_tears):
			load_of[part] = cap - 1.0
			return
		if trunk:
			_split(part, push)
		elif knock < cap:
			_cut(part, Cut.BURST if part == "head" else Cut.DESTROY, push)
		elif part == "head":
			_cut(part, Cut.SEVER if _rng.randf() < THROUGH_JOINT else Cut.BURST, push)
		elif base(part) in IMPACT_LIMBS and _rng.randf() >= THROUGH_JOINT:
			_cut(part, Cut.DESTROY, push)
		else:
			_cut(part, Cut.SEVER, push)
		return
	var whole_joint =  not lost.has(part) and not ragdoll.cut_at.has(part) and not ragdoll.half_at.has(part)
	var half_hit =  knock >= HALF_HIT * cap or float(load_of.get(part, 0.0)) >= (1.0 - HALF_LEFT) * cap
	if knock > 0.0 and base(part) in IMPACT_LIMBS and whole_joint and half_hit:
		if _allow(_halves):
			_cut(part, Cut.HALF, push)
			return
	if not trunk and part != "head" and not blunt_only and float(p.sum) >= ONE_SHOT * REF_CAP and DollRig.PARENT.has(part):
		_cut(part, Cut.SEVER, push)
		return
	var chops: Dictionary = p.get("chops", {})
	for child in (p.sockets as Dictionary):
		if ragdoll.cut_at.has(child) or ragdoll.gone_parts.has(child):
			continue
		var got =  float(socket_of.get(child, 0.0))
		if chops.has(child):
			if got >= _chop_need(child):
				_cut(child, Cut.SEVER, (chops[child] as Vector3) * CHOP_PUSH, false, false, true)
			elif got >= CHOP_HALF * _chop_need(child) and base(child) in IMPACT_LIMBS and not ragdoll.half_at.has(child)\
			and not lost.has(child) and _allow(_halves):
				_cut(child, Cut.HALF, Vector3.ZERO, false, false, true)
			continue
		if got >= socket_need(child):
			if bool(p.get("pulled", false)) and not ragdoll.half_at.has(child) and not lost.has(child) and not _shot(child):
				_cut(child, Cut.HALF, Vector3.ZERO, true)
			elif child in TRUNK:
				_split(child, push)
			else:
				_cut(child, Cut.SEVER, push)
	if ragdoll.gone_parts.has(part):
		return
	var l: float = load_of.get(part, 0.0)
	if blunt_only and l >= cap:
		l = cap - 1.0
		load_of[part] = l
	if l >= cap:
		if trunk and bool(p.get("grind", false)):
			_cut(part, Cut.DESTROY, push)
		elif trunk:
			_split(part, push)
		elif part == "head":
			_cut(part, Cut.BURST, push)
		elif bool(p.get("blade", false)) and knock <= 0.0 and s <= 0.0 and base(part) in IMPACT_LIMBS\
		and DollRig.PARENT.has(part) and not ragdoll.cut_at.has(part):
			_cut(part, Cut.SEVER, push, false, false, true)
		else:
			_cut(part, Cut.DESTROY, push)
		return
	if not trunk and not blunt_only and l >= MANGLE * cap and not ragdoll.stump_keep.has(part):
		for child in DollRig.PARENT:
			if DollRig.PARENT[child] == part and not ragdoll.cut_at.has(child) and not ragdoll.gone_parts.has(child):
				if knock > 0.0 and not _allow(_tears):
					break
				_cut(child, Cut.SEVER, push)
	if l >= FRACTURE * cap and base(part) in ["uarm", "farm", "thigh", "shin"]:
		var b =  _bleeding()
		if b != null and not b.bone_broken.has(part):
			b.fracture(part)


func _split(part: String, push: Vector3) -> void :
	var at =  "waist" if part == "pelvis" else part
	if ragdoll.cut_at.has(at):
		return
	_cut(at, Cut.SEVER, push)


func _trunk_cut() -> bool:
	for p in TRUNK:
		if ragdoll.cut_at.has(p):
			return true
	return false


func _piece_mass(part: String) -> float:
	var m =  0.0
	for p in DollRig.subtree(part):
		if ragdoll.is_attached(p) or ragdoll.is_free(p):
			m += DollRig.MASS.get(p, 1.0)
	return m


func _shot(joint: String) -> bool:
	var parent: String = DollRig.PARENT.get(joint, "")
	var all =  float(socket_of.get(joint, 0.0)) + float(load_of.get(joint, 0.0)) + float(load_of.get(parent, 0.0))
	var shot =  float(shot_socket.get(joint, 0.0)) + float(shot_of.get(joint, 0.0)) + float(shot_of.get(parent, 0.0))
	return shot > SHOT_SHARE * all


func _cut(part: String, kind: int, push: Vector3, pulled_open =  false, carved =  false, clean =  false) -> void :
	var s =  _rng.randi()
	if kind == Cut.HALF:
		s = (s & ~ 3) | (1 if pulled_open else (2 if clean or _shot(part) else 0))
	elif kind == Cut.SEVER:
		s = (s & ~ 3) | (1 if pulled_open or (push == Vector3.ZERO and not carved and not clean and not _shot(part)) else 0)\
		| (2 if clean else 0)
	if NetHistory.severed(ragdoll, part, kind, s, push):
		return
	apply_cut(part, kind, s, push, false)


func apply_cut(part: String, kind: int, cut_seed: int, push: Vector3, marks_only: bool) -> void :
	if not ragdoll.bodies.has(part) or ragdoll.gone_parts.has(part):
		return
	var was_half =  ragdoll.half_at.has(part)
	var on_body =  ragdoll.is_attached(part)
	var was_attached =  {}
	for p in ragdoll.bodies:
		if ragdoll.is_attached(p):
			was_attached[p] = true
	var rng =  RandomNumberGenerator.new()
	rng.seed = cut_seed
	var parent: String = DollRig.PARENT.get(part, "")
	var at =  ragdoll.joint_position(part) if parent != "" else ragdoll.part_position(part)
	var gibs: Array[String] = []
	var faces: Array = []
	match kind:
		Cut.HALF:
			if parent == "" or ragdoll.cut_at.has(part) or ragdoll.half_at.has(part):
				return
			stumps.seeds[part] = cut_seed
			var pulled_open =  (cut_seed & 1) == 1
			var pierce =  rng.randf() < 0.5 and not pulled_open
			if not ragdoll.half_sever(part, Vector3.ZERO if pulled_open else _half_offset(part, rng, pierce)):
				return
			if pulled_open:
				torn[part] = true
				_open_load[part] = 0.0
				_open_t[part] = 0.0
				_open_pull[part] = 0.0
			if pierce:
				pierced[part] = true
			faces.append([parent, part])
			var hb =  _bleeding()
			if hb != null:
				hb.fracture(part)
			cuts.append([part, kind, cut_seed])
			serial += 1
			if on_body:
				shock = minf(1.0, shock + HALF_SHOCK)
			stumps.sync()
			_tear_sync()
			_bleed(part, kind, faces, was_attached)
			if not marks_only:
				stumps.splash(part, kind, faces, at, push, rng)
				if pulled_open:
					GoreAudio.give(ragdoll.body(part), at)
				else:
					GoreAudio.limb(ragdoll.body(part), at, false)
			var face =  ragdoll.avatar.face if ragdoll.avatar != null else null
			if face != null and not (hb != null and hb.dead) and on_body:
				face.hurt(1.5)
			cut.emit(part, kind)
			if on_body:
				maimed.emit(part, kind)
			changed.emit()
			ModScripts.body_event("sever", ragdoll, {"part": part, "kind": "half", "attached": on_body})
			return
		Cut.SEVER:
			if parent == "" or ragdoll.cut_at.has(part):
				return
			stumps.seeds[part] = cut_seed
			gibs = ragdoll.sever(part, push)
			if was_half:
				pierced.erase(part)
				stumps.drop_faces(part)
				torn.erase(part)
				if (cut_seed & 2) != 0 and tear != null:
					tear.drop(part)
			faces.append([parent, part])
			faces.append([part, part])
		Cut.DESTROY, Cut.BURST:
			var joined =  parent != "" and not ragdoll.cut_at.has(part)
			var keep: float = 0.0 if kind == Cut.BURST or ragdoll.stump_keep.has(part) or (cells != null and not cells.whole(part)) else float(KEEP.get(base(part), 0.0))
			if cells != null and keep <= 0.0:
				cells.destroyed(part)
			var children: Array = []
			for child in DollRig.PARENT:
				if DollRig.PARENT[child] == part and not ragdoll.cut_at.has(child) and not ragdoll.gone_parts.has(child):
					children.append(child)
					stumps.seeds[child] = rng.randi()
			at = ragdoll.part_position(part)
			stumps.seeds[part] = cut_seed
			if not marks_only:
				stumps.burst_bits(part, kind, push, rng)
			gibs = ragdoll.destroy(part, keep, push)
			if keep > 0.0:
				load_of[part] = 0.0
				shot_of.erase(part)
			if ragdoll.avatar != null and ragdoll.avatar.gore != null and ragdoll.gone_parts.has(part):
				ragdoll.avatar.gore.block(part)
			if structure != null and ragdoll.gone_parts.has(part):
				structure.block(part)
			var fx =  BloodFX.of(ragdoll)
			if fx != null:
				fx.clear_bodies([ragdoll.body(part)])
			if keep > 0.0:
				faces.append([part, ""])
			elif joined and not ragdoll.gone_parts.has(parent):
				faces.append([parent, part])
			for child in children:
				faces.append([child, child])
	cuts.append([part, kind, cut_seed])
	lost[part] = kind
	for p in gibs:
		if not lost.has(p):
			lost[p] = Cut.SEVER
	serial += 1
	if on_body:
		shock = minf(1.0, shock + 0.6)
	stumps.sync()
	if kind == Cut.SEVER and (cut_seed & 1) == 1 and not marks_only and tear != null:
		tear.rip(part)
	_tear_sync()
	_bleed(part, kind, faces, was_attached)
	if not marks_only:
		stumps.splash(part, kind, faces, at, push, rng)
		if kind == Cut.DESTROY or kind == Cut.BURST:
			var fx =  BloodFX.of(ragdoll)
			if fx != null:
				var kept: float = 0.0 if ragdoll.gone_parts.has(part) else float(ragdoll.stump_keep.get(part, 1.0))
				fx.spray.gush(at, float(DollRig.MASS.get(part, 1.0)) * BLOOD_PER_KG * (1.0 - kept), ragdoll.body(part))
		GoreAudio.limb(ragdoll.body(part), at, kind == Cut.DESTROY or kind == Cut.BURST, kind == Cut.SEVER and (cut_seed & 1) == 1)
	_consequences(part, kind, was_attached)
	_resettle(part)
	if not marks_only and _authority() and active():
		DollGuts.cut(ragdoll, part, kind, push)
	cut.emit(part, kind)
	if on_body:
		maimed.emit(part, kind)
	changed.emit()
	ModScripts.body_event("sever", ragdoll, {"part": part, "kind": ModApiBody.CUT_NAMES[kind] if kind < ModApiBody.CUT_NAMES.size() else "cut", 
		"attached": on_body})


func _tear_sync() -> void :
	if tear != null and tear.sync():
		set_process(true)


func _resettle(part: String) -> void :
	var g =  ragdoll.avatar.gore if ragdoll.avatar != null else null
	if g == null:
		return
	var around: Array = DollIslands.joints_of(part)
	if not around.has(part):
		around.append(part)
	var parent: String = DollRig.PARENT.get(part, "")
	if parent != "":
		around.append(parent)
	g.resettle(ragdoll, around)


func _bleed(part: String, kind: int, faces: Array, was_attached: Dictionary) -> void :
	var b =  _bleeding()
	if b == null:
		return
	if ragdoll.gone_parts.has(part):
		b.drop_wounds(part)
	elif ragdoll.stump_keep.has(part) and ragdoll.body(part) != null:
		var cs =  ragdoll.body(part).get_child(0) as CollisionShape3D
		var box =  cs.shape as BoxShape3D if cs != null else null
		if box != null:
			var full =  ragdoll.full_box(part)
			var ax =  0
			for a in 3:
				if full[a] - box.size[a] > full[ax] - box.size[ax]:
					ax = a
			b.trim_wounds(part, ax, cs.position[ax] - box.size[ax] * 0.5, cs.position[ax] + box.size[ax] * 0.5)
	var level =  base(part)
	for f in faces:
		var on: String = f[0]
		if ragdoll.gone_parts.has(on):
			continue
		var at: Array = stumps.sawn_face(on, part)
		if at.is_empty():
			if cells != null and cells.faces.has(part):
				continue
			at = stumps.face_of(on, f[1])
		if at.is_empty():
			continue
		b.amputate(on, at[0], at[1], level, ragdoll.is_free(on), kind == Cut.HALF)
	if not b.authority:
		return
	var lost_kg =  0.0
	for p in was_attached:
		if not ragdoll.is_attached(p):
			lost_kg += DollRig.MASS.get(p, 1.0)
		elif ragdoll.stump_keep.has(p) and kind != Cut.SEVER and p == part:
			lost_kg += DollRig.MASS.get(p, 1.0) * (1.0 - float(ragdoll.stump_keep[p]))
	b.lose_blood(lost_kg * BLOOD_PER_KG)


func _consequences(part: String, kind: int, was_attached: Dictionary) -> void :
	var b =  _bleeding()
	var ctrl =  b.controller if b != null else null
	var face =  ragdoll.avatar.face if ragdoll.avatar != null else null
	if face != null and not (b != null and b.dead) and was_attached.has(part):
		face.hurt(2.0)
	if ctrl != null and not head_ok():
		ctrl.lost_head()
	if b == null or not b.authority or b.dead:
		return
	if not head_ok():
		b.die(DollBleeding.Death.DECAP if kind == Cut.SEVER else DollBleeding.Death.BRAIN)
		return
	for t in TRUNK:
		if was_attached.has(t) and not ragdoll.is_attached(t):
			b.die(DollBleeding.Death.SPLIT)
			return
	if not was_attached.has(part) or ctrl == null:
		return
	var legs =  false
	var arms =  false
	for side in LEGS:
		for p in LEGS[side]:
			if was_attached.has(p) and ( not ragdoll.is_attached(p) or ragdoll.stump_keep.has(p)):
				legs = true
	for side in ARMS:
		for p in ARMS[side]:
			if was_attached.has(p) and ( not ragdoll.is_attached(p) or ragdoll.stump_keep.has(p)):
				arms = true
	if legs:
		ctrl.lost_leg()
	elif arms:
		ctrl.lost_arm()


func head_ok() -> bool:
	return ragdoll.is_attached("head") and ragdoll.is_attached("neck")


func leg_ok(side: String) -> bool:
	for p in LEGS[side]:
		if not ragdoll.is_attached(p) or ragdoll.stump_keep.has(p):
			return false
	return true


func arm_ok(side: String) -> bool:
	for p in ARMS[side]:
		if not ragdoll.is_attached(p) or ragdoll.stump_keep.has(p):
			return false
	return true


func arm_works(side: String) -> bool:
	if not arm_ok(side):
		return false
	for p in ARMS[side]:
		if ragdoll.hangs(p):
			return false
	return true


func legs_ok() -> bool:
	return leg_ok("L") and leg_ok("R")


func arms_left() -> int:
	var n =  0
	for side in ARMS:
		if ragdoll.is_attached(ARMS[side][0]) and not ragdoll.stump_keep.has(ARMS[side][0]):
			n += 1
	return n


func can_crawl() -> bool:
	return arms_left() > 0


func whole() -> bool:
	return lost.is_empty()


func hp_max(part: String) -> float:
	return float(CAP.get(part, REF_CAP))


func hp_of(part: String) -> float:
	if lost.has(part):
		return 0.0
	return maxf(0.0, hp_max(part) - float(load_of.get(part, 0.0)))


func stage_of(part: String) -> int:
	if lost.has(part):
		return Stage.SEVERED if int(lost[part]) == Cut.SEVER else Stage.DESTROYED
	var f =  hp_of(part) / hp_max(part)
	if f <= 0.0:
		return Stage.DESTROYED
	if f <= STAGE_LEFT[2]:
		return Stage.MANGLED
	if f <= STAGE_LEFT[1]:
		return Stage.MAJOR
	if f <= STAGE_LEFT[0]:
		return Stage.DAMAGED
	if float(load_of.get(part, 0.0)) > 0.0:
		return Stage.GRAZED
	return Stage.HEALTHY


func joint_of(part: String) -> float:
	if not DollRig.PARENT.has(part):
		return -1.0
	if ragdoll.cut_at.has(part) or lost.has(part):
		return 0.0
	var tear =  SOCKET * hp_max(part) / REF_CAP
	return clampf(1.0 - float(socket_of.get(part, 0.0)) / tear, 0.0, 1.0)


func restore() -> void :
	if cells != null:
		cells.clear()
		cells = null
	ragdoll.restore()
	load_of.clear()
	_tears.clear()
	_halves.clear()
	pierced.clear()
	torn.clear()
	_open_load.clear()
	_open_t.clear()
	_open_pull.clear()
	socket_of.clear()
	shot_of.clear()
	shot_socket.clear()
	lost.clear()
	cuts.clear()
	_pending.clear()
	_gaps.clear()
	if structure != null:
		structure.clear()
	shock = 0.0
	serial += 1
	if stumps != null:
		stumps.reset()
	if tear != null:
		tear.clear()
	DollGuts.reset_of(ragdoll)
	var crushing =  ragdoll.get_node_or_null(^"Crush") as DollCrush
	if crushing != null:
		crushing.reset()
	changed.emit()


func refresh_look() -> void :
	if stumps != null:
		stumps.clear()
		stumps.sync()
	if tear != null:
		tear.clear()
		_tear_sync()


func write_net(w: NetWriter) -> void :
	var n =  ragdoll.bodies.size()
	var out =  PackedByteArray()
	out.resize(n * 2)
	out.fill(0)
	var loads =  not load_of.is_empty()
	var i =  0
	for part in ragdoll.bodies:
		if loads:
			var cap: float = CAP.get(part, REF_CAP)
			out[i] = clampi(roundi(float(load_of.get(part, 0.0)) / cap * 200.0), 0, 255)
		if DollRig.PARENT.has(part):
			out[n + i] = roundi((1.0 - maxf(joint_of(part), 0.0)) * 255.0)
		i += 1
	if n > 0:
		w.buf.put_data(out)


func read_net(r: NetReader) -> void :
	var got =  {}
	for part in ragdoll.bodies:
		var v =  float(r.u8()) / 200.0
		if v > 0.0:
			got[part] = v * float(CAP.get(part, REF_CAP))
	var sockets =  {}
	for part in ragdoll.bodies:
		var j =  float(r.u8()) / 255.0
		if j > 0.0:
			sockets[part] = j * SOCKET * float(CAP.get(part, REF_CAP)) / REF_CAP
	if r.ok:
		load_of = got
		socket_of = sockets
