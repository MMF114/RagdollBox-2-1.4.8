class_name Bodies
extends RefCounted

const NOISE_STILL =  0.3
const NOISE_CRAWL =  0.5
const NOISE_CROUCH =  0.6
const NOISE_STEP =  1.1
const NOISE_RUN =  1.9
const NOISE_RUN_FROM =  5.2
const NOISE_CAR =  15.0


static func profile_of(n: Node) -> NpcProfile:
	var npc =  n as Npc
	return npc.profile if npc != null else null


static func strength(n: Node) -> float:
	if n is NpcHands:
		n = (n as NpcHands).npc
	var npc =  n as Npc
	if npc == null or npc.pilot != null or npc.profile == null:
		return 1.0
	return npc.profile.strength


static func zombie(n: Node) -> bool:
	if n is Player:
		return (n as Player).zombie
	var p =  profile_of(n)
	return p != null and p.zombie


static func driven(n: Node) -> bool:
	var npc =  n as Npc
	return npc != null and npc.pilot != null


static func feet(n: Node3D) -> Vector3:
	var base =  n.global_position
	if n is Player:
		base = (n as Player).global_position - Vector3(0.0, Player.FOOT_DROP, 0.0)
	var rd =  ragdoll_of(n)
	if rd != null and (rd.is_any_dynamic() or n is Player and getting_up(n)) and rd.bodies.has("pelvis"):
		var p =  rd.part_position("pelvis")
		return Vector3(p.x, minf(base.y, p.y), p.z)
	return base


static func eye(n: Node3D) -> Vector3:
	if n is Player:
		return (n as Player).camera.global_position
	var td =  n as TrainingDummy
	if td != null and td.avatar != null:
		return td.avatar.eye_position()
	return n.global_position + Vector3.UP * 1.6


static func head(n: Node3D) -> Vector3:
	var rd =  ragdoll_of(n)
	if rd != null and rd.bodies.has("head"):
		return rd.part_position("head")
	return feet(n) + Vector3.UP * 1.6


static func chest(n: Node3D) -> Vector3:
	var rd =  ragdoll_of(n)
	if rd != null and rd.bodies.has("chestL"):
		return rd.part_position("chestL")
	return feet(n) + Vector3.UP * 1.25


static func mark(n: Node3D) -> Vector3:
	if car_of(n) != null:
		return head(n) + Vector3.DOWN * 0.05
	return chest(n)


static func view(n: Node3D) -> Vector3:
	if n is Player:
		var p =  n as Player
		return - Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)).z
	if n is Npc:
		var npc =  n as Npc
		if npc.hands != null and npc.hands.held() != null:
			return - npc.hands.camera.global_basis.z
		var f =  npc.facing()
		return Vector3(f.x, 0.0, f.y)
	return - n.global_basis.z


static func velocity(n: Node3D) -> Vector3:
	var car =  car_of(n)
	if car != null:
		return car.linear_velocity
	if n is Player:
		return (n as Player).velocity
	if n is Npc:
		return (n as Npc).velocity
	return Vector3.ZERO


static func crouched(n: Node) -> bool:
	if n is Player:
		return (n as Player).crouching
	var npc =  n as Npc
	if npc == null:
		return false
	if npc.pilot != null:
		return npc.pilot.crouch
	return npc.posture == Npc.Posture.CROUCH or npc.posture == Npc.Posture.HIDE or npc.posture == Npc.Posture.SQUAT


static func noise(n: Node3D) -> float:
	if n == null or not is_instance_valid(n) or dead(n):
		return 0.0
	if car_of(n) != null:
		return NOISE_CAR
	if n is Player and (n as Player).flying:
		return 0.0
	var v =  velocity(n)
	var speed =  Vector2(v.x, v.z).length()
	if speed < NOISE_STILL:
		return 0.0
	if lying(n):
		return speed * NOISE_CRAWL
	if crouched(n):
		return speed * NOISE_CROUCH
	return speed * (NOISE_RUN if speed > NOISE_RUN_FROM else NOISE_STEP)


static func ragdoll_of(n: Node) -> Ragdoll:
	if n is Player:
		return (n as Player).ragdoll
	if n is TrainingDummy:
		return (n as TrainingDummy).ragdoll
	return null


static func rids(n: Node) -> Array[RID]:
	if n is Player:
		return (n as Player).self_rids()
	var rd =  ragdoll_of(n)
	if rd != null:
		return rd.rids()
	var none: Array[RID] = []
	return none


static func sight_skip(n: Node) -> Array[RID]:
	var out =  rids(n).duplicate()
	var car =  car_of(n)
	if car != null:
		out.append_array(NetCombat._car_rids(car))
	return out


static func car_of(n: Node) -> Vehicle:
	var p =  n as Player
	if p == null or p.seat == null or not p.seat.alive() or not is_instance_valid(p.seat.car):
		return null
	return p.seat.car


static func lying(n: Node) -> bool:
	if n is Player:
		return (n as Player).prone != Player.Prone.NONE
	if n is Npc:
		return (n as Npc).is_prone()
	return false


static func dead(n: Node) -> bool:
	if not is_instance_valid(n):
		return true
	if n is Player:
		return (n as Player).is_dead()
	var td =  n as TrainingDummy
	return td == null or td.bleeding == null or td.bleeding.dead


static func dying(n: Node) -> bool:
	if dead(n):
		return true
	var rd =  ragdoll_of(n)
	return rd != null and rd.bleeding != null and rd.bleeding.dying


static func getting_up(n: Node) -> bool:
	var c: RagdollController = null
	if n is Player:
		c = (n as Player).ragdoll_ctrl
	elif n is TrainingDummy:
		c = (n as TrainingDummy).controller
	return c != null and c.state == RagdollController.State.GETUP and not dead(n)


static func down(n: Node) -> bool:
	if dead(n):
		return true
	if n is Player:
		return (n as Player).is_down()
	if n is Npc:
		return not (n as Npc).is_walking() and not (n as Npc).is_prone()
	if n is TrainingDummy:
		return (n as TrainingDummy).is_down()
	return true


static func helpless(n: Node) -> bool:
	if dead(n):
		return true
	var rd =  ragdoll_of(n)
	var td =  n as TrainingDummy
	var p =  n as Player
	var ctrl: RagdollController = td.controller if td != null else (p.ragdoll_ctrl if p != null else null)
	if ctrl != null and (ctrl.unconscious() or ctrl.dead):
		return true
	return rd != null and rd.bleeding != null and rd.bleeding.dying


static func surrendered(n: Node) -> bool:
	var npc =  n as Npc
	return npc != null and npc.mode() == NpcBrain.Mode.SURRENDER


static func held(n: Node) -> FPItem:
	if n is NpcHands:
		return (n as NpcHands).held()
	if n is Player:
		var p =  n as Player
		return p.weapon if p.weapon != null and p.weapon.equipped else null
	var npc =  n as Npc
	if npc != null and npc.hands != null:
		return npc.hands.held()
	return null


static func gore_load(n: Node) -> DollPart:
	var p =  n as Player
	if p == null:
		return null
	var part =  p.haul.held_part()
	if part != null and is_instance_valid(part.ragdoll):
		var rd =  part.ragdoll
		if rd.piece_root(part.part_name) != "pelvis" or (rd.bleeding != null and rd.bleeding.dead):
			return part
	var crd =  p.carry_ctrl.target() if p.carry_ctrl.active() else null
	if crd != null and crd.bleeding != null and crd.bleeding.dead:
		return crd.body("pelvis")
	return null


static func carried(n: Node) -> Array[FPItem]:
	if n is Player:
		return (n as Player).weapons
	var npc =  n as Npc
	if npc != null and npc.hands != null:
		return npc.hands.weapons
	var none: Array[FPItem] = []
	return none


static func shown(n: Node) -> Array[FPItem]:
	var out: Array[FPItem] = []
	var drawn =  held(n)
	for w in carried(n):
		if not is_instance_valid(w) or w.def == null:
			continue
		if w == drawn or mount_of(w) != "":
			out.append(w)
	return out


static func mount_of(w: FPItem) -> String:
	var mount: WeaponCarry = null
	if w is FPWeapon:
		mount = (w as FPWeapon).carry
	elif w is FPMelee:
		mount = (w as FPMelee).carry
	if mount == null:
		return ""
	return "waist" if mount.part == "pelvis" else "back"


static func armed_drawn(n: Node) -> bool:
	var w =  held(n)
	return w != null and w.def != null and NpcSquads.kind_of(w.def.id) != "unarmed"


static func vigor(n: Node) -> float:
	if n is Player:
		var p =  n as Player
		return clampf(p.ragdoll_ctrl.vigor if p.ragdoll_ctrl != null else 1.0, 0.0, 1.0)
	var td =  n as TrainingDummy
	if td != null and td.controller != null:
		return clampf(td.controller.vigor, 0.0, 1.0)
	return 1.0


static func is_doll(n: Node) -> bool:
	return n is TrainingDummy and not (n is Npc)
