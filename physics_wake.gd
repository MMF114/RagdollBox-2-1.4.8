class_name PhysicsWake
extends Node

const MARGIN =  0.08
const MAX_HITS =  48

var _pending: Array = []


func _ready() -> void :
	process_physics_priority = -50
	get_tree().node_removed.connect(_on_removed)


func _exit_tree() -> void :
	if get_tree().node_removed.is_connected(_on_removed):
		get_tree().node_removed.disconnect(_on_removed)
	_pending.clear()


func _on_removed(n: Node) -> void :
	if not (n is PhysicsBody3D) or n is CharacterBody3D:
		return
	var co =  n as CollisionObject3D
	var xf =  co.global_transform
	for owner_id in co.get_shape_owners():
		if co.is_shape_owner_disabled(owner_id):
			continue
		var at =  xf * co.shape_owner_get_transform(owner_id)
		for i in co.shape_owner_get_shape_count(owner_id):
			var s =  co.shape_owner_get_shape(owner_id, i)
			if s != null and not (s is ConcavePolygonShape3D or s is HeightMapShape3D or s is WorldBoundaryShape3D):
				_pending.append([s, at])


func _physics_process(_dt: float) -> void :
	if _pending.is_empty():
		return
	var space =  get_viewport().world_3d.direct_space_state if get_viewport() != null else null
	if space == null:
		_pending.clear()
		return
	var woken =  {}
	var q =  PhysicsShapeQueryParameters3D.new()
	q.margin = MARGIN
	q.collide_with_areas = false
	for item in _pending:
		q.shape = item[0]
		q.transform = item[1]
		for hit in space.intersect_shape(q, MAX_HITS):
			var c: Object = hit.get("collider")
			if c == null or woken.has(c) or not (c is RigidBody3D):
				continue
			woken[c] = true
			var rb =  c as RigidBody3D
			if rb.freeze:
				continue
			if rb.sleeping:
				rb.sleeping = false
	_pending.clear()
