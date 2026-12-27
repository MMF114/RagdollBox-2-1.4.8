class_name ModApi
extends RefCounted

const DOLLS =  &"rdb_dolls"
const AIM_REACH =  300.0
const RAY_MAX =  5000.0
const DAMAGE_MAX =  10.0
const IMPULSE_MAX =  100000.0
const HUD_MAX =  200
const DEFAULT_BLAST =  "frag_grenade"
const BLAST_POWER_MUL =  20.0
const BLAST_RADIUS =  Vector2(0.1, 80.0)


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	if lua.menu and not ModLua.MENU_OK.has(name):
		return lua.bad(Lang.t("主菜单脚本不能调用 rdb.%s（只能做界面、声音、存档和设置）") % name)
	if lua.menu and name == "sound":
		return ModApiGui.menu_sound(lua, args)
	if lua.menu and name == "is_host":
		return false
	if lua.client and not lua.menu and not ModLua.CLIENT_OK.has(name):
		return lua.bad(Lang.t("客户端脚本不能调用 rdb.%s（仅主机脚本可修改世界）") % name)
	match name:
		"time":
			return lua.now()
		"is_host":
			return ModScripts.authority()
		"players":
			return ids(players())
		"local_player":
			return _local()
		"bodies":
			return _bodies(str(_arg(args, 0, "")))
		"kind":
			return kind_of(node(_arg(args, 0)))
		"exists":
			return node(_arg(args, 0)) != null
		"name":
			return _name(node(_arg(args, 0)))
		"display_name":
			return display_name(node(_arg(args, 0)))
		"pos":
			return _pos(node(_arg(args, 0)))
		"eye":
			var n =  node(_arg(args, 0)) as Node3D
			return Bodies.eye(n) if n is Player or n is TrainingDummy else (n.global_position if n != null else null)
		"velocity":
			return _velocity(node(_arg(args, 0)))
		"mass":
			if _arg(args, 1) != null:
				if lua.client:
					return lua.bad(Lang.t("客户端脚本只能读取 rdb.mass(body)"))
				return ModApiPhys.set_mass(lua, node(_arg(args, 0)), _arg(args, 1))
			return _mass(node(_arg(args, 0)))
		"health":
			return _health(node(_arg(args, 0)))
		"aim":
			return _aim(lua, node(_arg(args, 0)))
		"raycast":
			return _raycast(lua, args)
		"spawn":
			return _spawn(lua, args)
		"remove":
			var ro: Variant = _arg(args, 1)
			return _remove(lua, node(_arg(args, 0)), not (ro is Dictionary and (ro as Dictionary).get("fx", true) == false) and ro != false)
		"explode":
			return _explode(lua, args)
		"impulse":
			return _impulse(lua, node(_arg(args, 0)), vec(_arg(args, 1)))
		"damage":
			return _damage(lua, node(_arg(args, 0)), _arg(args, 1), str(_arg(args, 2, "")), _arg(args, 3, {}))
		"heal":
			return _heal(node(_arg(args, 0)), _arg(args, 1, 1.0))
		"kill":
			var b =  bleeding_of(node(_arg(args, 0)))
			if b == null or b.dead:
				return false
			var cause_was =  ModScripts.cause_in("script")
			b.die()
			ModScripts.cause_out(cause_was)
			return b.dead
		"teleport":
			var tr: Variant = _arg(args, 2)
			if tr is Dictionary and node(_arg(args, 0)) is RigidBody3D:
				var done: Variant = _teleport(lua, node(_arg(args, 0)), vec(_arg(args, 1)), null)
				ModApiPhys._rotate(lua, node(_arg(args, 0)), tr)
				return done
			return _teleport(lua, node(_arg(args, 0)), vec(_arg(args, 1)), tr if not tr is Dictionary else ModApiPhys.yaw_of(tr))
		"give":
			return _give(lua, node(_arg(args, 0)), str(_arg(args, 1, "")), _arg(args, 2, {}))
		"hud":
			return _show(lua, ModScripts.UI_HUD, "", _arg(args, 0), _arg(args, 1, 3.0), _arg(args, 2))
		"hint":
			return _show(lua, ModScripts.UI_HINT, "", _arg(args, 0), 0.0, _arg(args, 1))
		"label":
			return _show(lua, ModScripts.UI_LABEL, str(_arg(args, 0, "")), _arg(args, 1, ""), 0.0, _arg(args, 2))
	return ModApiExt.run(lua, name, args)


static func _arg(args: Array, i: int, fallback: Variant = null) -> Variant:
	return args[i] if i < args.size() and args[i] != null else fallback


static func _num(v: Variant, fallback: float) -> float:
	if v is int or (v is float and is_finite(float(v))):
		return float(v)
	return fallback


static func vec(v: Variant) -> Variant:
	if v is Vector3:
		return v if (v as Vector3).is_finite() else null
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("x") and d.has("y") and d.has("z"):
			return Vector3(_num(d.x, 0.0), _num(d.y, 0.0), _num(d.z, 0.0))
	if v is Array and (v as Array).size() == 3:
		var a: Array = v
		return Vector3(_num(a[0], 0.0), _num(a[1], 0.0), _num(a[2], 0.0))
	return null


static func node(id: Variant) -> Node:
	if not (id is int) or int(id) <= 0 or not is_instance_id_valid(int(id)):
		return null
	var o =  instance_from_id(int(id))
	if not (o is Node):
		return null
	var n =  o as Node
	if not n.is_inside_tree() or n.is_queued_for_deletion() or n is NpcHands or n is DollPart:
		return null
	if n is Player or n is TrainingDummy or n is RigidBody3D:
		return n
	return null


static func id_of(o: Object) -> Variant:
	if o == null or not is_instance_valid(o):
		return null
	if o is DollPart:
		o = (o as DollPart).ragdoll
	if o is Ragdoll:
		o = (o as Ragdoll).get_parent()
	if o is NpcHands:
		o = (o as NpcHands).npc
	if o == null or not is_instance_valid(o):
		return null
	if o is Player or o is TrainingDummy or o is RigidBody3D:
		return o.get_instance_id()
	return null


static func ids(list: Array) -> Array:
	var out =  []
	for n in list:
		var id: Variant = id_of(n)
		if id != null:
			out.append(id)
	return out


static func players() -> Array[Player]:
	var out: Array[Player] = []
	if not ModScripts.live():
		return out
	if Net.active() and NetPlayers.current != null:
		var peers =  Net.peers.keys()
		peers.sort()
		for peer: int in peers:
			if peer == 1 and Net.dedicated:
				continue
			var p =  NetPlayers.current.player_of(peer)
			if p != null and not out.has(p):
				out.append(p)
		return out
	var p: Variant = ModScripts.world.get("player")
	if p is Player and is_instance_valid(p):
		out.append(p)
	return out


static func join_payload(p: Player) -> Dictionary:
	var peer =  p.peer if Net.active() else 1
	var who: String = str(Net.peers.get(peer, {}).get("name", "")) if Net.active() else ""
	if who == "":
		who = str(ModScripts.names.get(peer, Lang.t("玩家")))
	else:
		ModScripts.names[peer] = who
	return {"player": id_of(p), "peer": peer, "name": who}


static func _local() -> Variant:
	if not ModScripts.live() or Net.dedicated:
		return null
	var p: Variant = ModScripts.world.get("player")
	return id_of(p as Object) if p is Player else null


static func _bodies(kind: String) -> Array:
	var out =  []
	if not ModScripts.live():
		return out
	if kind == "" or kind == "player":
		out.append_array(ids(players()))
	if kind == "" or kind == "npc" or kind == "doll":
		for n in ModScripts.world.get_tree().get_nodes_in_group(DOLLS):
			if n.is_queued_for_deletion():
				continue
			var k: Variant = kind_of(n)
			if kind == "" or k == kind:
				out.append(n.get_instance_id())
	return out


static func kind_of(n: Node) -> Variant:
	if n == null:
		return null
	if n is Player:
		return "player"
	if n is Npc:
		return "npc"
	if n is TrainingDummy:
		return "doll"
	if n is Vehicle:
		return "vehicle"
	if n is MapProp:
		return "prop"
	if n is DroppedWeapon:
		return "weapon"
	return "object"


static func _name(n: Node) -> Variant:
	if n == null:
		return null
	if n is Player:
		return str(join_payload(n as Player).name)
	if n is Npc:
		return (n as Npc).preset
	if n is MapProp:
		return (n as MapProp).kind
	if n is Vehicle:
		return (n as Vehicle).vid
	return str(n.name)


static func display_name(n: Node) -> Variant:
	if n is NpcHands:
		n = (n as NpcHands).npc
	if n == null:
		return null
	if n is Npc:
		var npc =  n as Npc
		return Match.name_of(npc.match_id) if npc.match_id != 0 else Lang.t(NpcProfile.display_name(npc.preset))
	if n is TrainingDummy:
		return SpawnCatalog.display_name(SpawnCatalog.DOLL)
	if n is MapProp:
		return MapProp.display_name((n as MapProp).kind)
	return _name(n)


static func _pos(n: Node) -> Variant:
	var n3 =  n as Node3D
	if n3 == null:
		return null
	if n3 is Player or n3 is TrainingDummy:
		return Bodies.feet(n3)
	return n3.global_position


static func _velocity(n: Node) -> Variant:
	if n == null:
		return null
	if n is RigidBody3D:
		return (n as RigidBody3D).linear_velocity
	var rd =  Bodies.ragdoll_of(n)
	if rd != null and rd.is_any_dynamic() and rd.bodies.has("pelvis"):
		return (rd.bodies["pelvis"] as DollPart).linear_velocity
	return Bodies.velocity(n as Node3D)


static func _mass(n: Node) -> Variant:
	if n is RigidBody3D:
		return (n as RigidBody3D).mass
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return null
	var m =  0.0
	for part in rd.bodies:
		if not rd.free_parts.has(part) and not rd.gone_parts.has(part):
			m += (rd.bodies[part] as DollPart).mass
	return m


static func bleeding_of(n: Node) -> DollBleeding:
	if n is Player:
		return (n as Player).bleeding
	if n is TrainingDummy:
		return (n as TrainingDummy).bleeding
	return null


static func _health(n: Node) -> Variant:
	var b =  bleeding_of(n)
	if b == null:
		return null
	return {"life": clampf(b.life, 0.0, 1.0), "blood": b.blood_ml / DollBleeding.TOTAL_ML, "dead": b.dead, 
		"dying": b.dying, "down": Bodies.down(n), "immortal": b.immortal}


static func _space() -> PhysicsDirectSpaceState3D:
	return ModScripts.world.get_world_3d().direct_space_state if ModScripts.live() else null


static func _ray(from: Vector3, to: Vector3, skip: Array[RID]) -> Dictionary:
	var space =  _space()
	if space == null:
		return {}
	var q =  PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = skip
	return space.intersect_ray(q)


static func _hit_table(hit: Dictionary) -> Dictionary:
	var out =  {"pos": hit.position, "normal": hit.normal, "body": id_of(hit.collider as Object)}
	if hit.collider is DollPart:
		out.part = (hit.collider as DollPart).part_name
	return out


static func _aim(lua: ModLua, n: Node) -> Variant:
	var p =  n as Node3D
	if not (p is Player or p is TrainingDummy):
		return lua.bad("rdb.aim(player)")
	var from =  Bodies.eye(p)
	var dir =  Bodies.view(p).normalized()
	var out =  {"from": from, "dir": dir, "hit": false}
	var hit =  _ray(from, from + dir * AIM_REACH, Bodies.rids(p))
	if not hit.is_empty():
		out.merge(_hit_table(hit), true)
		out.hit = true
	else:
		out.pos = from + dir * AIM_REACH
	return out


static func _raycast(lua: ModLua, args: Array) -> Variant:
	var from: Variant = vec(_arg(args, 0))
	var to: Variant = vec(_arg(args, 1))
	if from == null or to == null:
		return lua.bad("rdb.raycast(from, to, [ignore_id])")
	if (from as Vector3).distance_to(to) > RAY_MAX:
		to = from + ((to as Vector3) - (from as Vector3)).normalized() * RAY_MAX
	var hit =  _ray(from, to, ModApiPhys._skip_of(_arg(args, 2)))
	return null if hit.is_empty() else _hit_table(hit)


static func _spawn(lua: ModLua, args: Array) -> Variant:
	var id =  str(_arg(args, 0, ""))
	var at: Variant = vec(_arg(args, 1))
	if at == null:
		return lua.bad("rdb.spawn(id, pos, [opts])")
	var weapon =  not (SpawnCatalog.is_doll(id) or SpawnCatalog.is_vehicle(id) or MapProp.KINDS.has(id)) and Inventory.weapon_id(id)
	if not (SpawnCatalog.is_doll(id) or SpawnCatalog.is_vehicle(id) or MapProp.KINDS.has(id) or weapon):
		return lua.bad(Lang.t("未找到可生成的对象「%s」") % id)
	if not lua.spend(1.0):
		return lua.bad(Lang.t("生成调用过于频繁"))
	var why =  ModWorld.spawn_full(lua.pack.id, SpawnCatalog.is_doll(id))
	if why != "":
		return lua.bad(why)
	var opts: Dictionary = _arg(args, 2, {}) if _arg(args, 2, {}) is Dictionary else {}
	var yaw =  deg_to_rad(_num(opts.get("yaw"), 0.0))
	var w =  ModScripts.world
	if weapon:
		return _spawn_weapon(lua, id, at, yaw, opts)
	var prof: Variant = ModNpcs.prepare(id, opts)
	if prof is String:
		return lua.bad(str(prof))
	var arm: Variant = ModArmor.ids_of(opts.armor) if opts.has("armor") else []
	if arm is String or arm == null or (opts.has("armor") and not SpawnCatalog.is_doll(id)):
		return lua.bad(Lang.t("未找到盔甲「%s」") % str(arm) if arm is String else "armor = {armor_id…}（仅人偶和 NPC）")
	var node3 =  SpawnCatalog.create(id, w, prof as NpcProfile)
	if node3 == null:
		return lua.bad(Lang.t("未找到可生成的对象「%s」") % id)
	SpawnCatalog.put(node3, id, Transform3D(Basis(Vector3.UP, yaw), at))
	if node3 is TrainingDummy:
		node3.rotation.y = yaw
	var v: Variant = vec(opts.get("velocity"))
	if v != null and node3 is RigidBody3D:
		(node3 as RigidBody3D).linear_velocity = v
	node3.add_to_group(ModWorld.SPAWNED)
	node3.set_meta(&"mod_by", lua.pack.id)
	NetItems.spawned(node3, id, at)
	if not (arm as Array).is_empty() and node3 is TrainingDummy:
		DollArmor.ensure((node3 as TrainingDummy).ragdoll).set_worn(arm)
	ModScripts.spawned(node3, id, null)
	return node3.get_instance_id()


static func _remove(_lua: ModLua, n: Node, with_fx =  true) -> Variant:
	if n == null or n is Player:
		return false
	var n3 =  n as Node3D
	var at =  n3.global_position
	var solid: Array = (n3 as TrainingDummy).ragdoll.bodies.values() if n3 is TrainingDummy and (n3 as TrainingDummy).ragdoll != null else [n3]
	for b in solid:
		if b is CollisionObject3D and is_instance_valid(b):
			(b as CollisionObject3D).collision_layer = 0
			(b as CollisionObject3D).collision_mask = 0
	if with_fx:
		NetItems.deleted(n3, at)
	var fx =  ToolFX.of(n3) if with_fx else null
	if fx != null:
		fx.dematerialize(n3, at)
	else:
		if n3 is TrainingDummy and (n3 as TrainingDummy).ragdoll != null:
			var blood =  BloodFX.of(n3)
			if blood != null:
				blood.clear_bodies((n3 as TrainingDummy).ragdoll.bodies.values())
		n3.queue_free()
	return true


static func _explode(lua: ModLua, args: Array) -> Variant:
	var at: Variant = vec(_arg(args, 0))
	if at == null:
		return lua.bad("rdb.explode(pos, [kind], [opts])")
	var opts =  {}
	var kind =  DEFAULT_BLAST
	if _arg(args, 1) is Dictionary:
		opts = args[1]
		kind = str(opts.get("kind", kind))
	else:
		kind = str(_arg(args, 1, kind))
		if _arg(args, 2) is Dictionary:
			opts = args[2]
	var def =  Blasts.def(kind)
	if def == null:
		return lua.bad(Lang.t("未找到爆炸「%s」") % kind)
	if not lua.spend(1.0):
		return lua.bad(Lang.t("爆炸调用过于频繁"))
	if opts.has("power") or opts.has("radius") or opts.has("push"):
		def = SpawnTune.blast_def(def, clampf(_num(opts.get("power"), def.power), 0.0, def.power * BLAST_POWER_MUL), 
			clampf(_num(opts.get("radius"), def.radius), BLAST_RADIUS.x, BLAST_RADIUS.y), def.fragments, 
			clampf(_num(opts.get("push"), -1.0), -1.0, def.shove() * BLAST_POWER_MUL) if opts.has("push") else -1.0)
	var by =  node(opts.get("by"))
	Explosion.detonate(ModScripts.world, at, def, by)
	return true


static func _impulse(lua: ModLua, n: Node, v: Variant) -> Variant:
	if n == null or v == null:
		return lua.bad("rdb.impulse(id, vec)")
	var j: Vector3 = (v as Vector3).limit_length(IMPULSE_MAX)
	if n is RigidBody3D:
		var rb =  n as RigidBody3D
		if rb.freeze:
			return false
		rb.sleeping = false
		rb.apply_central_impulse(j)
		return true
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return false
	if n is Player:
		var p =  n as Player
		if p.seat != null:
			p.leave_vehicle_now()
		p.ragdoll_ctrl.knock_down()
	elif n is TrainingDummy:
		(n as TrainingDummy).controller.knock_down()
	rd.push_body(j)
	return true


static func _damage(lua: ModLua, n: Node, amount: Variant, part: String, o: Variant) -> Variant:
	var b =  bleeding_of(n)
	if b == null:
		return false
	if not (amount is float or amount is int) or not o is Dictionary:
		return lua.bad("rdb.damage(id, amount, [part], [{cause, weapon, by}])")
	var a =  clampf(float(amount), 0.0, DAMAGE_MAX)
	if a <= 0.0 or b.dead:
		return false
	var d: Dictionary = o
	var by =  node(d.get("by"))
	if by != null:
		ModScripts.blame(b.ragdoll, by)
	var cause_was =  ModScripts.cause_in(str(d.get("cause", "script")).left(32), str(d.get("weapon", "")).left(64))
	if part != "" and b.ragdoll.bodies.has(part):
		b.bruise(part, a, 1.0)
	else:
		b.trauma(a, 0.0)
	ModScripts.cause_out(cause_was)
	return true


static func _heal(n: Node, amount: Variant) -> Variant:
	var b =  bleeding_of(n)
	if b == null or b.dead or b.dying or not b.authority:
		return false
	var a =  clampf(_num(amount, 1.0), 0.0, 1.0)
	b.life = minf(1.0, b.life + a)
	b.blood_ml = minf(DollBleeding.TOTAL_ML, b.blood_ml + a * DollBleeding.TOTAL_ML)
	if a >= 1.0:
		for i in 64:
			if not b.bandage():
				break
	return true


static func _teleport(lua: ModLua, n: Node, at: Variant, yaw: Variant) -> Variant:
	if n == null or at == null:
		return lua.bad("rdb.teleport(id, pos, [yaw])")
	var to: Vector3 = at
	if n is RigidBody3D:
		var rb =  n as RigidBody3D
		rb.global_position = to
		if yaw is float or yaw is int:
			rb.global_basis = Basis(Vector3.UP, deg_to_rad(float(yaw))).scaled(rb.global_basis.get_scale())
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		return true
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return false
	var face: Variant = deg_to_rad(float(yaw)) if yaw is float or yaw is int else null
	if n is Player and (n as Player).seat != null:
		(n as Player).leave_vehicle_now()
	if rd.is_any_dynamic():
		var shift =  to - Bodies.feet(n as Node3D)
		for part in rd.bodies:
			var b: DollPart = rd.bodies[part]
			b.global_position += shift
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
		(n as Node3D).global_position += shift
		return true
	if n is Player:
		var p =  n as Player
		p.global_position = to + Vector3.UP * Player.FOOT_DROP
		if face != null:
			p.yaw = face
		p.velocity = Vector3.ZERO
		NetPlayers.settle(p)
		return true
	var td =  n as TrainingDummy
	td.global_position = to
	if face != null:
		td.rotation.y = face
	return true


static func _spawn_weapon(lua: ModLua, id: String, at: Vector3, yaw: float, opts: Dictionary) -> Variant:
	var full =  DroppedWeapon.full_ammo(id)
	var rounds =  clampi(int(_num(opts.get("ammo"), float(full))), 0, maxi(full, 0))
	var mods =  Gunsmith.clean(id, str(opts.get("build", Gunsmith.LEGACY_DOT if bool(opts.get("optic", false)) else "")))
	var node =  DroppedWeapon.make(id, rounds, mods, ModScripts.world)
	if node == null:
		return lua.bad(Lang.t("未找到可生成的对象「%s」") % id)
	node.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	var v: Variant = vec(opts.get("velocity"))
	if v != null:
		node.linear_velocity = v
	node.set_physics_process(true)
	NetItems.weapon_dropped(node)
	node.add_to_group(ModWorld.SPAWNED)
	node.set_meta(&"mod_by", lua.pack.id)
	ModScripts.spawned(node, id, null)
	return node.get_instance_id()


static func _give(lua: ModLua, n: Node, weapon: String, o: Variant) -> Variant:
	if n is Npc:
		return ModNpcs.give(lua, n as Npc, weapon)
	if not (n is Player) or not o is Dictionary:
		return lua.bad("rdb.give(player | npc, weapon_id, [{build, ammo, count}])")
	var p =  n as Player
	if not Inventory.weapon_id(weapon) and Loadout.SPECIAL.has(weapon):
		if p.is_dead():
			return false
		var cnt =  clampi(int(_num((o as Dictionary).get("count"), 1.0)), 1, 99)
		if Inventory.med_id(weapon):
			return p.kit_ctrl.give_med(weapon, cnt)
		if Inventory.throw_id(weapon):
			return p.kit_ctrl.give_throw(weapon, cnt)
	if not Inventory.weapon_id(weapon):
		return lua.bad(Lang.t("未找到武器「%s」") % weapon)
	if p.is_dead():
		return false
	var d: Dictionary = o
	var b =  str(d.get("build", ""))
	for pid in b.split(Gunsmith.SEP, false):
		if not Gunsmith.options(weapon, Gunsmith.slot_of(pid)).has(pid):
			return lua.bad(Lang.t("配件「%s」不能装在 %s 上（可用配件见 rdb.attachments）") % [pid, weapon])
	var rounds =  int(_num(d.get("ammo"), 9999.0))
	return p.give_weapon(weapon, maxi(rounds, 0), Gunsmith.clean(weapon, b))


static func _show(lua: ModLua, kind: int, key: String, text: Variant, seconds: Variant, who: Variant) -> Variant:
	var target: Node = null
	if who != null:
		target = node(who)
		if not (target is Player):
			return lua.bad(Lang.t("仅可对玩家显示"))
	var t =  str(text if text != null else "").left(HUD_MAX)
	if lua.client:
		ModScripts.show_local(kind, key.left(32), t, clampf(_num(seconds, 3.0), 0.2, 60.0))
		return true
	ModScripts.show(kind, key.left(32), t, clampf(_num(seconds, 3.0), 0.2, 60.0), target)
	return true
