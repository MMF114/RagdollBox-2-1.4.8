










class_name PlayerAudio
extends Node

const WADE_ONLY =  0.2
const LEFT_FOOT =  "mixamorig_LeftFoot"
const RIGHT_FOOT =  "mixamorig_RightFoot"
const STEP_MARGIN =  0.015


const STEP_MIN_SPEED =  0.5
const CROUCH_STEP_DB =  -6.0

const RUN_STEP_INTERVAL =  0.3

const STEP_SURFACES =  ["concrete", "wood", "metal"]


const LAND_MIN_SPEED =  2.5
const LAND_FULL_SPEED =  8.0
const LAND_QUIET_DB =  -6.0
const LAND_LOUD_DB =  4.0
const LAND_FEET_DB =  -3.0


const LAND_STEP_HOLD =  0.2

var player: Player


var _feet: Node3D
var _left =  -1
var _right =  -1

var _planted =  0
var _since_land =  1.0
var _since_step =  1.0
var _was_grounded =  true
var _was_jumping =  false
var _fall =  0.0
var _mark_clip =  ""
var _mark_t =  0.0


func _ready() -> void :
	_feet = Node3D.new()
	_feet.name = "Feet"
	player.add_child.call_deferred(_feet)
	_feet.position = Vector3(0.0, - Player.FOOT_DROP, 0.0)


func _process(dt: float) -> void :
	_since_land += dt
	_since_step += dt
	if player == null or player.avatar == null or player.avatar.skeleton == null:
		return
	if player.role == Player.Role.PUPPET:
		_puppet_air()
	var skel =  player.avatar.skeleton
	if _left < 0:
		_left = skel.find_bone(LEFT_FOOT)
		_right = skel.find_bone(RIGHT_FOOT)
		if _left < 0 or _right < 0:
			set_process(false)
			return

	var dy =  skel.get_bone_global_pose(_left).origin.y - skel.get_bone_global_pose(_right).origin.y
	var planted =  _planted
	if dy > STEP_MARGIN:
		planted = 1
	elif dy < - STEP_MARGIN:
		planted = -1
	var foot_down =  planted != _planted and _planted != 0
	_planted = planted
	var marked =  _marked_step()
	var sprint =  player.is_sprinting()
	if marked >= 0 and not sprint:
		if marked == 1 and _can_step():
			_since_step = 0.0
			_step()
		return
	if not (_since_step >= RUN_STEP_INTERVAL if sprint else foot_down) or not _can_step():
		return
	if sprint:
		if _since_step >= RUN_STEP_INTERVAL:


			var over =  _since_step - RUN_STEP_INTERVAL
			_since_step = over if over < dt else 0.0
			_step()
	elif foot_down:
		_since_step = 0.0
		_step(CROUCH_STEP_DB if player.crouching else 0.0)


func _marked_step() -> int:
	var ap =  player.avatar.anim
	if ap == null or not ap.is_playing() or not ap.has_animation(ap.current_animation):
		_mark_clip = ""
		return -1
	var a =  ap.get_animation(ap.current_animation)
	if not a.has_meta("steps"):
		_mark_clip = ""
		return -1
	var t =  ap.current_animation_position
	if ap.current_animation != _mark_clip:
		_mark_clip = ap.current_animation
		_mark_t = t
		return 0
	var hit =  false
	for s in a.get_meta("steps") as PackedFloat32Array:
		if (s > _mark_t and s <= t) if t >= _mark_t else (s > _mark_t or s <= t):
			hit = true
	_mark_t = t
	return 1 if hit else 0


func _can_step() -> bool:
	if player.is_down():
		return false
	return (player.grounded() and not player.in_water() and _since_land >= LAND_STEP_HOLD
		and player.anim_state().begins_with("ground") and player.debug_speed() >= STEP_MIN_SPEED)


func _step_id() -> String:
	var surface =  floor_surface()
	if not STEP_SURFACES.has(surface):
		surface = "concrete"
	return "foot_%s_%s" % ["run" if player.is_sprinting() else "walk", surface]


func _step(volume_db: float = 0.0) -> void :
	var at =  _feet.global_position if _feet != null and _feet.is_inside_tree() else player.global_position
	if not Waters.bodies.is_empty():
		var w =  Waters.body_at(at + Vector3.UP * 0.02)
		if w != null and w.surface_y() - at.y > 0.08:
			var wd =  w.surface_y() - at.y
			var top =  Vector3(at.x, w.surface_y(), at.z)
			WaterFX.splash_at(player, top, clampf(0.12 + wd * 0.25, 0.1, 0.4), Vector3.ZERO, WaterFX.Kind.STEP)
			_play("water_wade", volume_db + lerpf(-8.0, 0.0, clampf(wd / 0.6, 0.0, 1.0)))
			if wd > WADE_ONLY:
				return
	if MapSounds.trigger(floor_collider(), "step", at, "", volume_db):
		return
	_play(_step_id(), volume_db)



func floor_surface() -> String:
	var at =  _feet.global_position if _feet != null and _feet.is_inside_tree() else player.global_position
	return SurfaceFX.under_feet(at, floor_collider())


func floor_collider() -> Object:
	if player.role == Player.Role.PUPPET:
		var from =  player.global_position
		var q =  PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (Player.FOOT_DROP + 0.3))
		q.exclude = player.self_rids()
		var hit =  player.get_world_3d().direct_space_state.intersect_ray(q)
		return hit.collider if not hit.is_empty() else null
	for i in range(player.get_slide_collision_count()):
		var c =  player.get_slide_collision(i)
		if c.get_normal().dot(Vector3.UP) > 0.7:
			return c.get_collider()
	return null


func _puppet_air() -> void :
	var s =  player.puppet
	if s == null or not s.ready or player.is_down():
		_was_grounded = true
		_was_jumping = false
		_fall = 0.0
		return
	var on =  s.has(NetPuppetState.F_FLOOR)
	var jumping =  s.has(NetPuppetState.F_JUMPING)
	if jumping and not _was_jumping:
		jumped()
	_was_jumping = jumping
	if not on:
		_fall = maxf(_fall, - s.vy)
	elif not _was_grounded:
		landed(_fall)
		_fall = 0.0
	_was_grounded = on


func jumped() -> void :
	_play("char_jump_concrete")


func landed(speed: float) -> void :
	if speed < LAND_MIN_SPEED:
		return
	_since_land = 0.0
	var k =  clampf((speed - LAND_MIN_SPEED) / (LAND_FULL_SPEED - LAND_MIN_SPEED), 0.0, 1.0)
	var db =  lerpf(LAND_QUIET_DB, LAND_LOUD_DB, k)
	_play("char_land_concrete", db)
	var surface =  floor_surface()
	if not STEP_SURFACES.has(surface):
		surface = "concrete"
	_play("foot_run_" + surface, db + LAND_FEET_DB)
	_play("foot_run_" + surface, db + LAND_FEET_DB)


func _play(id: String, volume_db: float = 0.0) -> void :
	if _feet != null and _feet.is_inside_tree():
		Sfx.play_at(_feet, id, volume_db, "step")
