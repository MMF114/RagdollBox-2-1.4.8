class_name ModWorld
extends RefCounted

const ZONES_MAX =  128
const JOINTS_MAX =  128
const WATCH_MAX =  256
const TOUCH_GAP =  0.25
const HOLD_TIME =  0.6
const HOLD_MIN =  0.3
const HOLD_MAX =  5.0
const SPAWN_CAP =  1000
const SPAWN_PER_MOD =  300
const SPAWN_DOLLS =  300
static var spawn_cap =  SPAWN_CAP
const SPAWNED =  &"mod_spawned"
const PROPS =  &"map_props"
const SENSOR_GROW =  1.06
const SENSOR_PAD =  0.04
const ROPE_BETA =  0.2
const BUBBLE_LIFT =  0.45
const PARTS =  ["chestU", "pelvis", "head"]
const ENV_KEYS =  ["sun_energy", "sun_color", "sun_elev", "sun_azim", "ambient_energy", "ambient_color", "fog", 
	"fog_begin", "fog_end", "fog_color", "exposure", "sky_energy"]

static var zones =  {}
static var prop_kinds =  {}
static var joints =  {}
static var watched =  {}
static var bubbles =  {}
static var looks =  {}
static var _seq =  0
static var _touch_seen =  {}
static var _root: Node3D
static var _env0 =  {}


static func start() -> void :
	stop()


static func stop() -> void :
	reset_scripts()
	_env0 = {}
	hour = -1.0
	for id: int in looks.keys():
		unrope_look(id)
	for k in bubbles.keys():
		var b: Variant = bubbles[k]
		if is_instance_valid(b):
			(b as Node).queue_free()
	bubbles.clear()
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null


static func reset_scripts() -> void :
	for id: int in zones.keys():
		_drop_zone(id)
	for id: int in joints.keys():
		_drop_joint(id)
	for kind: String in prop_kinds:
		for n in _props_of(kind):
			var s: Node = (n as Node).get_node_or_null("ModTouch")
			if s != null:
				s.queue_free()
	prop_kinds.clear()
	for iid: int in watched.keys():
		_unwatch(iid)
	_touch_seen.clear()


static func root() -> Node3D:
	if _root == null or not is_instance_valid(_root):
		_root = Node3D.new()
		_root.name = "ModWorld"
		ModScripts.world.add_child(_root)
	return _root


static func owner_id(c: Object) -> Variant:
	if c is StaticBody3D and not (c is MapProp):
		return null
	return ModApi.id_of(c)


static func body_of(n: Node, part: String) -> PhysicsBody3D:
	if n is RigidBody3D:
		return n as RigidBody3D
	var rd =  Bodies.ragdoll_of(n)
	if rd == null:
		return n as PhysicsBody3D
	for name in ([part] if part != "" else []) + PARTS:
		if rd.bodies.has(name) and not rd.gone_parts.has(name):
			return rd.bodies[name] as PhysicsBody3D
	return n as PhysicsBody3D


static func _props_of(kind: String) -> Array:
	var out =  []
	if not ModScripts.live():
		return out
	for n in ModScripts.world.get_tree().get_nodes_in_group(PROPS):
		if n is MapProp and (n as MapProp).kind == kind and not n.is_queued_for_deletion() and not n.has_meta("net_replica"):
			out.append(n)
	return out




static func register_prop(lua: ModLua, kind: String, flags: Array) -> Variant:
	if not MapProp.KINDS.has(kind):
		return lua.bad(Lang.t("未找到道具「%s」") % kind)
	var f =  {"use": bool(flags[0]) if flags.size() > 0 else false, "touch": bool(flags[1]) if flags.size() > 1 else false, 
		"damage": bool(flags[2]) if flags.size() > 2 else false, "tick": bool(flags[3]) if flags.size() > 3 else false, 
		"hold": bool(flags[4]) if flags.size() > 4 else false, 
		"hold_time": clampf(ModApi._num(flags[5], HOLD_TIME), HOLD_MIN, HOLD_MAX) if flags.size() > 5 else HOLD_TIME, 
		"hold_text": str(flags[6]).left(40) if flags.size() > 6 and flags[6] != null else ""}
	var list: Array = prop_kinds.get(kind, [])
	list = list.filter( func(row: Array) -> bool: return row[0] != lua)
	list.append([lua, f])
	prop_kinds[kind] = list
	if f.touch:
		for n in _props_of(kind):
			_sensor(n as MapProp)
	return true


static func _flag(kind: String, what: String) -> bool:
	for row: Array in prop_kinds.get(kind, []):
		if (row[0] as ModLua).running() and bool((row[1] as Dictionary)[what]):
			return true
	return false


static func prop_born(prop: MapProp) -> void :
	if ModScripts.authority() and prop_kinds.has(prop.kind) and _flag(prop.kind, "touch"):
		_sensor.call_deferred(prop)


static func spawned(node: Node) -> void :
	if node is MapProp:
		prop_born(node as MapProp)


static func usable(prop: MapProp) -> bool:
	return prop_kinds.has(prop.kind) and (_flag(prop.kind, "use") or _flag(prop.kind, "hold"))


static func tappable(prop: MapProp) -> bool:
	return prop_kinds.has(prop.kind) and _flag(prop.kind, "use")


static func hold_of(prop: MapProp) -> Dictionary:
	if not prop_kinds.has(prop.kind):
		return {}
	for row: Array in prop_kinds[prop.kind]:
		var f: Dictionary = row[1]
		if (row[0] as ModLua).running() and bool(f.hold):
			return {"time": float(f.hold_time), "text": str(f.hold_text)}
	return {}


static func held(prop: MapProp, by: Node, at: Vector3) -> void :
	if not ModScripts.authority():
		return
	_call(prop.kind, "hold", {"body": ModApi.id_of(prop), "player": ModApi.id_of(by), "pos": at, "kind": prop.kind})


static func _call(kind: String, what: String, e: Dictionary) -> Variant:
	var out: Variant = null
	for row: Array in prop_kinds.get(kind, []).duplicate():
		var r: ModLua = row[0]
		if r.running() and bool((row[1] as Dictionary)[what]):
			var v: Variant = r.invoke("prop", [kind, what, e])
			if v != null:
				out = v
	return out


static func used(prop: MapProp, by: Node, at: Vector3) -> void :
	if not ModScripts.authority():
		return
	_call(prop.kind, "use", {"body": ModApi.id_of(prop), "player": ModApi.id_of(by), "pos": at, "kind": prop.kind})


static func prop_damage(prop: MapProp, amount: float, at: Vector3, how: String) -> float:
	if not ModScripts.authority() or not _flag(prop.kind, "damage"):
		return amount
	var by: Variant = ModApi.id_of(Explosion.blaming)
	if by == null:
		by = ModScripts.blamed(ModApi.id_of(prop))
	var v: Variant = _call(prop.kind, "damage", {"body": ModApi.id_of(prop), "amount": amount, "pos": at, "how": how, 
		"kind": prop.kind, "by": by})
	if v is bool:
		return amount if v else 0.0
	if v is float or v is int:
		return maxf(0.0, float(v))
	return amount


static func _sensor(prop: MapProp) -> void :
	if not is_instance_valid(prop) or not prop.is_inside_tree() or prop.get_node_or_null("ModTouch") != null:
		return
	var a =  Area3D.new()
	a.name = "ModTouch"
	a.collision_layer = 0
	a.collision_mask = 1 | Player.HITBOX_LAYER
	a.monitorable = false
	for c in prop.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape != null:
			var cs =  CollisionShape3D.new()
			cs.shape = _grown((c as CollisionShape3D).shape)
			cs.transform = (c as CollisionShape3D).transform
			a.add_child(cs)
	prop.add_child(a)
	a.body_entered.connect(_touched.bind(prop))


static func _grown(s: Shape3D) -> Shape3D:
	if s is BoxShape3D:
		var b =  BoxShape3D.new()
		b.size = (s as BoxShape3D).size * SENSOR_GROW + Vector3.ONE * SENSOR_PAD * 2.0
		return b
	if s is SphereShape3D:
		var sp =  SphereShape3D.new()
		sp.radius = (s as SphereShape3D).radius * SENSOR_GROW + SENSOR_PAD
		return sp
	if s is CylinderShape3D:
		var cy =  CylinderShape3D.new()
		cy.radius = (s as CylinderShape3D).radius * SENSOR_GROW + SENSOR_PAD
		cy.height = (s as CylinderShape3D).height * SENSOR_GROW + SENSOR_PAD * 2.0
		return cy
	if s is CapsuleShape3D:
		var cp =  CapsuleShape3D.new()
		cp.radius = (s as CapsuleShape3D).radius * SENSOR_GROW + SENSOR_PAD
		cp.height = (s as CapsuleShape3D).height * SENSOR_GROW + SENSOR_PAD * 2.0
		return cp
	var aabb =  AABB()
	if s is ConvexPolygonShape3D:
		var pts =  (s as ConvexPolygonShape3D).points
		if pts.size() > 0:
			aabb = AABB(pts[0], Vector3.ZERO)
			for p in pts:
				aabb = aabb.expand(p)
	var bx =  BoxShape3D.new()
	bx.size = aabb.size * SENSOR_GROW + Vector3.ONE * SENSOR_PAD * 2.0
	return bx


static func _touched(other: Node, prop: MapProp) -> void :
	if not is_instance_valid(prop) or other == prop or not ModScripts.live():
		return
	var oid: Variant = owner_id(other)
	if oid == null or oid == prop.get_instance_id():
		return
	var key =  "%d:%d" % [prop.get_instance_id(), int(oid)]
	if ModScripts.clock - float(_touch_seen.get(key, -10.0)) < TOUCH_GAP:
		return
	_touch_seen[key] = ModScripts.clock
	if _touch_seen.size() > 512:
		for k in _touch_seen.keys():
			if ModScripts.clock - float(_touch_seen[k]) > 2.0:
				_touch_seen.erase(k)
	var on =  ModApi.node(oid)
	var v: Variant = ModApi._velocity(on)
	_call(prop.kind, "touch", {"body": prop.get_instance_id(), "other": oid, "other_kind": ModApi.kind_of(on), 
		"kind": prop.kind, "speed": (v as Vector3).length() if v is Vector3 else 0.0})


static func tick(dt: float) -> void :
	_tick_joints(dt)
	var lists =  {}
	for kind: String in prop_kinds:
		for row: Array in prop_kinds[kind]:
			if (row[0] as ModLua).running() and bool((row[1] as Dictionary).tick):
				if not lists.has(row[0]):
					lists[row[0]] = {}
				var ids =  []
				for n in _props_of(kind):
					ids.append(n.get_instance_id())
				if not ids.is_empty():
					(lists[row[0]] as Dictionary)[kind] = ids
	for r: ModLua in lists:
		if not (lists[r] as Dictionary).is_empty() and ( not r.throttled or Engine.get_physics_frames() % 2 == 0):
			r.invoke("props_tick", [lists[r], dt])




static func zone(lua: ModLua, at: Vector3, size: Variant, name: String) -> Variant:
	var mine =  zones.values().filter( func(z: Dictionary) -> bool: return z.lua == lua).size()
	if mine >= ZONES_MAX:
		return lua.bad(Lang.t("触发区数量超过上限（每个模组 %d 个）") % ZONES_MAX)
	var a =  Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 1 | Player.HITBOX_LAYER
	a.monitorable = false
	var cs =  CollisionShape3D.new()
	if size is float or size is int:
		var sp =  SphereShape3D.new()
		sp.radius = clampf(float(size), 0.05, 200.0)
		cs.shape = sp
	else:
		var b =  BoxShape3D.new()
		b.size = (size as Vector3).clamp(Vector3.ONE * 0.05, Vector3.ONE * 400.0)
		cs.shape = b
	a.add_child(cs)
	_seq += 1
	var id =  _seq
	a.name = "Zone%d" % id
	root().add_child(a)
	a.global_position = at
	zones[id] = {"area": a, "lua": lua, "inside": {}, "name": name}
	a.body_entered.connect(_zone_in.bind(id))
	a.body_exited.connect(_zone_out.bind(id))
	return id


static func _drop_zone(id: int) -> void :
	var z: Dictionary = zones.get(id, {})
	zones.erase(id)
	if not z.is_empty() and is_instance_valid(z.area):
		(z.area as Node).queue_free()


static func unzone(lua: ModLua, id: int) -> bool:
	var z: Dictionary = zones.get(id, {})
	if z.is_empty() or z.lua != lua:
		return false
	_drop_zone(id)
	return true


static func zone_bodies(id: int) -> Array:
	var z: Dictionary = zones.get(id, {})
	if z.is_empty():
		return []
	return (z.inside as Dictionary).keys().filter( func(b: int) -> bool: return ModApi.node(b) != null)


static func _zone_in(c: Node, id: int) -> void :
	var z: Dictionary = zones.get(id, {})
	var oid: Variant = owner_id(c)
	if z.is_empty() or oid == null:
		return
	var inside: Dictionary = z.inside
	inside[oid] = int(inside.get(oid, 0)) + 1
	if int(inside[oid]) == 1:
		ModScripts.emit_to(z.lua, "enter", {"zone": id, "name": z.name, "body": oid, "kind": ModApi.kind_of(ModApi.node(oid))})


static func _zone_out(c: Node, id: int) -> void :
	var z: Dictionary = zones.get(id, {})
	var oid: Variant = owner_id(c)
	if z.is_empty() or oid == null:
		return
	var inside: Dictionary = z.inside
	if not inside.has(oid):
		return
	inside[oid] = int(inside[oid]) - 1
	if int(inside[oid]) <= 0:
		inside.erase(oid)
		ModScripts.emit_to(z.lua, "exit", {"zone": id, "name": z.name, "body": oid, "kind": ModApi.kind_of(ModApi.node(oid))})




static func joint(lua: ModLua, a: Node, b: Node, opts: Dictionary) -> Variant:
	if joints.size() >= JOINTS_MAX:
		return lua.bad(Lang.t("关节数量超过上限（%d 个）") % JOINTS_MAX)
	var type =  str(opts.get("type", "weld"))
	var ba =  body_of(a, str(opts.get("part_a", opts.get("part", ""))))
	var bb: PhysicsBody3D = body_of(b, str(opts.get("part_b", ""))) if b != null else null
	if ba == null or (b != null and bb == null) or ba == bb:
		return lua.bad("rdb.joint(a, b, {type = weld | hinge | rope | spring})")
	var pa =  ba.global_position
	var pb: Vector3 = bb.global_position if bb != null else (ModApi.vec(opts.get("at")) if ModApi.vec(opts.get("at")) != null else pa)
	_seq += 1
	var id =  _seq
	var row =  {"type": type, "lua": lua, "a": ba, "b": bb, "na": a, "nb": b}
	match type:
		"weld", "hinge":
			var j: Joint3D
			if type == "weld":
				j = Generic6DOFJoint3D.new()
			else:
				j = HingeJoint3D.new()
			j.name = "Joint%d" % id
			root().add_child(j)
			var axis: Variant = ModApi.vec(opts.get("axis"))
			var z: Vector3 = (axis as Vector3).normalized() if axis != null and (axis as Vector3).length() > 0.01 else Vector3.UP
			j.global_transform = Transform3D(Basis.looking_at( - z, Vector3.RIGHT if absf(z.y) > 0.99 else Vector3.UP), 
				(pa + pb) * 0.5 if bb != null else pa)
			j.node_a = j.get_path_to(ba)
			if bb != null:
				j.node_b = j.get_path_to(bb)
			j.exclude_nodes_from_collision = bool(opts.get("collide", false)) == false
			if j is HingeJoint3D:
				var fbb: Basis = bb.global_basis.orthonormalized() if bb != null else Basis.IDENTITY
				row.rest_rel = fbb.inverse() * ba.global_basis.orthonormalized()
				row.axis_b = fbb.inverse() * z
				var hj =  j as HingeJoint3D
				var lim: Variant = opts.get("limit")
				if lim is Array and (lim as Array).size() == 2:
					hj.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
					hj.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(clampf(ModApi._num(lim[0], -45.0), -180.0, 180.0)))
					hj.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(clampf(ModApi._num(lim[1], 45.0), -180.0, 180.0)))
				var mo: Variant = opts.get("motor")
				if mo is Dictionary:
					hj.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
					hj.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, deg_to_rad(clampf(ModApi._num((mo as Dictionary).get("speed"), 90.0), -7200.0, 7200.0)))
					hj.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, clampf(ModApi._num((mo as Dictionary).get("force"), 100.0), 0.0, 100000.0))
			row.joint = j
			for n in [ba, bb]:
				if n is RigidBody3D:
					(n as RigidBody3D).sleeping = false
		"rope", "spring":
			var length =  ModApi._num(opts.get("length"), pa.distance_to(pb))
			row.length = clampf(length, 0.0, 200.0)
			row.anchor = pb
			row.stiff = clampf(ModApi._num(opts.get("stiffness"), 60.0), 0.0, 10000.0)
			row.damp = clampf(ModApi._num(opts.get("damping"), 4.0), 0.0, 1000.0)
			if opts.has("break"):
				row.brk = clampf(ModApi._num(opts.get("break"), 1000.0), 1.0, 1000000.0)
			var col: Variant = ModFX.color(opts.get("color", "#2b2622"))
			var look =  [id, ModNet.net_id(ba), ModNet.net_id(bb) if bb != null else 0, pb, col if col != null else Color(0.17, 0.15, 0.13), 
				clampf(ModApi._num(opts.get("width"), 0.025), 0.005, 0.3), ba.get_instance_id(), 
				bb.get_instance_id() if bb != null else 0]
			if not bool(opts.get("hidden", false)):
				ModNet.send(ModNet.Op.ROPE, look)
				row.look = true
		_:
			return lua.bad(Lang.t("关节类型必须是 weld、hinge、rope 或 spring"))
	joints[id] = row
	return id


static func motor(lua: ModLua, id: int, o: Variant) -> Variant:
	var row: Dictionary = joints.get(id, {})
	if row.is_empty() or row.lua != lua or not (row.get("joint") is HingeJoint3D) or not is_instance_valid(row.joint):
		return lua.bad("rdb.joint_motor(hinge_id, {speed = 度/秒, force} | false)")
	var hj =  row.joint as HingeJoint3D
	if o is bool and not bool(o):
		hj.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, false)
	elif o is Dictionary:
		hj.set_flag(HingeJoint3D.FLAG_ENABLE_MOTOR, true)
		if (o as Dictionary).has("speed"):
			hj.set_param(HingeJoint3D.PARAM_MOTOR_TARGET_VELOCITY, deg_to_rad(clampf(ModApi._num(o.speed, 90.0), -7200.0, 7200.0)))
		if (o as Dictionary).has("force"):
			hj.set_param(HingeJoint3D.PARAM_MOTOR_MAX_IMPULSE, clampf(ModApi._num(o.force, 100.0), 0.0, 100000.0))
	else:
		return lua.bad("rdb.joint_motor(hinge_id, {speed = 度/秒, force} | false)")
	for n in [row.a, row.b]:
		if n is RigidBody3D:
			(n as RigidBody3D).sleeping = false
	return true


static func joint_angle(id: int) -> Variant:
	var row: Dictionary = joints.get(id, {})
	if row.is_empty() or not row.has("rest_rel") or not is_instance_valid(row.a) or (row.b != null and not is_instance_valid(row.b)):
		return null
	var fb: Basis = (row.b as Node3D).global_basis.orthonormalized() if row.b != null else Basis.IDENTITY
	var rel =  fb.inverse() * (row.a as Node3D).global_basis.orthonormalized()
	var d =  Quaternion((rel * (row.rest_rel as Basis).inverse()).orthonormalized())
	var ang =  d.get_angle()
	if ang < 1e-05:
		return 0.0
	return rad_to_deg(wrapf(ang * signf(d.get_axis().dot(row.axis_b as Vector3)), - PI, PI))


static func unjoint(lua: ModLua, id: int) -> bool:
	var row: Dictionary = joints.get(id, {})
	if row.is_empty() or row.lua != lua:
		return false
	_drop_joint(id)
	return true


static func _drop_joint(id: int, why =  "") -> void :
	var row: Dictionary = joints.get(id, {})
	joints.erase(id)
	if why != "" and row.has("lua") and is_instance_valid(row.lua):
		ModScripts.emit_to(row.lua, "joint_break", {"joint": id, "why": why})
	if row.has("joint") and is_instance_valid(row.joint):
		(row.joint as Node).queue_free()
	if row.has("look"):
		ModNet.send(ModNet.Op.UNROPE, [id])


static func _inv_mass(b: PhysicsBody3D) -> float:
	if b is RigidBody3D:
		var rb =  b as RigidBody3D
		if rb.freeze or rb.mass <= 0.0:
			return 0.0
		return 1.0 / rb.mass
	return 0.0


static func _vel(b: PhysicsBody3D) -> Vector3:
	if b is RigidBody3D:
		return (b as RigidBody3D).linear_velocity
	if b is CharacterBody3D:
		return (b as CharacterBody3D).velocity
	return Vector3.ZERO


static func _tick_joints(dt: float) -> void :
	for id: int in joints.keys():
		var row: Dictionary = joints[id]
		var a: Variant = row.a
		var b: Variant = row.b
		if not is_instance_valid(a) or (b != null and not is_instance_valid(b)):
			_drop_joint(id, "gone")
			continue
		if not row.has("length"):
			continue
		var ba =  a as PhysicsBody3D
		var bb =  b as PhysicsBody3D
		var pa =  ba.global_position
		var pb: Vector3 = bb.global_position if bb != null else row.anchor
		var d =  pb - pa
		var dist =  d.length()
		var slack =  dist - float(row.length)
		if slack <= 0.0 or dist < 1e-05:
			continue
		var n =  d / dist
		var ia =  _inv_mass(ba)
		var ib =  _inv_mass(bb) if bb != null else 0.0
		if ia + ib <= 0.0:
			continue
		var vrel =  (_vel(bb) if bb != null else Vector3.ZERO).dot(n) - _vel(ba).dot(n)
		var j =  0.0
		if row.type == "rope":
			j = maxf(0.0, vrel + ROPE_BETA * slack / maxf(dt, 0.0001)) / (ia + ib)
		else:
			j = (float(row.stiff) * slack + float(row.damp) * vrel) * dt
			j = maxf(0.0, j)
		if row.has("brk") and j / maxf(dt, 0.0001) > float(row.brk):
			_drop_joint(id, "force")
			continue
		if ia > 0.0:
			(ba as RigidBody3D).apply_central_impulse(n * j)
			(ba as RigidBody3D).sleeping = false
		if bb != null and ib > 0.0:
			(bb as RigidBody3D).apply_central_impulse( - n * j)
			(bb as RigidBody3D).sleeping = false


static func rope_look(a: Array) -> void :
	var id =  int(a[0])
	unrope_look(id)
	var mi =  MeshInstance3D.new()
	var mesh =  CylinderMesh.new()
	mesh.top_radius = float(a[5])
	mesh.bottom_radius = float(a[5])
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 1
	var mat =  StandardMaterial3D.new()
	mat.albedo_color = a[4]
	mat.roughness = 0.9
	mesh.material = mat
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Rope%d" % id
	root().add_child(mi)
	looks[id] = {"mi": mi, "a": a}


static func unrope_look(id: int) -> void :
	var l: Dictionary = looks.get(id, {})
	looks.erase(id)
	if not l.is_empty() and is_instance_valid(l.mi):
		(l.mi as Node).queue_free()


static func _end(a: Array, net_i: int, inst_i: int) -> Variant:
	if Net.is_client():
		var nid =  int(a[net_i])
		if nid == 0:
			return null
		var n =  ModNet.node_of(nid)
		return n.global_position if n != null else Vector3.INF
	var iid =  int(a[inst_i])
	if iid == 0:
		return null
	var o =  instance_from_id(iid) if is_instance_id_valid(iid) else null
	return (o as Node3D).global_position if o is Node3D and (o as Node3D).is_inside_tree() else Vector3.INF


static func tick_looks(dt: float) -> void :
	for id: int in looks.keys():
		var l: Dictionary = looks[id]
		var a: Array = l.a
		var mi: MeshInstance3D = l.mi
		if not is_instance_valid(mi):
			looks.erase(id)
			continue
		var pa: Variant = _end(a, 1, 6)
		var pb: Variant = _end(a, 2, 7)
		if pb == null:
			pb = a[3]
		if pa == null or pa == Vector3.INF or pb == Vector3.INF:
			mi.visible = false
			continue
		var d: Vector3 = (pb as Vector3) - (pa as Vector3)
		var len =  d.length()
		mi.visible = len > 0.01
		if len <= 0.01:
			continue
		var y =  d / len
		var x =  y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z =  x.cross(y)
		mi.global_transform = Transform3D(Basis(x, y * len, z), ((pa as Vector3) + (pb as Vector3)) * 0.5)
	for k in bubbles.keys():
		var b: Variant = bubbles[k]
		if not is_instance_valid(b):
			bubbles.erase(k)
			continue
		var lab =  b as Label3D
		var t: float = float(lab.get_meta("t")) - dt
		lab.set_meta("t", t)
		var host: Variant = lab.get_meta("host")
		if t <= 0.0 or not is_instance_valid(host):
			lab.queue_free()
			bubbles.erase(k)
			continue
		var h =  host as Node3D
		lab.global_position = (Bodies.eye(h) if h is Player or h is TrainingDummy else h.global_position) + Vector3.UP * BUBBLE_LIFT
		lab.modulate.a = clampf(t / 0.4, 0.0, 1.0)




static func watch(lua: ModLua, n: Node, on: bool) -> Variant:
	var targets: Array = []
	if n is RigidBody3D:
		targets = [n]
	else:
		var rd =  Bodies.ragdoll_of(n)
		if rd == null:
			return lua.bad("rdb.watch(id, on)")
		for part in rd.bodies:
			targets.append(rd.bodies[part])
	for t: RigidBody3D in targets:
		var iid =  t.get_instance_id()
		if on:
			if watched.size() >= WATCH_MAX and not watched.has(iid):
				return lua.bad(Lang.t("监听物体数量超过上限（%d 个）") % WATCH_MAX)
			if not watched.has(iid):
				watched[iid] = {"body": t, "luas": [], "monitor": t.contact_monitor, "max": t.max_contacts_reported}
				t.contact_monitor = true
				t.max_contacts_reported = maxi(t.max_contacts_reported, 4)
				t.body_entered.connect(_collided.bind(t))
			var luas: Array = watched[iid].luas
			if not luas.has(lua):
				luas.append(lua)
		elif watched.has(iid):
			(watched[iid].luas as Array).erase(lua)
			if (watched[iid].luas as Array).is_empty():
				_unwatch(iid)
	return true


static func _unwatch(iid: int) -> void :
	var w: Dictionary = watched.get(iid, {})
	watched.erase(iid)
	if w.is_empty() or not is_instance_valid(w.body):
		return
	var t =  w.body as RigidBody3D
	if t.body_entered.is_connected(_collided):
		t.body_entered.disconnect(_collided)
	t.contact_monitor = bool(w.monitor)
	t.max_contacts_reported = int(w.max)


static func _collided(other: Node, me: RigidBody3D) -> void :
	var w: Dictionary = watched.get(me.get_instance_id(), {})
	if w.is_empty() or not ModScripts.live():
		return
	var mid: Variant = ModApi.id_of(me)
	var oid: Variant = ModApi.id_of(other)
	var key =  "c%d:%d" % [int(mid), int(oid) if oid != null else other.get_instance_id()]
	if ModScripts.clock - float(_touch_seen.get(key, -10.0)) < TOUCH_GAP:
		return
	_touch_seen[key] = ModScripts.clock
	var vo =  _vel(other as PhysicsBody3D) if other is PhysicsBody3D else Vector3.ZERO
	var e =  {"body": mid, "other": oid, "other_kind": ModApi.kind_of(ModApi.node(oid)) if oid != null else "world", 
		"speed": (me.linear_velocity - vo).length(), "pos": me.global_position}
	for lua: ModLua in (w.luas as Array).duplicate():
		ModScripts.emit_to(lua, "collide", e)




static func env_of(src: Dictionary) -> Dictionary:
	var out =  {}
	for k: String in src:
		if not ENV_KEYS.has(k):
			continue
		var v: Variant = src[k]
		if k.ends_with("_color"):
			var c: Variant = ModFX.color(v)
			if c != null:
				out[k] = c
		elif k == "fog":
			out[k] = bool(v)
		elif v is float or v is int:
			out[k] = float(v)
	return out


static func _snapshot(e: Environment, sun: DirectionalLight3D) -> void :
	if not _env0.is_empty():
		return
	_env0 = {"have_sun": sun != null, "have_env": e != null}
	if sun != null:
		_env0.sun_energy = sun.light_energy
		_env0.sun_color = sun.light_color
		_env0.sun_basis = sun.basis
	if e != null:
		_env0.ambient_energy = e.ambient_light_energy
		_env0.ambient_source = e.ambient_light_source
		_env0.ambient_color = e.ambient_light_color
		_env0.exposure = e.tonemap_exposure
		_env0.sky_energy = e.background_energy_multiplier
		_env0.fog = e.fog_enabled
		_env0.fog_color = e.fog_light_color
		_env0.fog_begin = e.fog_depth_begin
		_env0.fog_end = e.fog_depth_end
		_env0.fog_density = e.fog_density


static func restore_env() -> void :
	hour = -1.0
	if _env0.is_empty() or not ModScripts.live():
		return
	var scene =  ModScripts.world
	var e =  Graphics._environment(scene)
	var suns =  Graphics._suns(scene)
	var sun: DirectionalLight3D = suns[0] if not suns.is_empty() else null
	if sun != null and bool(_env0.have_sun):
		sun.light_energy = _env0.sun_energy
		sun.light_color = _env0.sun_color
		sun.basis = _env0.sun_basis
	if e != null and bool(_env0.have_env):
		e.ambient_light_energy = _env0.ambient_energy
		e.ambient_light_source = _env0.ambient_source
		e.ambient_light_color = _env0.ambient_color
		e.tonemap_exposure = _env0.exposure
		e.background_energy_multiplier = _env0.sky_energy
		e.fog_enabled = _env0.fog
		e.fog_light_color = _env0.fog_color
		e.fog_depth_begin = _env0.fog_begin
		e.fog_depth_end = _env0.fog_end
		e.fog_density = _env0.fog_density
		for n in scene.find_children("*", "Node3D", true, false):
			if n is SkyRig:
				n.set("_fog_read", false)
	_env0 = {}


static func time_env(hour: float) -> Dictionary:
	var h =  fposmod(hour, 24.0)
	var arc =  (h - 6.0) / 12.0
	var elev =  sin(arc * PI) * 68.0 if arc >= 0.0 and arc <= 1.0 else -12.0
	var azim =  lerpf(-90.0, 90.0, clampf(arc, 0.0, 1.0)) + 180.0
	var day =  clampf(elev / 18.0, 0.0, 1.0)
	var low =  1.0 - clampf(elev / 25.0, 0.0, 1.0)
	var sun =  Color(1.0, 0.96, 0.9).lerp(Color(1.0, 0.55, 0.3), low * day)
	return {"sun_elev": maxf(elev, -12.0), "sun_azim": azim, "sun_energy": lerpf(0.02, 1.0, day), "sun_color": sun, 
		"ambient_energy": lerpf(0.18, 1.0, day), "sky_energy": lerpf(0.08, 1.0, day), "exposure": lerpf(0.85, 1.0, day)}


static func apply_time(h: float) -> void :
	hour = fposmod(h, 24.0)
	if not ModScripts.live():
		return
	var scene =  ModScripts.world
	var e =  Graphics._environment(scene)
	var suns =  Graphics._suns(scene)
	_snapshot(e, suns[0] if not suns.is_empty() else null)
	var d =  time_env(hour)
	var base =  _env0
	if base.has("sun_energy"):
		d.sun_energy = float(d.sun_energy) * float(base.sun_energy)
	if base.has("ambient_energy"):
		d.ambient_energy = float(d.ambient_energy) * float(base.ambient_energy)
		d.sky_energy = float(d.sky_energy) * float(base.sky_energy)
		d.exposure = float(d.exposure) * float(base.exposure)
	apply_env(d)


static var hour =  -1.0


static func env_now() -> Dictionary:
	var out =  {}
	if ModScripts.live() and not Net.dedicated:
		var scene =  ModScripts.world
		var e =  Graphics._environment(scene)
		var suns =  Graphics._suns(scene)
		var sun: DirectionalLight3D = suns[0] if not suns.is_empty() else null
		if sun != null:
			var to_sun =  sun.global_transform.basis.z
			out.sun_energy = sun.light_energy
			out.sun_color = sun.light_color
			out.sun_elev = rad_to_deg(asin(clampf(to_sun.y, -1.0, 1.0)))
			out.sun_azim = rad_to_deg(atan2(to_sun.x, to_sun.z))
		if e != null:
			out.ambient_energy = e.ambient_light_energy
			out.ambient_color = e.ambient_light_color
			out.exposure = e.tonemap_exposure
			out.sky_energy = e.background_energy_multiplier
			out.fog = e.fog_enabled
			out.fog_color = e.fog_light_color
			out.fog_begin = e.fog_depth_begin
			out.fog_end = e.fog_depth_end
	else:
		for k: String in ModNet.env:
			if ENV_KEYS.has(k):
				out[k] = ModNet.env[k]
	if hour >= 0.0:
		out.hour = hour
	return out


static func apply_env(d: Dictionary) -> void :
	if not ModScripts.live():
		return
	var scene =  ModScripts.world
	var e =  Graphics._environment(scene)
	var suns =  Graphics._suns(scene)
	var sun: DirectionalLight3D = suns[0] if not suns.is_empty() else null
	_snapshot(e, sun)

	if sun != null:
		if d.has("sun_energy"):
			sun.light_energy = clampf(float(d.sun_energy), 0.0, 16.0)
		if d.has("sun_color"):
			sun.light_color = d.sun_color
		if d.has("sun_elev") or d.has("sun_azim"):
			var fwd =  - sun.global_transform.basis.z
			var to_sun =  - fwd
			var el =  rad_to_deg(asin(clampf(to_sun.y, -1.0, 1.0)))
			var az =  rad_to_deg(atan2(to_sun.x, to_sun.z))
			var v =  MapBuilder.sun_vector(float(d.get("sun_elev", el)), float(d.get("sun_azim", az)))
			sun.basis = Basis.looking_at( - v, Vector3.RIGHT if absf(v.y) > 0.99 else Vector3.UP)
	if e != null:
		if d.has("ambient_energy"):
			e.ambient_light_energy = clampf(float(d.ambient_energy), 0.0, 16.0)
		if d.has("ambient_color"):
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = d.ambient_color
		if d.has("exposure"):
			e.tonemap_exposure = clampf(float(d.exposure), 0.05, 8.0)
		if d.has("sky_energy"):
			e.background_energy_multiplier = clampf(float(d.sky_energy), 0.0, 16.0)
		if d.has("fog"):
			e.fog_enabled = bool(d.fog)
		if d.has("fog_color"):
			e.fog_light_color = d.fog_color
		if d.has("fog_begin"):
			e.fog_depth_begin = maxf(0.0, float(d.fog_begin))
		if d.has("fog_end"):
			e.fog_depth_end = maxf(0.1, float(d.fog_end))
		if d.has("fog") or d.has("fog_begin") or d.has("fog_end"):
			if e.fog_enabled and e.fog_density <= 0.0:
				e.fog_density = 1.0
			for n in scene.find_children("*", "Node3D", true, false):
				if n is SkyRig:
					n.set("_fog_read", false)


static func bubble(n: Node3D, text: String, seconds: float) -> void :
	var k =  n.get_instance_id()
	var old: Variant = bubbles.get(k)
	if is_instance_valid(old):
		(old as Node).queue_free()
	bubbles.erase(k)
	if text == "":
		return
	var lab =  Label3D.new()
	lab.text = text.left(120)
	lab.font = UIStyle.font(700)
	lab.font_size = 42
	lab.pixel_size = 0.0045
	lab.outline_size = 10
	lab.outline_modulate = Color(0, 0, 0, 0.85)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = false
	lab.fixed_size = false
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.width = 700.0
	lab.set_meta("t", clampf(seconds, 0.3, 30.0))
	lab.set_meta("host", n)
	root().add_child(lab)
	lab.global_position = (Bodies.eye(n) if n is Player or n is TrainingDummy else n.global_position) + Vector3.UP * BUBBLE_LIFT
	bubbles[k] = lab


static func vehicle_event(car: Node, event: String, e: Dictionary) -> void :
	if Net.is_client() or not ModScripts.wants(event):
		return
	e.vehicle = ModApi.id_of(car)
	ModScripts.emit(event, e)


static func landed(p: Node, speed: float, drop: float) -> void :
	if Net.is_client() or not ModScripts.wants("land"):
		return
	ModScripts.emit("land", {"body": ModApi.id_of(p), "speed": speed, "drop": drop, "pos": (p as Node3D).global_position})


static func npc_link(npc: Npc, id: int, from: Vector3, to: Vector3, kind: String) -> void :
	if ModScripts.wants("nav_link"):
		ModScripts.emit("nav_link", {"npc": npc.get_instance_id(), "link": id, "from": from, "to": to, "kind": kind})


static func npc_blocked(npc: Npc, goal: Vector3) -> void :
	if ModScripts.wants("npc_blocked"):
		ModScripts.emit("npc_blocked", {"npc": npc.get_instance_id(), "goal": goal, "pos": Bodies.feet(npc)})


static func npc_arrived(npc: Npc) -> void :
	if ModScripts.wants("arrive"):
		ModScripts.emit("arrive", {"body": npc.get_instance_id(), "pos": Bodies.feet(npc)})

static func spawn_full(mod_id: String, doll: bool) -> String:
	var all =  ModScripts.world.get_tree().get_nodes_in_group(SPAWNED)
	if all.size() >= spawn_cap:
		return Lang.t("模组生成物数量已达上限（所有模组合计 %d 个），请先用 rdb.remove 移除") % spawn_cap
	var mine =  0
	var dolls =  0
	for n in all:
		if str(n.get_meta(&"mod_by", "")) == mod_id:
			mine += 1
		if n is TrainingDummy:
			dolls += 1
	if mine >= SPAWN_PER_MOD:
		return Lang.t("本模组生成物数量已达上限（%d 个），请先用 rdb.remove 移除") % SPAWN_PER_MOD
	if doll and dolls >= SPAWN_DOLLS:
		return Lang.t("模组生成的人偶和 NPC 已达上限（所有模组合计 %d 个）") % SPAWN_DOLLS
	return ""
