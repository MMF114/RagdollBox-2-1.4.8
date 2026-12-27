






class_name ImpactSound
extends Node


const QUIET_DB =  -18.0

const COOLDOWN =  0.08

var sound_id =  ""

var min_speed =  0.5

var full_speed =  4.0
var hits_left =  3

var _body: RigidBody3D
var _speed =  0.0
var _cool =  0.0


static func attach(body: RigidBody3D, id: String, silent_below: float, full_at: float, hits: int) -> ImpactSound:
	var s =  ImpactSound.new()
	s.name = "ImpactSound"
	s.sound_id = id
	s.min_speed = silent_below
	s.full_speed = full_at
	s.hits_left = hits
	body.add_child(s)
	return s


func _ready() -> void :
	_body = get_parent() as RigidBody3D
	if _body == null:
		push_warning("ImpactSound: parent is not a RigidBody3D")
		set_physics_process(false)
		return
	_body.contact_monitor = true
	_body.max_contacts_reported = maxi(_body.max_contacts_reported, 4)
	_body.body_entered.connect(_on_body_entered)


func _physics_process(dt: float) -> void :
	_cool = maxf(0.0, _cool - dt)
	_speed = _body.linear_velocity.length()


func _on_body_entered(_other: Node) -> void :
	if hits_left <= 0 or _cool > 0.0 or _speed < min_speed:
		return
	hits_left -= 1
	_cool = COOLDOWN
	var k =  clampf((_speed - min_speed) / maxf(full_speed - min_speed, 0.001), 0.0, 1.0)
	Sfx.play_at(_body, sound_id, lerpf(QUIET_DB, 0.0, k), "impact")
	NetItems.sound(_body, _body.global_position, sound_id, lerpf(QUIET_DB, 0.0, k), "impact")
