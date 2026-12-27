class_name ModNet
extends RefCounted

enum Op{FX, SOUND, SHAKE, FOV, MOVE, LAUNCH, ENV, PANEL, CLOSE, IMAGE, BAR, MSG, SAY, AMMO, ROPE, UNROPE, CLEAR, SHOT, 
	ATTACH, DETACH, HIDE, TEXT3D, LIGHT, FFX, DECAL, TINT, SCALE, SHAPES, ANIM, DANCE, GORE, CAM, SCREEN, ENV_RESET, 
	TIME, GHOST, PROGRESS, TEXT, SPRITE, GUI, PROJ, PROJ_END, SND, SND_SET, SND_STOP, ACT, PANIM, STATS, NPC_ARM, SPLASH, FEEL, BEAM, WANIM, MANIM, 
	LAYER, MOVES}
enum Wish{UI, MSG, LOOK, KEYS, ALT}

const DATA_MAX =  16 * 1024
const HUD_OPS =  [Op.IMAGE, Op.BAR]
const HUD_GAP_MS =  50

static var sent =  0
static var held_back =  0
static var got =  0
static var shots =  0
static var env =  {}
static var ropes =  {}
static var _last =  {}
static var _held =  {}
static var _sent_at =  {}


static func start() -> void :
	env = {}
	ropes = {}
	_last = {}
	_held = {}
	_sent_at = {}
	ModLooks.start()
	if Net.is_host():
		Net.on(Net.Msg.MOD_WISH, _on_wish)
	elif Net.is_client():
		Net.on(Net.Msg.MOD_DO, _on_do)


static func pack(data: Variant) -> PackedByteArray:
	return var_to_bytes(data)


static func unpack(bytes: PackedByteArray, cap =  DATA_MAX) -> Variant:
	if bytes.size() > cap or bytes.size() < 4:
		return null
	var v: Variant = bytes_to_var(bytes)
	return _no_nan_keys(v, 0) if _has_nan_key(v, 0) else v


static func _has_nan_key(v: Variant, depth: int) -> bool:
	if depth > 32:
		return false
	if v is Dictionary:
		for k: Variant in v:
			if (k is float and is_nan(k)) or _has_nan_key(v[k], depth + 1):
				return true
	elif v is Array:
		for x: Variant in v:
			if _has_nan_key(x, depth + 1):
				return true
	return false


static func _no_nan_keys(v: Variant, depth: int) -> Variant:
	if depth > 32:
		return null
	if v is Dictionary:
		var out =  {}
		for k: Variant in v:
			if not (k is float and is_nan(k)):
				out[k] = _no_nan_keys(v[k], depth + 1)
		return out
	if v is Array:
		var out =  []
		for x: Variant in v:
			out.append(_no_nan_keys(x, depth + 1))
		return out
	return v


static func peer_of(who: Node) -> int:
	if who is Player and Net.active():
		return (who as Player).peer
	return 1


static func local_player() -> Player:
	var p: Variant = ModScripts.world.get("player") if ModScripts.live() else null
	return p as Player if p is Player and is_instance_valid(p) else null


static func send(op: int, args: Array, who: Node = null) -> void :
	var peer =  peer_of(who) if who != null else 0
	if Net.is_host() and peer != 1:
		var bytes =  pack(args)
		if bytes.size() <= DATA_MAX:
			if op in HUD_OPS and args.size() >= 2:
				_hud(peer, op, "%s/%s" % [args[0], args[1]], bytes)
			else:
				_write(peer, op, bytes)
		else:
			_too_big(bytes.size())
	if peer == 0 or peer == 1 or not Net.active():
		apply(op, args)


static func _too_big(size: int) -> void :
	ModLua.report(Lang.t("同步数据 %d KB 超过上限 %d KB，其他玩家收不到这次调用") % [ceili(size / 1024.0), DATA_MAX / 1024])


static func _write(peer: int, op: int, bytes: PackedByteArray) -> void :
	var w =  NetWriter.new(Net.Msg.MOD_DO)
	w.u8(op)
	w.blob(bytes)
	sent += 1
	if peer == 0:
		Net.send_all(w.bytes(), true)
	else:
		Net.send_to(peer, w.bytes(), true)


static func _hud(peer: int, op: int, key: String, bytes: PackedByteArray) -> void :
	if peer == 0:
		for hk: String in _held.keys():
			if (_held[hk] as Array)[3] == key:
				_held.erase(hk)
		for p: int in _last:
			if p != 0:
				(_last[p] as Dictionary).erase(key)
	else:
		if _held.has("0|" + key):
			_put("0|" + key, _held["0|" + key])
		if _last.has(0):
			(_last[0] as Dictionary).erase(key)
	var pk =  "%d|%s" % [peer, key]
	var seen: Dictionary = _last.get(peer, {})
	if seen.get(key) == bytes:
		_held.erase(pk)
		held_back += 1
		return
	if Time.get_ticks_msec() - int(_sent_at.get(pk, - HUD_GAP_MS)) < HUD_GAP_MS:
		_held[pk] = [peer, op, bytes, key]
		held_back += 1
		return
	_put(pk, [peer, op, bytes, key])


static func _put(pk: String, row: Array) -> void :
	_held.erase(pk)
	var peer: int = row[0]
	var seen: Dictionary = _last.get(peer, {})
	seen[row[3]] = row[2]
	_last[peer] = seen
	_sent_at[pk] = Time.get_ticks_msec()
	_write(peer, row[1], row[2])


static func flush() -> void :
	if _held.is_empty():
		return
	var now =  Time.get_ticks_msec()
	for pk: String in _held.keys():
		if now - int(_sent_at.get(pk, 0)) >= HUD_GAP_MS:
			_put(pk, _held[pk])


static func _forget(peer: int) -> void :
	_last.erase(peer)
	var tag =  "%d|" % peer
	for pk: String in _held.keys():
		if pk.begins_with(tag):
			_held.erase(pk)
	for pk: String in _sent_at.keys():
		if pk.begins_with(tag):
			_sent_at.erase(pk)


static func wish(op: int, args: Array) -> void :
	if Net.is_client():
		var bytes =  pack(args)
		if bytes.size() > DATA_MAX:
			_too_big(bytes.size())
			return
		var w =  NetWriter.new(Net.Msg.MOD_WISH)
		w.u8(op)
		w.blob(bytes)
		Net.send_server(w.bytes(), true)
		return
	_wished(1, op, args)


static func net_id(n: Node) -> int:
	return Net.entity_of(n) if n != null else 0


static func node_of(id: int) -> Node3D:
	var e: NetEntity = Net.entities.get(id)
	if e == null or not e.alive():
		return null
	return e.node as Node3D


static func _on_do(_from: int, r: NetReader) -> void :
	if not ModScripts.host_modded():
		return
	var op =  r.u8()
	var data: Variant = unpack(r.blob(), ModGui.NET_MAX if op == Op.GUI else DATA_MAX)
	if not r.ok or not data is Array:
		return
	got += 1
	apply(op, data)


static func _on_wish(from: int, r: NetReader) -> void :
	var op =  r.u8()
	var data: Variant = unpack(r.blob())
	if not r.ok or not data is Array:
		return
	_wished(from, op, data)


static func _wished(from: int, op: int, a: Array) -> void :
	var p: Player = local_player() if from == 1 else (NetPlayers.current.player_of(from) if NetPlayers.current != null else null)
	if p == null or a.size() < 3:
		return
	match op:
		Wish.UI:
			if a.size() >= 4:
				ModScripts.ui_event(str(a[0]), false, str(a[1]), str(a[2]), a[3], p, a[4] if a.size() > 4 and a[4] is Dictionary else {})
		Wish.MSG:
			ModScripts.message(str(a[0]), false, str(a[1]), a[2], p)
		Wish.LOOK:
			ModCam.got_look(p, a)
		Wish.KEYS:
			ModCam.got_keys(p, a)
		Wish.ALT:
			ModArms.wished_alt(p, a)


static func _s(a: Array, i: int, fallback: String = "") -> String:
	return str(a[i]) if i < a.size() and a[i] != null else fallback


static func _f(a: Array, i: int, fallback: float) -> float:
	return float(a[i]) if i < a.size() and (a[i] is float or a[i] is int) else fallback


static func _v(a: Array, i: int, fallback: Vector3) -> Vector3:
	return a[i] if i < a.size() and a[i] is Vector3 else fallback


static func apply(op: int, a: Array) -> void :
	if not ModScripts.live() or Net.dedicated:
		return
	var w =  ModScripts.world
	var me =  local_player()
	match op:
		Op.FX:
			var c: Color = a[4] if a.size() > 4 and a[4] is Color else Color.WHITE
			ModFX.burst(w, _s(a, 0), _v(a, 1, Vector3.ZERO), _v(a, 2, Vector3.UP), _f(a, 3, 1.0), c)
		Op.SOUND:
			var g =  _s(a, 0)
			if ModContent.sound_exists(g):
				var reach =  _s(a, 4, "hit")
				Sfx.play_point(w, _v(a, 1, Vector3.ZERO), g, _f(a, 2, 0.0), reach if Sfx.RANGES.has(reach) else "hit", _f(a, 3, 1.0))
		Op.SHAKE:
			if me != null:
				me.shake.add(clampf(_f(a, 0, 0.2), 0.0, ViewShake.MAX))
		Op.FOV:
			ModCam.fov_to(clampf(_f(a, 0, 0.0), 0.0, 150.0), _f(a, 1, 0.0))
		Op.MOVE:
			if me != null and not Net.is_host():
				me.mod_speed = clampf(_f(a, 0, 1.0), 0.0, ModApiExt.MOVE_MAX)
				me.mod_jump = clampf(_f(a, 1, 1.0), 0.0, ModApiExt.MOVE_MAX)
				me.mod_fall = clampf(_f(a, 2, 0.0), 0.0, ModApiExt.FALL_RANGE.y)
				me.mod_hard_land = clampf(_f(a, 3, 0.0), 0.0, ModApiExt.FALL_RANGE.y)
				me.mod_block = int(_f(a, 4, 0.0)) & 15
				me.set_motion(ModApiExt.clean_motion(a[5]) if a.size() > 5 and a[5] is Dictionary else {})
		Op.LAUNCH:
			if me != null and not Net.is_host():
				me.launch(_v(a, 0, Vector3.ZERO))
		Op.ENV:
			if a.size() > 0 and a[0] is Dictionary:
				env.merge(a[0], true)
				ModWorld.apply_env(a[0])
				if (a[0] as Dictionary).get("hour") is float:
					ModWorld.hour = float(a[0].hour)
		Op.PANEL:
			if a.size() >= 3 and a[2] is Dictionary:
				ModUI.open(_s(a, 0), false, _s(a, 1), a[2])
		Op.CLOSE:
			ModUI.close(_s(a, 0), false, _s(a, 1))
		Op.IMAGE:
			ModUI.image(_s(a, 0), _s(a, 1), _s(a, 2), a[3] if a.size() > 3 and a[3] is Dictionary else {})
		Op.BAR:
			ModUI.bar(_s(a, 0), _s(a, 1), a[2] if a.size() > 2 else null, a[3] if a.size() > 3 and a[3] is Dictionary else {})
		Op.MSG:
			ModScripts.message(_s(a, 0), true, _s(a, 1), a[2] if a.size() > 2 else null, null)
		Op.SAY:
			var n: Node3D = null
			if Net.is_client():
				n = node_of(int(a[0]) if a.size() > 0 and a[0] is int else 0)
			elif a.size() > 3 and a[3] is int and is_instance_id_valid(int(a[3])):
				n = instance_from_id(int(a[3])) as Node3D
			if n != null:
				ModWorld.bubble(n, _s(a, 1), _f(a, 2, 3.0))
		Op.AMMO:
			var aslot =  int(_f(a, 1, -1.0))
			var aw: FPItem = me.weapons[aslot] if me != null and aslot >= 0 and aslot < me.weapons.size() else (me.weapon if me != null else null)
			if aw is FPWeapon:
				var fw =  aw as FPWeapon
				var n =  int(_f(a, 0, -1.0))
				if n < 0:
					fw.restock()
				else:
					fw.set_ammo(n)
		Op.ROPE:
			ropes[int(_f(a, 0, 0.0))] = a
			ModWorld.rope_look(a)
		Op.UNROPE:
			ropes.erase(int(_f(a, 0, 0.0)))
			ModWorld.unrope_look(int(_f(a, 0, 0.0)))
		Op.CLEAR:
			ModUI.clear_mod(_s(a, 0))
		Op.SHOT:
			_shot(w, a)
		Op.ATTACH:
			ModLooks.attach(a)
		Op.DETACH:
			ModLooks.detach(a)
		Op.HIDE:
			ModLooks.hide(a)
		Op.TEXT3D:
			ModLooks.text3d(a)
		Op.LIGHT:
			ModLooks.light(a)
		Op.FFX:
			ModLooks.follow_fx(a)
		Op.DECAL:
			ModLooks.decal(a)
		Op.TINT:
			ModLooks.tint(a)
		Op.SCALE:
			ModLooks.rescale(a)
		Op.SHAPES:
			ModLooks.shapes(a)
		Op.ANIM:
			ModLooks.anim(a)
		Op.DANCE:
			if me != null and not Net.is_host():
				me.dance.request(int(_f(a, 0, -1.0)))
		Op.GORE:
			ModLooks.gore(a)
		Op.CAM:
			ModCam.apply(a)
		Op.SCREEN:
			ModCam.screen(a[0] if a.size() > 0 and a[0] is Dictionary else {})
		Op.ENV_RESET:
			env.clear()
			ModWorld.restore_env()
		Op.TIME:
			if Net.is_client():
				ModWorld.apply_time(_f(a, 0, 12.0))
		Op.GHOST:
			if Net.is_client():
				ModApiPhys.ghost_local(ModLooks.resolve(a[0], a[1]), bool(a[2]))
		Op.PROGRESS:
			ModUI.progress(_s(a, 0), a[1] if a.size() > 1 and a[1] is Dictionary else {})
		Op.GUI:
			ModGui.net_apply(a)
		Op.PROJ:
			ModProjectiles.remote(a)
		Op.PROJ_END:
			ModProjectiles.remote_end(a)
		Op.SPRITE:
			ModLooks.sprite(a)
		Op.TEXT:
			ModUI.text(_s(a, 0), _s(a, 1), a[2] if a.size() > 2 and a[2] is String else "", a[3] if a.size() > 3 and a[3] is Dictionary else {})
		Op.SND:
			ModSound.net_play(a)
		Op.SND_SET:
			ModSound.net_set(a)
		Op.SND_STOP:
			ModSound.net_stop(a)
		Op.ACT:
			if me != null:
				ModPlayer.owner_act(me, a)
		Op.PANIM:
			ModPlayer.net_anim(a)
		Op.BEAM:
			if a.size() >= 2 and a[0] is Vector3 and a[1] is Vector3:
				GunBeam.draw(w, a[0], a[1], a[2] if a.size() > 2 and a[2] is Dictionary else {})
		Op.WANIM:
			ModPlayer.net_wanim(a)
		Op.STATS:
			if Net.is_client():
				ModWeaponStats.net_apply(a)
		Op.NPC_ARM:
			if Net.is_client():
				ModNpcs.net_arm(a)
		Op.SPLASH:
			ModApiBasics.splash_now(a)
		Op.FEEL:
			if Net.is_client():
				ModWeaponFeel.net_apply(a)
		Op.MANIM:
			ModModelAnim.net_apply(a)
		Op.LAYER:
			ModBodyAnim.net_layer(a)
		Op.MOVES:
			ModBodyAnim.net_moves(a)


static func _shot(w: Node3D, a: Array) -> void :
	var weapon =  _s(a, 3, "AK47")
	if not FPWeapon.STATS.has(weapon):
		return
	shots += 1
	var stats: Dictionary = FPWeapon.STATS[weapon]
	var from =  _v(a, 0, Vector3.ZERO)
	var dir =  _v(a, 1, Vector3.FORWARD).normalized()
	var fx =  WeaponFX.of(w)
	if Net.is_client():
		fx.fire_round(from, dir, {}, float(stats.tracer_speed), FPWeapon.tracer_of(stats), 0.0, 
			float(stats.impulse) / FPWeapon.RIFLE_IMPULSE, FPWeapon.RANGE, _f(a, 2, FPWeapon.RANGE))
		FPWeapon.visual_of(w, stats, from, dir, _f(a, 2, FPWeapon.RANGE))
		if a.size() > 6 and a[6] is Array:
			for ray: Variant in (a[6] as Array).slice(0, ModApiExt.PELLETS_MAX):
				if ray is Array and (ray as Array).size() >= 2 and ray[0] is Vector3:
					fx.fire_round(from, (ray[0] as Vector3).normalized(), {}, float(stats.tracer_speed), FPWeapon.tracer_of(stats), 0.0, 
						float(stats.impulse) / FPWeapon.RIFLE_IMPULSE, FPWeapon.RANGE, _f(ray, 1, FPWeapon.RANGE))
					FPWeapon.visual_of(w, stats, from, (ray[0] as Vector3).normalized(), _f(ray, 1, FPWeapon.RANGE))
	if a.size() > 5 and bool(a[5]):
		fx.muzzle_smoke(from, dir, Vector3.ZERO, float(stats.get("smoke", 1.0)))
		fx.muzzle_sparks(from, dir, Vector3.ZERO, randi_range(1, 3))
		ModFX.of(w).flash(from + dir * 0.1, Color(1.0, 0.72, 0.38), float(stats.get("flash_light", 5.0)), 5.0, 0.06)
	if a.size() > 4 and bool(a[4]):
		var group =  str((FPWeapon.SOUNDS.get(weapon, {}) as Dictionary).get("fire", ""))
		if group != "":
			Sfx.play_point(w, from, group, 0.0, "gunshot")


static func left(peer: int) -> void :
	_forget(peer)


static func joined(peer: int) -> void :
	ModGui.joined(peer)
	_forget(peer)
	_last.erase(0)
	if not env.is_empty():
		var e =  env.duplicate()
		Net.join_push(peer, func() -> PackedByteArray: return _do_bytes(Op.ENV, [e]))
	for id: int in ropes:
		var row: Array = ropes[id]
		Net.join_push(peer, func() -> PackedByteArray: return _do_bytes(Op.ROPE, row))
	ModLooks.joined(peer)
	ModModelAnim.joined(peer)
	ModSound.joined(peer)
	ModPlayer.joined(peer)
	ModBodyAnim.joined(peer)
	ModWeaponStats.joined(peer)
	ModWeaponFeel.joined(peer)
	ModNpcs.joined(peer)


static func _do_bytes(op: int, args: Array) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.MOD_DO)
	w.u8(op)
	w.blob(pack(args))
	return w.bytes()
