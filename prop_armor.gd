class_name PropArmor
extends MapProp

const DROP_AHEAD =  0.45
const HIT_BACK =  0.05
const HIT_AHEAD =  0.6
const HIT_FAR =  1.2
const PANEL_GAP =  0.04
const PASS_TRIES =  8
const PASS_STEP =  0.002

var armor_id =  ""
var piece: Dictionary = {}
var durability: float:
	get:
		return float(_p().hp)
	set(v):
		var p =  _p()
		p.hp = float(p.max) if v < 0.0 else clampf(v, 0.0, float(p.max))
		ArmorPiece.touch(p)
var marks: PackedVector4Array:
	get:
		return _p().marks
	set(v):
		_p().marks = v.duplicate()
		ArmorPiece.touch(piece)
var info: PackedVector4Array:
	get:
		return _p().info
	set(v):
		_p().info = v.duplicate()
		ArmorPiece.touch(piece)
var lost: Dictionary:
	get:
		ArmorPiece.fresh(_p())
		return piece.lost
	set(v):
		_p().lost = v.duplicate(true)
		ArmorPiece.touch(piece)
var _mat: ShaderMaterial
var _whole: MeshInstance3D
var _parts: Array = []
var _net_pending =  false


func _p() -> Dictionary:
	if piece.is_empty():
		if armor_id == "":
			armor_id = str((KINDS.get(kind, {}) as Dictionary).get("armor", ""))
		piece = ArmorPiece.make(armor_id)
	return piece


func _ready() -> void :
	set_meta("pickup", true)
	_p()
	_shape_up()
	_dress()


func _shape_up() -> void :
	var c =  ArmorKit.prop_center(armor_id)
	var list: Array = []
	for part in ArmorKit.def(armor_id).get("parts", []):
		var got =  DollArmor.hulls(armor_id, str(part))
		for seg in got:
			list.append([got[seg], (DollGeometry.PARTS[seg].rest_center as Vector3) - c])
	if list.is_empty():
		return
	for ch in get_children():
		if ch is CollisionShape3D:
			remove_child(ch)
			ch.queue_free()
	for h in list:
		var cs =  CollisionShape3D.new()
		cs.shape = h[0]
		cs.position = h[1]
		add_child(cs)


func _dress() -> void :
	ArmorPiece.touch(_p())
	_redraw()


func _process(_dt: float) -> void :
	_redraw()


func _redraw() -> void :
	set_process(false)
	if armor_id == "" or Net.dedicated:
		return
	var d =  ArmorKit.def(armor_id)
	if _mat == null:
		_mat = DollArmor.material_for(armor_id, "head")
		_mat.set_shader_parameter("rest_offset", ArmorKit.prop_center(armor_id))
		_mat.set_shader_parameter("skin", false)
		for c in get_children():
			if c is MeshInstance3D and not _parts.has(c):
				_whole = c as MeshInstance3D
				_whole.material_override = _mat
	var st =  ArmorPiece.shown(_p())
	var whole =  st.is_empty()
	if _whole != null:
		_whole.visible = whole
	if whole and _parts.is_empty():
		return
	if _parts.is_empty():
		var c =  ArmorKit.prop_center(armor_id)
		for part in d.parts:
			var mi =  MeshInstance3D.new()
			mi.material_override = DollArmor.material_for(armor_id, str(part))
			(mi.material_override as ShaderMaterial).set_shader_parameter("skin", false)
			mi.position = DollGeometry.PARTS[part].rest_center - c
			add_child(mi)
			_parts.append(mi)
	for k in _parts.size():
		var mi: MeshInstance3D = _parts[k]
		mi.visible = not whole
		ArmorFrac.show(mi, armor_id, str(d.parts[k]), st.get(str(d.parts[k]), {}))


func _rest_ray(pos: Vector3, dir: Vector3) -> Array:
	var inv =  global_transform.affine_inverse()
	return [inv * pos + ArmorKit.prop_center(armor_id), (inv.basis * dir).normalized()]


func _first(from: Vector3, to: Vector3) -> Dictionary:
	var best =  {}
	var best_t =  INF
	for part in ArmorKit.def(armor_id).get("parts", []):
		var tm =  ArmorKit.tris(armor_id, str(part))
		if tm == null:
			continue
		var hit =  tm.intersect_segment(from, to)
		if hit.is_empty():
			continue
		var t =  from.distance_to(hit.position as Vector3)
		if t < best_t:
			best_t = t
			best = {"at": hit.position, "n": hit.normal, 
				"cos": absf((to - from).normalized().dot((hit.normal as Vector3).normalized()))}
	return best


func _rest_hit(pos: Vector3, dir: Vector3) -> Dictionary:
	if armor_id == "":
		return {}
	var ray =  _rest_ray(pos, dir)
	var rp: Vector3 = ray[0]
	var rd: Vector3 = ray[1]
	return _first(rp - rd * HIT_BACK, rp + rd * HIT_AHEAD)


func _can_hurt() -> bool:
	return Net.authority() and not has_meta("net_replica") and not is_queued_for_deletion() and armor_id != ""


func struck(pos: Vector3, dir: Vector3, power: float, blade =  false) -> Dictionary:
	if not _can_hurt():
		return {}
	var hit =  _rest_hit(pos, dir)
	if hit.is_empty():
		return {}
	var out =  ArmorPiece.judge(_p(), hit.at as Vector3, 0.0, power, blade, float(hit.cos))
	_land(out)
	return out


func bolt(pos: Vector3, dir: Vector3, power: float) -> Dictionary:
	if not _can_hurt():
		return {}
	var hit =  _rest_hit(pos, dir)
	if hit.is_empty():
		return {}
	var out =  ArmorPiece.judge(_p(), hit.at as Vector3, 0.0, power, false, float(hit.cos))
	var nw =  (global_basis.orthonormalized() * (hit.n as Vector3)).normalized()
	out = ArmorPiece.arrow(piece, out, nw, dir.normalized(), power)
	_land(out)
	return out


func pass_k(pos: Vector3, dir: Vector3, power: float) -> float:
	if armor_id == "":
		return 1.0
	var ray =  _rest_ray(pos, dir)
	var rp: Vector3 = ray[0]
	var rd: Vector3 = ray[1]
	var from =  rp - rd * HIT_BACK
	var to =  rp + rd * HIT_FAR
	var k =  1.0
	var last =  - INF
	for _i in PASS_TRIES:
		var hit =  _first(from, to)
		if hit.is_empty():
			break
		var at: Vector3 = hit.at
		var t =  (at - rp).dot(rd)
		if t - last > PANEL_GAP:
			k *= ArmorPiece.passes(_p(), at, power * k, float(hit.cos))
			if k <= 0.0:
				return 0.0
		last = t
		from = at + rd * PASS_STEP
	return k


func _land(out: Dictionary) -> void :
	out.blood = 0.0
	ArmorPiece.apply(piece, out)
	_changed()


func take_explosion(ex: Explosion) -> void :
	if has_meta("net_replica") or not ex.claim(self):
		return
	ex.throw_body(self)
	if not _can_hurt():
		return
	if ArmorPiece.blast(_p(), ex.falloff(global_position) * float(ex.cover(self).k)):
		_changed()


func restore(xf: Transform3D) -> void :
	super.restore(xf)
	ArmorPiece.restore(_p())
	_changed()


func _changed() -> void :
	set_process(true)
	if Net.is_host() and not _net_pending:
		_net_pending = true
		_send.call_deferred()


func _send() -> void :
	_net_pending = false
	if is_inside_tree() and not is_queued_for_deletion():
		NetItems.board_changed(self)


func use(by: Node) -> void :
	var p =  by as Player
	if p == null or not is_instance_valid(p) or p.is_down() or p.is_dead() or p.zombie or is_queued_for_deletion():
		return
	p.pick_armor(self)


func net_write(w: NetWriter) -> void :
	var p =  _p()
	ArmorPiece.fresh(p)
	w.u16(clampi(roundi(maxf(float(p.hp), 0.0) * 10.0), 0, 65535))
	DollArmor.write_marks(w, p.marks, p.info)
	DollArmor.write_lost(w, armor_id, p.lost)


func net_read(r: NetReader) -> void :
	var p =  _p()
	var hp =  float(r.u16()) / 10.0
	var mk =  DollArmor.read_marks(r)
	var got =  DollArmor.read_lost(r, armor_id)
	if r.ok:
		p.hp = clampf(hp, 0.0, float(p.max))
		p.marks = mk[0]
		p.info = mk[1]
		p.lost = got
	_dress()


static func drop(p: Player, worn: Dictionary) -> PropArmor:
	var id =  str(worn.id)
	var node =  SpawnCatalog.create(id, p) as PropArmor
	if node == null:
		return null
	node.durability = float(worn.hp)
	node.marks = worn.marks as PackedVector4Array
	node.info = worn.info as PackedVector4Array
	node.lost = worn.get("lost", {}) as Dictionary
	node._dress()
	var fwd =  - Basis(Vector3.UP, p.yaw).z
	var at =  p.global_position + Vector3.UP * 1.1 + fwd * DROP_AHEAD
	node.global_transform = Transform3D(Basis(Vector3.UP, p.yaw), at)
	node.sleeping = false
	node.linear_velocity = p.velocity + fwd * 1.2
	NetItems.spawned(node, id, at)
	return node
