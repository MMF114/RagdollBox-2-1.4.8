class_name ModProjectiles
extends Node3D

const MAX =  300
const STICK_MAX =  60
const NODE =  "ModProjectiles"

var list =  {}
var _seq =  0
var _local_seq =  0
var _stuck: Array = []


class Proj extends RefCounted:
	var id =  0
	var pos =  Vector3.ZERO
	var vel =  Vector3.ZERO
	var spec =  {}
	var by: Node3D
	var weapon =  ""
	var skip: Array[RID] = []
	var age =  0.0
	var trail_t =  0.0
	var authority =  false
	var node: Node3D
	var spin =  0.0


static func of(world: Node) -> ModProjectiles:
	var root =  ModWorld.root()
	var n =  root.get_node_or_null(NODE) as ModProjectiles
	if n == null:
		n = ModProjectiles.new()
		n.name = NODE
		root.add_child(n)
	return n


static func count() -> int:
	if not ModScripts.live():
		return 0
	var n =  ModWorld.root().get_node_or_null(NODE) as ModProjectiles
	return n.list.size() if n != null else 0


static func rows() -> Array:
	var out =  []
	if not ModScripts.live():
		return out
	var n =  ModWorld.root().get_node_or_null(NODE) as ModProjectiles
	if n == null:
		return out
	for pid: int in n.list:
		var p: Proj = n.list[pid]
		if not p.authority:
			continue
		out.append({"id": p.id, "pos": p.pos, "velocity": p.vel, "weapon": p.weapon, "tag": str(p.spec.get("tag", "")), 
			"by": ModApi.id_of(p.by) if p.by != null and is_instance_valid(p.by) else null, "age": p.age})
	return out


func stop(pid: int, explode: bool) -> bool:
	var p: Proj = list.get(pid)
	if p == null or not p.authority:
		return false
	if explode:
		_impact(p, {}, p.vel.normalized() if p.vel.length() > 0.01 else Vector3.DOWN)
		return true
	if Net.is_host():
		ModNet.send(ModNet.Op.PROJ_END, [p.id, p.pos, Vector3.UP, false])
	_finish(p, Vector3.UP, false, null)
	return true


func launch(spec: Dictionary, at: Vector3, vel: Vector3, by: Node3D, weapon: String, authority: bool, pid =  -1, skip_peer =  0) -> int:
	if list.size() >= MAX:
		return 0
	var p =  Proj.new()
	if pid < 0:
		if authority:
			_seq += 1
			pid = _seq
		else:
			_local_seq -= 1
			pid = _local_seq
	p.id = pid
	p.pos = at
	p.vel = vel
	p.spec = spec
	p.by = by
	p.weapon = weapon
	p.authority = authority
	if by != null and is_instance_valid(by) and not bool(spec.get("hit_owner", false)):
		p.skip = Bodies.rids(by)
		var hands: Variant = by.get("hands")
		if hands is Player:
			p.skip.append_array((hands as Player).self_rids())
	p.node = _visual(spec)
	if p.node != null:
		add_child(p.node)
		_pose(p)
	list[pid] = p
	if authority and Net.is_host():
		var row =  [pid, at, vel, _net_spec(spec, weapon), ModNet.net_id(by) if by != null else 0, weapon]
		var bytes =  ModNet.pack(row)
		if bytes.size() <= ModNet.DATA_MAX:
			for peer: int in Net.peers:
				if peer != 1 and peer != skip_peer and bool(Net.peers[peer].ready):
					ModNet._write(peer, ModNet.Op.PROJ, bytes)
		else:
			ModNet._too_big(bytes.size())
	return pid


static func _net_spec(spec: Dictionary, weapon: String) -> Variant:
	if weapon != "" and ModArms.spec_of(weapon).get("projectile") == spec:
		return weapon
	return spec


static func remote(a: Array) -> void :
	if a.size() < 6 or not ModScripts.live():
		return
	var spec: Variant = a[3]
	if spec is String:
		spec = ModArms.spec_of(str(spec)).get("projectile", {})
	if not spec is Dictionary:
		return
	var by =  ModNet.node_of(int(a[4])) if a[4] is int else null
	of(ModScripts.world).launch(spec, a[1], a[2], by, str(a[5]), false, int(a[0]))


static func remote_end(a: Array) -> void :
	if a.size() < 4 or not ModScripts.live():
		return
	var n =  ModWorld.root().get_node_or_null(NODE) as ModProjectiles
	if n == null:
		return
	var p: Proj = n.list.get(int(a[0]))
	if p == null:
		return
	if a[1] is Vector3:
		p.pos = a[1]
	n._finish(p, a[2] if a[2] is Vector3 else Vector3.UP, bool(a[3]), null)


func _visual(spec: Dictionary) -> Node3D:
	var root =  Node3D.new()
	root.name = "Proj"
	var size =  float(spec.get("size", 1.0))
	var mod_id =  str(spec.get("mod", ""))
	var made: Node3D = null
	if spec.has("model") and mod_id != "":
		var pk =  Mods.find(mod_id)
		if pk != null:
			var f =  pk.path(str(spec.model))
			if f != "" and FileAccess.file_exists(f):
				made = ModAssets.instance(f)
				if made != null:
					ModModelAnim.prepare(made, f)
					var anims: Variant = spec.get("anim")
					if anims is Array:
						ModModelAnim.autoplay(made, anims)
	if made == null:
		var mi =  MeshInstance3D.new()
		var cap =  CapsuleMesh.new()
		cap.radius = 0.035
		cap.height = 0.32
		mi.mesh = cap
		mi.rotation_degrees.x = 90.0
		var m =  StandardMaterial3D.new()
		var col =  Color.from_string(str(spec.get("color", "#cfd3d8")), Color(0.81, 0.83, 0.85))
		m.albedo_color = col
		var glow =  float(spec.get("glow", 0.0))
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		m.metallic = 0.6
		m.roughness = 0.35
		mi.material_override = m
		made = mi
	made.scale *= size
	root.add_child(made)
	var l: Variant = spec.get("light")
	if l is Dictionary:
		var o =  OmniLight3D.new()
		o.light_color = Color.from_string(str((l as Dictionary).get("color", "#ffb060")), Color(1, 0.7, 0.4))
		o.light_energy = clampf(float((l as Dictionary).get("energy", 2.0)), 0.0, 32.0)
		o.omni_range = clampf(float((l as Dictionary).get("range", 4.0)), 0.1, 60.0)
		o.shadow_enabled = false
		root.add_child(o)
	return root


func _pose(p: Proj) -> void :
	if p.node == null:
		return
	p.node.global_position = p.pos
	var v =  p.vel
	if v.length_squared() > 0.0001:
		var up =  Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT
		p.node.global_basis = Basis.looking_at(v.normalized(), up)
		if p.spin != 0.0:
			p.node.global_basis = p.node.global_basis.rotated(v.normalized(), p.spin)


func _physics_process(dt: float) -> void :
	if list.is_empty():
		return
	var space =  get_world_3d().direct_space_state
	for pid: int in list.keys():
		var p: Proj = list.get(pid)
		if p != null:
			_step(p, dt, space)


func _step(p: Proj, dt: float, space: PhysicsDirectSpaceState3D) -> void :
	var s =  p.spec
	p.age += dt
	var life =  float(s.get("life", 6.0))
	var fuse =  float(s.get("fuse", 0.0))
	if (fuse > 0.0 and p.age >= fuse) or p.age >= life:
		if p.authority and ((fuse > 0.0 and p.age >= fuse) or bool(s.get("explode_on_end", false))):
			_impact(p, {}, p.vel.normalized() if p.vel.length() > 0.01 else Vector3.DOWN)
		else:
			_finish(p, Vector3.UP, false, null)
		return
	p.vel.y -= 9.8 * float(s.get("gravity", 0.0)) * dt
	var drag =  float(s.get("drag", 0.0))
	if drag > 0.0:
		p.vel *= maxf(0.0, 1.0 - drag * dt)
	p.spin += float(s.get("spin", 0.0)) * dt
	var to =  p.pos + p.vel * dt
	var q =  PhysicsRayQueryParameters3D.create(p.pos, to)
	q.exclude = p.skip
	q.collide_with_areas = false
	var hit =  space.intersect_ray(q)
	var radius =  float(s.get("radius", 0.0))
	if hit.is_empty() and radius > 0.0:
		var sq =  PhysicsShapeQueryParameters3D.new()
		var sphere =  SphereShape3D.new()
		sphere.radius = radius
		sq.shape = sphere
		sq.transform = Transform3D(Basis(), p.pos)
		sq.motion = to - p.pos
		sq.exclude = p.skip
		var frac =  space.cast_motion(sq)
		if frac.size() == 2 and frac[1] < 1.0:
			var at: Vector3 = p.pos + (to - p.pos) * frac[1]
			sq.transform = Transform3D(Basis(), at)
			sq.motion = Vector3.ZERO
			var info =  space.get_rest_info(sq)
			if not info.is_empty():
				hit = {"position": info.point, "normal": info.normal, "collider": instance_from_id(int(info.collider_id)), 
					"rid": info.rid}
	if hit.is_empty():
		p.pos = to
		_trail(p, dt)
		_pose(p)
		return
	var n: Vector3 = hit.normal
	var bounce =  float(s.get("bounce", 0.0))
	var col: Object = hit.collider
	var fleshy =  col is DollPart or col is Player or col is TrainingDummy
	if bounce > 0.0 and not fleshy:
		p.pos = (hit.position as Vector3) + n * 0.01
		p.vel = p.vel.bounce(n) * bounce
		if p.vel.length() < 0.3 and fuse <= 0.0:
			if p.authority:
				_impact(p, hit, n)
			else:
				_finish(p, n, false, null)
			return
		_pose(p)
		return
	p.pos = hit.position
	if p.authority:
		_impact(p, hit, p.vel.normalized())
	elif p.id < 0:
		_finish(p, n, bool(s.get("stick", false)) and not fleshy, col as Node3D)


func _trail(p: Proj, dt: float) -> void :
	var fx =  str(p.spec.get("trail", ""))
	if fx == "" or not ModFX.has(fx):
		return
	p.trail_t += dt
	var gap =  float(p.spec.get("trail_gap", 0.05))
	if p.trail_t < gap:
		return
	p.trail_t = 0.0
	var back =  - p.vel.normalized() if p.vel.length() > 0.01 else Vector3.UP
	ModFX.burst(ModScripts.world, fx, p.pos, back, float(p.spec.get("trail_scale", 1.0)), Color.WHITE)


func _impact(p: Proj, hit: Dictionary, dir: Vector3) -> void :
	var s =  p.spec
	var at =  p.pos
	var n: Vector3 = hit.get("normal", - dir) if not hit.is_empty() else - dir
	var col: Object = hit.get("collider") if not hit.is_empty() else null
	var by: Node3D = p.by if p.by != null and is_instance_valid(p.by) else null
	var fleshy =  col is DollPart or col is Player or col is TrainingDummy
	if col != null and bool(s.get("bullet", true)) and fleshy:
		var wid =  str(s.get("weapon", p.weapon))
		if not FPWeapon.STATS.has(wid):
			wid = "AK47"
		var skip =  p.skip.duplicate()
		ModApiExt.fire_bullet(at - dir * 0.35, dir, wid, float(s.get("power", 1.0)), by, skip, false, false)
	var dmg =  float(s.get("damage", 0.0))
	if col != null and dmg > 0.0:
		var b =  ModApi.bleeding_of(ModApi.node(ModApi.id_of(col)))
		if b != null and not b.dead:
			ModScripts.blame(b.ragdoll, by)
			var part =  (col as DollPart).part_name if col is DollPart else ""
			var cause_was =  ModScripts.cause_in("projectile", p.weapon)
			if part != "" and b.ragdoll.bodies.has(part):
				b.bruise(part, dmg, 1.0)
			else:
				b.trauma(dmg, 0.0)
			ModScripts.cause_out(cause_was)
	var push =  float(s.get("impulse", 0.0))
	if col is RigidBody3D and not (col is DollPart) and push > 0.0:
		(col as RigidBody3D).apply_impulse(dir * push, at - (col as RigidBody3D).global_position)
	var ex =  str(s.get("explode", ""))
	if ex != "":
		var def =  Blasts.resolve(ex, "frag_grenade")
		if def != null and (s.has("blast_power") or s.has("blast_radius")):
			def = SpawnTune.blast_def(def, float(s.get("blast_power", def.power)), float(s.get("blast_radius", def.radius)), def.fragments)
		if def != null:
			Explosion.detonate(ModScripts.world, at + n * 0.05, def, by)
	var ifx =  str(s.get("impact_fx", ""))
	if ifx != "" and ModFX.has(ifx):
		ModNet.send(ModNet.Op.FX, [ifx, at, n, 1.0, Color.WHITE])
	var stick =  bool(s.get("stick", false)) and col != null and not fleshy and ex == ""
	if ModScripts.wants("impact"):
		ModScripts.emit("impact", {"id": p.id, "tag": str(s.get("tag", "")), "weapon": p.weapon, "pos": at, "normal": n, 
			"dir": dir, "body": ModApi.id_of(col), "part": (col as DollPart).part_name if col is DollPart else "", 
			"by": ModApi.id_of(by), "speed": p.vel.length()})
	if Net.is_host():
		ModNet.send(ModNet.Op.PROJ_END, [p.id, at, n, stick])
	_finish(p, n, stick, col as Node3D)


func _finish(p: Proj, n: Vector3, stick: bool, onto: Node3D) -> void :
	list.erase(p.id)
	if p.node == null or not is_instance_valid(p.node):
		return
	if not stick:
		p.node.queue_free()
		return
	p.node.global_position = p.pos
	if onto != null and is_instance_valid(onto) and not (onto is StaticBody3D):
		p.node.reparent(onto, true)
	var keep =  float(p.spec.get("stick_time", 20.0))
	_stuck.append(p.node)
	while _stuck.size() > STICK_MAX:
		var old: Variant = _stuck.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()
	var node =  p.node
	get_tree().create_timer(keep).timeout.connect( func() -> void :
		if is_instance_valid(node):
			node.queue_free())
	if n != Vector3.ZERO:
		pass


func clear() -> void :
	for pid: int in list.keys():
		var p: Proj = list[pid]
		if p.node != null and is_instance_valid(p.node):
			p.node.queue_free()
	list.clear()
