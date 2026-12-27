class_name MeleeGuard
extends RefCounted

enum Out{NONE, ARM, BLOCKED, PERFECT, BROKEN}

const CAP_K =  45.0
const CAP_EXP =  0.6
const TWO_HAND_CAP =  1.5
const TWO_HAND_BASE =  20.0
const HURT_CAP =  0.35
const ARM_FIST =  75.0
const ARM_BLUNT =  40.0
const ARM_BLADE =  22.0
const STAB_ARM_COST =  1.4
const COST_EXP =  1.5
const HEAVY_COST =  1.25
const METER_DELAY =  0.45
const METER_REGEN =  0.6
const PERFECT_WINDOW =  0.32
const PERFECT_MAX =  1.2
const PERFECT_COST =  0.25
const THROUGH_MIN =  0.3
const SHAKE_BASE =  0.12
const SHAKE_PER =  0.3
const SHAKE_MAX =  0.6
const LOCK_BASE =  0.7
const LOCK_PER =  0.8
const RECOIL_STOP =  0.14
const RECOIL_LIGHT =  0.12
const PERFECT_SHAKEN =  0.6
const ATTACK_SHAKEN =  0.15
const GRIP_REF =  110.0
const STRAIN_HALF =  1.4
const BLOCK_STRAIN =  1.0
const PERFECT_STRAIN =  0.3
const REBOUND_STRAIN =  0.2
const PERFECT_REBOUND =  0.55
const HAND_STRAIN =  {"hand": 1.5, "farm": 1.0}
const SUPPORT_HIT =  0.6
const SUPPORT_GRIP =  0.6
const ARM_SHARE =  {"hand": 0.45, "farm": 0.4, "uarm": 0.15}
const HP_FLOOR =  0.1
const HP_FULL =  0.8
const FRACTURE_FORE =  0.4
const FRACTURE_UPPER =  0.7
const STAMINA_GRIP =  0.6
const STAMINA_FULL =  0.5
const BLOCK_STAMINA =  Vector2(0.02, 0.05)
const KNOCK_SPEED =  1.5
const KNOCK_PER =  0.012
const KNOCK_UP =  1.2
const FIST_CUT =  Vector2(0.15, 0.4)
const FIST_CUT_REF =  21.0
const FIST_CUT_DEPTH =  0.012
const BEHIND_REACH =  0.5
const BEHIND_NEAR =  0.45
const BEHIND_PARTS =  ["head", "neck", "chestU", "chestL", "waist"]
const GUARD_YAW =  deg_to_rad(55.0)
const LOW_PITCH =  deg_to_rad(-25.0)
const LOW_PARTS =  ["thigh", "shin", "foot"]
const STRIKE_MAT =  {"Fists": "flesh", "BaseballBat": "wood"}
const WOOD_UNTIL =  {"BaseballBat": 1.01, "Sledgehammer": 0.85, "Hatchet": 0.8}

static var blocks =  0
static var perfects =  0
static var disarms =  0
static var throughs =  0

var _meter =  1.0
var _meter_t =  -1000.0
var _strain =  0.0
var _strain_t =  0.0
var lock_until =  -1.0
var shaken_until =  -1.0
var last_block =  -1.0
var last_perfect =  -1.0


static func now() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


static func of(p: Player) -> MeleeGuard:
	return p.melee_guard if p != null else null


static func locked(p: Player) -> bool:
	return p != null and p.melee_guard.lock_until > now()


static func shaken(p: Player) -> bool:
	return p != null and p.melee_guard.shaken_until > now()


func meter() -> float:
	var idle =  now() - _meter_t - METER_DELAY
	return minf(1.0, _meter + maxf(0.0, idle) * METER_REGEN)


func strain() -> float:
	return _strain * pow(0.5, maxf(0.0, now() - _strain_t) / STRAIN_HALF)


func spend(cost: float) -> float:
	var m =  meter()
	_meter = maxf(0.0, m - cost)
	_meter_t = now()
	if cost <= m or cost <= 0.0:
		return 0.0
	return clampf((cost - m) / cost, 0.0, 1.0)


func hold(up: bool) -> void :
	if up:
		_meter = meter()
		_meter_t = now()


func add_strain(s: float) -> void :
	_strain = strain() + maxf(0.0, s)
	_strain_t = now()


func lock_for(secs: float) -> void :
	lock_until = maxf(lock_until, now() + secs)


func shake_for(secs: float) -> void :
	shaken_until = maxf(shaken_until, now() + secs)


func reset() -> void :
	_meter = 1.0
	_meter_t = -1000.0
	_strain = 0.0
	lock_until = -1.0
	shaken_until = -1.0


static func force(a: FPMelee) -> float:
	var f =  float(a._impact().get("impulse", 0.0)) * Bodies.strength(a.player)
	return f * HEAVY_COST if a.clip == FPMelee.HEAVY else f


static func typical_force(a: FPMelee) -> float:
	if a == null or a.def == null:
		return 0.0
	if a.clip != "" and (a.def.sidecar.clips as Dictionary).has(a.clip):
		return force(a)
	var best =  0.0
	for n in a._attacks():
		var c: Dictionary = (a.def.sidecar.clips as Dictionary).get(n, {})
		best = maxf(best, float((c.get("impact", FPMelee.DEFAULT_IMPACT) as Dictionary).get("impulse", 0.0)))
	return best * Bodies.strength(a.player)


static func mass_of(w: FPItem) -> float:
	if w == null or w.def == null:
		return DroppedWeapon.MASS_DEFAULT
	return float(DroppedWeapon.MASS.get(w.def.id, DroppedWeapon.MASS_DEFAULT))


static func two_handed(w: FPItem) -> bool:
	return w != null and w.def != null and not Player.ONE_HAND.has(w.def.id)


static func arm_k(p: Player, side: String) -> float:
	if p == null or p.ragdoll == null:
		return 1.0
	var limbs =  p.ragdoll.limbs
	if limbs != null and not limbs.arm_ok(side):
		return 0.0
	var k =  0.0
	for base in ARM_SHARE:
		var part: String = base + side
		var f =  1.0
		if limbs != null:
			f = clampf((limbs.hp_of(part) / maxf(limbs.hp_max(part), 1.0) - HP_FLOOR) / (HP_FULL - HP_FLOOR), 0.0, 1.0)
		k += float(ARM_SHARE[base]) * f
	var b =  p.bleeding
	if b != null:
		if b.bone_broken.has("hand" + side) or b.bone_broken.has("farm" + side):
			k *= FRACTURE_FORE
		elif b.bone_broken.has("uarm" + side):
			k *= FRACTURE_UPPER
	return k


static func _side(part: String) -> String:
	return part.right(1)


static func trigger_side() -> String:
	return _side(HeldWeapon.hand_part())


static func support_side() -> String:
	return "R" if trigger_side() == "L" else "L"


static func _stamina_k(p: Player) -> float:
	if p == null or p is NpcHands or p.endless():
		return 1.0
	return lerpf(STAMINA_GRIP, 1.0, clampf(p.stamina.air / STAMINA_FULL, 0.0, 1.0))


static func full_grip(w: FPItem) -> float:
	return 1.0 + (SUPPORT_GRIP if two_handed(w) else 0.0)


static func grip(p: Player, w: FPItem) -> float:
	var g =  arm_k(p, trigger_side())
	if two_handed(w):
		g += SUPPORT_GRIP * arm_k(p, support_side())
	return g * _stamina_k(p)


static func capacity(p: Player, w: FPMelee) -> float:
	var c =  CAP_K * pow(maxf(mass_of(w), 0.0), CAP_EXP)
	if two_handed(w) and (p == null or p.support_hand()):
		c = c * TWO_HAND_CAP + TWO_HAND_BASE
	return c * lerpf(HURT_CAP, 1.0, clampf(grip(p, w) / full_grip(w), 0.0, 1.0)) * Bodies.strength(p)


static func cost(f: float, c: float) -> float:
	return pow(f / maxf(c, 1.0), COST_EXP)


static func arm_capacity(p: Player, kind: String) -> float:
	var c =  ARM_FIST if kind == "fist" else (ARM_BLUNT if kind == "blunt" else ARM_BLADE)
	var arms =  (arm_k(p, "L") + arm_k(p, "R")) * 0.5 * _stamina_k(p)
	return c * lerpf(HURT_CAP, 1.0, clampf(arms, 0.0, 1.0)) * Bodies.strength(p)


static func risk(p: Player, mine: FPItem, foe: FPMelee) -> float:
	if p == null or foe == null:
		return 0.0
	var f =  typical_force(foe)
	var c =  capacity(p, mine as FPMelee) if mine is FPMelee and not (mine is FPFists)\
	else arm_capacity(p, foe.melee_kind())
	return cost(f, c) / maxf(of(p).meter(), 0.05)


static func holder_of(part: DollPart) -> Player:
	if part == null or part.ragdoll == null:
		return null
	var owner =  part.ragdoll.get_parent()
	if owner is Player:
		return owner as Player
	if owner is Npc:
		return (owner as Npc).hands
	return null


static func source_angle(victim: Player, attacker: FPMelee) -> float:
	var body =  Shove.body_of(victim)
	var view =  Bodies.view(body)
	var src =  Bodies.chest(Shove.body_of(attacker.player)) - Bodies.chest(body)
	var v2 =  Vector2(view.x, view.z)
	var s2 =  Vector2(src.x, src.z)
	if v2.length() < 0.01 or s2.length() < 0.08:
		return 0.0
	return absf(v2.angle_to(s2))


static func faces(victim: Player, part: DollPart, attacker: FPMelee) -> bool:
	if source_angle(victim, attacker) > GUARD_YAW:
		return false
	if not (DollBleeding._base(part.part_name) in LOW_PARTS):
		return true
	var view =  Bodies.view(Shove.body_of(victim))
	return view.length() > 0.01 and asin(clampf(view.normalized().y, -1.0, 1.0)) <= LOW_PITCH


static func along(vw: FPMelee, at: Vector3) -> float:
	var seg =  vw.guard_segment()
	if seg.is_empty():
		return 1.0
	var ab: Vector3 = seg[1] - seg[0]
	return clampf((at - seg[0]).dot(ab) / maxf(ab.length_squared(), 1e-06), 0.0, 1.0)


static func material_of(w: FPMelee, k =  1.0) -> String:
	var id =  w.def.id if w != null and w.def != null else ""
	if w is FPFists:
		return "flesh"
	if WOOD_UNTIL.has(id):
		return "wood" if k < float(WOOD_UNTIL[id]) else "metal"
	return str(STRIKE_MAT.get(id, "metal"))


static func contact(attacker: FPMelee, vw: FPMelee, k: float) -> String:
	var a =  material_of(attacker)
	var b =  material_of(vw, k)
	if a == "flesh" or b == "flesh":
		return "flesh"
	if a == "wood" or b == "wood":
		return "wood"
	return "metal"


static func resolve(attacker: FPMelee, body: Object, point: Vector3) -> Dictionary:
	var out =  {"out": Out.NONE, "k": 1.0}
	var part =  body as DollPart
	var victim =  holder_of(part)
	if victim == null or attacker.player == null or victim == attacker.player:
		return out
	var dir =  _blow_dir(attacker, point)
	var vw =  victim.weapon
	if vw is FPMelee and not (vw is FPFists) and (vw as FPMelee).blocking():
		if faces(victim, part, attacker):
			var at =  (vw as FPMelee).parry_point(point)
			return _weapon_block(attacker, victim, vw as FPMelee, part, at, dir, along(vw as FPMelee, at))
	if vw is FPFists and (vw as FPFists).blocking() and FPFists.guards(part.part_name):
		return _arm_block(attacker, victim, vw as FPFists, part, point, dir)
	_hand_hit(attacker, victim, part, dir)
	return out


static func _blow_dir(attacker: FPMelee, point: Vector3) -> Vector3:
	var eye =  attacker.player.camera.global_position if attacker.player.camera != null else point + Vector3.BACK
	var d =  point - eye
	return d.normalized() if d.length() > 0.01 else - attacker.player.global_basis.z


static func _weapon_block(attacker: FPMelee, victim: Player, vw: FPMelee, part: DollPart, point: Vector3, 
		dir: Vector3, along =  1.0) -> Dictionary:
	var f =  force(attacker)
	var c =  capacity(victim, vw)
	var spent =  cost(f, c)
	var g =  of(victim)
	var perfect =  vw.perfect_window() and spent <= PERFECT_MAX
	if perfect:
		spent *= PERFECT_COST
	var over =  g.spend(spent)
	_tire(victim, spent)
	var broke =  over > 0.0
	var mine =  attacker.player
	var at =  point
	var mat =  contact(attacker, vw, along)
	if attacker is FPFists and vw.melee_kind() == "melee":
		_cut_fist(attacker as FPFists, vw, at, dir, f)
	if broke:
		FPMelee.breaks += 1
		var lock =  LOCK_BASE + LOCK_PER * over
		vw.guard_break(lock)
		g.lock_for(lock)
		g.shake_for(lock)
		NetItems.parried(victim, Out.BROKEN, lock, lock)
		attacker._clashed(at, mat)
		g.add_strain(f / GRIP_REF * (1.0 + over))
		test_grip(victim, vw, dir, f)
		throughs += 1
		return {"out": Out.BROKEN, "k": maxf(THROUGH_MIN, over)}
	FPMelee.parries += 1
	blocks += 1
	g.last_block = now()
	if perfect:
		g.last_perfect = g.last_block
	var stun =  0.0 if perfect else minf(SHAKE_MAX, SHAKE_BASE + SHAKE_PER * spent)
	vw.parry_hit(perfect)
	g.shake_for(stun)
	NetItems.parried(victim, Out.PERFECT if perfect else Out.BLOCKED, 0.0, stun)
	g.add_strain(f / GRIP_REF * (PERFECT_STRAIN if perfect else BLOCK_STRAIN))
	var stop =  RECOIL_STOP + RECOIL_LIGHT * clampf(c / maxf(f, 1.0) - 1.0, 0.0, 2.0)
	if perfect:
		perfects += 1
	attacker._parried(at, part, stop, PERFECT_SHAKEN if perfect else ATTACK_SHAKEN, perfect, mat)
	of(mine).add_strain(minf(f, c) / GRIP_REF * (PERFECT_REBOUND if perfect else REBOUND_STRAIN))
	test_grip(victim, vw, dir, f)
	test_grip(mine, attacker, - dir, minf(f, c))
	return {"out": Out.PERFECT if perfect else Out.BLOCKED, "k": 0.0}


static func _arm_block(attacker: FPMelee, victim: Player, fists: FPFists, part: DollPart, point: Vector3, 
		dir: Vector3) -> Dictionary:
	var kind =  attacker.melee_kind()
	var blade =  kind == "melee"
	var f =  force(attacker)
	var spent =  cost(f, arm_capacity(victim, "blade" if blade else kind))
	if blade and attacker.stabbing():
		spent *= STAB_ARM_COST
	var g =  of(victim)
	var over =  g.spend(spent)
	_tire(victim, spent)
	fists.guard_hit(part.part_name)
	var lock =  0.0
	var stun =  minf(SHAKE_MAX, SHAKE_BASE + SHAKE_PER * spent)
	var through =  0.0
	if over > 0.0:
		lock = LOCK_BASE + LOCK_PER * over
		stun = lock
		through = maxf(THROUGH_MIN, over)
		g.lock_for(lock)
		fists.guard_broken()
	g.shake_for(stun)
	if over <= 0.0:
		g.last_block = now()
	NetItems.guarded(victim, part.part_name, lock, stun)
	var out =  {"out": Out.ARM, "k": 1.0, "soft": kind == "fist", "bleeding": part.ragdoll.bleeding}
	if through > 0.0:
		var behind =  _behind(attacker, part, point, dir)
		if not behind.is_empty():
			throughs += 1
			out["behind"] = behind[0]
			out["behind_at"] = behind[1]
			out["behind_n"] = behind[2]
			out["behind_k"] = through
	return out


static func _cut_fist(fists: FPFists, blade: FPMelee, at: Vector3, dir: Vector3, f: float) -> void :
	var p =  fists.player
	if p == null or p.ragdoll == null:
		return
	var part =  support_side() if fists._hit_hand == 1 else trigger_side()
	var hand =  p.ragdoll.body("hand" + part)
	if hand == null or not p.ragdoll.is_attached("hand" + part):
		return
	var pos =  hand.global_position + (at - hand.global_position).limit_length(0.04)
	var power =  clampf(FIST_CUT.y * f / FIST_CUT_REF, FIST_CUT.x, FIST_CUT.y)
	WeaponFX.of(blade).land_hit(0, hand, pos, dir, - dir, "flesh", power, randi() | 1, 0.0, false, FIST_CUT_DEPTH, 
		false, false, true)


static func _hand_hit(attacker: FPMelee, victim: Player, part: DollPart, dir: Vector3) -> void :
	var w =  victim.weapon
	if part == null or not Inventory.droppable(w) or not w.in_hand():
		return
	var base =  DollBleeding._base(part.part_name)
	if not HAND_STRAIN.has(base):
		return
	var k =  float(HAND_STRAIN[base])
	if _side(part.part_name) != trigger_side():
		if not two_handed(w):
			return
		k *= SUPPORT_HIT
	var f =  force(attacker)
	of(victim).add_strain(f / GRIP_REF * k)
	test_grip(victim, w, dir, f)


static func _tire(p: Player, cost: float) -> void :
	if p is NpcHands or p.endless():
		return
	p.stamina.spend(BLOCK_STAMINA.x + BLOCK_STAMINA.y * minf(cost, 2.0))


static func _behind(attacker: FPMelee, part: DollPart, point: Vector3, dir: Vector3) -> Array:
	var rd =  part.ragdoll
	var skip: Array[RID] = attacker.player.self_rids()
	for p in FPFists.ARM_PARTS:
		var b =  rd.body(p)
		if b != null:
			skip.append(b.get_rid())
	var q =  PhysicsRayQueryParameters3D.create(point - dir * 0.05, point + dir * BEHIND_REACH)
	q.exclude = skip
	var hit =  part.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and hit.collider is DollPart and (hit.collider as DollPart).ragdoll == rd:
		return [hit.collider, hit.position, hit.normal]
	var best: DollPart = null
	var best_d =  BEHIND_NEAR
	for p in BEHIND_PARTS:
		var b =  rd.body(p)
		if b == null or not rd.is_attached(p):
			continue
		var d =  b.global_position.distance_to(point)
		if d < best_d:
			best_d = d
			best = b
	if best == null:
		return []
	return [best, best.global_position - dir * 0.08, - dir]


static func test_grip(p: Player, w: FPItem, dir: Vector3, f: float) -> bool:
	if FpsRules.on or p == null or w == null or not is_instance_valid(w) or p.hand_hold == null:
		return false
	if w != p.weapon or not Inventory.droppable(w) or not w.in_hand() or not p.hand_hold._authority():
		return false
	var g =  of(p)
	if g.strain() <= grip(p, w):
		return false
	g._strain = 0.0
	disarms += 1
	var push =  dir.normalized() * (KNOCK_SPEED + f * KNOCK_PER) + Vector3.UP * KNOCK_UP
	var dropped =  p.hand_hold.let_go(w, push)
	var h =  p as NpcHands
	if h != null and dropped != null and is_instance_valid(h.npc) and h.npc.brain != null:
		h.npc.brain.combat.melee.disarmed()
	return true
