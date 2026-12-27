class_name VehicleHitbox
extends StaticBody3D

var car: Vehicle
var wheel =  -1


func take_round(pos: Vector3, dir: Vector3, impulse: float) -> void :
	if is_instance_valid(car) and car.damage != null and car.authority():
		car.damage.tire_hit(wheel, pos, dir, impulse)


func take_explosion(ex: Explosion) -> void :
	if is_instance_valid(car):
		car.take_explosion(ex)


func use(by: Node) -> void :
	if is_instance_valid(car):
		car.use(by)


func use_at(by: Node, at: Vector3) -> void :
	if is_instance_valid(car):
		car.use_at(by, at)
