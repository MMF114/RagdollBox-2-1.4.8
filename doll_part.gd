




class_name DollPart
extends RigidBody3D

var ragdoll: Ragdoll
var part_name: String


func take_hit(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if ragdoll.is_free(part_name):
		if not ragdoll.replica and not freeze:
			var j =  minf(impulse, Ragdoll.GIB_HIT_DV * mass)
			apply_impulse(dir.normalized() * j, pos - global_position)
		return
	ragdoll.part_hit(self, pos, dir, impulse)


func take_explosion(ex: Explosion) -> void :
	if ragdoll.is_free(part_name):
		if ex.claim(self) and not ragdoll.replica and not freeze:
			apply_central_impulse(ex.body_velocity(global_position, ex.cover(self).k) * mass)
		return
	ragdoll.part_explosion(ex)
