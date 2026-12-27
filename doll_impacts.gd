class_name DollImpacts
extends Node

const MIN_DV =  3.0
const PART_GAP =  0.2
const IMPACT_WINDOW =  0.02
const OPEN_SPEED =  1.0
const BRUISE_K =  0.016
const BRUISE_LIFE =  0.2
const BRUISE_LIFE_LOOSE =  0.05
const BRUISE_MAX =  0.6

const HEAD_STOP =  0.015
const HEAD_REAL_STOP =  0.01
const CABIN_PAD =  0.55
const CABIN_HEAD_STOP =  0.05
const CONCUSSION_HIC =  250.0
const CONCUSSION_SPAN =  833.0
const KNOCK_OUT =  Vector2(3.0, 12.0)
const KNOCK_OUT_HIC =  Vector2(250.0, 1500.0)
const SKULL_DAMAGE =  0.15
const BRAIN_DAMAGE =  0.5
const LACERATION =  Vector2(5.0, 9.0)
const LACERATION_POWER =  0.7

const FRACTURE =  {
	"foot": Vector2(7.0, 12.0), "shin": Vector2(6.0, 11.0), "thigh": Vector2(8.0, 13.0), 
	"hand": Vector2(6.0, 11.0), "farm": Vector2(6.0, 11.0), "uarm": Vector2(7.0, 12.0), 
}
const OPEN_FRACTURE =  {"shin": 0.24}
const OPEN_FRACTURE_OTHER =  0.08
const OPEN_FRACTURE_POWER =  0.9
const BLUNT_LOAD_K =  16.5
const BLUNT_HEFT_EXP =  0.6
const BLUNT_DAMAGE_EXP =  0.85
const CRUSH_PER_WORN =  2.0
const CRUSH_MAX =  2.0
const COVER_PROBE =  0.06
const COVER_SOFT =  0.05
const LAC_MIN =  0.12
const LAC_FLOOR =  0.05
const CAVE_AT =  1.5
const CAVE_FLOOR =  0.05
const FACE_FRONT =  0.1
const FACE_HALF_W =  0.075
const NOSE_AT =  0.15
const NOSE_Y =  Vector2(-0.075, 0.04)
const MOUTH_AT =  0.3
const MOUTH_Y =  Vector2(-0.12, -0.045)
const OPEN_HIT =  0.35
const OPEN_LIMBS =  ["farm", "shin"]
const SKULL_AT =  0.5
const BRAIN_AT =  0.85

const SYS_WINDOW =  0.25
const SYS_V2_PER_M =  16.0
const SYS_SAFE_M =  1.0
const SYS_LD50_M =  15.0
const SYS_SPREAD =  Vector2(0.75, 1.25)
const INTERNAL_ML_PER_LOSS =  9.5

const STAND_RESTITUTION =  0.2
const ABRASION_DV =  3.5
const OOZE_SLIDE_M =  0.5
const OOZE_SLIDE_V =  4.0
const OOZE_CLOTH_K =  4.0
const OOZE_HIT_DV =  8.0
const OOZE_HIT_SLIDE =  3.0
const OOZE_POWER =  Vector2(0.15, 0.3)
const OOZE_WOUNDS =  2
const ABRASION_SLIDE =  2.0
const SLIDE_MIN =  2.5
const SLIDE_STROKE =  0.07
const SENSOR_MARGIN =  0.3
const FRICTION_PER_M =  0.03
const FRICTION_FLOOR =  4.0
const FRICTION_REF_V =  8.0
const FRICTION_LIFE =  0.1
const RASH_OPEN =  0.01
const FRICTION_DELAY =  0.6
const RUB_GAP =  0.6
const SPLASH_SIZE =  Vector2(0.18, 0.45)
const SPLASH_MM =  0.25
const PATCH_SIZE =  Vector2(0.1, 0.18)
const PATCH_DROPS =  Vector2i(4, 10)
const PATCH_MM =  Vector2(0.12, 0.25)
const RASH_WET =  0.05
const MARK_ASPECT =  1.2
const MARK_STRETCH =  0.04
const MARK_ASPECT_MAX =  2.4
const MARK_GAP =  Vector2(0.25, 0.9)
const MARK_GAP_PER_V =  0.06

var ragdoll: Ragdoll
var sensor: Area3D
var events: Array = []
var head_stop =  HEAD_STOP
var _v_in: Dictionary = {}
var _loose_in: Dictionary = {}
var _cool: Dictionary = {}
var _pending: Dictionary = {}
var _open: Dictionary = {}
var _pre: Dictionary = {}
var _pre_tick =  -10
var _tick =  0
var _raw =  false
var _slide: Dictionary = {}
var _slid: Dictionary = {}
var _rash: Dictionary = {}
var _rub_from: Dictionary = {}
var _rub_last: Dictionary = {}
var _mark_rub: Dictionary = {}
var _mark_gap: Dictionary = {}
var _oozes =  0
var _beaten: Dictionary = {}
var _hist: Array = []
var _push =  Vector3.ZERO
var _clock =  0.0
var _idle_dt =  0.0
var _event_peak =  0.0
var _event_t =  -1.0
var _idle =  false
var _core: Object
var _other: Object = null


static func attach(r: Ragdoll) -> DollImpacts:
	var d =  DollImpacts.new()
	d.name = "Impacts"
	d.ragdoll = r
	r.add_child(d)
	return d


func watch_capsule(body: CharacterBody3D, radius: float, height: float) -> void :
	var area =  Area3D.new()
	area.name = "ImpactSensor"
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitorable = false
	var cap =  CapsuleShape3D.new()
	cap.radius = radius + SENSOR_MARGIN
	cap.height = height + SENSOR_MARGIN * 2.0
	var shape =  CollisionShape3D.new()
	shape.shape = cap
	area.add_child(shape)
	body.add_child(area)
	sensor = area
	area.body_entered.connect(_on_capsule_touched)


func _ready() -> void :
	for part in ragdoll.bodies:
		var b: DollPart = ragdoll.bodies[part]
		b.body_entered.connect(_on_touch.bind(b))
		_cool[part] = 0.0
	_core = Native.make(&"DollImpactsCore")
	if _core != null:
		_core.setup(self, ragdoll, {"bodies": ragdoll.bodies, "dynamic": ragdoll._loose, "free_parts": ragdoll.free_parts, 
			"gone_parts": ragdoll.gone_parts, "v_in": _v_in, "loose_in": _loose_in, "cool": _cool, "open": _open, 
			"slide": _slide, "slid": _slid, "hist": _hist, "dollpart": DollPart})


func _physics_process(dt: float) -> void :
	_clock += dt
	_tick += 1
	if ragdoll.idle and _pending.is_empty():
		_idle_dt += dt
		_push = Vector3.ZERO
		return
	var cool_dt =  dt + _idle_dt
	_idle_dt = 0.0
	if ragdoll._core != null and Native.rag2:
		ragdoll._core.decay(_cool, cool_dt)
	else:
		for part in _cool:
			_cool[part] = maxf(0.0, float(_cool[part]) - cool_dt)
	if not _pending.is_empty():
		var hits =  _pending
		_pending = {}
		for part in hits:
			var h: Array = hits[part]
			_local(part, float(h[0]), h[1], h[2], h[3])
	_push = Vector3.ZERO
	if ragdoll.asleep:
		return
	if not ragdoll.is_trunk_dynamic():
		_oozes = 0
	if not ragdoll.is_any_dynamic():
		if not _idle:
			_idle = true
			_open.clear()
			_slide.clear()
			_slid.clear()
			_hist.clear()
			_event_t = -1.0
			_event_peak = 0.0
			for part in ragdoll.bodies:
				_loose_in[part] = false
		return
	_idle = false
	_reanchor()
	if _core != null:
		_raw = true
		_core.dynamic_tick(dt)
		_raw = false
		_anchor()
		_keep_pre()
		return
	_raw = true
	_contacts(dt)
	_anchor()
	_whole_body(dt)
	_slides(dt)
	_raw = false
	for part in ragdoll.bodies:
		_v_in[part] = (ragdoll.bodies[part] as DollPart).linear_velocity
		_loose_in[part] = ragdoll.is_dynamic(part)
	_keep_pre()


func _keep_pre() -> void :
	_pre.clear()
	for part in ragdoll.bodies:
		if ragdoll.is_dynamic(part):
			_pre[part] = (ragdoll.bodies[part] as DollPart).global_transform
	_pre_tick = _tick


func _now(part: String, at: Vector3, n: Vector3) -> Array:
	var body: DollPart = ragdoll.bodies.get(part)
	if body == null or _pre_tick != _tick - 1 or not _pre.has(part):
		return [at, n]
	var was: Transform3D = _pre[part]
	var local =  was.affine_inverse() * at
	var ln =  was.basis.inverse() * n
	var cs =  body.get_child(0) as CollisionShape3D
	var box =  cs.shape as BoxShape3D if cs != null else null
	if box != null:
		var h =  box.size * 0.5
		local = (local - cs.position).clamp( - h, h) + cs.position
		if ln.dot(local - cs.position) < 0.0:
			ln = - ln
	var xf =  body.global_transform
	return [xf * local, (xf.basis * ln).normalized()]


func _now_dir(part: String, v: Vector3) -> Vector3:
	var body: DollPart = ragdoll.bodies.get(part)
	if body == null or _pre_tick != _tick - 1 or not _pre.has(part):
		return v
	return body.global_transform.basis * ((_pre[part] as Transform3D).basis.inverse() * v)


func _anchor() -> void :
	for part in _open:
		var e: Dictionary = _open[part]
		var body: DollPart = ragdoll.bodies.get(part)
		if e.has("la") or body == null:
			continue
		var now =  _now(part, e.at, e.n)
		var inv =  body.global_transform.affine_inverse()
		e["la"] = inv * (now[0] as Vector3)
		e["ln"] = inv.basis * (now[1] as Vector3)
		e["lr"] = inv.basis * _now_dir(part, e.rel)


func _reanchor() -> void :
	for part in _open:
		var e: Dictionary = _open[part]
		var body: DollPart = ragdoll.bodies.get(part)
		if not e.has("la") or body == null:
			continue
		var xf =  body.global_transform
		e["at"] = xf * (e.la as Vector3)
		e["n"] = (xf.basis * (e.ln as Vector3)).normalized()
		e["rel"] = xf.basis * (e.lr as Vector3)


func water_shift(dv: Vector3) -> void :
	for e in _hist:
		(e as Array)[1] = (e[1] as Vector3) + dv


func _bleeding() -> DollBleeding:
	return ragdoll.bleeding


func _contacts(dt: float) -> void :
	for part in ragdoll.bodies:
		var body: DollPart = ragdoll.bodies[part]
		if not ragdoll.is_dynamic(part) or not bool(_loose_in.get(part, false)):
			_open.erase(part)
			continue
		var state =  PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			continue
		var v_in: Vector3 = _v_in.get(part, body.linear_velocity)
		var jn =  0.0
		var best =  -1.0
		var hit =  {}
		for i in state.get_contact_count():
			var o =  instance_from_id(state.get_contact_collider_id(i))
			if o is DollPart and (o as DollPart).ragdoll == ragdoll:
				continue
			var at =  state.get_contact_local_position(i)
			var into =  state.get_contact_local_normal(i)
			if into.dot(body.global_position - at) < 0.0:
				into = - into
			into = into.normalized()
			var j =  maxf(0.0, state.get_contact_impulse(i).dot(into))
			var rel =  v_in - state.get_contact_collider_velocity_at_position(i)
			var close =  maxf(0.0, - rel.dot(into))
			jn += j
			_push += into * j
			if close + j * 0.01 > best:
				best = close + j * 0.01
				hit = {"at": at, "n": - into, "other": o, "rel": rel, "v": close}
		var e: Dictionary = _open.get(part, {})
		if e.is_empty():
			if hit.is_empty() or float(_cool.get(part, 0.0)) > 0.0 or float(hit.v) < OPEN_SPEED:
				continue
			hit["t"] = 0.0
			hit["j"] = jn
			_open[part] = hit
			continue
		e.t = float(e.t) + dt
		e.j = float(e.j) + jn
		if float(e.t) < IMPACT_WINDOW:
			continue
		_open.erase(part)
		var dv =  minf(float(e.j) / body.mass, float(e.v))
		var rel: Vector3 = e.rel
		var n: Vector3 = e.n
		var vt =  (rel - n * rel.dot(n)).length()
		if dv >= MIN_DV or vt >= ABRASION_SLIDE:
			_injure(part, dv, e.at, n, rel, true)


func _on_touch(other: Node, part: DollPart) -> void :
	var pname =  part.part_name
	if other is DollPart and ((other as DollPart).ragdoll == ragdoll or ((other as DollPart).ragdoll != null and (other as DollPart).ragdoll.on_feet and ragdoll.on_feet)):
		return
	if float(_cool.get(pname, 0.0)) > 0.0 or bool(_loose_in.get(pname, false)):
		return
	var rb =  other as RigidBody3D
	if rb == null:
		return
	var n =  part.global_position - rb.global_position
	if n.length_squared() < 1e-08:
		return
	n = n.normalized()
	var dv =  _struck(rb.mass, part.mass, ragdoll.bump_velocity(rb).dot(n))
	if dv < MIN_DV:
		return
	var old: Array = _pending.get(pname, [])
	if old.is_empty() or dv > float(old[0]):
		_pending[pname] = [dv, - n, other, - ragdoll.bump_velocity(rb)]


func struck(part: String, rb: RigidBody3D, n: Vector3, v: Vector3) -> void :
	var body =  ragdoll.bodies.get(part) as DollPart
	if body == null or float(_cool.get(part, 0.0)) > 0.0:
		return
	var dv =  _struck(rb.mass, body.mass, v.dot(n))
	if dv < MIN_DV:
		return
	var old: Array = _pending.get(part, [])
	if old.is_empty() or dv > float(old[0]):
		_pending[part] = [dv, - n, rb, - v]


func _on_capsule_touched(other: Node) -> void :
	var rb =  other as RigidBody3D
	if rb == null or rb is Vehicle or ragdoll.is_any_dynamic():
		return
	if rb is DollPart and (rb as DollPart).ragdoll == ragdoll:
		return
	var best =  ""
	var best_d =  INF
	for part in ragdoll.bodies:
		var d =  (ragdoll.bodies[part] as DollPart).global_position.distance_squared_to(rb.global_position)
		if d < best_d:
			best_d = d
			best = part
	if best == "" or float(_cool.get(best, 0.0)) > 0.0:
		return
	var part_body: DollPart = ragdoll.bodies[best]
	var n =  part_body.global_position - rb.global_position
	if n.length_squared() < 1e-08:
		return
	n = n.normalized()
	var dv =  _struck(rb.mass, part_body.mass, rb.linear_velocity.dot(n))
	if dv < MIN_DV:
		return
	var old: Array = _pending.get(best, [])
	if old.is_empty() or dv > float(old[0]):
		_pending[best] = [dv, - n, rb, - rb.linear_velocity]


func _struck(m_obj: float, m_part: float, closing: float) -> float:
	if closing <= 0.0:
		return 0.0
	return (1.0 + STAND_RESTITUTION) * m_obj / (m_obj + m_part) * closing


func _local(part: String, dv: float, dir: Vector3, other: Object, rel: Vector3) -> void :
	var hit =  _contact(part, dir, other)
	_other = other
	_injure(part, dv, hit[0], hit[1], rel, false)
	_other = null


func _blame(part: String, at: Vector3) -> void :
	if Npc.all.is_empty() or not Net.authority():
		return
	var who =  Culprit.of(_other) if _other != null else Culprit.near(at)
	var me =  ragdoll.get_parent()
	if who == null or who == me or me == null:
		return
	var body =  ragdoll.body(part)
	if body != null and Culprit.spaced(me, who):
		NpcEvents.struck(who, body, Bodies.chest(me as Node3D) if me is Node3D else at)


func _cabin() -> bool:
	return ragdoll.carrier is Vehicle


func _injure(part: String, dv: float, at: Vector3, n: Vector3, rel: Vector3, loose: bool) -> void :
	var raw =  _raw
	_raw = false
	_hurt(part, dv, at, n, rel, loose)
	_raw = raw


func _hurt(part: String, dv: float, at: Vector3, n: Vector3, rel: Vector3, loose: bool) -> void :
	var b =  _bleeding()
	if b == null or b.immortal:
		return
	if _cabin():
		dv *= CABIN_PAD
		rel *= CABIN_PAD
	_cool[part] = PART_GAP
	if ragdoll.limbs != null:
		ragdoll.limbs.impact(part, dv)
	if not ragdoll.is_attached(part):
		return
	var base =  DollBleeding._base(part)
	var bruise =  minf(BRUISE_K * float(DollBleeding.DAMAGE.get(base, 0.6)) * pow(maxf(0.0, dv - MIN_DV), 2.0), BRUISE_MAX)
	b.bruise(part, bruise, BRUISE_LIFE_LOOSE if loose else BRUISE_LIFE)
	events.append(["hit", part, dv])
	var slide =  rel - n * rel.dot(n)
	var vt =  slide.length()
	if dv >= ABRASION_DV or vt >= ABRASION_SLIDE:
		_abrade(part, at, n, slide, clampf(0.03 + 0.008 * vt + 0.008 * dv, 0.03, DollWounds.BLOB_LEN), 
			clampf(0.012 + 0.003 * dv, 0.012, 0.035), clampf((dv - MIN_DV) / 6.0 + vt / 10.0, 0.1, 1.0))
		if dv >= OOZE_HIT_DV and vt >= OOZE_HIT_SLIDE and _cover(part) <= 1.0:
			_ooze(part, at, n, clampf((dv - OOZE_HIT_DV) / 4.0, 0.0, 1.0))
	if dv < MIN_DV:
		return
	_blame(part, at)
	if part == "head":
		_head(dv, [at, n])
	elif FRACTURE.has(base) and not b.bone_broken.has(part):
		if randf() < _ramp(dv, FRACTURE[base]):
			b.fracture(part)
			events.append(["fracture", part, dv])
			if randf() < float(OPEN_FRACTURE.get(base, OPEN_FRACTURE_OTHER)):
				b.open(part, at, n, OPEN_FRACTURE_POWER, [], false)
				events.append(["open", part, dv])


func melee(part: String, at: Vector3, n: Vector3, dir: Vector3, impulse: float, damage =  1.0, 
		heft =  0.0) -> Dictionary:
	var body =  ragdoll.body(part) as DollPart
	if body == null or (_bleeding() != null and _bleeding().immortal):
		return {}
	var dv =  minf(impulse / maxf(body.mass, 0.5), 10.0)
	var out =  {}
	if heft > 0.0:
		out = _blunt(part, body, at, n, heft, damage)
	elif ragdoll.limbs != null:
		ragdoll.limbs.blunt(part, dv * damage)
	var b =  _bleeding()
	if b != null:
		var base =  DollBleeding._base(part)
		b.bruise(part, minf(BRUISE_K * float(DollBleeding.DAMAGE.get(base, 0.6)) * pow(maxf(0.0, dv - MIN_DV), 2.0), BRUISE_MAX) * damage, BRUISE_LIFE)
	var slide =  (dir - n * dir.dot(n)) * dv
	_abrade(part, at, n, slide, clampf(0.03 + 0.008 * dv, 0.03, DollWounds.BLOB_LEN), 
		clampf(0.012 + 0.003 * dv, 0.012, 0.035), clampf((dv - MIN_DV) / 6.0 + 0.25, 0.2, 1.0))
	events.append(["melee", part, dv])
	return out


func _blunt(part: String, body: DollPart, at: Vector3, n: Vector3, heft: float, damage: float) -> Dictionary:
	var l =  BLUNT_LOAD_K * pow(heft, BLUNT_HEFT_EXP) * pow(maxf(damage, 0.0), BLUNT_DAMAGE_EXP)
	var before =  _worn(part)
	_beaten[part] = float(_beaten.get(part, 0.0)) + l
	var limbs =  ragdoll.limbs
	if limbs != null:
		limbs.blunt_hit(part, l, at)
	var after =  maxf(before, _worn(part))
	var crush =  clampf(after * CRUSH_PER_WORN, 0.0, CRUSH_MAX)
	var bone =  _bone_under(part, body, at, n)
	var lac =  0.0
	if _cover(part) != INF:
		var raw =  crush * clampf(1.0 - float(bone[0]) / COVER_SOFT, 0.0, 1.0)
		if raw >= LAC_MIN:
			lac = clampf((raw - LAC_MIN) / (CRUSH_MAX - LAC_MIN), LAC_FLOOR, 1.0)
	var b =  _bleeding()
	var cap =  float(DollLimbs.CAP.get(part, DollLimbs.REF_CAP))
	if DollBleeding._base(part) in OPEN_LIMBS and before < DollLimbs.FRACTURE and after >= DollLimbs.FRACTURE:
		if b != null and not b.bone_broken.has(part):
			b.fracture(part)
		events.append(["fracture", part, l])
		if l >= OPEN_HIT * cap:
			lac = 1.0
			events.append(["open", part, l])
	var cave =  0.0
	if bool(bone[1]) and crush > CAVE_AT:
		cave = clampf((crush - CAVE_AT) / (CRUSH_MAX - CAVE_AT), CAVE_FLOOR, 1.0)
	var marks =  _face_marks(body, at, crush) if part == "head" else 0
	if part == "head" and b != null:
		_skull(b, before, after)
	events.append(["blunt", part, l, crush, lac, cave, marks])
	return {"crush": crush, "cave": cave, "lac": lac, "marks": marks, "load": l}


func _worn(part: String) -> float:
	var limbs =  ragdoll.limbs
	if limbs != null and limbs.active():
		return limbs.worn(part)
	var cap =  float(DollLimbs.CAP.get(part, DollLimbs.REF_CAP))
	return clampf(float(_beaten.get(part, 0.0)) / cap, 0.0, 1.0)


func _bone_under(part: String, body: DollPart, at: Vector3, n: Vector3) -> Array:
	var inv =  body.global_transform.affine_inverse()
	var track =  DollAnatomy.along(part, inv * at, - (inv.basis * n).normalized(), COVER_PROBE)
	for e: Array in track:
		var tag =  int(e[0])
		if tag == DollAnatomy.BRAIN:
			return [0.0, true]
		if tag == DollAnatomy.BONE or tag == DollAnatomy.SPINE or tag == DollAnatomy.C_SPINE:
			return [float(e[1]), false]
	return [COVER_PROBE, false]


func _face_marks(body: DollPart, at: Vector3, crush: float) -> int:
	var hm =  ragdoll.avatar.part("head") if ragdoll.avatar != null else null
	if hm == null:
		return 0
	var p =  hm.global_transform.affine_inverse() * (DollWounds.drawn_from_body(body) * at)
	if p.z < FACE_FRONT or absf(p.x) > FACE_HALF_W:
		return 0
	var out =  0
	if crush >= NOSE_AT and p.y > NOSE_Y.x and p.y < NOSE_Y.y:
		out |= DollBleeding.FACE_NOSE
	if crush >= MOUTH_AT and p.y > MOUTH_Y.x and p.y < MOUTH_Y.y:
		out |= DollBleeding.FACE_MOUTH
	return out


func _skull(b: DollBleeding, before: float, after: float) -> void :
	if before < SKULL_AT and after >= SKULL_AT:
		b.fracture("head")
		b.bruise("head", SKULL_DAMAGE, 1.0)
		events.append(["skull", "head", after])
		var ctrl =  b.controller
		if not b.dead and not b.dying and ctrl != null and ctrl.state != RagdollController.State.LIMP:
			ctrl.knock_out(lerpf(KNOCK_OUT.x, KNOCK_OUT.y, after), DollCollapse.Cause.BLOW, (after - SKULL_AT) / (1.0 - SKULL_AT))
			events.append(["concussion", "head", after])
	if before < BRAIN_AT and after >= BRAIN_AT:
		b.brain_injury(BRAIN_DAMAGE)
		events.append(["brain", "head", after])


func _head(dv: float, hit: Array) -> void :
	var b =  _bleeding()
	var stop =  maxf(head_stop, CABIN_HEAD_STOP) if _cabin() else head_stop
	var hic =  head_hic(dv, stop)
	var real_v =  dv * pow(HEAD_REAL_STOP / stop, 0.375)
	if randf() < _ramp(real_v, LACERATION):
		b.open("head", hit[0], hit[1], LACERATION_POWER, [], false)
		events.append(["laceration", "head", dv])
	if randf() < ais(hic, 3.39, 0.00372):
		b.fracture("head")
		b.bruise("head", SKULL_DAMAGE, 1.0)
		events.append(["skull", "head", dv])
	if randf() < ais(hic, 4.9, 0.00351):
		b.brain_injury(BRAIN_DAMAGE)
		events.append(["brain", "head", dv])
		return
	if b.dead or b.dying:
		return
	if randf() < clampf((hic - CONCUSSION_HIC) / CONCUSSION_SPAN, 0.0, 1.0):
		var ctrl =  b.controller
		if ctrl != null and ctrl.state != RagdollController.State.LIMP:
			var k =  clampf((hic - KNOCK_OUT_HIC.x) / (KNOCK_OUT_HIC.y - KNOCK_OUT_HIC.x), 0.0, 1.0)
			ctrl.knock_out(lerpf(KNOCK_OUT.x, KNOCK_OUT.y, k), DollCollapse.Cause.HEAD, k)
			events.append(["concussion", "head", dv])


func cut(part: String, at: Vector3, n: Vector3, along: Vector3, length: float, half_width: float, blade =  false) -> void :
	_abrade(part, at, n, along, length, half_width, 1.0, true, blade)
	events.append(["cut", part, length])


func _abrade(part: String, at: Vector3, n: Vector3, slide: Vector3, length: float, 
		half_width: float, sev: float, line =  false, blade =  false) -> void :
	if _bleeding() != null and _bleeding().immortal:
		return
	if _raw:
		var now =  _now(part, at, n)
		at = now[0]
		n = now[1]
		slide = _now_dir(part, slide)
	var w: DollWounds = ragdoll.avatar.wounds if ragdoll.avatar != null else null
	var body =  ragdoll.body(part) as DollPart
	var look =  randf() * 16.0
	if not NetHistory.abraded(body, at, n, slide, length, half_width, sev, look, line, blade) and w != null and body != null:
		var m =  DollWounds.drawn_from_body(body)
		w.abrade(part, m * at, (m.basis * n).normalized(), m.basis * slide, length, half_width, sev, look, line, blade)
	events.append(["abrasion", part, sev])


func _cover(part: String) -> float:
	var look: Dictionary = ragdoll.avatar.appearance if ragdoll.avatar != null else {}
	var c =  DollTissue.cloth(look, part)
	if c <= 0.0:
		return 1.0
	if c >= DollTissue.SHOE or c >= DollTissue.GLOVE:
		return INF
	return OOZE_CLOTH_K


func _ooze(part: String, at: Vector3, n: Vector3, k: float) -> void :
	var b =  _bleeding()
	if b == null or b.dead or _oozes >= OOZE_WOUNDS:
		return
	if _raw:
		var now =  _now(part, at, n)
		at = now[0]
		n = now[1]
	_oozes += 1
	b.open(part, at, n, lerpf(OOZE_POWER.x, OOZE_POWER.y, k), [], false)
	events.append(["ooze", part, k])


func _slides(dt: float) -> void :
	for part in ragdoll.bodies:
		var body: DollPart = ragdoll.bodies[part]
		if not ragdoll.is_dynamic(part) or body.linear_velocity.length() < SLIDE_MIN:
			_slide.erase(part)
			_slid.erase(part)
			continue
		var state =  PhysicsServer3D.body_get_direct_state(body.get_rid())
		if state == null:
			continue
		var found =  -1
		for i in state.get_contact_count():
			var o =  instance_from_id(state.get_contact_collider_id(i))
			if o is DollPart and (o as DollPart).ragdoll == ragdoll:
				continue
			found = i
			break
		if found < 0:
			_slide.erase(part)
			_slid.erase(part)
			continue
		var at =  state.get_contact_local_position(found)
		var n =  state.get_contact_local_normal(found)
		if n.dot(at - body.global_position) < 0.0:
			n = - n
		n = n.normalized()
		var rel =  body.linear_velocity - state.get_contact_collider_velocity_at_position(found)
		var slide =  rel - n * rel.dot(n)
		var vt =  slide.length()
		if vt < SLIDE_MIN:
			_slide.erase(part)
			_slid.erase(part)
			continue
		var run: Array = _slid.get(part, [0.0, 0.0, false])
		run[0] = float(run[0]) + vt * dt
		run[1] = maxf(float(run[1]), vt)
		_slid[part] = run
		if not bool(run[2]) and float(run[0]) >= OOZE_SLIDE_M * _cover(part) and float(run[1]) >= OOZE_SLIDE_V:
			run[2] = true
			_ooze(part, at, n, clampf((float(run[1]) - OOZE_SLIDE_V) / 6.0, 0.0, 1.0))
		var e: Dictionary = _slide.get(part, {"d": 0.0, "v": 0.0})
		e.d = float(e.d) + vt * dt
		e.v = maxf(float(e.v), vt)
		_slide[part] = e
		if float(e.d) < SLIDE_STROKE:
			continue
		_abrade(part, at, n, slide, minf(float(e.d) * 1.3, 0.2), 0.018, 
			clampf((float(e.v) - 1.5) / 6.0, 0.15, 1.0))
		_friction(part, at, n, float(e.d), float(e.v))
		_slide[part] = {"d": 0.0, "v": 0.0}


func _friction(part: String, at: Vector3, n: Vector3, d: float, v: float) -> void :
	if _raw:
		var now =  _now(part, at, n)
		at = now[0]
		n = now[1]
	var cover =  _cover(part)
	var b =  _bleeding()
	if b == null or cover == INF:
		return
	if _clock - float(_rub_last.get(part, - INF)) > RUB_GAP:
		_rub_from[part] = _clock
	_rub_last[part] = _clock
	if v <= FRICTION_FLOOR or _clock - float(_rub_from[part]) < FRICTION_DELAY:
		return
	var k =  (v - FRICTION_FLOOR) / FRICTION_REF_V
	var rash =  FRICTION_PER_M * d * k * k / cover
	if float(b.part_damage.get(part, 0.0)) < float(_rash.get(part, 0.0)):
		_rash[part] = 0.0
	_rash[part] = float(_rash.get(part, 0.0)) + rash
	if not b.dead:
		b.bruise(part, rash, FRICTION_LIFE)
		events.append(["friction", part, rash])
	if float(_rash[part]) < RASH_OPEN:
		return
	var fx =  BloodFX.of(ragdoll)
	var body =  ragdoll.body(part)
	if fx == null or body == null:
		return
	var vel =  body.linear_velocity
	var slide =  vel - n * vel.dot(n)
	var aspect =  minf(MARK_ASPECT + MARK_STRETCH * v, MARK_ASPECT_MAX)
	if float(_mark_rub.get(part, - INF)) != float(_rub_from[part]):
		_mark_rub[part] = _rub_from[part]
		_mark_gap[part] = _mark_spacing(v) * 1.5
		var sk =  clampf((v - FRICTION_FLOOR) / 16.0, 0.0, 1.0)
		fx.scrape_splash(at, n, slide, lerpf(SPLASH_SIZE.x, SPLASH_SIZE.y, sk), aspect, SPLASH_MM, body)
		return
	_mark_gap[part] = float(_mark_gap.get(part, 0.0)) - d
	if float(_mark_gap[part]) > 0.0:
		return
	_mark_gap[part] = _mark_spacing(v)
	var wet =  clampf(float(_rash[part]) / RASH_WET, 0.0, 1.0)
	fx.scrape_patch(at, n, slide, lerpf(PATCH_SIZE.x, PATCH_SIZE.y, wet) * randf_range(0.8, 1.2), 
		aspect * randf_range(0.85, 1.1), roundi(lerpf(PATCH_DROPS.x, PATCH_DROPS.y, wet * randf())), 
		lerpf(PATCH_MM.x, PATCH_MM.y, wet), body)


static func _mark_spacing(v: float) -> float:
	return clampf(v * MARK_GAP_PER_V, MARK_GAP.x, MARK_GAP.y) * randf_range(0.4, 1.8)


static func head_hic(dv: float, stop: float = HEAD_STOP) -> float:
	if dv <= 0.0:
		return 0.0
	var a =  dv * dv / (2.0 * stop) / 9.81
	var t =  2.0 * stop / dv
	return pow(a, 2.5) * t


static func ais(hic: float, c: float, k: float) -> float:
	if hic <= 1.0:
		return 0.0
	return 1.0 / (1.0 + exp(c + 200.0 / hic - k * hic))


static func _ramp(v: float, range_v: Vector2) -> float:
	return clampf((v - range_v.x) / (range_v.y - range_v.x), 0.0, 1.0)


func _contact(part: String, dir: Vector3, other: Object) -> Array:
	var body: DollPart = ragdoll.bodies[part]
	var state =  PhysicsServer3D.body_get_direct_state(body.get_rid())
	var want =  (other as Object).get_instance_id() if other != null else 0
	if state != null:
		for i in state.get_contact_count():
			if want != 0 and state.get_contact_collider_id(i) != want:
				continue
			var at =  state.get_contact_local_position(i)
			var n =  state.get_contact_local_normal(i)
			if n.dot(at - body.global_position) < 0.0:
				n = - n
			return _now(part, at, n.normalized())
	var out =  dir if dir.length_squared() > 1e-06 else Vector3.DOWN
	var box =  (body.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var reach =  box.size.length() * 0.3 if box != null else 0.08
	return [body.global_position + out * reach, out]


func _whole_body(dt: float) -> void :
	if not ragdoll.is_trunk_dynamic() or ragdoll.held():
		_hist.clear()
		_event_t = -1.0
		_event_peak = 0.0
		return
	var vel: Vector3 = ragdoll.center_of_mass()[1]
	_hist.append([_clock, vel, _push])
	while not _hist.is_empty() and _clock - float(_hist[0][0]) > SYS_WINDOW:
		_hist.pop_front()
	var push =  Vector3.ZERO
	for e in _hist:
		push += e[2] as Vector3
	var drop =  0.0
	if push.length_squared() > 1e-08:
		var up =  push.normalized()
		for e in _hist:
			drop = maxf(drop, (vel - (e[1] as Vector3)).dot(up))
	if _event_t < 0.0:
		if drop * drop >= SYS_V2_PER_M * SYS_SAFE_M:
			_event_t = 0.0
			_event_peak = drop
		return
	_event_peak = maxf(_event_peak, drop)
	_event_t += dt
	if _event_t < SYS_WINDOW:
		return
	_system_event()


func _system_event() -> void :
	if _cabin():
		_event_peak *= CABIN_PAD
	var metres =  _event_peak * _event_peak / SYS_V2_PER_M
	var loss =  maxf(0.0, metres - SYS_SAFE_M) / (SYS_LD50_M - SYS_SAFE_M)
	loss *= randf_range(SYS_SPREAD.x, SYS_SPREAD.y)
	var b =  _bleeding()
	if b != null and loss > 0.01:
		b.trauma(loss, INTERNAL_ML_PER_LOSS * loss)
		events.append(["trauma", "", _event_peak, loss])
	_hist.clear()
	_event_t = -1.0
	_event_peak = 0.0
