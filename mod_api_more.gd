class_name ModApiMore
extends RefCounted

const TEXT_LEN =  400
const SHOT_KEYS =  ["pos", "look", "offset", "fov", "time", "hold", "smooth", "roll", "ease", "turn", "part", "look_part", "out"]


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	var a0: Variant = ModApi._arg(args, 0)
	if name.begins_with("nav_") and name != "nav_point":
		return ModNav.run(lua, name, args)
	match name:
		"camera":
			return _camera(lua, args)
		"view":
			return _view(lua, args)
		"cutscene":
			return _cutscene(lua, args)
		"screen":
			return _screen(lua, args)
		"flash":
			return _flash(lua, args)
		"fade":
			return _fade(lua, args)
		"slowmo":
			if lua.client:
				return false
			var o =  ModApiExt._opts(args, 2)
			return ModCam.slowmo(ModApi._num(a0, 0.3), ModApi._num(ModApi._arg(args, 1), 0.0), ModApi._num(o.get("ramp"), 0.25))
		"text3d":
			return _text3d(lua, args)
		"sprite":
			return _sprite(lua, args)
		"light":
			return _light(lua, args)
		"decal":
			return _decal(lua, args)
		"fx_follow":
			return _fx_follow(lua, args)
		"vehicles":
			return _vehicles()
		"vehicle":
			return _vehicle(ModApi.node(a0))
		"enter":
			return _enter(lua, ModApi.node(a0), ModApi.node(ModApi._arg(args, 1)), str(ModApi._arg(args, 2, "")))
		"exit":
			var ep =  ModApi.node(a0) as Player
			if ep == null or ep.seat == null:
				return false
			ep.leave_vehicle_now()
			return true
		"drive":
			return _drive(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"vehicle_damage":
			return _vehicle_damage(lua, ModApi.node(a0), ModApi._arg(args, 1, {}))
		"path":
			return _path(lua, args)
		"nav_point":
			var np: Variant = ModApi.vec(a0)
			if np == null:
				return lua.bad("rdb.nav_point(pos)")
			var nav =  NavWorld.of(ModScripts.world) if ModScripts.live() else null
			return nav.closest(np) if nav != null and nav.map.is_valid() else null
		"chat":
			return _chat(lua, args)
		"team":
			return _team(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"time_of_day":
			if a0 == null:
				return ModWorld.hour if ModWorld.hour >= 0.0 else null
			if lua.client or not (a0 is float or a0 is int):
				return lua.bad("rdb.time_of_day([hour 0-24])") if not lua.client else false
			var h =  fposmod(float(a0), 24.0)
			ModNet.env.merge(ModWorld.time_env(h), true)
			ModNet.env.hour = h
			ModWorld.apply_time(h)
			ModNet.send(ModNet.Op.TIME, [h])
			return true
		"set_setting":
			var p =  lua.pack
			var key =  str(a0)
			if Mods.setting_owner(p, key) == null:
				return lua.bad(Lang.t("mod.json 中未定义设置「%s」") % key)
			Mods.set_setting(p, key, ModApi._arg(args, 1))
			return Mods.setting(p, key)
		"weapon":
			var wp =  ModApi.node(a0)
			var held: Variant = null
			if wp is Player and (wp as Player).weapon != null and (wp as Player).weapon.def != null:
				held = (wp as Player).weapon.def.id
			elif wp is Npc and (wp as Npc).hands != null and (wp as Npc).hands.weapon != null and (wp as Npc).hands.weapon.def != null:
				held = (wp as Npc).hands.weapon.def.id
			return held
		"camera_look":
			return _camera_look(lua, a0)
		"view_offset":
			return _view_offset(lua, a0)
		"progress":
			return _progress(lua, args)
		"text":
			return _text(lua, args)
		"date":
			var t =  Time.get_datetime_dict_from_system()
			return {"year": t.year, "month": t.month, "day": t.day, "hour": t.hour, "min": t.minute, "sec": t.second, 
				"weekday": t.weekday, "unix": int(Time.get_unix_time_from_system())}
		"touch":
			return TouchInput.active
		"lang":
			return "en" if Lang.is_en() else "zh"
	return ModApiGui.run(lua, name, args)


static func _free_look(v: Variant) -> Dictionary:
	if v is bool and bool(v):
		v = {}
	if not v is Dictionary:
		return {}
	var d: Dictionary = v
	var out =  {"yaw": deg_to_rad(clampf(ModApi._num(d.get("yaw"), 60.0), 0.0, 180.0)), 
		"up": deg_to_rad(clampf(ModApi._num(d.get("up", d.get("pitch")), 30.0), 0.0, 89.0)), 
		"down": deg_to_rad(clampf(ModApi._num(d.get("down", d.get("pitch")), 30.0), 0.0, 89.0)), 
		"speed": clampf(ModApi._num(d.get("speed"), 1.0), 0.05, 5.0)}
	var eye: Variant = ModApi.vec(d.get("eye"))
	if eye != null:
		out.eye = (eye as Vector3).limit_length(4.0)
	if d.has("start_yaw"):
		out.yaw0 = deg_to_rad(ModApi._num(d.start_yaw, 0.0))
	if d.has("start_pitch"):
		out.pitch0 = deg_to_rad(ModApi._num(d.start_pitch, 0.0))
	return out


static func _camera_look(lua: ModLua, who: Variant) -> Variant:
	var p =  ModApi.node(who) as Player
	if lua.client:
		var cam =  ModCam.current
		if cam == null or not is_instance_valid(cam) or cam.free.is_empty() or not cam.cam.current:
			return null
		return {"yaw": rad_to_deg(cam.look.x), "pitch": rad_to_deg(cam.look.y)}
	if p == null:
		return lua.bad("rdb.camera_look(player)")
	var v: Variant = ModCam.look_of(p)
	if v == null:
		return null
	return {"yaw": (v as Vector2).x, "pitch": (v as Vector2).y}


static func _view_offset(lua: ModLua, o: Variant) -> Variant:
	if o == null:
		return {"pos": ModCam.offset_pos, "rot": Vector3(rad_to_deg(ModCam.offset_rot.x), rad_to_deg(ModCam.offset_rot.y), 
			rad_to_deg(ModCam.offset_rot.z)), "time": ModCam.offset_tau}
	if o is bool and not bool(o):
		ModCam.set_offset(Vector3.ZERO, Vector3.ZERO, ModCam.offset_tau)
		return true
	if not o is Dictionary:
		return lua.bad("rdb.view_offset({pos = vec3, rot = vec3(pitch, yaw, roll), time = s} | false)")
	var d: Dictionary = o
	var pos: Variant = ModApi.vec(d.get("pos")) if d.has("pos") else Vector3.ZERO
	var rot: Variant = ModApi.vec(d.get("rot")) if d.has("rot") else Vector3.ZERO
	if pos == null or rot == null:
		return lua.bad("rdb.view_offset({pos = vec3, rot = vec3(pitch, yaw, roll), time = s} | false)")
	ModCam.set_offset(pos, rot, ModApi._num(d.get("time"), ModCam.offset_tau))
	return true


static func _progress(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var o: Variant = ModApi._arg(args, 1)
	if who is Dictionary and o == null and args.size() <= 1:
		o = who
		who = null
	if o != null and not o is Dictionary:
		return lua.bad("rdb.progress(player | nil, {time, value, text, color} | nil)")
	var d =  {}
	if o is Dictionary:
		var od: Dictionary = o
		if od.has("value"):
			d.value = clampf(ModApi._num(od.value, 0.0), 0.0, 1.0)
		else:
			d.time = clampf(ModApi._num(od.get("time"), 0.6), 0.05, 60.0)
		if od.has("text"):
			d.text = str(od.text).left(60)
		if od.has("color"):
			d.color = str(od.color)
	var target: Variant = _targets(lua, who)
	if not lua.client and who != null and target == null:
		return null
	_send_view(lua, ModNet.Op.PROGRESS, [lua.pack.id, d], target)
	return true


static func _text(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var words: Variant = ModApi._arg(args, 1)
	if key == "" or not (words == null or words is String or words is float or words is int):
		return lua.bad("rdb.text(key, text | nil, {anchor, x, y, size, color, font, outline}, [player])")
	var o =  ModApiExt._opts(args, 2)
	var row =  [lua.pack.id, key, "" if words == null else str(words).left(ModUI.TEXT_MAX), o]
	if lua.client:
		ModNet.apply(ModNet.Op.TEXT, row)
		return true
	var who: Variant = ModApiExt._who(lua, ModApi._arg(args, 3))
	ModNet.send(ModNet.Op.TEXT, row, who as Node)
	return true


static func _targets(lua: ModLua, who: Variant) -> Variant:
	if lua.client:
		return null
	return ModApiExt._who(lua, who)


static func _send_view(lua: ModLua, op: int, row: Array, who: Variant) -> void :
	if lua.client:
		ModNet.apply(op, row)
		return
	ModNet.send(op, row, who as Node)


static func _shot(lua: ModLua, d: Dictionary) -> Dictionary:
	var out =  {}
	for k: String in SHOT_KEYS:
		if not d.has(k):
			continue
		var v: Variant = d[k]
		match k:
			"pos", "offset":
				var p: Variant = ModApi.vec(v)
				if p != null:
					out[k] = p
			"look":
				var lv: Variant = ModApi.vec(v)
				if lv != null:
					out.look = lv
				else:
					var ln =  ModApi.node(v)
					if ln != null:
						out.look_at = ModLooks.ref(ln)
			"ease", "part", "look_part":
				out[k] = str(v)
			"turn":
				out[k] = bool(v)
			_:
				out[k] = clampf(ModApi._num(v, 0.0), -3600.0, 3600.0)
	if d.has("follow"):
		var f =  ModApi.node(d.follow)
		if f != null:
			out.follow = ModLooks.ref(f)
	if d.has("rot"):
		var q: Variant = ModApiPhys.quat_of(d.rot)
		if q != null:
			out.rot = q
	if d.has("free_look"):
		var fl =  _free_look(d.free_look)
		if not fl.is_empty():
			out.free_look = fl
	if out.has("fov"):
		out.fov = clampf(float(out.fov), 5.0, 150.0)
	if out.has("smooth"):
		out.smooth = clampf(float(out.smooth), 0.0, 0.98)
	if d.has("hud"):
		out.hud = bool(d.hud)
	if d.has("lock"):
		out.lock = bool(d.lock)
	return out


static func _camera(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var o: Variant = ModApi._arg(args, 1)
	if who is Dictionary and o == null:
		o = who
		who = null
	if not lua.client and who != null and _targets(lua, who) == null:
		return null
	if o == null or (o is bool and not bool(o)):
		_send_view(lua, ModNet.Op.CAM, ["release", {"time": ModApi._num(ModApi._arg(args, 2), 0.6)}], _targets(lua, who))
		return true
	if not o is Dictionary:
		return lua.bad("rdb.camera(player | nil, {pos, look, follow, offset, fov, time, smooth, hud, lock} | nil)")
	var d =  _shot(lua, o)
	if not d.has("time"):
		d.time = 0.6
	_send_view(lua, ModNet.Op.CAM, ["set", d], _targets(lua, who))
	return true


static func _view(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var mode =  str(ModApi._arg(args, 1, "first"))
	if who is String:
		mode = str(who)
		who = null
	if mode != "first" and mode != "third":
		return lua.bad("rdb.view(player | nil, \"first\" | \"third\", {distance, height, side, time})")
	var o =  ModApiExt._opts(args, 2) if not (ModApi._arg(args, 0) is String) else ModApiExt._opts(args, 1)
	var d =  {"time": ModApi._num(o.get("time"), 0.35)}
	for k in ["distance", "height", "side"]:
		if o.has(k):
			d[k] = ModApi._num(o[k], 0.0)
	_send_view(lua, ModNet.Op.CAM, [mode, d], _targets(lua, who))
	return true


static func _cutscene(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var o: Variant = ModApi._arg(args, 1)
	if who is Dictionary and o == null:
		o = who
		who = null
	if not o is Dictionary or not ((o as Dictionary).get("shots") is Array or (o as Dictionary).get("shots") is Dictionary):
		return lua.bad("rdb.cutscene(player | nil, {shots = {{pos, look, follow, fov, time, hold}, ...}, letterbox, hud, lock})")
	var src: Variant = (o as Dictionary).shots
	var list: Array = (src as Dictionary).values() if src is Dictionary else src
	var shots =  []
	var total =  0.0
	for s: Variant in list.slice(0, ModCam.SHOTS_MAX):
		if s is Dictionary:
			var d =  _shot(lua, s)
			if not d.has("hold"):
				d.hold = 2.0
			total += float(d.get("time", 0.0)) + float(d.hold)
			shots.append(d)
	if shots.is_empty():
		return lua.bad("rdb.cutscene: shots")
	var od: Dictionary = o
	var row =  {"shots": shots, "letterbox": bool(od.get("letterbox", true)), "hud": bool(od.get("hud", false)), 
		"lock": bool(od.get("lock", true))}
	var target: Variant = _targets(lua, who)
	_send_view(lua, ModNet.Op.CAM, ["cut", row], target)
	if not lua.client:
		var players: Array = [target] if target != null else ModApi.players()
		for p: Variant in players:
			ModCam.pending.append([lua, ModApi.id_of(p as Object), ModScripts.clock + total, str(od.get("tag", ""))])
	return total


static func _screen_dict(lua: ModLua, o: Dictionary) -> Dictionary:
	var d =  {}
	for k: String in ModCam.FLOATS:
		if o.has(k):
			d[k] = clampf(ModApi._num(o[k], 0.0), 0.0, 1.0)
	for k: String in ModCam.COLORS:
		if o.has(k):
			var c: Variant = ModFX.color(o[k])
			if c != null:
				d[k] = c
	d.time = clampf(ModApi._num(o.get("time"), 0.3), 0.0, 30.0)
	return d


static func _screen(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var o: Variant = ModApi._arg(args, 1)
	if who is Dictionary and o == null:
		o = who
		who = null
	var d =  {} if o == null else (_screen_dict(lua, o) if o is Dictionary else {})
	if o != null and not o is Dictionary:
		return lua.bad("rdb.screen(player | nil, {vignette, blur, desaturate, letterbox, tint, fade, vignette_color, time} | nil)")
	_send_view(lua, ModNet.Op.SCREEN, [d], _targets(lua, who))
	return true


static func _flash(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var rest =  args.slice(1)
	if who is String or who is Dictionary:
		rest = args
		who = null
	var c: Variant = ModFX.color(ModApi._arg(rest, 0, "#ffffff"))
	if c == null:
		return lua.bad("rdb.flash(player | nil, color, [seconds])")
	_send_view(lua, ModNet.Op.SCREEN, [{"flash": c, "flash_time": clampf(ModApi._num(ModApi._arg(rest, 1), 0.35), 0.02, 10.0), "time": 0.0}], 
		_targets(lua, who))
	return true


static func _fade(lua: ModLua, args: Array) -> Variant:
	var who: Variant = ModApi._arg(args, 0)
	var rest =  args.slice(1)
	if not (who is int) or ModApi.node(who) == null:
		rest = args
		who = null
	var alpha =  clampf(ModApi._num(ModApi._arg(rest, 0), 1.0), 0.0, 1.0)
	var c: Variant = ModFX.color(ModApi._arg(rest, 2, "#000000"))
	var col: Color = c if c != null else Color.BLACK
	col.a = alpha
	_send_view(lua, ModNet.Op.SCREEN, [{"fade": col, "time": clampf(ModApi._num(ModApi._arg(rest, 1), 0.5), 0.0, 30.0)}], _targets(lua, who))
	return true


static func _follow_of(o: Dictionary) -> Array:
	var f =  ModApi.node(o.get("follow"))
	return ModLooks.ref(f) if f != null else [0, 0]


static func _sprite(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var rel =  str(ModApi._arg(args, 1, ""))
	var o =  ModApiExt._opts(args, 2)
	if key == "":
		return lua.bad("rdb.sprite(key, image | nil, {pos, follow, part, offset, size, color, billboard, through, shaded, flip, rot}, [player])")
	rel = ModAssets.with_cut(rel, o.get("cut"), o.get("tol"))
	if rel != "":
		var f =  lua.pack.path(rel)
		if f == "" or not ModAssets.exists(f):
			return lua.bad(Lang.t("未找到图片 %s") % rel)
	var k2 =  "spr:%s:%s" % [lua.pack.id, key]
	var count =  0
	for k: String in ModLooks.rows:
		if k.begins_with("spr:"):
			count += 1
	if rel != "" and count >= ModLooks.SPRITE_MAX and not ModLooks.rows.has(k2):
		return lua.bad(Lang.t("3D 图片数量超过上限（%d 个）") % ModLooks.SPRITE_MAX)
	var bb: Variant = o.get("billboard", "y")
	var mode =  2
	if bb is bool:
		mode = 1 if bool(bb) else 0
	elif str(bb) == "full":
		mode = 1
	elif str(bb) == "none":
		mode = 0
	var col: Variant = ModFX.color(o.get("color", "#ffffff"))
	var pos: Variant = ModApi.vec(o.get("pos"))
	var off: Variant = ModApi.vec(o.get("offset"))
	var rot: Variant = ModApiPhys.quat_of(o.get("rot")) if o.has("rot") else null
	var row =  [lua.pack.id, key, rel] + _follow_of(o) + [str(o.get("part", "")), pos if pos != null else Vector3.ZERO, 
		off if off != null else Vector3.ZERO, clampf(ModApi._num(o.get("size"), 1.0), 0.02, 20.0), col if col != null else Color.WHITE, 
		mode, bool(o.get("through", false)), rot if rot != null else Quaternion.IDENTITY, bool(o.get("shaded", false)), bool(o.get("flip", false)), 
		{"cut": 0, "blend": 1, "prepass": 2}.get(str(o.get("alpha", "prepass")), 2)]
	if lua.client:
		ModLooks.sprite(row)
		return true
	var who: Variant = ModApiExt._who(lua, ModApi._arg(args, 3))
	ModNet.send(ModNet.Op.SPRITE, row, who as Node)
	if who == null and rel != "":
		ModLooks.keep(k2, ModNet.Op.SPRITE, row)
	elif who == null:
		ModLooks.forget(k2)
	return true


static func _text3d(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var text: Variant = ModApi._arg(args, 1)
	var o =  ModApiExt._opts(args, 2)
	if key == "":
		return lua.bad("rdb.text3d(key, text | nil, {pos, follow, part, offset, size, color, billboard, through}, [player])")
	var count =  0
	for k: String in ModLooks.rows:
		if k.begins_with("txt:"):
			count += 1
	if text != null and count >= ModLooks.TEXT_MAX and not ModLooks.rows.has("txt:%s:%s" % [lua.pack.id, key]):
		return lua.bad(Lang.t("3D 文字数量超过上限（%d 个）") % ModLooks.TEXT_MAX)
	var col: Variant = ModFX.color(o.get("color", "#ffffff"))
	var pos: Variant = ModApi.vec(o.get("pos"))
	var off: Variant = ModApi.vec(o.get("offset"))
	var rot: Variant = ModApiPhys.quat_of(o.get("rot")) if o.has("rot") else null
	var row =  [lua.pack.id, key, str(text if text != null else "").left(TEXT_LEN)] + _follow_of(o) + [str(o.get("part", "")), 
		pos if pos != null else Vector3.ZERO, off if off != null else (Vector3(0, 2.1, 0) if o.has("follow") and str(o.get("part", "")) == "" else Vector3.ZERO), 
		clampf(ModApi._num(o.get("size"), 0.25), 0.02, 4.0), col if col != null else Color.WHITE, 
		bool(o.get("billboard", true)), bool(o.get("through", false)), rot if rot != null else Quaternion.IDENTITY]
	if lua.client:
		ModLooks.text3d(row)
		return true
	var who: Variant = ModApiExt._who(lua, ModApi._arg(args, 3))
	ModNet.send(ModNet.Op.TEXT3D, row, who as Node)
	var k2 =  "txt:%s:%s" % [lua.pack.id, key]
	if who == null and text != null and str(text) != "":
		ModLooks.keep(k2, ModNet.Op.TEXT3D, row)
	elif who == null:
		ModLooks.forget(k2)
	return true


static func _light(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var spec: Variant = ModApi._arg(args, 1)
	if key == "" or not (spec == null or spec is Dictionary):
		return lua.bad("rdb.light(key, {type = \"omni\" | \"spot\", pos, follow, part, offset, color, energy, range, angle, dir, shadow} | nil)")
	var o: Dictionary = spec if spec is Dictionary else {}
	var count =  0
	for k: String in ModLooks.rows:
		if k.begins_with("lit:"):
			count += 1
	if spec != null and count >= ModLooks.LIGHT_MAX and not ModLooks.rows.has("lit:%s:%s" % [lua.pack.id, key]):
		return lua.bad(Lang.t("灯光数量超过上限（%d 盏）") % ModLooks.LIGHT_MAX)
	var col: Variant = ModFX.color(o.get("color", "#ffffff"))
	var pos: Variant = ModApi.vec(o.get("pos"))
	var off: Variant = ModApi.vec(o.get("offset"))
	var dir: Variant = ModApi.vec(o.get("dir"))
	var kind =  "" if spec == null else ("spot" if str(o.get("type", "omni")) == "spot" else "omni")
	var row =  [lua.pack.id, key, kind] + _follow_of(o) + [str(o.get("part", "")), pos if pos != null else Vector3.ZERO, 
		off if off != null else Vector3.ZERO, col if col != null else Color.WHITE, clampf(ModApi._num(o.get("energy"), 2.0), 0.0, 64.0), 
		clampf(ModApi._num(o.get("range"), 6.0), 0.1, 200.0), clampf(ModApi._num(o.get("angle"), 35.0), 1.0, 89.0), 
		dir if dir != null else (Vector3.FORWARD if kind == "spot" else Vector3.ZERO), bool(o.get("shadow", false))]
	if lua.client:
		ModLooks.light(row)
		return true
	ModNet.send(ModNet.Op.LIGHT, row)
	var k2 =  "lit:%s:%s" % [lua.pack.id, key]
	if spec == null:
		ModLooks.forget(k2)
	else:
		ModLooks.keep(k2, ModNet.Op.LIGHT, row)
	return true


static func _decal(lua: ModLua, args: Array) -> Variant:
	var at: Variant = ModApi.vec(ModApi._arg(args, 0))
	var n: Variant = ModApi.vec(ModApi._arg(args, 1))
	var o =  ModApiExt._opts(args, 2)
	if at == null or n == null:
		return lua.bad("rdb.decal(pos, normal, {texture, color, size, life, onto, spin})")
	if not lua.spend(1.0, "fx"):
		return lua.bad(Lang.t("特效调用过于频繁"))
	var tex =  str(o.get("texture", ""))
	if tex != "":
		var f =  lua.pack.path(tex)
		if f == "" or not ModAssets.exists(f):
			return lua.bad(Lang.t("未找到图片 %s") % tex)
	var col: Variant = ModFX.color(o.get("color", "#ffffff" if tex != "" else "#202020"))
	var onto =  ModApi.node(o.get("onto"))
	var row =  [at, n, lua.pack.id, tex, col if col != null else Color.WHITE, clampf(ModApi._num(o.get("size"), 0.5), 0.02, 20.0), 
		clampf(ModApi._num(o.get("life"), 60.0), 0.0, 3600.0)] + (ModLooks.ref(onto) if onto != null else [0, 0]) + [ModApi._num(o.get("spin"), 0.0)]
	if lua.client:
		ModLooks.decal(row)
	else:
		ModNet.send(ModNet.Op.DECAL, row)
	return true


static func _fx_follow(lua: ModLua, args: Array) -> Variant:
	var key =  str(ModApi._arg(args, 0, ""))
	var fx: Variant = ModApi._arg(args, 1)
	var body =  ModApi.node(ModApi._arg(args, 2))
	var o =  ModApiExt._opts(args, 3)
	if key == "" or (fx != null and ( not ModFX.has(str(fx)) or body == null)):
		return lua.bad("rdb.fx_follow(key, fx_id | nil, body, {every, part, offset, dir, scale, color, time})")
	var col: Variant = ModFX.color(o.get("color", "#ffffff"))
	var off: Variant = ModApi.vec(o.get("offset"))
	var dir: Variant = ModApi.vec(o.get("dir"))
	var row =  [lua.pack.id, key, str(fx) if fx != null else ""] + (ModLooks.ref(body) if body != null else [0, 0]) + [str(o.get("part", "")), 
		off if off != null else Vector3.ZERO, clampf(ModApi._num(o.get("every"), 0.1), 0.02, 10.0), dir if dir != null else Vector3.UP, 
		clampf(ModApi._num(o.get("scale"), 1.0), 0.05, ModFX.SCALE_MAX), col if col != null else Color.WHITE, 
		clampf(ModApi._num(o.get("time"), 0.0), 0.0, 3600.0)]
	var k2 =  "ffx:%s:%s" % [lua.pack.id, key]
	if fx != null and not ModLooks.live.has(k2):
		var follows =  0
		for k: String in ModLooks.live:
			if k.begins_with("ffx:"):
				follows += 1
		if follows >= ModLooks.FOLLOW_MAX:
			return lua.bad(Lang.t("跟随特效数量超过上限（%d 个）") % ModLooks.FOLLOW_MAX)
	if lua.client:
		ModLooks.follow_fx(row)
		return true
	ModNet.send(ModNet.Op.FFX, row)
	if fx == null or float(row[11]) > 0.0:
		ModLooks.forget(k2)
	else:
		ModLooks.keep(k2, ModNet.Op.FFX, row)
	return true


static func _vehicles() -> Array:
	var out =  []
	if not ModScripts.live():
		return out
	for n in ModScripts.world.get_tree().get_nodes_in_group("vehicles"):
		if n is Vehicle and not n.is_queued_for_deletion():
			out.append(n.get_instance_id())
	return out


static func _vehicle(n: Node) -> Variant:
	var v =  n as Vehicle
	if v == null:
		return null
	var seats =  {}
	for s: String in Vehicle.SEAT_ORDER:
		var o: Variant = v.occupants.get(s)
		seats[s] = ModApi.id_of(o as Object) if o != null and is_instance_valid(o) else false
	return {"id": v.vid, "speed": v.speed_kmh(), "velocity": v.velocity(), "engine": v.damage.engine if v.damage != null else 1.0, 
		"driver": ModApi.id_of(v.driver_node()), "seats": seats, "upright": v.upright(), "airborne": v.airborne(), 
		"burning": v.burning, "wrecked": v.wrecked, "throttle": v.throttle, "steer": v.steer, "brake": v.brake}


static func _enter(lua: ModLua, n: Node, car: Node, seat: String) -> Variant:
	var p =  n as Player
	var v =  car as Vehicle
	if p == null or v == null:
		return lua.bad("rdb.enter(player, vehicle, [seat])")
	var s =  seat if seat != "" else v.next_free_seat("")
	if s == "" or not v.seat_free(s):
		return false
	if p.seat != null:
		p.leave_vehicle_now(true)
	if p.is_down() or p.is_dead():
		return false
	var spot =  v.stand_spot(s)
	_teleport_player(p, spot)
	return p.enter_vehicle(v, s)


static func _teleport_player(p: Player, at: Vector3) -> void :
	p.global_position = at + Vector3.UP * Player.FOOT_DROP
	p.velocity = Vector3.ZERO
	p.apply_floor_snap()
	if Net.is_host():
		NetPlayers.settle(p)


static func _drive(lua: ModLua, n: Node, o: Variant) -> Variant:
	var v =  n as Vehicle
	if v == null:
		return lua.bad("rdb.drive(vehicle, {throttle, brake, steer, hand} | nil)")
	if o == null:
		v.remove_meta("mod_drive")
		v.set_controls(0.0, 0.0, 0.0, false)
		return true
	if not o is Dictionary:
		return lua.bad("rdb.drive(vehicle, {throttle, brake, steer, hand} | nil)")
	var d: Dictionary = o
	v.set_meta("mod_drive", [clampf(ModApi._num(d.get("throttle"), 0.0), -1.0, 1.0), clampf(ModApi._num(d.get("brake"), 0.0), 0.0, 1.0), 
		clampf(ModApi._num(d.get("steer"), 0.0), -1.0, 1.0), bool(d.get("hand", false))])
	v.sleeping = false
	return true


static func tick_drive() -> void :
	if not ModScripts.live():
		return
	for n in ModScripts.world.get_tree().get_nodes_in_group("vehicles"):
		if n.has_meta("mod_drive") and n is Vehicle:
			var v =  n as Vehicle
			if v.driver_node() != null:
				continue
			var c: Array = v.get_meta("mod_drive")
			v.set_controls(float(c[0]), float(c[1]), float(c[2]), bool(c[3]), true)


static func _vehicle_damage(lua: ModLua, n: Node, o: Variant) -> Variant:
	var v =  n as Vehicle
	if v == null or v.damage == null:
		return lua.bad("rdb.vehicle_damage(vehicle, {engine = 0..1, glass = true, tires = true, explode = true})")
	var d: Dictionary = o if o is Dictionary else {}
	var dmg =  v.damage
	if d.has("engine"):
		dmg.hurt_engine(clampf(ModApi._num(d.engine, 0.0), 0.0, 1.0))
	if bool(d.get("glass", false)):
		for g: String in dmg.glass.keys() if dmg.get("glass") is Dictionary else []:
			dmg.shatter(g, Vector3.ZERO)
	if bool(d.get("tires", false)):
		for i in v.wheels.size() if v.get("wheels") is Array else 0:
			dmg.pop(i)
	if bool(d.get("explode", false)) and not dmg.exploded:
		dmg.explode()
	return {"engine": dmg.engine, "exploded": dmg.exploded}


static func _path(lua: ModLua, args: Array) -> Variant:
	var from: Variant = ModApi.vec(ModApi._arg(args, 0))
	var to: Variant = ModApi.vec(ModApi._arg(args, 1))
	if from == null or to == null:
		return lua.bad("rdb.path(from, to)")
	var nav =  NavWorld.of(ModScripts.world) if ModScripts.live() else null
	if nav == null or not nav.map.is_valid():
		return null
	var pts =  nav.path(from, to)
	if pts.is_empty():
		return null
	return Array(pts)


static func _chat(lua: ModLua, args: Array) -> Variant:
	var text =  NetChat.clean(str(ModApi._arg(args, 0, "")))
	if text == "" or lua.client:
		return false
	if not lua.spend(1.0, "net"):
		return lua.bad(Lang.t("消息发送过于频繁"))
	var who: Variant = ModApiExt._who(lua, ModApi._arg(args, 1))
	var name =  "[" + NetChat.clean(lua.pack.label(), 22) + "]"
	if NetChat.current == null or not Net.active():
		ModScripts.show(ModScripts.UI_HUD, "", "%s %s" % [name, text], 4.0, who as Node)
		return true
	var look =  NetProfile.style_of({})
	var w =  NetWriter.new(Net.Msg.CHAT)
	w.u32(0)
	w.text(name)
	w.text(text)
	w.u8(int(look.nc))
	w.u8(int(look.cc))
	w.u8(int(look.fx))
	w.u16(int(look.bd))
	var peer =  ModNet.peer_of(who as Node) if who != null else 0
	if peer == 0:
		Net.send_all(w.bytes(), true)
	elif peer != 1:
		Net.send_to(peer, w.bytes(), true)
	if (peer == 0 or peer == 1) and not Net.dedicated:
		NetChat.current.said.emit(0, name, text, look)
	return true


static func _team(lua: ModLua, n: Node, team: Variant) -> Variant:
	if n is NpcHands:
		n = (n as NpcHands).npc
	if n is Npc and team == null:
		var bot =  (n as Npc).match_id
		return Match.team_of(bot) if bot != 0 and Match.active() else null
	var p =  n as Player
	if p == null:
		return lua.bad("rdb.team(player, [team])")
	if not Match.active():
		return null if team == null else false
	var peer =  p.peer if Net.active() else 1
	if team == null:
		return Match.team_of(peer)
	if lua.client or MatchHost.current == null or not Match.teams():
		return false
	MatchHost.current.move(peer, clampi(int(ModApi._num(team, 0.0)), -1, 1))
	return Match.team_of(peer)
