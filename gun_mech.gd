class_name GunMech
extends RefCounted

const ACTIONS =  ["semi", "auto", "burst", "pump", "bolt", "lever"]
const NATIVE =  ["break", "revolver", "crossbow"]
const MANUAL =  ["pump", "bolt", "lever"]
const FEEDS =  ["mag", "tube"]
const SLOTS =  ["fire", "fire_ads", "fire_last", "cycle", "reload", "reload_empty", "reload_start", "reload_port", 
	"reload_shell", "reload_end", "reload_bolt", "inspect", "draw", "holster", "dry", "idle", "mode"]
const LAYERS =  ["main", "over"]
const BLOCKS =  ["fire", "ads", "reload", "move", "grip"]
const WHEN =  ["auto", "shot", "cycle", "reload", "none"]
const KEYS =  ["action", "modes", "feed", "anims", "eject", "beam", "fire_fx", "impact_fx", "events"]
const EJECT_NUM =  {"spin": [0.0, 200.0], "count": [0, 8], "mass": [0.001, 2.0], "scale": [0.05, 20.0]}
const BEAM_NUM =  {"width": [0.001, 2.0], "core_width": [0.0, 1.0], "life": [0.01, 5.0], "glow": [0.0, 50.0], 
	"light": [0.0, 30.0], "light_range": [0.1, 50.0], "scroll": [-100.0, 100.0], "jitter": [0.0, 1.0]}
const SPEC_NUM =  {"speed": [0.0, 20.0], "weight": [0.0, 1.0], "from": [0.0, 600.0]}
const EVENT_MAX =  64


static func is_key(key: String) -> bool:
	return key in KEYS


static func clean(key: String, v: Variant, resolve: Callable) -> Array:
	match key:
		"action":
			var a =  str(v) if v is String else ""
			if v is String and (a == "" or a in ACTIONS or a in NATIVE):
				return [a, ""]
			return [null, "action = " + " | ".join(ACTIONS + NATIVE)]
		"modes":
			if not v is Array:
				return [null, Lang.t("modes 必须是数组")]
			var out: Array = []
			for m: Variant in v:
				if not (m is String and (str(m) in ACTIONS or str(m) in NATIVE)):
					return [null, "modes: " + " | ".join(ACTIONS + NATIVE)]
				out.append(str(m))
			return [out, ""]
		"feed":
			var f =  str(v) if v is String else ""
			if v is String and (f == "" or f in FEEDS):
				return [f, ""]
			return [null, "feed = " + " | ".join(FEEDS)]
		"fire_fx", "impact_fx":
			if v is bool and not bool(v):
				return ["", ""]
			if not v is String:
				return [null, Lang.t("%s 必须是特效 id") % key]
			return [str(v), ""]
		"anims":
			return _anims(v)
		"eject":
			return _eject(v, resolve)
		"beam":
			return _beam(v)
		"events":
			return _events(v)
	return [null, Lang.t("未知字段 %s") % key]


static func _num(d: Dictionary, k: String, r: Array, out: Dictionary) -> String:
	var x: Variant = d[k]
	if not (x is float or x is int):
		return Lang.t("%s 必须是数字") % k
	out[k] = clampi(int(x), int(r[0]), int(r[1])) if r[0] is int else clampf(float(x), float(r[0]), float(r[1]))
	return ""


static func _vec(x: Variant) -> Variant:
	if x is Vector3:
		return x
	if x is Array and (x as Array).size() == 3:
		for n: Variant in x:
			if not (n is float or n is int):
				return null
		return Vector3(float(x[0]), float(x[1]), float(x[2]))
	if x is Dictionary:
		var d: Dictionary = x
		if d.has("x") and d.has("y") and d.has("z"):
			return Vector3(float(d.x), float(d.y), float(d.z))
	return null


static func _color(x: Variant) -> Variant:
	if x is Color:
		return x
	if x is String and Color.html_is_valid(str(x)):
		return Color.from_string(str(x), Color.WHITE)
	if x is Array and (x as Array).size() in [3, 4]:
		var a: Array = x
		return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]) if a.size() == 4 else 1.0)
	if x is Dictionary:
		var d: Dictionary = x
		return Color(float(d.get("r", 1.0)), float(d.get("g", 1.0)), float(d.get("b", 1.0)), float(d.get("a", 1.0)))
	return null


static func _spec(v: Variant) -> Variant:
	if v is bool and not bool(v):
		return false
	if v is String:
		return {"clip": [str(v)]}
	if v is Array:
		var names: Array = []
		for c: Variant in v:
			if not c is String:
				return null
			names.append(str(c))
		return {"clip": names} if not names.is_empty() else false
	if not v is Dictionary:
		return null
	var d: Dictionary = v
	var out =  {}
	for k: Variant in d:
		var key =  str(k)
		match key:
			"clip":
				var c: Variant = _spec(d[k])
				if not c is Dictionary:
					return null
				out.clip = (c as Dictionary).clip
			"layer":
				if not str(d[k]) in LAYERS:
					return null
				out.layer = str(d[k])
			"loop":
				out.loop = bool(d[k])
			"next":
				out.next = str(d[k])
			"block":
				if d[k] is bool:
					out.block = BLOCKS.duplicate() if bool(d[k]) else []
					continue
				if not d[k] is Array:
					return null
				var list: Array = []
				for b: Variant in d[k]:
					if not str(b) in BLOCKS:
						return null
					list.append(str(b))
				out.block = list
			_:
				if SPEC_NUM.has(key):
					if _num(d, key, SPEC_NUM[key], out) != "":
						return null
				else:
					return null
	if not out.has("clip"):
		return null
	return out


static func spec(v: Variant) -> Variant:
	return _spec(v)


static func _anims(v: Variant) -> Array:
	if not v is Dictionary:
		return [null, Lang.t("anims 必须是一个对象")]
	var out =  {}
	for k: Variant in v:
		var slot =  str(k)
		if not slot in SLOTS:
			return [null, "anims: " + " | ".join(SLOTS)]
		var s: Variant = _spec(v[k])
		if s == null:
			return [null, Lang.t("anims.%s 无效：写动画名、动画名数组、false，或 {clip, layer = main | over, speed, loop, block, weight, from, next}") % slot]
		out[slot] = s
	return [out, ""]


static func _eject(v: Variant, resolve: Callable) -> Array:
	if v is bool:
		return [false if not bool(v) else {}, ""]
	if not v is Dictionary:
		return [null, Lang.t("eject 必须是 false 或一个对象")]
	var d: Dictionary = v
	var out =  {}
	for k: Variant in d:
		var key =  str(k)
		match key:
			"when":
				if not str(d[k]) in WHEN:
					return [null, "eject.when = " + " | ".join(WHEN)]
				out. when = str(d[k])
			"model":
				var path =  str(resolve.call(str(d[k]))) if resolve.is_valid() else ""
				if path == "":
					return [null, Lang.t("未找到文件 %s") % str(d[k])]
				out.model = path
			"size", "speed", "offset":
				var x: Variant = _vec(d[k])
				if x == null:
					return [null, Lang.t("eject.%s 必须是 [x, y, z]") % key]
				out[key] = x
			"color":
				var c: Variant = _color(d[k])
				if c == null:
					return [null, Lang.t("eject.color 无效")]
				out.color = c
			"socket", "sound":
				out[key] = str(d[k])
			_:
				if not EJECT_NUM.has(key):
					return [null, Lang.t("eject：未知字段 %s") % key]
				var err =  _num(d, key, EJECT_NUM[key], out)
				if err != "":
					return [null, "eject." + err]
	return [out, ""]


static func _beam(v: Variant) -> Array:
	if v is bool and not bool(v):
		return [false, ""]
	if not v is Dictionary:
		return [null, Lang.t("beam 必须是 false 或一个对象")]
	var d: Dictionary = v
	var out =  {}
	for k: Variant in d:
		var key =  str(k)
		match key:
			"color", "core":
				var c: Variant = _color(d[k])
				if c == null:
					return [null, Lang.t("beam.%s 无效") % key]
				out[key] = c
			_:
				if not BEAM_NUM.has(key):
					return [null, Lang.t("beam：未知字段 %s") % key]
				var err =  _num(d, key, BEAM_NUM[key], out)
				if err != "":
					return [null, "beam." + err]
	return [out, ""]


static func _events(v: Variant) -> Array:
	if not v is Dictionary:
		return [null, Lang.t("events 必须是 {动画名 = {{t, type, …}…}}")]
	var out =  {}
	for k: Variant in v:
		var list: Variant = v[k]
		if not list is Array:
			return [null, Lang.t("events.%s 必须是数组") % str(k)]
		var rows: Array = []
		for e: Variant in list:
			if not e is Dictionary or not (e as Dictionary).has("type"):
				return [null, Lang.t("events.%s：每个事件需要 t 和 type") % str(k)]
			var src: Dictionary = e
			var t: Variant = src.get("t", 0.0)
			if not (t is float or t is int):
				return [null, Lang.t("events.%s：t 必须是数字（秒）") % str(k)]
			var row =  {"t": maxf(0.0, float(t)), "type": str(src.type).left(32)}
			for f: Variant in src:
				var fk =  str(f)
				if fk == "t" or fk == "type":
					continue
				var x: Variant = src[f]
				if x is float or x is int or x is bool or x is String:
					row[fk] = x
				elif _vec(x) != null:
					row[fk] = _vec(x)
			rows.append(row)
			if rows.size() > EVENT_MAX:
				return [null, Lang.t("events.%s：最多 %d 个事件") % [str(k), EVENT_MAX]]
		rows.sort_custom( func(a: Dictionary, b: Dictionary) -> bool: return float(a.t) < float(b.t))
		out[str(k)] = rows
	return [out, ""]


static func clips_of(spec_v: Variant) -> Array:
	if not spec_v is Dictionary:
		return []
	return (spec_v as Dictionary).get("clip", [])


static func check(st: Dictionary, def: WeaponDef) -> String:
	if def == null:
		return ""
	var a =  str(st.get("action", ""))
	if a in NATIVE:
		var native =  "revolver" if def.is_revolver() else str(def.sidecar.get("mechanics", {}).get("action", ""))
		if native != a:
			return Lang.t("action = %s 需要该模型本身就是这种结构（这把枪的模型是 %s）") % [a, native if native != "" else "semi"]
	var anims: Dictionary = st.get("anims", {}) if st.get("anims") is Dictionary else {}
	for slot: String in anims:
		for c: String in clips_of(anims[slot]):
			if not def.has_clip(c):
				return Lang.t("anims.%s：模型里没有动画「%s」（模型动画：%s）") % [slot, c, ", ".join(clip_names(def))]
	if def.is_revolver() or def.is_break() or def.is_crossbow():
		return ""
	if a in MANUAL and not _has_slot(anims, "cycle", def, "pump" if a == "pump" else ("bolt" if a == "bolt" else a)):
		return Lang.t("action = %s 需要每枪之后的上膛动画：在 anims.cycle 指定，或模型里有名为 %s 的动画") % [a, a]
	var f =  str(st.get("feed", ""))
	if f == "tube":
		for s in ["reload_start", "reload_shell", "reload_end"]:
			if not _has_slot(anims, s, def, s):
				return Lang.t("feed = tube 需要逐发装填的三段动画 reload_start / reload_shell / reload_end（在 anims 指定或模型里同名）：缺 %s") % s
	elif f == "mag" and not _has_slot(anims, "reload", def, "reload"):
		return Lang.t("feed = mag 需要换弹匣动画：在 anims.reload 指定，或模型里有名为 reload 的动画")
	return ""


static func _has_slot(anims: Dictionary, slot: String, def: WeaponDef, fallback: String) -> bool:
	if anims.has(slot):
		return anims[slot] is Dictionary
	return def.has_clip(fallback)


static func clip_names(def: WeaponDef) -> Array:
	var out: Array = []
	for c: Variant in def.sidecar.get("clips", {}):
		if def.has_clip(str(c)):
			out.append(str(c))
	out.sort()
	return out
