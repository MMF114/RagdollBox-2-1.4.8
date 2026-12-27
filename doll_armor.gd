class_name DollArmor
extends Node

signal changed
signal struck(out: Dictionary)

enum Out{STOP, THROUGH, OPEN, BROKEN}
enum Mark{DENT, HOLE, SCRATCH}

const SHADER =  preload("res://resources/fx/shaders/armor.gdshader")
const REACH_BACK =  0.35
const REACH_IN =  0.03
const BLUNT_K =  0.12
const RIBS =  ["chestU", "chestL", "waist"]
const SPINE =  ["chestU", "waist", "pelvis"]
const SKIN_KEYS =  ["xf_up", "xf_waist", "xf_pelvis"]
const SKIN_REACH =  0.25
const SEG_Y =  [1.34, 1.14, 0.98]
const SEGS =  ["chestU", "chestL", "waist", "pelvis"]
const HULL_DIRS =  96
const PAST_STEP =  0.0005

static var _hulls =  {}

var ragdoll: Ragdoll
var avatar: PlayerAvatar
var pieces: Array = [null, null]
var _kg =  0.0
var _ergo =  0
var _skin_last: Array = [Transform3D(), Transform3D(), Transform3D()]
var net_pending =  false
var _shape_sig =  -1
var _idle_drawn =  false
var _custom_mass: Dictionary = {}


static func of_ragdoll(rd: Ragdoll) -> DollArmor:
	if rd == null or not is_instance_valid(rd):
		return null
	return rd.armor


static func of(body: Object) -> DollArmor:
	var part =  body as DollPart
	if part != null:
		return of_ragdoll(part.ragdoll)
	if body is Ragdoll:
		return of_ragdoll(body as Ragdoll)
	if body is Node:
		var rd = (body as Node).get("ragdoll")
		if rd is Ragdoll:
			return of_ragdoll(rd as Ragdoll)
	return null


static func ensure(rd: Ragdoll) -> DollArmor:
	if rd == null:
		return null
	if rd.armor != null and is_instance_valid(rd.armor):
		return rd.armor
	var a =  DollArmor.new()
	a.name = "Armor"
	a.ragdoll = rd
	a.avatar = rd.avatar
	rd.armor = a
	rd.add_child(a)
	rd.exploded.connect(a._on_exploded)
	return a


static func kg_of(rd: Ragdoll) -> float:
	var a =  of_ragdoll(rd)
	return a._kg if a != null else 0.0


static func ergo_of(rd: Ragdoll) -> int:
	var a =  of_ragdoll(rd)
	return a._ergo if a != null else 0


func _ready() -> void :
	process_priority = 100


func worn(slot: int) -> Dictionary:
	return pieces[slot] if slot >= 0 and slot < pieces.size() and pieces[slot] != null else {}


func worn_ids() -> Array:
	var out =  []
	for p in pieces:
		if p != null:
			out.append(str(p.id))
	return out


func has_any() -> bool:
	return pieces[0] != null or pieces[1] != null


func put_on(id: String, hp =  -1.0, marks =  PackedVector4Array(), info =  PackedVector4Array(), lost =  {}) -> void :
	var d =  ArmorKit.def(id)
	if d.is_empty():
		return
	var slot =  int(d.slot)
	_drop_visual(slot)
	var p =  ArmorPiece.make(id, hp, marks, info, lost)
	p.merge({"nodes": [], "mats": [], "parts": [], "shapes": []})
	pieces[slot] = p
	_build_visual(slot)
	_build_shapes(slot)
	_totals()
	changed.emit()
	NetArmor.changed(self)


func take_off(slot: int) -> void :
	if pieces[slot] == null:
		return
	_drop_visual(slot)
	pieces[slot] = null
	_totals()
	changed.emit()
	NetArmor.changed(self)


func clear() -> void :
	for s in pieces.size():
		_drop_visual(s)
		pieces[s] = null
	_totals()
	changed.emit()
	NetArmor.changed(self)


func restore() -> void :
	var any =  false
	for s in pieces.size():
		var p = pieces[s]
		if p == null:
			continue
		ArmorPiece.restore(p)
		any = true
	if any:
		changed.emit()
		NetArmor.changed(self)


func set_worn(ids: Array) -> void :
	var want =  [null, null]
	for id in ids:
		if ArmorKit.has(str(id)):
			want[ArmorKit.slot_of(str(id))] = str(id)
	for s in pieces.size():
		var have: String = str(pieces[s].id) if pieces[s] != null else ""
		var w: String = want[s] if want[s] != null else ""
		if w == "":
			take_off(s)
		elif w != have:
			put_on(w)


func hp_frac(slot: int) -> float:
	var p =  worn(slot)
	return float(p.hp) / maxf(float(p.max), 0.001) if not p.is_empty() else 0.0


func _totals() -> void :
	var ids =  worn_ids()
	_kg = ArmorKit.kg_of(ids)
	_ergo = ArmorKit.ergo_of(ids)


func _build_visual(slot: int) -> void :
	var p: Dictionary = pieces[slot]
	if avatar == null:
		return
	var d =  ArmorKit.def(str(p.id))
	for part in d.parts:
		var host =  avatar.part(str(part))
		var m =  ArmorKit.mesh(str(p.id), str(part))
		if host == null or m == null:
			continue
		var mi =  MeshInstance3D.new()
		mi.name = "Armor_%s_%s" % [p.id, part]
		mi.mesh = m
		var sc =  host.transform.basis.get_scale()
		mi.transform = Transform3D(Basis.from_scale(Vector3(1.0 / sc.x, 1.0 / sc.y, 1.0 / sc.z)), Vector3.ZERO)
		mi.layers = host.layers
		var mat =  material_for(str(p.id), str(part))
		mi.material_override = mat
		if str(part) == "chestL":
			p.skin = mat
			_skin_last = [Transform3D(), Transform3D(), Transform3D()]
		if str(part) == "chestL":
			mi.custom_aabb = AABB(Vector3(-0.4, -0.55, -0.35), Vector3(0.8, 1.0, 0.7))
		host.add_child(mi)
		(p.nodes as Array).append(mi)
		(p.mats as Array).append(mat)
		(p.parts as Array).append(str(part))
		if not Net.dedicated:
			ArmorFrac.of(str(p.id), str(part))
		if avatar.has_method("armor_added"):
			avatar.armor_added(mi, str(part))
	_push(slot)


static func material_for(id: String, part: String) -> ShaderMaterial:
	var d =  ArmorKit.def(id)
	var mat =  ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("hard", 0.0 if int(d.mat) == ArmorKit.Mat.SOFT else 1.0)
	mat.set_shader_parameter("steel", 1.0 if int(d.mat) == ArmorKit.Mat.STEEL else 0.0)
	mat.set_shader_parameter("rest_offset", DollGeometry.PARTS[part].rest_center)
	mat.set_shader_parameter("skin", part == "chestL")
	if d.has("mod"):
		mat.set_shader_parameter("glow_k", 1.0 if bool(d.get("glow", false)) else 0.0)
	return mat


func _drop_visual(slot: int) -> void :
	var p = pieces[slot]
	if p == null:
		return
	_drop_shapes(slot)
	for n in p.nodes:
		if is_instance_valid(n):
			if avatar != null and avatar.has_method("armor_removed"):
				avatar.armor_removed(n)
			(n as Node).queue_free()
	(p.nodes as Array).clear()
	(p.mats as Array).clear()
	(p.parts as Array).clear()


static func hulls(id: String, part: String) -> Dictionary:
	var k =  id + "__" + part
	if _hulls.has(k):
		return _hulls[k]
	var out =  {}
	var m =  ArmorKit.mesh(id, part)
	if m != null:
		var rc: Vector3 = DollGeometry.PARTS[part].rest_center
		var segs: Array = SEGS if part == "chestL" else [part]
		var p0 =  PackedVector3Array()
		var p1 =  PackedVector3Array()
		var p2 =  PackedVector3Array()
		var p3 =  PackedVector3Array()
		var seen =  {}
		for si in m.get_surface_count():
			var vs: PackedVector3Array = m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for v in vs:
				var key =  Vector3i(roundi(v.x * 200.0), roundi(v.y * 200.0), roundi(v.z * 200.0))
				if seen.has(key):
					continue
				seen[key] = true
				var y =  v.y + rc.y
				if part != "chestL" or (y <= SEG_Y[0] and y > SEG_Y[1]):
					p1.append(v)
				elif y > SEG_Y[0]:
					p0.append(v)
				elif y > SEG_Y[2]:
					p2.append(v)
				else:
					p3.append(v)
		var all =  [p1] if part != "chestL" else [p0, p1, p2, p3]
		for i in all.size():
			var src: PackedVector3Array = all[i]
			if src.size() < 8:
				continue
			var seg: String = segs[i] if part == "chestL" else part
			var shift: Vector3 = rc - (DollGeometry.PARTS[seg].rest_center as Vector3)
			var pts =  PackedVector3Array()
			for v in _support(src):
				pts.append(v + shift)
			var shape =  ConvexPolygonShape3D.new()
			shape.points = pts
			out[seg] = shape
	_hulls[k] = out
	return out


static func _support(src: PackedVector3Array) -> PackedVector3Array:
	var out =  PackedVector3Array()
	var taken =  {}
	for k in HULL_DIRS:
		var y =  1.0 - (k + 0.5) * 2.0 / HULL_DIRS
		var r =  sqrt(maxf(0.0, 1.0 - y * y))
		var a =  k * 2.399963
		var d =  Vector3(cos(a) * r, y, sin(a) * r)
		var best =  - INF
		var bi =  0
		for i in src.size():
			var t =  src[i].dot(d)
			if t > best:
				best = t
				bi = i
		if not taken.has(bi):
			taken[bi] = true
			out.append(src[bi])
	return out


func _shape_key() -> int:
	if ragdoll == null:
		return 0
	return ragdoll.cut_at.size() * 10000 + ragdoll.gone_parts.size() * 100 + ragdoll.stump_keep.size()


func _build_shapes(slot: int) -> void :
	_drop_shapes(slot)
	var p =  worn(slot)
	if p.is_empty() or ragdoll == null:
		return
	var list: Array = []
	for part in ArmorKit.def(str(p.id)).parts:
		var a =  str(part)
		if ragdoll.gone_parts.has(a) or not ragdoll.bodies.has(a):
			continue
		var hs =  hulls(str(p.id), a)
		for seg in hs:
			var on =  str(seg)
			var off =  Vector3.ZERO
			if on != a and (ragdoll.gone_parts.has(on) or not joined(on, a)):
				off = (DollGeometry.PARTS[on].rest_center as Vector3) - (DollGeometry.PARTS[a].rest_center as Vector3)
				on = a
			var body: DollPart = ragdoll.bodies.get(on)
			if body == null:
				continue
			_keep_mass(body)
			var cs =  CollisionShape3D.new()
			cs.name = "ArmorShape"
			cs.shape = hs[seg]
			cs.position = off
			cs.set_meta("armor", true)
			var box =  body.get_child(0) as CollisionShape3D
			cs.disabled = box != null and box.disabled
			body.add_child(cs)
			list.append(cs)
	p.shapes = list
	_shape_sig = _shape_key()


func _drop_shapes(slot: int) -> void :
	var p = pieces[slot]
	if p == null:
		return
	for cs in p.get("shapes", []):
		if is_instance_valid(cs):
			var body =  (cs as Node).get_parent()
			if body != null:
				body.remove_child(cs)
			(cs as Node).queue_free()
	p.shapes = []
	for body in _custom_mass.keys():
		if not is_instance_valid(body):
			_custom_mass.erase(body)
			continue
		var still =  false
		for c in (body as Node).get_children():
			if c is CollisionShape3D and (c as Node).has_meta("armor") and not (c as Node).is_queued_for_deletion():
				still = true
				break
		if not still:
			var rb =  body as RigidBody3D
			rb.inertia = Vector3.ZERO
			rb.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_AUTO
			_custom_mass.erase(body)


func _keep_mass(body: DollPart) -> void :
	var box =  body.get_child(0) as CollisionShape3D
	if box == null or not (box.shape is BoxShape3D):
		return
	var s: Vector3 = (box.shape as BoxShape3D).size
	var m =  body.mass / 12.0
	body.inertia = Vector3(m * (s.y * s.y + s.z * s.z), m * (s.x * s.x + s.z * s.z), m * (s.x * s.x + s.y * s.y))
	body.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	body.center_of_mass = box.position
	_custom_mass[body] = true


func _physics_process(_dt: float) -> void :
	if ragdoll == null or _custom_mass.is_empty() and not has_any():
		return
	if _shape_key() == _shape_sig:
		return
	for s in pieces.size():
		if pieces[s] != null:
			_build_shapes(s)
	_shape_sig = _shape_key()


static func is_armor_hit(hit: Dictionary) -> bool:
	var body =  hit.get("collider") as DollPart
	if body == null:
		return false
	var own =  body.shape_find_owner(int(hit.get("shape", 0)))
	var node =  body.shape_owner_get_owner(own) as Node
	return node != null and node.has_meta("armor")


static func past(space: PhysicsDirectSpaceState3D, q: PhysicsRayQueryParameters3D, hit: Dictionary) -> Dictionary:
	var n =  0
	while not hit.is_empty() and n < 6 and is_armor_hit(hit):
		var r =  PhysicsRayQueryParameters3D.new()
		var dir =  (q.to - q.from).normalized()
		r.from = (hit.position as Vector3) + dir * PAST_STEP
		r.to = q.to
		r.exclude = q.exclude
		r.collision_mask = q.collision_mask
		r.collide_with_areas = q.collide_with_areas
		r.collide_with_bodies = q.collide_with_bodies
		r.hit_back_faces = q.hit_back_faces
		hit = space.intersect_ray(r)
		n += 1
	return hit


func _push(slot: int) -> void :
	ArmorPiece.touch(worn(slot))


func fresh(slot: int) -> void :
	ArmorPiece.fresh(worn(slot))


func _look(slot: int) -> void :
	var p: Dictionary = pieces[slot]
	var st =  ArmorPiece.shown(p)
	for k in (p.nodes as Array).size():
		var node: Variant = p.nodes[k]
		if not is_instance_valid(node):
			continue
		var part =  str(p.parts[k])
		ArmorFrac.show(node as MeshInstance3D, str(p.id), part, st.get(part, {}))


func _process(_dt: float) -> void :
	if avatar == null or Net.dedicated:
		return
	for s in pieces.size():
		if pieces[s] != null and bool(pieces[s].dirty):
			_look(s)
	if ragdoll != null and ragdoll.idle:
		if _idle_drawn:
			return
		_idle_drawn = true
	else:
		_idle_drawn = false
	var sk =  avatar.skeleton
	if sk != null and not sk.skeleton_updated.is_connected(_skin):
		sk.skeleton_updated.connect(_skin)
	_skin()


func _skin() -> void :
	if avatar == null:
		return
	var p =  worn(ArmorKit.Slot.BODY)
	if p.is_empty() or p.get("skin") == null:
		return
	var base =  avatar.part("chestL")
	if base == null or not base.is_visible_in_tree():
		return
	var inv =  base.global_transform.affine_inverse()
	var rest_l: Vector3 = DollGeometry.PARTS.chestL.rest_center
	var sm =  p.skin as ShaderMaterial
	for i in SPINE.size():
		var part: String = SPINE[i]
		var other =  avatar.part(part)
		var xf =  Transform3D.IDENTITY
		if other != null and other.visible and joined(part, "chestL"):
			var rest_o: Vector3 = DollGeometry.PARTS[part].rest_center
			xf = inv * other.global_transform * Transform3D(Basis(), rest_l - rest_o)
			if xf.origin.length() > SKIN_REACH:
				xf = Transform3D.IDENTITY
		if xf.is_equal_approx(_skin_last[i]):
			continue
		_skin_last[i] = xf
		sm.set_shader_parameter(SKIN_KEYS[i], Projection(xf))


func joined(a: String, b: String) -> bool:
	if ragdoll == null or a == b:
		return true
	if ragdoll.gone_parts.has(a) or ragdoll.gone_parts.has(b):
		return false
	var up =  {}
	var n =  a
	while true:
		up[n] = true
		if not DollRig.PARENT.has(n):
			break
		n = DollRig.PARENT[n]
	var m =  b
	while not up.has(m):
		if ragdoll.cut_at.has(m) or not DollRig.PARENT.has(m):
			return false
		m = DollRig.PARENT[m]
	n = a
	while n != m:
		if ragdoll.cut_at.has(n):
			return false
		n = DollRig.PARENT[n]
	return true


func _rest_ray(part_body: DollPart, pos: Vector3, dir: Vector3) -> Array:
	var mi =  avatar.part(part_body.part_name) if avatar != null else null
	if mi == null:
		return []
	var m =  DollWounds.drawn_from_body(part_body)
	var inv =  mi.global_transform.affine_inverse()
	var local =  inv * (m * pos)
	var ldir =  (inv.basis * (m.basis * dir)).normalized()
	var rest: Vector3 = DollGeometry.PARTS[part_body.part_name].rest_center
	return [local + rest, ldir]


func decide(part_body: DollPart, pos: Vector3, dir: Vector3, power: float, blade =  false) -> Dictionary:
	var best =  _piece_at(part_body, pos, dir)
	if best.is_empty():
		return {}
	var out =  judge(int(best.slot), best.at as Vector3, maxf(0.0, float(best.back)), power, blade, float(best.cos))
	out["n"] = best.n
	return out


func covers(part_body: DollPart, pos: Vector3, dir: Vector3) -> bool:
	return not _piece_at(part_body, pos, dir).is_empty()


func _piece_at(part_body: DollPart, pos: Vector3, dir: Vector3) -> Dictionary:
	if not has_any() or part_body == null:
		return {}
	var ray =  _rest_ray(part_body, pos, dir)
	if ray.is_empty():
		return {}
	var rp: Vector3 = ray[0]
	var rd: Vector3 = ray[1]
	var best =  {}
	var best_t =  INF
	for s in pieces.size():
		var p = pieces[s]
		if p == null:
			continue
		var d =  ArmorKit.def(str(p.id))
		for part in d.parts:
			var a =  str(part)
			if not part_body.part_name in ArmorKit.reaches(a):
				continue
			if not joined(part_body.part_name, a):
				continue
			var tm =  ArmorKit.tris(str(p.id), a)
			if tm == null:
				continue
			var from =  rp - rd * REACH_BACK
			var hit =  tm.intersect_segment(from, rp + rd * REACH_IN)
			if hit.is_empty():
				continue
			var t =  from.distance_to(hit.position as Vector3)
			if t < best_t:
				best_t = t
				best = {"slot": s, "at": hit.position, "n": hit.normal, "back": REACH_BACK - t, 
					"cos": absf(rd.dot((hit.normal as Vector3).normalized()))}
	return best


func world_normal(part_body: DollPart, n_rest: Vector3) -> Vector3:
	var mi =  avatar.part(part_body.part_name) if avatar != null else null
	if mi == null or n_rest == Vector3.ZERO:
		return Vector3.ZERO
	var m =  DollWounds.drawn_from_body(part_body)
	return (m.basis.orthonormalized().inverse() * (mi.global_basis.orthonormalized() * n_rest)).normalized()


func arrow(out: Dictionary, part_body: DollPart, dir: Vector3, power: float) -> Dictionary:
	var o =  int(out.out)
	if o == Out.OPEN or o == Out.BROKEN:
		return out
	return ArmorPiece.arrow(pieces[int(out.slot)], out, world_normal(part_body, out.get("n", Vector3.ZERO)), 
		dir.normalized(), power)


func cast(id: String, from: Vector3, to: Vector3) -> Dictionary:
	var tm =  ArmorKit.tris(id)
	return tm.intersect_segment(from, to) if tm != null else {}


func judge(slot: int, at: Vector3, back: float, power: float, blade =  false, cos_in =  1.0) -> Dictionary:
	var out =  ArmorPiece.judge(pieces[slot], at, back, power, blade, cos_in)
	out["slot"] = slot
	return out


func apply(out: Dictionary) -> void :
	var p =  worn(int(out.slot))
	if p.is_empty():
		return
	var moved =  ArmorPiece.apply(p, out)
	struck.emit(out)
	if moved:
		changed.emit()


func _on_exploded(ex: Explosion) -> void :
	if not Net.authority() or not has_any() or ragdoll == null:
		return
	var s =  [ex.falloff(ragdoll.part_position("chestL")), ex.falloff(ragdoll.part_position("head"))]
	blast(s)


func blast(strength: Array) -> void :
	var any =  false
	for s in pieces.size():
		if pieces[s] != null and ArmorPiece.blast(pieces[s], float(strength[s])):
			any = true
	if any:
		changed.emit()
		NetArmor.changed(self)


func reduce_for(part: String) -> float:
	var best =  0.0
	for p in pieces:
		if p == null or float(p.hp) <= 0.0:
			continue
		var d =  ArmorKit.def(str(p.id))
		for a in d.parts:
			if part in ArmorKit.reaches(str(a)):
				best = maxf(best, float(d.reduce))
	return best


func world_point(part_body: DollPart, out: Dictionary, pos: Vector3, dir: Vector3) -> Vector3:
	return pos - dir.normalized() * float(out.get("back", 0.0))


static func write_out(w: NetWriter, out: Dictionary) -> void :
	w.u8(int(out.slot) | (int(out.out) << 2) | ((int(out.mark) + 1) << 4))
	_write_rest(w, out.at as Vector3)
	w.u8(clampi(roundi(float(out.back) * 500.0), 0, 255))
	w.u8(clampi(roundi(float(out.r) * 2000.0), 0, 255))
	w.u8(int(out.seed) & 255)
	w.u8(clampi(roundi(float(out.blood) * 255.0), 0, 255))
	w.u16(clampi(roundi(float(out.hp) * 10.0), 0, 65535))


static func read_out(r: NetReader) -> Dictionary:
	var head =  r.u8()
	var at =  _read_rest(r)
	var back =  float(r.u8()) / 500.0
	var rad =  float(r.u8()) / 2000.0
	var sd =  r.u8()
	var blood =  float(r.u8()) / 255.0
	var hp =  float(r.u16()) / 10.0
	return {"slot": head & 3, "out": (head >> 2) & 3, "mark": ((head >> 4) & 15) - 1, "at": at, "back": back, 
		"r": rad, "seed": sd, "blood": blood, "hp": hp}


static func _write_rest(w: NetWriter, v: Vector3) -> void :
	for k in 3:
		w.u16(clampi(roundi(v[k] * 10000.0) + 32768, 0, 65535))


static func _read_rest(r: NetReader) -> Vector3:
	var v =  Vector3.ZERO
	for k in 3:
		v[k] = float(r.u16() - 32768) / 10000.0
	return v


func write_state(w: NetWriter) -> void :
	var n =  0
	for p in pieces:
		if p != null:
			n += 1
	w.u8(n)
	for s in pieces.size():
		var p = pieces[s]
		if p == null:
			continue
		fresh(s)
		w.u8(ArmorKit.index_of(str(p.id)))
		w.u16(clampi(roundi(float(p.hp) * 10.0), 0, 65535))
		write_marks(w, p.marks, p.info)
		write_lost(w, str(p.id), p.lost)


static func write_lost(w: NetWriter, id: String, lost: Dictionary) -> void :
	var parts: Array = ArmorKit.def(id).get("parts", [])
	w.u8(parts.size())
	for part in parts:
		var l: PackedByteArray = lost.get(str(part), PackedByteArray())
		w.blob(l if ArmorFrac.any(l) else PackedByteArray())


static func read_lost(r: NetReader, id: String) -> Dictionary:
	var parts: Array = ArmorKit.def(id).get("parts", [])
	var n =  r.u8()
	var out =  {}
	for k in n:
		var l =  r.blob()
		if k < parts.size() and not l.is_empty():
			out[str(parts[k])] = l
	return out


static func write_marks(w: NetWriter, marks: PackedVector4Array, info: PackedVector4Array) -> void :
	w.u8(marks.size())
	for i in marks.size():
		_write_rest(w, Vector3(marks[i].x, marks[i].y, marks[i].z))
		w.u8(clampi(roundi(marks[i].w * 2000.0), 0, 255))
		w.u8(int(info[i].x))
		w.u8(clampi(roundi(info[i].y * 100.0), 0, 255))
		w.u8(clampi(roundi(info[i].z * 255.0), 0, 255))
		w.u8(clampi(roundi(info[i].w * 255.0), 0, 255))


static func read_marks(r: NetReader) -> Array:
	var count =  r.u8()
	var marks =  PackedVector4Array()
	var info =  PackedVector4Array()
	for k in count:
		var at =  _read_rest(r)
		var rad =  float(r.u8()) / 2000.0
		marks.append(Vector4(at.x, at.y, at.z, rad))
		info.append(Vector4(float(r.u8()), float(r.u8()) / 100.0, float(r.u8()) / 255.0, float(r.u8()) / 255.0))
	return [marks, info]


func read_state(r: NetReader) -> void :
	var n =  r.u8()
	var got: Array = []
	for i in n:
		var id =  ArmorKit.id_at(r.u8())
		var hp =  float(r.u16()) / 10.0
		var mk =  read_marks(r)
		var lost =  read_lost(r, id)
		if r.ok and id != "":
			got.append([id, hp, mk[0], mk[1], lost])
	if not r.ok:
		return
	var ids =  []
	for g in got:
		ids.append(g[0])
	set_worn(ids)
	for g in got:
		var slot =  ArmorKit.slot_of(str(g[0]))
		var p =  worn(slot)
		if p.is_empty():
			continue
		p.hp = float(g[1])
		p.marks = g[2]
		p.info = g[3]
		p.lost = g[4]
		_push(slot)
	changed.emit()


static func state_bytes(rd: Ragdoll) -> PackedByteArray:
	var w =  NetWriter.new()
	var a =  of_ragdoll(rd)
	if a == null:
		w.u8(0)
	else:
		a.write_state(w)
	return w.bytes()
