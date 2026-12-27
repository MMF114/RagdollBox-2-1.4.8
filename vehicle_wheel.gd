class_name VehicleWheel
extends RefCounted

const MF_B =  2.077
const MF_C =  1.4
const FLAT_DROP =  0.07

var name =  ""
var node: Node3D
var rest =  Vector3.ZERO
var hard =  Vector3.ZERO
var radius =  0.4
var width =  0.35
var front =  false
var left =  false
var driven =  false
var k =  0.0
var c_bump =  0.0
var c_reb =  0.0
var l_max =  0.0
var m_corner =  0.0
var length =  0.0
var comp =  0.0
var comp_prev =  0.0
var load =  0.0
var steer =  0.0
var spin =  0.0
var omega =  0.0
var grounded =  false
var point =  Vector3.ZERO
var normal =  Vector3.UP
var ground: Object
var surface =  1.0
var skid =  0.0
var slide_v =  0.0
var use =  0.0
var popped =  false
var hitbox: StaticBody3D
var deflate =  0.0
var land_speed =  0.0
var broken =  false


static func mf(s: float) -> float:
	return sin(MF_C * atan(MF_B * s))


func eff_radius() -> float:
	return radius - FLAT_DROP * deflate


func grip() -> float:
	return lerpf(1.0, 0.4, deflate)
