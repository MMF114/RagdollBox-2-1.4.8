class_name MatchBots
extends RefCounted

const KITS =  [["AK47", "Glock17"], ["M16", "Glock17"], ["AUG", "Beretta92FS"], ["MP7", "Glock17"], 
	["M870", "ColtPython"], ["AK47", "DesertEagle"], ["MAC10", "Glock17"]]
const TOPS =  [[2903946, 3825566, 2375791], [9055276, 10369589, 7283748]]
const PANTS =  [[1844792, 2371655], [3021852, 3810338]]
const SKILL_JITTER =  0.1
const MAX =  15
const PREPARE_AFTER =  0.4

static var reuse =  true

var revived =  0
var rebuilt =  0

var main: Node3D
var _bodies =  {}
var _looks =  {}
var _teams =  {}
var _next =  {}
var _built_at =  -1


func _init(game: Node3D) -> void :
	main = game


func body(id: int) -> Npc:
	var n: Variant = _bodies.get(id)
	if n == null or not is_instance_valid(n) or (n as Node).is_queued_for_deletion():
		return null
	return n as Npc


func spawn(id: int, at: Vector3, yaw: float) -> Npc:
	if not Match.roster.has(id):
		despawn(id)
		return null
	var e: Dictionary = Match.roster[id]
	var team =  int(e.get("team", 0))
	var same =  body(id)
	if _can_revive(id, same, team):
		return _revive(id, same, at, yaw)
	despawn(id)
	rebuilt += 1
	_teams[id] = team
	var npc =  Npc.new()
	npc.name = "Bot"
	if Match.infection() and team == Match.ZOMBIES:
		npc.preset = "zombie"
		npc.profile = NpcProfile.roll("zombie")
	else:
		npc.profile = profile(int(Match.settings.get("bot_level", 1)), id)
	npc.match_id = id
	npc.look = _look(npc.profile, team, id)
	e.ent = int(main.call("match_add_doll", npc, ground(at), yaw))
	_bodies[id] = npc
	return npc


func _can_revive(id: int, n: Npc, team: int) -> bool:
	if not reuse or n == null or n.profile == null or n.hands == null or n.mover == null or n.pilot != null:
		return false
	if n.preset != "bot" or n.profile.zombie or int(_teams.get(id, -2)) != team or int(Match.roster[id].get("ent", 0)) == 0:
		return false
	return not (Match.infection() and team == Match.ZOMBIES)


func _revive(id: int, n: Npc, at: Vector3, yaw: float) -> Npc:
	var p =  profile(int(Match.settings.get("bot_level", 1)), id, _take_kit(id))
	var was =  Net.loadout_text(n.hands.current_slots())
	n.reborn(ground(at), yaw, p)
	NetCombat.reborn(n)
	if Net.loadout_text(n.hands.current_slots()) != was:
		NetDolls.rearmed(n)
	else:
		NetDolls.moved(n)
	revived += 1
	return n


func prepare(id: int, waited: float, rng: RandomNumberGenerator) -> void :
	if waited < PREPARE_AFTER or not Match.roster.has(id):
		return
	var n =  body(id)
	if not _can_revive(id, n, int(Match.roster[id].get("team", 0))):
		return
	if not _next.has(id):
		if int(Match.settings.get("kit_mode", 0)) == Match.KIT_RANDOM and Match.kind() != Match.Kind.GUNGAME:
			_next[id] = Match.roll_kit(rng)
		else:
			_next[id] = kit(id)
	var tick =  Engine.get_physics_frames()
	if tick == _built_at:
		return
	var ids: Array[String] = []
	for w: Variant in _next[id]:
		ids.append(str(w))
	if n.hands.prepare(ids):
		_built_at = tick


func next_kit(id: int) -> Array:
	return _next.get(id, [])


func _take_kit(id: int) -> Array:
	var out: Array = _next.get(id, [])
	_next.erase(id)
	if Match.kind() == Match.Kind.GUNGAME or int(Match.settings.get("kit_mode", 0)) == Match.KIT_RANDOM:
		return []
	return out


func despawn(id: int) -> void :
	_next.erase(id)
	var n =  body(id)
	_bodies.erase(id)
	if Match.roster.has(id):
		Match.roster[id].ent = 0
	if n != null:
		main.call("match_free_doll", n)


func clear() -> void :
	for id in _bodies.keys():
		despawn(int(id))


func forget(id: int) -> void :
	_looks.erase(id)
	_teams.erase(id)


func rearm(id: int) -> void :
	var n =  body(id)
	if n == null or n.hands == null or n.profile == null or n.profile.zombie:
		return
	var ids: Array[String] = []
	for w: Variant in kit(id):
		ids.append(str(w))
	n.hands.refit(ids)
	NetDolls.rearmed(n)


func ground(at: Vector3) -> Vector3:
	if not main.is_inside_tree():
		return at
	var q =  PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 20.0, 1)
	var hit =  main.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3) + Vector3.UP * 0.02 if not hit.is_empty() else at


static func profile(level: int, id =  0, picked: Array = []) -> NpcProfile:
	var p =  NpcProfile.with_loadout("bot", picked if not picked.is_empty() else kit(id))
	var base: float = Match.BOT_SKILL[clampi(level, 0, Match.BOT_SKILL.size() - 1)]
	p.skill = clampf(base * randf_range(1.0 - SKILL_JITTER, 1.0 + SKILL_JITTER), 0.0, 1.0)
	return p


static func kit(who =  0) -> Array:
	var out: Array = []
	if Match.kind() == Match.Kind.GUNGAME:
		var gun =  Match.gun_of(who)
		return [gun] if NpcSquads.KIND.has(gun) else ["Glock17"]
	if int(Match.settings.get("kit_mode", 0)) == Match.KIT_RANDOM:
		var rk =  Match.random_kit(who)
		return [str(rk[0]), str(rk[1])]
	if int(Match.settings.get("kit_mode", 0)) == 1:
		var k: Dictionary = Match.settings.get("kit", {})
		for slot in ["primary", "secondary"]:
			var id =  str(k.get(slot, ""))
			if id != "" and NpcSquads.KIND.has(id):
				out.append(id)
		return out
	return (KITS[randi() % KITS.size()] as Array).duplicate()


func _look(p: NpcProfile, team: int, id: int) -> Dictionary:
	var a: Dictionary = (_looks[id] as Dictionary).duplicate(true) if _looks.has(id) else p.look()
	a.erase("zombie")
	a.erase("zseed")
	_looks[id] = a.duplicate(true)
	if Match.infection():
		if team == Match.ZOMBIES:
			a.zombie = ZombieInfection.STAGE
			a.zseed = absi(id) * 7919
		return Appearance.normalize(a)
	if Match.teams() and team >= 0 and team < TOPS.size():
		var tops: Array = TOPS[team]
		var pants: Array = PANTS[team]
		a.top_color = Appearance.hex(int(tops[randi() % tops.size()]))
		a.pants_long = true
		a.pants_color = Appearance.hex(int(pants[randi() % pants.size()]))
	return a
