







class_name ViewShake
extends RefCounted

const ROLL =  0.2
const PITCH =  0.055
const YAW =  0.05

const LIFT =  0.035
const RATE_A =  27.0
const RATE_B =  16.3
const CUTOFF =  0.0008
const DECAY =  6.0
const MAX =  0.6

var amount =  0.0
var _t =  0.0


func add(a: float) -> void :
	amount = minf(MAX, amount + a)


func update(dt: float) -> void :
	amount *= exp( - DECAY * dt)
	if amount < CUTOFF:
		amount = 0.0
		_t = 0.0
	else:
		_t += dt


func pitch() -> float:
	return _wave(0.0) * PITCH


func yaw() -> float:
	return _wave(1.9) * YAW


func roll() -> float:
	return _wave(3.4) * ROLL


func lift() -> float:
	return _wave(5.1) * LIFT


func _wave(phase: float) -> float:
	if amount <= 0.0:
		return 0.0
	return (sin(_t * RATE_A + phase) * 0.68 + sin(_t * RATE_B + phase * 2.7) * 0.32) * amount
