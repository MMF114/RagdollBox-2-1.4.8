class_name ModApiArms
extends RefCounted


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	match name:
		"projectile":
			return _projectile(lua, args)
		"projectiles":
			return ModProjectiles.rows() if ModApi._arg(args, 0, false) == true else ModProjectiles.count()
	return ModPlayer.run(lua, name, args)


static func _projectile(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.projectile(from, velocity, {speed, gravity, model, explode, damage, ...} | weapon_id, [{by, tag}])"
	var from: Variant = ModApi.vec(ModApi._arg(args, 0))
	var vel: Variant = ModApi.vec(ModApi._arg(args, 1))
	var s: Variant = ModApi._arg(args, 2, {})
	if from == null or vel == null:
		return lua.bad(usage)
	if not lua.spend(1.0, "shot"):
		return lua.bad(Lang.t("开火调用过于频繁"))
	var spec =  {}
	var weapon =  ""
	if s is String:
		weapon = str(s)
		spec = ModArms.spec_of(weapon).get("projectile", {})
		if spec.is_empty():
			return lua.bad(Lang.t("武器「%s」不是抛射物武器") % weapon)
	elif s is Dictionary:
		var err =  ModArms.projectile(lua.pack, "", s, spec)
		if err != "":
			return lua.bad(err)
	else:
		return lua.bad(usage)
	var o =  ModApiExt._opts(args, 3)
	if o.has("tag"):
		spec = spec.duplicate()
		spec.tag = str(o.tag)
	var by =  ModApi.node(o.get("by")) as Node3D
	var pid =  ModProjectiles.of(ModScripts.world).launch(spec, from, vel, by, weapon, true)
	return pid if pid != 0 else null
