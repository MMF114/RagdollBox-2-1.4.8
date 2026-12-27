class_name ModApiBasics
extends RefCounted

const KICK_TEXT_MAX =  120
const SPLASH_KINDS =  {"body": WaterFX.Kind.BODY, "bullet": WaterFX.Kind.BULLET, "blast": WaterFX.Kind.BLAST, "step": WaterFX.Kind.STEP}


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	var a0: Variant = ModApi._arg(args, 0)
	match name:
		"weapon_stats":
			return ModWeaponStats.run(lua, args)
		"weapon_recoil":
			return ModWeaponFeel.run(lua, "recoil", args)
		"weapon_handling":
			return ModWeaponFeel.run(lua, "handling", args)
		"weapon_scope":
			return ModWeaponFeel.run(lua, "scope", args)
		"weapon_mount":
			return ModWeaponFeel.run(lua, "mount", args)
		"weapon_hold":
			return ModWeaponFeel.run(lua, "hold", args)
		"feel":
			return ModWeaponFeel.feel(lua, args)
		"zoom":
			return ModWeaponFeel.zoom(lua, args)
		"gunsmith":
			return ModGunsmith.run(lua, args)
		"gadget":
			return ModGunsmith.gadget(lua, args)
		"attachments":
			return ModGunsmith.attachments(lua, str(ModApi._arg(args, 0, "")))
		"attachment":
			if args.size() > 1 and args[1] != null:
				return ModWeaponFeel.run(lua, "part", args)
			return ModGunsmith.attachment(lua, str(ModApi._arg(args, 0, "")))
		"headlamp":
			return _headlamp(lua, ModApi.node(a0), args)
		"grab":
			return _grab(lua, ModApi.node(a0), args)
		"turret":
			return _turret(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"board":
			return _board(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"splash":
			return _splash(lua, args)
		"armor":
			return ModArmor.run(lua, args)
		"armors":
			return ModArmor.list()
		"map":
			return _map()
		"kick":
			return _kick(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")))
		"projectile_stop":
			return _projectile_stop(lua, a0, bool(ModApi._arg(args, 1, false)))
		"water":
			var wp: Variant = ModApi.vec(a0)
			if wp == null:
				return lua.bad("rdb.water(pos)")
			var wb =  Waters.body_at(wp as Vector3)
			if wb == null:
				return null
			var top =  wb.surface_y()
			return {"surface": top, "depth": maxf(0.0, top - (wp as Vector3).y), "column": Waters.column_at(ModApi._space(), wp as Vector3)}
		"net_id":
			var nn =  ModApi.node(a0)
			if nn == null:
				return null
			if not Net.active():
				return nn.get_instance_id()
			var nid =  Net.entity_of(nn)
			return nid if nid != 0 else null
		"from_net_id":
			if not (a0 is int or a0 is float):
				return lua.bad("rdb.from_net_id(net_id)")
			if not Net.active():
				return ModApi.id_of(ModApi.node(int(a0)))
			return ModApi.id_of(ModNet.node_of(int(a0)))
		"model_anim", "model_anims", "model_anim_state":
			return ModModelAnim.run(lua, name, args)
	return lua.bad("rdb.%s ?" % name)


static func _map() -> Variant:
	var e: Variant = ModScripts.world.get("map_entry") if ModScripts.live() else null
	var d: Dictionary = e if e is Dictionary else {}
	var id =  str(d.get("id", ""))
	return {"id": id, "name": str(d.get("name", id)), "test": id == MapCatalog.TEST or id == "", 
		"kind": "builtin" if bool(d.get("builtin", false)) else ("workshop" if d.has("workshop") else ("" if id == "" else "custom"))}


static func _kick(lua: ModLua, n: Node, why: String) -> Variant:
	var p =  n as Player
	if p == null:
		return lua.bad("rdb.kick(player, [reason])")
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能移出玩家"))
	if not Net.is_host() or p.peer == 1 or p.role == Player.Role.LOCAL:
		return false
	var text =  why.strip_edges().left(KICK_TEXT_MAX)
	if text == "":
		Net.kick(p.peer, false)
	else:
		Net.kick_for(p.peer, text)
	return true


static func _projectile_stop(lua: ModLua, id_v: Variant, explode: bool) -> Variant:
	if not (id_v is int or id_v is float):
		return lua.bad("rdb.projectile_stop(id, [explode])")
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能移除抛射物"))
	if not ModScripts.live():
		return false
	var n =  ModProjectiles.of(ModScripts.world)
	return n.stop(int(id_v), explode)


static func _headlamp(lua: ModLua, n: Node, args: Array) -> Variant:
	var rd =  Bodies.ragdoll_of(n) if n != null else null
	if rd == null:
		return lua.bad("rdb.headlamp(body, [true | false | \"remove\"])")
	if args.size() < 2 or args[1] == null:
		var lamp0 =  HeadLamp.of(rd)
		return {"worn": lamp0 != null, "on": lamp0 != null and lamp0.on}
	if lua.client:
		return lua.bad(Lang.t("客户端脚本只能读取 rdb.headlamp(body)"))
	var v: Variant = args[1]
	if v is String and str(v) == "remove":
		HeadLamp.remove(rd)
		return true
	if not v is bool:
		return lua.bad("rdb.headlamp(body, [true | false | \"remove\"])")
	var lamp =  HeadLamp.ensure(rd, n as Node3D)
	if lamp == null:
		return false
	if lamp.on != bool(v):
		lamp.set_on(bool(v), true)
		NetLamp.changed(rd)
	return true


static func _grab(lua: ModLua, n: Node, args: Array) -> Variant:
	var usage =  "rdb.grab(player, [body, [part] | false])"
	var p =  n as Player
	if p == null:
		return lua.bad(usage)
	var g =  p.grab
	if args.size() < 2 or args[1] == null:
		if g == null or not g.holding():
			return null
		return ModApi.id_of(g.grip.part if g.grip != null else g.prop.body)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本只能读取 rdb.grab(player)"))
	if args[1] is bool:
		if bool(args[1]):
			return lua.bad(usage)
		if g == null or ( not g.holding() and not p.haul.active()):
			return false
		g.release()
		return true
	var target =  ModApi.node(args[1])
	if target == null or target == p or g == null or p.is_down() or Bodies.dead(p):
		return false if target != null else lua.bad(usage)
	var c: Object = null
	var at =  Vector3.ZERO
	var rd =  Bodies.ragdoll_of(target) if not (target is RigidBody3D) else null
	if rd != null:
		var want =  str(ModApi._arg(args, 2, ""))
		if want == "":
			var hand =  p.camera.global_position
			var best =  INF
			for k: String in rd.bodies:
				if rd.gone_parts.has(k):
					continue
				var d =  (rd.bodies[k] as Node3D).global_position.distance_squared_to(hand)
				if d < best:
					best = d
					want = k
		if not rd.bodies.has(want) or rd.gone_parts.has(want):
			return lua.bad(Lang.t("没有部位「%s」") % want)
		c = rd.bodies[want]
	elif target is RigidBody3D:
		c = target
	else:
		return false
	at = (c as Node3D).global_position
	if g.holding():
		g.release()
	return g.take(c, at, true)


static func _turret(lua: ModLua, n: Node, o: Variant) -> Variant:
	var t =  n as PropTurret
	if t == null:
		return lua.bad("rdb.turret(turret, [{on, faction}])")
	if o != null:
		if lua.client:
			return lua.bad(Lang.t("客户端脚本只能读取 rdb.turret(turret)"))
		if not o is Dictionary:
			return lua.bad("rdb.turret(turret, [{on, faction}])")
		var d: Dictionary = o
		if d.has("faction"):
			var f =  str(d.faction)
			if f == "any":
				t.set_faction(PropTurret.ANY)
			elif ModApiExt.FACTIONS.has(f):
				t.set_faction(int(ModApiExt.FACTIONS[f]))
			else:
				return lua.bad("faction = any | none | civil | militia | police | gang | zombie")
		if d.has("on") and bool(d.on) != t.on:
			t.use(null)
	return {"on": t.on, "faction": "any" if t.faction == PropTurret.ANY else ModNpcs.faction_name(t.faction), 
		"health": t.health / PropTurret.MAX_HP, "target": ModApi.id_of(NpcEvents.who(t.target)) if is_instance_valid(t.target) else null}


static func _board(lua: ModLua, n: Node, text: Variant) -> Variant:
	var b =  n as PropBoard
	if b == null:
		return lua.bad("rdb.board(board, [text])")
	if text == null:
		return b.text
	if lua.client:
		return lua.bad(Lang.t("客户端脚本只能读取 rdb.board(board)"))
	var t =  PropBoard.clean(str(text))
	if t != b.text:
		b.set_text(t)
		NetItems.board_changed(b)
	return t


static func _splash(lua: ModLua, args: Array) -> Variant:
	var at: Variant = ModApi.vec(ModApi._arg(args, 0))
	if at == null:
		return lua.bad("rdb.splash(pos, [strength], [\"body\" | \"bullet\" | \"blast\" | \"step\"])")
	var kind =  str(ModApi._arg(args, 2, "body"))
	if not SPLASH_KINDS.has(kind):
		return lua.bad("kind = body | bullet | blast | step")
	if Waters.body_at(at as Vector3, 1.0) == null:
		return false
	if not lua.spend(0.5, "fx"):
		return lua.bad(Lang.t("特效调用过于频繁"))
	var a =  [at, clampf(ModApi._num(ModApi._arg(args, 1), 1.0), 0.0, 2.0), kind]
	if lua.client:
		splash_now(a)
	else:
		ModNet.send(ModNet.Op.SPLASH, a)
	return true


static func splash_now(a: Array) -> void :
	if a.size() < 3 or not a[0] is Vector3 or not ModScripts.live():
		return
	var kind: int = int(SPLASH_KINDS.get(str(a[2]), WaterFX.Kind.BODY))
	WaterFX.splash_at(ModScripts.world, a[0], clampf(float(a[1]) if (a[1] is float or a[1] is int) else 1.0, 0.0, 2.0), Vector3.ZERO, kind)
