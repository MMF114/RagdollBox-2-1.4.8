class_name SawScrap
extends RigidBody3D

const GROUP =  &"saw_scraps"
const MAX =  20
const DENSITY =  1000.0
const LIFE =  180.0
const FADE =  4.0

var serial =  0
var doll: Ragdoll
var cells: Array = []
var nodes =  {}
var held =  0.0

var _age =  0.0
var _mesh: MeshInstance3D


static func make(rd: Ragdoll, list: Array, number: int) -> SawScrap:
	var root =  rd.get_tree().current_scene if rd.is_inside_tree() else null
	if root == null:
		return null
	var first: DollCells.Cell = list[0]
	var from =  rd.body(first.host)
	if from == null:
		return null
	var s =  SawScrap.new()
	s.doll = rd
	s.serial = number
	s.name = "SawScrap"
	s._dress()
	var centre =  Vector3.ZERO
	var vol =  0.0
	for c: DollCells.Cell in list:
		centre += c.rel * c.centre * c.volume
		vol += c.volume
	centre /= maxf(vol, 1e-06)
	s.mass = clampf(vol * DENSITY, 0.05, 40.0)
	var base =  Transform3D(Basis.IDENTITY, centre)
	for c: DollCells.Cell in list:
		var rel =  base.affine_inverse() * c.rel
		s.add_cell(c, rel)
	root.add_child(s)
	s.global_transform = Transform3D(from.global_basis.orthonormalized(), from.global_transform * centre)
	s.linear_velocity = from.linear_velocity + from.angular_velocity.cross(s.global_position - from.global_position)
	s.angular_velocity = from.angular_velocity
	var all =  root.get_tree().get_nodes_in_group(GROUP)
	if all.size() > MAX:
		var old: SawScrap = null
		for n in all:
			var o =  n as SawScrap
			if not o.is_queued_for_deletion() and (old == null or o._age > old._age):
				old = o
		if old != null and not old.has_meta("net_replica"):
			old.queue_free()
	if not Net.is_client():
		NetItems.scrap_spawned(s)
	return s


static func rebuild(rd: Ragdoll, names: Array, list: Array, number: int) -> SawScrap:
	var s =  SawScrap.new()
	s.doll = rd
	s.serial = number
	s.name = "SawScrap"
	s._dress()
	if rd == null:
		return null
	for row: Array in list:
		if int(row[0]) >= names.size():
			continue
		var part: String = names[row[0]]
		var b =  SawCut.box_of(rd.body(part))
		var c =  DollCells.Cell.new()
		c.part = part
		c.half = b[0]
		c.off = b[1]
		c.planes = row[2]
		c.measure()
		s.add_cell(c, row[1])
	return s


func _dress() -> void :
	collision_layer = 1
	collision_mask = 1
	add_to_group(GROUP)
	add_to_group(ModWorld.SPAWNED)
	add_to_group(GameSettings.CCD_GROUP)
	continuous_cd = GameSettings.physics_ccd
	set_meta("surface", "flesh")
	set_meta("saw_scrap", true)


func add_cell(c: DollCells.Cell, rel: Transform3D) -> void :
	cells.append([c, rel])
	var husk =  CollisionShape3D.new()
	husk.name = "Husk"
	var box =  BoxShape3D.new()
	box.size = c.half * 2.0
	husk.shape = box
	husk.transform = rel * Transform3D(Basis.IDENTITY, c.off)
	husk.disabled = true
	add_child(husk)
	var cs =  CollisionShape3D.new()
	var hull =  ConvexPolygonShape3D.new()
	hull.points = c.points
	cs.shape = hull
	cs.transform = rel
	cs.set_meta("husk", husk)
	cs.set_meta("rim", Ragdoll.rim_of(c))
	add_child(cs)
	if Net.dedicated or not is_instance_valid(doll) or doll.avatar == null:
		return
	var src =  doll.avatar.part(c.part)
	if src == null:
		return
	var kc =  (DollGeometry.PARTS[c.part].size as Vector3) / doll.full_box(c.part)
	var node =  MeshInstance3D.new()
	node.name = "SawPiece_" + c.part
	node.mesh = src.mesh
	node.material_override = src.material_override.duplicate() if src.material_override != null else null
	node.material_overlay = src.material_overlay
	node.transform = rel * Transform3D(Basis.from_scale(Vector3.ONE / kc), Vector3.ZERO)
	add_child(node)
	nodes[c.id] = node
	DollSection.dress(node, doll, c.part, [c])


func piece(c: DollCells.Cell) -> MeshInstance3D:
	var node: MeshInstance3D = nodes.get(c.id)
	return node if is_instance_valid(node) else null


func _process(dt: float) -> void :
	DollSection.land()
	_age += dt
	if has_meta("net_replica"):
		return
	if not is_instance_valid(doll):
		_age = maxf(_age, LIFE)
	if _age > LIFE + FADE:
		queue_free()
