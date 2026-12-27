class_name ModWeaponStats
extends RefCounted

const LIMITS =  {"pellets": [1, 32], "mag": [1, 999], "rof": [0.02, 10.0], "burst": [0, 10], "burst_delay": [0.02, 2.0], 
	"impulse": [0.0, 500.0], "spread": [0.0, 0.5], "pellet_spread": [0.0, 0.5], "ads_fov": [10.0, 120.0], 
	"ads_time": [0.02, 3.0], "zero_m": [1.0, 2000.0], "auto_reload": [0.0, 10.0], "grenade_speed": [1.0, 400.0], 
	"bolt_speed": [1.0, 400.0], "arm_m": [0.0, 100.0], "fire_pitch": [0.2, 4.0], "scope_sensitivity": [0.05, 2.0], "pen": [0.0, 100.0]}
const FIXED =  ["blast", "fire_reach"]

static var patched =  {}
static var _orig =  {}
static var _sidecars =  {}


static func reset() -> void :
	for id: String in _orig.keys():
		_restore(id)
	patched.clear()


static func revert_all() -> void :
	for id: String in patched.keys():
		ModNet.send(ModNet.Op.STATS, [id, null])
	reset()


static func run(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.weapon_stats(weapon_id, [{field = value…} | false])"
	var id =  str(ModApi._arg(args, 0, ""))
	if not FPWeapon.STATS.has(id):
		return lua.bad(Lang.t("未找到枪械「%s」") % id) if id != "" else lua.bad(usage)
	var v: Variant = args[1] if args.size() > 1 else null
	if v == null:
		return read(id)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能修改武器数值（仅主机脚本可修改世界）"))
	if v is bool and not bool(v):
		if not _orig.has(id):
			return false
		patched.erase(id)
		_restore(id)
		ModNet.send(ModNet.Op.STATS, [id, null])
		return true
	if not v is Dictionary:
		return lua.bad(usage)
	var clean =  {}
	var schema =  ModWeapons._schema("stats")
	var stats: Dictionary = FPWeapon.STATS[id]
	for k: Variant in v:
		var key =  str(k)
		if key in FIXED:
			return lua.bad(Lang.t("武器数值 %s 不能在运行时修改") % key)
		if GunMech.is_key(key):
			var pk =  lua.pack
			var got =  GunMech.clean(key, v[k], ModWeapons._resolver(pk, ""))
			if got[1] != "":
				return lua.bad(str(got[1]))
			clean[key] = got[0]
			continue
		var like: Variant = stats.get(key, schema.get(key))
		if like == null:
			return lua.bad(Lang.t("未知的武器数值 %s") % key)
		var c: Variant = _value(v[k], like)
		if c == null:
			return lua.bad(Lang.t("%s 的值无效") % key)
		if LIMITS.has(key) and (c is float or c is int):
			var r: Array = LIMITS[key]
			c = clampi(int(c), int(r[0]), int(r[1])) if like is int else clampf(float(c), float(r[0]), float(r[1]))
		clean[key] = c
	if clean.is_empty():
		return true
	var trial =  stats.duplicate()
	trial.merge(clean, true)
	var why =  GunMech.check(trial, WeaponDef.load_weapon(id))
	if why != "":
		return lua.bad(why)
	var row: Dictionary = patched.get(id, {})
	row.merge(clean, true)
	patched[id] = row
	apply(id, clean)
	ModNet.send(ModNet.Op.STATS, [id, clean])
	return true


static func _value(v: Variant, like: Variant) -> Variant:
	if like is Vector3:
		var p: Variant = ModApi.vec(v)
		return p
	if like is Color and v is Dictionary:
		var d: Dictionary = v
		return Color(ModApi._num(d.get("r"), 1.0), ModApi._num(d.get("g"), 1.0), ModApi._num(d.get("b"), 1.0), ModApi._num(d.get("a"), 1.0))
	if like is Vector2 and v is Dictionary:
		var d2: Dictionary = v
		return Vector2(ModApi._num(d2.get("x"), 0.0), ModApi._num(d2.get("y"), 0.0))
	return ModWeapons._coerce(v, like)


static func apply(id: String, clean: Dictionary) -> void :
	if not FPWeapon.STATS.has(id):
		return
	var stats: Dictionary = FPWeapon.STATS[id]
	var keep: Dictionary = _orig.get(id, {})
	for key: String in clean:
		if not keep.has(key):
			keep[key] = stats.get(key)
		stats[key] = clean[key]
	_orig[id] = keep
	refresh(id)


static func refresh(id: String) -> void :
	if not ModScripts.live():
		return
	var owners: Array = ModApi.players()
	for npc in Npc.all:
		if is_instance_valid(npc) and npc.hands != null:
			owners.append(npc.hands)
	for o in owners:
		var hp =  o as Player
		if hp == null or not is_instance_valid(hp):
			continue
		for item in hp.weapons:
			var w =  item as FPWeapon
			if w == null or not is_instance_valid(w) or w.def == null or w.def.id != id or is_same(w.stats, FPWeapon.STATS.get(id)):
				continue
			var fresh =  Gunsmith.stats_for(id, w.build)
			w.stats.clear()
			w.stats.merge(fresh)
			w.refeel()


static func _restore(id: String) -> void :
	var keep: Dictionary = _orig.get(id, {})
	_orig.erase(id)
	if not FPWeapon.STATS.has(id):
		return
	var stats: Dictionary = FPWeapon.STATS[id]
	for key: String in keep:
		if keep[key] == null:
			stats.erase(key)
		else:
			stats[key] = keep[key]
	refresh(id)


static func net_apply(a: Array) -> void :
	if a.is_empty() or not a[0] is String:
		return
	var id =  str(a[0])
	if a.size() < 2 or a[1] == null:
		_restore(id)
		return
	if a[1] is Dictionary:
		var clean =  {}
		var stats: Dictionary = FPWeapon.STATS.get(id, {})
		for k: Variant in a[1]:
			if stats.has(str(k)) or ModWeapons._schema("stats").has(str(k)) or GunMech.is_key(str(k)):
				clean[str(k)] = a[1][k]
		apply(id, clean)


static func joined(peer: int) -> void :
	for id: String in patched:
		var row: Dictionary = (patched[id] as Dictionary).duplicate()
		var wid =  id
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.STATS, [wid, row]))


static func read(id: String) -> Dictionary:
	var out =  {}
	var stats: Dictionary = FPWeapon.STATS.get(id, {})
	for key: String in stats:
		out[key] = stats[key]
	return out


static func mechanics(id: String, def: WeaponDef = null) -> Dictionary:
	if def != null:
		return def.sidecar.get("mechanics", {})
	if _sidecars.has(id):
		return _sidecars[id]
	var known: WeaponDef = WeaponDef._loaded.get(id)
	var m: Dictionary = {}
	if known != null:
		m = known.sidecar.get("mechanics", {})
	else:
		var src: Dictionary = WeaponDef.sources.get(id, {})
		var dir =  str(src.get("dir", "res://resources/weapons/%s/" % id))
		var f =  FileAccess.open(str(src.get("sidecar", dir + "%s.rdb2fp.json" % id)), FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				var fmt =  str((j as Dictionary).get("format", ""))
				m = ((j as Dictionary).get("mechanics", {}) as Dictionary).duplicate()
				if fmt == WeaponDef.FORMAT_REVOLVER and not m.has("action"):
					m.action = "revolver"
	_sidecars[id] = m
	return m


static func summary(id: String, def: WeaponDef = null) -> Dictionary:
	var st: Dictionary = FPWeapon.STATS.get(id, {})
	if st.is_empty():
		return {}
	var m =  mechanics(id, def)
	var action =  str(st.get("action", "")) if str(st.get("action", "")) != "" else str(m.get("action", ""))
	if action == "" and def != null and def.is_revolver():
		action = "revolver"
	if action == "":
		action = "auto" if bool(st.get("auto", false)) else ("burst" if int(st.get("burst", 0)) > 1 else "semi")
	var feed =  str(st.get("feed", "")) if str(st.get("feed", "")) != "" else str(m.get("feed", ""))
	if feed == "":
		feed = "cylinder" if action == "revolver" else "mag"
	return {"pellets": int(st.get("pellets", 1)), "pellet_spread": rad_to_deg(atan(float(st.get("pellet_spread", 0.0)))), 
		"spread": rad_to_deg(atan(float(st.get("spread", 0.0)))), "rof": float(st.get("rof", 0.1)), 
		"rpm": 60.0 / maxf(float(st.get("rof", 0.1)), 0.001), "burst": int(st.get("burst", 0)), 
		"impulse": float(st.get("impulse", 0.0)), "ads_fov": float(st.get("ads_fov", 0.0)), "action": action, "feed": feed, 
		"shotgun": int(st.get("pellets", 1)) > 1, "launcher": st.has("grenade_speed") or st.has("bolt_speed")}
