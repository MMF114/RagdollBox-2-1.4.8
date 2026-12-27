class_name ModApiBody
extends RefCounted

const BUTTONS =  {"jump": NetCmd.JUMP, "crouch": NetCmd.CROUCH, "prone": NetCmd.PRONE, "run": NetCmd.RUN, 
	"fire": NetCmd.FIRE, "aim": NetCmd.ADS, "use": NetCmd.USE, "reload": NetCmd.RELOAD, "launch": NetCmd.LAUNCH}
const CUTS =  {"cut": DollLimbs.Cut.SEVER, "sever": DollLimbs.Cut.SEVER, "blast": DollLimbs.Cut.DESTROY, 
	"destroy": DollLimbs.Cut.DESTROY, "burst": DollLimbs.Cut.BURST, "half": DollLimbs.Cut.HALF}
const CUT_NAMES =  ["none", "cut", "blast", "burst", "half"]
const KNOCK_MAX =  600.0
const MUSCLE_MAX =  3.0

static var _btn =  {}
static var _since =  {}


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	var a0: Variant = ModApi._arg(args, 0)
	match name:
		"input":
			return input_of(lua, ModApi.node(a0))
		"knockdown":
			return _knock(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"getup":
			return _getup(lua, ModApi.node(a0))
		"ragdoll":
			var rn =  ModApi.node(a0)
			if bool(ModApi._arg(args, 1, true)):
				return _knock(lua, rn, KNOCK_MAX)
			return _getup(lua, rn)
		"parts":
			return _parts(ModApi.node(a0))
		"part":
			return _part(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")))
		"push_part":
			return _push_part(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApi.vec(ModApi._arg(args, 2)), ModApi._arg(args, 3, {}))
		"part_velocity":
			return _part_velocity(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApi.vec(ModApi._arg(args, 2)))
		"sever":
			return _sever(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApi._arg(args, 2, {}))
		"decap":
			return _sever(lua, ModApi.node(a0), "head", ModApi._arg(args, 1, {}))
		"fracture":
			return _fracture(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")))
		"limb_hp":
			return _limb_hp(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApi._arg(args, 2))
		"wound":
			return _wound(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApi._arg(args, 2, {}))
		"bandage":
			return _bandage(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")))
		"gore":
			return _gore(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), ModApi._arg(args, 2, {}))
		"freeze_part":
			return _freeze_part(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), bool(ModApi._arg(args, 2, true)))
		"muscle":
			return _muscle(lua, ModApi.node(a0), ModApi._arg(args, 1), str(ModApi._arg(args, 2, "")))
		"anim":
			return _anim(lua, ModApi.node(a0), ModApi._arg(args, 1), ModApi._arg(args, 2, {}))
		"anims":
			return _anims(lua, ModApi.node(a0))
		"anim_set":
			return ModBodyAnim.set_moves(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"anim_state":
			return ModBodyAnim.state(lua, ModApi.node(a0))
		"attach":
			return _attach(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), str(ModApi._arg(args, 2, "")), ModApi._arg(args, 3, {}))
		"detach":
			var id =  int(ModApi._num(a0, 0.0))
			if not ModLooks.rows.has("att%d" % id):
				return false
			ModNet.send(ModNet.Op.DETACH, [id])
			ModLooks.forget("att%d" % id)
			ModModelAnim.forget_att(id)
			return true
		"hide_part":
			return _hide_part(lua, ModApi.node(a0), str(ModApi._arg(args, 1, "")), bool(ModApi._arg(args, 2, true)))
	return ModApiPhys.run(lua, name, args)


static func _rd(n: Node) -> Ragdoll:
	return Bodies.ragdoll_of(n) if n != null and not (n is RigidBody3D) else null


static func _has(rd: Ragdoll, part: String) -> bool:
	return rd != null and rd.bodies.has(part) and not rd.gone_parts.has(part)




static func poll() -> void :
	var seen =  {}
	for p in ModApi.players():
		var iid =  p.get_instance_id()
		seen[iid] = true
		var now =  _buttons(p)
		var row: Array = _btn.get(iid, [0, 0])
		var was =  int(row[1])
		_btn[iid] = [was, now]
		var since: Dictionary = _since.get(iid, {})
		for key: String in BUTTONS:
			var bit =  int(BUTTONS[key])
			if now & bit == 0:
				since.erase(key)
			elif not since.has(key):
				since[key] = ModScripts.clock
		_since[iid] = since
		if now & NetCmd.RELOAD != 0 and was & NetCmd.RELOAD == 0 and ModScripts.wants("reload"):
			ModScripts.emit("reload", {"player": iid, "weapon": p.weapon.def.id if p.weapon != null and p.weapon.def != null else ""})
		if now == was or not (ModScripts.wants("press") or ModScripts.wants("release")):
			continue
		for key: String in BUTTONS:
			var bit =  int(BUTTONS[key])
			if now & bit != 0 and was & bit == 0 and ModScripts.wants("press"):
				ModScripts.emit("press", {"player": iid, "action": key})
			elif now & bit == 0 and was & bit != 0 and ModScripts.wants("release"):
				ModScripts.emit("release", {"player": iid, "action": key})
	for iid: int in _btn.keys():
		if not seen.has(iid):
			_btn.erase(iid)
			_since.erase(iid)


static func _buttons(p: Player) -> int:
	var lk =  ModCam.locked_input(p)
	if not lk.is_empty():
		return int(lk[0])
	var c =  p._cmd
	return c.buttons if c != null and c.has(NetCmd.FOCUS) else 0


static func input_of(lua: ModLua, n: Node) -> Variant:
	var p =  n as Player
	if p == null:
		return lua.bad("rdb.input(player)")
	if lua.client and p != ModNet.local_player():
		return lua.bad(Lang.t("客户端脚本仅可读取本机玩家的输入"))
	var c =  p._cmd
	var focus =  c != null and c.has(NetCmd.FOCUS)
	var lk =  ModCam.locked_input(p)
	if lk.is_empty() and lua.client and p == ModNet.local_player() and ModCam.current != null and is_instance_valid(ModCam.current) and ModCam.current.locked:
		lk = [ModCam.held_bits(), Vector2.ZERO]
	var now =  int(lk[0]) if not lk.is_empty() else (c.buttons if focus else 0)
	var row: Array = _btn.get(p.get_instance_id(), [now, now])
	var was =  int(row[0]) if int(row[1]) == now else int(row[1])
	var out =  {}
	var pressed =  {}
	for key: String in BUTTONS:
		var bit =  int(BUTTONS[key])
		out[key] = now & bit != 0
		if now & bit != 0 and was & bit == 0:
			pressed[key] = true
	var mv: Vector2 = lk[1] if not lk.is_empty() else (c.move if c != null and focus else Vector2.ZERO)
	var held =  {}
	var since: Dictionary = _since.get(p.get_instance_id(), {})
	for key: String in since:
		if out.get(key, false):
			held[key] = maxf(0.0, ModScripts.clock - float(since[key]))
	out.pressed = pressed
	out.held = held
	out.locked = not lk.is_empty()
	out.side = clampf(mv.x, -1.0, 1.0)
	out.forward = clampf( - mv.y, -1.0, 1.0)
	out.move = Basis(Vector3.UP, p.yaw) * Vector3(out.side, 0.0, - float(out.forward))
	out.yaw = rad_to_deg(p.yaw)
	out.pitch = rad_to_deg(p.pitch)
	out.dir = Bodies.view(p).normalized()
	out.focus = focus
	return out




static func _knock(lua: ModLua, n: Node, seconds: Variant) -> Variant:
	if not (n is Player or n is TrainingDummy):
		return lua.bad("rdb.knockdown(body, [seconds])")
	var t =  clampf(ModApi._num(seconds, 0.0), 0.0, KNOCK_MAX)
	if n is Player:
		var p =  n as Player
		if p.seat != null:
			p.leave_vehicle_now()
		if t > 0.0:
			p.ragdoll_ctrl.knock_out(t)
		else:
			p.ragdoll_ctrl.knock_down()
		return true
	var td =  n as TrainingDummy
	if t > 0.0:
		td.controller.knock_out(t)
	else:
		td.controller.knock_down()
	return true


static func _getup(lua: ModLua, n: Node) -> Variant:
	if not (n is Player or n is TrainingDummy):
		return lua.bad("rdb.getup(body)")
	var ctrl: RagdollController = (n as Player).ragdoll_ctrl if n is Player else (n as TrainingDummy).controller
	if ctrl.unconscious():
		ctrl.end_knock_out()
	ctrl.request_getup()
	if n is Player:
		(n as Player).request_getup()
	return true




static func _parts(n: Node) -> Variant:
	var rd =  _rd(n)
	if rd == null:
		return null
	var out =  []
	for part in DollGeometry.PARTS:
		if rd.bodies.has(part) and not rd.gone_parts.has(part):
			out.append(part)
	return out


static func _part(lua: ModLua, n: Node, part: String) -> Variant:
	var rd =  _rd(n)
	if rd == null or not rd.bodies.has(part):
		return lua.bad("rdb.part(body, part)") if rd == null else null
	var b: DollPart = rd.bodies[part]
	var limbs =  rd.limbs
	var bl =  rd.bleeding
	var out =  {"pos": b.global_position, "velocity": b.linear_velocity if rd.is_dynamic(part) else rd.anim_velocity(part), 
		"spin": b.angular_velocity, "rot": ModApiPhys.rot_table(b.global_basis.get_rotation_quaternion()), "mass": b.mass, 
		"attached": rd.is_attached(part), "severed": rd.cut_at.has(part) or rd.is_free(part), "gone": rd.gone_parts.has(part), 
		"dynamic": rd.is_dynamic(part), "frozen": rd.nails.has(part), "hidden": ModLooks.hidden(n, part), 
		"muscle": float(rd.muscle_mul.get(part, 1.0))}
	if limbs != null:
		out.hp = limbs.hp_of(part)
		out.hp_max = limbs.hp_max(part)
		out.stage = str(DollLimbs.Stage.keys()[limbs.stage_of(part)]).to_lower()
	if bl != null:
		out.broken = bl.bone_broken.has(part)
		var w =  0
		for x: Dictionary in bl.wounds:
			if str(x.part) == part:
				w += 1
		out.wounds = w
	return out


static func _push_part(lua: ModLua, n: Node, part: String, v: Variant, o: Variant) -> Variant:
	var rd =  _rd(n)
	if not _has(rd, part) or v == null:
		return lua.bad("rdb.push_part(body, part, impulse, [{at, knock}])")
	var opts: Dictionary = o if o is Dictionary else {}
	var j: Vector3 = (v as Vector3).limit_length(ModApi.IMPULSE_MAX)
	var at: Variant = ModApi.vec(opts.get("at"))
	var b: DollPart = rd.bodies[part]
	var pos: Vector3 = at if at != null else b.global_position
	if bool(opts.get("knock", false)) and not rd.is_any_dynamic():
		_knock(lua, n, 0.0)
	if rd.is_dynamic(part):
		rd.push(part, pos, j)
	else:
		rd.part_hit(b, pos, j.normalized(), j.length())
	return true


static func _part_velocity(lua: ModLua, n: Node, part: String, v: Variant) -> Variant:
	var rd =  _rd(n)
	if not _has(rd, part) or v == null:
		return lua.bad("rdb.part_velocity(body, part, vec)")
	if not rd.is_dynamic(part):
		return false
	(rd.bodies[part] as DollPart).linear_velocity = (v as Vector3).limit_length(200.0)
	return true




static func _sever(lua: ModLua, n: Node, part: String, o: Variant) -> Variant:
	var rd =  _rd(n)
	var opts: Dictionary = o if o is Dictionary else {}
	var kind =  str(opts.get("kind", "cut"))
	if not _has(rd, part) or not CUTS.has(kind) or rd.limbs == null:
		return lua.bad("rdb.sever(body, part, {kind = \"cut\" | \"blast\" | \"burst\" | \"half\", push = vec3})")
	if rd.bleeding != null and rd.bleeding.immortal:
		return false
	if int(CUTS[kind]) != DollLimbs.Cut.DESTROY and int(CUTS[kind]) != DollLimbs.Cut.BURST and not DollRig.PARENT.has(part):
		return false
	if rd.cut_at.has(part):
		return false
	var push: Variant = ModApi.vec(opts.get("push"))
	rd.limbs._cut(part, int(CUTS[kind]), (push as Vector3).limit_length(DollLimbs.PUSH_MAX * 3.0) if push != null else Vector3.ZERO)
	return true


static func _fracture(lua: ModLua, n: Node, part: String) -> Variant:
	var rd =  _rd(n)
	if not _has(rd, part) or rd.bleeding == null:
		return lua.bad("rdb.fracture(body, part)")
	if rd.bleeding.immortal or rd.bleeding.bone_broken.has(part):
		return false
	rd.bleeding.fracture(part)
	return rd.bleeding.bone_broken.has(part)


static func _limb_hp(lua: ModLua, n: Node, part: String, v: Variant) -> Variant:
	var rd =  _rd(n)
	if rd == null or rd.limbs == null or not rd.bodies.has(part):
		return lua.bad("rdb.limb_hp(body, part, [hp])")
	var limbs =  rd.limbs
	if v == null:
		return limbs.hp_of(part)
	if limbs.lost.has(part):
		return false
	var hp =  clampf(ModApi._num(v, limbs.hp_of(part)), 0.0, limbs.hp_max(part))
	limbs.load_of[part] = limbs.hp_max(part) - hp
	limbs.serial += 1
	limbs.changed.emit()
	if hp <= 0.0 and (rd.bleeding == null or not rd.bleeding.immortal):
		limbs._cut(part, DollLimbs.Cut.DESTROY, Vector3.ZERO)
	return limbs.hp_of(part)


static func _wound(lua: ModLua, n: Node, part: String, o: Variant) -> Variant:
	var rd =  _rd(n)
	var opts: Dictionary = o if o is Dictionary else {}
	if not _has(rd, part):
		return lua.bad("rdb.wound(body, part, {pos, dir, power = 1, kind = \"bullet\" | \"cut\" | \"blunt\"})")
	var b: DollPart = rd.bodies[part]
	var dir: Variant = ModApi.vec(opts.get("dir"))
	var d: Vector3 = (dir as Vector3).normalized() if dir != null and (dir as Vector3).length() > 0.01 else - b.global_basis.z
	var at: Variant = ModApi.vec(opts.get("pos"))
	var pos: Vector3
	if at != null:
		pos = at
	else:
		var space =  ModApi._space()
		var start =  b.global_position - d * 0.6
		var q =  PhysicsRayQueryParameters3D.create(start, b.global_position + d * 0.2)
		q.collide_with_bodies = true
		var hit =  space.intersect_ray(q) if space != null else {}
		pos = hit.position if not hit.is_empty() and hit.collider == b else b.global_position - d * 0.08
	var power =  clampf(ModApi._num(opts.get("power"), 1.0), 0.05, 5.0)
	var kind =  str(opts.get("kind", "bullet"))
	var by =  ModApi.node(opts.get("by"))
	if by != null:
		ModScripts.blame(n, by)
	var seed_v =  randi() | 1
	var cause_was =  ModScripts.cause_in(str(opts.get("cause", "script")).left(32), str(opts.get("weapon", "")).left(64))
	WeaponFX.of(ModScripts.world).land_hit(0, b, pos, - d, d, "flesh", power, seed_v, 1.0, kind == "blunt", 
		0.06 * power if kind == "cut" else -1.0, false, false, kind == "cut")
	ModScripts.cause_out(cause_was)
	return true


static func _bandage(lua: ModLua, n: Node, part: String) -> Variant:
	var b =  ModApi.bleeding_of(n)
	if b == null:
		return lua.bad("rdb.bandage(body, [part])")
	if part != "":
		var had =  b.wounds.size()
		b.drop_wounds(part)
		return had - b.wounds.size()
	var count =  0
	while b.bandage() and count < 256:
		count += 1
	return count


static func _gore(lua: ModLua, n: Node, part: String, o: Variant) -> Variant:
	var rd =  _rd(n)
	var opts: Dictionary = o if o is Dictionary else {}
	if not _has(rd, part):
		return lua.bad("rdb.gore(body, part, {pos, normal, strength = 0.6, hurt = false})")
	if not lua.spend(1.0, "fx"):
		return lua.bad(Lang.t("特效调用过于频繁"))
	var b: DollPart = rd.bodies[part]
	var nrm: Variant = ModApi.vec(opts.get("normal"))
	var at: Variant = ModApi.vec(opts.get("pos"))
	var nn: Vector3 = (nrm as Vector3).normalized() if nrm != null and (nrm as Vector3).length() > 0.01 else b.global_basis.z
	var pos: Vector3 = at if at != null else b.global_position + nn * 0.08
	var s =  clampf(ModApi._num(opts.get("strength"), 0.6), 0.05, 1.0)
	var seed_v =  randi()
	seed(seed_v)
	DollWounds.blast_hit(b, pos, nn, s, bool(opts.get("hurt", false)), false)
	var inv =  b.global_transform.affine_inverse()
	ModNet.send(ModNet.Op.GORE, ModLooks.ref(n) + [part, inv * pos, (inv.basis * nn).normalized(), s, seed_v])
	return true


static func _freeze_part(lua: ModLua, n: Node, part: String, on: bool) -> Variant:
	var rd =  _rd(n)
	if not _has(rd, part):
		return lua.bad("rdb.freeze_part(body, part, [on])")
	var b: DollPart = rd.bodies[part]
	var nail =  DollNail.of(b)
	if on and nail == null:
		if not rd.is_dynamic(part):
			_knock(lua, n, 0.0)
		b.add_child(DollNail.new(b))
	elif not on and nail != null:
		nail.free()
	return true


static func _muscle(lua: ModLua, n: Node, k: Variant, part: String) -> Variant:
	var rd =  _rd(n)
	if rd == null or not (k is float or k is int):
		return lua.bad("rdb.muscle(body, k, [part])")
	var parts: Array = [part] if part != "" else rd.bodies.keys()
	rd.set_muscle(parts, clampf(float(k), 0.0, MUSCLE_MAX))
	return true


static func muscle_reset(rd: Ragdoll) -> void :
	if not rd.muscle_mul.is_empty():
		rd.set_muscle(rd.muscle_mul.keys(), 1.0)


static func dance(p: Player, index: int) -> void :
	if p.role == Player.Role.LOCAL:
		p.dance.request(index)
	else:
		ModNet.send(ModNet.Op.DANCE, [index], p)


static func _anim(lua: ModLua, n: Node, clip: Variant, o: Variant) -> Variant:
	var opts: Dictionary = o if o is Dictionary else {}
	var name =  str(clip) if clip != null else ""
	if not (n is Player or n is TrainingDummy):
		return lua.bad(ModBodyAnim.USAGE)
	if name != "" and ModBodyAnim.layered(opts):
		return ModBodyAnim.play(lua, n, name, opts)
	if name == "":
		var key =  ModBodyAnim.key_of(opts) if opts.has("layer") or opts.get("mask") is String else ""
		var had =  ModBodyAnim.stop(n, key, opts)
		if key != "" and key != ModBodyAnim.FULL:
			return had
	else:
		ModBodyAnim.stop(n, ModBodyAnim.FULL)
	var r: Variant = _takeover(lua, n, name, opts)
	if name != "" and r is bool and bool(r):
		ModBodyAnim.watch(lua, n, name, opts)
	return r


static func _takeover(lua: ModLua, n: Node, name: String, opts: Dictionary) -> Variant:
	if n is Player:
		return ModPlayer.anim(lua, n as Player, name, opts)
	var td =  n as TrainingDummy
	if td == null:
		return lua.bad("rdb.anim(body, clip | nil, {speed, loop})")
	var speed =  clampf(ModApi._num(opts.get("speed"), 1.0), 0.05, 4.0)
	var loop =  bool(opts.get("loop", true))
	var asked =  name
	if name != "":
		name = ModAnims.resolve(ModPlayer.mods_of(lua), name, td.avatar.anim if td.avatar != null else null)
		if name == "":
			return lua.bad(Lang.t("未找到动画「%s」（列表见 rdb.anims(人偶)；模组动画放在 anims/ 下）") % asked)
	if name != "" and td.controller.state != RagdollController.State.ANIMATED:
		return false
	var ok =  td.play_mod_anim(name, speed, loop)
	var args =  ModLooks.ref(td) + [name, speed, loop]
	ModNet.send(ModNet.Op.ANIM, args)
	if name == "":
		ModLooks.forget("anm%d" % td.get_instance_id())
	else:
		ModLooks.keep("anm%d" % td.get_instance_id(), ModNet.Op.ANIM, args)
	return ok


static func _anims(lua: ModLua, n: Node) -> Variant:
	var av =  ModLooks.avatar_of(n)
	if av == null or av.anim == null:
		return null
	var out =  []
	for c in av.anim.get_animation_list():
		if not String(c).begins_with(String(ModAnims.LIB) + "/"):
			out.append(String(c))
	for m: String in ModPlayer.mods_of(lua):
		for c: String in ModAnims.names_of(m):
			if not out.has(c):
				out.append(c)
	return out




static func _attach(lua: ModLua, n: Node, part: String, what: String, o: Variant) -> Variant:
	if n == null or what == "":
		return lua.bad("rdb.attach(body | prop, part | \"\", prop_id | \"models/x.glb\", {offset, rot, scale, hide, anim})")
	var opts: Dictionary = o if o is Dictionary else {}
	if part != "":
		var rd =  _rd(n)
		if rd == null or not rd.bodies.has(part):
			return lua.bad(Lang.t("未找到部位「%s」") % part)
	var test =  ModLooks.model_of(lua.pack.id, what)
	if test == null:
		return lua.bad(Lang.t("未找到模型「%s」（应为道具 id 或模组内的 .glb 文件）") % what)
	var file =  str(test.get_meta(ModModelAnim.FILE_META, ""))
	test.free()
	var anims =  ModModelAnim.specs(opts.get("anim")) if opts.get("anim") != null else []
	if opts.get("anim") != null and anims.is_empty():
		return lua.bad("rdb.attach(..., {anim = clip | {clip, speed, loop, from, player, events} | {...}})")
	if not anims.is_empty() and not ModModelAnim.animated(file):
		return lua.bad(Lang.t("模型「%s」没有动画，不能用 anim") % what)
	var lost =  ModModelAnim.missing(file, anims)
	if not lost.is_empty():
		return lua.bad(Lang.t("模型里没有动画「%s」") % ", ".join(lost))
	var count =  0
	for key: String in ModLooks.rows:
		if key.begins_with("att"):
			count += 1
	if count >= ModLooks.ATTACH_MAX:
		return lua.bad(Lang.t("附加模型数量超过上限（%d 个）") % ModLooks.ATTACH_MAX)
	var off: Variant = ModApi.vec(opts.get("offset"))
	var rot: Variant = ModApiPhys.quat_of(opts.get("rot")) if opts.has("rot") else Quaternion.IDENTITY
	var id =  ModLooks.next_id()
	var args =  [id] + ModLooks.ref(n) + [part, lua.pack.id, what, off if off != null else Vector3.ZERO, 
		rot if rot != null else Quaternion.IDENTITY, clampf(ModApi._num(opts.get("scale"), 1.0), 0.01, 20.0), bool(opts.get("hide", false))]
	ModNet.send(ModNet.Op.ATTACH, args)
	ModLooks.keep("att%d" % id, ModNet.Op.ATTACH, args)
	if bool(opts.get("hide", false)):
		ModLooks.keep("hid%d:%s" % [n.get_instance_id(), part], ModNet.Op.HIDE, ModLooks.ref(n) + [part, true])
	if not anims.is_empty():
		ModModelAnim.attached(id, file, anims)
	return id


static func _hide_part(lua: ModLua, n: Node, part: String, on: bool) -> Variant:
	var av =  ModLooks.avatar_of(n)
	if av == null or av.part(part) == null:
		return lua.bad("rdb.hide_part(body, part, [on])")
	var args =  ModLooks.ref(n) + [part, on]
	ModNet.send(ModNet.Op.HIDE, args)
	if Net.dedicated:
		ModLooks.hide(args)
	var key =  "hid%d:%s" % [n.get_instance_id(), part]
	if on:
		ModLooks.keep(key, ModNet.Op.HIDE, args)
	else:
		ModLooks.forget(key)
	return true
