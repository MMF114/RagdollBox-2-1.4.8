class_name NpcPilot
extends RefCounted

const JUMP_BUF =  0.15
const TURN_RATE =  10.0

var move =  Vector2.ZERO
var run =  false
var crouch =  false
var rise =  false
var yaw =  0.0
var pitch =  0.0
var aim_at =  Vector3.INF
var instant =  true
var jump_t =  0.0
var prone_asked =  false


func jump() -> void :
	jump_t = JUMP_BUF


func clear() -> void :
	move = Vector2.ZERO
	run = false
	crouch = false
	rise = false
	jump_t = 0.0
	prone_asked = false
