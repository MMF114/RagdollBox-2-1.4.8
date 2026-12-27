class_name ModApiPhys
extends RefCounted

const OVERLAP_MAX =  64
const GHOST =  &"mod_ghost"
const NOCOLLIDE =  &"mod_nocollide"
const BASE_MASS =  &"mod_mass0"
const MISS =  &"__miss"


static func run(lua: ModLua, name: String, args: Array) -> Variant:
	var a0: Variant = ModApi._arg(args, 0)
	match name:
		"rotate":
			return _rotate(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"rotation":
			return _rotation(ModApi.node(a0))
		"transform":
			return _transform(ModApi.node(a0))
		"look_at":
			return _look_at(lua, ModApi.node(a0), ModApi.vec(ModApi._arg(args, 1)), ModApi.vec(ModApi._arg(args, 2)))
		"angular":
			return _angular(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"place":
			return _place(lua, ModApi.node(a0), ModApi._arg(args, 1), ModApi._arg(args, 2, {}))
		"to_world":
			var tw =  ModApi.node(a0) as Node3D
			var lp: Variant = ModApi.vec(ModApi._arg(args, 1))
			if tw == null or lp == null:
				return lua.bad("rdb.to_world(id, local_pos, [part])")
			return _frame(tw, ModApi._arg(args, 2)) * (lp as Vector3)
		"to_local":
			var tl =  ModApi.node(a0) as Node3D
			var wp: Variant = ModApi.vec(ModApi._arg(args, 1))
			if tl == null or wp == null:
				return lua.bad("rdb.to_local(id, world_pos, [part])")
			return _frame(tl, ModApi._arg(args, 2)).affine_inverse() * (wp as Vector3)
		"shapes":
			var sn =  ModApi.node(a0)
			return _rows_out(ModLooks.shape_rows(sn)) if sn is CollisionObject3D else null
		"set_shapes":
			return _set_shapes(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"layer":
			return _layer(lua, ModApi.node(a0), ModApi._arg(args, 1), ModApi._arg(args, 2))
		"nocollide":
			return _nocollide(lua, ModApi.node(a0), ModApi.node(ModApi._arg(args, 1)), bool(ModApi._arg(args, 2, true)))
		"ghost":
			return _ghost(lua, ModApi.node(a0), bool(ModApi._arg(args, 1, true)))
		"overlap":
			return _overlap(lua, args)
		"shapecast":
			return _shapecast(lua, args)
		"bounds":
			return _bounds(ModApi.node(a0))
		"material":
			return _material(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"damping":
			var rb =  ModApi.node(a0) as RigidBody3D
			if rb == null:
				return lua.bad("rdb.damping(prop, linear, [angular])")
			rb.linear_damp = clampf(ModApi._num(ModApi._arg(args, 1), rb.linear_damp), 0.0, 100.0)
			rb.angular_damp = clampf(ModApi._num(ModApi._arg(args, 2), rb.angular_damp), 0.0, 100.0)
			return true
		"color":
			return _color(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"scale":
			return _scale(lua, ModApi.node(a0), ModApi._arg(args, 1))
		"reset":
			return reset(lua, ModApi.node(a0))
		"reset_world":
			return reset_world(lua)
	return ModApiMore.run(lua, name, args)


static func _rows_out(rows: Array) -> Array:
	var out =  []
	for r: Dictionary in rows:
		var o =  {"type": r.type, "at": r.at, "rot": {"pitch": (r.rot as Vector3).x, "yaw": (r.rot as Vector3).y, "roll": (r.rot as Vector3).z}}
		match str(r.type):
			"ball":
				o.radius = r.ball
			"drum", "capsule":
				o.height = (r[r.type] as Vector2).x
				o.radius = (r[r.type] as Vector2).y
			_:
				o.size = r.box
		out.append(o)
	return out


static func quat_of(v: Variant) -> Variant:
	if v is Quaternion:
		return v
	if v is Vector3:
		return Basis.from_euler((v as Vector3) * (PI / 180.0)).get_rotation_quaternion()
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("w"):
			var q =  Quaternion(ModApi._num(d.get("x"), 0.0), ModApi._num(d.get("y"), 0.0), ModApi._num(d.get("z"), 0.0), ModApi._num(d.get("w"), 1.0))
			return q.normalized() if q.length_squared() > 1e-09 else Quaternion.IDENTITY
		if d.has("pitch") or d.has("yaw") or d.has("roll"):
			return Basis.from_euler(Vector3(ModApi._num(d.get("pitch"), 0.0), ModApi._num(d.get("yaw"), 0.0), 
				ModApi._num(d.get("roll"), 0.0)) * (PI / 180.0)).get_rotation_quaternion()
	if v is float or v is int:
		return Quaternion(Vector3.UP, deg_to_rad(float(v)))
	return null


static func yaw_of(v: Variant) -> Variant:
	var q: Variant = quat_of(v)
	return rad_to_deg(Basis(q as Quaternion).get_euler().y) if q != null else null


static func rot_table(q: Quaternion) -> Dictionary:
	var e =  Basis(q).get_euler() * (180.0 / PI)
	return {"pitch": e.x, "yaw": e.y, "roll": e.z, "quat": {"x": q.x, "y": q.y, "z": q.z, "w": q.w}}


static func _rotate(lua: ModLua, n: Node, rot: Variant) -> Variant:
	var q: Variant = quat_of(rot)
	if n == null or q == null:
		return lua.bad("rdb.rotate(id, {pitch, yaw, roll} | {x, y, z, w} | yaw)")
	if n is RigidBody3D:
		var rb =  n as RigidBody3D
		rb.global_basis = Basis(q as Quaternion).scaled(rb.global_basis.get_scale())
		if not rb.freeze:
			rb.sleeping = false
		return true
	var e =  Basis(q as Quaternion).get_euler()
	if n is Player:
		var p =  n as Player
		p.yaw = e.y
		p.pitch = clampf(e.x, - Player.PITCH_LIMIT, Player.PITCH_LIMIT)
		if Net.is_host() and p.peer != 1:
			NetPlayers.settle(p)
		return true
	if n is TrainingDummy:
		var td =  n as TrainingDummy
		var rd =  td.ragdoll
		if rd.is_any_dynamic():
			var pivot =  ModCam.center_of(td)
			var turn =  Basis(Vector3.UP, e.y - td.rotation.y)
			for part in rd.bodies:
				var b: DollPart = rd.bodies[part]
				b.global_transform = Transform3D(turn * b.global_basis, pivot + turn * (b.global_position - pivot))
		td.rotation.y = e.y
		return true
	return false


static func frame_of(n: Node3D) -> Transform3D:
	if n is Player:
		return Transform3D(Basis(Vector3.UP, (n as Player).yaw), Bodies.feet(n))
	if n is TrainingDummy:
		return Transform3D(Basis(Vector3.UP, n.global_rotation.y), Bodies.feet(n))
	return n.global_transform.orthonormalized()


static func _place(lua: ModLua, n: Node, parent_v: Variant, o: Variant) -> Variant:
	var rb =  n as RigidBody3D
	var opts: Dictionary = o if o is Dictionary else {}
	var parent =  ModApi.node(parent_v) as Node3D
	if rb == null or (parent_v != null and parent == null):
		return lua.bad("rdb.place(prop, parent | nil, {at = vec3, rot = {pitch, yaw, roll}, pivot = vec3})")
	var q: Variant = quat_of(opts.get("rot")) if opts.has("rot") else Quaternion.IDENTITY
	var at: Variant = ModApi.vec(opts.get("at"))
	var pivot: Variant = ModApi.vec(opts.get("pivot"))
	var r =  Basis(q as Quaternion if q != null else Quaternion.IDENTITY)
	var local =  Transform3D(r, (at as Vector3 if at != null else Vector3.ZERO) - r * (pivot as Vector3 if pivot != null else Vector3.ZERO))
	var world =  (frame_of(parent) * local) if parent != null else local
	rb.global_transform = Transform3D(world.basis.orthonormalized().scaled(rb.global_basis.get_scale()), world.origin)
	if not rb.freeze:
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.sleeping = false
	return true


static func _rotation(n: Node) -> Variant:
	if n == null:
		return null
	if n is Player:
		var p =  n as Player
		return rot_table(Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0)).get_rotation_quaternion())
	return rot_table((n as Node3D).global_basis.get_rotation_quaternion())


static func _transform(n: Node) -> Variant:
	var n3 =  n as Node3D
	if n3 == null:
		return null
	var b =  n3.global_basis.orthonormalized()
	if n is Player:
		b = Basis.from_euler(Vector3((n as Player).pitch, (n as Player).yaw, 0.0))
	return {"pos": ModApi._pos(n), "origin": n3.global_position, "rot": _rotation(n), "forward": - b.z, "up": b.y, "right": b.x, 
		"scale": n3.global_basis.get_scale().x}


static func _look_at(lua: ModLua, n: Node, target: Variant, up: Variant) -> Variant:
	if n == null or target == null:
		return lua.bad("rdb.look_at(id, pos, [up])")
	var from =  (n as Node3D).global_position if not (n is Player) else Bodies.eye(n as Node3D)
	var d: Vector3 = (target as Vector3) - from
	if d.length() < 0.0001:
		return false
	var u: Vector3 = (up as Vector3).normalized() if up != null and (up as Vector3).length() > 0.01 else Vector3.UP
	if absf(d.normalized().dot(u)) > 0.999:
		u = Vector3.FORWARD if absf(u.y) > 0.9 else Vector3.UP
	return _rotate(lua, n, Basis.looking_at(d, u).get_rotation_quaternion())


static func _angular(lua: ModLua, n: Node, v: Variant) -> Variant:
	var rb =  n as RigidBody3D
	if rb == null:
		var rd =  Bodies.ragdoll_of(n) if n != null else null
		if rd != null and rd.bodies.has("pelvis"):
			return (rd.bodies["pelvis"] as DollPart).angular_velocity
		return lua.bad("rdb.angular(prop, [vec])") if v != null else null
	if v == null:
		return rb.angular_velocity
	var w: Variant = ModApi.vec(v)
	if w == null:
		return lua.bad("rdb.angular(prop, vec)")
	if rb.freeze:
		return false
	rb.sleeping = false
	rb.angular_velocity = (w as Vector3).limit_length(200.0)
	return true


static func _shape_list(v: Variant) -> Variant:
	if not v is Array and not v is Dictionary:
		return null
	var src: Array = (v as Dictionary).values() if v is Dictionary else v
	var out =  []
	for sh: Variant in src:
		if not sh is Dictionary:
			return null
		var d: Dictionary = sh
		var row =  {}
		if d.has("radius") and str(d.get("type", "ball")) == "ball":
			row.ball = clampf(ModApi._num(d.radius, 0.1), 0.005, 50.0)
		elif d.has("ball"):
			row.ball = clampf(ModApi._num(d.ball, 0.1), 0.005, 50.0)
		elif str(d.get("type", "")) == "drum" or str(d.get("type", "")) == "capsule" or d.has("drum") or d.has("capsule"):
			var key =  "capsule" if str(d.get("type", "")) == "capsule" or d.has("capsule") else "drum"
			var hr: Variant = d.get(key)
			var h =  ModApi._num(d.get("height"), 0.5)
			var r =  ModApi._num(d.get("radius"), 0.25)
			if hr is Array and (hr as Array).size() == 2:
				h = ModApi._num(hr[0], h)
				r = ModApi._num(hr[1], r)
			row[key] = Vector2(clampf(h, 0.01, 100.0), clampf(r, 0.005, 50.0))
		else:
			var size: Variant = ModApi.vec(d.get("size", d.get("box")))
			if size == null:
				return null
			row.box = (size as Vector3).clamp(Vector3.ONE * 0.005, Vector3.ONE * 100.0)
		var at: Variant = ModApi.vec(d.get("at"))
		if at != null:
			row.at = at
		var q: Variant = quat_of(d.get("rot")) if d.has("rot") else null
		if q != null:
			row.rot = Basis(q as Quaternion).get_euler() * (180.0 / PI)
		out.append(row)
	if out.is_empty() or out.size() > ModLooks.SHAPES_MAX:
		return null
	return out


static func _set_shapes(lua: ModLua, n: Node, v: Variant) -> Variant:
	var rb =  n as RigidBody3D
	var list: Variant = _shape_list(v)
	if rb == null or not (rb is MapProp) or list == null:
		return lua.bad("rdb.set_shapes(prop, {{size = vec3 | radius = r | type = \"drum\", height, radius, at = vec3, rot}, ...})")
	var args =  ModLooks.ref(rb) + [list]
	ModNet.send(ModNet.Op.SHAPES, args)
	if Net.dedicated:
		ModLooks.shapes(args)
	ModLooks.keep("shp%d" % rb.get_instance_id(), ModNet.Op.SHAPES, args)
	rb.sleeping = false
	return true


static func _layer(lua: ModLua, n: Node, layer: Variant, mask: Variant) -> Variant:
	var co =  n as CollisionObject3D
	if co == null or not (n is RigidBody3D):
		return lua.bad("rdb.layer(prop, layer_bits, [mask_bits])")
	if layer == null:
		return {"layer": co.collision_layer, "mask": co.collision_mask}
	co.collision_layer = clampi(int(ModApi._num(layer, 1.0)), 0, 4294967295)
	if mask != null:
		co.collision_mask = clampi(int(ModApi._num(mask, 1.0)), 0, 4294967295)
	(co as RigidBody3D).sleeping = false
	return true


static func _bodies_of(n: Node) -> Array:
	if n is RigidBody3D:
		return [n]
	var out =  []
	if n is CharacterBody3D:
		out.append(n)
	var rd =  Bodies.ragdoll_of(n) if n != null else null
	if rd != null:
		out.append_array(rd.bodies.values())
	return out


static func _nocollide(lua: ModLua, a: Node, b: Node, on: bool) -> Variant:
	if a == null or b == null or a == b:
		return lua.bad("rdb.nocollide(a, b, [on])")
	for x: PhysicsBody3D in _bodies_of(a):
		for y: PhysicsBody3D in _bodies_of(b):
			if on:
				x.add_collision_exception_with(y)
			else:
				x.remove_collision_exception_with(y)
	for pair: Array in [[a, b], [b, a]]:
		var list: Array = (pair[0] as Node).get_meta(NOCOLLIDE, [])
		var bid =  (pair[1] as Node).get_instance_id()
		if on and not list.has(bid):
			list.append(bid)
		elif not on:
			list.erase(bid)
		(pair[0] as Node).set_meta(NOCOLLIDE, list)
	for x: Variant in _bodies_of(a) + _bodies_of(b):
		if x is RigidBody3D and not (x as RigidBody3D).freeze:
			(x as RigidBody3D).sleeping = false
	return true


static func ghost_local(n: Node, on: bool) -> void :
	if n == null:
		return
	var targets: Array = [n] if n is RigidBody3D else (Bodies.ragdoll_of(n).bodies.values() if Bodies.ragdoll_of(n) != null else [])
	for t: Variant in targets:
		var co =  t as CollisionObject3D
		if on:
			if not co.has_meta(GHOST):
				co.set_meta(GHOST, [co.collision_layer, co.collision_mask])
			co.collision_layer = 0
			co.collision_mask = 0
		elif co.has_meta(GHOST):
			var was: Array = co.get_meta(GHOST)
			co.collision_layer = int(was[0])
			co.collision_mask = int(was[1])
			co.remove_meta(GHOST)
		if co is RigidBody3D and not (co as RigidBody3D).freeze:
			(co as RigidBody3D).sleeping = false
	if on:
		n.set_meta(GHOST, true)
	else:
		n.remove_meta(GHOST)


static func _ghost(lua: ModLua, n: Node, on: bool) -> Variant:
	if n == null or n is Player:
		return lua.bad("rdb.ghost(prop | doll | npc, [on])")
	ghost_local(n, on)
	var args =  ModLooks.ref(n) + [on]
	ModNet.send(ModNet.Op.GHOST, args)
	if on:
		ModLooks.keep("gho%d" % n.get_instance_id(), ModNet.Op.GHOST, args)
	else:
		ModLooks.forget("gho%d" % n.get_instance_id())
	return true


static func _ids_of(hits: Array, world: bool) -> Array:
	var out =  []
	var seen =  {}
	for h: Dictionary in hits:
		var c: Object = h.get("collider")
		var id: Variant = ModWorld.owner_id(c)
		if id == null:
			if world and not seen.has("world"):
				seen.world = true
				out.append("world")
			continue
		if not seen.has(id):
			seen[id] = true
			out.append(id)
	return out


static func _query_shape(size: Variant) -> Shape3D:
	if size is float or size is int:
		var sp =  SphereShape3D.new()
		sp.radius = clampf(float(size), 0.01, 100.0)
		return sp
	var v: Variant = ModApi.vec(size)
	if v == null:
		return null
	var b =  BoxShape3D.new()
	b.size = (v as Vector3).clamp(Vector3.ONE * 0.01, Vector3.ONE * 200.0)
	return b


static func _skip_of(v: Variant) -> Array[RID]:
	var skip: Array[RID] = []
	var list: Array = v if v is Array else [v]
	for x: Variant in list:
		var n =  ModApi.node(x)
		if n is Player or n is TrainingDummy:
			skip.append_array(Bodies.rids(n))
		elif n is CollisionObject3D:
			skip.append((n as CollisionObject3D).get_rid())
	return skip


static func _overlap(lua: ModLua, args: Array) -> Variant:
	var at: Variant = ModApi.vec(ModApi._arg(args, 0))
	var shape =  _query_shape(ModApi._arg(args, 1, 1.0))
	if at == null or shape == null:
		return lua.bad("rdb.overlap(pos, radius | size, [{rot, ignore, world}])")
	var space =  ModApi._space()
	if space == null:
		return []
	var o: Dictionary = ModApi._arg(args, 2, {}) if ModApi._arg(args, 2, {}) is Dictionary else {}
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	var rot: Variant = quat_of(o.get("rot")) if o.has("rot") else null
	q.transform = Transform3D(Basis(rot as Quaternion) if rot != null else Basis.IDENTITY, at)
	q.collision_mask = 4294967295
	q.exclude = _skip_of(o.get("ignore"))
	return _ids_of(space.intersect_shape(q, OVERLAP_MAX * 4), bool(o.get("world", false)))


static func _shapecast(lua: ModLua, args: Array) -> Variant:
	var from: Variant = ModApi.vec(ModApi._arg(args, 0))
	var to: Variant = ModApi.vec(ModApi._arg(args, 1))
	var shape =  _query_shape(ModApi._arg(args, 2, 0.25))
	if from == null or to == null or shape == null:
		return lua.bad("rdb.shapecast(from, to, radius | size, [ignore])")
	var space =  ModApi._space()
	if space == null:
		return null
	var motion: Vector3 = ((to as Vector3) - (from as Vector3)).limit_length(ModApi.RAY_MAX)
	var q =  PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, from)
	q.motion = motion
	q.collision_mask = 4294967295
	q.exclude = _skip_of(ModApi._arg(args, 3))
	var r =  space.cast_motion(q)
	if r.size() < 2 or float(r[1]) >= 1.0:
		return null
	var k =  float(r[1])
	q.transform = Transform3D(Basis.IDENTITY, (from as Vector3) + motion * k)
	q.motion = Vector3.ZERO
	var info =  space.get_rest_info(q)
	var out =  {"fraction": float(r[0]), "center": (from as Vector3) + motion * float(r[0])}
	if not info.is_empty():
		out.pos = info.point
		out.normal = info.normal
		var c =  instance_from_id(int(info.collider_id)) if info.has("collider_id") else null
		out.body = ModWorld.owner_id(c)
		if c is DollPart:
			out.part = (c as DollPart).part_name
	else:
		out.pos = out.center
		out.normal = - motion.normalized()
	return out


static func world_aabb(n: Node) -> AABB:
	var box =  AABB()
	var first =  true
	for b: Variant in _bodies_of(n):
		for c in (b as Node).get_children():
			var cs =  c as CollisionShape3D
			if cs == null or cs.shape == null or cs.disabled:
				continue
			var bb =  cs.global_transform * cs.shape.get_debug_mesh().get_aabb()
			box = bb if first else box.merge(bb)
			first = false
	if first and n is Node3D:
		box = AABB((n as Node3D).global_position, Vector3.ZERO)
	return box


static func _bounds(n: Node) -> Variant:
	if n == null:
		return null
	var b =  world_aabb(n)
	return {"min": b.position, "max": b.end, "center": b.get_center(), "size": b.size}


static func _material(lua: ModLua, n: Node, v: Variant) -> Variant:
	var rb =  n as RigidBody3D
	if rb == null or not v is Dictionary:
		return lua.bad("rdb.material(prop, {friction, bounce})")
	var d: Dictionary = v
	var m =  PhysicsMaterial.new()
	var old =  rb.physics_material_override
	m.friction = clampf(ModApi._num(d.get("friction"), old.friction if old != null else 1.0), 0.0, 4.0)
	m.bounce = clampf(ModApi._num(d.get("bounce"), old.bounce if old != null else 0.0), 0.0, 1.0)
	rb.physics_material_override = m
	return true


static func set_mass(lua: ModLua, n: Node, kg: Variant) -> Variant:
	var rb =  n as RigidBody3D
	if rb == null or not (kg is float or kg is int):
		return lua.bad("rdb.mass(prop, kg)")
	if not rb.has_meta(BASE_MASS):
		rb.set_meta(BASE_MASS, rb.mass)
	rb.mass = clampf(float(kg), 0.05, 20000.0)
	return true


static func _color(lua: ModLua, n: Node, c: Variant) -> Variant:
	if not (n is RigidBody3D):
		return lua.bad("rdb.color(prop, \"#rrggbb\" | nil)")
	var col: Variant = ModFX.color(c) if c != null else Color.WHITE
	if col == null:
		return lua.bad("rdb.color(prop, \"#rrggbb\" | nil)")
	var args =  ModLooks.ref(n) + [col]
	ModNet.send(ModNet.Op.TINT, args)
	if col == Color.WHITE:
		ModLooks.forget("tin%d" % n.get_instance_id())
	else:
		ModLooks.keep("tin%d" % n.get_instance_id(), ModNet.Op.TINT, args)
	return true


static func _scale(lua: ModLua, n: Node, k: Variant) -> Variant:
	var rb =  n as RigidBody3D
	if rb == null or not (k is float or k is int):
		return lua.bad("rdb.scale(prop, k)")
	var s =  clampf(float(k), 0.05, 20.0)
	var args =  ModLooks.ref(rb) + [s]
	ModLooks.rescale(args)
	ModNet.send(ModNet.Op.SCALE, args)
	if is_equal_approx(s, 1.0):
		ModLooks.forget("scl%d" % rb.get_instance_id())
	else:
		ModLooks.keep("scl%d" % rb.get_instance_id(), ModNet.Op.SCALE, args)
	rb.sleeping = rb.freeze
	return true


static func reset(lua: ModLua, n: Node) -> Variant:
	if n == null:
		return lua.bad("rdb.reset(id)")
	var iid =  n.get_instance_id()
	for key: String in ["tin%d", "scl%d", "shp%d", "gho%d", "anm%d"]:
		ModLooks.forget(key % iid)
	if n.has_meta(GHOST):
		_ghost(lua, n, false)
	for other: int in (n.get_meta(NOCOLLIDE, []) as Array).duplicate():
		var o =  ModApi.node(other)
		if o != null:
			_nocollide(lua, n, o, false)
	n.remove_meta(NOCOLLIDE)
	var att =  []
	for key: String in ModLooks.rows:
		var row: Array = ModLooks.rows[key]
		if int(row[0]) == ModNet.Op.ATTACH and int((row[1] as Array)[2]) == iid:
			att.append((row[1] as Array)[0])
	for id: Variant in att:
		ModNet.send(ModNet.Op.DETACH, [id])
		ModLooks.forget("att%d" % int(id))
	ModLooks.reset_body(n)
	ModBodyAnim.reset_body(n)
	var ref =  ModLooks.ref(n)
	if n is RigidBody3D:
		var rb =  n as RigidBody3D
		ModNet.send(ModNet.Op.TINT, ref + [Color.WHITE])
		ModNet.send(ModNet.Op.SCALE, ref + [1.0])
		ModLooks.rescale(ref + [1.0])
		rb.gravity_scale = 1.0
		rb.physics_material_override = null
		rb.linear_damp = 0.0
		rb.angular_damp = 0.0
		if rb.has_meta(BASE_MASS):
			rb.mass = float(rb.get_meta(BASE_MASS))
			rb.remove_meta(BASE_MASS)
		if rb is MapProp:
			var prop =  rb as MapProp
			var k: Dictionary = MapProp.KINDS.get(prop.kind, {})
			rb.mass = float(k.get("mass", rb.mass))
			ModNet.send(ModNet.Op.SHAPES, ref + [default_shapes(prop.kind)])
			ModLooks.set_shapes(prop, default_shapes(prop.kind))
			prop.hp = prop.max_hp
		if rb.freeze:
			ModApiExt._freeze(lua, rb, false)
		rb.sleeping = false
		return true
	var rd =  Bodies.ragdoll_of(n)
	if rd != null:
		for part in rd.bodies:
			(rd.bodies[part] as DollPart).gravity_scale = 1.0
			rd.nail(part, false)
		ModApiBody.muscle_reset(rd)
	if n is TrainingDummy:
		var td =  n as TrainingDummy
		if td.mod_anim != "":
			td.play_mod_anim("", 1.0, false)
			ModNet.send(ModNet.Op.ANIM, ref + ["", 1.0, false])
		var b =  td.bleeding
		if b != null:
			b.immortal = false
		var was_down =  td.is_down()
		var at =  td.global_transform
		td.clear_body_marks()
		NetHistory.body_reset(td)
		if was_down or (b != null and b.dead):
			var feet =  Bodies.feet(td)
			td.controller.stand_at(Transform3D(Basis(Vector3.UP, at.basis.get_euler().y), feet))
		return true
	if n is Player:
		var p =  n as Player
		p.mod_god = false
		if not p.mod_feel.is_empty():
			ModWeaponFeel.set_feel(p, {})
		ModApiExt.reset_move(p)
		ModNet.send(ModNet.Op.FOV, [0.0, 0.0], p)
		ModNet.send(ModNet.Op.CAM, ["release", {"time": 0.0}], p)
		ModNet.send(ModNet.Op.CAM, ["first", {"time": 0.0}], p)
		ModNet.send(ModNet.Op.SCREEN, [{"time": 0.0}], p)
		if p.dance.active():
			ModApiBody.dance(p, -1)
		p.revive(Bodies.feet(p), p.yaw)
		if Net.is_host():
			NetPlayers.settle(p)
		return true
	return false


static func default_shapes(kind: String) -> Array:
	var k: Dictionary = MapProp.KINDS.get(kind, {})
	if k.has("shapes"):
		var list =  (k.shapes as Array).duplicate(true)
		for i in list.size():
			if (list[i] as Dictionary).has("hull"):
				var ab =  AABB()
				var pts =  PackedVector3Array(list[i].hull as Array)
				for n in pts.size():
					ab = AABB(pts[n], Vector3.ZERO) if n == 0 else ab.expand(pts[n])
				list[i] = {"box": ab.size, "at": ab.get_center()}
		return list
	if k.has("parts"):
		var out =  []
		for part: Array in k.parts:
			out.append({"box": part[1], "at": part[0]})
		return out
	var at: Vector3 = k.get("offset", Vector3.ZERO)
	if k.has("box"):
		return [{"box": k.box, "at": at}]
	if k.has("ball"):
		return [{"ball": k.ball, "at": at}]
	if k.has("drum"):
		return [{"drum": k.drum, "at": at}]
	return []


static func reset_world(lua: ModLua) -> Variant:
	if not ModScripts.live():
		return false
	var removed =  0
	for n in ModScripts.world.get_tree().get_nodes_in_group(ModWorld.SPAWNED):
		if n.is_queued_for_deletion():
			continue
		ModApi._remove(lua, n, false)
		removed += 1
	for p in ModApi.players():
		reset(lua, p)
	for n in ModScripts.world.get_tree().get_nodes_in_group(ModApi.DOLLS):
		if not n.is_queued_for_deletion():
			reset(lua, n)
	for n in ModScripts.world.get_tree().get_nodes_in_group(ModWorld.PROPS):
		if not n.is_queued_for_deletion() and (n.has_meta(GHOST) or n.has_meta(BASE_MASS) or ModLooks.rows.has("tin%d" % n.get_instance_id())
				or ModLooks.rows.has("scl%d" % n.get_instance_id()) or ModLooks.rows.has("shp%d" % n.get_instance_id())):
			reset(lua, n)
	for key: String in ModLooks.rows.keys():
		var op =  int(ModLooks.rows[key][0])
		var args: Array = ModLooks.rows[key][1]
		match op:
			ModNet.Op.ATTACH:
				ModNet.send(ModNet.Op.DETACH, [args[0]])
			ModNet.Op.TEXT3D:
				ModNet.send(ModNet.Op.TEXT3D, [args[0], args[1], ""] + args.slice(3))
			ModNet.Op.LIGHT:
				ModNet.send(ModNet.Op.LIGHT, [args[0], args[1], ""] + args.slice(3))
			ModNet.Op.FFX:
				ModNet.send(ModNet.Op.FFX, [args[0], args[1], ""] + args.slice(3))
	ModLooks.rows.clear()
	for id: int in ModWorld.joints.keys():
		ModWorld._drop_joint(id)
	ModNet.env.clear()
	ModNet.send(ModNet.Op.ENV_RESET, [])
	if Net.dedicated:
		ModWorld.restore_env()
	ModNet.send(ModNet.Op.FOV, [0.0, 0.0])
	ModApiExt.restore_time()
	if ModCam.slow_on:
		ModCam.slow_on = false
	return removed


static func _frame(n: Node3D, part: Variant) -> Transform3D:
	if part is String and str(part) != "":
		var pf: Variant = ModLooks.pin_frame(n, str(part))
		if pf is Transform3D:
			return pf
	return frame_of(n)
