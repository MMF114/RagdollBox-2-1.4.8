









class_name DollWounds
extends RefCounted


enum {ENTRY = 0, EXIT = 1, BLAST = 2}



const MAX_PER_PART =  8









const GORE =  3.5




const ENTRY_MOUTH =  0.002
const ENTRY_PER_POWER =  0.0015

const BORE =  0.62


const ENTRY_DEPTH =  0.05

const EXIT_WIDEN =  Vector2(1.6, 1.6)
const EXIT_BORE =  0.45

const EXIT_DEPTH =  Vector2(0.45, 0.035)


const THROUGH =  1.3


const BLAST_MOUTH =  Vector2(0.01, 0.022)
const BLAST_DEPTH =  Vector2(0.02, 0.03)

const MERGE =  0.8
const MAX_ABRASIONS =  12
const MARK_IN =  2.2
const MARK_OUT =  1.5
const MARK_HOLE =  3.0
const BLOB_LEN =  0.12
const BLOB_GROW =  1.1
const BLOB_STRETCH =  0.6

var avatar: PlayerAvatar

var _by_part: Dictionary = {}
var _abrasions: Dictionary = {}





static func gore() -> float:
	return GORE * GameSettings.hole_size


func _init(body: PlayerAvatar) -> void :
	avatar = body



static func of(body: Object) -> DollWounds:
	var part =  body as DollPart
	if part == null or part.ragdoll == null:
		return null
	return part.ragdoll.avatar.wounds


static func shielded(part: DollPart) -> bool:
	return part.ragdoll != null and part.ragdoll.bleeding != null and part.ragdoll.bleeding.immortal






static func bullet_hit(body: Object, pos: Vector3, normal: Vector3, dir: Vector3, power: float, 
		marks_only =  false, fragment =  false) -> void :
	var part_body =  body as DollPart
	if part_body == null or shielded(part_body):
		return
	var mark_seed =  randi()

	if not marks_only:
		DollBleeding.on_hit(body, pos, normal, dir, power)
	var part =  part_body.part_name
	var d =  dir.normalized()
	var out =  BloodSpray.exit_of(body as CollisionObject3D, pos, d)


	if not marks_only:
		var bleeding =  DollBleeding.of(body)
		var bone =  bleeding != null and DollAnatomy.has(bleeding.last_track, DollAnatomy.BONE)
		var torn =  GameSettings.gore_live() != 2 and not out.is_empty() and BloodSpray.exit_marks(part, power) and not (
			fragment and GameSettings.gore_live() == 0)
		GoreAudio.bullet(part_body, pos, power, bone, torn, out[0] if torn else pos)
	seed(mark_seed)
	if not marks_only:
		_carve_structure(part_body, pos, d, power, out, fragment, mark_seed)
	if GameSettings.gore_live() == 2:
		return
	var m =  drawn_from_body(part_body)
	pos = m * pos
	normal = (m.basis * normal).normalized()
	d = (m.basis * d).normalized()
	if not out.is_empty():
		out = [m * (out[0] as Vector3), (m.basis * (out[1] as Vector3)).normalized(), out[2]]
	if part == "head":
		_mark_face(part_body, pos, out, power, fragment)
	if GameSettings.gore_live() == 0:



		var g =  DollGore.of(body)
		if g != null:
			randi()
			g.bullet(part, pos, d, power, out, fragment, DollGore.roll_of(mark_seed))
		return
	var w =  of(body)
	if w == null:
		return
	var gk =  gore()
	var mouth =  (ENTRY_MOUTH + ENTRY_PER_POWER * clampf(power, 0.25, 1.8)) * gk
	var path =  float(out[2]) if not out.is_empty() else 0.1
	w.add(part, pos, normal, d, mouth, minf(path, ENTRY_DEPTH), mouth * BORE, ENTRY)
	if out.is_empty() or not BloodSpray.exit_marks(part, power):
		return


	var wide: float = mouth * (EXIT_WIDEN.x + EXIT_WIDEN.y * clampf(power, 0.25, 1.8))
	var deep: float = minf(path * EXIT_DEPTH.x, EXIT_DEPTH.y * gk)
	if path <= wide * THROUGH:

		deep = path
	w.add(part, out[0], out[1], - d, wide, deep, wide * EXIT_BORE, EXIT)


static func _mark_face(part_body: DollPart, pos: Vector3, out: Array, power: float, fragment: bool) -> void :
	var w =  of(part_body)
	if w == null or w.avatar == null or w.avatar.face == null:
		return
	var head =  w.avatar.part("head")
	if head == null:
		return
	var inv =  head.global_transform.affine_inverse()
	var k: float = DollGore.FRAGMENT_K if fragment else (DollGore.RIFLE_K if power >= BloodSpray.RIFLE_POWER else DollGore.PISTOL_K)
	var r_in =  DollGore.ENTRY_R * k * MARK_IN
	var r_out =  DollGore.EXIT_R * k * MARK_OUT
	if GameSettings.gore_live() == 1:
		var mouth =  (ENTRY_MOUTH + ENTRY_PER_POWER * clampf(power, 0.25, 1.8)) * gore()
		r_in = mouth * MARK_HOLE
		r_out = mouth * (EXIT_WIDEN.x + EXIT_WIDEN.y * clampf(power, 0.25, 1.8)) * MARK_HOLE
	var deep =  not fragment and power >= BloodSpray.PISTOL_POWER
	w.avatar.face.mark(inv * pos, r_in, deep)
	if not out.is_empty() and BloodSpray.exit_marks("head", power):
		w.avatar.face.mark(inv * (out[0] as Vector3), r_out, false)


static func _carve_structure(part_body: DollPart, pos: Vector3, d: Vector3, power: float, out: Array, 
		fragment: bool, mark_seed: int) -> void :
	var limbs =  part_body.ragdoll.limbs if part_body.ragdoll != null else null
	if limbs == null or not limbs.active():
		return
	var m =  drawn_from_body(part_body)
	var o =  out
	if not out.is_empty():
		o = [m * (out[0] as Vector3), (m.basis * (out[1] as Vector3)).normalized(), out[2]]
	limbs.carve_bullet(part_body.part_name, m * pos, (m.basis * d).normalized(), power, o, fragment, 
		DollGore.roll_of(mark_seed))



static func blast_hit(body: Object, pos: Vector3, normal: Vector3, strength: float, hurts =  true, 
		marks_only =  false) -> void :
	var part_body =  body as DollPart
	if part_body == null or shielded(part_body):
		return
	var mark_seed =  randi()
	if not marks_only:
		DollBleeding.on_blast(body, pos, normal, strength, hurts)
		var limbs =  part_body.ragdoll.limbs if part_body.ragdoll != null else null
		if limbs != null and limbs.active():
			var bm =  drawn_from_body(part_body)
			limbs.carve_blast(part_body.part_name, bm * pos, (bm.basis * normal).normalized(), strength, 
				DollGore.roll_of(mark_seed))
	if GameSettings.gore_live() == 2:
		return
	if not marks_only:
		GoreAudio.blast(part_body, pos, strength)
	seed(mark_seed)
	var m =  drawn_from_body(part_body)
	pos = m * pos
	normal = (m.basis * normal).normalized()
	if GameSettings.gore_live() == 0:
		var g =  DollGore.of(body)
		if g != null:
			randi()
			g.blast(part_body.part_name, pos, normal, strength, DollGore.roll_of(mark_seed))
		return
	var w =  of(body)
	if w == null:
		return
	var s =  clampf(strength, 0.0, 1.0)
	var gk =  gore()
	var mouth: float = (BLAST_MOUTH.x + BLAST_MOUTH.y * s) * gk
	var deep: float = (BLAST_DEPTH.x + BLAST_DEPTH.y * s) * gk
	w.add((body as DollPart).part_name, pos, normal, - normal, mouth, deep, mouth * 0.55, BLAST)


static func blade_hit(body: Object, pos: Vector3, normal: Vector3, dir: Vector3, power: float, depth: float, 
		slash: bool) -> void :
	var part_body =  body as DollPart
	if part_body == null or shielded(part_body):
		return
	var mark_seed =  randi()
	if GameSettings.gore_live() != 0:
		return
	var g =  DollGore.of(body)
	if g == null:
		return
	var m =  drawn_from_body(part_body)
	g.blade(part_body.part_name, m * pos, (m.basis * normal).normalized(), (m.basis * dir).normalized(), power, depth, 
		slash, DollGore.roll_of(mark_seed))


static func blunt_hit(body: Object, pos: Vector3, normal: Vector3, dir: Vector3, cave: float, lac: float, 
		face: float) -> void :
	var part_body =  body as DollPart
	if part_body == null or shielded(part_body):
		return
	var mark_seed =  randi()
	if GameSettings.gore_live() != 0:
		return
	var g =  DollGore.of(body)
	if g == null:
		return
	var m =  drawn_from_body(part_body)
	g.blunt(part_body.part_name, m * pos, (m.basis * normal).normalized(), (m.basis * dir).normalized(), cave, lac, face, 
		DollGore.roll_of(mark_seed))


static func drawn_from_body(part_body: DollPart) -> Transform3D:
	var mi: MeshInstance3D = part_body.ragdoll.avatar.part(part_body.part_name) if part_body.ragdoll != null else null
	if mi == null:
		return Transform3D.IDENTITY
	var b =  part_body.global_transform
	var drawn =  mi.global_transform
	var frame =  Transform3D(b.basis.orthonormalized() * Basis.from_scale(drawn.basis.get_scale()), b.origin)
	return drawn * frame.affine_inverse()




func add(part: String, pos: Vector3, normal: Vector3, into: Vector3, 
		mouth: float, depth: float, bore: float, kind: int) -> void :
	var mi =  avatar.part(part)
	if mi == null:
		return
	var inv =  mi.global_transform.affine_inverse()
	var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var p =  inv * pos
	var n =  (inv.basis * normal).normalized()
	var d =  (inv.basis * into).normalized()



	var axis =  0
	for i in range(1, 3):
		if absf(n[i]) > absf(n[axis]):
			axis = i
	p[axis] = half[axis] * signf(n[axis])
	for i in 3:
		p[i] = clampf(p[i], - half[i], half[i])

	var list: Array = _by_part.get(part, [])

	for wound in list:
		var other: Dictionary = wound
		if p.distance_to(other.pos) < MERGE * maxf(mouth, other.mouth):
			other.mouth = maxf(other.mouth, mouth) * 1.15
			other.depth = maxf(other.depth, depth)
			other.bore = maxf(other.bore, bore)
			other.kind = maxi(other.kind, kind)
			other.t = _now()
			_upload(part)
			return
	list.append({
		"pos": p, "dir": d, "mouth": mouth, "depth": maxf(depth, mouth * 0.5), 
		"bore": minf(bore, mouth * 0.9), "kind": kind, 
		"seed": randf() * 16.0, "t": _now(), 
	})
	while list.size() > MAX_PER_PART:
		list.remove_at(0)
	_by_part[part] = list
	_upload(part)


func abrade(part: String, pos: Vector3, normal: Vector3, slide: Vector3, length: float, 
		half_width: float, severity: float, look =  -1.0, line =  false, blade =  false) -> void :
	if GameSettings.gore_live() == 2 or (blade and GameSettings.gore_live() == 0):
		return
	var mi =  avatar.part(part)
	if mi == null:
		return
	var inv =  mi.global_transform.affine_inverse()
	var half: Vector3 = (DollGeometry.PARTS[part].size as Vector3) * 0.5
	var p =  inv * pos
	var n =  (inv.basis * normal).normalized()
	var axis =  0
	for i in range(1, 3):
		if absf(n[i]) > absf(n[axis]):
			axis = i
	var side =  signf(n[axis]) if n[axis] != 0.0 else 1.0
	p[axis] = half[axis] * side
	for i in 3:
		p[i] = clampf(p[i], - half[i], half[i])
	var t =  inv.basis * slide
	t[axis] = 0.0
	if t.length_squared() < 1e-08:
		t = Vector3.ZERO
		t[(axis + 1) % 3] = 1.0
	t = t.normalized()
	var face =  INF
	for i in 3:
		if i != axis:
			face = minf(face, half[i])
	var w =  minf(half_width, face * 0.8)
	var blob =  0.0
	if length <= BLOB_LEN and not line:
		blob = 1.0
		var r =  minf(sqrt((2.0 * w * length + PI * w * w) / PI) * BLOB_GROW, face * 0.8)
		length = r * BLOB_STRETCH
		w = r
	var ahead =  _walk(p, axis, side, t, length * 0.5, half)
	var behind =  _walk(p, axis, side, - t, length * 0.5, half)
	behind.reverse()
	var pts =  behind
	pts.append_array(ahead.slice(1))
	var list: Array = _abrasions.get(part, [])
	var now =  _now()
	for e in list:
		var old: Dictionary = e
		if _seg_dist(p, old.a, old.b) < float(old.w) * 0.8:
			old.sev = maxf(float(old.sev), clampf(severity, 0.0, 1.0))
			old.t = now
			_upload_abrasions(part)
			return
	var seed =  look if look >= 0.0 else randf() * 16.0
	for i in pts.size() - 1:
		list.append({"a": pts[i], "b": pts[i + 1], "w": w, "sev": clampf(severity, 0.0, 1.0), 
			"seed": seed, "t": now, "blob": blob})
	while list.size() > MAX_ABRASIONS:
		list.remove_at(0)
	_abrasions[part] = list
	_upload_abrasions(part)


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab =  b - a
	var l2 =  ab.length_squared()
	var k =  0.0 if l2 < 1e-10 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * k)


static func _walk(start: Vector3, axis: int, side: float, dir: Vector3, dist: float, 
		half: Vector3) -> Array:
	var pts: Array = [start]
	var cur =  start
	var d =  dir
	var k =  axis
	var sk =  side
	var left =  dist
	for _turn in 3:
		var hit =  -1
		var tmin =  INF
		for j in 3:
			if j == k or absf(d[j]) < 1e-06:
				continue
			var tj =  (half[j] * signf(d[j]) - cur[j]) / d[j]
			if tj < tmin:
				tmin = maxf(tj, 0.0)
				hit = j
		if hit < 0 or left <= tmin:
			cur += d * left
			pts.append(cur)
			return pts
		cur += d * tmin
		pts.append(cur)
		left -= tmin
		var along =  d
		along[hit] = 0.0
		along[k] = 0.0
		var turned =  along
		turned[k] = - sk * absf(d[hit])
		var new_side =  signf(d[hit])
		k = hit
		sk = new_side
		d = turned.normalized()
	return pts


func list(part: String) -> Array:
	return _by_part.get(part, [])


func count() -> int:
	var n =  0
	for part in _by_part:
		n += (_by_part[part] as Array).size()
	return n



func clear() -> void :
	if avatar != null and avatar.face != null:
		avatar.face.clear_marks()
	for part in _by_part.keys():
		_by_part[part] = []
		_upload(part)
	_by_part.clear()
	for part in _abrasions.keys():
		_abrasions[part] = []
		_upload_abrasions(part)
	_abrasions.clear()




static func configure(mat: ShaderMaterial, part: String, appearance: Dictionary) -> void :
	var spec: Dictionary = DollGeometry.PARTS[part]
	mat.set_shader_parameter("half_size", (spec.size as Vector3) * 0.5)
	scale_tissue(mat, part, appearance)
	mat.set_shader_parameter("bone_r", DollTissue.bone_radius(part))
	mat.set_shader_parameter("bone_axis", DollTissue.bone_axis(part))


	var skin: Color = (appearance.get("skin_color", Color.WHITE) as Color).srgb_to_linear()
	mat.set_shader_parameter("skin_rgb", Vector3(skin.r, skin.g, skin.b))
	mat.set_shader_parameter("dermis_rgb", Vector3(skin.r * 0.72, skin.g * 0.34, skin.b * 0.3))
	mat.set_shader_parameter("wound_count", 0)
	mat.set_shader_parameter("abrasion_count", 0)





static func scale_tissue(mat: ShaderMaterial, part: String, appearance: Dictionary) -> void :
	mat.set_shader_parameter("cloth_t", DollTissue.cloth_scaled(appearance, part))
	mat.set_shader_parameter("skin_t", DollTissue.skin_scaled(part))
	mat.set_shader_parameter("fat_t", DollTissue.fat_scaled(part))


func _upload(part: String) -> void :
	var mi =  avatar.part(part)
	if mi == null:
		return
	var mat =  mi.material_override as ShaderMaterial
	if mat == null:
		return
	scale_tissue(mat, part, avatar.appearance)
	var list: Array = _by_part.get(part, [])
	var a =  PackedVector4Array()
	var b =  PackedVector4Array()
	var c =  PackedVector4Array()
	a.resize(MAX_PER_PART)
	b.resize(MAX_PER_PART)
	c.resize(MAX_PER_PART)
	for i in list.size():
		var w: Dictionary = list[i]
		var p: Vector3 = w.pos
		var d: Vector3 = w.dir
		a[i] = Vector4(p.x, p.y, p.z, w.mouth)
		b[i] = Vector4(d.x, d.y, d.z, w.depth)
		c[i] = Vector4(float(w.kind), w.seed, w.t, w.bore)
	mat.set_shader_parameter("wound_a", a)
	mat.set_shader_parameter("wound_b", b)
	mat.set_shader_parameter("wound_c", c)
	mat.set_shader_parameter("wound_count", list.size())
	mat.shader = VoxelMesh.shader_for(part == "head", not list.is_empty())


func _upload_abrasions(part: String) -> void :
	var mi =  avatar.part(part)
	if mi == null:
		return
	var mat =  mi.material_override as ShaderMaterial
	if mat == null:
		return
	var list: Array = _abrasions.get(part, [])
	var a =  PackedVector4Array()
	var b =  PackedVector4Array()
	var c =  PackedVector4Array()
	a.resize(MAX_ABRASIONS)
	b.resize(MAX_ABRASIONS)
	c.resize(MAX_ABRASIONS)
	for i in list.size():
		var e: Dictionary = list[i]
		var pa: Vector3 = e.a
		var pb: Vector3 = e.b
		a[i] = Vector4(pa.x, pa.y, pa.z, e.w)
		b[i] = Vector4(pb.x, pb.y, pb.z, e.sev)
		c[i] = Vector4(e.seed, e.t, float(e.get("blob", 0.0)), 0.0)
	mat.set_shader_parameter("abrasion_a", a)
	mat.set_shader_parameter("abrasion_b", b)
	mat.set_shader_parameter("abrasion_c", c)
	mat.set_shader_parameter("abrasion_count", list.size())





func _now() -> float:
	if avatar == null or not avatar.is_inside_tree():
		return 0.0
	var fx =  BloodFX.of(avatar)
	return fx.time if fx != null else 0.0
