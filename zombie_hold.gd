class_name ZombieHold
extends Node

enum Kind{NONE, STAND, DOWN}

const NODE_NAME =  "ZombieHold"
const GRAB_CLIPS =  ["z_lunge", "z_grab_bite"]
const STAND_GAP =  0.55
const HOLD_NEAR =  0.6
const HOLD_FAR =  1.3
const STAND_PULL =  2.0
const STAND_BREAK =  1.4
const PIN_FORCE =  1400.0
const PIN_PRESS =  0.03
const PIN_BREAK =  1.5
const PIN_PARTS =  ["chestL", "chestR", "pelvis"]
const STEP_STAND =  0.085
const STEP_DOWN =  0.06
const DECAY =  0.15
const MIN_STRENGTH =  0.15
const CROWD =  0.5
const CROWD_R =  1.3
const NPC_RATE =  Vector2(3.0, 7.0)
const REGRAB =  4.0
const SHOVE =  0.6
const SHOVE_IMPULSE =  30.0
const ARMS =  [["uarmL", "farmL", "handL"], ["uarmR", "farmR", "handR"]]


class Hold:
	var zombie: Npc
	var victim: Node3D
	var kind =  Kind.STAND
	var progress =  0.0
	var grip: DollGrip
	var anchor =  Vector3.ZERO
	var z_from =  Vector3.ZERO
	var t =  0.0
	var npc_t =  0.0
	var presses =  0


static var current: ZombieHold
static var grabs =  0
static var pins =  0
static var escapes =  0
static var last_end =  ""

var _by_victim =  {}
var _by_zombie =  {}
var _regrab =  {}


static func ensure(from: Node) -> ZombieHold:
	if is_instance_valid(current):
		return current
	if from == null or not from.is_inside_tree():
		return null
	var scene =  from.get_tree().current_scene
	if scene == null:
		scene = from.get_tree().root
	var n =  ZombieHold.new()
	n.name = NODE_NAME
	scene.add_child(n)
	current = n
	return n


static func of(victim: Node) -> Hold:
	if not is_instance_valid(current) or victim == null:
		return null
	return current._by_victim.get(victim.get_instance_id()) as Hold


static func by(z: Node) -> Hold:
	if not is_instance_valid(current) or z == null:
		return null
	return current._by_zombie.get(z.get_instance_id()) as Hold


static func kind_of(victim: Node) -> int:
	var h =  of(victim)
	return h.kind if h != null else Kind.NONE


static func held(victim: Node) -> bool:
	return of(victim) != null


static func grab(z: Npc, victim: Node3D) -> bool:
	if FpsRules.on or not _can_take(z, victim):
		return false
	if Bodies.down(victim) or Bodies.lying(victim) or Bodies.car_of(victim) != null:
		return false
	var me =  ensure(z)
	if me == null:
		return false
	var h =  Hold.new()
	h.zombie = z
	h.victim = victim
	h.kind = Kind.STAND
	me._add(h)
	grabs += 1
	ZombieGrapple.start(z, victim)
	return true


static func pin(z: Npc, victim: Node3D) -> bool:
	if not _can_take(z, victim):
		return false
	var rd =  Bodies.ragdoll_of(victim)
	if rd == null or rd.grip_part != "":
		return false
	var me =  ensure(z)
	if me == null:
		return false
	var part =  _pin_part(z, rd)
	if part == "":
		return false
	var p =  victim as Player
	if p != null and not p.is_down() and p.ragdoll_ctrl != null:
		p.ragdoll_ctrl.knock_down()
	var body =  rd.bodies[part] as DollPart
	var grip =  DollGrip.new(body, body.global_position)
	grip.force = PIN_FORCE
	grip.slips = false
	var h =  Hold.new()
	h.zombie = z
	h.victim = victim
	h.kind = Kind.DOWN
	h.grip = grip
	h.anchor = body.global_position + Vector3.DOWN * PIN_PRESS
	h.z_from = z.global_position
	me.add_child(grip)
	me._add(h)
	pins += 1
	return true


static func press(victim: Node) -> void :
	var h =  of(victim)
	if h == null or not Net.authority():
		return
	h.presses += 1
	var step =  STEP_STAND if h.kind == Kind.STAND else STEP_DOWN
	h.progress += step * strength(h)
	if h.kind == Kind.STAND:
		ZombieGrapple.press(victim as Node3D, minf(h.progress, 1.0))
	if h.progress >= 1.0:
		current._end(h, true)


static func release(victim: Node, escaped =  false) -> void :
	var h =  of(victim)
	if h != null:
		current._end(h, escaped)


static func release_zombie(z: Node) -> void :
	var h =  by(z)
	if h != null:
		current._end(h, false)


static func strength(h: Hold) -> float:
	var v =  h.victim
	var rd =  Bodies.ragdoll_of(v)
	var arms =  0.0
	for side in ARMS:
		var k =  1.0
		for part in side:
			if rd == null:
				break
			if not rd.is_attached(part) or rd.gone_parts.has(part):
				k = 0.0
				break
			if rd.bleeding != null and rd.bleeding.bone_broken.has(part):
				k = minf(k, 0.5)
		arms += k * 0.5
	var stam =  Bodies.vigor(v)
	if v is Player and (v as Player).stamina != null:
		stam = minf(stam, (v as Player).stamina.air)
	var crowd =  0
	for n in Npc.all:
		if n == h.zombie or not is_instance_valid(n) or not Bodies.zombie(n) or Bodies.dead(n):
			continue
		if n.brain != null and n.brain.combat.target == v and n.global_position.distance_to(Bodies.feet(v)) <= CROWD_R:
			crowd += 1
	return maxf(MIN_STRENGTH, arms * (0.6 + 0.4 * stam) / (1.0 + CROWD * crowd))


static func _can_take(z: Npc, victim: Node3D) -> bool:
	if z == null or victim == null or not is_instance_valid(z) or not is_instance_valid(victim) or not Net.authority():
		return false
	if not Bodies.zombie(z) or Bodies.zombie(victim) or Bodies.dead(victim) or Bodies.dead(z):
		return false
	if not (victim is Player or victim is TrainingDummy) or Cheats.is_ignored(victim):
		return false
	if of(victim) != null or by(z) != null:
		return false
	if is_instance_valid(current):
		var k =  "%d:%d" % [z.get_instance_id(), victim.get_instance_id()]
		if Time.get_ticks_msec() / 1000.0 < float(current._regrab.get(k, - INF)):
			return false
	return true


static func _pin_part(z: Npc, rd: Ragdoll) -> String:
	var hands =  z.avatar.eye_position() + Vector3.DOWN * 0.35
	var best =  ""
	var best_d =  INF
	for part in PIN_PARTS:
		if not rd.bodies.has(part) or not rd.is_attached(part) or rd.free_parts.has(part):
			continue
		var d =  rd.part_position(part).distance_to(hands)
		if d < best_d:
			best_d = d
			best = part
	return best


func _enter_tree() -> void :
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


func _add(h: Hold) -> void :
	_by_victim[h.victim.get_instance_id()] = h
	_by_zombie[h.zombie.get_instance_id()] = h
	var p =  h.victim as Player
	if p != null:
		p.zhold = h.kind
		p.zhold_by = h.zombie
		p.zhold_k = 0.0
	var n =  h.victim as Npc
	if n != null and n.brain != null:
		n.brain.grabbed_by(h.zombie)


func _end(h: Hold, escaped: bool) -> void :
	if not is_instance_valid(h.victim) or not is_instance_valid(h.zombie):
		_forget(h)
		return
	_forget(h)
	if h.grip != null and is_instance_valid(h.grip):
		h.grip.let_go()
		h.grip.queue_free()
	if h.kind == Kind.STAND:
		if escaped:
			ZombieGrapple.escape(h.zombie, h.victim)
		else:
			ZombieGrapple.stop(h.zombie, h.victim)
	if not escaped:
		return
	escapes += 1
	_regrab["%d:%d" % [h.zombie.get_instance_id(), h.victim.get_instance_id()]] = Time.get_ticks_msec() / 1000.0 + REGRAB
	var shoved =  h.kind == Kind.STAND and ZombieGrapple.of(h.victim) != null
	var away =  h.zombie.global_position - Bodies.feet(h.victim)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else - h.zombie.global_basis.z
	var chest =  h.zombie.ragdoll.body("chestL") as DollPart
	if chest != null and h.kind == Kind.STAND and not shoved:
		FPMelee.blow(chest, chest.global_position, away, SHOVE_IMPULSE)
	if not shoved:
		h.zombie.velocity += away * SHOVE
	if h.zombie.brain != null and h.zombie.brain.combat.melee != null:
		h.zombie.brain.combat.melee.hurt()


func _forget(h: Hold) -> void :
	if h.victim != null and is_instance_valid(h.victim):
		_by_victim.erase(h.victim.get_instance_id())
		var p =  h.victim as Player
		if p != null:
			p.zhold = Kind.NONE
			p.zhold_by = null
			p.zhold_k = 0.0
	if h.zombie != null and is_instance_valid(h.zombie):
		_by_zombie.erase(h.zombie.get_instance_id())
	else:
		for id in _by_zombie.keys():
			if _by_zombie[id] == h:
				_by_zombie.erase(id)


func _physics_process(dt: float) -> void :
	if not Net.authority():
		return
	for h in _by_victim.values():
		_tick(h as Hold, dt)


func _tick(h: Hold, dt: float) -> void :
	if not _valid(h):
		_end(h, false)
		return
	h.t += dt
	h.progress = maxf(0.0, h.progress - DECAY * dt)
	var p =  h.victim as Player
	var driven =  h.victim is Npc and (h.victim as Npc).pilot != null
	if p != null or driven:
		if p != null:
			p.zhold_k = h.progress
		else:
			var pilot =  (h.victim as Npc).pilot
			if pilot.jump_t > 0.0:
				pilot.jump_t = 0.0
				press(h.victim)
				if of(h.victim) != h:
					return
	else:
		h.npc_t -= dt
		if h.npc_t <= 0.0:
			var brave =  0.5
			var prof =  Bodies.profile_of(h.victim)
			if prof != null:
				brave = prof.bravery
			h.npc_t = 1.0 / randf_range(NPC_RATE.x, NPC_RATE.y) / lerpf(0.8, 1.2, brave)
			press(h.victim)
			if of(h.victim) != h:
				return
	if h.kind == Kind.DOWN and h.grip != null and is_instance_valid(h.grip):
		var shift =  h.zombie.global_position - h.z_from
		shift.y = 0.0
		var goal =  h.anchor + shift
		if not h.grip.drive(goal, h.zombie.velocity, dt):
			_end(h, false)


func _valid(h: Hold) -> bool:
	last_end = _why(h)
	return last_end == ""


func _why(h: Hold) -> String:
	if not is_instance_valid(h.zombie) or not is_instance_valid(h.victim):
		return "gone"
	if Bodies.dead(h.zombie) or Bodies.dead(h.victim):
		return "dead"
	if not h.zombie.is_walking():
		return "zombie down"
	if h.zombie.brain == null or h.zombie.brain.combat.target != h.victim:
		return "target"
	var d =  h.zombie.global_position.distance_to(Bodies.feet(h.victim))
	if h.kind == Kind.STAND:
		if Bodies.down(h.victim) or Bodies.lying(h.victim):
			return "victim down"
		if Bodies.car_of(h.victim) != null:
			return "car"
		return "" if d <= STAND_BREAK else "far %.2f" % d
	if h.grip == null or not is_instance_valid(h.grip) or not h.grip.is_held():
		return "grip"
	if h.zombie.posture != Npc.Posture.SQUAT and h.t > 1.5:
		return "stood"
	return "" if h.grip.grip_point().distance_to(h.zombie.global_position) <= PIN_BREAK else "pin far"


static func pull(victim: Node3D) -> Vector3:
	var h =  of(victim)
	if h == null or h.kind != Kind.STAND or not is_instance_valid(h.zombie):
		return Vector3.ZERO
	return pull_toward(Bodies.feet(victim), h.zombie.global_position, ZombieGrapple.of(victim) != null)


static func pull_toward(me: Vector3, z: Vector3, band =  false) -> Vector3:
	var to =  z - me
	to.y = 0.0
	var d =  to.length()
	if d < 0.01:
		return Vector3.ZERO
	if band:
		if d > HOLD_FAR:
			return to / d * clampf((d - HOLD_FAR) * 4.0, 0.0, STAND_PULL)
		if d < HOLD_NEAR:
			return to / d * clampf((d - HOLD_NEAR) * 4.0, - STAND_PULL, 0.0)
		return Vector3.ZERO
	return to / d * clampf((d - STAND_GAP) * 4.0, - STAND_PULL, STAND_PULL)


static func write_ack(w: NetWriter, p: Player) -> void :
	w.u8(p.zhold | (clampi(roundi(p.zhold_k * 63.0), 0, 63) << 2))
	w.u16(Net.entity_of(p.zhold_by) if p.zhold != Kind.NONE and is_instance_valid(p.zhold_by) else 0)


static func read_ack(r: NetReader, p: Player) -> void :
	var b =  r.u8()
	var id =  r.u16()
	if not r.ok or p == null:
		return
	p.zhold = b & 3
	p.zhold_k = float(b >> 2) / 63.0
	var e: NetEntity = Net.entities.get(id) if id != 0 else null
	p.zhold_by = e.node as Node3D if e != null and is_instance_valid(e.node) else null
	if p.zhold_by == null:
		p.zhold = Kind.NONE
