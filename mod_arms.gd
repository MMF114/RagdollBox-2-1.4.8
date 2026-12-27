class_name ModArms
extends RefCounted

const MODES =  ["bullet", "projectile", "script"]
const ALT_GAP_MS =  40
const PROJ_NUM =  {"speed": [0.0, 1000.0], "gravity": [-10.0, 10.0], "drag": [0.0, 20.0], "life": [0.05, 60.0], 
	"radius": [0.0, 1.0], "damage": [0.0, 10.0], "power": [0.0, 5.0], "impulse": [0.0, 5000.0], "bounce": [0.0, 1.0], 
	"fuse": [0.0, 60.0], "size": [0.01, 10.0], "glow": [0.0, 20.0], "trail_gap": [0.01, 1.0], "trail_scale": [0.05, 10.0], 
	"stick_time": [0.0, 120.0], "blast_power": [0.0, 2000.0], "blast_radius": [0.1, 60.0], "inherit": [0.0, 1.0], 
	"spin": [-100.0, 100.0]}
const PROJ_BOOL =  ["bullet", "stick", "explode_on_end", "hit_owner", "spawn_inherit"]
const PROJ_STR =  ["model", "explode", "trail", "impact_fx", "tag", "color", "prop", "weapon"]
const THROW_NUM =  {"fuse": [0.0, 120.0], "speed": [0.0, 80.0], "lift": [-20.0, 40.0], "lob_speed": [0.0, 60.0], "lob_lift": [-20.0, 40.0], 
	"radius": [0.01, 1.0], "mass": [0.01, 50.0], "bounce": [0.0, 1.0], "friction": [0.0, 1.0], "count": [1.0, 99.0], "spin": [0.0, 60.0], 
	"arm": [0.0, 5.0], "damp": [0.0, 20.0]}
const THROW_BOOL =  ["impact", "stick"]
const MED_NUM =  {"heal": [0.0, 1.0], "blood": [0.0, 1.0], "limbs": [0.0, 1.0], "stamina": [0.0, 1.0], "bandage": [0.0, 64.0]}
const MED_RESERVED =  ["foley", "drop"]

static var SPECS =  {}
static var hooks =  {}
static var _alt_at =  {}


static func reset_hooks() -> void :
	hooks.clear()
	_alt_at.clear()


static func spec_of(id: String) -> Dictionary:
	return SPECS.get(id, {})


static func mode_of(w: FPItem) -> String:
	if w == null or w.def == null:
		return "bullet"
	return str((SPECS.get(w.def.id, {}) as Dictionary).get("mode", "bullet"))


static func takes(w: FPItem) -> bool:
	return mode_of(w) != "bullet"


static func infinite(w: FPItem) -> bool:
	return w != null and w.def != null and bool((SPECS.get(w.def.id, {}) as Dictionary).get("infinite", false))


static func has_alt(w: FPItem) -> bool:
	return w != null and w.def != null and bool((SPECS.get(w.def.id, {}) as Dictionary).get("alt", false))


static func parse(p: ModPack, dir: String, key: String, v: Variant, w: Dictionary) -> String:
	match key:
		"mode":
			if not str(v) in MODES:
				return "mode = " + " | ".join(MODES)
			w.mode = str(v)
		"alt", "infinite":
			w[key] = bool(v)
		"med":
			if not v is Dictionary:
				return Lang.t("med 必须是一个对象")
			var md =  {}
			var merr =  _med(v, md)
			if merr != "":
				return "med: " + merr
			w.med = md
		"throw":
			if not v is Dictionary:
				return Lang.t("throw 必须是一个对象")
			var tw =  {}
			var terr =  _throw(p, dir, v, tw)
			if terr != "":
				return "throw: " + terr
			w.throw = tw
		"projectile":
			if not v is Dictionary:
				return Lang.t("projectile 必须是一个对象")
			var out =  {}
			var err =  projectile(p, dir, v, out)
			if err != "":
				return "projectile: " + err
			w.projectile = out
	return ""


static func _throw(p: ModPack, dir: String, src: Dictionary, out: Dictionary) -> String:
	for k: Variant in src:
		var key =  str(k)
		var v: Variant = src[k]
		if THROW_NUM.has(key):
			if not (v is float or v is int):
				return Lang.t("%s 必须是数字") % key
			var r: Array = THROW_NUM[key]
			out[key] = clampf(float(v), float(r[0]), float(r[1]))
		elif key in THROW_BOOL:
			out[key] = bool(v)
		elif key == "model":
			var f =  p.path(dir.path_join(str(v))) if p != null else ""
			if f == "" or not FileAccess.file_exists(f):
				return Lang.t("未找到文件 %s") % str(v)
			out.model = f
		elif key == "explosion":
			if str(v) != "" and Blasts.resolve(str(v), "") == null and not ModContent.explosions.has(str(v)):
				return Lang.t("未找到爆炸「%s」") % str(v)
			out.explosion = str(v)
		elif key == "sound":
			out.sound = str(v)
		elif p != null:
			p.warn(Lang.t("throw：未知字段 %s") % key)
	return ""


static func _med(src: Dictionary, out: Dictionary) -> String:
	var fx =  {}
	for k: Variant in src:
		var key =  str(k)
		var v: Variant = src[k]
		match key:
			"consume":
				out.consume = str(v)
			"count":
				if not (v is float or v is int):
					return Lang.t("count 必须是数字")
				out.count = clampi(int(v), 1, 99)
			"effects":
				if not v is Dictionary:
					return "effects = {事件名 = {heal, blood, limbs, stamina, painkiller, bandage}}"
				for step: Variant in v:
					if str(step) in MED_RESERVED or not RegEx.create_from_string("^[a-z0-9_]{1,32}$").search(str(step)):
						return Lang.t("effects 的事件名「%s」无效") % str(step)
					var e: Variant = (v as Dictionary)[step]
					if not e is Dictionary:
						return Lang.t("effects.%s 必须是一个对象") % str(step)
					var row =  {}
					for ek: Variant in e:
						var ev: Variant = (e as Dictionary)[ek]
						if MED_NUM.has(str(ek)):
							if not (ev is float or ev is int or ev is bool):
								return Lang.t("effects.%s.%s 必须是数字") % [str(step), str(ek)]
							var r: Array = MED_NUM[str(ek)]
							row[str(ek)] = clampf(float(ev) if not ev is bool else (r[1] if bool(ev) else 0.0), float(r[0]), float(r[1]))
						elif str(ek) == "painkiller":
							row.painkiller = bool(ev)
						else:
							return Lang.t("effects.%s：未知字段 %s") % [str(step), str(ek)]
					fx[str(step)] = row
			_:
				return Lang.t("未知字段 %s") % key
	out.effects = fx
	if out.has("consume") and not fx.has(str(out.consume)) and str(out.consume) != "opened":
		return Lang.t("consume 必须是 effects 里的一个事件名，或 opened")
	return ""


static func med_of(id: String) -> Dictionary:
	return (SPECS.get(id, {}) as Dictionary).get("med", {})


static func throw_of(id: String) -> Dictionary:
	return (SPECS.get(id, {}) as Dictionary).get("throw", {})


static func projectile(p: ModPack, dir: String, src: Dictionary, out: Dictionary) -> String:
	out.mod = p.id if p != null else ""
	for k: Variant in src:
		var key =  str(k)
		var v: Variant = src[k]
		if PROJ_NUM.has(key):
			if not (v is float or v is int):
				return Lang.t("%s 必须是数字") % key
			var r: Array = PROJ_NUM[key]
			out[key] = clampf(float(v), float(r[0]), float(r[1]))
		elif key in PROJ_BOOL:
			out[key] = bool(v)
		elif key in PROJ_STR:
			out[key] = str(v)
		elif key == "light":
			if not v is Dictionary:
				return Lang.t("light 必须是一个对象")
			out.light = v
		elif key == "mod":
			pass
		elif key == "anim":
			var anims =  ModModelAnim.specs(v)
			if anims.is_empty():
				return "anim = clip | {clip, speed, loop, from, player} | [...]"
			out.anim = anims
		else:
			if p != null:
				p.warn(Lang.t("projectile：未知字段 %s") % key)
	if out.has("model") and p != null:
		var rel =  dir.path_join(str(out.model)) if dir != "" else str(out.model)
		var f =  p.path(rel)
		if f == "" or not FileAccess.file_exists(f):
			return Lang.t("未找到文件 %s") % str(out.model)
		out.model = rel
	if out.has("explode") and str(out.explode) != "" and Blasts.resolve(str(out.explode), "") == null:
		return Lang.t("未找到爆炸「%s」") % str(out.explode)
	return ""


static func apply(weapons: Dictionary) -> void :
	SPECS.clear()
	for id: String in weapons:
		var w: Dictionary = weapons[id]
		var base =  str(w.get("base", id))
		var row: Dictionary = (SPECS.get(base, {}) as Dictionary).duplicate(true) if base != id else {}
		for k in ["mode", "alt", "infinite", "projectile", "throw", "med"]:
			if w.has(k):
				row[k] = w[k]
		if row.has("projectile") and not row.has("mode"):
			row.mode = "projectile"
		if not row.is_empty():
			row.mod = str(w.mod)
			SPECS[id] = row


static func register(lua: ModLua, id: String, what: Array) -> Variant:
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能调用 rdb.weapon_script（仅主机脚本可修改世界）"))
	if not (FPWeapon.STATS.has(id) or Loadout.PRIMARY.has(id) or Loadout.SECONDARY.has(id) or Loadout.SPECIAL.has(id) or WeaponDef.sources.has(id)):
		return lua.bad(Lang.t("未找到武器「%s」") % id)
	var list: Array = hooks.get(id, [])
	for row: Array in list:
		if row[0] == lua:
			row[1] = what
			return true
	list.append([lua, what])
	hooks[id] = list
	return true


static func unregister(lua: ModLua, id: String) -> Variant:
	var list: Array = hooks.get(id, [])
	var keep =  list.filter( func(row: Array) -> bool: return row[0] != lua)
	if keep.is_empty():
		hooks.erase(id)
	else:
		hooks[id] = keep
	return keep.size() != list.size()


static func call_hook(id: String, what: String, e: Dictionary) -> Variant:
	if id == "" or not hooks.has(id):
		return null
	return _call(id, what, e)


static func shot(w: FPItem, muzzle: Vector3, dir: Vector3, hit: Dictionary, pellet =  0, pellets =  1) -> void :
	if w == null or w.def == null or not hooks.has(w.def.id) or mode_of(w) != "bullet":
		return
	var who: Node3D = (w.player as NpcHands).npc if w.player is NpcHands else w.player
	_call(w.def.id, "fire", {"player": ModApi.id_of(who), "weapon": w.def.id, "from": muzzle, "muzzle": muzzle, "dir": dir, 
		"ammo": (w as FPWeapon).ammo if w is FPWeapon else 0, "mode": "bullet", "pellet": pellet, "pellets": pellets, 
		"hit": ModApi.id_of(hit.get("collider") as Object) if not hit.is_empty() else null, "pos": hit.get("position")})


static func _call(id: String, what: String, e: Dictionary) -> Variant:
	var result: Variant = null
	for row: Array in (hooks.get(id, []) as Array).duplicate():
		var lua: ModLua = row[0]
		if not lua.running() or not (row[1] as Array).has(what):
			continue
		var r: Variant = lua.invoke("weapon", [id, what, e])
		if r is bool and not bool(r):
			result = false
	ModScripts.listens_changed()
	return result


static func fired(w: FPWeapon, origin: Vector3, muzzle: Vector3, dir: Vector3, pellet: int, skip_peer =  0) -> void :
	if not ModScripts.live() or w == null or w.def == null:
		return
	var s =  spec_of(w.def.id)
	var who: Node3D = w.player.npc if w.player is NpcHands else w.player
	match str(s.get("mode", "bullet")):
		"projectile":
			var pj: Dictionary = s.get("projectile", {})
			var speed =  float(pj.get("speed", 60.0))
			var vel =  dir * speed
			if bool(pj.get("spawn_inherit", true)) and who is CharacterBody3D:
				vel += (who as CharacterBody3D).velocity * float(pj.get("inherit", 1.0))
			ModProjectiles.of(ModScripts.world).launch(pj, muzzle, vel, who, w.def.id, true, -1, skip_peer)
			if hooks.has(w.def.id):
				_call(w.def.id, "fire", {"player": ModApi.id_of(who), "weapon": w.def.id, "from": origin, "muzzle": muzzle, 
					"dir": dir, "pellet": pellet, "pellets": int(w.stats.get("pellets", 1)), "ammo": w.ammo, "mode": "projectile"})
		"script":
			_call(w.def.id, "fire", {"player": ModApi.id_of(who), "weapon": w.def.id, "from": origin, "muzzle": muzzle, 
				"dir": dir, "pellet": pellet, "pellets": int(w.stats.get("pellets", 1)), "ammo": w.ammo, "mode": "script"})


static func predict(w: FPWeapon, muzzle: Vector3, dir: Vector3) -> void :
	if mode_of(w) != "projectile" or not ModScripts.live():
		return
	var pj: Dictionary = spec_of(w.def.id).get("projectile", {})
	var vel =  dir * float(pj.get("speed", 60.0))
	if bool(pj.get("spawn_inherit", true)):
		vel += w.player.velocity * float(pj.get("inherit", 1.0))
	ModProjectiles.of(ModScripts.world).launch(pj, muzzle, vel, w.player, w.def.id, false, -1, 0)


static func alt(w: FPWeapon, down: bool) -> void :
	if not has_alt(w):
		return
	var aim =  w.aim_ray()
	if Net.is_client():
		ModNet.wish(ModNet.Wish.ALT, [w.player.weapons.find(w), down, aim[0], aim[1], aim[2]])
		return
	_alt(w, down, aim[0], aim[1], aim[2])


static func _alt(w: FPWeapon, down: bool, origin: Vector3, muzzle: Vector3, dir: Vector3) -> void :
	var who: Node3D = w.player
	var key =  who.get_instance_id()
	var now =  Time.get_ticks_msec()
	if down and now - int(_alt_at.get(key, - ALT_GAP_MS)) < ALT_GAP_MS:
		return
	if down:
		_alt_at[key] = now
	_call(w.def.id, "alt", {"player": ModApi.id_of(who), "weapon": w.def.id, "down": down, "from": origin, "muzzle": muzzle, 
		"dir": dir})


static func wished_alt(p: Player, a: Array) -> void :
	if a.size() < 5 or not (a[0] is int) or p == null or p.is_dead():
		return
	var slot =  int(a[0])
	if slot < 0 or slot >= p.weapons.size() or p.weapons[slot] != p.weapon or not (p.weapon is FPWeapon):
		return
	var w =  p.weapon as FPWeapon
	if not has_alt(w) or not (a[2] is Vector3) or not (a[4] is Vector3):
		return
	var origin: Vector3 = a[2]
	var muzzle: Vector3 = a[3] if a[3] is Vector3 else origin
	var aim: Vector3 = a[4]
	var eye =  p.camera.global_position
	if not origin.is_finite() or not muzzle.is_finite() or not aim.is_finite() or aim.length() < 0.0001:
		return
	if origin.distance_to(eye) > 2.5 or muzzle.distance_to(eye) > 2.5:
		return
	_alt(w, bool(a[1]), origin, muzzle, aim.normalized())


static func tick(dt: float) -> void :
	if hooks.is_empty() or not ModScripts.authority():
		return
	for id: String in hooks:
		var wants =  false
		for row: Array in hooks[id]:
			if (row[1] as Array).has("tick"):
				wants = true
		if not wants:
			continue
		for p in ModApi.players():
			var w: FPItem = (p as Player).weapon
			if w != null and w.def != null and w.def.id == id and w.equipped:
				_call(id, "tick", {"player": ModApi.id_of(p), "weapon": id, "dt": dt, "ammo": (w as FPWeapon).ammo if w is FPWeapon else 0})


static func anim_note(w: FPWeapon, kind: String, d: Dictionary) -> void :
	if w == null or w.def == null or w.player == null or not ModScripts.live() or not ModScripts.authority():
		return
	var ev =  "weapon_anim_event" if kind == "event" else "weapon_anim_end"
	var hook =  "event" if kind == "event" else "anim_end"
	if not ModScripts.wants(ev) and not hooks.has(w.def.id):
		return
	var who: Node3D = (w.player as NpcHands).npc if w.player is NpcHands else w.player
	var e =  {"player": ModApi.id_of(who), "weapon": w.def.id}
	e.merge(d, true)
	if e.has("data"):
		var data =  {}
		for k: Variant in (e.data as Dictionary):
			if str(k) != "t" and str(k) != "type":
				data[str(k)] = (e.data as Dictionary)[k]
		e.data = data
	ModScripts.emit(ev, e)
	call_hook(w.def.id, hook, e)
