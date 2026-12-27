class_name ModLooks
extends RefCounted

const ATTACH_MAX =  256
const TEXT_MAX =  256
const SPRITE_MAX =  256
const LIGHT_MAX =  48
const FOLLOW_MAX =  64
const DECAL_MAX =  200
const SHAPES_MAX =  32
const MODEL_EXT =  ["glb", "gltf"]

static var rows =  {}
static var live =  {}
static var decals: Array = []
static var _seq =  0
static var _tint_cache =  {}


static func start() -> void :
	stop()


static func stop() -> void :
	for k: String in live.keys():
		_drop_live(k)
	live.clear()
	rows.clear()
	for d: Variant in decals:
		if is_instance_valid(d):
			(d as Node).queue_free()
	decals.clear()


static func next_id() -> int:
	_seq += 1
	return _seq


static func ref(n: Node) -> Array:
	return [ModNet.net_id(n), n.get_instance_id() if n != null else 0]


static func resolve(net_id: Variant, inst_id: Variant) -> Node3D:
	if Net.is_client():
		return ModNet.node_of(int(net_id)) if net_id is int and int(net_id) != 0 else null
	var iid =  int(inst_id) if inst_id is int else 0
	if iid == 0 or not is_instance_id_valid(iid):
		return null
	var o =  instance_from_id(iid)
	return o as Node3D if o is Node3D and (o as Node3D).is_inside_tree() else null


static func avatar_of(n: Node) -> PlayerAvatar:
	if n is Player:
		return (n as Player).avatar
	if n is TrainingDummy:
		return (n as TrainingDummy).avatar
	return null


static func keep(key: String, op: int, args: Array) -> void :
	rows[key] = [op, args]


static func forget(key: String) -> void :
	rows.erase(key)


static func joined(peer: int) -> void :
	for key: String in rows:
		var row: Array = rows[key]
		var op =  int(row[0])
		var args: Array = row[1]
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(op, args))


static func _drop_live(key: String) -> void :
	var n: Variant = live.get(key)
	live.erase(key)
	if is_instance_valid(n):
		var node =  n as Node
		var av: Variant = node.get_meta("avatar") if node.has_meta("avatar") else null
		if is_instance_valid(av):
			for mi in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
				(av as PlayerAvatar).gear_removed(mi as MeshInstance3D)
		node.queue_free()


static func model_of(mod_id: String, what: String) -> Node3D:
	if MapProp.KINDS.has(what):
		var vis =  ModModelAnim.prop_visual(what)
		if vis != null:
			var holder =  Node3D.new()
			holder.add_child(vis)
			holder.set_meta(ModModelAnim.FILE_META, vis.get_meta(ModModelAnim.FILE_META))
			return holder
		var mi =  MeshInstance3D.new()
		mi.mesh = MapProp.mesh_of(what)
		return mi
	var p =  Mods.find(mod_id)
	if p == null or not MODEL_EXT.has(what.get_extension().to_lower()):
		return null
	var file =  p.path(what)
	if file == "" or not FileAccess.file_exists(file):
		return null
	var ps =  ModAssets.scene(file)
	if ps == null:
		return null
	var node =  ps.instantiate() as Node3D
	if node != null:
		ModModelAnim.prepare(node, file)
	return node


static func part_frame(n: Node, part: String) -> Array:
	var av =  avatar_of(n)
	if av == null or part == "":
		return [n, Transform3D.IDENTITY]
	var mi =  av.part(part)
	if mi == null:
		return [n, Transform3D.IDENTITY]
	var sc =  mi.transform.basis.get_scale()
	return [mi, Transform3D(Basis.from_scale(Vector3(1.0 / maxf(sc.x, 0.001), 1.0 / maxf(sc.y, 0.001), 1.0 / maxf(sc.z, 0.001))), Vector3.ZERO)]


static func pin_frame(n: Node3D, part: String) -> Variant:
	var rd =  Bodies.ragdoll_of(n) if n != null and not (n is RigidBody3D) else null
	if rd == null or part == "" or not rd.bodies.has(part) or rd.gone_parts.has(part):
		return null
	var av =  avatar_of(n)
	var mi =  av.part(part) if av != null else null
	if mi != null and mi.is_inside_tree():
		return mi.global_transform.orthonormalized()
	return (rd.bodies[part] as DollPart).global_transform


static func point_of(n: Node3D, part: String, offset: Vector3) -> Vector3:
	if n == null:
		return Vector3.INF
	var pf: Variant = pin_frame(n, part)
	if pf is Transform3D:
		return (pf as Transform3D) * offset
	if n is Player or n is TrainingDummy:
		return Bodies.feet(n) + offset
	return n.global_transform.orthonormalized() * offset




static func attach(a: Array) -> void :
	var id =  int(a[0])
	var key =  "att%d" % id
	_drop_live(key)
	var n =  resolve(a[1], a[2])
	if n == null:
		return
	var node =  model_of(str(a[4]), str(a[5]))
	if node == null:
		return
	node.name = "ModAttach%d" % id
	node.set_meta("mod_att", id)
	var fr =  part_frame(n, str(a[3]))
	var parent =  fr[0] as Node
	var base: Transform3D = fr[1]
	var rot: Quaternion = a[7] if a[7] is Quaternion else Quaternion.IDENTITY
	var s =  float(a[8])
	node.transform = base * Transform3D(Basis(rot).scaled(Vector3.ONE * s), a[6])
	parent.add_child(node)
	var av =  avatar_of(n)
	var meshes =  node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else [])
	if av != null and str(a[3]) != "":
		var src =  av.part(str(a[3]))
		node.set_meta("avatar", av)
		for mi in meshes:
			if src != null:
				(mi as MeshInstance3D).layers = int(src.get_meta("mod_hidden", src.layers))
			av.gear_added(mi as MeshInstance3D)
	live[key] = node
	if a.size() > 9 and bool(a[9]):
		hide([a[1], a[2], a[3], true])


static func detach(a: Array) -> void :
	_drop_live("att%d" % int(a[0]))


static func hide(a: Array) -> void :
	var n =  resolve(a[0], a[1])
	var av =  avatar_of(n)
	if av == null:
		return
	var mi =  av.part(str(a[2]))
	if mi == null:
		return
	set_hidden(mi, bool(a[3]))


static func set_hidden(mi: MeshInstance3D, on: bool) -> void :
	if on == mi.has_meta("mod_hidden"):
		return
	if on:
		mi.set_meta("mod_hidden", mi.layers)
		_set_layers(mi, 0)
		var off =  []
		for c in mi.get_children():
			if c is Node3D and not c.has_meta("mod_att") and (c as Node3D).visible:
				(c as Node3D).visible = false
				off.append(c)
		mi.set_meta("mod_hidden_kids", off)
		return
	_set_layers(mi, int(mi.get_meta("mod_hidden")))
	mi.remove_meta("mod_hidden")
	for c: Variant in mi.get_meta("mod_hidden_kids", []):
		if is_instance_valid(c):
			(c as Node3D).visible = true
	mi.remove_meta("mod_hidden_kids")


static func _set_layers(mi: MeshInstance3D, mask: int) -> void :
	if not mi.visible:
		mi.layers = mask
		return
	mi.visible = false
	mi.layers = mask
	mi.visible = true


static func hidden(n: Node, part: String) -> bool:
	var av =  avatar_of(n)
	var mi =  av.part(part) if av != null else null
	return mi != null and mi.has_meta("mod_hidden")




static func text3d(a: Array) -> void :
	var key =  "txt:%s:%s" % [str(a[0]), str(a[1])]
	var text =  str(a[2])
	var lab: Variant = live.get(key)
	if text == "":
		_drop_live(key)
		return
	if not is_instance_valid(lab):
		lab = Label3D.new()
		(lab as Label3D).font = UIStyle.font(700)
		(lab as Label3D).outline_modulate = Color(0, 0, 0, 0.85)
		(lab as Label3D).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(lab as Label3D).width = 900.0
		ModWorld.root().add_child(lab as Node)
		live[key] = lab
	var l =  lab as Label3D
	l.text = text.left(400)
	var size =  clampf(float(a[8]), 0.05, 4.0)
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.outline_size = 12
	l.modulate = a[9] if a[9] is Color else Color.WHITE
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if bool(a[10]) else BaseMaterial3D.BILLBOARD_DISABLED
	l.no_depth_test = bool(a[11])
	l.fixed_size = false
	l.set_meta("follow", [a[3], a[4], str(a[5]), a[7]])
	l.set_meta("at", a[6])
	if a.size() > 12 and a[12] is Quaternion and not bool(a[10]):
		l.set_meta("rot", a[12])
	_place(l)


static func sprite(a: Array) -> void :
	var key =  "spr:%s:%s" % [str(a[0]), str(a[1])]
	var tex =  ModUI._texture(str(a[0]), str(a[2])) if str(a[2]) != "" else null
	if tex == null:
		_drop_live(key)
		return
	var s: Variant = live.get(key)
	if not is_instance_valid(s):
		s = Sprite3D.new()
		(s as Sprite3D).name = "ModSprite"
		(s as Sprite3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(s as Sprite3D).alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		(s as Sprite3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ModWorld.root().add_child(s as Node)
		live[key] = s
	var sp =  s as Sprite3D
	sp.texture = tex
	sp.pixel_size = clampf(float(a[8]), 0.02, 20.0) / maxf(float(tex.get_height()), 1.0)
	sp.modulate = a[9] if a[9] is Color else Color.WHITE
	match int(a[10]):
		1:
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		2:
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_:
			sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sp.no_depth_test = bool(a[11])
	sp.shaded = bool(a[13])
	sp.double_sided = true
	sp.flip_h = bool(a[14])
	var am =  int(a[15]) if a.size() > 15 and a[15] is int else 2
	sp.alpha_cut = [SpriteBase3D.ALPHA_CUT_DISCARD, SpriteBase3D.ALPHA_CUT_DISABLED, SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS][clampi(am, 0, 2)]
	sp.transparent = am != 0
	sp.set_meta("follow", [a[3], a[4], str(a[5]), a[7]])
	sp.set_meta("at", a[6])
	if a[12] is Quaternion and int(a[10]) == 0:
		sp.set_meta("rot", a[12])
	elif sp.has_meta("rot"):
		sp.remove_meta("rot")
	_place(sp)


static func light(a: Array) -> void :
	var key =  "lit:%s:%s" % [str(a[0]), str(a[1])]
	_drop_live(key)
	if str(a[2]) == "":
		return
	var spot =  str(a[2]) == "spot"
	var l: Light3D = SpotLight3D.new() if spot else OmniLight3D.new()
	l.light_color = a[8] if a[8] is Color else Color.WHITE
	l.light_energy = clampf(float(a[9]), 0.0, 64.0)
	if spot:
		(l as SpotLight3D).spot_range = clampf(float(a[10]), 0.1, 200.0)
		(l as SpotLight3D).spot_angle = clampf(float(a[11]), 1.0, 89.0)
	else:
		(l as OmniLight3D).omni_range = clampf(float(a[10]), 0.1, 200.0)
	l.shadow_enabled = bool(a[13]) and not OS.has_feature("mobile")
	l.set_meta("follow", [a[3], a[4], str(a[5]), a[7]])
	l.set_meta("at", a[6])
	l.set_meta("dir", a[12])
	ModWorld.root().add_child(l)
	live[key] = l
	_place(l)


static func follow_fx(a: Array) -> void :
	var key =  "ffx:%s:%s" % [str(a[0]), str(a[1])]
	_drop_live(key)
	if str(a[2]) == "" or not ModFX.has(str(a[2])):
		return
	var n =  Node3D.new()
	n.name = "ModFollowFx"
	n.set_meta("fx", str(a[2]))
	n.set_meta("follow", [a[3], a[4], str(a[5]), a[6]])
	n.set_meta("every", clampf(float(a[7]), 0.02, 10.0))
	n.set_meta("dir", a[8])
	n.set_meta("scale", float(a[9]))
	n.set_meta("color", a[10] if a[10] is Color else Color.WHITE)
	n.set_meta("left", float(a[11]) if float(a[11]) > 0.0 else INF)
	n.set_meta("t", 0.0)
	ModWorld.root().add_child(n)
	live[key] = n


static func _place(n: Node3D) -> bool:
	var f: Array = n.get_meta("follow", [0, 0, "", Vector3.ZERO])
	var host =  resolve(f[0], f[1]) if (int(f[0]) != 0 or int(f[1]) != 0) else null
	if host == null and (int(f[0]) != 0 or int(f[1]) != 0):
		return false
	var at: Vector3
	if host != null:
		at = point_of(host, str(f[2]), f[3])
	else:
		at = n.get_meta("at", Vector3.ZERO)
	if at == Vector3.INF:
		return false
	n.global_position = at
	if n.has_meta("rot"):
		n.global_basis = Basis(n.get_meta("rot") as Quaternion)
	var dir: Variant = n.get_meta("dir") if n.has_meta("dir") else null
	if dir is Vector3 and (dir as Vector3).length() > 0.01:
		var d =  (dir as Vector3).normalized()
		var basis =  host.global_basis.orthonormalized() if host != null and not (host is Player or host is TrainingDummy) else Basis.IDENTITY
		var w =  basis * d
		n.global_basis = Basis.looking_at(w, Vector3.RIGHT if absf(w.y) > 0.99 else Vector3.UP)
	return true


static func tick(dt: float) -> void :
	for key: String in live.keys():
		var n: Variant = live[key]
		if not is_instance_valid(n):
			live.erase(key)
			continue
		if key.begins_with("txt:") or key.begins_with("lit:") or key.begins_with("spr:"):
			var n3 =  n as Node3D
			n3.visible = _place(n3)
		elif key.begins_with("ffx:"):
			_tick_follow(key, n as Node3D, dt)
	if not decals.is_empty():
		_tick_decals(dt)


static func _tick_follow(key: String, n: Node3D, dt: float) -> void :
	var left =  float(n.get_meta("left")) - dt
	n.set_meta("left", left)
	if left <= 0.0 or not _place(n):
		var f: Array = n.get_meta("follow")
		if left <= 0.0 or resolve(f[0], f[1]) == null:
			_drop_live(key)
		return
	var t =  float(n.get_meta("t")) - dt
	if t > 0.0:
		n.set_meta("t", t)
		return
	n.set_meta("t", t + float(n.get_meta("every")))
	var dir: Variant = n.get_meta("dir") if n.has_meta("dir") else null
	var d: Vector3 = (dir as Vector3) if dir is Vector3 and (dir as Vector3).length() > 0.01 else Vector3.UP
	if ModScripts.live():
		ModFX.burst(ModScripts.world, str(n.get_meta("fx")), n.global_position, d, float(n.get_meta("scale")), n.get_meta("color"))




static func decal(a: Array) -> void :
	if not ModScripts.live():
		return
	var at: Vector3 = a[0]
	var nrm: Vector3 = (a[1] as Vector3).normalized() if (a[1] as Vector3).length() > 0.01 else Vector3.UP
	var tex: Texture2D = null
	if str(a[3]) != "":
		var p =  Mods.find(str(a[2]))
		var f =  p.path(str(a[3])) if p != null else ""
		if f != "" and ModAssets.exists(f):
			tex = ModAssets.texture(f)
	var mi =  MeshInstance3D.new()
	var q =  QuadMesh.new()
	var s =  clampf(float(a[5]), 0.02, 20.0)
	q.size = Vector2(s, s)
	mi.mesh = q
	var m =  StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = a[4] if a[4] is Color else Color.WHITE
	if tex != null:
		m.albedo_texture = tex
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.render_priority = 1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var onto =  resolve(a[7], a[8]) if a.size() > 8 else null
	var parent: Node3D = onto if onto is RigidBody3D else ModWorld.root()
	parent.add_child(mi)
	var up =  Vector3.UP if absf(nrm.y) < 0.95 else Vector3.FORWARD
	var basis =  Basis.looking_at( - nrm, up).rotated(nrm, deg_to_rad(float(a[9]) if a.size() > 9 else 0.0))
	mi.global_transform = Transform3D(basis, at + nrm * 0.004)
	mi.set_meta("life", float(a[6]) if float(a[6]) > 0.0 else INF)
	mi.set_meta("age", 0.0)
	decals.append(mi)
	while decals.size() > DECAL_MAX:
		var old: Variant = decals.pop_front()
		if is_instance_valid(old):
			(old as Node).queue_free()


static func _tick_decals(dt: float) -> void :
	var i =  0
	while i < decals.size():
		var d: Variant = decals[i]
		if not is_instance_valid(d):
			decals.remove_at(i)
			continue
		var mi =  d as MeshInstance3D
		var age =  float(mi.get_meta("age")) + dt
		mi.set_meta("age", age)
		var life =  float(mi.get_meta("life"))
		if age >= life:
			mi.queue_free()
			decals.remove_at(i)
			continue
		if life - age < 1.0:
			var m =  mi.material_override as StandardMaterial3D
			m.albedo_color.a = minf(m.albedo_color.a, life - age)
		i += 1




static func own_meshes(n: Node) -> Array:
	var out =  []
	for c in n.get_children():
		if c is MeshInstance3D and not c.has_meta("mod_att"):
			out.append(c)
		elif c.has_meta(ModModelAnim.FILE_META) and not c.has_meta("mod_att"):
			out.append_array(c.find_children("*", "MeshInstance3D", true, false))
	return out


static func tint(a: Array) -> void :
	var n =  resolve(a[0], a[1])
	if n == null:
		return
	var c: Color = a[2] if a[2] is Color else Color.WHITE
	for mi: MeshInstance3D in own_meshes(n):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			if c == Color.WHITE:
				mi.set_surface_override_material(s, null)
				continue
			var src =  mi.mesh.surface_get_material(s)
			var key =  "%d:%s" % [src.get_instance_id() if src != null else 0, c.to_html()]
			var m: Variant = _tint_cache.get(key)
			if m == null:
				var base =  src as BaseMaterial3D
				var nm: BaseMaterial3D = base.duplicate() as BaseMaterial3D if base != null else StandardMaterial3D.new()
				nm.albedo_color = (base.albedo_color if base != null else Color.WHITE) * c
				if c.a < 1.0:
					nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m = nm
				_tint_cache[key] = m
			mi.set_surface_override_material(s, m as Material)
	n.set_meta("mod_tint", c)


static func rescale(a: Array) -> void :
	var n =  resolve(a[0], a[1]) as RigidBody3D
	if n == null:
		return
	var k =  clampf(float(a[2]), 0.05, 20.0)
	if Net.is_client():
		var e: Variant = Net.entities.get(int(a[0]))
		if e is NetBody:
			(e as NetBody).set_scale(k)
		return
	var xf =  n.global_transform
	n.global_transform = Transform3D(xf.basis.orthonormalized().scaled(Vector3.ONE * k), xf.origin)


static func shapes(a: Array) -> void :
	var n =  resolve(a[0], a[1]) as CollisionObject3D
	if n == null:
		return
	set_shapes(n, a[2] if a[2] is Array else [])


static func set_shapes(n: CollisionObject3D, list: Array) -> void :
	for c in n.get_children():
		if c is CollisionShape3D:
			n.remove_child(c)
			c.queue_free()
	for sh: Variant in list:
		if not sh is Dictionary:
			continue
		var cs =  CollisionShape3D.new()
		cs.shape = MapProp.shape_of(sh)
		cs.position = (sh as Dictionary).get("at", Vector3.ZERO)
		cs.rotation_degrees = (sh as Dictionary).get("rot", Vector3.ZERO)
		n.add_child(cs)
	var touch =  n.get_node_or_null("ModTouch")
	if touch != null and n is MapProp:
		n.remove_child(touch)
		touch.queue_free()
		ModWorld._sensor(n as MapProp)


static func shape_rows(n: Node) -> Array:
	var out =  []
	for c in n.get_children():
		var cs =  c as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var row =  {"at": cs.position, "rot": cs.rotation_degrees}
		var s =  cs.shape
		if s is BoxShape3D:
			row.type = "box"
			row.box = (s as BoxShape3D).size
		elif s is SphereShape3D:
			row.type = "ball"
			row.ball = (s as SphereShape3D).radius
		elif s is CylinderShape3D:
			row.type = "drum"
			row.drum = Vector2((s as CylinderShape3D).height, (s as CylinderShape3D).radius)
		elif s is CapsuleShape3D:
			row.type = "capsule"
			row.capsule = Vector2((s as CapsuleShape3D).height, (s as CapsuleShape3D).radius)
		else:
			row.type = "mesh"
			row.box = s.get_debug_mesh().get_aabb().size
		out.append(row)
	return out




static func anim(a: Array) -> void :
	var n =  resolve(a[0], a[1]) as TrainingDummy
	if n == null:
		return
	var clip =  str(a[2])
	if clip.begins_with(String(ModAnims.LIB) + "/"):
		if not ModAnims.ensure(clip.substr(String(ModAnims.LIB).length() + 1)):
			return
		ModAnims.attach(n.avatar.anim if n.avatar != null else null)
	n.play_mod_anim(clip, float(a[3]), bool(a[4]))


static func gore(a: Array) -> void :
	if not Net.is_client():
		return
	var n =  resolve(a[0], a[1])
	var rd =  Bodies.ragdoll_of(n) if n != null else null
	if rd == null or not rd.bodies.has(str(a[2])):
		return
	var part =  rd.bodies[str(a[2])] as DollPart
	var xf =  part.global_transform
	seed(int(a[6]))
	DollWounds.blast_hit(part, xf * (a[3] as Vector3), (xf.basis * (a[4] as Vector3)).normalized(), float(a[5]), false, true)


static func reset_body(n: Node) -> void :
	var av =  avatar_of(n)
	if av != null:
		for part in av.part_names():
			var mi =  av.part(str(part))
			if mi != null and mi.has_meta("mod_hidden"):
				set_hidden(mi, false)
	for key: String in live.keys():
		var node: Variant = live[key]
		if key.begins_with("att") and is_instance_valid(node) and n.is_ancestor_of(node as Node):
			_drop_live(key)
	var iid =  n.get_instance_id()
	for key: String in rows.keys():
		var args: Array = rows[key][1]
		var op =  int(rows[key][0])
		var hit =  false
		match op:
			ModNet.Op.ATTACH:
				hit = int(args[2]) == iid
			ModNet.Op.HIDE, ModNet.Op.TINT, ModNet.Op.SCALE, ModNet.Op.SHAPES, ModNet.Op.ANIM:
				hit = int(args[1]) == iid
		if hit:
			rows.erase(key)
