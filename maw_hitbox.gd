class_name MawHitbox
extends StaticBody3D

var maw: PropMaw


func take_round(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if is_instance_valid(maw):
		maw.take_round(pos, dir, impulse)


func take_hit(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if is_instance_valid(maw):
		maw.take_hit(pos, dir, impulse)


func take_explosion(ex: Explosion) -> void :
	if is_instance_valid(maw):
		maw.take_explosion(ex)
