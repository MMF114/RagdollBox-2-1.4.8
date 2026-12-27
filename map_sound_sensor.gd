class_name MapSoundSensor
extends Area3D

var host: CollisionObject3D
var box =  AABB()
var _prev =  {}
var _host_prev =  0.0


func _physics_process(_dt: float) -> void :
	if not is_instance_valid(host) or host.is_queued_for_deletion():
		set_physics_process(false)
		return
	var rigid =  host as RigidBody3D
	var hv =  rigid.linear_velocity if rigid != null else Vector3.ZERO
	var seen =  {}
	var touching_static =  false
	for b in get_overlapping_bodies():
		if b == host or b is CharacterBody3D:
			continue
		var rb =  b as RigidBody3D
		if b is StaticBody3D or (rb != null and rb.freeze):
			touching_static = true
			continue
		if rb == null:
			continue
		var id =  rb.get_instance_id()
		var closing =  _closing(rb, hv)
		if _prev.has(id):
			var lost: float = _prev[id] - closing
			if lost >= MapSounds.COLLIDE_SILENT:
				_impact(rb, lost)
		seen[id] = closing
	_prev = seen
	if rigid != null:
		var speed =  hv.length()
		var lost =  _host_prev - speed
		if lost >= MapSounds.COLLIDE_SILENT and touching_static:
			_impact(null, lost)
		_host_prev = speed


func _impact(other: Node, lost: float) -> void :
	MapSounds.collided(host, other, lost)
	if host.has_method("sensed_impact"):
		host.call("sensed_impact", other, lost)


func _closing(rb: RigidBody3D, hv: Vector3) -> float:
	var rel =  rb.linear_velocity - hv
	var xf =  host.global_transform
	var p =  xf.affine_inverse() * rb.global_position
	var n =  p - p.clamp(box.position, box.end)
	if n.length_squared() < 1e-08:
		return rel.length()
	n = (xf.basis.inverse().transposed() * n).normalized()
	return maxf(0.0, - rel.dot(n))
