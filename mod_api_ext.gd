class_name ModApiExt
extends RefCounted

const MOVE_MAX =  10.0
const NPC_SPEED =  {"walk": 15.0, "run": 25.0}
const FALL_RANGE =  Vector2(0.5, 200.0)
const META_KEYS =  64
const SEND_MAX =  8 * 1024
const PELLETS_MAX =  32
const BLOCK_CLIMB =  1
const BLOCK_SLIDE =  2
const BLOCK_PRONE =  4
const BLOCK_SPRINT =  8
const BLOCKS =  {"climb": BLOCK_CLIMB, "slide": BLOCK_SLIDE, "prone": BLOCK_PRONE, "sprint": BLOCK_SPRINT}
const MOTION =  {"walk": [0.3, 15.0], "run": [0.3, 25.0], "crouch": [0.2, 10.0], "prone": [0.1, 5.0], 
	"side": [0.1, 1.5], "back": [0.1, 1.5], "run_angle": [0.0, 180.0], 
	"accel": [0.01, 3.0], "decel": [0.01, 3.0], "air": [0.01, 10.0], "gravity": [0.0, 4.0], 
	"jump_cost": [0.0, 1.0], "jump_min": [0.0, 1.0], "jump_wait": [0.0, 5.0], 
	"land_slow": [0.05, 1.0], "land_time": [0.0, 5.0], "land_from": [0.0, 30.0], 
	"drain": [0.0, 10.0], "regen": [0.0, 10.0], "regen_delay": [0.0, 30.0]}
const PELLET_COST =  0.25
const FACTIONS =  {"none": NpcProfile.Faction.NONE, "civil": NpcProfile.Faction.CIVIL, "civilian": NpcProfile.Faction.CIVIL, 
	"militia": NpcProfile.Faction.MILITIA, "police": NpcProfile.Faction.POLICE, "gang": NpcProfile.Faction.GANG, 
	"zombie": NpcProfile.Faction.ZOMBIE}

static var time_changed =  false
static var moved =  {}
static var forced =  {}
static var shooting =  false


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	match name:
		"is_client":
			return lua.client
		"fx":
			return _fx(lua, args)
		"beam":
			return _beam(lua, args)
		"sound":
			return _sound(lua, args)
		"set":
			return _set_data(lua, ModApi.node(ModApi._arg(args, 0)), str(ModApi._arg(args, 1, "")), ModApi._arg(args, 2))
		"get":
			return _get_data(lua, ModApi.node(ModApi._arg(args, 0)), str(ModApi._arg(args, 1, "")), str(ModApi._arg(args, 2, lua.pack.id)))
		"props":
			return _props(str(ModApi._arg(args, 0, "")))
		"zone":
			return _zone(lua, args)
		"unzone":
			return ModWorld.unzone(lua, int(ModApi._num(ModApi._arg(args, 0), 0.0)))
		"zone_bodies":
			return ModWorld.zone_bodies(int(ModApi._num(ModApi._arg(args, 0), 0.0)))
		"set_velocity":
			return _set_velocity(lua, ModApi.node(ModApi._arg(args, 0)), ModApi.vec(ModApi._arg(args, 1)))
		"launch":
			return _set_velocity(lua, ModApi.node(ModApi._arg(args, 0)), ModApi.vec(ModApi._arg(args, 1)))
		"freeze":
			return _freeze(lua, ModApi.node(ModApi._arg(args, 0)), bool(ModApi._arg(args, 1, true)))
		"gravity":
			return _gravity(lua, ModApi.node(ModApi._arg(args, 0)), ModApi._arg(args, 1))
		"joint":
			var a =  ModApi.node(ModApi._arg(args, 0))
			var b =  ModApi.node(ModApi._arg(args, 1))
			var opts: Dictionary = ModApi._arg(args, 2, {}) if ModApi._arg(args, 2, {}) is Dictionary else {}
			if a == null or (ModApi._arg(args, 1) != null and b == null):
				return lua.bad("rdb.joint(a, b, {type = weld | hinge | rope | spring, length})")
			return ModWorld.joint(lua, a, b, opts)
		"unjoint":
			return ModWorld.unjoint(lua, int(ModApi._num(ModApi._arg(args, 0), 0.0)))
		"joint_motor":
			if lua.client:
				return lua.bad(Lang.t("客户端脚本不能调用 rdb.joint_motor"))
			return ModWorld.motor(lua, int(ModApi._num(ModApi._arg(args, 0), 0.0)), ModApi._arg(args, 1))
		"joint_angle":
			return ModWorld.joint_angle(int(ModApi._num(ModApi._arg(args, 0), 0.0)))
		"force":
			return _force(lua, ModApi.node(ModApi._arg(args, 0)), ModApi._arg(args, 1), ModApi._arg(args, 2, {}))
		"usage":
			return _usage(lua)
		"watch":
			var n =  ModApi.node(ModApi._arg(args, 0))
			if n == null:
				return lua.bad("rdb.watch(id, [on])")
			return ModWorld.watch(lua, n, bool(ModApi._arg(args, 1, true)))
		"send":
			return _send(lua, args)
		"panel":
			return _panel(lua, args)
		"close":
			return _close(lua, args)
		"image":
			return _image(lua, args)
		"bar":
			return _bar(lua, args)
		"setting":
			return Mods.setting(lua.pack, str(ModApi._arg(args, 0, "")))
		"settings":
			return Mods.settings_values(lua.pack)
		"score":
			return _score(lua, args)
		"win":
			return _win(lua, ModApi._arg(args, 0))
		"match":
			return _match()
		"npc_go":
			var npc =  ModApi.node(ModApi._arg(args, 0)) as Npc
			var to: Variant = ModApi.vec(ModApi._arg(args, 1))
			if npc == null or to == null:
				return lua.bad("rdb.npc_go(npc, pos, [{run = true}])")
			var o: Dictionary = ModApi._arg(args, 2, {}) if ModApi._arg(args, 2, {}) is Dictionary else {}
			return npc.order_go(to, bool(o.get("run", false)))
		"npc_attack":
			var npc =  ModApi.node(ModApi._arg(args, 0)) as Npc
			var who =  ModApi.node(ModApi._arg(args, 1)) as Node3D
			if npc == null or not (who is Player or who is TrainingDummy):
				return lua.bad("rdb.npc_attack(npc, target)")
			return npc.order_attack(who)
		"npc_stop":
			var npc =  ModApi.node(ModApi._arg(args, 0)) as Npc
			if npc == null:
				return lua.bad("rdb.npc_stop(npc)")
			npc.order_stop()
			return true
		"npc_speed":
			return _npc_speed(lua, ModApi.node(ModApi._arg(args, 0)) as Npc, ModApi._arg(args, 1))
		"npc_control":
			return ModNpcs.control(lua, ModApi.node(ModApi._arg(args, 0)) as Npc, ModApi._arg(args, 1))
		"faction":
			return _faction(lua, ModApi.node(ModApi._arg(args, 0)), ModApi._arg(args, 1))
		"say":
			return _say(lua, ModApi.node(ModApi._arg(args, 0)), str(ModApi._arg(args, 1, "")), ModApi._num(ModApi._arg(args, 2), 3.0))
		"move":
			return _move(lua, ModApi.node(ModApi._arg(args, 0)), ModApi._arg(args, 1))
		"god":
			return _god(lua, ModApi.node(ModApi._arg(args, 0)), bool(ModApi._arg(args, 1, true)))
		"shake":
			return _view(lua, ModNet.Op.SHAKE, ModApi._arg(args, 0), [clampf(ModApi._num(ModApi._arg(args, 1), 0.3), 0.0, ViewShake.MAX)])
		"fov":
			return _view(lua, ModNet.Op.FOV, ModApi._arg(args, 0), [clampf(ModApi._num(ModApi._arg(args, 1), 0.0), 0.0, 150.0), 
				clampf(ModApi._num(ModApi._arg(args, 2), 0.0), 0.0, 30.0)])
		"respawn":
			return _respawn(lua, ModApi.node(ModApi._arg(args, 0)), ModApi.vec(ModApi._arg(args, 1)), ModApi._arg(args, 2))
		"ammo":
			return _ammo(lua, ModApi.node(ModApi._arg(args, 0)), ModApi._arg(args, 1), ModApi._arg(args, 2))
		"take":
			return _take(lua, ModApi.node(ModApi._arg(args, 0)), str(ModApi._arg(args, 1, "")))
		"timescale":
			if ModApi._arg(args, 0) == null:
				return Engine.time_scale
			if lua.client:
				return lua.bad(Lang.t("客户端脚本只能读取 rdb.timescale()"))
			return _timescale(ModApi._num(ModApi._arg(args, 0), 1.0))
		"pause":
			return _pause(bool(ModApi._arg(args, 0, true)))
		"sky":
			if ModApi._arg(args, 0) == null:
				return ModWorld.env_now()
			if lua.client:
				return lua.bad(Lang.t("客户端脚本只能读取 rdb.sky()"))
			return _sky(lua, ModApi._arg(args, 0))
		"doors":
			return Door.all.filter( func(d: Door) -> bool: return is_instance_valid(d) and d.is_inside_tree()).map( func(d: Door) -> int: return d.get_instance_id())
		"door":
			return _door(lua, ModApi.node(ModApi._arg(args, 0)), str(ModApi._arg(args, 1, "state")))
		"switch":
			return _switch(lua, ModApi.node(ModApi._arg(args, 0)), ModApi._arg(args, 1))
		"blasts":
			return Array(Blasts.ids())
		"effects":
			return ModFX.defs.keys()
		"shoot":
			return _shoot(lua, args)
		"center":
			var cn =  ModApi.node(ModApi._arg(args, 0)) as Node3D
			if cn == null:
				return null
			var crd =  Bodies.ragdoll_of(cn) if not (cn is RigidBody3D) else null
			if crd != null:
				for part in ["chestU", "chestL", "pelvis", "head"]:
					if crd.bodies.has(part) and not crd.gone_parts.has(part) and not crd.free_parts.has(part):
						return (crd.bodies[part] as DollPart).global_position
			return cn.global_position
		"yaw":
			var yn =  ModApi.node(ModApi._arg(args, 0)) as Node3D
			if yn == null:
				return null
			return rad_to_deg((yn as Player).yaw if yn is Player else yn.global_rotation.y)
		"spawned_count":
			return ModScripts.world.get_tree().get_nodes_in_group(ModWorld.SPAWNED).size() if ModScripts.live() else 0
	return ModApiBody.run(lua, name, args)


static func _opts(args: Array, i: int) -> Dictionary:
	var v: Variant = ModApi._arg(args, i, {})
	return v if v is Dictionary else {}


static func _who(lua: ModLua, v: Variant) -> Variant:
	if v == null:
		return null
	var n =  ModApi.node(v)
	if not (n is Player):
		return lua.bad(Lang.t("仅可对玩家显示"))
	return n


static func _fx(lua: ModLua, args: Array) -> Variant:
	var id =  str(ModApi._arg(args, 0, ""))
	var at: Variant = ModApi.vec(ModApi._arg(args, 1))
	if at == null:
		return lua.bad("rdb.fx(id, pos, [{dir, scale, color}])")
	if not ModFX.has(id):
		return lua.bad(Lang.t("未找到特效「%s」") % id)
	if not lua.spend(1.0, "fx"):
		return lua.bad(Lang.t("特效调用过于频繁"))
	var o =  _opts(args, 2)
	var dir: Variant = ModApi.vec(o.get("dir"))
	var c: Variant = ModFX.color(o.get("color")) if o.has("color") else Color.WHITE
	var row =  [id, at, dir if dir != null else Vector3.UP, clampf(ModApi._num(o.get("scale"), 1.0), 0.05, ModFX.SCALE_MAX), 
		c if c != null else Color.WHITE]
	if lua.client:
		ModNet.apply(ModNet.Op.FX, row)
	else:
		ModNet.send(ModNet.Op.FX, row)
	return true


static func _beam(lua: ModLua, args: Array) -> Variant:
	var a: Variant = ModApi.vec(ModApi._arg(args, 0))
	var b: Variant = ModApi.vec(ModApi._arg(args, 1))
	if a == null or b == null:
		return lua.bad("rdb.beam(from, to, [{color, core, width, core_width, life, glow, light, light_range, scroll, jitter}])")
	var got =  GunMech.clean("beam", _opts(args, 2), Callable())
	if str(got[1]) != "":
		return lua.bad(str(got[1]))
	if not lua.spend(1.0, "fx"):
		return lua.bad(Lang.t("特效调用过于频繁"))
	var row =  [a, b, got[0] if got[0] is Dictionary else {}]
	if lua.client:
		ModNet.apply(ModNet.Op.BEAM, row)
	else:
		ModNet.send(ModNet.Op.BEAM, row)
	return true


static func _sound(lua: ModLua, args: Array) -> Variant:
	return ModSound.play(lua, args)


static func _set_data(lua: ModLua, n: Node, key: String, value: Variant) -> Variant:
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能调用 rdb.set（仅主机脚本可修改世界）"))
	if n == null or key == "":
		return lua.bad("rdb.set(id, key, value)")
	var meta =  StringName("mod_" + lua.pack.id)
	var d: Dictionary = n.get_meta(meta, {})
	if value == null:
		d.erase(key)
	else:
		if not d.has(key) and d.size() >= META_KEYS:
			return lua.bad(Lang.t("每个物体最多 %d 个自定义属性") % META_KEYS)
		d[key] = value
	n.set_meta(meta, d)
	return true


static func _get_data(_lua: ModLua, n: Node, key: String, mod_id: String) -> Variant:
	if n == null:
		return null
	var d: Dictionary = n.get_meta(StringName("mod_" + mod_id), {})
	return d.get(key) if key != "" else d


static func _props(kind: String) -> Array:
	var out =  []
	if not ModScripts.live():
		return out
	for n in ModScripts.world.get_tree().get_nodes_in_group(ModWorld.PROPS):
		if n is MapProp and not n.is_queued_for_deletion() and (kind == "" or (n as MapProp).kind == kind):
			out.append(n.get_instance_id())
	return out


static func _zone(lua: ModLua, args: Array) -> Variant:
	var at: Variant = ModApi.vec(ModApi._arg(args, 0))
	var size: Variant = ModApi._arg(args, 1, 1.0)
	if not (size is float or size is int):
		size = ModApi.vec(size)
	if at == null or size == null:
		return lua.bad("rdb.zone(pos, size | radius, [name])")
	return ModWorld.zone(lua, at, size, str(ModApi._arg(args, 2, "")))


static func _set_velocity(lua: ModLua, n: Node, v: Variant) -> Variant:
	if n == null or v == null:
		return lua.bad("rdb.set_velocity(id, vec)")
	var vel: Vector3 = (v as Vector3).limit_length(200.0)
	if n is RigidBody3D:
		var rb =  n as RigidBody3D
		if rb.freeze:
			return false
		rb.sleeping = false
		rb.linear_velocity = vel
		return true
	if n is Player:
		var p =  n as Player
		if Bodies.down(p) or p.is_dead():
			var rd =  Bodies.ragdoll_of(p)
			for part in rd.bodies:
				(rd.bodies[part] as DollPart).linear_velocity = vel
			return true
		p.launch(vel)
		_to_owner(ModNet.Op.LAUNCH, [vel], p)
		return true
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return false
	if not rd.is_any_dynamic() and n is TrainingDummy:
		(n as TrainingDummy).controller.knock_down()
	for part in rd.bodies:
		var b: DollPart = rd.bodies[part]
		if not rd.free_parts.has(part) and not rd.gone_parts.has(part):
			b.linear_velocity = vel
	return true


static func _shoot(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.shoot(from, dir, {weapon, spread, pellets, pellet_spread, power, by, ignore, sound, flash})"
	var from: Variant = ModApi.vec(ModApi._arg(args, 0))
	var aim: Variant = ModApi.vec(ModApi._arg(args, 1))
	if from == null or aim == null or (aim as Vector3).length_squared() < 1e-08:
		return lua.bad(usage)
	var o =  _opts(args, 2)
	var weapon =  str(o.get("weapon", "AK47"))
	if not FPWeapon.STATS.has(weapon):
		return lua.bad(Lang.t("未找到枪械「%s」") % weapon)
	var stats: Dictionary = FPWeapon.STATS[weapon]
	var pellets =  clampi(int(ModApi._num(o.get("pellets"), float(stats.get("pellets", 1)))), 1, PELLETS_MAX)
	if not lua.spend(1.0 + (pellets - 1) * PELLET_COST, "shot"):
		return lua.bad(Lang.t("开火调用过于频繁"))
	var dir: Vector3 = (aim as Vector3).normalized()
	var spread =  clampf(ModApi._num(o.get("spread"), 0.0), 0.0, 45.0)
	if spread > 0.0:
		dir = FXParticles.jitter(dir, tan(deg_to_rad(spread)))
	var cone_deg =  ModApi._num(o.get("pellet_spread"), rad_to_deg(atan(float(stats.get("pellet_spread", 0.0)))))
	var cone =  tan(deg_to_rad(clampf(cone_deg, 0.0, 45.0)))
	var by =  ModApi.node(o.get("by")) as Node3D
	var power =  clampf(ModApi._num(o.get("power"), 1.0), 0.0, 5.0)
	var sound =  bool(o.get("sound", true))
	var flash =  bool(o.get("flash", true))
	var rays =  []
	var hits =  []
	for i in pellets:
		var d =  dir if pellets == 1 else FXParticles.jitter(dir, cone)
		var skip: Array[RID] = ModApiPhys._skip_of(o.get("ignore"))
		var hit: Variant = fire_bullet(from, d, weapon, power, by, skip, sound, flash, i, pellets, rays)
		if hit == null:
			return null
		if not (hit as Dictionary).is_empty():
			hits.append(ModApi._hit_table(hit))
	if not rays.is_empty():
		var first: Array = rays[0]
		ModNet.send(ModNet.Op.SHOT, [from, first[0], first[1], weapon, sound, flash, rays.slice(1)])
	if hits.is_empty():
		return null
	if pellets == 1:
		return hits[0]
	var out: Dictionary = (hits[0] as Dictionary).duplicate()
	out.hits = hits
	out.pellets = pellets
	return out


static func fire_bullet(from: Vector3, dir: Vector3, weapon: String, power: float, by: Node3D, skip: Array[RID], sound: bool, 
		flash: bool, pellet =  0, pellets =  1, rays: Variant = null) -> Variant:
	var stats: Dictionary = FPWeapon.STATS.get(weapon, FPWeapon.STATS.get("AK47", {}))
	if by is Player or by is TrainingDummy:
		skip.append_array(Bodies.rids(by))
	var space =  ModApi._space()
	if space == null:
		return null
	var q =  PhysicsRayQueryParameters3D.create(from, (from as Vector3) + dir * FPWeapon.RANGE)
	q.exclude = skip
	var hit =  DollArmor.past(space, q, space.intersect_ray(q))
	while not hit.is_empty() and hit.collider is CharacterBody3D and skip.size() < 64:
		skip.append(hit.rid)
		q.exclude = skip
		hit = DollArmor.past(space, q, space.intersect_ray(q))
	var impulse =  float(stats.impulse) * power
	var shooter =  (by as Player).peer if by is Player and Net.active() else (1 if by is Player else 0)
	var cause_was =  ModScripts.cause_in("pellet" if pellets > 1 else "bullet", weapon)
	WeaponFX.of(ModScripts.world).fire_round(from, dir, hit, float(stats.tracer_speed), FPWeapon.tracer_of(stats), impulse, 
		impulse / FPWeapon.RIFLE_IMPULSE, FPWeapon.RANGE, -1.0, 0, shooter, pellets > 1)
	FPWeapon.visual_of(ModScripts.world, stats, from, dir, 
		FPWeapon.RANGE if hit.is_empty() else maxf(0.0, ((hit.position as Vector3) - from).dot(dir)))
	shooting = true
	if by is Player or by is Npc:
		NpcEvents.gunshot(by, from, dir, hit, pellet, pellets)
	elif ModScripts.wants("fire"):
		ModScripts.emit("fire", {"body": null, "weapon": weapon, "from": from, "dir": dir, "mod": true, 
			"hit": ModApi.id_of(hit.get("collider") as Object) if not hit.is_empty() else null, "pos": hit.get("position"), 
			"pellet": pellet, "pellets": pellets})
	shooting = false
	ModScripts.cause_out(cause_was)
	var dist =  FPWeapon.RANGE if hit.is_empty() else maxf(0.0, ((hit.position as Vector3) - (from as Vector3)).dot(dir))
	if rays is Array:
		(rays as Array).append([dir, dist])
	else:
		ModNet.send(ModNet.Op.SHOT, [from, dir, dist, weapon, sound, flash])
	return hit


static func _to_owner(op: int, args: Array, p: Player) -> void :
	if Net.is_host() and p.peer != 1:
		ModNet.send(op, args, p)


static func _freeze(lua: ModLua, n: Node, on: bool) -> Variant:
	var rb =  n as RigidBody3D
	if rb == null:
		return lua.bad("rdb.freeze(prop, [on])")
	if on == rb.freeze and ( not on or rb.has_meta(ToolDrag.FROZEN)):
		return true
	if on:
		if not rb.has_meta(ToolDrag.FROZEN):
			rb.set_meta(ToolDrag.FROZEN, rb.freeze_mode)

		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
		rb.freeze = true
	else:
		rb.freeze = false
		if rb.has_meta(ToolDrag.FROZEN):
			rb.freeze_mode = int(rb.get_meta(ToolDrag.FROZEN)) as RigidBody3D.FreezeMode
			rb.remove_meta(ToolDrag.FROZEN)
		rb.sleeping = false
	NetItems.froze(rb.global_position, on)
	return true


static func _force(lua: ModLua, n: Node, f: Variant, o: Variant) -> Variant:
	var usage =  "rdb.force(body, vec3 | nil, {torque = vec3, part, local = true})"
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能调用 rdb.force"))
	var opts: Dictionary = o if o is Dictionary else {}
	var rb =  ModWorld.body_of(n, str(opts.get("part", ""))) as RigidBody3D if n != null else null
	if rb == null:
		return lua.bad(usage)
	var fv: Variant = ModApi.vec(f)
	var tv: Variant = ModApi.vec(opts.get("torque"))
	if fv == null and tv == null:
		rb.constant_force = Vector3.ZERO
		rb.constant_torque = Vector3.ZERO
		forced.erase(rb.get_instance_id())
		return true
	var local =  bool(opts.get("local", false))
	var cap =  1000000.0
	rb.constant_force = ((rb.global_basis * (fv as Vector3)) if local else (fv as Vector3)).limit_length(cap) if fv != null else Vector3.ZERO
	rb.constant_torque = ((rb.global_basis * (tv as Vector3)) if local else (tv as Vector3)).limit_length(cap) if tv != null else Vector3.ZERO
	rb.sleeping = false
	rb.can_sleep = false
	forced[rb.get_instance_id()] = weakref(rb)
	return true


static func _usage(lua: ModLua) -> Dictionary:
	var u =  lua.usage()
	if lua.client or lua.menu or not ModScripts.live():
		return u
	var all =  ModScripts.world.get_tree().get_nodes_in_group(ModWorld.SPAWNED)
	var mine =  0
	var dolls =  0
	for n in all:
		if str(n.get_meta(&"mod_by", "")) == lua.pack.id:
			mine += 1
		if n is TrainingDummy:
			dolls += 1
	var joints =  0
	for id: int in ModWorld.joints:
		if ModWorld.joints[id].get("lua") == lua:
			joints += 1
	u.spawned = {"mine": mine, "mine_max": ModWorld.SPAWN_PER_MOD, "all": all.size(), "all_max": ModWorld.spawn_cap, 
		"dolls": dolls, "dolls_max": ModWorld.SPAWN_DOLLS}
	u.joints = {"mine": joints, "all": ModWorld.joints.size(), "max": ModWorld.JOINTS_MAX}
	u.zones = {"all": ModWorld.zones.size(), "max": ModWorld.ZONES_MAX}
	return u


static func clear_forces() -> void :
	for iid: int in forced:
		var rb =  (forced[iid] as WeakRef).get_ref() as RigidBody3D
		if rb != null:
			rb.constant_force = Vector3.ZERO
			rb.constant_torque = Vector3.ZERO
			rb.can_sleep = true
	forced.clear()


static func _gravity(lua: ModLua, n: Node, scale: Variant) -> Variant:
	if n != null and scale == null:
		if n is RigidBody3D:
			return (n as RigidBody3D).gravity_scale
		var grd =  Bodies.ragdoll_of(n)
		if grd == null or grd.bodies.is_empty():
			return null
		return (grd.bodies.values()[0] as DollPart).gravity_scale
	if n == null or not (scale is float or scale is int):
		return lua.bad("rdb.gravity(id, [scale])")
	var g =  clampf(float(scale), -10.0, 10.0)
	if n is RigidBody3D:
		(n as RigidBody3D).gravity_scale = g
		(n as RigidBody3D).sleeping = false
		return true
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return false
	for part in rd.bodies:
		(rd.bodies[part] as DollPart).gravity_scale = g
	return true


static func _send(lua: ModLua, args: Array) -> Variant:
	if not lua.spend(1.0, "net"):
		return lua.bad(Lang.t("消息发送过于频繁"))
	if lua.client:
		var name =  str(ModApi._arg(args, 0, ""))
		var data: Variant = ModApi._arg(args, 1)
		if name == "" or var_to_bytes(data).size() > SEND_MAX:
			return lua.bad("rdb.send(name, data)  (data <= 8 KB)")
		ModNet.wish(ModNet.Wish.MSG, [lua.pack.id, name, data])
		return true
	var who: Variant = _who(lua, ModApi._arg(args, 0))
	var mname =  str(ModApi._arg(args, 1, ""))
	var mdata: Variant = ModApi._arg(args, 2)
	if mname == "" or var_to_bytes(mdata).size() > SEND_MAX:
		return lua.bad("rdb.send(player | nil, name, data)  (data <= 8 KB)")
	ModNet.send(ModNet.Op.MSG, [lua.pack.id, mname, mdata], who as Node)
	return true


static func _panel(lua: ModLua, args: Array) -> Variant:
	var id =  str(ModApi._arg(args, 0, ""))
	var spec: Variant = ModApi._arg(args, 1)
	if id == "" or not spec is Dictionary:
		return lua.bad("rdb.panel(id, {title, items = {...}}, [player])")
	if var_to_bytes(spec).size() > ModNet.DATA_MAX:
		return lua.bad(Lang.t("面板数据超过 %d KB") % int(ModNet.DATA_MAX / 1024))
	if lua.client:
		ModUI.open(lua.pack.id, true, id, spec)
		return true
	var who: Variant = _who(lua, ModApi._arg(args, 2))
	ModNet.send(ModNet.Op.PANEL, [lua.pack.id, id, spec], who as Node)
	return true


static func _close(lua: ModLua, args: Array) -> Variant:
	var id =  str(ModApi._arg(args, 0, ""))
	if lua.client:
		ModUI.close(lua.pack.id, true, id)
		return true
	var who: Variant = _who(lua, ModApi._arg(args, 1))
	ModNet.send(ModNet.Op.CLOSE, [lua.pack.id, id], who as Node)
	return true


static func _image(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var rel =  str(ModApi._arg(args, 1, ""))
	var o =  _opts(args, 2)
	if key == "":
		return lua.bad("rdb.image(key, file | nil, {x, y, w, h, anchor, color, cut}, [player])")
	rel = ModAssets.with_cut(rel, o.get("cut"), o.get("tol"))
	if rel != "":
		var f =  lua.pack.path(rel)
		if f == "" or not ModAssets.exists(f):
			return lua.bad(Lang.t("未找到图片 %s") % rel)
	if lua.client:
		ModUI.image(lua.pack.id, key, rel, o)
		return true
	var who: Variant = _who(lua, ModApi._arg(args, 3))
	ModNet.send(ModNet.Op.IMAGE, [lua.pack.id, key, rel, o], who as Node)
	return true


static func _bar(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var value: Variant = ModApi._arg(args, 1)
	if key == "" or not (value == null or value is float or value is int):
		return lua.bad("rdb.bar(key, 0..1 | nil, {text, color, x, y, width, anchor}, [player])")
	var o =  _opts(args, 2)
	if lua.client:
		ModUI.bar(lua.pack.id, key, value, o)
		return true
	var who: Variant = _who(lua, ModApi._arg(args, 3))
	ModNet.send(ModNet.Op.BAR, [lua.pack.id, key, value, o], who as Node)
	return true


static func _score(lua: ModLua, args: Array) -> Variant:
	var p =  ModApi.node(ModApi._arg(args, 0)) as Player
	if p == null:
		return lua.bad("rdb.score(player, points, [kills])")
	if not Match.active() or MatchHost.current == null:
		return false
	var peer =  p.peer if Net.active() else 1
	if not Match.roster.has(peer):
		return false
	var row: Dictionary = Match.roster[peer]
	row.score = int(row.get("score", 0)) + int(ModApi._num(ModApi._arg(args, 1), 0.0))
	row.kills = int(row.get("kills", 0)) + int(ModApi._num(ModApi._arg(args, 2), 0.0))
	MatchHost.current._dirty = true
	return row.score


static func _win(lua: ModLua, who: Variant) -> Variant:
	if not Match.active() or MatchHost.current == null:
		return false
	var w =  -2
	if who is String and who == "draw":
		w = Match.DRAW
	elif who is int and ModApi.node(who) is Player:
		w = (ModApi.node(who) as Player).peer if Net.active() else 1
	elif who is int or who is float:
		w = clampi(int(who), 0, 1)
	elif who != null:
		return lua.bad("rdb.win(player | team 0/1 | \"draw\" | nil)")
	MatchHost.current._finish(w)
	return true


static func _match() -> Variant:
	var out =  {"on": Match.active(), "state": str(Match.State.keys()[Match.state]).to_lower(), "scores": {}}
	if not Match.active():
		return out
	out.mode = str(Match.settings.get("mode", ""))
	out.teams = Match.teams()
	out.fps = Match.fps()
	out.colors = ["#" + Match.team_color(0).to_html(false), "#" + Match.team_color(1).to_html(false)]
	var scores =  {}
	for peer: int in Match.roster:
		var row: Dictionary = Match.roster[peer]
		var p: Player = NetPlayers.current.player_of(peer) if NetPlayers.current != null and Net.active() else ModNet.local_player()
		var key: Variant = ModApi.id_of(p) if p != null else peer
		scores[key] = {"kills": int(row.get("kills", 0)), "deaths": int(row.get("deaths", 0)), "score": int(row.get("score", 0)), 
			"team": int(row.get("team", -1))}
	out.scores = scores
	return out


static func _faction(lua: ModLua, n: Node, f: Variant) -> Variant:
	var npc =  n as Npc
	if npc != null and npc.profile != null and f == null:
		return ModNpcs.faction_name(npc.profile.faction)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本只能读取 rdb.faction(npc)"))
	if npc == null or npc.profile == null or Factions.id_of(str(f)) < 0:
		return lua.bad("rdb.faction(npc, \"none\" | \"civil\" | \"militia\" | \"police\" | \"gang\" | \"zombie\" | 模组 factions/<id>.json)")
	ModNpcs.set_faction(npc, Factions.id_of(str(f)))
	return true


static func _say(lua: ModLua, n: Node, text: String, seconds: float) -> Variant:
	if n == null or not (n is Player or n is TrainingDummy):
		return lua.bad("rdb.say(body, text | voice_id, [seconds])")
	if text.begins_with("voice_") or text == "doll_whimper":
		var rd =  Bodies.ragdoll_of(n)
		var v =  DollVoice.of(rd) if rd != null else null
		return v.say(text, 0.0) if v != null else false
	if not lua.spend(1.0, "net"):
		return lua.bad(Lang.t("消息发送过于频繁"))
	ModNet.send(ModNet.Op.SAY, [ModNet.net_id(n), text.left(120), clampf(seconds, 0.3, 30.0), n.get_instance_id()])
	return true


static func _move(lua: ModLua, n: Node, o: Variant) -> Variant:
	var p =  n as Player
	if p == null or not (o == null or o is Dictionary or o is bool):
		return lua.bad("rdb.move(player, [{speed = 1, jump = 1, fall = m, hard_land = m, climb, slide, prone, sprint, walk, run, ...} | false])")
	if o is bool and bool(o):
		o = null
	if o == null or (o is Dictionary and (o as Dictionary).is_empty()):
		var got =  {"speed": p.mod_speed, "jump": p.mod_jump, "fall": p.safe_fall(), "hard_land": p.hard_land_drop()}
		for k: String in BLOCKS:
			got[k] = p.mod_block & int(BLOCKS[k]) == 0
		var base =  motion_defaults()
		for k: String in base:
			got[k] = p.motion(k, float(base[k]))
		return got
	if o is bool:
		reset_move(p)
		return true
	var d: Dictionary = o
	p.mod_speed = clampf(ModApi._num(d.get("speed"), p.mod_speed), 0.0, MOVE_MAX)
	p.mod_jump = clampf(ModApi._num(d.get("jump"), p.mod_jump), 0.0, MOVE_MAX)
	if d.has("fall"):
		p.mod_fall = _drop_of(d.get("fall"), FALL_RANGE)
	if d.has("hard_land"):
		p.mod_hard_land = _drop_of(d.get("hard_land"), FALL_RANGE)
	for k: String in BLOCKS:
		if d.has(k):
			p.mod_block = (p.mod_block & ~ int(BLOCKS[k])) | (0 if bool(d[k]) else int(BLOCKS[k]))
	var row: Dictionary = p.mod_motion.duplicate()
	for k: String in MOTION:
		if not d.has(k):
			continue
		var v: Variant = d[k]
		if v is bool and not bool(v):
			row.erase(k)
		elif v is float or v is int:
			row[k] = float(v)
		else:
			return lua.bad(Lang.t("%s 的值无效") % k)
	p.set_motion(clean_motion(row))
	moved[p.get_instance_id()] = p
	_send_move(p)
	return true


static func motion_defaults() -> Dictionary:
	return {"walk": Player.SPEED_WALK, "run": Player.SPEED_RUN, "crouch": Player.SPEED_CROUCH, "prone": Player.SPEED_PRONE, 
		"side": 1.0, "back": 1.0, "run_angle": 180.0, "accel": Player.TAU_GROUND, "decel": Player.TAU_GROUND, 
		"air": Player.TAU_AIR, "gravity": 1.0, "jump_cost": PlayerStamina.JUMP_COST, "jump_min": 0.0, "jump_wait": 0.0, 
		"land_slow": 1.0, "land_time": 0.0, "land_from": Player.LAND_SLOW_FROM, "drain": 1.0, "regen": 1.0, 
		"regen_delay": PlayerStamina.RECOVER_DELAY}


static func clean_motion(row: Dictionary) -> Dictionary:
	var out =  {}
	for k: Variant in row:
		var key =  str(k)
		if MOTION.has(key) and (row[k] is float or row[k] is int):
			var r: Array = MOTION[key]
			out[key] = clampf(float(row[k]), float(r[0]), float(r[1]))
	return out


static func _send_move(p: Player) -> void :
	_to_owner(ModNet.Op.MOVE, [p.mod_speed, p.mod_jump, p.mod_fall, p.mod_hard_land, p.mod_block, p.mod_motion], p)


static func reset_move(p: Player) -> void :
	p.mod_speed = 1.0
	p.mod_jump = 1.0
	p.mod_fall = 0.0
	p.mod_hard_land = 0.0
	p.mod_block = 0
	p.set_motion({})
	moved.erase(p.get_instance_id())
	_send_move(p)


static func revert_moves() -> void :
	for p: Variant in moved.values():
		if is_instance_valid(p):
			reset_move(p as Player)
	moved.clear()


static func _drop_of(v: Variant, r: Vector2) -> float:
	if (v is float or v is int) and float(v) > 0.0:
		return clampf(float(v), r.x, r.y)
	return 0.0


static func _god(lua: ModLua, n: Node, on: bool) -> Variant:
	var b =  ModApi.bleeding_of(n)
	if b == null:
		return lua.bad("rdb.god(id, [on])")
	if n is Player:
		var p =  n as Player
		p.mod_god = on
		b.immortal = on or p.level_bits & Cheats.GOD != 0
	else:
		b.immortal = on
	return true


static func _view(lua: ModLua, op: int, who_v: Variant, row: Array) -> Variant:
	if lua.client:
		ModNet.apply(op, row)
		return true
	var who: Variant = _who(lua, who_v)
	ModNet.send(op, row, who as Node)
	return true


static func _respawn(lua: ModLua, n: Node, at: Variant, yaw: Variant) -> Variant:
	var p =  n as Player
	if p == null:
		return lua.bad("rdb.respawn(player, [pos], [yaw])")
	var to: Vector3 = at if at != null else Bodies.feet(p)
	var face =  deg_to_rad(float(yaw)) if yaw is float or yaw is int else p.yaw
	p.revive(to, face)
	if Net.is_host():
		NetPlayers.settle(p)
	return true


static func _ammo(lua: ModLua, n: Node, count: Variant, which: Variant) -> Variant:
	var p =  ModPlayer.hands_of(n)
	if p == null:
		return lua.bad("rdb.ammo(player | npc, [count], [weapon_id | slot])")
	var slot =  p.weapons.find(p.weapon)
	if which is int or which is float:
		slot = int(which) - 1
	elif which is String:
		slot = -1
		for i in p.weapons.size():
			if p.weapons[i] != null and p.weapons[i].def != null and p.weapons[i].def.id == str(which):
				slot = i
				break
	if slot < 0 or slot >= p.weapons.size() or not (p.weapons[slot] is FPWeapon):
		return false
	var fw =  p.weapons[slot] as FPWeapon
	var c =  -1 if count == null else maxi(0, int(ModApi._num(count, 0.0)))
	if c < 0:
		fw.restock()
	else:
		fw.set_ammo(c)
	if not (p is NpcHands):
		_to_owner(ModNet.Op.AMMO, [c, slot], p)
	return fw.ammo


static func _take(lua: ModLua, n: Node, weapon: String) -> Variant:
	if n is Npc:
		return ModNpcs.take(n as Npc, weapon)
	var p =  n as Player
	if p == null:
		return lua.bad("rdb.take(player | npc, [weapon_id])")
	var slots =  p.current_slots()
	var keep =  slots.filter( func(s: Array) -> bool: return weapon != "" and str(s[1]) != weapon)
	if keep.size() == slots.size():
		return false
	if Net.is_host() and NetPlayers.current != null:
		NetPlayers.current._rearm(p.peer, p, keep, true)
	else:
		p.rearm(keep, true)
	return true


static func _timescale(k: float) -> Variant:
	if Net.active():
		return false
	Engine.time_scale = clampf(k, 0.05, 4.0)
	AudioServer.playback_speed_scale = Engine.time_scale
	time_changed = true
	return true


static func _pause(on: bool) -> Variant:
	if Net.active() or not ModScripts.live() or not ModScripts.world.has_method("set_frozen"):
		return false
	ModScripts.world.call("set_frozen", on)
	return true


static func restore_time() -> void :
	if time_changed:
		time_changed = false
		Engine.time_scale = 1.0
		AudioServer.playback_speed_scale = 1.0


static func _sky(lua: ModLua, v: Variant) -> Variant:
	if not v is Dictionary:
		return lua.bad("rdb.sky({sun_energy, sun_color, sun_elev, sun_azim, ambient_energy, ambient_color, fog, fog_begin, fog_end, fog_color, exposure, sky_energy})")
	var d =  ModWorld.env_of(v)
	ModNet.env.merge(d, true)
	ModNet.send(ModNet.Op.ENV, [d])
	if Net.dedicated:
		return true
	return true


static func _door(lua: ModLua, n: Node, action: String) -> Variant:
	var d =  n as Door
	if d == null:
		return lua.bad("rdb.door(door, \"open\" | \"close\" | \"toggle\" | \"lock\" | \"unlock\" | \"state\")")
	match action:
		"open":
			d.open_for(d.global_position + d.global_transform.basis.z, null)
		"close":
			d.close_for(null)
		"toggle":
			if d.is_closed():
				d.open_for(d.global_position + d.global_transform.basis.z, null)
			else:
				d.close_for(null)
		"lock":
			if not d.locked():
				d._set_bolt(true)
		"unlock":
			if d.locked():
				d._set_bolt(false)
		"state":
			pass
		_:
			return lua.bad("rdb.door(door, \"open\" | \"close\" | \"toggle\" | \"lock\" | \"unlock\" | \"state\")")
	return {"closed": d.is_closed(), "locked": d.locked()}


static func _switch(lua: ModLua, n: Node, on: Variant) -> Variant:
	if n == null or not n.has_method("set_on"):
		return lua.bad("rdb.switch(lamp | tv | monitor, [on])")
	var now =  bool(n.get("on"))
	var want =  not now if on == null else bool(on)
	n.call("set_on", want, true)
	NetItems.switched(n, want)
	return want


static func _npc_speed(lua: ModLua, npc: Npc, o: Variant) -> Variant:
	var usage =  "rdb.npc_speed(npc, [{walk = 1.4, run = 5.3} | false])"
	if npc == null:
		return lua.bad(usage)
	if o == null:
		return {"walk": npc.speed, "run": npc.run_speed}
	if lua.client:
		return lua.bad(Lang.t("客户端脚本只能读取 rdb.npc_speed(npc)"))
	if not npc.has_meta(&"mod_speed0"):
		npc.set_meta(&"mod_speed0", [npc.speed, npc.run_speed])
	var base: Array = npc.get_meta(&"mod_speed0")
	if o is bool and not bool(o):
		npc.speed = float(base[0])
		npc.run_speed = float(base[1])
		return true
	if not o is Dictionary:
		return lua.bad(usage)
	var d: Dictionary = o
	if d.has("walk"):
		npc.speed = clampf(ModApi._num(d.walk, npc.speed), 0.1, float(NPC_SPEED.walk))
	if d.has("run"):
		npc.run_speed = clampf(ModApi._num(d.run, npc.run_speed), 0.1, float(NPC_SPEED.run))
	return true
