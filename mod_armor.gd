class_name ModArmor
extends RefCounted


static func ids_of(v: Variant) -> Variant:
	if v is String:
		v = [v]
	if not v is Array:
		return null
	var out =  []
	for x: Variant in v:
		var id =  str((x as Dictionary).get("id", "")) if x is Dictionary else str(x)
		if not ArmorKit.has(id):
			return id
		out.append(id)
	return out


static func list() -> Array:
	return ArmorKit.ORDER.duplicate()


static func run(lua: ModLua, args: Array) -> Variant:
	var usage =  "rdb.armor(body, [{armor_id | {id, hp}…} | false])"
	var n =  ModApi.node(ModApi._arg(args, 0))
	var rd =  Bodies.ragdoll_of(n) if n != null else null
	if rd == null:
		return lua.bad(usage)
	if args.size() < 2 or args[1] == null:
		return worn(rd)
	if lua.client:
		return lua.bad(Lang.t("客户端脚本不能更换盔甲（仅主机脚本可修改世界）"))
	var v: Variant = args[1]
	if v is bool and not bool(v):
		var a0 =  DollArmor.of_ragdoll(rd)
		if a0 != null and a0.has_any():
			a0.clear()
		return true
	if v is String:
		v = [v]
	if not v is Array:
		return lua.bad(usage)
	var want =  [null, null]
	for x: Variant in v:
		var id =  str((x as Dictionary).get("id", "")) if x is Dictionary else str(x)
		if not ArmorKit.has(id):
			return lua.bad(Lang.t("未找到盔甲「%s」") % id)
		want[ArmorKit.slot_of(id)] = x
	var a =  DollArmor.ensure(rd)
	for s in want.size():
		var x: Variant = want[s]
		if x == null:
			a.take_off(s)
			continue
		var id =  str((x as Dictionary).get("id", "")) if x is Dictionary else str(x)
		var hp =  -1.0
		if x is Dictionary and (x as Dictionary).has("hp"):
			hp = maxf(0.0, ModApi._num((x as Dictionary).hp, -1.0)) * float(ArmorKit.def(id).hp)
		var have =  a.worn(s)
		if have.is_empty() or str(have.id) != id:
			a.put_on(id, hp)
		elif hp >= 0.0:
			a.put_on(id, hp)
	return true


static func worn(rd: Ragdoll) -> Array:
	var out =  []
	var a =  DollArmor.of_ragdoll(rd)
	if a == null:
		return out
	for s in a.pieces.size():
		var p =  a.worn(s)
		if p.is_empty():
			continue
		out.append({"id": str(p.id), "slot": "helmet" if s == 1 else "vest", "name": ArmorKit.display_name(str(p.id)), 
			"hp": a.hp_frac(s), "kg": ArmorKit.kg_of([str(p.id)])})
	return out
