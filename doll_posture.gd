








class_name DollPosture
extends RefCounted



var hold =  false



var flex =  0.0
var hip =  0.0

var neck =  0.0


var side =  0.0
var twist =  0.0


var knee =  0.0



var no_step =  0.0


var look =  Vector3.ZERO
var look_k =  0.0
var lean =  Vector3.ZERO


func active() -> bool:
	return hold or flex != 0.0 or hip != 0.0 or neck != 0.0 or side != 0.0 or twist != 0.0\
	or knee != 0.0 or look_k > 0.0 or no_step > 0.0 or lean != Vector3.ZERO


func clear() -> void :
	hold = false
	flex = 0.0
	hip = 0.0
	neck = 0.0
	side = 0.0
	twist = 0.0
	knee = 0.0
	no_step = 0.0
	look_k = 0.0
	lean = Vector3.ZERO
