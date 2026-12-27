







































class_name DollBleeding
extends Node


enum Death{WOUNDS, BRAIN, CORD, BLAST, BLEEDOUT, DECAP, SPLIT, DROWN, STRANGLE}
enum Hit{WOUND, BRUISE, TRAUMA, BLAST}

signal took(part: String, amount: float, kind: int)

static var quick_death =  false
var why =  ""
var cause_now =  ""
var weapon_now =  ""

const TAP_CARRY_MAX =  20.0
const STUMP_SLACK =  0.02

const TOTAL_ML =  5000.0
const BLADE_CORD =  0.04

const LETHAL_LOSS =  0.42
const TOUGH_DAMAGE =  0.18
const TOUGH_BRAIN =  0.3
const TOUGH_CORD =  0.3
const TOUGH_FLOW =  0.35
const TOUGH_LETHAL =  0.9
const TOUGH_VIGOR =  0.55
const TOUGH_DYING =  Vector2(2.0, 4.0)


const DYING_TIME =  Vector2(10.0, 15.0)


const OVERKILL_K =  1.5
const DYING_MIN =  1.5


const BLEEDOUT_TIME =  Vector2(3.0, 6.0)

const BLAST_INSTANT =  0.85
const BLAST_PARTS =  ["head", "neck", "chestU", "chestL", "waist", "pelvis"]




const ORGAN_DAMAGE =  {
	DollAnatomy.LUNG: 0.107, DollAnatomy.LIVER: 0.107, DollAnatomy.KIDNEY: 0.167, 
	DollAnatomy.STOMACH: 0.1, DollAnatomy.GUT: 0.065, DollAnatomy.SPINE: 0.15, 
	DollAnatomy.EYE: 0.1, DollAnatomy.BONE: 0.03, DollAnatomy.C_SPINE: 0.03, 
}


const ORGAN_BLEED =  {
	DollAnatomy.HEART: 3.0, DollAnatomy.LIVER: 1.5, DollAnatomy.KIDNEY: 1.25, 
}



const BLOOD_VIGOR =  [[0.0, 1.0], [0.15, 0.7], [0.3, 0.45], [LETHAL_LOSS, 0.25]]



const DYING_VIGOR =  [[0.0, 1.0], [0.3, 0.7], [0.75, 0.25], [1.0, 0.05]]

const COMPENSATE =  0.22




const BLEED =  {
	"head": 2.5, "neck": 6.0, "chestU": 1.6, "chestL": 1.6, "waist": 1.4, 
	"pelvis": 1.2, "uarm": 0.9, "farm": 0.7, "hand": 0.4, 
	"thigh": 1.1, "shin": 0.8, "foot": 0.5, 
}


const ARTERIAL =  {
	"neck": 0.92, "thigh": 0.78, "uarm": 0.66, "head": 0.5, 
	"chestU": 0.55, "chestL": 0.42, "pelvis": 0.4, "waist": 0.35, 
}
const ARTERIAL_CHANCE =  {
	"neck": 1.0, "thigh": 0.42, "uarm": 0.35, "head": 0.3, 
	"chestU": 0.32, "chestL": 0.26, "pelvis": 0.24, "waist": 0.22, 
	"farm": 0.18, "shin": 0.2, "hand": 0.1, "foot": 0.1, 
}


const DAMAGE =  {
	"head": 4.5, "neck": 2.2, "chestU": 1.35, "chestL": 1.15, "waist": 1.0, 
	"pelvis": 0.95, "uarm": 0.55, "farm": 0.45, "hand": 0.25, 
	"thigh": 0.7, "shin": 0.5, "foot": 0.3, 
}
const DAMAGE_PER_HIT =  0.25
const GUARD_DAMAGE =  0.7
const GUARD_PARTS =  ["uarmL", "farmL", "handL", "uarmR", "farmR", "handR"]
const BLAST_WHOLE =  0.9
const BLAST_PART =  0.1
const GEN1_HP =  100.0
const BLAST_SHOW =  0.5
static var _blast_k =  -1.0



const DECAY =  0.045
const DECAY_NECK =  0.012
const END_RATE =  0.06




const FLOW_PER_APERTURE =  3.9 * 0.55



const OUT_MAX =  24.0




const MERGE_R =  0.16
const BLUNT_POWER =  0.3
const BLUNT_RATE =  Vector2(0.12, 0.33)
const BLUNT_MERGE =  0.03
const FACE_RATE =  0.07
const FACE_NOSE =  1
const FACE_MOUTH =  2
const NOSE_AT =  Vector3(0.0, -0.035, 0.14)
const MOUTH_AT =  Vector3(0.022, -0.078, 0.14)



const MAX_WOUNDS_PART =  2
const MAX_WOUNDS =  10


const RATE_MAX =  2.4
const EXIT_BLEED =  1.6







const SOAK_ML =  180.0




const DEAD_CLOT =  6.0


const MAP_REST =  95.0
const MMHG =  133.322

const RHO =  1060.0
const COLUMN_PA =  RHO * 9.81


const VENOUS_MMHG =  8.0





const EFFLUX =  0.1
const EFFLUX_ARTERIAL =  0.55


const WELL_SPEED =  0.55


const SPURTS =  Vector2i(1, 3)
const SPURT_DUR =  Vector2(0.22, 0.42)
const SPURT_GAP =  Vector2(0.45, 1.6)
const SPURT_FIRST =  Vector2(0.02, 0.25)

const HEART_PART =  "chestU"
const INTERNAL_CLOT =  0.004
const AMP =  {
	"thigh": [20.0, 150.0, 0.78], "uarm": [12.0, 120.0, 0.66], "farm": [6.0, 60.0, 0.4], 
	"shin": [6.0, 60.0, 0.4], "hand": [3.0, 30.0, 0.2], "foot": [3.0, 30.0, 0.2], 
	"neck": [30.0, 60.0, 0.92], "head": [25.0, 60.0, 0.92], 
}
const AMP_TRUNK =  [24.0, 200.0, 0.55]
const AMP_SPURTS =  Vector2i(4, 8)
const PARTIAL_DECAY =  0.5

var ragdoll: Ragdoll
var controller: RagdollController
var blood_ml =  TOTAL_ML
var life =  1.0
var dead =  false

var dying =  false
var dying_t =  0.0
var dying_len =  0.0

var death_kind =  -1
var credit: Array = []


var spine_cut =  false
var spine_level =  ""

var bone_broken: Dictionary = {}
var part_damage: Dictionary = {}
var organ_damage: Dictionary = {}

var last_track: Array = []

var soaked_ml =  0.0
var internal_ml_s =  0.0

var wounds: Array[Dictionary] = []
var authority =  true
var immortal =  false
var tough =  false
var mod_health =  1.0
var guard =  false
var wound_serial =  0
var gib_ml: Dictionary = {}
var gib_ml0: Dictionary = {}

var _fx: BloodFX




var _want =  PackedFloat32Array()
var _at =  PackedVector3Array()
var _out =  PackedVector3Array()
var _speed =  PackedFloat64Array()
var _body: Array = []
var _wound_dt =  0.0
var driven =  false
static var step_late =  0.1


func _init(doll: Ragdoll, ctrl: RagdollController = null) -> void :
	ragdoll = doll
	controller = ctrl
	name = "Bleeding"



static func of(body: Object) -> DollBleeding:
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return null
	return part.ragdoll.bleeding





static func on_hit(body: Object, pos: Vector3, normal: Vector3, dir: Vector3, power: float, 
		blunt =  false, blade_depth =  -1.0, pierce =  false) -> void :
	var b =  of(body)
	if b == null:
		return
	var part_body =  body as DollPart
	var part =  part_body.part_name
	var d =  dir.normalized()
	var out =  BloodSpray.exit_of(body as CollisionObject3D, pos, d)



	var track: Array = []
	if not blunt:
		var reach =  DollAnatomy.depth_of(power) if blade_depth < 0.0 else blade_depth
		if not out.is_empty():
			reach = minf(reach, float(out[2]))
		var inv =  part_body.global_transform.affine_inverse()
		track = DollAnatomy.along(part, inv * pos, inv.basis * d, reach)
		if blade_depth >= 0.0 and part == "head" and not pierce:
			for i in track.size():
				var tag =  int(track[i][0])
				if tag == DollAnatomy.BONE:
					track = track.slice(0, i + 1)
					break
				if tag == DollAnatomy.BRAIN:
					var skull: Array = track[i].duplicate()
					skull[0] = DollAnatomy.BONE
					track = track.slice(0, i)
					track.append(skull)
					break
		if blade_depth >= 0.0:
			for i in track.size():
				if int(track[i][0]) == DollAnatomy.SPINE and blade_depth - float(track[i][1]) < BLADE_CORD:
					var nick: Array = track[i].duplicate()
					nick[0] = DollAnatomy.BONE
					track[i] = nick
	b.last_track = track
	if b.immortal:
		return
	if b.authority and part_body.ragdoll.limbs != null:
		var kind =  DollLimbs.Kind.BLADE if blade_depth >= 0.0 else (DollLimbs.Kind.BLUNT if blunt else DollLimbs.Kind.BULLET)
		var exit_at: Vector3 = out[0] if not out.is_empty() and BloodSpray.exits(part, power) and blade_depth < 0.0 else Vector3.INF
		part_body.ragdoll.limbs.hit(part, pos, d, power, kind, exit_at, power * FPWeapon.RIFLE_IMPULSE)
	var through =  power * EXIT_BLEED if blade_depth < 0.0 and not out.is_empty() and BloodSpray.exits(part, power) else 0.0
	b.open(part, pos, normal, power, track, true, through)
	var resume =  randi()
	b.hurt(part, power, track)
	seed(resume)


static func on_blunt(body: Object, pos: Vector3, normal: Vector3, lac: float, marks: int) -> void :
	var b =  of(body)
	if b == null or b.immortal or not body is DollPart:
		return
	var part_body =  body as DollPart
	var part =  part_body.part_name
	var bl =  float(BLEED.get(_base(part), 0.8))
	if lac > 0.0:
		b.open(part, pos, normal, BLUNT_POWER, [], false, 0.0, bl * lerpf(BLUNT_RATE.x, BLUNT_RATE.y, minf(lac, 1.0)), 
			BLUNT_MERGE)
	if marks == 0 or part != "head" or part_body.ragdoll == null or part_body.ragdoll.avatar == null:
		return
	var hm =  part_body.ragdoll.avatar.part("head")
	if hm == null:
		return
	var to_body =  DollWounds.drawn_from_body(part_body).affine_inverse() * hm.global_transform
	var front =  (to_body.basis * Vector3.BACK).normalized()
	if marks & FACE_NOSE:
		b.open(part, to_body * NOSE_AT, front, BLUNT_POWER, [], false, 0.0, bl * FACE_RATE, BLUNT_MERGE)
	if marks & FACE_MOUTH:
		b.open(part, to_body * MOUTH_AT, front, BLUNT_POWER, [], false, 0.0, bl * FACE_RATE, BLUNT_MERGE)


static func wet_at(body: Object, pos: Vector3, r: float) -> float:
	var b =  of(body)
	if b == null or not body is DollPart:
		return 0.0
	var part_body =  body as DollPart
	var local =  part_body.global_transform.affine_inverse() * pos
	var best =  0.0
	for w in b.wounds:
		if w.part != part_body.part_name:
			continue
		var d =  (w.local as Vector3).distance_to(local)
		if d < r:
			best = maxf(best, 1.0 - d / r)
	return best



static func on_blast(body: Object, pos: Vector3, normal: Vector3, strength: float, hurts =  true) -> void :
	var b =  of(body)
	if b == null or b.immortal:
		return
	var part =  (body as DollPart).part_name
	var armor =  DollArmor.of(body)
	if armor != null:
		strength *= 1.0 - armor.reduce_for(part)
	b.open(part, pos, normal, strength * 2.0)
	if not hurts or not b.authority:
		return
	if strength >= BLAST_INSTANT and part in BLAST_PARTS and not b.dead:

		b.die(Death.BLAST)
		return
	b.hurt(part, strength * 1.4)







func open(part: String, pos: Vector3, normal: Vector3, power: float, track: Array = [], 
		can_artery =  true, through =  0.0, rate_cap =  -1.0, merge_r =  -1.0) -> void :
	var body =  ragdoll.body(part)
	if body == null or immortal:
		return
	var base =  _base(part)
	var inv =  body.global_transform.affine_inverse()
	var local =  inv * pos

	var organ =  1.0
	for e in track:
		organ = maxf(organ, float(ORGAN_BLEED.get(int(e[0]), 1.0)))
	var holes =  2.0 if through > 0.0 else 1.0
	var cap: float = float(BLEED.get(base, 0.8)) * RATE_MAX * organ * holes
	if rate_cap > 0.0:
		cap = minf(cap, rate_cap)
	var rate: float = float(BLEED.get(base, 0.8)) * (clampf(power, 0.3, 2.0)
		+ (clampf(through, 0.3, 2.0) if through > 0.0 else 0.0)) * organ
	var artery =  1.0 - pow(1.0 - float(ARTERIAL_CHANCE.get(base, 0.15)), holes)


	var near: Dictionary = {}
	var near_d =  INF
	var on_part =  0
	for each in wounds:
		var old: Dictionary = each
		if old.part != part:
			continue
		on_part += 1
		var d: float = (old.local as Vector3).distance_to(local)
		if d < near_d:
			near_d = d
			near = old
	if not near.is_empty() and (near_d <= (MERGE_R if merge_r < 0.0 else merge_r) or on_part >= MAX_WOUNDS_PART
			or wounds.size() >= MAX_WOUNDS):
		if rate_cap > 0.0:
			near.rate = maxf(float(near.rate), minf(maxf(float(near.rate), rate) * 1.2, cap))
		else:
			near.rate = minf(maxf(float(near.rate), rate) * 1.2, cap)




		var n_new =  (inv.basis * normal).normalized()
		if (near.dir as Vector3).dot(n_new) > 0.3:
			near.local = (near.local as Vector3).lerp(local, 0.35)
			near.dir = n_new
		if can_artery and float(near.arterial) <= 0.0 and randf() < artery:
			near.arterial = float(ARTERIAL.get(base, 0.22))
			near.spurts = randi_range(SPURTS.x, SPURTS.y)
			near.spurt_t = randf_range(SPURT_FIRST.x, SPURT_FIRST.y)
		wound_serial += 1
		return
	if wounds.size() >= MAX_WOUNDS:
		return
	var w =  {
		"part": part, 
		"local": local, 
		"dir": (inv.basis * normal).normalized(), 
		"rate": minf(rate, cap), 
		"decay": DECAY_NECK if base == "neck" else DECAY, 
		"arterial": 0.0, 
		"spurts": 0, 
		"spurt_t": 0.0, 
		"spurt_dur": 0.0, 
		"spurting": 0.0, 
		"tap": {}, 
	}
	if can_artery and randf() < artery:
		w.arterial = float(ARTERIAL.get(base, 0.22))
		w.spurts = randi_range(SPURTS.x, SPURTS.y)
		w.spurt_t = randf_range(SPURT_FIRST.x, SPURT_FIRST.y)
	var rng =  RandomNumberGenerator.new()
	rng.seed = randi()
	w.rng = rng
	wounds.append(w)
	wound_serial += 1




func hurt(part: String, power: float, track: Array = []) -> void :
	why = "wound"
	if dead or not authority or immortal or not ragdoll.is_attached(part):
		return
	_hit_organs(track, clampf(power, 0.25, 2.0))


	if DollAnatomy.has(track, DollAnatomy.BRAIN):
		if tough:
			_tough_hit(part, TOUGH_BRAIN)
			return
		die(Death.BRAIN)
		return
	if DollAnatomy.has(track, DollAnatomy.CORD):
		if tough:
			_tough_hit(part, TOUGH_CORD)
			return
		die(Death.CORD)
		return
	var p =  clampf(power, 0.25, 2.0)
	var dmg =  DAMAGE_PER_HIT * float(DAMAGE.get(_base(part), 0.6)) * p
	for e in track:
		dmg += float(ORGAN_DAMAGE.get(int(e[0]), 0.0)) * p
	if DollAnatomy.has(track, DollAnatomy.SPINE):
		if not spine_cut:
			spine_level = part
		spine_cut = true
	if DollAnatomy.has(track, DollAnatomy.BONE) and (part.begins_with("thigh") or part.begins_with("shin")
			or part.begins_with("uarm") or part.begins_with("farm")):
		bone_broken[part] = true
	if guard and part in GUARD_PARTS:
		dmg *= GUARD_DAMAGE
	part_damage[part] = float(part_damage.get(part, 0.0)) + dmg
	took.emit(part, dmg, Hit.WOUND)
	_take(dmg, DollAnatomy.has(track, DollAnatomy.HEART), part)


func pepper(part: String, power: float, count: int) -> void :
	if count <= 0:
		return
	why = "wound"
	if dead or not authority or immortal or not ragdoll.is_attached(part):
		return
	var dmg =  DAMAGE_PER_HIT * float(DAMAGE.get(_base(part), 0.6)) * clampf(power, 0.25, 2.0) * count
	if guard and part in GUARD_PARTS:
		dmg *= GUARD_DAMAGE
	part_damage[part] = float(part_damage.get(part, 0.0)) + dmg
	took.emit(part, dmg, Hit.WOUND)
	_take(dmg, false, part)


func _hit_organs(track: Array, p: float) -> void :
	for e in track:
		if (e as Array).size() < 3:
			continue
		var key =  DollAnatomy.organ_key(int(e[0]), e[2])
		if key != "":
			organ_damage[key] = float(organ_damage.get(key, 0.0)) + p


func organ_health(key: String) -> float:
	return 1.0 - clampf(float(organ_damage.get(key, 0.0)) / float(DollAnatomy.ORGAN_CAP.get(key, 1.0)), 0.0, 1.0)


func bruise(part: String, dmg: float, life_share: float) -> void :
	why = "impact"
	if dmg <= 0.0 or not authority or immortal or not ragdoll.is_attached(part):
		return
	if guard and part in GUARD_PARTS:
		dmg *= GUARD_DAMAGE
	part_damage[part] = float(part_damage.get(part, 0.0)) + dmg
	if not dead:
		took.emit(part, dmg * life_share, Hit.BRUISE)
		_take(dmg * life_share, false, part)


func fracture(part: String) -> void :
	if authority and not immortal:
		var fresh =  not bone_broken.has(part)
		bone_broken[part] = true
		if fresh:
			ModScripts.body_event("fracture", ragdoll, {"part": part})


func trauma(loss: float, internal_ml: float) -> void :
	why = "impact"
	if dead or loss <= 0.0 or not authority or immortal:
		return
	internal_ml_s += internal_ml
	took.emit("", loss, Hit.TRAUMA)
	_take(loss, false)


func brain_injury(dmg: float) -> void :
	why = "wound"
	if not authority or immortal:
		return
	part_damage["head"] = float(part_damage.get("head", 0.0)) + dmg
	if dead:
		return
	if tough:
		_tough_hit("head", TOUGH_BRAIN)
		return
	_take(maxf(life, 0.0) + 0.01, false, "head")


func take_blast(ex: Explosion) -> void :
	why = "blast"
	if dead or not authority or immortal:
		return
	var nearest =  0.0
	var dmg =  0.0
	var norm =  _blast_norm()
	for part in ragdoll.bodies:
		if not ragdoll.is_attached(part):
			continue
		var body: DollPart = ragdoll.bodies[part]
		var at =  ragdoll.part_position(part)
		if ex.injury_at(at) <= 0.0:
			continue
		var f =  ex.injury_at(at, float(ex.cover(body).k))
		if f <= 0.0:
			continue
		nearest = maxf(nearest, f)
		var d =  f * float(DAMAGE.get(_base(part), 0.6)) * BLAST_PART / norm
		part_damage[part] = float(part_damage.get(part, 0.0)) + d
		dmg += d
	if nearest <= 0.0:
		return
	dmg += nearest * BLAST_WHOLE / norm
	took.emit("", dmg, Hit.BLAST)
	_take(dmg, false)


static func _blast_norm() -> float:
	if _blast_k < 0.0:
		var sum =  0.0
		for part in DollRig.MASS:
			sum += float(DAMAGE.get(_base(part), 0.6))
		_blast_k = BLAST_WHOLE + BLAST_PART * sum
	return _blast_k


static func blast_life(ex: Explosion, point: Vector3, k: float) -> float:
	return ex.injury_at(point, k)


func _tough_hit(part: String, share: float) -> void :
	part_damage[part] = float(part_damage.get(part, 0.0)) + share
	took.emit(part, share, Hit.WOUND)
	_take(share / TOUGH_DAMAGE, false, part)


func _lethal() -> float:
	return TOUGH_LETHAL if tough else LETHAL_LOSS


func _take(dmg: float, heart: bool, part =  "") -> void :
	cause_now = ModScripts.cause if ModScripts.cause != "" else why
	weapon_now = ModScripts.cause_weapon if ModScripts.cause != "" else ""
	if authority and AchCredit.by != null and ragdoll != null:
		credit = AchCredit.mark(part, ragdoll.part_position(part if ragdoll.bodies.has(part) else "chestU"))
	if mod_health != 1.0:
		dmg /= maxf(mod_health, 0.01)
	if ModScripts.wants("damage"):
		dmg = ModScripts.damage(self, dmg, part)
		if dmg <= 0.0:
			return
	var before =  life
	_take_now(dmg, heart)
	if life < before and ModScripts.wants("hurt"):
		ModScripts.hurt(self, before - life, part)


func _take_now(dmg: float, heart: bool) -> void :
	if immortal:
		return
	if tough:
		dmg *= TOUGH_DAMAGE
		heart = false
	var was =  life
	life -= dmg
	if dying:

		var left =  dying_len - dying_t
		left /= 1.0 + OVERKILL_K * dmg
		if heart:
			left = minf(left, randf_range(DYING_TIME.x, DYING_TIME.y))
		dying_len = dying_t + left
		return
	if life > 0.0 and not heart:
		return


	var over =  maxf(0.0, - life) if was > 0.0 else dmg
	if tough:
		begin_dying(randf_range(TOUGH_DYING.x, TOUGH_DYING.y))
		return
	begin_dying(randf_range(DYING_TIME.x, DYING_TIME.y) / (1.0 + OVERKILL_K * over))




func begin_dying(seconds: float) -> void :
	if dead or not authority or immortal:
		return
	if quick_death:
		die()
		return
	seconds = maxf(seconds, DYING_MIN)
	if dying:
		dying_len = minf(dying_len, dying_t + seconds)
		return
	dying = true
	dying_t = 0.0
	dying_len = seconds
	if controller != null:
		controller.begin_dying()



func reset() -> void :
	for w in wounds:
		var tap: Dictionary = w.tap
		if not tap.is_empty():
			tap.left = 0.0
	wounds.clear()
	wound_serial += 1
	blood_ml = TOTAL_ML
	life = 1.0
	dead = false
	dying = false
	dying_t = 0.0
	dying_len = 0.0
	death_kind = -1
	spine_cut = false
	spine_level = ""
	bone_broken.clear()
	part_damage.clear()
	organ_damage.clear()
	soaked_ml = 0.0
	internal_ml_s = 0.0
	gib_ml.clear()
	gib_ml0.clear()


func amputate(part: String, local: Vector3, dir: Vector3, level: String, gib =  false, partial =  false) -> void :
	if ragdoll.body(part) == null or immortal:
		return
	var row: Array = AMP.get(level, AMP_TRUNK)
	var rng =  RandomNumberGenerator.new()
	rng.seed = hash([part, level, local])
	if wounds.size() >= MAX_WOUNDS:
		var weakest =  -1
		for i in wounds.size():
			if bool(wounds[i].get("amp", false)):
				continue
			if weakest < 0 or float(wounds[i].rate) < float(wounds[weakest].rate):
				weakest = i
		if weakest < 0:
			return
		_end(wounds[weakest])
		wounds.remove_at(weakest)
	var w =  {
		"part": part, "local": local, "dir": dir.normalized(), 
		"rate": float(row[0]) / FLOW_PER_APERTURE, "decay": (PARTIAL_DECAY if partial else 1.0) / float(row[1]), 
		"arterial": 0.0 if gib else float(row[2]), 
		"spurts": 0 if gib else rng.randi_range(AMP_SPURTS.x, AMP_SPURTS.y), 
		"spurt_t": rng.randf_range(SPURT_FIRST.x, SPURT_FIRST.y), "spurt_dur": 0.0, "spurting": 0.0, 
		"tap": {}, "amp": true, "rng": rng, 
	}
	wounds.append(w)
	wound_serial += 1
	if gib:
		var root =  ragdoll.piece_root(part)
		if not gib_ml.has(root):
			var kg =  0.0
			for p in ragdoll.piece_of(root):
				kg += DollRig.MASS.get(p, 1.0)
			gib_ml0[root] = kg * DollLimbs.BLOOD_PER_KG
			gib_ml[root] = gib_ml0[root]


func bandage() -> bool:
	if not authority or dead:
		return false
	var worst: Dictionary = {}
	for w in wounds:
		if worst.is_empty() or float(w.rate) > float(worst.rate):
			worst = w
	if worst.is_empty():
		return false
	_end(worst)
	wounds.erase(worst)
	wound_serial += 1
	return true


func carry_wounds(part: String, where: Callable) -> void :
	for i in range(wounds.size() - 1, -1, -1):
		var w: Dictionary = wounds[i]
		if w.part != part:
			continue
		var to: Array = where.call(w.local)
		if to.is_empty():
			_end(w)
			wounds.remove_at(i)
			wound_serial += 1
		elif to[0] != part:
			var rel: Transform3D = to[1]
			_end(w)
			w.part = to[0]
			w.local = rel * (w.local as Vector3)
			w.dir = rel.basis * (w.dir as Vector3)
			wound_serial += 1


func drop_wounds(part: String) -> void :
	for i in range(wounds.size() - 1, -1, -1):
		if wounds[i].part == part:
			_end(wounds[i])
			wounds.remove_at(i)
			wound_serial += 1


func trim_wounds(part: String, axis: int, lo: float, hi: float) -> void :
	for i in range(wounds.size() - 1, -1, -1):
		var w: Dictionary = wounds[i]
		if w.part != part:
			continue
		var x: float = (w.local as Vector3)[axis]
		if x < lo - STUMP_SLACK or x > hi + STUMP_SLACK:
			_end(w)
			wounds.remove_at(i)
			wound_serial += 1


func lose_blood(ml: float) -> void :
	if not authority or immortal or ml <= 0.0:
		return
	blood_ml = maxf(0.0, blood_ml - ml)
	if not dead and lost_fraction() >= _lethal():
		begin_dying(randf_range(BLEEDOUT_TIME.x, BLEEDOUT_TIME.y))


func die(kind: int = Death.WOUNDS) -> void :
	if dead or not authority or immortal:
		return
	dead = true
	dying = false
	life = minf(life, 0.0)
	death_kind = kind
	if controller != null:
		controller.kill(kind)
	Achievements.died(self)
	if ModScripts.wants("death"):
		ModScripts.died(self, kind)





func vigor() -> float:
	if dead:
		return 0.0




	var trauma =  lerpf(0.5, 1.0, clampf(life / 0.5, 0.0, 1.0))
	var v =  minf(trauma, _curve(BLOOD_VIGOR, lost_fraction()))
	if tough:
		v = maxf(v, TOUGH_VIGOR)
	if dying:
		v *= _curve(DYING_VIGOR, dying_t / maxf(dying_len, 0.001))
	return v



func dying_share() -> float:
	return clampf(dying_t / maxf(dying_len, 0.001), 0.0, 1.0) if dying else 0.0


static func _curve(points: Array, x: float) -> float:
	var prev: Array = points[0]
	if x <= float(prev[0]):
		return float(prev[1])
	for i in range(1, points.size()):
		var p: Array = points[i]
		if x <= float(p[0]):
			return lerpf(float(prev[1]), float(p[1]), (x - float(prev[0])) / maxf(float(p[0]) - float(prev[0]), 1e-06))
		prev = p
	return float(prev[1])


func lost_fraction() -> float:
	return clampf(1.0 - blood_ml / TOTAL_ML, 0.0, 1.0)





func pressure_k() -> float:
	if dead:
		return 0.0

	var failing =  1.0 - dying_share()
	var loss =  lost_fraction()
	if loss <= COMPENSATE:
		return (1.0 + 0.06 * (loss / COMPENSATE)) * failing
	var f =  clampf((loss - COMPENSATE) / maxf(LETHAL_LOSS - COMPENSATE, 0.001), 0.0, 1.0)
	return maxf(0.0, 1.06 * (1.0 - f * f)) * failing




func map_mmhg() -> float:
	return MAP_REST * pressure_k()


func _physics_process(dt: float) -> void :
	if dying and not dead:
		dying_t += dt
		if dying_t >= dying_len and authority:
			die(Death.BLEEDOUT if lost_fraction() >= LETHAL_LOSS else Death.WOUNDS)
	if authority:
		_bleed_inside(dt)
	if wounds.is_empty():
		_wound_dt = 0.0
		return
	if _fx == null:
		_fx = BloodFX.of(self)
	_wound_dt += dt
	if not driven:
		driven = true
		_fx.add_bleeder(self)
	if _wound_dt > step_late and not _fx._held():
		step_wounds()


func step_wounds() -> void :
	var dt =  _wound_dt
	_wound_dt = 0.0
	if dt <= 0.0 or wounds.is_empty():
		return
	if _fx == null:
		_fx = BloodFX.of(self)
	if _fx._step_core != null and BloodFX.wound_native and GameSettings.blood_on and Waters.bodies.is_empty()\
	and _fx._step_core.wounds(self, ragdoll, dt, DollRig.PARENT, _fx.tick, _fx.time):
		return
	var pump =  map_mmhg() * MMHG



	var top_y =  _column_top() if pump <= 0.0 else 0.0
	var heart_y: float = ragdoll.part_position(HEART_PART).y


	var art_total =  0.0
	var gib_top =  {}
	for each in wounds:
		if ragdoll.is_attached(each.part):
			art_total += float(each.rate) * float(each.arterial)

	var n =  wounds.size()
	var want =  _want
	want.resize(n)
	_at.resize(n)
	_out.resize(n)
	_speed.resize(n)
	_body.resize(n)
	var demand =  0.0
	for i in n:
		var w: Dictionary = wounds[i]
		var body =  ragdoll.body(w.part)
		if body == null:
			want[i] = 0.0
			_body[i] = null
			continue
		var xf =  body.global_transform
		var at: Vector3 = xf * (w.local as Vector3)
		var out: Vector3 = (xf.basis * (w.dir as Vector3)).normalized()
		var root =  "" if ragdoll.is_attached(w.part) else ragdoll.piece_root(w.part)
		var above =  maxf(0.0, (heart_y if pump > 0.0 else top_y) - at.y)
		if root != "":
			if not gib_top.has(root):
				gib_top[root] = _piece_top(root)
			above = maxf(0.0, float(gib_top[root]) - at.y)
		var was_spurting =  float(w.spurting) > 0.0
		var pulse =  _spurt(w, dt, not dead and root == "")
		if not was_spurting and float(w.spurting) > 0.0:
			GoreAudio.spurt(body, at, float(w.arterial))
		var share =  1.0
		if art_total > 0.0001 and root == "":
			share = float(w.rate) * float(w.arterial) / art_total





		var still =  blood_ml / TOTAL_ML
		var drive =  pump
		if root != "":
			drive = 0.0
			still = float(gib_ml.get(root, 0.0)) / maxf(float(gib_ml0.get(root, 1.0)), 1.0)
		var p =  drive + (VENOUS_MMHG * MMHG + COLUMN_PA * above) * still * still


		p *= 1.0 + 0.35 * float(w.arterial) * pulse * share
		var flow =  float(w.rate) * FLOW_PER_APERTURE * sqrt(p / (MAP_REST * MMHG)) * (TOUGH_FLOW if tough else 1.0)
		var eff =  EFFLUX + EFFLUX_ARTERIAL * float(w.arterial) * pulse * share
		var speed =  eff * sqrt(2.0 * p / RHO)
		want[i] = flow
		if root == "":
			demand += flow
		_at[i] = at
		_out[i] = out
		_speed[i] = speed
		_body[i] = body


	var left_k =  blood_ml / TOTAL_ML
	var ceiling: float = OUT_MAX * maxf(pressure_k(), 0.18 * left_k * left_k)
	var scale: float = 1.0 if demand <= ceiling else ceiling / maxf(demand, 0.0001)


	var soak_left =  SOAK_ML / maxf(_fx.size_k, 0.1) - soaked_ml
	for i in range(wounds.size() - 1, -1, -1):
		var w: Dictionary = wounds[i]

		var closing: float = float(w.decay)
		var amp =  bool(w.get("amp", false))
		if dead and not amp:
			closing = maxf(closing, DECAY) * DEAD_CLOT
		w.rate = float(w.rate) * exp( - closing * dt)
		if _body[i] == null or float(w.rate) < END_RATE or blood_ml <= 0.0:
			_end(w)
			wounds.remove_at(i)
			wound_serial += 1
			continue
		var piece =  "" if ragdoll.is_attached(w.part) else ragdoll.piece_root(w.part)
		var flow: float = minf(want[i] * (1.0 if dead and amp else scale), blood_ml / maxf(dt, 0.0001))
		if piece != "":
			flow = minf(want[i], float(gib_ml.get(piece, 0.0)) / maxf(dt, 0.0001))
		w["flow"] = flow
		if flow <= 0.0001:
			_end(w)
			continue
		if piece != "":
			gib_ml[piece] = maxf(0.0, float(gib_ml.get(piece, 0.0)) - flow * dt)
		elif authority:
			blood_ml = maxf(0.0, blood_ml - flow * dt)
		if not dead and authority and piece == "" and lost_fraction() >= _lethal():
			begin_dying(randf_range(BLEEDOUT_TIME.x, BLEEDOUT_TIME.y))
		var at: Vector3 = _at[i]
		var out: Vector3 = _out[i]
		var speed: float = _speed[i]
		var body: Object = _body[i]
		if not GameSettings.blood_on:
			_end(w)
			continue
		if not Waters.bodies.is_empty() and WaterBlood.take(at, flow * dt, out * speed):
			_end(w)
			continue
		if speed > WELL_SPEED:

			_end(w)
			var steps =  maxi(1, roundi(dt * Engine.physics_ticks_per_second))
			var each =  dt / steps
			for j in steps:
				var age =  each * (steps - 1 - j)
				var v =  out * speed + Vector3(0.0, 0.4, 0.0) * randf()
				_fx.fling(at + out * 0.01 + v * age + Vector3(0.0, -0.5 * BloodProps.G * age * age, 0.0), 
					v + Vector3(0.0, - BloodProps.G * age, 0.0), flow * each, body, BloodDrops.SMALL)
		elif soak_left <= 0.0:

			_end(w)
			_fx.shed(at + out * 0.01, flow * dt, body)
		elif _fx.stain_mode():


			_end(w)
			soaked_ml += flow * dt
			soak_left -= flow * dt
			_fx.stains.land(at + out * 0.004, out, flow * dt, body)
		else:


			soaked_ml += flow * dt
			soak_left -= flow * dt
			var tap: Dictionary = w.tap
			if tap.is_empty() or not tap.has("left"):
				tap = _fx.add_tap(at, flow, 1.0, out * 0.15)
				w.tap = tap
			tap.pos = at + out * 0.008
			tap.vel = out * maxf(speed, 0.05) + Vector3(0.0, -0.2, 0.0)
			tap.rate = flow
			tap.left = 1.0


func _spurt_audio(body: Node3D, at: Vector3, arterial: float) -> void :
	GoreAudio.spurt(body, at, arterial)


func _bleed_inside(dt: float) -> void :
	if internal_ml_s <= 0.0:
		return
	internal_ml_s *= exp( - INTERNAL_CLOT * dt)
	if internal_ml_s < END_RATE:
		internal_ml_s = 0.0
		return
	blood_ml = maxf(0.0, blood_ml - internal_ml_s * pressure_k() * dt)
	if not dead and lost_fraction() >= _lethal():
		begin_dying(randf_range(BLEEDOUT_TIME.x, BLEEDOUT_TIME.y))





func _column_top() -> float:
	var top =  - INF
	for part in ragdoll.bodies:
		if not ragdoll.is_attached(part):
			continue
		var p: Node3D = ragdoll.bodies[part]
		if p != null:
			top = maxf(top, p.global_position.y)
	return top if top > - INF else 0.0


func _piece_top(root: String) -> float:
	var top =  - INF
	for part in ragdoll.piece_of(root):
		top = maxf(top, (ragdoll.bodies[part] as Node3D).global_position.y)
	return top if top > - INF else 0.0




func _spurt(w: Dictionary, dt: float, beating: bool) -> float:
	if not beating or int(w.spurts) <= 0 and float(w.spurting) <= 0.0:
		return 0.0
	if float(w.spurting) > 0.0:
		w.spurting = maxf(0.0, float(w.spurting) - dt)
		var k: float = 1.0 - float(w.spurting) / maxf(float(w.spurt_dur), 0.0001)
		return sin(clampf(k, 0.0, 1.0) * PI)
	w.spurt_t = float(w.spurt_t) - dt
	if float(w.spurt_t) > 0.0:
		return 0.0
	w.spurts = int(w.spurts) - 1
	var rng: RandomNumberGenerator = w.get("rng")
	w.spurt_dur = rng.randf_range(SPURT_DUR.x, SPURT_DUR.y) if rng != null else randf_range(SPURT_DUR.x, SPURT_DUR.y)
	w.spurting = float(w.spurt_dur)
	w.spurt_t = rng.randf_range(SPURT_GAP.x, SPURT_GAP.y) if rng != null else randf_range(SPURT_GAP.x, SPURT_GAP.y)
	return 0.0


func follow_taps(dt: float) -> void :
	for w in wounds:
		var tap: Dictionary = w.tap
		if tap.is_empty() or float(tap.get("left", 0.0)) <= 0.0:
			continue
		var body =  ragdoll.body(w.part)
		if body == null:
			continue
		var xf =  body.global_transform
		var out =  (xf.basis * (w.dir as Vector3)).normalized()
		var at =  xf * (w.local as Vector3) + out * 0.008
		var vel: Vector3 = tap.vel
		var rel: Vector3 = vel
		if tap.has("sent") and vel == (tap.sent as Vector3):
			rel = tap.rel
		var carry =  Vector3.ZERO
		if tap.has("was") and dt > 0.0:
			carry = (at - (tap.was as Vector3)) / dt
			if carry.length() > TAP_CARRY_MAX:
				carry = Vector3.ZERO
		tap.was = at
		tap.pos = at
		tap.rel = rel
		tap.vel = rel + carry
		tap.sent = tap.vel


func _exit_tree() -> void :
	for w in wounds:
		_end(w)


func _end(w: Dictionary) -> void :
	var tap: Dictionary = w.tap
	if not tap.is_empty() and tap.has("left"):
		tap.left = 0.0
	w.tap = {}


func write_net(w: NetWriter) -> void :
	var b =  w.buf
	b.put_16(clampi(roundi(life * 4000.0), -32768, 32767))
	b.put_u16(clampi(roundi(blood_ml), 0, 65535))
	b.put_u8((1 if dead else 0) | (2 if dying else 0) | (4 if spine_cut else 0))
	b.put_u16(clampi(roundi(dying_t * 100.0), 0, 65535))
	b.put_u16(clampi(roundi(dying_len * 100.0), 0, 65535))
	b.put_8(clampi(death_kind, -128, 127))
	var names: Array = ragdoll.bodies.keys()
	var n =  names.size()
	b.put_u8(maxi(names.find(spine_level), 0) if spine_level != "" else 0)
	var broken =  0
	if not bone_broken.is_empty():
		for i in n:
			if bone_broken.has(names[i]):
				broken |= 1 << i
	b.put_u32(broken)
	var dmg =  PackedByteArray()
	dmg.resize(n)
	dmg.fill(0)
	if not part_damage.is_empty():
		for i in n:
			dmg[i] = clampi(roundi(float(part_damage.get(names[i], 0.0)) * 100.0), 0, 255)
	b.put_data(dmg)
	if organ_damage.is_empty():
		b.put_u16(0)
		return
	var mask =  0
	var vals =  PackedByteArray()
	for i in DollAnatomy.ORGANS.size():
		var v =  float(organ_damage.get(DollAnatomy.ORGANS[i], 0.0))
		if v > 0.0:
			mask |= 1 << i
			vals.append(clampi(ceili(v * 50.0), 1, 255))
	b.put_u16(mask)
	if not vals.is_empty():
		b.put_data(vals)


func read_net(r: NetReader) -> void :
	var l =  float(r.s16()) / 4000.0
	var ml =  float(r.u16())
	var f =  r.u8()
	var dt =  float(r.u16()) / 100.0
	var dl =  float(r.u16()) / 100.0
	var kind =  r.s8()
	var names: Array = ragdoll.bodies.keys()
	var spine =  r.u8()
	var broken =  r.u32()
	var dmg =  {}
	for part in names:
		var v =  float(r.u8()) / 100.0
		if v > 0.0:
			dmg[part] = v
	var organs =  {}
	var mask =  r.u16()
	for i in DollAnatomy.ORGANS.size():
		if mask & (1 << i):
			organs[DollAnatomy.ORGANS[i]] = float(r.u8()) / 50.0
	if not r.ok:
		return
	var took_dmg =  life - l
	life = l
	blood_ml = ml
	dying = f & 2 != 0
	dying_t = dt
	dying_len = dl
	spine_cut = f & 4 != 0
	spine_level = str(names[spine]) if spine_cut and spine < names.size() else ""
	death_kind = kind
	bone_broken.clear()
	for i in names.size():
		if broken & (1 << i):
			bone_broken[names[i]] = true
	part_damage = dmg
	organ_damage = organs
	if took_dmg > 0.0005:
		took.emit("", took_dmg, Hit.WOUND)
	dead = f & 1 != 0


func write_wounds(w: NetWriter) -> void :
	var names: Array = ragdoll.bodies.keys()
	w.f32(soaked_ml)
	w.u8(wounds.size())
	for each in wounds:
		var wd: Dictionary = each
		w.u8(maxi(names.find(wd.part), 0))
		w.rel(wd.local)
		w.rel(wd.dir)
		w.f32(wd.rate)
		w.f32(wd.decay)
		w.f32(wd.arterial)
		w.u8(clampi(int(wd.spurts), 0, 255))
		w.f32(wd.spurt_t)
		w.f32(wd.spurt_dur)
		w.f32(wd.spurting)
		var rng: RandomNumberGenerator = wd.get("rng")
		var st: int = rng.state if rng != null else 0
		w.u32(st & 4294967295)
		w.u32((st >> 32) & 4294967295)


func read_wounds(r: NetReader) -> void :
	var names: Array = ragdoll.bodies.keys()
	var soaked =  r.f32()
	var n =  r.u8()
	var got: Array[Dictionary] = []
	for i in n:
		var idx =  r.u8()
		var local =  r.rel()
		var out =  r.rel().normalized()
		var rate =  r.f32()
		var decay =  r.f32()
		var arterial =  r.f32()
		var spurts =  r.u8()
		var spurt_t =  r.f32()
		var spurt_dur =  r.f32()
		var spurting =  r.f32()
		var lo =  r.u32()
		var hi =  r.u32()
		var rng =  RandomNumberGenerator.new()
		rng.state = lo | (hi << 32)
		got.append({"part": names[mini(idx, names.size() - 1)], "local": local, "dir": out, "rate": rate, 
			"decay": decay, "arterial": arterial, "spurts": spurts, "spurt_t": spurt_t, 
			"spurt_dur": spurt_dur, "spurting": spurting, "tap": {}, "rng": rng})
	if not r.ok:
		return
	for each in wounds:
		_end(each)
	wounds = got
	soaked_ml = soaked


static func _base(part: String) -> String:
	if part.ends_with("L") or part.ends_with("R"):
		var stem =  part.substr(0, part.length() - 1)
		if BLEED.has(stem):
			return stem
	return part
