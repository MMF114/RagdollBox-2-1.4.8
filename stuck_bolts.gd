class_name StuckBolts
extends RefCounted

enum Op{STICK, LOOSE}
enum On{WORLD, PART, NODE}

const MATS =  ["flesh", "armor", "wood", "soil", "plaster", "target", "metal", "hard"]
const MAX =  64
const WORLD_LIFE =  240.0
const GROUP =  &"stuck_bolts"
const LOOSE_MASS =  0.026
const LOOSE_BOX =  Vector3(0.009, 0.009, 0.42)
const STICK_SOUND =  {"wood": "bolt_wood", "target": "bolt_wood", "plaster": "bolt_soil", "soil": "bolt_soil", 
	"armor": "bolt_soil"}
const STICK_DB =  {"wood": -1.0, "target": -2.0, "plaster": -3.0, "soil": -2.0, "armor": -5.0}
const BOUNCE_SOUND =  {"metal": "melee_hit_metal", "hard": "melee_hit_concrete", "armor": "melee_hit_metal", 
	"wood": "melee_hit_wood", "plaster": "melee_hit_concrete", "soil": "bolt_soil", "target": "melee_hit_wood", 
	"flesh": "melee_hit_flesh"}
const LOOSE_HIT =  "bolt_clatter"
const BLOOD_SHADER =  preload("res://resources/fx/shaders/blade_blood.gdshader")
const BLOOD_OUT =  0.07
const BLOOD_DRY =  40.0
const WOUND_SHADER =  preload("res://resources/fx/shaders/bolt_wound.gdshader")
const COLLAR =  0.12
const COLLAR_EXIT =  0.08
const COLLAR_LIFT =  0.0025
const SOAK_TIME =  12.0

static var _rows: Array = []
static var _wound_mesh: QuadMesh


static func setup() -> void :
	_rows.clear()
	if Net.is_client():
		Net.on(Net.Msg.BOLT, _on_msg)


static func stick_body(part: DollPart, tip: Vector3, dir: Vector3, roll: float, by_ent: int, mat: String) -> void :
	var vis =  _on_part(part, tip, dir, roll, mat)
	if vis == null:
		return
	_sound_stick(vis.global_position + dir * CrossbowBolt.LENGTH, mat)
	if not Net.is_host():
		_track(vis, INF, PackedByteArray())
		return
	var ent =  Net.entity_of(part)
	var idx =  part.ragdoll.bodies.keys().find(part.part_name)
	if ent == 0 or idx < 0:
		_track(vis, INF, PackedByteArray())
		return
	var w =  _head(Op.STICK, On.PART, mat, by_ent, roll)
	w.u16(ent)
	w.u8(idx)
	var inv =  part.global_transform.affine_inverse()
	w.rel(inv * tip)
	NetCombat._write_dir(w, (inv.basis * dir).normalized())
	var bytes =  w.bytes()
	Net.send_all(bytes, true)
	_track(vis, INF, bytes)


static func stick_at(node: Node3D, tip: Vector3, dir: Vector3, roll: float, by_ent: int, mat: String) -> void :
	var holder =  node if node is PhysicsBody3D and not (node is StaticBody3D) else null
	var vis =  _on_node(holder, tip, dir, roll)
	_sound_stick(tip, mat)
	var ent =  Net.entity_of(holder) if holder != null else 0
	if not Net.is_host():
		_track(vis, INF if holder != null else WORLD_LIFE, PackedByteArray())
		return
	var w: NetWriter
	if ent != 0:
		w = _head(Op.STICK, On.NODE, mat, by_ent, roll)
		w.u16(ent)
		var inv =  holder.global_transform.affine_inverse()
		w.rel(inv * tip)
		NetCombat._write_dir(w, (inv.basis * dir).normalized())
	else:
		w = _head(Op.STICK, On.WORLD, mat, by_ent, roll)
		w.pos(tip)
		NetCombat._write_dir(w, dir)
	var bytes =  w.bytes()
	Net.send_all(bytes, true)
	_track(vis, INF if holder != null else WORLD_LIFE, bytes)


static func bounce(pos: Vector3, n: Vector3, v: Vector3, mat: String, by_ent: int) -> void :
	var vn =  n * v.dot(n)
	var vt =  v - vn
	var out =  - vn * float(CrossbowBolt.BOUNCE.get(mat, 0.2)) + vt * (1.0 - CrossbowBolt.FRICTION)
	var at =  pos + n * 0.012
	_loose(at, out, mat)
	if Net.is_host():
		var w =  _head(Op.LOOSE, 0, mat, by_ent, 0.0)
		w.pos(at)
		w.f32(out.x)
		w.f32(out.y)
		w.f32(out.z)
		Net.send_all(w.bytes(), true)


static func _head(op: int, on: int, mat: String, by_ent: int, roll: float) -> NetWriter:
	var w =  NetWriter.new(Net.Msg.BOLT)
	w.u8(op | (on << 2) | (maxi(MATS.find(mat), 0) << 4))
	w.u16(by_ent)
	w.u8(int(fposmod(roll, TAU) / TAU * 255.0) & 255)
	return w


static func _on_msg(_from: int, r: NetReader) -> void :
	var head =  r.u8()
	var op =  head & 3
	var on =  (head >> 2) & 3
	var mat: String = MATS[clampi(head >> 4, 0, MATS.size() - 1)]
	var by_ent =  r.u16()
	var roll =  float(r.u8()) / 255.0 * TAU
	if op == Op.LOOSE:
		var at =  r.pos()
		var vel =  Vector3(r.f32(), r.f32(), r.f32())
		if not r.ok:
			return
		CrossbowBolt.settle(by_ent, at)
		_loose(at, vel, mat)
		return
	match on:
		On.WORLD:
			var tip =  r.pos()
			var dir =  NetCombat._read_dir(r)
			if not r.ok:
				return
			CrossbowBolt.settle(by_ent, tip)
			var vis =  _on_node(null, tip, dir, roll)
			_sound_stick(tip, mat)
			_track(vis, WORLD_LIFE, PackedByteArray())
		On.NODE:
			var e: NetEntity = Net.entities.get(r.u16())
			var local =  r.rel()
			var ldir =  NetCombat._read_dir(r)
			if not r.ok or e == null or not e.alive() or not (e.node is Node3D):
				return
			var holder =  e.node as Node3D
			var tip =  holder.global_transform * local
			CrossbowBolt.settle(by_ent, tip)
			var vis =  _on_node(holder, tip, (holder.global_basis * ldir).normalized(), roll)
			_sound_stick(tip, mat)
			_track(vis, INF, PackedByteArray())
		On.PART:
			var e: NetEntity = Net.entities.get(r.u16())
			var idx =  r.u8()
			var local =  r.rel()
			var ldir =  NetCombat._read_dir(r)
			if not r.ok or e == null or not e.alive():
				return
			var rd =  e.ragdoll_of()
			if rd == null:
				return
			var parts: Array = rd.bodies.keys()
			if idx >= parts.size():
				return
			var part: DollPart = rd.bodies[parts[idx]]
			var tip =  part.global_transform * local
			CrossbowBolt.settle(by_ent, tip)
			var dir =  (part.global_basis.orthonormalized() * ldir).normalized()
			var vis =  _on_part(part, tip, dir, roll, mat)
			if vis != null:
				_sound_stick(tip, mat)
				_track(vis, INF, PackedByteArray())


static func _on_part(part: DollPart, tip: Vector3, dir: Vector3, roll: float, mat =  "") -> MeshInstance3D:
	if part == null or part.ragdoll == null:
		return null
	var d =  dir.normalized()
	var world =  Transform3D(CrossbowBolt.aim(d, roll), tip - d * CrossbowBolt.LENGTH)
	var vis =  _visual()
	var av: PlayerAvatar = part.ragdoll.avatar
	var mi =  av.part(part.part_name) if av != null else null
	if mi != null:
		var drawn =  DollWounds.drawn_from_body(part) * world
		mi.add_child(vis)
		vis.transform = mi.global_transform.affine_inverse() * drawn
		vis.set_meta("avatar", av)
		av.gear_added(vis)
	else:
		part.add_child(vis)
		vis.global_transform = world
	if mat == "flesh" and GameSettings.blood_on:
		_bloody(vis, part, tip, d)
	return vis


static func _bloody(vis: MeshInstance3D, part: DollPart, tip: Vector3, d: Vector3) -> void :
	var span =  _through(part, tip - d * CrossbowBolt.LENGTH, d)
	if span.x >= CrossbowBolt.LENGTH:
		return
	var tip_l =  Vector3(0.0, 0.0, - CrossbowBolt.LENGTH)
	var wound =  - span.x
	var m =  ShaderMaterial.new()
	m.shader = BLOOD_SHADER
	m.set_shader_parameter("tip", tip_l)
	m.set_shader_parameter("guard", Vector3(0.0, 0.0, minf(wound + BLOOD_OUT, 0.0)))
	m.set_shader_parameter("edge", tip_l + Vector3(0.012, 0.0, 0.0))
	m.set_shader_parameter("amount", 1.0)
	m.set_shader_parameter("dry", 0.0)
	m.set_shader_parameter("seed", randf() * 100.0)
	vis.material_overlay = m
	var tw =  vis.create_tween()
	tw.tween_property(m, "shader_parameter/dry", 1.0, BLOOD_DRY)
	var tail =  tip - d * CrossbowBolt.LENGTH
	_collar(vis, part, tail + d * span.x, false)
	if span.y < CrossbowBolt.LENGTH - 0.02:
		_collar(vis, part, tail + d * span.y, true)


static func _collar(vis: MeshInstance3D, part: DollPart, at: Vector3, exit: bool) -> void :
	var owners =  part.get_shape_owners()
	var box =  part.shape_owner_get_shape(owners[0], 0) as BoxShape3D if not owners.is_empty() else null
	if box == null:
		return
	var bx =  part.global_transform * part.shape_owner_get_transform(owners[0])
	var half =  box.size * 0.5
	var p =  bx.affine_inverse() * at
	var axis =  0
	for i in 3:
		if absf(p[i]) / half[i] > absf(p[axis]) / half[axis]:
			axis = i
	var sn =  1.0 if p[axis] >= 0.0 else -1.0
	var u =  (axis + 1) % 3
	var v =  (axis + 2) % 3
	var size =  COLLAR_EXIT if exit else COLLAR
	var r =  size * 0.5
	p[axis] = sn * half[axis]
	var n_l =  Vector3.ZERO
	n_l[axis] = sn
	var u_l =  Vector3.ZERO
	u_l[u] = 1.0
	var bs =  bx.basis.orthonormalized()
	var z =  (bs * n_l).normalized()
	var x =  (bs * u_l).normalized()
	var y =  z.cross(x).normalized()
	var flip =  sn < 0.0
	var lo =  Vector2(( - half[u] - p[u]) / r, ( - half[v] - p[v]) / r)
	var hi =  Vector2((half[u] - p[u]) / r, (half[v] - p[v]) / r)
	if flip:
		lo.y = (p[v] - half[v]) / r
		hi.y = (p[v] + half[v]) / r
	var center =  bx * p + z * COLLAR_LIFT
	var world =  Transform3D(Basis(x * size, y * size, z), center)
	var mi =  MeshInstance3D.new()
	mi.name = "BoltWound"
	mi.mesh = _quad()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m =  ShaderMaterial.new()
	m.shader = WOUND_SHADER
	m.set_shader_parameter("seed", randf() * 100.0)
	m.set_shader_parameter("exit_side", 1.0 if exit else 0.0)
	m.set_shader_parameter("grow", 0.0)
	m.set_shader_parameter("dry", 0.0)
	m.set_shader_parameter("clip_lo", lo)
	m.set_shader_parameter("clip_hi", hi)
	var dl =  world.basis.orthonormalized().inverse() * Vector3.DOWN
	m.set_shader_parameter("down", Vector2(dl.x, - dl.y))
	mi.material_override = m
	vis.add_child(mi)
	mi.global_transform = DollWounds.drawn_from_body(part) * world
	var av: PlayerAvatar = vis.get_meta("avatar", null)
	if av != null:
		av.gear_added(mi)
		mi.tree_exiting.connect(av.gear_removed.bind(mi))
	var tw =  mi.create_tween()
	tw.tween_property(m, "shader_parameter/grow", 1.0, SOAK_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(m, "shader_parameter/dry", 1.0, BLOOD_DRY * 1.5)


static func _quad() -> QuadMesh:
	if _wound_mesh == null:
		_wound_mesh = QuadMesh.new()
		_wound_mesh.size = Vector2.ONE
	return _wound_mesh


static func _through(part: DollPart, from: Vector3, d: Vector3) -> Vector2:
	var owners =  part.get_shape_owners()
	if owners.is_empty():
		return Vector2(INF, INF)
	var box =  part.shape_owner_get_shape(owners[0], 0) as BoxShape3D
	if box == null:
		return Vector2(INF, INF)
	var inv =  (part.global_transform * part.shape_owner_get_transform(owners[0])).affine_inverse()
	var p =  inv * from
	var v =  (inv.basis * d).normalized()
	var half =  box.size * 0.5
	var t0 =  - INF
	var t1 =  INF
	for i in 3:
		if absf(v[i]) < 1e-06:
			if absf(p[i]) > half[i]:
				return Vector2(INF, INF)
			continue
		var a =  ( - half[i] - p[i]) / v[i]
		var b =  (half[i] - p[i]) / v[i]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	if t1 < maxf(t0, 0.0):
		return Vector2(INF, INF)
	return Vector2(maxf(t0, 0.0), t1)


static func _on_node(holder: Node3D, tip: Vector3, dir: Vector3, roll: float) -> MeshInstance3D:
	var d =  dir.normalized()
	var world =  Transform3D(CrossbowBolt.aim(d, roll), tip - d * CrossbowBolt.LENGTH)
	var vis =  _visual()
	if holder != null and is_instance_valid(holder):
		holder.add_child(vis)
	else:
		var tree =  Engine.get_main_loop() as SceneTree
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(vis)
	vis.global_transform = world
	return vis


static func _visual() -> MeshInstance3D:
	var vis =  CrossbowBolt.visual()
	vis.name = "StuckBolt"
	vis.set_meta("bolt", true)
	vis.add_to_group(GROUP)
	return vis


static func _loose(at: Vector3, vel: Vector3, mat: String) -> void :
	_sound_bounce(at, mat, vel.length())
	if not GroundDrops.wanted(GroundDrops.DEBRIS, true):
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var rb =  RigidBody3D.new()
	rb.name = "LooseBolt"
	rb.mass = LOOSE_MASS
	rb.continuous_cd = true
	rb.set_meta("surface", "wood")
	rb.set_meta("bolt", true)
	var shape =  CollisionShape3D.new()
	var box =  BoxShape3D.new()
	box.size = LOOSE_BOX
	shape.shape = box
	rb.add_child(shape)
	var vis =  CrossbowBolt.visual()
	vis.position = Vector3(0.0, 0.0, CrossbowBolt.LENGTH * 0.5)
	rb.add_child(vis)
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(rb)
	var d =  vel.normalized() if vel.length_squared() > 0.0001 else Vector3.FORWARD
	rb.global_transform = Transform3D(CrossbowBolt.aim(d, randf() * TAU), at)
	rb.linear_velocity = vel
	rb.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()\
	* CrossbowBolt.LOOSE_SPIN * clampf(vel.length() / 30.0, 0.2, 1.0)
	LooseBody.as_debris(rb)
	ImpactSound.attach(rb, LOOSE_HIT, 0.4, 4.0, 3)
	GroundDrops.add(GroundDrops.DEBRIS, rb, true)


static func _track(vis: Node3D, life: float, bytes: PackedByteArray) -> void :
	if vis == null:
		return
	_rows = _rows.filter( func(row: Dictionary) -> bool: return is_instance_valid(row.node))
	_rows.append({"node": vis, "born": Time.get_ticks_msec() / 1000.0, "life": life, "msg": bytes})
	while _rows.size() > MAX:
		_drop(_rows.pop_front())
	_tick_start(vis)


static func _drop(row: Dictionary) -> void :
	var vis =  row.node as Node3D
	if not is_instance_valid(vis):
		return
	var av: Variant = vis.get_meta("avatar", null)
	if av is PlayerAvatar and is_instance_valid(av):
		(av as PlayerAvatar).gear_removed(vis as MeshInstance3D)
	vis.queue_free()


static func sweep() -> void :
	var now =  Time.get_ticks_msec() / 1000.0
	var keep: Array = []
	for row in _rows:
		if not is_instance_valid(row.node):
			continue
		if now - float(row.born) > float(row.life):
			_drop(row)
			continue
		keep.append(row)
	_rows = keep


static func carry(from: Node3D, where: Callable) -> void :
	var keep: Array = []
	for row in _rows:
		var vis =  row.node as Node3D
		if is_instance_valid(vis) and vis.get_parent() == from:
			var to: Variant = where.call(vis.transform * Vector3(0.0, 0.0, - CrossbowBolt.LENGTH * 0.8))
			if to is Node3D:
				vis.reparent(to as Node3D, true)
			elif to == false:
				_drop(row)
				continue
		keep.append(row)
	_rows = keep


static func clear_avatar(av: PlayerAvatar) -> void :
	if av == null:
		return
	var keep: Array = []
	for row in _rows:
		if not is_instance_valid(row.node):
			continue
		if (row.node as Node).get_meta("avatar", null) == av:
			_drop(row)
			continue
		keep.append(row)
	_rows = keep
	for n in av.find_children("StuckBolt*", "MeshInstance3D", true, false):
		if n.is_in_group(GROUP):
			av.gear_removed(n as MeshInstance3D)
			n.queue_free()


static func clear_world() -> void :
	var keep: Array = []
	for row in _rows:
		if not is_instance_valid(row.node):
			continue
		if (row.node as Node).has_meta("avatar"):
			keep.append(row)
			continue
		_drop(row)
	_rows = keep
	CrossbowBolt.clear_all()


static func count() -> int:
	var n =  0
	for row in _rows:
		if is_instance_valid(row.node):
			n += 1
	return n


static func join(peer: int) -> void :
	for row in _rows:
		var bytes: PackedByteArray = row.msg
		if bytes.is_empty() or not is_instance_valid(row.node):
			continue
		var node: Node = row.node
		Net.join_push(peer, func() -> PackedByteArray: return bytes if is_instance_valid(node) else PackedByteArray())


static func _sound_stick(at: Vector3, mat: String) -> void :
	var id: String = STICK_SOUND.get(mat, "")
	if id == "" or not Sfx.spaced("bolt_stick", 0.02):
		return
	var host =  _host()
	if host != null:
		Sfx.play_point(host, at, id, float(STICK_DB.get(mat, -2.0)), "hit", randf_range(0.94, 1.06))


static func _sound_bounce(at: Vector3, mat: String, speed: float) -> void :
	var id: String = BOUNCE_SOUND.get(mat, "")
	if id == "" or not Sfx.spaced("bolt_bounce", 0.02):
		return
	var host =  _host()
	if host != null:
		Sfx.play_point(host, at, id, lerpf(-16.0, -6.0, clampf(speed / 40.0, 0.0, 1.0)), "hit", 
			randf_range(1.15, 1.35))


static func _host() -> Node:
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.current_scene if tree.current_scene != null else tree.root


static var _ticking =  false


static func _tick_start(n: Node) -> void :
	if _ticking or not n.is_inside_tree():
		return
	_ticking = true
	var t =  n.get_tree().create_timer(5.0)
	t.timeout.connect( func() -> void :
		_ticking = false
		sweep()
		for row in _rows:
			if is_instance_valid(row.node) and float(row.life) < INF:
				_tick_start(row.node as Node)
				return )
