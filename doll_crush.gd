class_name DollCrush
extends Node

const TOLERANCE =  {
	"head": 6400.0, "neck": 3300.0, "chestU": 3300.0, "chestL": 3300.0, "waist": 3300.0, "pelvis": 3930.0, 
	"thigh": 8900.0, "shin": 3390.0, "foot": 2970.0, "uarm": 1630.0, "farm": 1500.0, "hand": 1220.0, 
}
const TENSILE =  {
	"hand": 4400.0, "farm": 5200.0, "uarm": 6000.0, "foot": 2600.0, "shin": 3200.0, "thigh": 4200.0, 
	"head": 3100.0, "neck": 3400.0, "waist": 8000.0, "chestL": 9000.0, "chestU": 9500.0, 
}
const TENSILE_REF =  3200.0
const RATE =  1.0
const HOLD =  0.1
const TUG_RATE =  3.0
const TUG_EVERY =  3
const LAPSE =  0.06
const STRETCH =  0.1
const LAG =  0.025
const HALF_TORN =  3.0
const TENSE_RUN =  2
const TENSE_LAPSE =  0.11
const TENSE_NEAR =  0.9
const MU =  1.0
const HOLD_CONE =  0.7071
const ANIM_HOLD =  1500.0
const HOLD_ACCEL =  30.0
const LOAD_TICKS =  6
const EASE =  0.5
const STUCK =  1.0
const SLACK =  0.5
const FACING =  0.3
const REACH =  3
const FALLOFF =  0.5
const OPEN_DOSE =  0.4
const WOUND_POWER =  0.9
const BRUISE =  0.25
const BRUISE_LIFE =  0.2
const PAIN =  1.5
const LONG_BONES =  ["uarm", "farm", "thigh", "shin"]
const BOOST_REF =  1.0
const BOOST_MAX =  8.0
const HEAVY =  120.0
const WEIGH_SPEED =  1.5
const WEIGH_LOST =  1.0
const WEIGH_UP =  0.35
const GRAVITY =  9.8
const CONTACTS =  32
const SUNK =  0.4
const SUNK_MIN =  0.025
const SUNK_LOAD =  3.0
const TOPPLE =  10.0

const EVENTS_MAX =  64

static var watch =  OS.has_environment("RDB2_TEAR_WATCH")
static var least =  clampf(float(OS.get_environment("RDB2_TEAR_WATCH")), 0.05, 1.0) if watch else 1.0

static var _joint_ids: Dictionary = {}
static var _joint_seen: Dictionary = {}
static var _hooked =  false
static var _index_frame =  -1
static var _index_map: Dictionary = {}
static var _subs: Dictionary = {}
static var _WEAKEST: float = TENSILE.values().min()
static var _ORDER: Array[String] = DollRig.subtree("pelvis")

var ragdoll: Ragdoll
var events: Array = []
var _press: Dictionary = {}
var _held: Dictionary = {}
var _dose: Dictionary = {}
var _last: Dictionary = {}
var _vel: Dictionary = {}
var _vel_frame =  -1
var _tense: Dictionary = {}
var _episode: Dictionary = {}
var _load: Dictionary = {}
var _jholds: Dictionary = {}
var _cholds: Dictionary = {}
var _heavy: Dictionary = {}
var _clock =  0.0
var _frame =  -1
var _env: Dictionary = {}
var _own: Dictionary = {}


func _init() -> void :
	name = "Crush"
	process_physics_priority = 110


static func of(r: Ragdoll) -> DollCrush:
	var c =  r.get_node_or_null(^"Crush") as DollCrush
	if c == null:
		c = DollCrush.new()
		c.ragdoll = r
		r.add_child(c)
	return c


static func boost(separation: float) -> float:
	return clampf(separation / BOOST_REF, 1.0, BOOST_MAX)


static func force(body: RigidBody3D, at: Vector3, aim: Vector3, limit: float) -> Vector3:
	var f =  Vector3.ZERO
	if limit <= 0.0 or aim.length() < SLACK or not is_instance_valid(body) or not body.is_inside_tree():
		return f
	var err =  aim - (body.linear_velocity + body.angular_velocity.cross(at - body.global_position))
	for a in 3:
		if absf(err[a]) > SLACK:
			f[a] = limit * signf(err[a])
	return f if f.dot(aim) > 0.0 else Vector3.ZERO


static func _live(part: DollPart) -> bool:
	return part != null and part.ragdoll != null and not part.ragdoll.gone_parts.has(part.part_name)\
	and part.ragdoll.is_dynamic(part.part_name)


static func push(body: RigidBody3D, f: Vector3) -> void :
	if f.length_squared() < 1.0 or not is_instance_valid(body) or not body.is_inside_tree():
		return
	var part =  body as DollPart
	if part == null:
		_squeeze(body, f)
	elif _live(part):
		DollCrush.of(part.ragdoll)._spread(part.part_name, f)


static func _squeeze(body: RigidBody3D, f: Vector3) -> void :
	var state =  PhysicsServer3D.body_get_direct_state(body.get_rid())
	if state == null:
		return
	var fd =  f.normalized()
	var hits =  []
	var total =  0.0
	for i in state.get_contact_count():
		var at =  state.get_contact_local_position(i)
		var n =  state.get_contact_local_normal(i)
		if n.dot(at - body.global_position) < 0.0:
			n = - n
		n = n.normalized()
		var k =  fd.dot(n)
		if k < FACING or state.get_contact_collider_velocity_at_position(i).dot(fd) >= STUCK:
			continue
		hits.append([instance_from_id(state.get_contact_collider_id(i)), at, n, k])
		total += k
	for h in hits:
		var part =  h[0] as DollPart
		if not _live(part):
			continue
		DollCrush.of(part.ragdoll).press(part.part_name, maxf(0.0, f.dot(h[2])) * float(h[3]) / total, h[1], - (h[2] as Vector3))


func press(part: String, force: float, at: Vector3, n: Vector3) -> void :
	if force <= 0.0:
		return
	var e: Array = _press.get(part, [0.0, at, n, 0.0])
	e[0] = float(e[0]) + force
	if force > float(e[3]):
		e[1] = at
		e[2] = n
		e[3] = force
	_press[part] = e
	set_physics_process(true)


func weigh(body: RigidBody3D) -> void :
	if body == null or body.mass < HEAVY:
		return
	if body.max_contacts_reported < CONTACTS:
		body.max_contacts_reported = CONTACTS
	_heavy[body.get_instance_id()] = _clock
	set_physics_process(true)


func _spread(from: String, f: Vector3) -> void :
	_scan()
	var fd =  f.normalized()
	var seen =  {from: true}
	var ring =  [from]
	var sinks =  []
	var total =  0.0
	for depth in REACH + 1:
		var next =  []
		for p in ring:
			var face =  FACING
			var best: Array = []
			for c in _env.get(p, []):
				var k =  fd.dot(c[1])
				if k >= face and (c[3] as Vector3).dot(fd) < STUCK:
					face = k
					best = c
			if not best.is_empty():
				var w =  face * pow(FALLOFF, depth)
				sinks.append([p, best, w])
				total += w
			for q in _links(p):
				if not seen.has(q):
					seen[q] = true
					next.append(q)
		ring = next
	if sinks.is_empty():
		return
	for s in sinks:
		var c: Array = s[1]
		var share =  maxf(0.0, f.dot(c[1])) * float(s[2]) / total
		press(s[0], share, c[0], c[1])
		var other =  c[2] as DollPart
		if other != null and other.ragdoll != ragdoll and _live(other):
			DollCrush.of(other.ragdoll).press(other.part_name, share, c[0], - (c[1] as Vector3))


func _strength(child: String) -> float:
	var t =  float(TENSILE.get(DollLimbs.base(child), 9000.0))
	if ragdoll.half_at.has(child) and not (ragdoll.limbs != null and ragdoll.limbs.torn.has(child)):
		return t / HALF_TORN
	return t


func _links(p: String) -> Array:
	var out: Array = (_own.get(p, []) as Array).duplicate()
	var parent: String = DollRig.PARENT.get(p, "")
	if parent != "" and not ragdoll.cut_at.has(p) and not ragdoll.gone_parts.has(parent):
		out.append(parent)
	for child in DollRig.PARENT:
		if DollRig.PARENT[child] == p and not ragdoll.cut_at.has(child) and not ragdoll.gone_parts.has(child):
			out.append(child)
	return out


func _scan() -> void :
	var frame =  Engine.get_physics_frames()
	if frame == _frame:
		return
	_frame = frame
	_env.clear()
	_own.clear()
	for p in ragdoll.bodies:
		if ragdoll.gone_parts.has(p) or not ragdoll.is_dynamic(p):
			continue
		var body: DollPart = ragdoll.bodies[p]
		var state =  PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			continue
		var env =  []
		var own =  []
		for i in state.get_contact_count():
			var o =  instance_from_id(state.get_contact_collider_id(i))
			var dp =  o as DollPart
			if dp != null and dp.ragdoll == ragdoll:
				if not ragdoll.gone_parts.has(dp.part_name) and not own.has(dp.part_name):
					own.append(dp.part_name)
				continue
			var at =  state.get_contact_local_position(i)
			var n =  state.get_contact_local_normal(i)
			if n.dot(at - body.global_position) < 0.0:
				n = - n
			env.append([at, n.normalized(), o, state.get_contact_collider_velocity_at_position(i)])
		if not env.is_empty():
			_env[p] = env
		if not own.is_empty():
			_own[p] = own


func _weigh() -> void :
	for key: int in _heavy.keys():
		var obj: Variant = instance_from_id(key)
		var b =  obj as RigidBody3D
		if b == null or not b.is_inside_tree() or b.is_queued_for_deletion() or b.freeze or _clock - float(_heavy[key]) > WEIGH_LOST:
			_heavy.erase(key)
			continue
		if b.max_contacts_reported < CONTACTS:
			b.max_contacts_reported = CONTACTS
		var state =  PhysicsServer3D.body_get_direct_state(b.get_rid())
		if state == null:
			continue
		var com =  state.transform.origin + state.center_of_mass
		var mine =  {}
		var doll_up =  0.0
		var doll_at =  Vector3.ZERO
		var other_up =  0.0
		var other_at =  Vector3.ZERO
		for i in state.get_contact_count():
			var at =  state.get_contact_local_position(i)
			var n =  state.get_contact_local_normal(i)
			if n.dot(com - at) < 0.0:
				n = - n
			n = n.normalized()
			var up =  maxf(n.y, 0.0)
			var part =  state.get_contact_collider_object(i) as DollPart
			if part == null or part.ragdoll == null or part.ragdoll.gone_parts.has(part.part_name):
				if up >= WEIGH_UP:
					other_up += up
					other_at += at * up
				continue
			doll_up += up
			doll_at += at * up
			if part.ragdoll != ragdoll:
				continue
			var depth =  (state.get_contact_collider_position(i) - at).dot(n)
			var nl =  part.global_basis.inverse() * n
			var size =  ragdoll.full_box(part.part_name)
			var sunk =  depth / maxf(absf(nl.x) * size.x + absf(nl.y) * size.y + absf(nl.z) * size.z, 0.01)
			if depth < SUNK_MIN:
				sunk = 0.0
			var e: Array = mine.get(part.part_name, [0.0, at, n, 0.0])
			if up > float(e[0]):
				e[1] = at
				e[2] = n
			e[0] = float(e[0]) + up
			e[3] = maxf(float(e[3]), sunk)
			mine[part.part_name] = e
		if mine.is_empty():
			continue
		_heavy[key] = _clock
		var share =  0.0
		if doll_up > 0.0 and b.linear_velocity.length() <= WEIGH_SPEED:
			share = 1.0
			if other_up > 0.0:
				var d =  doll_at / doll_up - com
				var o =  other_at / other_up - com
				d.y = 0.0
				o.y = 0.0
				share = o.length() / maxf(d.length() + o.length(), 0.001)
		var w =  b.mass * GRAVITY * maxf(b.gravity_scale, 0.0) * share
		for p: String in mine:
			var e: Array = mine[p]
			var f =  w * float(e[0]) / doll_up if doll_up > 0.0 else 0.0
			if float(e[3]) >= SUNK:
				f = maxf(f, float(TOLERANCE.get(DollLimbs.base(p), TOLERANCE["chestU"])) * SUNK_LOAD)
			if f <= 0.0:
				continue
			if ragdoll.is_dynamic(p):
				press(p, f, e[1], e[2])
			elif f >= ragdoll.mass_total * GRAVITY and ragdoll.on_feet and ragdoll.heavy_hit.is_valid():
				ragdoll.heavy_hit.call(p, e[1], Vector3.DOWN * TOPPLE)


func _physics_process(dt: float) -> void :
	_clock += dt
	if not _heavy.is_empty():
		_weigh()
	if not _held.is_empty():
		ragdoll.stir()
	var list =  _press
	_press = {}
	for part in list:
		var e: Array = list[part]
		_last[part] = _clock
		_load[part] = [float(e[0]), Engine.get_physics_frames()]
		var r =  float(e[0]) / float(TOLERANCE.get(DollLimbs.base(part), TOLERANCE["chestU"]))
		if r < EASE:
			_held.erase(part)
			continue
		if r < 1.0:
			continue
		_held[part] = float(_held.get(part, 0.0)) + dt
		if float(_held[part]) >= HOLD:
			_give(part, r, e[1], e[2], dt)
	for part in _held.keys():
		if _clock - float(_last.get(part, - INF)) > LAPSE:
			_held.erase(part)
	if list.is_empty() and _held.is_empty() and _heavy.is_empty():
		set_physics_process(false)


func _give(part: String, r: float, at: Vector3, n: Vector3, dt: float) -> void :
	var b =  ragdoll.bleeding
	if b == null or b.immortal or not b.authority or ragdoll.gone_parts.has(part):
		return
	var over =  sqrt(r - 1.0)
	var was =  float(_dose.get(part, 0.0))
	var dose =  was + RATE * over * dt
	_dose[part] = dose
	var limbs =  ragdoll.limbs
	if limbs != null:
		var cap =  float(DollLimbs.CAP.get(part, DollLimbs.REF_CAP))
		limbs.crush(part, cap * RATE * over * dt)
		if part in DollLimbs.TRUNK and float(limbs.load_of.get(part, 0.0)) >= cap:
			for child: String in DollRig.PARENT:
				if DollRig.PARENT[child] == part and not ragdoll.cut_at.has(child) and not ragdoll.gone_parts.has(child):
					limbs.strain(child, DollLimbs.SOCKET * float(DollLimbs.CAP.get(child, DollLimbs.REF_CAP)) / DollLimbs.REF_CAP * RATE * over * dt, false)
	_note(["press", part, r])
	if not ragdoll.is_attached(part):
		return
	var cause_was =  ModScripts.cause_in("crush")
	b.bruise(part, BRUISE * over * dt, BRUISE_LIFE)
	ModScripts.cause_out(cause_was)
	if was < OPEN_DOSE and dose >= OPEN_DOSE and ragdoll.is_attached(part):
		if DollLimbs.base(part) in LONG_BONES or part == "head":
			b.fracture(part)
		b.open(part, at, n, WOUND_POWER, [], false)
		var face =  ragdoll.avatar.face if ragdoll.avatar != null else null
		if face != null and not b.dead:
			face.hurt(PAIN)
		_note(["open", part, r])


func _rip(child: String, k: float, dt: float) -> bool:
	var limbs =  ragdoll.limbs
	if k <= 0.0 or limbs == null or not limbs.active() or ragdoll.cut_at.has(child):
		return false
	var cap =  DollLimbs.SOCKET * float(DollLimbs.CAP.get(child, DollLimbs.REF_CAP)) / DollLimbs.REF_CAP
	limbs.strain(child, cap * k * dt)
	var b =  ragdoll.bleeding
	if b != null and ragdoll.is_attached(child):
		var cause_was =  ModScripts.cause_in("crush")
		b.bruise(child, BRUISE * k * dt, BRUISE_LIFE)
		ModScripts.cause_out(cause_was)
		var face =  ragdoll.avatar.face if ragdoll.avatar != null else null
		if face != null and not b.dead and not _dose.has("tug_" + child):
			_dose["tug_" + child] = 1.0
			face.hurt(PAIN)
	return true


func check() -> void :
	var limbs =  ragdoll.limbs
	var frame =  Engine.get_physics_frames()
	var span =  frame - _vel_frame
	_vel_frame = frame
	if limbs == null or not limbs.active():
		_vel.clear()
		return
	var hz =  float(Engine.physics_ticks_per_second)
	var win =  float(span) / hz
	var fresh =  span > 0 and span <= TUG_EVERY * 2
	var force =  {}
	var now =  {}
	var mag =  0.0
	var g =  Vector3.DOWN * GRAVITY
	for p: String in ragdoll.bodies:
		if not ragdoll._loose.get(p, false) or ragdoll.gone_parts.has(p) or float(ragdoll.pin.get(p, 0.0)) > 0.0:
			continue
		var b: DollPart = ragdoll.bodies[p]
		var v =  b.linear_velocity
		now[p] = v
		var f: Vector3 = b.mass * (g * b.gravity_scale - (v - (_vel[p] as Vector3)) / win) if _vel.has(p) else b.mass * g * b.gravity_scale
		force[p] = f
		mag += f.length()
	_vel = now
	if not fresh or force.is_empty():
		return
	var index =  DollCrush._index()
	var tied =  false
	for p: String in force:
		if index.has((ragdoll.bodies[p] as DollPart).get_instance_id()):
			tied = true
			break
	var floor_k =  least if watch else TENSE_NEAR
	var found =  {}
	var weakest =  _WEAKEST / (HALF_TORN if not ragdoll.half_at.is_empty() else 1.0)
	if not tied and mag < weakest * floor_k:
		_tension(found, frame / hz, win)
		return
	_jholds = {}
	_cholds = {}
	if tied:
		for p: String in force.keys():
			for e: Array in index.get((ragdoll.bodies[p] as DollPart).get_instance_id(), []):
				_foreign(p, e, force)
		mag = 0.0
		for p: String in force:
			mag += (force[p] as Vector3).length()
		if mag < weakest * floor_k:
			_tension(found, frame / hz, win)
			return
	var root_of =  {}
	var total =  {}
	for p: String in DollCrush._ORDER:
		if not ragdoll.bodies.has(p) or ragdoll.gone_parts.has(p):
			continue
		var r: String = p if ragdoll.cut_at.has(p) or not DollRig.PARENT.has(p) else root_of.get(DollRig.PARENT[p], p)
		root_of[p] = r
		if force.has(p):
			total[r] = (total.get(r, Vector3.ZERO) as Vector3) + (force[p] as Vector3)
	for j: Dictionary in ragdoll._joints:
		var c: String = j.child
		var parent: String = j.parent
		if not root_of.has(c) or not root_of.has(parent) or ragdoll.cut_at.has(c) or not (force.has(c) or force.has(parent)):
			continue
		var root: String = root_of[c]
		var side: Array[String] = []
		var kc =  Vector3.ZERO
		for q: String in DollCrush._below(c):
			if root_of.get(q, "") == root:
				side.append(q)
				kc += force.get(q, Vector3.ZERO) as Vector3
		var bc: DollPart = ragdoll.bodies[c]
		var u =  bc.global_position - bc.global_transform * (j.frame_c as Transform3D).origin
		if u.length_squared() < 1e-06:
			continue
		u = u.normalized()
		var pull_c =  kc.dot(u)
		var pull_p =  - ((total.get(root, Vector3.ZERO) as Vector3) - kc).dot(u)
		var strength =  _strength(c)
		if maxf(pull_c, pull_p) < strength * floor_k:
			continue
		var other: Array[String] = []
		for q: String in root_of:
			if root_of[q] == root and not side.has(q):
				other.append(q)
		var lo =  maxf(pull_c - _cap(side, - u), pull_p - _cap(other, u))
		var hi =  minf(pull_c + _cap(side, u), pull_p + _cap(other, - u))
		var t =  maxf(0.0, minf(lo, hi))
		if t >= strength * floor_k:
			found[c] = [t / strength, t]
	_tension(found, frame / hz, win)


func _tension(found: Dictionary, clock: float, win: float) -> void :
	var over =  {}
	for c: String in found:
		var r =  float(found[c][0])
		if watch:
			var ep: Array = _episode.get(c, [clock, clock, 0.0, 0.0, 0.0])
			ep[1] = clock
			ep[2] = maxf(float(ep[2]), r)
			ep[3] = maxf(float(ep[3]), float(found[c][1]))
			_episode[c] = ep
		if r > 1.0:
			over[c] = r
	for c: String in _tense.keys():
		var e: Array = _tense[c]
		if over.has(c):
			e[0] = int(e[0]) + 1
			e[1] = over[c]
			e[2] = clock
		else:
			e[0] = 0
			if clock - float(e[2]) > TENSE_LAPSE + win:
				_tense.erase(c)
	for c: String in over:
		if not _tense.has(c):
			_tense[c] = [1, over[c], clock]
	for c: String in _episode.keys():
		var ep: Array = _episode[c]
		if clock - float(ep[1]) > TENSE_LAPSE + win:
			_episode.erase(c)
			print("TEAR-WATCH %s %s-%s peak x%.2f (%.1f kN) for %.2f s, straining %.2f s" % [ragdoll.get_parent().name, DollRig.PARENT[c], c, float(ep[2]), float(ep[3]) / 1000.0, float(ep[1]) - float(ep[0]) + win, float(ep[4])])
	if over.is_empty():
		return
	var top =  {}
	for c: String in _tense:
		var root =  ragdoll.piece_root(c)
		if float((_tense[c] as Array)[1]) > float(top.get(root, 0.0)):
			top[root] = (_tense[c] as Array)[1]
	ragdoll.stir()
	for c: String in over:
		var r =  float(over[c])
		if r < float(top[ragdoll.piece_root(c)]) * 0.999 or int((_tense[c] as Array)[0]) < TENSE_RUN:
			continue
		if _episode.has(c):
			(_episode[c] as Array)[4] = float((_episode[c] as Array)[4]) + win
		if _rip(c, TUG_RATE * (r - 1.0), win):
			_note(["pull", c, r])


func _cap(parts: Array[String], d: Vector3) -> float:
	var sum =  0.0
	for p: String in parts:
		if not ragdoll.is_dynamic(p) or float(ragdoll.pin.get(p, 0.0)) > 0.0:
			sum += ANIM_HOLD * (ragdoll.bodies[p] as DollPart).mass / maxf(ragdoll.mass_total, 1.0)
			continue
		for h: Array in _jholds.get(p, []):
			sum += float(h[1]) * absf((h[0] as Vector3).dot(d))
		for h: Array in _contact_holds(p):
			var n: Vector3 = h[0]
			var k =  - n.dot(d)
			if h[1] and k >= HOLD_CONE:
				return INF
			sum += float(h[2]) * sqrt(maxf(0.0, 1.0 - k * k))
		if sum == INF:
			return INF
	return sum


func _contact_holds(p: String) -> Array:
	if _cholds.has(p):
		return _cholds[p]
	var out =  []
	_cholds[p] = out
	var b: DollPart = ragdoll.bodies[p]
	var state =  PhysicsServer3D.body_get_direct_state(b.get_rid())
	if state == null:
		return out
	for i in state.get_contact_count():
		var o =  instance_from_id(state.get_contact_collider_id(i))
		var dp =  o as DollPart
		if dp != null and dp.ragdoll == ragdoll:
			continue
		var at =  state.get_contact_local_position(i)
		var n =  state.get_contact_local_normal(i)
		if n.dot(at - b.global_position) < 0.0:
			n = - n
		out.append([n.normalized(), DollCrush._rigid(o), 0.0])
	if out.is_empty():
		return out
	var held =  0.0
	var e: Array = _load.get(p, [])
	if not e.is_empty() and Engine.get_physics_frames() - int(e[1]) <= LOAD_TICKS:
		held = float(e[0])
	var share =  MU * (b.mass * GRAVITY + held) / float(out.size())
	for h: Array in out:
		h[2] = share
	return out


func _foreign(p: String, e: Array, force: Dictionary) -> void :
	var j =  e[0] as Joint3D
	var o =  e[1] as PhysicsBody3D
	var is_b: bool = e[2]
	var b: DollPart = ragdoll.bodies[p]
	var reach =  INF
	if o is RigidBody3D and not DollCrush._rigid(o):
		reach = (o as RigidBody3D).mass * HOLD_ACCEL
	var holds: Array = _jholds.get(p, [])
	_jholds[p] = holds
	var basis =  j.global_basis.orthonormalized()
	var g6 =  j as Generic6DOFJoint3D
	if g6 == null:
		for a in 3:
			holds.append([basis[a], reach])
		return
	var at: Vector3 = b.global_transform * (e[3] as Vector3)
	var v =  b.linear_velocity + b.angular_velocity.cross(at - b.global_position)
	var ov =  Vector3.ZERO
	if o is RigidBody3D:
		ov = (o as RigidBody3D).linear_velocity + (o as RigidBody3D).angular_velocity.cross(at - o.global_position)
	elif o is StaticBody3D:
		ov = (o as StaticBody3D).constant_linear_velocity
	var rel =  v - ov if is_b else ov - v
	var sign_k =  1.0 if is_b else -1.0
	for a in 3:
		var axis: Vector3 = basis[a]
		var flag =  [g6.get_flag_x, g6.get_flag_y, g6.get_flag_z][a] as Callable
		var param =  [g6.get_param_x, g6.get_param_y, g6.get_param_z][a] as Callable
		if flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_MOTOR):
			var limit: float = param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_FORCE_LIMIT)
			var err: float = float(param.call(Generic6DOFJoint3D.PARAM_LINEAR_MOTOR_TARGET_VELOCITY)) - rel.dot(axis)
			if absf(err) > SLACK:
				force[p] = (force[p] as Vector3) + axis * (limit * signf(err) * sign_k)
			else:
				holds.append([axis, minf(limit, reach)])
		elif flag.call(Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT):
			holds.append([axis, reach])


static func _below(c: String) -> Array:
	if _subs.is_empty():
		for k: String in DollRig.PARENT:
			_subs[k] = DollRig.subtree(k)
	return _subs[c]


static func _rigid(o: Object) -> bool:
	if o is DollPart:
		return false
	if o is RigidBody3D:
		var rb =  o as RigidBody3D
		return rb.freeze or rb.mass >= HEAVY
	return o is StaticBody3D or o is CSGShape3D or o is GridMap


static func _hook() -> void :
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hooked = true
	tree.node_added.connect( func(n: Node) -> void :
		if n is Joint3D:
			_joint_ids[n.get_instance_id()] = true)
	for n in tree.root.find_children("*", "Joint3D", true, false):
		_joint_ids[n.get_instance_id()] = true


static func _index() -> Dictionary:
	var f =  Engine.get_physics_frames()
	if f == _index_frame:
		return _index_map
	_index_frame = f
	_index_map = {}
	if not _hooked:
		_hook()
	for id: int in _joint_ids.keys():
		var j =  instance_from_id(id) as Joint3D
		if j == null or j.get_parent() is Ragdoll:
			_joint_ids.erase(id)
			_joint_seen.erase(id)
			continue
		if not j.is_inside_tree():
			continue
		var seen: Array = _joint_seen.get(id, [])
		if seen.is_empty() or seen[0] != j.node_a or seen[1] != j.node_b:
			var a: Node = j.get_node_or_null(j.node_a) if not j.node_a.is_empty() else null
			var b: Node = j.get_node_or_null(j.node_b) if not j.node_b.is_empty() else null
			var ia =  a.get_instance_id() if a is PhysicsBody3D else 0
			var ib =  b.get_instance_id() if b is PhysicsBody3D else 0
			var la =  (a as Node3D).global_transform.affine_inverse() * j.global_position if a is DollPart else Vector3.ZERO
			var lb =  (b as Node3D).global_transform.affine_inverse() * j.global_position if b is DollPart else Vector3.ZERO
			seen = [j.node_a, j.node_b, ia, ib, la, lb, a is DollPart, b is DollPart]
			_joint_seen[id] = seen
		if not seen[6] and not seen[7]:
			continue
		var oa =  instance_from_id(int(seen[2])) as PhysicsBody3D
		var ob =  instance_from_id(int(seen[3])) as PhysicsBody3D
		if seen[7] and ob != null:
			_file(ob, [j, oa, true, seen[5]])
		if seen[6] and oa != null:
			_file(oa, [j, ob, false, seen[4]])
	return _index_map


static func _file(body: PhysicsBody3D, e: Array) -> void :
	var id =  body.get_instance_id()
	if not _index_map.has(id):
		_index_map[id] = []
	(_index_map[id] as Array).append(e)


func has_weights() -> bool:
	return not _heavy.is_empty()


func reset() -> void :
	_press.clear()
	_held.clear()
	_dose.clear()
	_last.clear()
	_vel.clear()
	_tense.clear()
	_episode.clear()
	_load.clear()
	_heavy.clear()


func _note(e: Array) -> void :
	events.append(e)
	if events.size() > EVENTS_MAX:
		events.pop_front()
