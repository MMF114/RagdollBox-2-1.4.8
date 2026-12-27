class_name ModGunsmith
extends RefCounted

const INFO_KEYS =  ["kind", "kg", "recoil", "ads", "reload", "mag", "zoom", "hip", "lumen"]


static func attachments(lua: ModLua, wid: String) -> Variant:
	if not FPWeapon.STATS.has(wid):
		return lua.bad(Lang.t("未找到枪械「%s」") % wid) if wid != "" else lua.bad("rdb.attachments(weapon_id)")
	var out =  {}
	for s in Gunsmith.slots_for(wid):
		out[s] = Array(Gunsmith.options(wid, s))
	return out


static func attachment(lua: ModLua, id: String) -> Variant:
	var p =  Gunsmith.part(id)
	if p.is_empty() or not Gunsmith.PARTS.has(id):
		return lua.bad(Lang.t("未找到配件「%s」") % id) if id != "" else lua.bad("rdb.attachment(part_id)")
	var out =  {"id": id, "slot": str(p.get("slot", "")), "name": Gunsmith.part_name(id), "desc": Gunsmith.part_desc(id)}
	for k in INFO_KEYS:
		if p.has(k):
			out[k] = p[k]
	return out


static func gun_of(p: Player, which: Variant) -> int:
	if which == null:
		return p.weapons.find(p.weapon)
	if which is int or which is float:
		return int(which) - 1
	if which is String:
		for i in p.weapons.size():
			if p.weapons[i] != null and p.weapons[i].def != null and p.weapons[i].def.id == str(which):
				return i
	return -1


static func read(w: FPWeapon) -> Dictionary:
	var parts =  Gunsmith.unpack(w.build)
	return {"weapon": w.def.id, "build": w.build, "parts": parts, "gadget": w.gadget_on, "has_gadget": w.has_gadget(), 
		"zoom": w.zoom(), "zooms": Array(w._zooms), "mass": Gunsmith.mass_of(w.def.id, w.build)}


static func run(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.gunsmith(player, [weapon_id | slot], [build | {slot = part_id | false} | false])"
	var p =  ModApi.node(ModApi._arg(args, 0)) as Player
	if p == null:
		return lua.bad(usage)
	var i =  gun_of(p, ModApi._arg(args, 1))
	if i < 0 or i >= p.weapons.size() or not (p.weapons[i] is FPWeapon):
		return null
	var w =  p.weapons[i] as FPWeapon
	if args.size() < 3 or args[2] == null:
		return read(w)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能改装武器（仅主机脚本可修改世界）"))
	if not Gunsmith.can_modify(w.def.id):
		return false
	var want: Variant = args[2]
	var b =  w.build
	if want is bool and not bool(want):
		b = ""
	elif want is String:
		b = str(want)
		for id in b.split(Gunsmith.SEP, false):
			if not Gunsmith.options(w.def.id, Gunsmith.slot_of(id)).has(id):
				return lua.bad(Lang.t("配件「%s」不能装在 %s 上（可用配件见 rdb.attachments）") % [id, w.def.id])
	elif want is Dictionary:
		for k: Variant in want:
			var slot =  str(k)
			if not Gunsmith.SLOTS.has(slot) and slot != GunSkin.WHOLE:
				return lua.bad("slot = " + " | ".join(Gunsmith.SLOTS))
			var v: Variant = (want as Dictionary)[k]
			var pid =  "" if v == null or (v is bool and not bool(v)) else str(v)
			if pid != "" and not Gunsmith.options(w.def.id, slot).has(pid):
				return lua.bad(Lang.t("配件「%s」不能装在 %s 的 %s 槽（可用配件见 rdb.attachments）") % [pid, w.def.id, slot])
			b = Gunsmith.with_part(w.def.id, b, slot, pid)
	else:
		return lua.bad(usage)
	b = Gunsmith.clean(w.def.id, b)
	if b == w.build:
		return true
	if i >= p.weapon_keys.size():
		return false
	return NetGunsmith.apply(p, p.weapon_keys[i], b, "script")


static func gadget(lua: ModLua, args: Array) -> Variant:
	var p =  ModApi.node(ModApi._arg(args, 0)) as Player
	if p == null:
		return lua.bad("rdb.gadget(player, [on])")
	var w =  p.weapon as FPWeapon
	if w == null or not w.has_gadget():
		return null
	if args.size() < 2 or args[1] == null:
		return w.gadget_on
	if lua.client:
		return lua.bad(Lang.t("客户端脚本只能读取 rdb.gadget(player)"))
	var on =  bool(args[1])
	if on != w.gadget_on:
		w.set_gadget(on)
		NetGunsmith.gadget_changed(p, w)
	return on


const PART_DIR =  "attachments"
const PART_SLOTS =  ["optic", "tactical", "under", "mag", "muzzle", "magnifier"]
const PART_KINDS =  ["dot", "scope", "light", "laser", "combo", "grip", "carrier", "quiver", "mag", "flash", "brake", 
	"suppressor", "magnifier"]
const PART_NUM =  ["kg", "recoil", "ads", "hip", "reload", "ads_fov", "eye", "field_fill", "clear_radius", "shadow_shift", 
	"reticle_mrad", "reticle_energy", "dot_mrad", "ring_mrad", "mag_reticle_mrad", "lumen", "seat", "flash", "flash_w", 
	"flash_light", "smoke", "sparks", "report", "fire_db", "r_min"]
const PART_TEXT =  ["name", "desc", "ring", "flip", "fold", "mag_reticle", "front_fix"]
const SIDES =  ["top", "bottom", "left", "right"]


static func parse_parts(p: ModPack, out: Dictionary) -> void :
	for rel in Mods.files(p, PART_DIR, "json"):
		var raw: Variant = Mods.read_json(p, rel)
		if not raw is Dictionary:
			continue
		var src: Dictionary = raw
		var id =  str(src.get("id", rel.get_file().get_basename()))
		var row: Variant = _part(p, rel.get_base_dir(), id, src)
		if row is String:
			p.error("%s: %s" % [rel, row])
			continue
		if out.has(id):
			p.warn(Lang.t("%s：配件 id「%s」和其他模组重复，后加载的生效") % [rel, id])
		out[id] = row


static func _part(p: ModPack, dir: String, id: String, src: Dictionary) -> Variant:
	if not RegEx.create_from_string("^[a-z0-9_]{2,40}$").search(id):
		return Lang.t("配件 id 只能包含小写字母、数字和下划线（2–40 个字符）")
	var row: Dictionary = (Gunsmith.BUILTIN_PARTS.get(id, {}) as Dictionary).duplicate(true)
	if src.has("model"):
		row.erase("file")
		row.erase("stretch")
	row.mod = p.id
	for key: String in src:
		var v: Variant = src[key]
		if key in PART_NUM:
			if not (v is float or v is int):
				return Lang.t("%s 必须是数字") % key
			row[key] = float(v)
			continue
		if key in PART_TEXT:
			row[key] = ModContent.text(v) if key in ["name", "desc"] else str(v)
			continue
		match key:
			"id":
				pass
			"slot":
				if not str(v) in PART_SLOTS:
					return "slot = " + " / ".join(PART_SLOTS)
				row.slot = str(v)
			"kind":
				if not str(v) in PART_KINDS:
					return "kind = " + " / ".join(PART_KINDS)
				row.kind = str(v)
			"mag":
				if not (v is float or v is int) or int(v) < 1:
					return Lang.t("mag 必须是正整数")
				row.mag = clampi(int(v), 1, 999)
			"zoom":
				if not v is Array or (v as Array).is_empty():
					return "zoom = [1.0, 4.0, ...]"
				var z: Array = []
				for x: Variant in v:
					z.append(clampf(float(x), 1.0, 40.0) if x is float or x is int else 1.0)
				row.zoom = z.slice(0, ModWeaponFeel.ZOOM_MAX)
			"reticle_color":
				var c: Variant = ModFX.color(v)
				if c == null:
					return Lang.t("reticle_color 必须是颜色")
				row.reticle_color = c
			"reticle":
				var f =  str(v)
				if f.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]:
					f = p.path(dir.path_join(f))
					if f == "" or not ModAssets.exists(f):
						return Lang.t("未找到图片 %s") % str(v)
				row.reticle = f
			"model", "icon":
				var f =  p.path(dir.path_join(str(v)))
				if f == "" or not FileAccess.file_exists(f):
					return Lang.t("未找到文件 %s") % str(v)
				row[key] = f
			"fits":
				if not v is Array:
					return "fits = [\"AK47\", \"M16\", ...]"
				var guns: Array = []
				for g: Variant in v:
					guns.append(str(g))
				row.fits = guns
			"kg_for":
				if not v is Dictionary:
					return "kg_for = {\"AK47\": 0.3}"
				var kf =  {}
				for g: Variant in v:
					kf[str(g)] = float((v as Dictionary)[g]) if (v as Dictionary)[g] is float or (v as Dictionary)[g] is int else 0.0
				row.kg_for = kf
			_:
				p.warn(Lang.t("%s：未知字段 %s") % [dir, key])
	if not row.has("slot"):
		return Lang.t("配件必须指定 slot")
	if not row.has("model") and not Gunsmith.BUILTIN_PARTS.has(id):
		return Lang.t("新配件必须提供 model（.glb / .gltf）")
	if not row.has("kind"):
		row.kind = {"optic": "dot", "tactical": "light", "under": "grip", "mag": "mag", "muzzle": "brake", "magnifier": "magnifier"}[row.slot]
	if str(row.kind) == "scope" and not row.has("zoom"):
		return Lang.t("瞄镜（kind = scope）必须提供 zoom")
	if str(row.kind) in ["scope", "dot", "magnifier"] and not row.has("zoom"):
		row.zoom = [1.0]
	if str(row.kind) == "scope":
		if not row.has("reticle"):
			row.reticle = "acog"
		if not row.has("reticle_mrad"):
			row.reticle_mrad = 60.0
	if not row.has("kg"):
		row.kg = 0.0
	if not row.has("name"):
		row.name = id
	if not row.has("desc"):
		row.desc = ""
	return row


static func use_parts(parts: Dictionary) -> void :
	Gunsmith.PARTS = Gunsmith.BUILTIN_PARTS.merged(GunSkin.all()).duplicate(true)
	for id: String in parts:
		Gunsmith.PARTS[id] = parts[id]
	Gunsmith._shapes.clear()


static func fit_parts(parts: Dictionary) -> void :
	for id: String in parts:
		var row: Dictionary = parts[id]
		for gun: Variant in row.get("fits", []):
			var table: Dictionary = Gunsmith.SOCKETS.get(str(gun), {})
			if not table.has(row.slot):
				var mod =  Mods.find(str(row.get("mod", "")))
				if mod != null:
					mod.warn(Lang.t("配件「%s」：%s 没有 %s 挂点（可在武器的 sockets 里加）") % [id, str(gun), str(row.slot)])
				continue
			var s: Dictionary = table[row.slot]
			var list: Array = (s.get("parts", []) as Array).duplicate()
			if not list.has(id):
				list.append(id)
			s.parts = list


static func parse_sockets(p: ModPack, dir: String, v: Variant) -> Variant:
	if not v is Dictionary:
		return Lang.t("sockets 必须是一个对象：{optic = {...}, mag = {...}}")
	var out =  {}
	for slot: String in v:
		if not slot in PART_SLOTS:
			return "sockets.%s: slot = %s" % [slot, " / ".join(PART_SLOTS)]
		var src: Variant = (v as Dictionary)[slot]
		if not src is Dictionary:
			return Lang.t("sockets.%s 必须是一个对象") % slot
		var row =  {"pos": Vector3.ZERO, "parts": []}
		for key: String in src:
			var x: Variant = (src as Dictionary)[key]
			match key:
				"pos":
					var at: Variant = ModApi.vec(x)
					if at == null:
						return "sockets.%s.pos = [x, y, z]" % slot
					row.pos = at
				"side":
					if not str(x) in SIDES:
						return "sockets.%s.side = %s" % [slot, " / ".join(SIDES)]
					row.side = str(x)
				"rail", "bed_w":
					if not (x is float or x is int):
						return Lang.t("sockets.%s.%s 必须是数字") % [slot, key]
					row[key] = clampf(float(x), 0.0, 1.0)
				"parts", "hide":
					if not x is Array:
						return "sockets.%s.%s = [\"...\"]" % [slot, key]
					var names: Array = []
					for n: Variant in x:
						names.append(str(n))
					row[key] = names
				"parent", "none", "label":
					row[key] = ModContent.text(x) if key in ["none", "label"] else str(x)
				"shift", "lift", "dot":
					if not x is Dictionary:
						return "sockets.%s.%s = {part_id = 0.01}" % [slot, key]
					var m =  {}
					for k2: Variant in x:
						var n2: Variant = (x as Dictionary)[k2]
						m[str(k2)] = clampf(float(n2), -1.0, 1.0) if n2 is float or n2 is int else 0.0
					row[key] = m
				"bed":
					if not x is Array:
						return "sockets.%s.bed = [0.001, ...]" % slot
					var b: Array = []
					for n3: Variant in x:
						b.append(clampf(float(n3), -0.1, 0.1) if n3 is float or n3 is int else 0.0)
					row.bed = b
				"mount":
					if not x is Dictionary or not Gunsmith.ADAPTERS.has(str((x as Dictionary).get("id", ""))):
						return "sockets.%s.mount = {id = %s, z, yaw}" % [slot, " / ".join(Gunsmith.ADAPTERS.keys())]
					var md: Dictionary = x
					row.mount = {"id": str(md.id), "z": float(md.get("z", 0.0)), "yaw": deg_to_rad(float(md.get("yaw", 0.0)))}
				"posts":
					if not x is Array:
						return "sockets.%s.posts = [[[x, y, z], [w, h, d]], ...]" % slot
					var posts: Array = []
					for pair: Variant in x:
						var a: Variant = ModApi.vec((pair as Array)[0]) if pair is Array and (pair as Array).size() == 2 else null
						var b2: Variant = ModApi.vec((pair as Array)[1]) if pair is Array and (pair as Array).size() == 2 else null
						if a == null or b2 == null:
							return "sockets.%s.posts = [[[x, y, z], [w, h, d]], ...]" % slot
						posts.append([a, b2])
					row.posts = posts
				_:
					p.warn(Lang.t("%s：sockets.%s 未知字段 %s") % [dir, slot, key])
		if row.has("rail") and not row.has("side"):
			row.side = "top"
		out[slot] = row
	return out
