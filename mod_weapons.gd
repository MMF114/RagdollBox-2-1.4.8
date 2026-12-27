class_name ModWeapons
extends RefCounted

const SLOTS =  ["primary", "secondary", "special"]
const NPC_KINDS =  ["unarmed", "melee", "pistol", "smg", "shotgun", "rifle", "sniper"]
const ICON_DIR =  "res://resources/ui/weapons/"
const WHITE_DIR =  "res://resources/ui/weapons/white/"
const WEAPON_DIR =  "res://resources/weapons/"
const FILE =  "weapon.json"

static var _touched: Array = []
static var _files =  {}
static var _icons =  {}


static func parse(p: ModPack, out: Dictionary) -> void :
	for rel in Mods.files(p, "weapons", "json"):
		if rel.get_file() != FILE:
			continue
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var dir =  rel.get_base_dir()
		var id =  str(src.get("id", dir.get_file()))
		var w =  {"id": id, "mod": p.id}
		var bad =  _fields(p, dir, src, w, out)
		if bad != "":
			p.error("%s: %s" % [rel, bad])
			continue
		out[id] = w
		ModContent._claim("weapon", id, p)


static func _known(id: String, out: Dictionary) -> bool:
	return out.has(id) or FileAccess.file_exists(WEAPON_DIR + "%s/%s.rdb2fp.json" % [id, id])


static func _file(p: ModPack, dir: String, v: Variant) -> String:
	var f =  p.path(dir.path_join(str(v)))
	return f if f != "" and FileAccess.file_exists(f) else ""


static func _fields(p: ModPack, dir: String, src: Dictionary, w: Dictionary, out: Dictionary) -> String:
	var id: String = w.id
	if not RegEx.create_from_string("^[A-Za-z0-9_]{2,40}$").search(id):
		return Lang.t("武器 id 只能包含字母、数字和下划线")
	var base =  str(src.get("base", id))
	if src.has("base") and not _known(base, out):
		return Lang.t("未找到可继承的武器「%s」") % base
	var builtin =  _known(id, {})
	for key: String in src:
		var v: Variant = src[key]
		match key:
			"id", "base":
				pass
			"slot":
				if not str(v) in SLOTS:
					return "slot = primary | secondary | special"
				w.slot = str(v)
			"name", "desc":
				w[key] = v
			"category":
				if cat_key(v) == "":
					return Lang.t("category 必须是文字，或 {\"zh\": ..., \"en\": ...}")
				w.category = v
			"stats", "recoil", "handling", "scope", "mount", "sounds", "hold":
				if not v is Dictionary:
					return Lang.t("%s 必须是一个对象") % key
				var row =  {}
				var err =  _row(p, dir, key, v, row)
				if err != "":
					return "%s: %s" % [key, err]
				if w.has(key):
					row.merge(w[key], false)
				w[key] = row
			"npc":
				if not str(v) in NPC_KINDS:
					return "npc = " + " | ".join(NPC_KINDS)
				w.npc = str(v)
			"mass":
				if not (v is float or v is int) or float(v) <= 0.0:
					return Lang.t("mass 必须是正数")
				w.mass = float(v)
			"one_hand", "hidden":
				w[key] = bool(v)
			"mode", "alt", "infinite", "projectile", "throw", "med":
				var err =  ModArms.parse(p, dir, key, v, w)
				if err != "":
					return err
			"patch":
				if not v is Dictionary:
					return Lang.t("patch 必须是一个对象（深度合并进动画文件 .rdb2fp.json）")
				w.patch = v
			"action", "modes", "feed", "anims", "eject", "beam", "fire_fx", "impact_fx", "events":
				var got =  GunMech.clean(key, v, _resolver(p, dir))
				if got[1] != "":
					return str(got[1])
				var st: Dictionary = w.get("stats", {})
				st[key] = got[0]
				w.stats = st
			"sockets":
				var socks: Variant = ModGunsmith.parse_sockets(p, dir, v)
				if socks is String:
					return str(socks)
				w.sockets = socks
			"model", "sidecar", "icon", "slot_icon":
				var f =  _file(p, dir, v)
				if f == "":
					return Lang.t("未找到文件 %s") % str(v)
				w[key] = f
			_:
				p.warn(Lang.t("%s：未知字段 %s") % [dir, key])
	if not w.has("sidecar"):
		var own =  _file(p, dir, "%s.rdb2fp.json" % id)
		if own != "":
			w.sidecar = own
	if w.has("sidecar"):
		var side: Variant = Mods.read_json(p, dir.path_join(str(w.sidecar).get_file()))
		if not side is Dictionary or not (side as Dictionary).has("clips") or not (side as Dictionary).has("format"):
			return Lang.t("动画文件 %s 缺少 format / clips") % str(w.sidecar).get_file()
		if not w.has("model"):
			var fp =  _file(p, dir, str(((side as Dictionary).get("files", {}) as Dictionary).get("fp", "")))
			if fp == "":
				return Lang.t("动画文件中 files.fp 指向的模型不存在")
			w.model = fp
	if not builtin and base == id:
		if not w.has("slot"):
			return Lang.t("新武器必须指定 slot，或通过 base 继承已有武器")
		if not w.has("sidecar"):
			return Lang.t("新武器必须提供动画文件 %s.rdb2fp.json，或通过 base 继承已有武器") % id
	w.base = base
	return ""


static func _schema(key: String) -> Dictionary:
	var table: Dictionary = {}
	match key:
		"stats":
			table = FPWeapon.BUILTIN_STATS
		"recoil":
			table = WeaponRecoil.BUILTIN_PROFILES
		"handling":
			table = WeaponMotion.BUILTIN_HANDLING
		"hold":
			return ModWeaponFeel.hold_defaults("")
		"scope":
			table = WeaponScope.BUILTIN_OPTICS
		"mount":
			table = WeaponOptic.BUILTIN_MOUNTS
	var out =  {}
	for id: String in table:
		var row: Dictionary = table[id]
		for f: String in row:
			if not out.has(f):
				out[f] = row[f]
	if key == "handling":
		out.merge(ModWeaponFeel.HANDLING_EXTRA)
	return out


static func _row(p: ModPack, dir: String, key: String, src: Dictionary, row: Dictionary) -> String:
	if key == "sounds":
		for k: String in src:
			row[k] = str(src[k])
		return ""
	var schema =  _schema(key)
	for f: String in src:
		var v: Variant = src[f]
		if key == "stats" and GunMech.is_key(f):
			var got =  GunMech.clean(f, v, _resolver(p, dir))
			if got[1] != "":
				return str(got[1])
			row[f] = got[0]
			continue
		var like: Variant = schema.get(f)
		if f == "reticle":
			var tex =  _file(p, dir, v)
			if tex == "":
				return Lang.t("未找到文件 %s") % str(v)
			row[f] = tex
			continue
		if f == "sprint" and key == "handling":
			if not WeaponMotion.SPRINT_POSES.has(str(v)):
				return "sprint = " + " | ".join(WeaponMotion.SPRINT_POSES.keys())
			row[f] = str(v)
			continue
		var c: Variant = _coerce(v, like)
		if c == null:
			return Lang.t("%s 的值无效") % f
		if like == null:
			p.warn(Lang.t("%s.%s：内置武器不包含此字段") % [key, f])
		row[f] = c
	return ""


static func _resolver(p: ModPack, dir: String) -> Callable:
	return func(rel: String) -> String:
		var f =  p.path(dir.path_join(rel)) if p != null else ""
		if f == "" or not FileAccess.file_exists(f):
			f = p.path(rel) if p != null else ""
		return f if f != "" and FileAccess.file_exists(f) else ""


static func _coerce(v: Variant, like: Variant) -> Variant:
	if like is Vector3 or like is Vector2 or like is Color:
		var n =  3 if like is Vector3 else (2 if like is Vector2 else 0)
		if like is Color and v is String:
			return Color.from_string(str(v), Color.WHITE) if Color.html_is_valid(str(v)) else null
		if not v is Array:
			return null
		var a: Array = v
		if like is Color:
			n = a.size() if a.size() in [3, 4] else -1
		if a.size() != n:
			return null
		for x: Variant in a:
			if not (x is float or x is int):
				return null
		if like is Vector3:
			return Vector3(a[0], a[1], a[2])
		if like is Vector2:
			return Vector2(a[0], a[1])
		return Color(a[0], a[1], a[2], a[3] if a.size() == 4 else 1.0)
	if like is bool:
		return bool(v) if v is bool else null
	if like is int:
		return int(v) if (v is float or v is int) else null
	if like is float:
		return float(v) if (v is float or v is int) else null
	if like is String:
		return str(v)
	if v is float or v is int or v is bool or v is String:
		return v
	return null


static func apply(weapons: Dictionary) -> void :
	Loadout.PRIMARY = Loadout.BUILTIN_PRIMARY.duplicate(true)
	Loadout.SECONDARY = Loadout.BUILTIN_SECONDARY.duplicate(true)
	Loadout.SPECIAL = Loadout.BUILTIN_SPECIAL.duplicate(true)
	FPWeapon.STATS = FPWeapon.BUILTIN_STATS.duplicate(true)
	FPWeapon.SOUNDS = FPWeapon.BUILTIN_SOUNDS.duplicate(true)
	WeaponRecoil.PROFILES = WeaponRecoil.BUILTIN_PROFILES.duplicate(true)
	WeaponMotion.HANDLING = WeaponMotion.BUILTIN_HANDLING.duplicate(true)
	WeaponScope.OPTICS = WeaponScope.BUILTIN_OPTICS.duplicate(true)
	WeaponOptic.MOUNTS = WeaponOptic.BUILTIN_MOUNTS.duplicate(true)
	FPItem.HOLDS = FPItem.BUILTIN_HOLDS.duplicate(true)
	Gunsmith.SOCKETS = Gunsmith.BUILTIN_SOCKETS.duplicate(true)
	Gunsmith._adapters.clear()
	GunSkin.layouts = GunSkin.LAYOUT.duplicate(true)
	NpcSquads.KIND = NpcSquads.BUILTIN_KIND.duplicate(true)
	DroppedWeapon.MASS = DroppedWeapon.BUILTIN_MASS.duplicate(true)
	Player.ONE_HAND = Player.BUILTIN_ONE_HAND.duplicate(true)
	WeaponDef.sources = {}
	_files = {}
	_icons.clear()
	var touched =  _touched.duplicate()
	for id: String in weapons:
		_one(weapons[id])
		touched.append(id)
	for id: String in touched:
		WeaponDef._scenes.erase(id)
		WeaponDef._loaded.erase(id)
	_touched = weapons.keys()
	ModArms.apply(weapons)
	Loadout.revalidate()


static func verify(weapons: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	for id: String in weapons:
		var w: Dictionary = weapons[id]
		if (w.has("model") or w.has("sidecar") or w.has("patch")) and WeaponDef.load_weapon(id) == null:
			var p =  Mods.find(str(w.mod))
			if p != null:
				p.error(Lang.t("无法读取武器 %s 的模型或动画（详见错误日志）") % id)
			bad.append(str(w.mod))
			continue
		var st: Dictionary = FPWeapon.STATS.get(id, {})
		var pk =  Mods.find(str(w.mod))
		if pk == null or st.is_empty() or not (w.has("stats") or w.has("model") or w.has("sidecar")):
			continue
		var def =  WeaponDef.load_weapon(id)
		var why =  GunMech.check(st, def)
		if why != "":
			pk.error("%s: %s" % [id, why])
		for k in ["fire_fx", "impact_fx"]:
			if str(st.get(k, "")) != "" and not ModFX.has(str(st[k])):
				pk.error(Lang.t("%s: 未找到特效「%s」（%s）") % [id, str(st[k]), k])
	return bad


static func cat_key(v: Variant) -> String:
	if v is Dictionary:
		var d: Dictionary = v
		for k in ["zh", "en"]:
			if str(d.get(k, "")).strip_edges() != "":
				return str(d[k]).strip_edges().left(40)
		for x: Variant in d.values():
			if str(x).strip_edges() != "":
				return str(x).strip_edges().left(40)
		return ""
	if v is String:
		return str(v).strip_edges().left(40)
	return ""


static func category_of(id: String) -> Dictionary:
	var row: Dictionary = _slot_of(id).get(id, {})
	if str(row.get("category_key", "")) == "":
		return {}
	return {"key": str(row.category_key), "name": str(row.get("category", row.category_key))}


static func _slot_of(id: String) -> Dictionary:
	for d: Dictionary in [Loadout.PRIMARY, Loadout.SECONDARY, Loadout.SPECIAL]:
		if d.has(id):
			return d
	return {}


static func _one(w: Dictionary) -> void :
	var id: String = w.id
	var base: String = w.base
	if base != id:
		_inherit(base, id)
	if w.has("slot") or w.has("hidden"):
		var row: Dictionary = _slot_of(id).get(id, {"name": id, "desc": ""})
		for d: Dictionary in [Loadout.PRIMARY, Loadout.SECONDARY, Loadout.SPECIAL]:
			d.erase(id)
		if not bool(w.get("hidden", false)):
			var to: Dictionary = Loadout.PRIMARY
			match str(w.get("slot", _slot_name(base))):
				"secondary":
					to = Loadout.SECONDARY
				"special":
					to = Loadout.SPECIAL
			to[id] = row
	var slot_row: Dictionary = _slot_of(id).get(id, {})
	for key in ["name", "desc"]:
		if w.has(key) and not slot_row.is_empty():
			slot_row[key] = ModContent.text(w[key])
	if w.has("category") and not slot_row.is_empty():
		slot_row.category = ModContent.text(w.category)
		slot_row.category_key = cat_key(w.category)
	_merge(FPWeapon.STATS, id, w.get("stats", {}))
	_merge(FPWeapon.SOUNDS, id, w.get("sounds", {}))
	_merge(WeaponRecoil.PROFILES, id, w.get("recoil", {}))
	_merge(WeaponMotion.HANDLING, id, w.get("handling", {}))
	_merge(WeaponScope.OPTICS, id, w.get("scope", {}))
	_merge(WeaponOptic.MOUNTS, id, w.get("mount", {}))
	_merge(FPItem.HOLDS, id, w.get("hold", {}))
	if w.has("sockets"):
		var table: Dictionary = (Gunsmith.SOCKETS.get(id, {}) as Dictionary).duplicate(true)
		for slot: String in w.sockets:
			table[slot] = (w.sockets[slot] as Dictionary).duplicate(true)
		Gunsmith.SOCKETS[id] = table
	if w.has("npc"):
		NpcSquads.KIND[id] = w.npc
	if w.has("mass"):
		DroppedWeapon.MASS[id] = w.mass
	if w.has("one_hand"):
		Player.ONE_HAND.erase(id)
		if bool(w.one_hand):
			Player.ONE_HAND.append(id)
	if w.has("model") or w.has("sidecar") or w.has("patch"):
		var src: Dictionary = WeaponDef.sources.get(id, _builtin_source(id)).duplicate()
		if w.has("sidecar"):
			src.sidecar = w.sidecar
		if w.has("model"):
			src.fp = w.model
		if w.has("patch"):
			var merged: Dictionary = (src.get("patch", {}) as Dictionary).duplicate(true)
			WeaponDef.patch(merged, w.patch)
			src.patch = merged
		WeaponDef.sources[id] = src
	var files: Dictionary = _files.get(id, {})
	for key in ["icon", "slot_icon"]:
		if w.has(key):
			files[key] = w[key]
	_files[id] = files


static func _inherit(base: String, id: String) -> void :
	var row: Dictionary = _slot_of(base).get(base, {})
	if not row.is_empty():
		_slot_of(base)[id] = row.duplicate(true)
	for table: Dictionary in [FPWeapon.STATS, FPWeapon.SOUNDS, WeaponRecoil.PROFILES, WeaponMotion.HANDLING, 
			WeaponScope.OPTICS, WeaponOptic.MOUNTS, FPItem.HOLDS, NpcSquads.KIND, DroppedWeapon.MASS, Gunsmith.SOCKETS, 
			GunSkin.layouts]:
		if table.has(base):
			var v: Variant = table[base]
			table[id] = (v as Dictionary).duplicate(true) if v is Dictionary else v
	if Player.ONE_HAND.has(base) and not Player.ONE_HAND.has(id):
		Player.ONE_HAND.append(id)
	WeaponDef.sources[id] = (WeaponDef.sources.get(base, _builtin_source(base)) as Dictionary).duplicate()
	var files: Dictionary = (_files.get(base, {}) as Dictionary).duplicate()
	files.of = str(files.get("of", base))
	_files[id] = files


static func _builtin_source(id: String) -> Dictionary:
	var dir =  WEAPON_DIR + id + "/"
	return {"dir": dir, "sidecar": dir + "%s.rdb2fp.json" % id}


static func _slot_name(id: String) -> String:
	if Loadout.SECONDARY.has(id):
		return "secondary"
	if Loadout.SPECIAL.has(id):
		return "special"
	return "primary"


static func _merge(table: Dictionary, id: String, row: Dictionary) -> void :
	if row.is_empty():
		return
	var cur: Dictionary = table.get(id, {})
	cur = cur.duplicate(true)
	cur.merge(row, true)
	table[id] = cur


static func icon(id: String, white =  false) -> Texture2D:
	var key =  id + ("#w" if white else "")
	if _icons.has(key):
		return _icons[key]
	var files: Dictionary = _files.get(id, {})
	var tex: Texture2D = null
	var own =  str(files.get("slot_icon" if white else "icon", ""))
	if own != "":
		tex = ModAssets.texture(own, false)
	else:
		var of =  str(files.get("of", id))
		var path =  (WHITE_DIR if white else ICON_DIR) + of + ".png"
		if of != "" and ResourceLoader.exists(path):
			tex = load(path) as Texture2D
	_icons[key] = tex
	return tex


static func reticle(id: String) -> Texture2D:
	var path =  str((WeaponScope.OPTICS.get(id, {}) as Dictionary).get("reticle", ""))
	if path == "":
		return null
	if path.begins_with("res://"):
		return load(path) as Texture2D
	return ModAssets.texture(path)
