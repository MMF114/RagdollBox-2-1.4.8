class_name NpcEvents
extends RefCounted

static var strikes =  0


static func who(n: Node3D) -> Node3D:
	if n is NpcHands:
		return (n as NpcHands).npc
	return n


static func gunshot(shooter: Node3D, muzzle: Vector3, dir: Vector3, hit: Dictionary, pellet =  0, pellets =  1) -> void :
	if not hit.is_empty():
		ModScripts.blame(hit.get("collider") as Object, shooter)
		PropTurret.attacked(hit.get("collider") as Object, shooter)
		PropMaw.attacked(hit.get("collider") as Object, shooter)
	if shooter is Player and not ModArms.hooks.is_empty() and not ModApiExt.shooting:
		ModArms.shot((shooter as Player).weapon, muzzle, dir, hit, pellet, pellets)
	if ModScripts.wants("fire"):
		var p =  shooter as Player
		var wid =  ModScripts.cause_weapon if ModScripts.cause_weapon != "" else (p.weapon.def.id if p != null and p.weapon != null and p.weapon.def != null else "")
		ModScripts.body_event("fire", shooter, {"weapon": wid, "from": muzzle, "dir": dir, "mod": ModApiExt.shooting, 
			"hit": ModApi.id_of(hit.get("collider") as Object) if not hit.is_empty() else null, 
			"pos": hit.get("position"), "pellet": pellet, "pellets": pellets})
	if Npc.all.is_empty() or not Net.authority():
		return
	var loud =  report_of(shooter)
	shooter = who(shooter)
	var end: Vector3 = hit.position if not hit.is_empty() else muzzle + dir * FPWeapon.RANGE
	var victim =  victim_of(hit.get("collider"))
	for n in Npc.all.duplicate():
		if _alive(n):
			n.brain.on_gunshot(shooter, muzzle, end, victim, end, loud)


static func report_of(shooter: Node3D) -> float:
	var p =  shooter as Player
	var gun =  p.weapon as FPWeapon if p != null else null
	return float(gun.stats.get("report", 1.0)) if gun != null and gun.stats != null else 1.0


static func struck(attacker: Node3D, body: Object, at: Vector3) -> void :
	ModScripts.blame(body, attacker)
	Achievements.struck(attacker, body)
	PropTurret.attacked(body, attacker)
	PropMaw.attacked(body, attacker)
	if Npc.all.is_empty() or not Net.authority():
		return
	attacker = who(attacker)
	strikes += 1
	var victim =  victim_of(body)
	if victim == null:
		return
	if Bodies.zombie(attacker):
		ZombieInfection.mark(victim)
	for n in Npc.all.duplicate():
		if _alive(n):
			n.brain.on_struck(attacker, victim, at)


static func swung(attacker: Node3D, eye: Vector3, view: Vector3, reach: float) -> void :
	if Npc.all.is_empty() or not Net.authority():
		return
	attacker = who(attacker)
	for n in Npc.all.duplicate():
		if _alive(n):
			n.brain.on_swung(attacker, eye, view, reach)


static func contact(from: Npc, by: Node3D, at: Vector3) -> void :
	for n in Npc.all.duplicate():
		if n != from and _alive(n) and n.is_walking() and NpcSquads.allied(n, from):
			n.brain.told(at, by, from)


static func cry(from: Npc, by: Node3D, at: Vector3) -> void :
	for n in Npc.all.duplicate():
		if n != from and _alive(n) and n.is_walking():
			n.brain.told(at, by, from)


static func _alive(n: Object) -> bool:
	if not is_instance_valid(n):
		return false
	var npc =  n as Npc
	return npc != null and npc.brain != null and not Bodies.dead(npc)


static func victim_of(collider: Variant) -> Node3D:
	if not (collider is DollPart) or not is_instance_valid(collider):
		return null
	var rd =  (collider as DollPart).ragdoll
	if rd == null:
		return null
	return rd.get_parent() as Node3D
