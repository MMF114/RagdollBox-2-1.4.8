class_name ModNpcs
extends RefCounted

const KIT_MAX =  6

static var kits =  {}
static var piloted =  {}


static func reset() -> void :
	kits.clear()
	for iid: int in piloted.keys():
		if is_instance_id_valid(iid):
			var n =  instance_from_id(iid) as Npc
			if n != null and n.pilot != null:
				n.drop_pilot()
	piloted.clear()


static func ids_of(v: Variant) -> Variant:
	if v is String:
		v = [v]
	if not v is Array:
		return null
	var out: Array[String] = []
	for x: Variant in v:
		var id =  str(x)
		if id == "" or id == Loadout.FISTS or out.has(id):
			continue
		if not Inventory.weapon_id(id):
			return id
		out.append(id)
		if out.size() >= KIT_MAX:
			break
	return out


static func control(lua: ModLua, npc: Npc, o: Variant) -> Variant:
	var usage =  "rdb.npc_control(npc, {move = {x, z} | dir = vec3, yaw, pitch, look_at, aim_at, run, crouch, jump, prone, fire, aim, reload, slot, getup, instant} | false)"
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能调用 rdb.npc_control"))
	if npc == null:
		return lua.bad(usage)
	var iid =  npc.get_instance_id()
	if o == null or (o is bool and not bool(o)):
		if piloted.has(iid) and npc.pilot != null:
			npc.drop_pilot()
		piloted.erase(iid)
		return true
	if not o is Dictionary:
		return lua.bad(usage)
	if npc.pilot != null and not piloted.has(iid):
		return false
	if npc.pilot == null:
		npc.take_pilot()
		npc.pilot.instant = false
		piloted[iid] = lua.pack.id
	var d: Dictionary = o
	var p =  npc.pilot
	if d.has("instant"):
		p.instant = bool(d.instant)
	if d.has("yaw"):
		p.yaw = deg_to_rad(ModApi._num(d.yaw, rad_to_deg(p.yaw)))
	if d.has("pitch"):
		p.pitch = clampf(deg_to_rad(ModApi._num(d.pitch, 0.0)), - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
	var la: Variant = ModApi.vec(d.get("look_at"))
	if la != null:
		var to =  (la as Vector3) - npc.global_position
		if Vector2(to.x, to.z).length() > 0.05:
			p.yaw = atan2( - to.x, - to.z)
	if d.has("aim_at"):
		var aim: Variant = ModApi.vec(d.aim_at)
		p.aim_at = aim if aim != null else Vector3.INF
	if d.has("move"):
		var m: Variant = d.move
		if m is Dictionary:
			p.move = Vector2(ModApi._num((m as Dictionary).get("x"), 0.0), ModApi._num((m as Dictionary).get("z"), 0.0)).limit_length(1.0)
		elif m == null or (m is bool and not bool(m)):
			p.move = Vector2.ZERO
	var dir: Variant = ModApi.vec(d.get("dir"))
	if dir != null:
		var local =  Basis(Vector3.UP, p.yaw).inverse() * Vector3((dir as Vector3).x, 0.0, (dir as Vector3).z)
		p.move = Vector2(local.x, local.z).limit_length(1.0)
	for k in ["run", "crouch"]:
		if d.has(k):
			p.set(k, bool(d[k]))
	if bool(d.get("jump", false)):
		p.jump()
	if bool(d.get("prone", false)):
		p.prone_asked = true
	if bool(d.get("getup", false)) and npc.is_down():
		npc.controller.request_getup()
	var h =  npc.hands
	if h != null and not h.weapons.is_empty():
		if d.has("slot"):
			var si =  int(ModApi._num(d.slot, 1.0)) - 1
			if si >= 0 and si < h.weapons.size():
				h.draw(si)
		if bool(d.get("fire", false)) and h.held() == null and h.want_slot < 0:
			h.draw(maxi(0, h.weapons.find(h.weapon)))
		var w =  h.weapon
		if w != null:
			if d.has("fire"):
				w.trigger = bool(d.fire)
			if d.has("aim"):
				w.ads = bool(d.aim)
		if bool(d.get("reload", false)):
			h.reload_weapon()
	return true


static func dress(npc: Npc) -> void :
	if not is_instance_valid(npc) or not npc.is_inside_tree() or npc.profile == null:
		return
	var row: Dictionary = NpcProfile.PRESETS.get(npc.preset, {})
	var body: Dictionary = row.get("body", {})
	var mod =  str(row.get("mod", ""))
	for a: Dictionary in body.get("attach", []):
		var test =  ModLooks.model_of(mod, str(a.model))
		if test == null:
			continue
		test.free()
		var id =  ModLooks.next_id()
		var args =  [id] + ModLooks.ref(npc) + [str(a.get("part", "")), mod, str(a.model), a.get("offset", Vector3.ZERO), 
			a.get("rot", Quaternion.IDENTITY), float(a.get("scale", 1.0)), bool(a.get("hide", false))]
		ModNet.send(ModNet.Op.ATTACH, args)
		ModLooks.keep("att%d" % id, ModNet.Op.ATTACH, args)
		if bool(a.get("hide", false)):
			ModLooks.keep("hid%d:%s" % [npc.get_instance_id(), str(a.get("part", ""))], ModNet.Op.HIDE, ModLooks.ref(npc) + [str(a.get("part", "")), true])
	for part: Variant in body.get("hide", []):
		var hargs =  ModLooks.ref(npc) + [str(part), true]
		ModNet.send(ModNet.Op.HIDE, hargs)
		ModLooks.keep("hid%d:%s" % [npc.get_instance_id(), str(part)], ModNet.Op.HIDE, hargs)


static func faction_name(f: int) -> String:
	return Factions.name_of(f)


static func prepare(id: String, opts: Dictionary) -> Variant:
	if not SpawnCatalog.is_npc(id):
		for k in ["weapons", "faction", "hostile"]:
			if opts.has(k):
				return Lang.t("只有 NPC 可以指定 %s") % k
		return null
	if not (opts.has("weapons") or opts.has("faction") or opts.has("hostile")):
		return null
	var p =  NpcProfile.roll(str(SpawnCatalog.NPC_PRESETS[id]))
	if opts.has("weapons"):
		var ids: Variant = ids_of(opts.weapons)
		if ids is String:
			return Lang.t("未找到武器「%s」") % str(ids)
		if ids == null:
			return "weapons = {weapon_id…}"
		p.loadout = ids
	if opts.has("faction"):
		var f =  str(opts.faction)
		if not ModApiExt.FACTIONS.has(f):
			return "faction = none | civil | militia | police | gang | zombie"
		p.faction = int(ModApiExt.FACTIONS[f]) as NpcProfile.Faction
	if opts.has("hostile"):
		p.hostile = bool(opts.hostile)
	return p


static func give(lua: ModLua, npc: Npc, weapon: String) -> Variant:
	if npc.profile == null or npc.hands == null:
		return false
	if not Inventory.weapon_id(weapon):
		return lua.bad(Lang.t("未找到武器「%s」") % weapon)
	if npc.profile.zombie or npc.bleeding == null or npc.bleeding.dead:
		return false
	var ids: Array[String] = npc.profile.loadout.duplicate()
	if ids.has(weapon):
		return false
	if ids.size() >= KIT_MAX:
		return false
	ids.append(weapon)
	set_kit(npc, ids)
	return true


static func take(npc: Npc, weapon: String) -> Variant:
	if npc.profile == null or npc.hands == null:
		return false
	var ids: Array[String] = npc.profile.loadout.duplicate()
	var keep: Array[String] = []
	for id in ids:
		if weapon != "" and id != weapon:
			keep.append(id)
	if keep.size() == ids.size():
		return false
	set_kit(npc, keep)
	return true


static func set_kit(npc: Npc, ids: Array[String]) -> void :
	npc.hands.refit(ids)
	_share(npc, "weapons", ids.duplicate())


static func set_faction(npc: Npc, f: int) -> void :
	SpawnTune.join(npc.profile, f)
	_share(npc, "faction", f)


static func _share(npc: Npc, key: String, v: Variant) -> void :
	if not Net.is_host():
		return
	var nid =  Net.entity_of(npc)
	if nid == 0:
		return
	var row: Dictionary = kits.get(nid, {})
	row[key] = v
	kits[nid] = row
	ModNet.send(ModNet.Op.NPC_ARM, [nid, {key: v}])


static func net_arm(a: Array) -> void :
	if a.size() < 2 or not (a[0] is int) or not (a[1] is Dictionary):
		return
	var npc =  ModNet.node_of(int(a[0])) as Npc
	if npc == null or npc.profile == null or npc.hands == null:
		return
	var d: Dictionary = a[1]
	if d.get("weapons") is Array:
		var ids: Array[String] = []
		for x: Variant in d.weapons:
			if Inventory.weapon_id(str(x)) and ids.size() < KIT_MAX:
				ids.append(str(x))
		set_kit(npc, ids)
	if d.get("faction") is int:
		if Factions.valid(int(d.faction)):
			npc.profile.faction = int(d.faction) as NpcProfile.Faction


static func joined(peer: int) -> void :
	for nid: int in kits.keys():
		var npc =  ModNet.node_of(nid)
		if npc == null:
			kits.erase(nid)
			continue
		var row: Dictionary = (kits[nid] as Dictionary).duplicate(true)
		var id =  nid
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.NPC_ARM, [id, row]))


static func state(npc: Npc) -> Dictionary:
	var out =  {}
	if npc.profile != null:
		out.faction = faction_name(npc.profile.faction)
		out.hostile = npc.profile.hostile
		out.zombie = npc.profile.zombie
		out.weapons = npc.profile.loadout.duplicate()
	if npc.brain != null:
		out.mode = str(NpcBrain.Mode.keys()[npc.brain.mode]).to_lower()
		out.threat = ModApi.id_of(npc.brain.threat) if is_instance_valid(npc.brain.threat) else null
		var t: Node3D = npc.brain.combat.target if npc.brain.combat != null else null
		out.target = ModApi.id_of(NpcEvents.who(t)) if is_instance_valid(t) else null
	return out
