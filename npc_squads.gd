class_name NpcSquads
extends RefCounted

const LINK =  12.0
const ALLY_RANGE =  25.0
const ENEMY_RANGE =  40.0
const MEMORY_HALF =  120.0
const LEADER_HIT =  0.7
const LEADER_TIME =  60.0
const MELEE_SLOTS =  2
const ZOMBIE_MELEE_SLOTS =  5
const PANIC_MODES =  [NpcBrain.Mode.FLEE, NpcBrain.Mode.SURRENDER, NpcBrain.Mode.EVACUATE]

const STRENGTH =  {
	"unarmed": 1.0, "melee": 1.5, "pistol": 3.0, "smg": 4.0, "shotgun": 4.0, "rifle": 5.0, "sniper": 4.5, 
}
const MELEE_POWER =  {
	"Knife": 2.3, "Dagger": 2.3, "Machete": 2.7, "Kukri": 2.7, "Hatchet": 2.5, "Sledgehammer": 2.5, 
	"Crowbar": 2.0, "PipeWrench": 2.0, "BaseballBat": 2.0, 
}
const BUILTIN_KIND =  {
	"Fists": "unarmed", "Knife": "melee", "Dagger": "melee", "Crowbar": "melee", "Machete": "melee", "Hatchet": "melee", "Kukri": "melee", "PipeWrench": "melee", "BaseballBat": "melee", "Sledgehammer": "melee", 
	"Glock17": "pistol", "ColtPython": "pistol", "DesertEagle": "pistol", "Beretta92FS": "pistol", "M1911": "pistol", "MP7": "smg", "MAC10": "smg", "MP5K": "smg", "M870": "shotgun", "AA12": "shotgun", "CoachGun": "shotgun", 
	"AK47": "rifle", "M16": "rifle", "AUG": "rifle", "RPK": "rifle", "M249": "rifle", "ASVal": "rifle", "M32A1": "rifle", "SVD": "sniper", "AWM": "sniper", "Crossbow": "sniper", "Grenade": "melee", "ToolGun": "unarmed", 
}
static var KIND: Dictionary = BUILTIN_KIND.duplicate(true)
const HOLSTERED =  0.6
const CARRIED =  Vector2(0.2, 0.45)
const CARRIED_GAP =  Vector2(3.0, 12.0)
const RELOADING =  0.5
const INITIATIVE =  1.5
const UNAWARE =  0.6
const IDLE_ALLY =  0.6
const PANIC_ALLY =  0.35

static var _losses: Array = []
static var _kills: Array = []
static var _leaders: Array = []
static var _melee: Dictionary = {}


static func kind_of(id: String) -> String:
	return str(KIND.get(id, "unarmed"))


static func is_gun_kind(kind: String) -> bool:
	return kind in ["pistol", "smg", "shotgun", "rifle", "sniper"]


static func profile_of(n: Node) -> NpcProfile:
	return Bodies.profile_of(n)


static func zombie(n: Node) -> bool:
	return Bodies.zombie(n)


static func faction_of(n: Node) -> int:
	var p =  Bodies.profile_of(n)
	return p.faction if p != null else NpcProfile.Faction.NONE


static func allied(a: Node, b: Node) -> bool:
	if a == null or b == null:
		return false
	if a == b:
		return true
	if Match.active():
		return Match.friends(a, b)
	var pa =  Bodies.profile_of(a)
	var pb =  Bodies.profile_of(b)
	var za =  Bodies.zombie(a)
	var zb =  Bodies.zombie(b)
	if za or zb:
		return za and zb
	if pa != null and pb != null and pa.hostile and pb.hostile\
	and (pa.faction == NpcProfile.Faction.NONE or pb.faction == NpcProfile.Faction.NONE):
		return true
	return pa != null and pa.allied(pb)


static func evil(n: Node) -> bool:
	var p =  Bodies.profile_of(n)
	return p != null and p.hostile


static func driven(n: Node) -> bool:
	return Bodies.driven(n)


static func friendly(me: Node, other: Node) -> bool:
	if me == other:
		return true
	if Match.active():
		return Match.friends(me, other)
	if Bodies.zombie(me) and Bodies.zombie(other):
		return true
	var pm =  Bodies.profile_of(me)
	var po =  Bodies.profile_of(other)
	if pm == null or po == null or pm.zombie != po.zombie:
		return false
	var rel =  Factions.relation(pm.faction, po.faction)
	if rel < 0 or (rel == 0 and pm.hostile != po.hostile):
		return false
	var d =  other as Npc
	if d.pilot == null:
		return true
	var m =  me as Npc
	return m.brain == null or not m.brain.combat.betrayed_by(d)


static func foes(me: Node, other: Node) -> bool:
	if me == null or other == null or me == other or not is_instance_valid(other):
		return false
	if Match.active():
		return Match.enemies(me, other)
	if not (other is Npc):
		return false
	var pm =  Bodies.profile_of(me)
	var po =  Bodies.profile_of(other)
	if pm == null or po == null:
		return false
	if pm.zombie != po.zombie:
		return true
	var rel =  Factions.relation(pm.faction, po.faction)
	if rel != 0:
		return rel < 0
	if pm.hostile == po.hostile:
		return false
	return not allied(me, other)


static func pilot_aim(n: Npc) -> Npc:
	if n == null or n.pilot == null or n.hands == null or not n.hands_free():
		return null
	var w =  n.hands.weapon
	if not (w is FPWeapon) or not w.equipped or not w.ads:
		return null
	var cam =  n.hands.camera
	return NpcBrain._aim_target(n.hands, cam.global_position, - cam.global_basis.z)


static func aim_of(n: Npc) -> Node3D:
	if n == null or n.brain == null:
		return null
	if n.pilot != null:
		return pilot_aim(n)
	return n.brain.combat.aiming_at()


static func hostile_to(me: Npc, other: Node) -> bool:
	if me == null or other == null or other == me or me.profile == null:
		return false
	if Match.active():
		return Match.enemies(me, other) and not Cheats.is_ignored(other)
	var op =  Bodies.profile_of(other)
	if op != null:
		var rel =  Factions.relation(me.profile.faction, op.faction)
		if rel != 0:
			return rel < 0 and not Cheats.is_ignored(other)
	if not me.profile.hostile:
		return false
	if not (other is Player or other is TrainingDummy) or Cheats.is_ignored(other):
		return false
	return not allied(me, other)


static func hunts(me: Npc, other: Node) -> bool:
	if me == null or me.profile == null:
		return false
	if Match.active():
		return Match.enemies(me, other) and not Bodies.dead(other) and not Cheats.is_ignored(other)
	if me.profile.zombie:
		return other != me and (other is Player or other is TrainingDummy) and not Bodies.zombie(other) and not Bodies.dead(other)\
		and not Cheats.is_ignored(other)
	if Bodies.zombie(other) and me.profile.fighter and not Bodies.dead(other):
		return true
	if other != me and me.brain != null and me.brain.combat.remembers(other):
		return true
	var hp =  Bodies.profile_of(other)
	if hp != null and other != me and Factions.relation(me.profile.faction, hp.faction) < 0:
		return not Bodies.dead(other) and not Cheats.is_ignored(other)
	if me.profile.hostile:
		return hostile_to(me, other)
	if not me.profile.vigilante or other == null or other == me or not (other is Npc):
		return false
	return evil(other) and not allied(me, other)


static func feet(n: Node3D) -> Vector3:
	return Bodies.feet(n)


static func eye(n: Node3D) -> Vector3:
	return Bodies.eye(n)


static func ragdoll_of(n: Node) -> Ragdoll:
	return Bodies.ragdoll_of(n)


static func chest(n: Node3D) -> Vector3:
	return Bodies.chest(n)


static func car_of(n: Node) -> Vehicle:
	return Bodies.car_of(n)


static func mark(n: Node3D) -> Vector3:
	return Bodies.mark(n)


static func sight_skip(n: Node) -> Array[RID]:
	return Bodies.sight_skip(n)


static func head(n: Node3D) -> Vector3:
	return Bodies.head(n)


static func rids(n: Node) -> Array[RID]:
	return Bodies.rids(n)


static func velocity(n: Node3D) -> Vector3:
	return Bodies.velocity(n)


static func lying(n: Node) -> bool:
	return Bodies.lying(n)


static func dead(n: Node) -> bool:
	return Bodies.dead(n)


static func down(n: Node) -> bool:
	return Bodies.down(n)


static func surrendered(n: Node) -> bool:
	return Bodies.surrendered(n)


static func held(n: Node) -> FPItem:
	return Bodies.held(n)


static func carried(n: Node) -> Array[FPItem]:
	return Bodies.carried(n)


static func best_kind(n: Node) -> String:
	var best =  "unarmed"
	for w in Bodies.shown(n):
		var k =  kind_of(w.def.id)
		if float(STRENGTH[k]) > float(STRENGTH[best]):
			best = k
	return best


static func power(w: FPItem) -> float:
	if w == null or not is_instance_valid(w) or w.def == null:
		return float(STRENGTH["unarmed"])
	return maxf(float(STRENGTH[kind_of(w.def.id)]), float(MELEE_POWER.get(w.def.id, 0.0)))


static func best_power(n: Node) -> float:
	var best =  float(STRENGTH["unarmed"])
	for w in Bodies.shown(n):
		best = maxf(best, power(w))
	return best


static func shows_gun(n: Node) -> bool:
	return is_gun_kind(best_kind(n))


static func armed_drawn(n: Node) -> bool:
	return Bodies.armed_drawn(n)


static func strength(n: Node3D, from: Node3D = null) -> float:
	if Bodies.dead(n):
		return 0.0
	var gap =  CARRIED_GAP.y
	if from != null:
		gap = from.global_position.distance_to(Bodies.feet(n))
	var reach =  lerpf(CARRIED.x, CARRIED.y, clampf((gap - CARRIED_GAP.x) / (CARRIED_GAP.y - CARRIED_GAP.x), 0.0, 1.0))
	var w =  Bodies.held(n)
	var s =  maxf(power(w), best_power(n) * reach)
	if w is FPWeapon and ((w as FPWeapon).ammo <= 0 or (w as FPWeapon).is_reloading()):
		s *= RELOADING
	s *= Bodies.vigor(n)
	if Bodies.down(n):
		s *= 0.0 if n is Npc else 0.2
	return s


static func potential(n: Node3D) -> float:
	if Bodies.dead(n) or Bodies.down(n):
		return 0.0
	var s =  best_power(n)
	var w =  Bodies.held(n)
	if w is FPWeapon and ((w as FPWeapon).ammo <= 0 or (w as FPWeapon).is_reloading()):
		s *= RELOADING
	return s * Bodies.vigor(n)


static func vigor(n: Node) -> float:
	return Bodies.vigor(n)


static func view(n: Node3D) -> Vector3:
	return Bodies.view(n)


static func aiming_at(shooter: Node3D, victim: Node3D) -> bool:
	if shooter == null or victim == null or shooter == victim:
		return false
	if shooter is Player:
		var p =  shooter as Player
		if p.is_down() or p.is_dead() or not (p.weapon is FPWeapon) or not p.weapon.equipped or not p.weapon.ads:
			return false
		return victim is Npc and NpcBrain._aim_target(p, p.camera.global_position, Bodies.view(p)) == victim
	var npc =  shooter as Npc
	if npc != null and npc.pilot != null:
		return pilot_aim(npc) == victim
	return npc != null and npc.brain != null and npc.brain.combat != null and npc.brain.combat.aiming_at() == victim


static func aware_of(n: Node3D, other: Node3D) -> bool:
	if aiming_at(n, other):
		return true
	var to =  Bodies.feet(other) - Bodies.feet(n)
	to.y = 0.0
	if to.length() < 3.0:
		return true
	var v =  Bodies.view(n)
	v.y = 0.0
	if v.length_squared() < 1e-06 or to.length_squared() < 1e-06:
		return true
	return v.normalized().dot(to.normalized()) > 0.0


static func helpless(n: Node) -> bool:
	return Bodies.helpless(n)


static func dying(n: Node) -> bool:
	return Bodies.dying(n)


static func is_doll(n: Node) -> bool:
	return Bodies.is_doll(n)


static func people(nav: NavWorld) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in nav.players:
		if is_instance_valid(p) and not Cheats.is_ignored(p):
			out.append(p)
	for n in Npc.all:
		if is_instance_valid(n):
			out.append(n)
	for rd in nav.ragdolls():
		if is_instance_valid(rd) and Bodies.is_doll(rd.get_parent()) and not Bodies.dead(rd.get_parent()):
			out.append(rd.get_parent() as Node3D)
	return out


static func allies_of(me: Npc) -> Array[Npc]:
	var out: Array[Npc] = []
	if me.profile == null or me.profile.faction == NpcProfile.Faction.NONE:
		return out
	var at =  me.global_position
	for n in Npc.all:
		if n == me or not is_instance_valid(n) or n.profile == null or not me.profile.allied(n.profile):
			continue
		if Bodies.dead(n) or at.distance_to(n.global_position) > ALLY_RANGE:
			continue
		out.append(n)
	return out


static func squad_of(me: Npc) -> Array[Npc]:
	var out: Array[Npc] = [me]
	if me.profile == null or me.profile.faction == NpcProfile.Faction.NONE:
		return out
	var i =  0
	while i < out.size():
		var a =  out[i]
		for n in Npc.all:
			if out.has(n) or not is_instance_valid(n) or n.profile == null or not me.profile.allied(n.profile):
				continue
			if Bodies.dead(n) or not n.is_walking():
				continue
			if a.global_position.distance_to(n.global_position) <= LINK:
				out.append(n)
		i += 1
	return out


static func leader_of(squad: Array[Npc]) -> Npc:
	var best: Npc = null
	var score =  -1.0
	for n in squad:
		if n.profile == null:
			continue
		var s =  n.profile.bravery * n.profile.skill
		if s > score:
			score = s
			best = n
	return best


static func confidence(me: Npc, threat: Node3D) -> float:
	var team =  me.profile.teamwork if me.profile != null else 0.0
	var mine =  potential(me)
	if is_instance_valid(threat) and aiming_at(threat, me) and not Bodies.armed_drawn(me):
		mine *= HOLSTERED
	var theirs =  0.0
	var known =  {}
	if is_instance_valid(threat) and not Bodies.dead(threat):
		known[threat.get_instance_id()] = threat
	for n in Npc.all:
		if n == me or not is_instance_valid(n) or n.brain == null or n.brain.combat == null:
			continue
		var t =  n.brain.combat.target
		if t == me or (t is Npc and allied(me, t)):
			if me.global_position.distance_to(n.global_position) <= ENEMY_RANGE:
				known[n.get_instance_id()] = n
	var drawn =  Bodies.armed_drawn(me)
	for id in known:
		var e: Node3D = known[id]
		var s =  strength(e, me)
		if aiming_at(e, me) and not drawn:
			s *= INITIATIVE
		elif not aware_of(e, me):
			s *= UNAWARE
		theirs += s
	for a in allies_of(me):
		if Bodies.down(a):
			continue
		var s =  potential(a) * lerpf(0.5, 1.0, team)
		if a.mode() in PANIC_MODES:
			theirs += s * PANIC_ALLY
		elif a.mode() == NpcBrain.Mode.CALM and me.global_position.distance_to(a.global_position) > 8.0:
			if a.profile.fighter:
				mine += s * IDLE_ALLY
		else:
			mine += s
	var now =  _now()
	mine += _recall(_kills, me, now)
	theirs += _recall(_losses, me, now)
	var c =  mine / maxf(theirs, 0.05)
	if _leader_lost(me, now):
		c *= LEADER_HIT
	return c


static func on_death(n: Npc, killer: Node) -> void :
	var now =  _now()
	if n.profile != null and n.profile.faction != NpcProfile.Faction.NONE:
		var s =  float(STRENGTH[best_kind(n)])
		_losses.append([now, n.global_position, n.profile.faction, s])
		var squad =  squad_of(n)
		if leader_of(squad) == n or squad.size() == 1:
			_leaders.append([now, n.global_position, n.profile.faction])
	var kp =  Bodies.profile_of(killer)
	if kp != null and kp.faction != NpcProfile.Faction.NONE:
		_kills.append([now, n.global_position, kp.faction, float(STRENGTH[best_kind(n)])])
	_trim(now)


static func on_player_death(p: Player, killer: Node) -> void :
	var kp =  Bodies.profile_of(killer)
	if kp != null and kp.faction != NpcProfile.Faction.NONE:
		_kills.append([_now(), p.global_position, kp.faction, float(STRENGTH[best_kind(p)])])


static func _recall(list: Array, me: Npc, now: float) -> float:
	if me.profile == null:
		return 0.0
	var total =  0.0
	for e in list:
		if int(e[2]) != me.profile.faction:
			continue
		if me.global_position.distance_to(e[1] as Vector3) > ALLY_RANGE * 2.0:
			continue
		total += float(e[3]) * pow(0.5, (now - float(e[0])) / MEMORY_HALF)
	return total


static func _leader_lost(me: Npc, now: float) -> bool:
	if me.profile == null:
		return false
	for e in _leaders:
		if int(e[2]) == me.profile.faction and now - float(e[0]) < LEADER_TIME\
		and me.global_position.distance_to(e[1] as Vector3) <= ALLY_RANGE:
			return true
	return false


static func _trim(now: float) -> void :
	for list in [_losses, _kills, _leaders]:
		var i =  0
		while i < list.size():
			if now - float(list[i][0]) > MEMORY_HALF * 4.0:
				list.remove_at(i)
			else:
				i += 1


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


static func melee_slot(target: Node3D, me: Npc, cap =  -1) -> bool:
	var id =  target.get_instance_id()
	var holders: Array = _melee.get(id, [])
	var keep: Array = []
	for h in holders:
		if not is_instance_valid(h):
			continue
		var n =  h as Npc
		if n != null and not Bodies.dead(n) and n.brain != null and n.brain.combat != null\
		and n.brain.combat.target == target and n.brain.combat.wants_melee():
			keep.append(n)
	if keep.has(me):
		_melee[id] = keep
		return true
	if keep.size() < (cap if cap > 0 else (ZOMBIE_MELEE_SLOTS if Bodies.zombie(me) else MELEE_SLOTS)):
		keep.append(me)
		_melee[id] = keep
		return true
	_melee[id] = keep
	return false


static func reborn(who: Node3D) -> void :
	var id =  who.get_instance_id()
	_melee.erase(id)
	ZombieBrain.deaths.erase(id)
	var rd =  Bodies.ragdoll_of(who)
	if rd != null:
		NpcFear._dead_since.erase(rd.get_instance_id())
		Culprit._marks.erase(rd.get_instance_id())
	Culprit._marks.erase(id)
	for n in Npc.all:
		if n != who and is_instance_valid(n) and n.brain != null:
			n.brain.forget(who)


static func release_melee(target: Node3D, me: Npc) -> void :
	if target == null:
		return
	var holders: Array = _melee.get(target.get_instance_id(), [])
	holders.erase(me)


static func melee_ring_angle(target: Node3D, me: Npc) -> float:
	var at =  Bodies.feet(target)
	var taken: Array[float] = []
	for n in Npc.all:
		if n == me or not is_instance_valid(n) or n.brain == null or n.brain.combat == null:
			continue
		if n.brain.combat.target != target or not n.brain.combat.wants_melee():
			continue
		var d =  n.global_position - at
		taken.append(atan2(d.x, d.z))
	var mine =  me.global_position - at
	var base =  atan2(mine.x, mine.z)
	if taken.is_empty():
		return base
	var best =  base
	var best_gap =  -1.0
	for k in 12:
		var a =  base + TAU * float(k) / 12.0
		var gap =  INF
		for t in taken:
			gap = minf(gap, absf(wrapf(a - t, - PI, PI)))
		var cost =  gap - absf(wrapf(a - base, - PI, PI)) * 0.25
		if cost > best_gap:
			best_gap = cost
			best = a
	return best
