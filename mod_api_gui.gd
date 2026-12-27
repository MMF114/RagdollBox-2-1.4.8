class_name ModApiGui
extends RefCounted

static var _drawn =  {}
static var _hud_state =  {}
static var _lang_was =  ""
static var _size_was =  Vector2.ZERO


static func reset() -> void :
	_drawn.clear()
	_hud_state.clear()


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	match name:
		"ui":
			return _ui(lua, args)
		"ui_set":
			return _ui_set(lua, args)
		"ui_add":
			return _ui_add(lua, args)
		"ui_remove":
			return _ui_remove(lua, args)
		"ui_get":
			return ModGui.state(side_of(lua), lua.pack.id, str(ModApi._arg(args, 0, "")), str(ModApi._arg(args, 1, "")))
		"ui_anim":
			return _ui_anim(lua, args)
		"ui_anim_stop":
			var sk =  _key(lua, ModApi._arg(args, 0), "rdb.ui_anim_stop(key, [id], [{finish = true}])")
			if sk == "":
				return null
			var so: Variant = ModApi._arg(args, 2, {})
			var fin =  so is Dictionary and bool((so as Dictionary).get("finish", false))
			return _send(lua, [ModGui.Sub.ANIM_STOP, lua.pack.id, sk, str(ModApi._arg(args, 1, "")) + ("|finish" if fin else "")], ModApi._arg(args, 3))
		"ui_draw":
			return _ui_draw(lua, args)
		"ui_focus":
			var key =  str(ModApi._arg(args, 0, ""))
			return _send(lua, [ModGui.Sub.FOCUS, lua.pack.id, key, str(ModApi._arg(args, 1, ""))], ModApi._arg(args, 2))
		"ui_list":
			return ModGui.list(side_of(lua), lua.pack.id)
		"draw":
			return _draw(lua, args)
		"hud_hide":
			return _hud_hide(lua, args)
		"hud_style":
			return _hud_style(lua, args)
		"cursor":
			return _send(lua, [ModGui.Sub.CURSOR, lua.pack.id, "", ModApi._arg(args, 0, true) != false], ModApi._arg(args, 1))
		"screen_size":
			var vp =  _viewport(lua)
			if vp == null:
				return null
			var r =  vp.get_visible_rect().size
			return {"w": r.x, "h": r.y, "safe": safe_area(vp)}
		"safe_area":
			var vps =  _viewport(lua)
			return safe_area(vps) if vps != null else null
		"mouse":
			var vp2 =  _viewport(lua)
			if vp2 == null:
				return null
			var m =  vp2.get_mouse_position()
			return {"x": m.x, "y": m.y, "left": Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), 
				"right": Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), "middle": Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE), 
				"free": Input.mouse_mode != Input.MOUSE_MODE_CAPTURED}
		"to_screen":
			return _to_screen(lua, ModApi.vec(ModApi._arg(args, 0)))
		"aim_screen":
			return _aim_screen(lua)
		"weapon_info":
			return _weapon_info(lua, ModApi._arg(args, 0))
		"image_size":
			var tex =  ModGui.texture(lua.pack.id, str(ModApi._arg(args, 0, "")))
			return {"w": tex.get_width(), "h": tex.get_height()} if tex != null else null
		"measure":
			var f =  ModGui.font_of(lua.pack.id, ModApi._arg(args, 2), 500)
			var fs =  int(clampf(ModApi._num(ModApi._arg(args, 1), 18.0), 6.0, 200.0))
			var sz =  f.get_multiline_string_size(str(ModGui.v_text(ModApi._arg(args, 0, ""))), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			return {"w": sz.x, "h": sz.y}
		"menu_button":
			if not lua.menu:
				return lua.bad(Lang.t("rdb.menu_button 只能在主菜单脚本（scripts/menu）里调用"))
			var id =  str(ModApi._arg(args, 0, ""))
			if id == "":
				return lua.bad("rdb.menu_button(id, text | nil, [icon])")
			if ModApi._arg(args, 1) == null:
				ModMenu.remove_button(lua.pack.id, id)
				return true
			var err =  ModMenu.add_button(lua.pack.id, id, str(ModGui.v_text(ModApi._arg(args, 1))).left(40), str(ModApi._arg(args, 2, "")))
			return lua.bad(err) if err != "" else true
		"menu_front":
			if not lua.menu:
				return lua.bad(Lang.t("rdb.menu_front 只能在主菜单脚本（scripts/menu）里调用"))
			ModMenu.set_front(lua.pack.id, ModApi._arg(args, 0, true) != false)
			return true
		"menu_open":
			return lua.menu
	return ModApiArms.run(lua, name, args)


static func side_of(lua: ModLua) -> int:
	if lua.menu:
		return ModGui.Side.MENU
	return ModGui.Side.CLIENT if lua.client else ModGui.Side.HOST


static func watch() -> void :
	if Net.dedicated or not ModScripts.live():
		return
	if _lang_was == "":
		_lang_was = Lang.current
	elif Lang.current != _lang_was:
		_lang_was = Lang.current
		ModScripts.emit("lang", {"lang": Lang.current})
		ModScripts.emit_client("lang", {"lang": Lang.current})
	var vs =  ModScripts.world.get_viewport().get_visible_rect().size
	if _size_was == Vector2.ZERO:
		_size_was = vs
	elif not vs.is_equal_approx(_size_was):
		_size_was = vs
		var e =  {"w": vs.x, "h": vs.y, "safe": safe_area(ModScripts.world.get_viewport())}
		ModScripts.emit("screen", e)
		ModScripts.emit_client("screen", e)


static func safe_area(vp: Viewport) -> Dictionary:
	var size =  vp.get_visible_rect().size
	var win =  Vector2(DisplayServer.window_get_size())
	if win.x <= 0.0 or win.y <= 0.0:
		return {"x": 0.0, "y": 0.0, "w": size.x, "h": size.y}
	var safe =  Rect2(DisplayServer.get_display_safe_area())
	var at =  Vector2(DisplayServer.window_get_position())
	var r =  Rect2(safe.position - at, safe.size).intersection(Rect2(Vector2.ZERO, win))
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return {"x": 0.0, "y": 0.0, "w": size.x, "h": size.y}
	var k =  size / win
	return {"x": r.position.x * k.x, "y": r.position.y * k.y, "w": r.size.x * k.x, "h": r.size.y * k.y}


static func _viewport(lua: ModLua) -> Viewport:
	if lua.menu:
		return ModMenu.current.get_viewport() if ModMenu.live() else null
	return ModScripts.world.get_viewport() if ModScripts.live() else null


static func _send(lua: ModLua, a: Array, who_v: Variant) -> Variant:
	if lua.client:
		ModGui.apply(side_of(lua), a)
		return true
	var who: Variant = ModApiExt._who(lua, who_v)
	if who_v != null and who == null:
		return null
	if not ModGui.host_send(a, who as Node):
		return lua.bad(Lang.t("界面数据超过 %d KB，请拆成几次 rdb.ui_add") % int(ModGui.NET_MAX / 1024))
	return true


static func _key(lua: ModLua, v: Variant, usage: String) -> String:
	var key =  str(v) if v != null else ""
	if key == "" or key.length() > 80:
		lua.bad(usage)
		return ""
	return key


static func _world(lua: ModLua, spec: Dictionary) -> Variant:
	var w: Variant = spec.get("world")
	if not w is Dictionary:
		return true
	if lua.menu:
		return lua.bad(Lang.t("主菜单里没有世界，不能用 world"))
	var wd: Dictionary = w
	if wd.has("body"):
		var n =  ModApi.node(wd.body)
		if n == null:
			return lua.bad(Lang.t("世界界面挂载的物体不存在"))
		if not lua.client and Net.active():
			wd.net = ModNet.net_id(n)
	elif ModApi.vec(wd.get("pos")) == null:
		return lua.bad(Lang.t("world 需要 body（挂在物体上）或 pos（放在世界坐标）"))
	return true


static func _ui(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.ui(key, {type, id, x, y, w, h, anchor, style, children = {...}, modal, cursor, world}, [player])"
	var key =  _key(lua, ModApi._arg(args, 0), usage)
	var spec: Variant = ModApi._arg(args, 1)
	if key == "":
		return null
	if spec == null:
		return _send(lua, [ModGui.Sub.REMOVE, lua.pack.id, key, ""], ModApi._arg(args, 2))
	if not spec is Dictionary:
		return lua.bad(usage)
	if _world(lua, spec) == null:
		return null
	if lua.client:
		var err =  ModGui.create(side_of(lua), lua.pack.id, key, spec)
		return lua.bad(err) if err != "" else true
	return _send(lua, [ModGui.Sub.CREATE, lua.pack.id, key, spec], ModApi._arg(args, 2))


static func _ui_set(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.ui_set(key, id, {props}, [player]) / rdb.ui_set(key, {[id] = {props}}, [player])"
	var key =  _key(lua, ModApi._arg(args, 0), usage)
	if key == "":
		return null
	var a1: Variant = ModApi._arg(args, 1)
	var changes =  {}
	var who: Variant = null
	if a1 is Dictionary:
		for k: Variant in a1:
			if (a1 as Dictionary)[k] is Dictionary:
				changes[str(k)] = (a1 as Dictionary)[k]
		who = ModApi._arg(args, 2)
	else:
		var props: Variant = ModApi._arg(args, 2)
		if not props is Dictionary:
			return lua.bad(usage)
		changes[str(a1) if a1 != null else ""] = props
		who = ModApi._arg(args, 3)
	return _send(lua, [ModGui.Sub.SET, lua.pack.id, key, changes], who)


static func _ui_add(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.ui_add(key, parent_id | nil, {spec, at = index}, [player])"
	var key =  _key(lua, ModApi._arg(args, 0), usage)
	var spec: Variant = ModApi._arg(args, 2)
	if key == "" or not spec is Dictionary:
		return lua.bad(usage) if key != "" else null
	var at =  int(ModApi._num((spec as Dictionary).get("at"), -1.0))
	return _send(lua, [ModGui.Sub.ADD, lua.pack.id, key, str(ModApi._arg(args, 1, "")), spec, at], ModApi._arg(args, 3))


static func _ui_remove(lua: ModLua, args: Array) -> Variant:
	var key =  _key(lua, ModApi._arg(args, 0), "rdb.ui_remove(key, [id], [player])")
	if key == "":
		return null
	var a1: Variant = ModApi._arg(args, 1)
	var id =  ""
	var who: Variant = ModApi._arg(args, 2)
	if a1 is int:
		who = a1
	elif a1 != null:
		id = str(a1)
	return _send(lua, [ModGui.Sub.REMOVE, lua.pack.id, key, id], who)


static func _ui_anim(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.ui_anim(key, id, {x, y, w, h, alpha, tint, rot, scale, value, color}, seconds, [{ease, trans, delay, loop, event}], [player])"
	var key =  _key(lua, ModApi._arg(args, 0), usage)
	var props: Variant = ModApi._arg(args, 2)
	if key == "" or not props is Dictionary:
		return lua.bad(usage) if key != "" else null
	var secs =  clampf(ModApi._num(ModApi._arg(args, 3), 0.3), 0.0, 600.0)
	var o: Variant = ModApi._arg(args, 4, {})
	var who: Variant = ModApi._arg(args, 5)
	if o is int:
		who = o
		o = {}
	return _send(lua, [ModGui.Sub.ANIM, lua.pack.id, key, str(ModApi._arg(args, 1, "")), props, secs, o if o is Dictionary else {}], who)


static func _ui_draw(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.ui_draw(key, canvas_id, {{\"rect\", x, y, w, h, color}, {\"text\", x, y, \"hi\", 20}, ...}, [player])"
	var key =  _key(lua, ModApi._arg(args, 0), usage)
	var cmds: Variant = ModApi._arg(args, 2, [])
	if key == "" or not (cmds is Array or cmds is Dictionary):
		return lua.bad(usage) if key != "" else null
	return _send(lua, [ModGui.Sub.DRAW, lua.pack.id, key, str(ModApi._arg(args, 1, "")), cmds], ModApi._arg(args, 3))


static func _draw(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.draw(key, {commands} | nil, [{z, alpha, anchor}], [player])"
	var key =  _key(lua, ModApi._arg(args, 0), usage)
	if key == "":
		return null
	var cmds: Variant = ModApi._arg(args, 1)
	var o: Variant = ModApi._arg(args, 2, {})
	var who_v: Variant = ModApi._arg(args, 3)
	if o is int:
		who_v = o
		o = {}
	var tkey =  "@" + key
	var peer =  0
	if not lua.client and who_v != null:
		var wn =  ModApi.node(who_v)
		peer = ModNet.peer_of(wn) if wn != null else -1
	var mk =  "%d|%s|%s/%s" % [side_of(lua), str(peer), lua.pack.id, tkey]
	if cmds == null:
		_drawn.erase(mk)
		return _send(lua, [ModGui.Sub.REMOVE, lua.pack.id, tkey, ""], who_v)
	if not (cmds is Array or cmds is Dictionary):
		return lua.bad(usage)
	var od: Dictionary = o if o is Dictionary else {}
	var have =  ModGui.find(side_of(lua), lua.pack.id, tkey) != null if lua.client else _drawn.has(mk)
	if not have:
		var spec =  {"type": "canvas", "id": "c", "anchor": "full", "z": od.get("z", 0), "alpha": od.get("alpha", 1.0), "draw": cmds}
		if str(od.get("anchor", "")) == "aim":
			spec["aim"] = true
		elif od.get("anchor") is Dictionary:
			var ad: Dictionary = od.anchor
			var an =  ModApi.node(ad.get("follow"))
			var aoff: Variant = ModApi.vec(ad.get("offset"))
			var lift: Variant = ModApi.vec(ad.get("lift"))
			if an != null:
				spec["pin"] = [ModLooks.ref(an), str(ad.get("part", "")), aoff if aoff != null else Vector3.ZERO, lift if lift != null else Vector3.ZERO]
		elif ModApi.vec(od.get("anchor")) != null:
			spec["pin"] = [[0, 0], "", ModApi.vec(od.get("anchor"))]
		_drawn[mk] = true
		return _send(lua, [ModGui.Sub.CREATE, lua.pack.id, tkey, spec], who_v)
	return _send(lua, [ModGui.Sub.DRAW, lua.pack.id, tkey, "c", cmds], who_v)


static func _hud_style(lua: ModLua, args: Array) -> Variant:
	var part =  str(ModApi._arg(args, 0, ""))
	var o: Variant = ModApi._arg(args, 1)
	if not part in ModGui.HUD_PARTS:
		return lua.bad(Lang.t("rdb.hud_style(部分, {x, y, scale, color, opacity} | nil)，部分：%s") % ", ".join(ModGui.HUD_PARTS))
	var st =  {}
	if o is Dictionary:
		var d: Dictionary = o
		for k in ["x", "y"]:
			if d.has(k):
				st[k] = clampf(ModApi._num(d[k], 0.0), -4000.0, 4000.0)
		if d.has("scale"):
			st.scale = clampf(ModApi._num(d.scale, 1.0), 0.1, 8.0)
		if d.has("opacity"):
			st.opacity = clampf(ModApi._num(d.opacity, 1.0), 0.0, 1.0)
		if d.has("color"):
			var c: Variant = ModFX.color(d.color)
			if c == null:
				return lua.bad(Lang.t("color 必须是颜色"))
			st.color = c
	elif o != null and not (o is bool and not bool(o)):
		return lua.bad(Lang.t("rdb.hud_style(部分, {x, y, scale, color, opacity} | nil)"))
	return _send(lua, [ModGui.Sub.STYLE, lua.pack.id, part, st], ModApi._arg(args, 2))


static func _hud_hide(lua: ModLua, args: Array) -> Variant:
	var what: Variant = ModApi._arg(args, 0, "all")
	var on: bool = ModApi._arg(args, 1, true) != false
	var who_v: Variant = ModApi._arg(args, 2)
	if ModApi._arg(args, 1) is int:
		who_v = args[1]
		on = true
	var parts =  ModGui.parts_of(what, on)
	if parts.is_empty() and not (what is Dictionary and (what as Dictionary).is_empty()):
		return lua.bad(Lang.t("可隐藏的部分：%s，或 all") % ", ".join(ModGui.HUD_PARTS))
	var peer =  0
	if not lua.client and who_v != null:
		var wn =  ModApi.node(who_v)
		peer = ModNet.peer_of(wn) if wn != null else -1
	var sk =  "%d|%d|%s" % [side_of(lua), peer, lua.pack.id]
	var cur: Dictionary = _hud_state.get(sk, {})
	if what is Dictionary and (what as Dictionary).is_empty():
		cur = {}
	for k: String in parts:
		if bool(parts[k]):
			cur[k] = true
		else:
			cur.erase(k)
	_hud_state[sk] = cur
	var r: Variant = _send(lua, [ModGui.Sub.HUD, lua.pack.id, "", cur.duplicate()], who_v)
	return cur.duplicate() if r != null else null


static func _camera(lua: ModLua) -> Camera3D:
	if lua.menu or not ModScripts.live():
		return null
	return ModScripts.world.get_viewport().get_camera_3d()


static func _to_screen(lua: ModLua, pos: Variant) -> Variant:
	if pos == null:
		return lua.bad("rdb.to_screen(pos)")
	var cam =  _camera(lua)
	if cam == null:
		return null
	var p: Vector3 = pos
	var behind =  cam.is_position_behind(p)
	var s =  cam.unproject_position(p)
	var rect =  cam.get_viewport().get_visible_rect()
	return {"x": s.x, "y": s.y, "behind": behind, "visible": not behind and rect.has_point(s), 
		"dist": cam.global_position.distance_to(p)}


static func aim_view(p: Player) -> Array:
	var w: FPItem = p.weapon if p != null else null
	var cam =  p.view_camera() if p != null else null
	if w == null or not w.equipped or cam == null or not ModScripts.live() or cam.is_position_behind(w.aim_point):
		return []
	var rect =  ModScripts.world.get_viewport().get_visible_rect()
	var at =  cam.unproject_position(w.aim_point)
	var px =  rect.size.y * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	if p.bodycam != null and cam == p.bodycam.cam:
		at = p.bodycam.to_screen(at)
		px *= p.bodycam.center_scale()
	return [at, px]


static func aim_pixel() -> Vector2:
	var v =  aim_view(ModNet.local_player())
	if not v.is_empty():
		return v[0]
	return ModScripts.world.get_viewport().get_visible_rect().size * 0.5 if ModScripts.live() else Vector2.ZERO


static func _aim_screen(lua: ModLua) -> Variant:
	var cam =  _camera(lua)
	var p =  ModNet.local_player()
	if cam == null or p == null:
		return null
	var v =  aim_view(p)
	if v.is_empty():
		var mid =  cam.get_viewport().get_visible_rect().size * 0.5
		return {"x": mid.x, "y": mid.y, "spread": 0.0, "weapon": false}
	var w: FPItem = p.weapon
	var s: Vector2 = v[0]
	var px: float = v[1]
	var raw =  w.spread_extents()
	var spread =  tan(clampf((raw.x + raw.z) * 0.5, 0.0, 1.2)) * px
	var out =  {"x": s.x, "y": s.y, "spread": spread, "weapon": true, "crosshair": w.shows_crosshair(), "pos": w.aim_point, 
		"cone": spread, "kick_x": 0.0, "kick_y": 0.0, "ads": false, "sights": false}
	var g =  w as FPWeapon
	if g != null:
		var pattern =  float(g.stats.get("pellet_spread", 0.0)) if int(g.stats.get("pellets", 1)) > 1 else 0.0
		out.cone = tan(clampf(g.current_spread() + pattern, 0.0, 1.2)) * px
		var kick =  g.burst_kick()
		out.kick_x = tan(kick.x) * px
		out.kick_y = - tan(kick.y) * px
		out.ads = g.ads
		out.sights = g.ads and g.obstruction.ads_fits and g.aim_ready()
	return out


static func _weapon_info(lua: ModLua, v: Variant) -> Variant:
	if v is String:
		var wid =  str(v)
		if not (Loadout.PRIMARY.has(wid) or Loadout.SECONDARY.has(wid) or Loadout.SPECIAL.has(wid)):
			return null
		var st: Dictionary = FPWeapon.STATS.get(wid, {})
		var row =  {"id": wid, "name": Loadout.display_name(wid), "slot": "primary" if Loadout.PRIMARY.has(wid) else ("secondary" if Loadout.SECONDARY.has(wid) else "special"), 
			"mag": int(st.get("mag", 0)), "auto": bool(st.get("auto", false)), "desc": str((Loadout.PRIMARY.get(wid, Loadout.SECONDARY.get(wid, Loadout.SPECIAL.get(wid, {}))) as Dictionary).get("desc", ""))}
		row.merge(ModWeaponStats.summary(wid), true)
		return row
	var n =  ModApi.node(v) if v != null else ModNet.local_player()
	var p: Player = null
	if n is Player:
		p = n as Player
	elif n is Npc and (n as Npc).hands != null:
		p = (n as Npc).hands
	if p == null:
		return lua.bad("rdb.weapon_info(player | npc)") if v != null else null
	var w: FPItem = p.weapon
	if w == null or w.def == null:
		return {"id": "", "slot": p.get("slot") if p.get("slot") != null else 0}
	var out =  {"id": w.def.id, "name": Loadout.display_name(w.def.id), "equipped": w.equipped, "aiming": w.ads, "trigger": w.trigger, 
		"kind": "gun" if w is FPWeapon else ("grenade" if w is FPGrenade else ("tool" if w is FPToolGun else ("melee" if w is FPKnife or w is FPMelee or w is FPFists else "item")))}
	if w is FPWeapon:
		var fw =  w as FPWeapon
		out.ammo = fw.ammo
		out.mag = int(fw.stats.get("mag", 0))
		out.reloading = fw.is_reloading()
		out.auto = fw.is_auto()
		out.script = bool(fw.def.get_meta("mod_script", false)) if fw.def.has_meta("mod_script") else false
		out.inspecting = fw.is_inspecting()
		out.clip = fw.clip
		out.merge(ModWeaponStats.summary(fw.def.id, fw.def), true)
		out.action = fw.action()
		out.feed = fw.feed()
		out.fire_mode = fw.fire_mode
		out.modes = fw.stats.get("modes", [])
		out.clip_t = fw.clip_t
		out.clip_role = fw.clip_role if fw.clip != "" else ""
		out.clip_length = fw.def.clip_duration(fw.clip) if fw.clip != "" else 0.0
		out.over = fw.over_clip
		out.over_t = fw.over_t
		out.over_role = fw.over_role if fw.over_clip != "" else ""
		out.anims = fw.anim_map()
		out.parts_free = fw.def.free_parts.duplicate()
		out.eject = fw._eject_when()
		out.mag = int(fw.stats.get("mag", 0))
		out.build = fw.build
		out.parts = Gunsmith.unpack(fw.build)
		out.gadget = fw.gadget_on
		out.has_gadget = fw.has_gadget()
		out.zoom = fw.zoom()
	out.clips = ModPlayer.clips_of(w)
	out.forced_ads = p.mod_ads >= 0 if not p is NpcHands else false
	return out


static func menu_sound(lua: ModLua, args: Array) -> Variant:
	return ModSound.play(lua, args)
