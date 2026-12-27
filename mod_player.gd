class_name ModPlayer
extends RefCounted

const POSES =  {"stand": 0, "crouch": 1, "prone": 2}
const RELOAD_QUIET =  0.6
const TAP_GAP_MS =  900
const RELOAD_WAIT_MS =  1500
const EVENTS =  ["equip", "aim", "reload_start", "reload_done", "empty", "reload_round", "weapon_anim_end", "weapon_anim_event", "stance", "gadget", "inspect", "swing"]
const STANCES =  ["crouch", "prone", "slide", "climb", "swim", "fly", "sprint"]

static var _seen =  {}
static var _blocked =  {}
static var _anims =  {}
static var _tap_at =  {}
static var _reload_from =  {}
static var _reload_wish =  {}
static var _equip_wish =  {}
static var _stance =  {}


static func reset() -> void :
	_seen.clear()
	_blocked.clear()
	_anims.clear()
	_tap_at.clear()
	_reload_from.clear()
	_reload_wish.clear()
	_equip_wish.clear()
	_stance.clear()


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	var a0: Variant = ModApi._arg(args, 0)
	match name:
		"sound_stop":
			return ModSound.stop(lua, a0, ModApi._arg(args, 1))
		"sound_stop_all":
			return ModSound.stop_all(lua, a0)
		"sound_set":
			return ModSound.set_props(lua, a0, ModApi._arg(args, 1))
		"sound_playing":
			return ModSound.playing(lua, a0)
		"sound_info":
			return ModSound.info(lua, a0)
		"sounds":
			return ModSound.list(lua)
		"sound_length":
			return ModSound.length_of(str(a0) if a0 != null else "")
		"sound_groups":
			return ModSound.groups(str(a0) if a0 != null else "")
		"music":
			return ModSound.play_music(lua, args)
		"weapons":
			return _weapons(lua, ModApi.node(a0))
		"equip":
			return _equip(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"reload":
			return _reload(lua, ModApi.node(a0), ModApi._arg(args, 1, true) != false)
		"ads":
			return _override(lua, ModApi.node(a0), "ads", ModApi._arg(args, 1))
		"trigger":
			return _override(lua, ModApi.node(a0), "trigger", ModApi._arg(args, 1))
		"inspect":
			var ip =  _player(lua, ModApi.node(a0), "rdb.inspect(player)")
			if ip == null or not (ip.weapon is FPWeapon) or not (ip.weapon as FPWeapon).can_inspect():
				return false
			_act(ip, ["inspect"])
			return true
		"drop_weapon":
			var dp =  _player(lua, ModApi.node(a0), "rdb.drop_weapon(player)")
			if dp == null or not ItemToss.can_toss(dp, dp.weapon):
				return false
			_act(dp, ["drop"])
			return true
		"weapon_anim":
			return _weapon_anim(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApiExt._opts(args, 2))
		"fire_mode":
			return _fire_mode(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"state":
			return state_of(lua, ModApi.node(a0))
		"stamina":
			return _stamina(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"look":
			return _look(lua, ModApi.node(a0), ModApi._arg(args, 1), ModApi._arg(args, 2))
		"fire":
			return _fire(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"pose":
			return _pose(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"lean":
			return _lean(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"spawned":
			return _spawned(lua, a0)
	return ModApiBasics.run(lua, name, args)


static func _player(lua: ModLua, n: Node, usage: String) -> Player:
	var p =  n as Player
	if p == null:
		lua.bad(usage)
		return null
	return p


static func hands_of(n: Node) -> Player:
	if n is Player:
		return n as Player
	if n is Npc and (n as Npc).hands != null:
		return (n as Npc).hands
	return null


static func kind_of(w: FPItem) -> String:
	if w is FPWeapon:
		return "gun"
	if w is FPGrenade:
		return "grenade"
	if w is FPToolGun:
		return "tool"
	if w is FPKnife or w is FPMelee or w is FPFists:
		return "melee"
	return "item"


static func _weapons(lua: ModLua, n: Node) -> Variant:
	var p =  hands_of(n)
	if p == null:
		return lua.bad("rdb.weapons(player | npc)")
	var out =  []
	for i in p.weapons.size():
		var w: FPItem = p.weapons[i]
		if w == null or w.def == null:
			continue
		var row =  {"slot": i + 1, "id": w.def.id, "name": Loadout.display_name(w.def.id), "held": w == p.weapon, 
			"equipped": w == p.weapon and w.equipped, "kind": kind_of(w)}
		if w is FPWeapon:
			row.ammo = (w as FPWeapon).ammo
			row.mag = int((w as FPWeapon).stats.get("mag", 0))
			row.build = (w as FPWeapon).build
		elif w is FPGrenade:
			row.count = (w as FPGrenade).count
		elif w is FPMed:
			row.count = (w as FPMed).count
		out.append(row)
	return out


static func _act(p: Player, a: Array) -> void :
	if p.role == Player.Role.LOCAL or not Net.active():
		owner_act(p, a)
	elif Net.is_host():
		ModNet.send(ModNet.Op.ACT, a, p)


static func owner_act(me: Player, a: Array) -> void :
	if a.is_empty() or me == null or not is_instance_valid(me):
		return
	var w =  me.weapon
	match str(a[0]):
		"equip":
			var slot =  int(a[1]) if a.size() > 1 and (a[1] is int or a[1] is float) else -1
			var wid =  str(a[2]) if a.size() > 2 and a[2] is String else ""
			if wid != "":
				slot = _slot_of(me, wid)
				if slot < 0:
					_equip_wish[me.get_instance_id()] = [wid, Time.get_ticks_msec() + RELOAD_WAIT_MS]
					return
			if slot < 0:
				if w != null and w.equipped:
					me.select_weapon(me.weapons.find(w))
			elif slot < me.weapons.size() and (me.weapons[slot] != w or not w.equipped):
				me.select_weapon(slot)
		"reload":
			me.reload_weapon()
			if w is FPWeapon and not w.is_reloading():
				_reload_wish[me.get_instance_id()] = Time.get_ticks_msec() + RELOAD_WAIT_MS
		"cancel_reload":
			if w != null and w.is_reloading():
				w._cancel_clip()
		"stop_reload":
			if w is FPWeapon:
				stop_reload(w as FPWeapon)
		"inspect":
			me.inspect_weapon()
		"drop":
			me.drop_weapon()
		"ads":
			me.mod_ads = int(a[1]) if a.size() > 1 else -1
			if me.mod_ads < 0 and w != null:
				w.ads = false
		"trigger":
			me.mod_trigger = int(a[1]) if a.size() > 1 else -1
			if me.mod_trigger < 0 and w != null:
				w.trigger = false
		"pose":
			me.mod_pose = int(a[1]) if a.size() > 1 else -1
		"zoom":
			if w is FPWeapon and a.size() > 1 and (a[1] is float or a[1] is int):
				(w as FPWeapon).set_zoom(float(a[1]))
		"lean":
			me.mod_lean_on = a.size() > 1 and (a[1] is float or a[1] is int)
			me.mod_lean = clampf(float(a[1]), -1.0, 1.0) if me.mod_lean_on else 0.0
		"wanim":
			if w != null and a.size() > 1 and str(a[1]) == "":
				if w.clip != "":
					w._cancel_clip()
			elif w != null and a.size() > 1:
				var wo: Dictionary = a[3] if a.size() > 3 and a[3] is Dictionary else {"force": a.size() > 2 and bool(a[2])}
				play_opts(w, str(a[1]), wo)
		"fmode":
			if w is FPWeapon and a.size() > 1:
				(w as FPWeapon).set_fire_mode(str(a[1]))
		"look":
			if a.size() > 2:
				me.yaw = float(a[1])
				me.pitch = clampf(float(a[2]), - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
		"fire":
			owner_fire(me, a[1] if a.size() > 1 else null)


static func owner_fire(me: Player, at: Variant) -> bool:
	var fw =  me.weapon as FPWeapon
	if fw == null or me.is_dead():
		return false
	return fw.fire_now(at if at is Vector3 else Vector3.INF)


static func _fire(lua: ModLua, n: Node, at: Variant) -> Variant:
	var usage =  "rdb.fire(player, [pos])"
	var p =  _player(lua, n, usage)
	if p == null:
		return false
	var target: Variant = ModApi.vec(at) if at != null else null
	if at != null and target == null:
		return lua.bad(usage)
	if p.role == Player.Role.LOCAL or not Net.active():
		return owner_fire(p, target)
	_act(p, ["fire", target])
	return true


static func _slot_of(p: Player, wid: String) -> int:
	for i in p.weapons.size():
		if p.weapons[i] != null and p.weapons[i].def != null and p.weapons[i].def.id == wid:
			return i
	return -1


static func _retry_equip(p: Player) -> void :
	var iid =  p.get_instance_id()
	var row: Variant = _equip_wish.get(iid)
	if row == null:
		return
	if Time.get_ticks_msec() > int(row[1]):
		_equip_wish.erase(iid)
		return
	var slot =  _slot_of(p, str(row[0]))
	if slot < 0:
		return
	_equip_wish.erase(iid)
	if p.weapons[slot] != p.weapon or not p.weapon.equipped:
		p.select_weapon(slot)


static func apply_forced(p: Player, c: NetCmd) -> void :
	if not _equip_wish.is_empty():
		_retry_equip(p)
	var w =  p.weapon
	if not _reload_wish.is_empty():
		_retry_reload(p)
	if w != null and p.mod_trigger >= 0:
		w.trigger = p.mod_trigger == 1
		c.buttons = (c.buttons & ~ NetCmd.FIRE) | (NetCmd.FIRE if w.trigger else 0)
	if w != null and p.mod_ads >= 0 and not ModArms.has_alt(w):
		w.ads = p.mod_ads == 1
		c.buttons = (c.buttons & ~ NetCmd.ADS) | (NetCmd.ADS if w.ads else 0)
	if p.mod_pose < 0:
		return
	c.buttons &= ~ (NetCmd.CROUCH | NetCmd.PRONE | NetCmd.PRONE_TAP)
	if p.mod_pose == 1:
		c.buttons |= NetCmd.CROUCH
	var want =  p.mod_pose == 2
	if (want and p.prone == Player.Prone.NONE and not p.is_down()) or ( not want and p.prone == Player.Prone.LYING):
		var iid =  p.get_instance_id()
		var now =  Time.get_ticks_msec()
		if now - int(_tap_at.get(iid, - TAP_GAP_MS)) >= TAP_GAP_MS:
			_tap_at[iid] = now
			c.buttons |= NetCmd.PRONE_TAP


static func _retry_reload(p: Player) -> void :
	var iid =  p.get_instance_id()
	if not _reload_wish.has(iid):
		return
	var fw =  p.weapon as FPWeapon
	if fw == null or fw.is_reloading() or Time.get_ticks_msec() > int(_reload_wish[iid]) or fw.ammo >= int(fw.stats.get("mag", 0)):
		_reload_wish.erase(iid)
		return
	p.reload_weapon()


static func _equip(lua: ModLua, n: Node, what: Variant) -> Variant:
	var p =  _player(lua, n, "rdb.equip(player, weapon_id | slot | nil)")
	if p == null or p.is_dead():
		return false
	var slot =  -1
	if what is int or what is float:
		slot = int(what) - 1
		if slot < 0 or slot >= p.weapons.size():
			return false
	elif what is String:
		slot = -1
		for i in p.weapons.size():
			if p.weapons[i] != null and p.weapons[i].def != null and p.weapons[i].def.id == str(what):
				slot = i
				break
		if slot < 0:
			return false
	elif what != null and not (what is bool and not bool(what)):
		return lua.bad("rdb.equip(player, weapon_id | slot | nil)")
	if slot >= 0 and ( not p.weapons[slot].can_draw() or not p.can_hold(p.weapons[slot])):
		return false
	_act(p, ["equip", slot, p.weapons[slot].def.id if slot >= 0 and p.weapons[slot].def != null else ""])
	return true


static func _reload(lua: ModLua, n: Node, start: bool) -> Variant:
	var hp =  hands_of(n)
	if hp == null:
		return lua.bad("rdb.reload(player | npc, [false])")
	var fw =  hp.weapon as FPWeapon
	if not start:
		if fw == null or not fw.is_reloading():
			return false
		stop_reload(fw)
		if hp.role == Player.Role.REMOTE and Net.is_host() and not (hp is NpcHands):
			ModNet.send(ModNet.Op.ACT, ["stop_reload"], hp)
		return true
	if fw == null or not fw.equipped or fw.is_reloading() or fw.ammo >= int(fw.stats.get("mag", 0)):
		return false
	if hp is NpcHands:
		fw.reload()
		return fw.is_reloading()
	_act(hp, ["reload"])
	return true


static func stop_reload(fw: FPWeapon) -> void :
	if not fw.is_reloading():
		return
	if fw._tube() and fw.clip_role in ["reload_port", "reload_start", "reload_shell"]:
		fw._reload_stop = true
	elif fw._tube() and fw.clip_role == "reload_end":
		return
	else:
		fw._cancel_clip()


static func _override(lua: ModLua, n: Node, which: String, v: Variant) -> Variant:
	var p =  _player(lua, n, "rdb.%s(player, true | false | nil)" % which)
	if p == null:
		return false
	var val =  -1 if v == null else (1 if bool(v) else 0)
	if which == "ads":
		p.mod_ads = val
	else:
		p.mod_trigger = val
	_act(p, [which, val])
	return true


static func play_clip(w: FPItem, clip: String, force: bool) -> bool:
	if w == null or w.def == null or not w.def.has_clip(clip) or not w.equipped:
		return false
	if w.clip != "":
		if not force:
			return false
		w._cancel_clip()
	w._play(clip)
	return true


const WANIM_KEYS =  ["force", "layer", "speed", "loop", "block", "from", "next", "weight"]


static func _weapon_anim(lua: ModLua, n: Node, clip: String, o: Dictionary) -> Variant:
	var usage =  "rdb.weapon_anim(player | npc, clip | nil, {force, layer = \"main\" | \"over\", speed, loop, block, from, next, weight})"
	var hp =  hands_of(n)
	if hp == null:
		return lua.bad(usage)
	var w =  hp.weapon
	if w == null or w.def == null:
		return false
	var opts =  {}
	for k: String in WANIM_KEYS:
		if o.has(k):
			opts[k] = o[k]
	if clip != "" and not w.def.has_clip(clip):
		return lua.bad(Lang.t("当前武器没有动画「%s」（列表见 rdb.weapon_info(玩家).clips）") % clip)
	if clip != "" and w is FPWeapon and not spec_of(clip, opts) is Dictionary:
		return lua.bad(usage)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能播放武器动画（仅主机脚本可修改世界）"))
	var ok =  stop_clip(w, str(opts.get("layer", "main"))) if clip == "" else play_opts(w, clip, opts)
	if ok and Net.is_host() and Net.active():
		ModNet.send(ModNet.Op.WANIM, ModLooks.ref(n) + [clip, opts])
	return ok


static func spec_of(clip: String, o: Dictionary) -> Variant:
	var src =  {"clip": clip, "layer": str(o.get("layer", "main"))}
	for k in ["speed", "loop", "block", "from", "next", "weight"]:
		if o.has(k):
			src[k] = o[k]
	var sp: Variant = GunMech.spec(src)
	if sp is Dictionary:
		(sp as Dictionary).clip = clip
	return sp


static func play_opts(w: FPItem, clip: String, o: Dictionary) -> bool:
	if w == null or w.def == null or not w.def.has_clip(clip) or not w.equipped:
		return false
	var force =  bool(o.get("force", false))
	var fw =  w as FPWeapon
	if fw == null:
		return play_clip(w, clip, force)
	var sp: Variant = spec_of(clip, o)
	if not sp is Dictionary:
		return false
	var sd: Dictionary = sp
	if str(sd.get("layer", "main")) == "over":
		return fw.play_spec(sd, "custom")
	if fw.clip != "":
		if not force:
			return false
		fw._cancel_clip()
	return fw.play_spec(sd, "custom")


static func stop_clip(w: FPItem, layer: String) -> bool:
	if layer == "over":
		return w is FPWeapon and (w as FPWeapon).stop_over()
	if w.clip == "":
		return false
	w._cancel_clip()
	return true


static func net_wanim(a: Array) -> void :
	if a.size() < 4 or Net.is_host():
		return
	var hp =  hands_of(ModLooks.resolve(a[0], a[1]))
	if hp == null or hp.weapon == null:
		return
	var o: Dictionary = a[3] if a[3] is Dictionary else {}
	var clip =  str(a[2])
	if clip == "":
		stop_clip(hp.weapon, str(o.get("layer", "main")))
	else:
		o = o.duplicate()
		o.force = true
		play_opts(hp.weapon, clip, o)


static func _fire_mode(lua: ModLua, n: Node, v: Variant) -> Variant:
	var usage =  "rdb.fire_mode(player | npc, [\"semi\" | \"auto\" | \"burst\" | \"pump\" | \"bolt\" | \"lever\" | \"next\" | false])"
	var hp =  hands_of(n)
	if hp == null:
		return lua.bad(usage)
	var fw =  hp.weapon as FPWeapon
	if fw == null or fw.def == null:
		return null
	if v == null:
		return fw.action()
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能切换射击方式（仅主机脚本可修改世界）"))
	var mode =  "" if v is bool and not bool(v) else str(v)
	if mode == "next":
		var list: Array = fw.stats.get("modes", []) if fw.stats.get("modes") is Array else []
		if list.size() < 2:
			return lua.bad(Lang.t("这把枪没有可切换的射击方式：在 weapon.json 写 \"modes\": [\"semi\", \"auto\"]"))
		mode = str(list[(list.find(fw.action()) + 1) % list.size()])
	if not fw.set_fire_mode(mode):
		return lua.bad(Lang.t("这把枪不能切到「%s」（手动上膛需要模型里有上膛动画）") % mode if mode != "" else usage)
	if hp.role == Player.Role.REMOTE and Net.is_host() and not (hp is NpcHands):
		ModNet.send(ModNet.Op.ACT, ["fmode", mode], hp)
	return fw.action()


static func clips_of(w: FPItem) -> Array:
	var out =  []
	if w == null or w.def == null:
		return out
	for c: Variant in w.def.sidecar.get("clips", {}):
		if w.def.has_clip(str(c)):
			out.append(str(c))
	out.sort()
	return out


static func state_of(lua: ModLua, n: Node) -> Variant:
	if n is Player:
		var p =  n as Player
		var w =  p.weapon
		var fw =  w as FPWeapon
		var hv =  Vector3(p.velocity.x, 0.0, p.velocity.z)
		var modded =  p.dance.active() and p.dance.index == Dances.MOD
		return {"grounded": p.is_on_floor(), "crouch": p.crouching, "prone": p.prone != Player.Prone.NONE, "run": p.is_sprinting(), 
			"slide": p.sliding, "fly": p.flying, "swim": p.swimming, 
			"climb": ["", "low", "mid", "high"][p.climb_ctrl.tier()], "dance": p.dance.active() and not modded, 
			"anim": ModAnims.short(p.dance.mod_clip) if modded else "", "down": Bodies.down(p), "dead": p.is_dead(), 
			"vehicle": ModApi.id_of(p.seat.car) if p.seat != null and is_instance_valid(p.seat.car) else null, 
			"stamina": p.stamina.air, "speed": hv.length(), "velocity": p.velocity, "yaw": rad_to_deg(p.yaw), 
			"pitch": rad_to_deg(p.pitch), "weapon": w.def.id if w != null and w.def != null and w.equipped else "", 
			"aiming": w != null and w.ads, "reloading": fw != null and fw.is_reloading(), 
			"lean": p.lean.amount, "speed_mul": p.mod_speed, "jump_mul": p.mod_jump, "god": p.mod_god, 
			"can": {"climb": p.mod_block & ModApiExt.BLOCK_CLIMB == 0, "slide": p.mod_block & ModApiExt.BLOCK_SLIDE == 0, 
				"prone": p.mod_block & ModApiExt.BLOCK_PRONE == 0, "sprint": p.mod_block & ModApiExt.BLOCK_SPRINT == 0}, 
			"forced": {"ads": _forced_name(p.mod_ads), "trigger": _forced_name(p.mod_trigger), 
				"pose": POSES.find_key(p.mod_pose) if p.mod_pose >= 0 else null, "lean": p.mod_lean if p.mod_lean_on else null}}
	var td =  n as TrainingDummy
	if td == null:
		return lua.bad("rdb.state(player | npc | doll)")
	var hw: FPItem = (td as Npc).hands.weapon if td is Npc and (td as Npc).hands != null else null
	var out =  {"down": td.is_down(), "dead": td.bleeding != null and td.bleeding.dead, "anim": ModAnims.short(td.mod_anim), 
		"weapon": hw.def.id if hw != null and hw.def != null and hw.equipped else "", "velocity": Bodies.velocity(td), 
		"yaw": rad_to_deg(td.global_rotation.y)}
	if td is Npc:
		out.merge(ModNpcs.state(td as Npc), true)
	return out


static func _forced_name(v: int) -> Variant:
	return null if v < 0 else v == 1


static func _stamina(lua: ModLua, n: Node, v: Variant) -> Variant:
	var p =  _player(lua, n, "rdb.stamina(player, [0..1])")
	if p == null:
		return null
	if v is float or v is int:
		p.stamina.sync(clampf(float(v), 0.0, 1.0))
	elif v != null:
		return lua.bad("rdb.stamina(player, [0..1])")
	return p.stamina.air


static func _look(lua: ModLua, n: Node, yaw: Variant, pitch: Variant) -> Variant:
	var p =  _player(lua, n, "rdb.look(player, yaw_deg, [pitch_deg])")
	if p == null:
		return false
	if not (yaw is float or yaw is int):
		return lua.bad("rdb.look(player, yaw_deg, [pitch_deg])")
	var y =  deg_to_rad(float(yaw))
	var pt =  deg_to_rad(float(pitch)) if pitch is float or pitch is int else p.pitch
	_act(p, ["look", y, pt])
	return true


static func _pose(lua: ModLua, n: Node, v: Variant) -> Variant:
	var p =  _player(lua, n, "rdb.pose(player, \"stand\" | \"crouch\" | \"prone\" | nil)")
	if p == null:
		return false
	var val =  -1
	if v != null:
		if not POSES.has(str(v)):
			return lua.bad("rdb.pose(player, \"stand\" | \"crouch\" | \"prone\" | nil)")
		val = int(POSES[str(v)])
	p.mod_pose = val
	_act(p, ["pose", val])
	return true


static func _lean(lua: ModLua, n: Node, v: Variant) -> Variant:
	var p =  _player(lua, n, "rdb.lean(player, -1..1 | nil)")
	if p == null:
		return false
	if v != null and not (v is float or v is int):
		return lua.bad("rdb.lean(player, -1..1 | nil)")
	p.mod_lean_on = v != null
	p.mod_lean = clampf(float(v), -1.0, 1.0) if v != null else 0.0
	_act(p, ["lean", p.mod_lean if v != null else null])
	return true


static func _spawned(lua: ModLua, all: Variant) -> Array:
	var out =  []
	if not ModScripts.live():
		return out
	for node in ModScripts.world.get_tree().get_nodes_in_group(ModWorld.SPAWNED):
		if node.is_queued_for_deletion():
			continue
		if (all is bool and bool(all)) or str(node.get_meta(&"mod_by", "")) == lua.pack.id:
			var id: Variant = ModApi.id_of(node)
			if id != null:
				out.append(id)
	return out


static func mods_of(lua: ModLua) -> Array:
	var out =  [lua.pack.id]
	for l: Variant in lua.pack.layers:
		out.append((l as ModPack).id)
	return out


static func anim(lua: ModLua, p: Player, name: String, o: Dictionary) -> Variant:
	var iid =  p.get_instance_id()
	if name == "":
		if _anims.has(iid) or (p.dance.active() and p.dance.index == Dances.MOD):
			_anims.erase(iid)
			ModApiBody.dance(p, -1)
			ModNet.send(ModNet.Op.PANIM, ModLooks.ref(p) + ["", 1.0, true, false, false, INF])
		elif p.dance.active():
			ModApiBody.dance(p, -1)
		return true
	var di =  Dances.index_of_clip(name)
	if di < 0:
		for k in Dances.count():
			if Dances.id_of(k) == name:
				di = k
	if di >= 0:
		ModApiBody.dance(p, di)
		return true
	var clip =  ModAnims.resolve(mods_of(lua), name, p.avatar.anim if p.avatar != null else null)
	if clip == "":
		return lua.bad(Lang.t("未找到动画「%s」（列表见 rdb.anims(玩家)；模组动画放在 anims/ 下）") % name)
	if not p.dance_ready():
		return false
	var args =  ModLooks.ref(p) + [clip, clampf(ModApi._num(o.get("speed"), 1.0), 0.05, 4.0), bool(o.get("loop", false)), 
		bool(o.get("lock", false)), str(o.get("view", "third")) == "first", _dir_of(o.get("dir"))]
	ModNet.send(ModNet.Op.PANIM, args)
	if Net.dedicated:
		net_anim(args)
	_anims[iid] = args
	ModApiBody.dance(p, Dances.MOD)
	return true


static func _dir_of(v: Variant) -> float:
	if v is float or v is int:
		return deg_to_rad(float(v))
	var d: Variant = ModApi.vec(v)
	if d != null and Vector2((d as Vector3).x, (d as Vector3).z).length() > 0.01:
		return atan2( - (d as Vector3).x, - (d as Vector3).z)
	return INF


static func net_anim(a: Array) -> void :
	if a.size() < 7:
		return
	var p =  ModLooks.resolve(a[0], a[1]) as Player
	if p == null:
		return
	var clip =  str(a[2])
	if clip.begins_with(String(ModAnims.LIB) + "/"):
		if not ModAnims.ensure(clip.substr(String(ModAnims.LIB).length() + 1)):
			return
		ModAnims.attach(p.avatar.anim if p.avatar != null else null)
	p.dance.mod_clip = clip
	p.dance.mod_speed = float(a[3])
	p.dance.mod_loop = bool(a[4])
	p.dance.mod_lock = bool(a[5])
	p.dance.mod_first = bool(a[6])
	p.dance.mod_dir = float(a[7]) if a.size() > 7 and (a[7] is float or a[7] is int) else INF


static func anim_done(p: Player, clip: String) -> void :
	_anims.erase(p.get_instance_id())
	ModScripts.body_event("anim_end", p, {"clip": ModAnims.short(clip), "layer": "full"})


static func _poll_stance(p: Player, iid: int, pid: Variant) -> void :
	if not ModScripts.wants("stance"):
		return
	var tier =  p.climb_ctrl.tier()
	var now =  [p.crouching and p.prone == Player.Prone.NONE and not p.sliding, p.prone != Player.Prone.NONE, p.sliding, tier, 
		p.swimming, p.flying, p.is_sprinting()]
	var was: Array = _stance.get(iid, [])
	_stance[iid] = now
	if was.is_empty() or p.is_dead():
		return
	for i in STANCES.size():
		if i == 3:
			if int(now[3]) != int(was[3]):
				ModScripts.emit("stance", {"player": pid, "what": "climb", "on": int(now[3]) > 0, 
					"tier": ["", "low", "mid", "high"][int(now[3]) if int(now[3]) > 0 else int(was[3])]})
		elif bool(now[i]) != bool(was[i]):
			ModScripts.emit("stance", {"player": pid, "what": STANCES[i], "on": bool(now[i])})


static func joined(peer: int) -> void :
	for iid: int in _anims.keys():
		if not is_instance_id_valid(iid):
			_anims.erase(iid)
			continue
		var args: Array = _anims[iid]
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.PANIM, args))


static func melee_hit(w: FPMelee, body: Object, point: Vector3, dir: Vector3) -> bool:
	if not ModScripts.live() or ( not ModScripts.wants("melee_hit") and not ModArms.hooks.has(w.def.id)):
		return true
	var who: Node = (w.player as NpcHands).npc if w.player is NpcHands else w.player
	var e =  {"player": ModApi.id_of(who), "weapon": w.def.id, "body": ModApi.id_of(body), "pos": point, "dir": dir, "attack": w.clip, 
		"part": (body as DollPart).part_name if body is DollPart else ""}
	var r1: Variant = ModScripts.emit("melee_hit", e)
	var r2: Variant = ModArms.call_hook(w.def.id, "hit", e)
	return not ((r1 is bool and not bool(r1)) or (r2 is bool and not bool(r2)))


static func poll() -> void :
	var listening =  false
	for e: String in EVENTS:
		if ModScripts.wants(e):
			listening = true
	if not listening and ModArms.hooks.is_empty():
		if not _seen.is_empty():
			_seen.clear()
		return
	var keep =  {}
	for p in ModApi.players():
		var iid =  p.get_instance_id()
		keep[iid] = true
		var w =  p.weapon
		var fw =  w as FPWeapon
		var held =  w.def.id if w != null and w.def != null and w.equipped and not p.is_dead() else ""
		var now =  [held, held != "" and w.ads, fw != null and fw.is_reloading(), fw.ammo if fw != null else -1, w != null and w.trigger, 
			w.clip if w != null and held != "" else "", fw != null and held != "" and fw.gadget_on, 
			w != null and held != "" and w.is_inspecting(), p.is_sprinting()]
		var was: Array = _seen.get(iid, [])
		_seen[iid] = now
		var pid: Variant = ModApi.id_of(p)
		_poll_stance(p, iid, pid)
		if was.is_empty():
			continue
		if held != "" and held == str(was[0]) and w is FPMelee and str(now[5]) != str(was[5]) and str(now[5]) in (w as FPMelee)._attacks():
			var se =  {"player": pid, "weapon": held, "attack": str(now[5])}
			ModScripts.emit("swing", se)
			ModArms.call_hook(held, "swing", se)
		if held != "" and held == str(was[0]) and was.size() > 8:
			if bool(now[7]) and not bool(was[7]):
				var ie =  {"player": pid, "weapon": held}
				ModScripts.emit("inspect", ie)
				ModArms.call_hook(held, "inspect", ie)
			if bool(now[8]) != bool(was[8]):
				ModArms.call_hook(held, "sprint", {"player": pid, "weapon": held, "on": now[8]})
		if held != "" and held == str(was[0]) and bool(now[6]) != bool(was[6]):
			ModScripts.emit("gadget", {"player": pid, "weapon": held, "on": now[6]})
		if held != str(was[0]):
			if str(was[0]) != "":
				ModArms.call_hook(str(was[0]), "holster", {"player": pid, "weapon": was[0]})
			ModScripts.emit("equip", {"player": pid, "weapon": held, "prev": was[0]})
			if held != "":
				ModArms.call_hook(held, "equip", {"player": pid, "weapon": held, "prev": was[0]})
		if held != "" and bool(now[1]) != bool(was[1]):
			ModScripts.emit("aim", {"player": pid, "weapon": held, "on": now[1]})
			ModArms.call_hook(held, "aim", {"player": pid, "weapon": held, "on": now[1]})
		if bool(now[2]) and not bool(was[2]):
			_reload_from[iid] = int(was[3])
			var e =  {"player": pid, "weapon": held, "ammo": now[3]}
			var stop =  ModScripts.clock < float(_blocked.get(iid, -1.0))
			if not stop:
				var r1: Variant = ModScripts.emit("reload_start", e)
				var r2: Variant = ModArms.call_hook(held, "reload", e)
				stop = (r1 is bool and not bool(r1)) or (r2 is bool and not bool(r2))
			if stop and fw != null:
				_blocked[iid] = ModScripts.clock + RELOAD_QUIET
				fw._cancel_clip()
				if p.role == Player.Role.REMOTE and Net.is_host():
					ModNet.send(ModNet.Op.ACT, ["cancel_reload"], p)
				now[2] = false
		elif not bool(now[2]) and bool(was[2]) and int(now[3]) > int(_reload_from.get(iid, int(now[3]))):
			_reload_from.erase(iid)
			var d =  {"player": pid, "weapon": held, "ammo": now[3]}
			ModScripts.emit("reload_done", d)
			ModArms.call_hook(held, "reload_done", d)
		if bool(now[2]) and bool(was[2]) and held == str(was[0]) and int(now[3]) > int(was[3]):
			var rr =  {"player": pid, "weapon": held, "ammo": now[3], "added": int(now[3]) - int(was[3])}
			ModScripts.emit("reload_round", rr)
			ModArms.call_hook(held, "reload_round", rr)
		if str(was[5]) != "" and str(now[5]) != str(was[5]):
			var ae =  {"player": pid, "weapon": str(was[0]), "clip": str(was[5]), "next": str(now[5])}
			ModScripts.emit("weapon_anim_end", ae)
			ModArms.call_hook(str(was[0]), "anim_end", ae)
		if bool(now[4]) and not bool(was[4]) and fw != null and int(now[3]) == 0 and not bool(now[2]) and not ModArms.infinite(fw):
			var x =  {"player": pid, "weapon": held}
			ModScripts.emit("empty", x)
			ModArms.call_hook(held, "empty", x)
	for iid: int in _seen.keys():
		if not keep.has(iid):
			_seen.erase(iid)
			_stance.erase(iid)
			_reload_from.erase(iid)
