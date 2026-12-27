class_name ModWeaponFeel
extends RefCounted

const KINDS =  ["recoil", "handling", "scope", "mount", "hold", "part"]
const SPRING =  [[2.0, 120.0], [0.05, 2.0]]
const LIMITS =  {
	"recoil": {"back": [0.0, 0.3], "lift": [0.0, 0.1], "side": [0.0, 0.05], "flip_deg": [0.0, 45.0], "yaw_deg": [0.0, 20.0], 
		"roll_deg": [0.0, 30.0], "roll_bias_deg": [-20.0, 20.0], "pivot_back": [-0.2, 0.6], "pos_spring": SPRING, 
		"rot_spring": SPRING, "punch_spring": SPRING, "torso_spring": SPRING, "punch_deg": [0.0, 20.0], "climb_deg": [0.0, 10.0], 
		"climb_side_deg": [0.0, 5.0], "torso_deg": [0.0, 20.0], "twist_deg": [0.0, 20.0], "bloom": [0.0, 0.1], 
		"bloom_max": [0.0, 0.3], "bloom_recover": [0.1, 50.0], "ads_gun": [0.0, 2.0], "ads_flip": [0.0, 2.0], 
		"ads_view": [0.0, 2.0], "ads_body": [0.0, 2.0]}, 
	"handling": {"sprint_in": [0.5, 60.0], "sprint_out": [0.5, 60.0], "bob_rate": [0.0, 4.0], "bob_amp": [0.0, 0.05], 
		"sway_amp": [0.0, 4.0], "sway_rate": [0.1, 4.0], "hip_sway": [0.0, 4.0], "ads_sway": [0.0, 4.0], 
		"sprint_pos": [-0.5, 0.5], "sprint_rot": [-120.0, 120.0], "slide_pos": [-0.5, 0.5], "slide_rot": [-120.0, 120.0], 
		"draw_time": [0.05, 5.0], "holster_time": [0.05, 5.0], "sway_smooth": [0.0, 0.5]}, 
	"scope": {"magnification": [1.0, 40.0], "reticle_mrad": [0.5, 500.0], "reticle_energy": [0.0, 10.0], "distortion": [-1.0, 1.0], 
		"aberration": [0.0, 1.0], "vignette": [0.0, 1.0], "clear_radius": [0.0, 10.0], "shadow_shift": [0.0, 1.0], 
		"field_fill": [0.5, 3.0], "lens_lift": [0.0, 0.05], "resolution": [128, 2048], "ocular_radius": [0.002, 0.1], 
		"ocular": [-1.0, 1.0], "objective": [-1.0, 1.0]}, 
	"mount": {"surface": [0.0, 0.2], "seat": [-0.5, 0.5], "jaw": [0.0, 0.1]}, 
	"hold": {"right_hand": [-0.2, 0.2], "left_hand": [-0.3, 0.3], "hip_rot": [-90.0, 90.0], "eye_relief": [0.02, 0.5], 
		"posture_from": [0.0, 89.0], "posture_full": [1.0, 90.0], "sink_from": [0.0, 89.0], "sink_full": [1.0, 90.0], 
		"sink_max": [0.0, 0.6], "elbow_follow": [0.0, 1.0], "pitch_min": [-89.0, 0.0], "reach": [0.5, 1.1], 
		"relief_max": [0.0, 0.5], "left_weight": [0.0, 1.0], "twist": [0.0, 2.0], "elbow_r": [-1.0, 1.0], "elbow_l": [-1.0, 1.0], 
		"wall_pull": [0.0, 0.4], "wall_angle": [0.0, 89.0], "reload_raise": [-30.0, 60.0], "reload_roll": [-90.0, 90.0], 
		"reload_offset": [-0.3, 0.3]}, 
	"part": {"recoil": [0.1, 3.0], "ads": [0.1, 3.0], "hip": [0.05, 3.0], "reload": [0.2, 3.0], "kg": [0.0, 5.0], "mag": [1, 999], 
		"zoom": [1.0, 40.0], "ads_fov": [5.0, 120.0], "eye": [0.01, 0.3], "lumen": [0.0, 5.0], "reticle_mrad": [0.5, 500.0], 
		"reticle_energy": [0.0, 10.0], "field_fill": [0.5, 3.0], "clear_radius": [0.0, 10.0], "shadow_shift": [0.0, 1.0]}, 
}
const HANDLING_EXTRA =  {"sprint_pos": Vector3.ZERO, "sprint_rot": Vector3.ZERO, "sprint_free_left": false, 
	"slide_pos": Vector3.ZERO, "slide_rot": Vector3.ZERO, "draw_time": 0.0, "holster_time": 0.0, "sway_smooth": 0.0}
const PART_TUNE =  ["recoil", "ads", "hip", "reload", "kg"]
const PART_OPEN =  {"recoil": 1.0, "ads": 1.0, "hip": 1.0, "reload": 1.0, "kg": 0.0}
const PART_SCHEMA =  {"recoil": 1.0, "ads": 1.0, "hip": 1.0, "reload": 1.0, "kg": 0.0, "mag": 0, "zoom": [], "ads_fov": 0.0, 
	"eye": 0.0, "lumen": 0.0, "reticle_mrad": 0.0, "reticle_color": Color.WHITE, "reticle_energy": 0.0, "field_fill": 0.0, 
	"clear_radius": 0.0, "shadow_shift": 0.0}
const FEEL_KEYS =  {"recoil": [0.0, 10.0], "sway": [0.0, 10.0], "handling": [0.05, 10.0], "ads": [0.05, 10.0], 
	"reload": [0.05, 10.0], "spread": [0.0, 10.0]}
const ZOOM_MAX =  12
const NEW_ROW =  "__new"

static var patched =  {}
static var _orig =  {}
static var _relief =  {}


static func hold_defaults(id: String) -> Dictionary:
	var st: Dictionary = FPWeapon.STATS.get(id, {})
	return {"right_hand": st.get("hand_shift", Vector3.ZERO), "left_hand": Vector3.ZERO, "hip_rot": Vector3.ZERO, 
		"eye_relief": _eye_relief(id), "posture_from": rad_to_deg(FPItem.POSTURE_FROM), 
		"posture_full": rad_to_deg(FPItem.POSTURE_FULL), "sink_from": rad_to_deg(FPItem.SINK_FROM), 
		"sink_full": rad_to_deg(FPItem.SINK_FULL), "sink_max": FPItem.SINK_MAX, "elbow_follow": FPItem.POLE_DOWN_FOLLOW, 
		"pitch_min": rad_to_deg(FPItem.HOLD_PITCH_MIN), "reach": FPItem.REACH_LIMIT, "relief_max": FPItem.RELIEF_MAX, 
		"left_weight": 1.0, "twist": 1.0, "elbow_r": Vector3.ZERO, "elbow_l": Vector3.ZERO, "wall": true, 
		"wall_pull": WeaponObstruction.PULL_MAX, "wall_angle": rad_to_deg(WeaponObstruction.ANGLE_MAX), 
		"reload_raise": FPWeapon.RELOAD_RAISE, "reload_roll": FPWeapon.RELOAD_ROLL, "reload_offset": FPWeapon.RELOAD_OFFSET}


static func _eye_relief(id: String) -> float:
	if _relief.has(id):
		return float(_relief[id])
	var r =  0.0
	var known: WeaponDef = WeaponDef._loaded.get(id)
	if known != null:
		r = float(known.sidecar.get("ads", {}).get("eye_relief_m", 0.0))
	else:
		var src: Dictionary = WeaponDef.sources.get(id, {})
		var dir =  str(src.get("dir", "res://resources/weapons/%s/" % id))
		var f =  FileAccess.open(str(src.get("sidecar", dir + "%s.rdb2fp.json" % id)), FileAccess.READ)
		if f != null:
			var j: Variant = JSON.parse_string(f.get_as_text())
			if j is Dictionary and (j as Dictionary).get("ads") is Dictionary:
				r = float(((j as Dictionary).ads as Dictionary).get("eye_relief_m", 0.0))
	_relief[id] = r
	return r


static func table(kind: String) -> Dictionary:
	match kind:
		"recoil":
			return WeaponRecoil.PROFILES
		"handling":
			return WeaponMotion.HANDLING
		"scope":
			return WeaponScope.OPTICS
		"mount":
			return WeaponOptic.MOUNTS
		"hold":
			return FPItem.HOLDS
		"part":
			return Gunsmith.PARTS
	return {}


static func schema(kind: String, id: String) -> Dictionary:
	match kind:
		"recoil":
			return WeaponRecoil.BUILTIN_PROFILES["AK47"]
		"handling":
			var h =  WeaponMotion.HANDLING_DEFAULT.duplicate()
			h.merge(HANDLING_EXTRA)
			return h
		"scope":
			return ModWeapons._schema("scope")
		"mount":
			return ModWeapons._schema("mount")
		"hold":
			return hold_defaults(id)
		"part":
			var out =  PART_OPEN.duplicate()
			var p =  Gunsmith.part(id)
			for k: String in PART_SCHEMA:
				if p.has(k):
					out[k] = PART_SCHEMA[k]
			return out
	return {}


static func valid(kind: String, id: String) -> bool:
	match kind:
		"recoil":
			return FPWeapon.STATS.has(id)
		"handling", "hold":
			return FPWeapon.STATS.has(id) or WeaponMotion.HANDLING.has(id)
		"scope":
			return WeaponScope.OPTICS.has(id)
		"mount":
			return WeaponOptic.MOUNTS.has(id)
		"part":
			return Gunsmith.PARTS.has(id)
	return false


static func _missing(kind: String, id: String) -> String:
	match kind:
		"scope":
			return Lang.t("「%s」没有原厂瞄镜") % id
		"mount":
			return Lang.t("「%s」没有红点挂点") % id
		"part":
			return Lang.t("未找到配件「%s」") % id
	return Lang.t("未找到武器「%s」") % id


static func run(lua: ModLua, kind: String, args: Array) -> Variant:
	var usage =  "rdb.weapon_%s(weapon_id, [{field = value…} | false])" % kind
	if kind == "part":
		usage = "rdb.attachment(part_id, [{field = value…} | false])"
	var id =  str(ModApi._arg(args, 0, ""))
	if id == "":
		return lua.bad(usage)
	if not valid(kind, id):
		return lua.bad(_missing(kind, id))
	var v: Variant = args[1] if args.size() > 1 else null
	if v == null:
		return read(kind, id)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能修改武器手感（仅主机脚本可修改世界）"))
	if v is bool and not bool(v):
		var rows: Dictionary = patched.get(kind, {})
		if not rows.has(id):
			return false
		rows.erase(id)
		_restore(kind, id)
		ModNet.send(ModNet.Op.FEEL, [kind, id, null])
		return true
	if not v is Dictionary:
		return lua.bad(usage)
	var clean =  {}
	var sch =  schema(kind, id)
	for k: Variant in v:
		var key =  str(k)
		if not sch.has(key):
			return lua.bad(Lang.t("未知的手感字段 %s") % key)
		var c: Variant = _clean(lua, kind, key, v[k], sch[key])
		if c == null:
			return lua.bad(Lang.t("%s 的值无效") % key)
		clean[key] = c
	if clean.is_empty():
		return true
	var all: Dictionary = patched.get(kind, {})
	var row: Dictionary = all.get(id, {})
	row.merge(clean, true)
	all[id] = row
	patched[kind] = all
	apply(kind, id, clean)
	ModNet.send(ModNet.Op.FEEL, [kind, id, clean])
	return true


static func set_row(kind: String, id: String, d: Dictionary) -> String:
	if not valid(kind, id):
		return _missing(kind, id)
	var clean =  {}
	var sch =  schema(kind, id)
	for k: Variant in d:
		var key =  str(k)
		var c: Variant = _clean(null, kind, key, d[k], sch.get(key)) if sch.has(key) else null
		if c == null:
			return Lang.t("%s 的值无效") % key
		clean[key] = c
	apply(kind, id, clean)
	return "ok"


static func _clean(lua: ModLua, kind: String, key: String, v: Variant, like: Variant) -> Variant:
	if kind == "handling" and key == "sprint":
		return str(v) if WeaponMotion.SPRINT_POSES.has(str(v)) else null
	if kind == "scope" and key == "reticle":
		return _reticle(lua, v)
	if like is Array:
		if not v is Array:
			return null
		var out =  []
		for x: Variant in (v as Array).slice(0, ZOOM_MAX):
			if kind == "part":
				if not (x is float or x is int):
					return null
				out.append(_clamp(kind, key, float(x)))
			else:
				out.append(str(x))
		if kind == "part" and out.is_empty():
			return null
		return out
	var c: Variant = ModWeaponStats._value(v, like)
	if c == null:
		return null
	return _clamp(kind, key, c)


static func _clamp(kind: String, key: String, c: Variant) -> Variant:
	var lim: Dictionary = LIMITS.get(kind, {})
	if not lim.has(key):
		return c
	var r: Array = lim[key]
	if c is Vector2 and r[0] is Array:
		var rx: Array = r[0]
		var ry: Array = r[1]
		var v2: Vector2 = c
		return Vector2(clampf(v2.x, float(rx[0]), float(rx[1])), clampf(v2.y, float(ry[0]), float(ry[1])))
	if c is Vector2:
		return (c as Vector2).clampf(float(r[0]), float(r[1]))
	if c is Vector3:
		return (c as Vector3).clampf(float(r[0]), float(r[1]))
	if c is int:
		return clampi(int(c), int(r[0]), int(r[1]))
	if c is float:
		return clampf(float(c), float(r[0]), float(r[1]))
	return c


static func _reticle(lua: ModLua, v: Variant) -> Variant:
	var path =  str(v)
	if path.begins_with("res://"):
		return path if ResourceLoader.exists(path) else null
	if lua == null or lua.pack == null or lua.pack.path(path) == "" or not FileAccess.file_exists(lua.pack.path(path)):
		return null
	return "%s|%s" % [lua.pack.id, path]


static func _resolve(v: Variant) -> Variant:
	if not v is String or not str(v).contains("|"):
		return v
	var p =  Mods.find(str(v).get_slice("|", 0))
	return p.path(str(v).get_slice("|", 1)) if p != null else ""


static func read(kind: String, id: String) -> Dictionary:
	match kind:
		"recoil":
			return (WeaponRecoil.PROFILES.get(id, WeaponRecoil.PROFILES["AK47"]) as Dictionary).duplicate(true)
		"handling":
			var h =  WeaponMotion.HANDLING_DEFAULT.duplicate()
			h.merge(WeaponMotion.HANDLING.get(id, {}), true)
			var sp =  WeaponMotion.sprint_pose(h)
			var sl =  WeaponMotion.slide_pose(h)
			h["sprint_pos"] = sp.p
			h["sprint_rot"] = (sp.r as Vector3) * rad_to_deg(1.0)
			h["sprint_free_left"] = sp.free_left
			h["slide_pos"] = sl.p
			h["slide_rot"] = (sl.r as Vector3) * rad_to_deg(1.0)
			var slot =  WeaponCarry.slot_for(id)
			var row: Dictionary = WeaponCarry.SLOTS.get(slot, {})
			h["draw_time"] = float(h.get("draw_time", row.get("draw_time", FPItem.EQUIP_TIME)))
			h["holster_time"] = float(h.get("holster_time", row.get("holster_time", FPItem.EQUIP_TIME)))
			h["sway_smooth"] = float(h.get("sway_smooth", WeaponMotion.HANDLING_DEFAULT.sway_smooth))
			return h
		"hold":
			var d =  hold_defaults(id)
			d.merge(FPItem.HOLDS.get(id, {}), true)
			return d
		"part":
			var out =  {}
			var p =  Gunsmith.part(id)
			for k: String in PART_OPEN:
				out[k] = p.get(k, PART_OPEN[k])
			for k: String in PART_SCHEMA:
				if p.has(k):
					out[k] = p[k]
			return out
	return (table(kind).get(id, {}) as Dictionary).duplicate(true)


static func apply(kind: String, id: String, clean: Dictionary) -> void :
	var t =  table(kind)
	var keep: Dictionary = (_orig.get(kind, {}) as Dictionary).get(id, {})
	if not t.has(id):
		t[id] = (WeaponRecoil.PROFILES["AK47"] as Dictionary).duplicate(true) if kind == "recoil" else {}
		keep[NEW_ROW] = true
	var row: Dictionary = t[id]
	for key: String in clean:
		if not keep.has(key) and not keep.has(NEW_ROW):
			keep[key] = row.get(key)
		row[key] = _resolve(clean[key])
	var all: Dictionary = _orig.get(kind, {})
	all[id] = keep
	_orig[kind] = all
	refresh(kind, id)


static func _restore(kind: String, id: String) -> void :
	var all: Dictionary = _orig.get(kind, {})
	var keep: Dictionary = all.get(id, {})
	all.erase(id)
	var t =  table(kind)
	if keep.has(NEW_ROW):
		t.erase(id)
	elif t.has(id):
		var row: Dictionary = t[id]
		for key: String in keep:
			if keep[key] == null:
				row.erase(key)
			else:
				row[key] = keep[key]
	refresh(kind, id)


static func reset() -> void :
	for kind: String in _orig.keys():
		for id: String in (_orig[kind] as Dictionary).keys():
			_restore(kind, id)
	patched.clear()
	_orig.clear()


static func revert_all() -> void :
	for kind: String in patched:
		for id: String in patched[kind]:
			ModNet.send(ModNet.Op.FEEL, [kind, id, null])
	for p in ModApi.players():
		if not p.mod_feel.is_empty():
			set_feel(p, {})
	reset()


static func holders() -> Array:
	var out: Array = []
	for p in ModApi.players():
		out.append(p)
	for npc in Npc.all:
		if is_instance_valid(npc) and npc.hands != null and is_instance_valid(npc.hands):
			out.append(npc.hands)
	return out


static func refresh(kind: String, id: String) -> void :
	if not ModScripts.live():
		return
	for o: Variant in holders():
		var hp =  o as Player
		if hp == null or not is_instance_valid(hp):
			continue
		for i in hp.weapons.size():
			var item: FPItem = hp.weapons[i]
			if item == null or not is_instance_valid(item) or item.def == null:
				continue
			var w =  item as FPWeapon
			match kind:
				"part":
					if w == null or not w.build.split(Gunsmith.SEP, false).has(id):
						continue
					restat(w)
					w.refeel(true)
				"mount":
					if w == null or w.def.id != id or not w.build.split(Gunsmith.SEP, false).has(WeaponOptic.TAG):
						continue
					if hp.avatar != null and hp.avatar.arm_ik != null:
						hp.kit_ctrl.regun(i, w.build, true)
				_:
					if item.def.id == id:
						item.refeel(kind == "scope" or kind == "hold")


static func restat(w: FPWeapon) -> void :
	var fresh =  Gunsmith.stats_for(w.def.id, w.build)
	w.stats.clear()
	w.stats.merge(fresh)
	var was =  w.zoom()
	w._zooms = Gunsmith.zooms(w.build, w.def.id)
	w._zoom_i = 0
	w.set_zoom(was)


static func feel(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.feel(player, [{recoil, sway, handling, ads, reload, spread} | false])"
	var p =  ModApi.node(ModApi._arg(args, 0)) as Player
	if p == null:
		return lua.bad(usage)
	var v: Variant = args[1] if args.size() > 1 else null
	if v == null:
		var out =  {}
		for k: String in FEEL_KEYS:
			out[k] = p.feel(k)
		return out
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能修改武器手感（仅主机脚本可修改世界）"))
	if v is bool and not bool(v):
		set_feel(p, {})
		return true
	if not v is Dictionary:
		return lua.bad(usage)
	var row =  p.mod_feel.duplicate()
	for k: Variant in v:
		var key =  str(k)
		if not FEEL_KEYS.has(key) or not (v[k] is float or v[k] is int):
			return lua.bad(Lang.t("未知的手感字段 %s") % key if not FEEL_KEYS.has(key) else Lang.t("%s 的值无效") % key)
		var r: Array = FEEL_KEYS[key]
		row[key] = clampf(float(v[k]), float(r[0]), float(r[1]))
	set_feel(p, row)
	return true


static func set_feel(p: Player, row: Dictionary) -> void :
	p.mod_feel = row
	if Net.active() and Net.is_host():
		var nid =  Net.entity_of(p)
		if nid != 0:
			ModNet.send(ModNet.Op.FEEL, ["player", nid, row])


static func zoom(lua: ModLua, args: Array) -> Variant:
	var p =  ModPlayer.hands_of(ModApi.node(ModApi._arg(args, 0)))
	if p == null:
		return lua.bad("rdb.zoom(player, [magnification])")
	var w =  p.weapon as FPWeapon
	var v: Variant = args[1] if args.size() > 1 else null
	if v == null:
		return w.zoom() if w != null and w._zooms.size() > 1 else null
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能修改武器手感（仅主机脚本可修改世界）"))
	if not (v is float or v is int):
		return lua.bad("rdb.zoom(player, [magnification])")
	if w == null or w._zooms.size() < 2:
		return false
	w.set_zoom(float(v))
	if p.role != Player.Role.LOCAL and Net.active():
		ModPlayer._act(p, ["zoom", float(v)])
	return w.zoom()


static func net_apply(a: Array) -> void :
	if a.size() < 3:
		return
	var kind =  str(a[0])
	if kind == "player":
		var p =  ModNet.node_of(int(a[1])) as Player if (a[1] is int or a[1] is float) else null
		if p != null:
			p.mod_feel = a[2] if a[2] is Dictionary else {}
		return
	if not kind in KINDS or not a[1] is String:
		return
	var id =  str(a[1])
	if a[2] == null:
		_restore(kind, id)
		return
	if a[2] is Dictionary and valid(kind, id):
		apply(kind, id, a[2])


static func joined(peer: int) -> void :
	for kind: String in patched:
		for id: String in patched[kind]:
			var row: Dictionary = (patched[kind][id] as Dictionary).duplicate()
			var k =  kind
			var wid =  id
			Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.FEEL, [k, wid, row]))
	for p in ModApi.players():
		if p.mod_feel.is_empty():
			continue
		var nid =  Net.entity_of(p)
		var f =  p.mod_feel.duplicate()
		if nid != 0:
			Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.FEEL, ["player", nid, f]))
