







































class_name PlayerAnim
extends RefCounted

enum State{GROUND, AIR, FALL, LAND, SWIM, PRONE, HARD, FLY, SLIDE, DANCE}



const PRONE_NONE =  0
const PRONE_DOWN =  1
const PRONE_LYING =  2
const PRONE_UP =  3



const PRONE_MOVING_ENTER =  0.12
const PRONE_MOVING_EXIT =  0.05
const PRONE_BACK_ENTER =  -0.1
const PRONE_BACK_EXIT =  -0.03




const PRONE_RATE_MAX =  1.3



const PRONE_SIDE_ENTER =  1.2
const PRONE_SIDE_EXIT =  0.8



const PRONE_SETTLE_DEG =  2.0
const PRONE_SETTLE_M =  0.005



const BLEND =  0.16











const BLEND_RATE =  540.0
const BLEND_MIN =  0.12
const BLEND_MAX =  0.34


const FALL_TRIGGER_T =  0.8
const FALL_TRIGGER_VY =  -0.75

const LAND_SOFT_VY =  4.0
const LAND_HARD_VY =  16.0
const LAND_MIN_TIME =  0.12

const LAND_SOFT_DIP =  0.1
const LEG_WALK_RATE =  9.0
const LEG_WALK_MIN =  0.002
const LEG_XFADE =  0.3
const LEG_DWELL =  0.1
const HARD_CLIP =  "land_hard"
const HARD_RELEASE_RISE =  0.5













const RATE_MIN =  0.5
const RATE_MAX =  1.0


const MIN_STRIDE =  0.05



const TREAD_IDLE_RATE =  0.8
const TREAD_RATE_PER_SPEED =  0.16
const TREAD_MAX_RATE =  1.0






const MOVING_ENTER =  0.35
const MOVING_EXIT =  0.15

const BACK_ENTER =  -0.45
const BACK_EXIT =  -0.1
const RUN_FWD_ENTER =  0.5
const RUN_FWD_EXIT =  0.3
const RUN_SWITCH_BAND =  0.25
const BRISK_ENTER =  1.2
const BRISK_EXIT =  1.05


const RATE_EPSILON =  0.05
const DANCE_DRIFT =  0.1

var state: int = State.GROUND

var _anim: AnimationPlayer


var _skel: Skeleton3D
var _clip: String = ""
var _prev_clip: String = ""
var _rate: float = 1.0


var _blend_left: float = 0.0

var _tracks: Dictionary = {}
var _moving: bool = false
var _backwards: bool = false
var _running: bool = false
var _fast: bool = false
var always_fast =  false
var seeked =  false
var dance_clip =  ""
var dance_time =  0.0
var dance_rate =  1.0
var remap =  {}
var mod_remap =  {}
var _brisk =  false
var _prone_moving: bool = false
var _prone_backwards: bool = false
var _prone_side: bool = false

var _settle: Dictionary = {}
var _prev_jumping: bool = false
var _airborne_t: float = 0.0
var _air_vy: float = 0.0
var _land_t: float = 0.0
var _land_dur: float = LAND_MIN_TIME
var _land_from: float = 0.0
var _land_to: float = 1.0

var _range_start: float = 0.0
var _range_soft: float = 0.5
var _range_end: float = 1.0

var _jump_takeoff: float = 0.0
var _jump_touchdown: float = 1.0
var _legs: LegWalk
var _fly: FlyPose
var swim: SwimPose
var swim_under =  false
var swim_power =  PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
var swim_exit =  -1.0
var _slide: SlidePose
var _leg_w: float = 0.0
var _leg_clip: String = ""
var _leg_t: float = 0.0
var _leg_prev: String = ""
var _leg_prev_t: float = 0.0
var _leg_mix: float = 1.0
var _leg_wait: float = 0.0
var _leg_handoff: bool = false
var _hard_clip: String = ""
var _hard_t: float = 0.0
var _hard_end: float = 0.0
var _hard_release: float = 0.0
var _hard_from: float = 0.0
enum Event{NONE, PRONE, ENTER_LYING, HARD_LAND, LAND, RELEASE_HARD, END_HARD}
var event_kind =  0
var event_serial =  0
var event_clip =  ""
var event_at =  0.0
const DIR_FWD =  [["walk", 0.0], ["dir_fl", 45.0], ["dir_l", 90.0], ["dir_fr", -45.0], ["dir_r", -90.0]]
const DIR_BACK =  [["back", 180.0], ["dir_bl", 135.0], ["dir_lb", 90.0], ["dir_br", -135.0], ["dir_rb", -90.0]]
const DIR_RUN_BACK =  [["rdir_b", 180.0], ["rdir_bl", 135.0], ["rdir_lb", 90.0], ["rdir_br", -135.0], ["rdir_rb", -90.0]]
const CDIR_FWD =  [["crouch", 0.0], ["cdir_fl", 45.0], ["cdir_l", 90.0], ["cdir_fr", -45.0], ["cdir_r", -90.0]]
const CDIR_BACK =  [["cdir_b", 180.0], ["cdir_bl", 135.0], ["cdir_lb", 90.0], ["cdir_br", -135.0], ["cdir_rb", -90.0]]
const DIR_SPAN =  45.0
const DIR_HOLD =  8.0
const DIR_FLIP =  18.0
const DIR_TURN =  360.0
const DIR_FLIP_BLEND =  0.32
var _dir: SkeletonModifier3D
var _turn: SkeletonModifier3D
var _ground: Node
var _dir_on =  false
var _dir_run =  false
var _dir_crouch =  false
var _dir_back =  0
var _dir_clip =  ""
var _dir_target =  0.0
var _dir_head =  0.0
var _dir_next =  ""
var _dir_mix =  0.0
var _dir_w =  0.0
var _blend_len =  0.0


func _init(player_anim: AnimationPlayer, skeleton: Skeleton3D = null, legs: LegWalk = null, 
		fly: FlyPose = null, slide: SlidePose = null, dir_blend: SkeletonModifier3D = null, 
		turn_feet: SkeletonModifier3D = null) -> void :
	_anim = player_anim
	_skel = skeleton
	_legs = legs
	_fly = fly
	_slide = slide
	_dir = dir_blend
	_turn = turn_feet
	_ground = skeleton.get_node_or_null("FootGround") if skeleton != null else null
	if _anim != null:

		_anim.speed_scale = 1.0
	_compute_land_range()
	_compute_jump_range()
	_level_jump_hips()










func update(dt: float, speed: float, grounded: bool, jumping: bool, 
		vertical_speed: float, crouched: bool, forward_speed: float, 
		injured: bool = false, running: bool = false, swimming: bool = false, 
		prone: int = PRONE_NONE, side_speed: float = 0.0, flying: bool = false, sliding: bool = false) -> void :
	if _anim == null or dt <= 0.0:
		return
	_update_core(dt, speed, grounded, jumping, vertical_speed, crouched, forward_speed, injured, running, swimming, 
		prone, side_speed, flying, sliding)
	_dir_apply(dt)
	_turn_apply()
	_ground_apply(grounded)


func _update_core(dt: float, speed: float, grounded: bool, jumping: bool, 
		vertical_speed: float, crouched: bool, forward_speed: float, 
		injured: bool, running: bool, swimming: bool, 
		prone: int, side_speed: float, flying: bool, sliding: bool) -> void :
	if _fly != null:
		_fly.on = flying
		_fly.forward = forward_speed
		_fly.side = side_speed
		_fly.up = vertical_speed
	if _slide != null:
		_slide.on = sliding and not flying and prone == PRONE_NONE
		_slide.speed = speed
	if swim != null:
		swim.on = swimming and not flying and prone == PRONE_NONE
		swim.forward = forward_speed
		swim.side = side_speed
		swim.up = vertical_speed
		swim.under = swim_under
		swim.power = swim_power
		swim.exit = swim_exit

	_blend_left = maxf(0.0, _blend_left - dt)
	_running = running and ((forward_speed > maxf(MOVING_ENTER, speed * RUN_FWD_ENTER)) if not _running
		else (forward_speed > maxf(MOVING_EXIT, speed * RUN_FWD_EXIT)))
	var run_mid =  (_root_speed("jog") + _root_speed("run")) * 0.5
	_fast = always_fast or ((speed > run_mid + RUN_SWITCH_BAND) if not _fast else (speed > run_mid - RUN_SWITCH_BAND))
	running = running or injured
	_moving = (speed > MOVING_ENTER) if not _moving else (speed > MOVING_EXIT)
	_brisk = (remap.has("walk_fast") or mod_remap.has("walk_fast")) and speed > _root_speed("walk") * (BRISK_EXIT if _brisk else BRISK_ENTER)
	_backwards = (forward_speed < BACK_ENTER) if not _backwards else (forward_speed < BACK_EXIT)
	_dir_pick(dt, forward_speed, side_speed, crouched, injured, running)

	if dance_clip != "" and _anim.has_animation(dance_clip):
		_legs_clear()
		state = State.DANCE
		_airborne_t = 0.0
		_air_vy = 0.0
		_prev_jumping = false
		_dance(dance_clip, dance_time)
		return
	if state == State.DANCE:
		state = State.GROUND



	if prone != PRONE_NONE:
		_legs_clear()
		state = State.PRONE
		_airborne_t = 0.0
		_air_vy = 0.0
		_prev_jumping = false
		if prone == PRONE_LYING:
			_prone_moving = (speed > PRONE_MOVING_ENTER) if not _prone_moving else (speed > PRONE_MOVING_EXIT)
			_prone_backwards = ((forward_speed < PRONE_BACK_ENTER) if not _prone_backwards
				else (forward_speed < PRONE_BACK_EXIT))
			var side =  absf(side_speed)
			var fwd =  absf(forward_speed)
			_prone_side = ((side > PRONE_MOVING_ENTER and side > fwd * PRONE_SIDE_ENTER) if not _prone_side
				else (side > PRONE_MOVING_EXIT and side > fwd * PRONE_SIDE_EXIT))
			var clip =  "prone_static"
			if _prone_moving:
				clip = "prone_crawl_back" if _prone_backwards else "prone_crawl"

			var names =  [clip, "prone_static"]
			if _prone_moving and _prone_side:
				names.push_front("prone_crawl_right" if side_speed > 0.0 else "prone_crawl_left")
			clip = _first_of(names)
			_play(clip, _rate_for(clip, speed, PRONE_RATE_MAX))

		return
	if state == State.PRONE:
		state = State.GROUND

	if sliding and not flying:
		_legs_clear()
		_airborne_t = 0.0
		_air_vy = 0.0
		_prev_jumping = false
		state = State.SLIDE
		if _slide == null:
			_play(_first_of(["crouch_still", "crouch"]), 1.0)
		return
	if state == State.SLIDE:
		state = State.GROUND

	if flying:
		_legs_clear()
		state = State.FLY
		_airborne_t = 0.0
		_air_vy = 0.0
		_prev_jumping = false
		_play(_first_of([PlayerAvatar.FLY_HOVER, "stand"]), 1.0)
		return
	if state == State.FLY:
		state = State.GROUND




	if swimming and _anim.has_animation("tread"):
		_legs_clear()
		state = State.SWIM
		_airborne_t = 0.0
		_air_vy = 0.0
		_prev_jumping = false
		_play(clip_for("tread"), clampf(TREAD_IDLE_RATE + speed * TREAD_RATE_PER_SPEED, 
			TREAD_IDLE_RATE, TREAD_MAX_RATE))
		return
	if state == State.SWIM:
		state = State.GROUND

	if state == State.HARD:
		_airborne_t = 0.0
		_air_vy = 0.0
		_hard_t += dt
		if grounded and not jumping and _hard_t < _hard_end:
			_prev_jumping = jumping
			_drive_legs(dt, speed, crouched, injured, running)
			return
		state = State.GROUND

	if grounded:
		_airborne_t = 0.0
	else:
		_airborne_t += dt
		_air_vy = minf(_air_vy, vertical_speed)

	if jumping and not _prev_jumping:
		_begin_jump()
	elif ( not jumping and not grounded and state == State.GROUND
			and _airborne_t >= FALL_TRIGGER_T and vertical_speed < FALL_TRIGGER_VY):
		state = State.FALL
	elif grounded and not jumping and (state == State.AIR or state == State.FALL):
		_begin_land()

	_prev_jumping = jumping

	match state:
		State.AIR:


			if _anim.current_animation_position >= _jump_touchdown:
				state = State.FALL
				_play(clip_for("fall"), 1.0)
		State.FALL:
			_play(clip_for("fall"), 1.0)
		State.LAND:
			_land_t += dt
			if _land_t >= _land_dur:
				state = State.GROUND
				var clip =  _move_clip(crouched, injured, running)
				if _moving and _leg_w > 0.0 and clip == _leg_clip:
					_start(clip, _rate_for(clip, speed), _blend_for(clip, _leg_t))
					_seek_now(_leg_t)
					_leg_handoff = true
				else:
					_play_ground(speed, crouched, injured, running)

		State.GROUND:
			_play_ground(speed, crouched, injured, running)

	_drive_legs(dt, speed, crouched, injured, running)


func _drive_legs(dt: float, speed: float, crouched: bool, injured: bool, running: bool) -> void :
	if _legs == null:
		return
	var want =  0.0
	if state == State.LAND and _moving:
		want = 1.0
		var clip =  _move_clip(crouched, injured, running)
		_leg_wait = _leg_wait + dt if clip != _leg_clip else 0.0
		if clip != _leg_clip and (_leg_wait >= LEG_DWELL or _leg_w <= 0.0 or _leg_clip == ""):
			_leg_wait = 0.0
			var old =  _clip_anim(_leg_clip)
			var nxt =  _clip_anim(clip)
			if _leg_w > 0.0 and old != null and nxt != null and old.length > 0.0:
				if _leg_mix >= 0.5:
					_leg_prev = _leg_clip
					_leg_prev_t = _leg_t
					_leg_mix = 1.0 - _leg_mix if _leg_mix < 1.0 else 0.0
				_leg_t = fposmod(_leg_t / old.length, 1.0) * nxt.length
			else:
				_leg_t = 0.0
				_leg_mix = 1.0
			_leg_clip = clip
	elif _leg_handoff:
		if _anim.current_animation == _leg_clip and _blend_left > 0.0:
			want = 1.0
		else:
			_leg_handoff = false
	var a =  _clip_anim(_leg_clip)
	if a == null:
		_legs_clear()
		return
	if state != State.LAND and _anim.current_animation == _leg_clip:
		_leg_t = _anim.current_animation_position
	elif a.length > 0.0:
		_leg_t = fposmod(_leg_t + dt * _rate_for(_leg_clip, speed), a.length)
	_leg_w += (want - _leg_w) * minf(1.0, LEG_WALK_RATE * dt)
	if want <= 0.0 and _leg_w < LEG_WALK_MIN:
		_leg_w = 0.0
	var pa =  _clip_anim(_leg_prev) if _leg_mix < 1.0 else null
	if pa != null and pa.length > 0.0:
		_leg_prev_t = fposmod(_leg_prev_t + dt * _rate_for(_leg_prev, speed), pa.length)
		_leg_mix = minf(1.0, _leg_mix + dt / LEG_XFADE)
	else:
		_leg_mix = 1.0
	_legs.clip = a
	_legs.time = _leg_t
	_legs.weight = _leg_w
	_legs.prev_clip = pa if _leg_mix < 1.0 else null
	_legs.prev_time = _leg_prev_t
	_legs.mix = _leg_mix


func _legs_clear() -> void :
	_leg_w = 0.0
	_leg_clip = ""
	_leg_prev = ""
	_leg_mix = 1.0
	_leg_handoff = false
	if _legs != null:
		_legs.weight = 0.0
		_legs.clip = null
		_legs.prev_clip = null


func _play_ground(speed: float, crouched: bool, injured: bool, running: bool) -> void :
	var clip =  _move_clip(crouched, injured, running)
	var k: Variant = _ground.get("stride") if _ground != null else null
	var sp =  speed / clampf(float(k), 0.4, 1.0) if k != null else speed
	_play(clip, _dir_rate(clip, sp) if _dir_on and _dir_member(clip) else _rate_for(clip, sp))













func _move_clip(crouched: bool, injured: bool, running: bool) -> String:
	if crouched:
		if _moving and _dir_on and _dir_clip != "":
			return _dir_clip
		return _first_of(["crouch", "walk"] if _moving else ["crouch_still", "crouch", "stand"])
	if not _moving:
		return _first_of(["stand"])
	if _dir_on and _dir_clip != "":
		return _dir_clip
	if _backwards:
		return _first_of(["injured_back", "back", "walk"] if injured else ["back", "walk"])
	if injured and running:
		return _first_of(["injured_run", "walk"])
	if _running:
		return _first_of(["run", "jog", "walk"] if _fast else ["jog", "run", "walk"])
	if _brisk:
		return _first_of(["walk_fast", "walk"])
	return _first_of(["walk"])




func _first_of(names: Array) -> String:
	for n in names:
		var m =  _mapped(str(n))
		if _anim.has_animation(m):
			return m
	return _clip


func _mapped(name: String) -> String:
	return str(mod_remap.get(name, remap.get(name, name)))


func clip_for(name: String) -> String:
	var m =  _mapped(name)
	return m if _anim != null and _anim.has_animation(m) else name









func _rate_for(clip: String, speed: float, rate_max: float = RATE_MAX) -> float:
	var a =  _clip_anim(clip)
	if a == null:
		return 1.0
	var stride: float = a.get_meta("root_speed", 0.0)
	if stride <= MIN_STRIDE:
		return 1.0
	return clampf(speed / stride, RATE_MIN, rate_max)




















func _play(clip: String, rate: float) -> void :
	if clip == "":
		return
	if clip == _clip and _anim.current_animation == clip and _anim.is_playing():
		if _blend_left <= 0.0 and absf(rate - _rate) >= RATE_EPSILON:
			_start(clip, rate, 0.0)
		return
	if _blend_left > 0.0 and _anim.is_playing():
		return
	if _dir_swap(clip):
		var swap_at =  _dir_map(_clip_anim(_clip), _clip_anim(clip), _anim.current_animation_position)
		_start(clip, rate, 0.0)
		_seek_now(swap_at)
		return
	var at =  _cycle_at(clip)
	var blend =  _blend_for(clip, at)
	var old_a =  _clip_anim(_clip)
	var new_a =  _clip_anim(clip)
	if (_dir_on and _dir_member(clip) and old_a != null and new_a != null and old_a.has_meta("dir") and not _dir_member(_clip)
			and absf(float(old_a.get_meta("dir"))) == 90.0 and absf(float(new_a.get_meta("dir"))) == 90.0
			and old_a.get_meta("dir_family", -1) != new_a.get_meta("dir_family", -1)):
		blend = maxf(blend, DIR_FLIP_BLEND)
	_start(clip, rate, blend)
	if at > 0.0:
		_seek_now(at)


func _dance(clip: String, t: float) -> void :
	var a =  _clip_anim(clip)
	if a == null or a.length <= 0.0:
		return
	var at =  fposmod(t, a.length)
	if clip != _clip or _anim.current_animation != clip or not _anim.is_playing():
		if _blend_left > 0.0 and _anim.is_playing():
			return
		_start(clip, dance_rate, _blend_for(clip, at))
		_seek_now(at)
		return
	if not is_equal_approx(_rate, dance_rate):
		_rate = dance_rate
		_anim.play(clip, 0.0, dance_rate)
		_seek_now(at)
		return
	if _blend_left > 0.0:
		return
	var d =  absf(_anim.current_animation_position - at)
	if minf(d, a.length - d) > DANCE_DRIFT:
		_seek_now(at)


func _cycle_at(clip: String) -> float:
	var from =  _clip_anim(_clip)
	var to =  _clip_anim(clip)
	if (_dir_on and from != null and to != null and from.has_meta("dir_steps") and to.has_meta("dir_steps")
			and _anim.current_animation == _clip and _anim.is_playing() and from.length > 0.0):
		return _dir_map(from, to, _anim.current_animation_position)
	if from == null or to == null or not from.has_meta("steps") or not to.has_meta("steps"):
		return 0.0
	if _anim.current_animation != _clip or not _anim.is_playing() or from.length <= 0.0:
		return 0.0
	return fposmod(_anim.current_animation_position / from.length, 1.0) * to.length


func _root_speed(clip: String) -> float:
	var a =  _clip_anim(_mapped(clip))
	return float(a.get_meta("root_speed", 0.0)) if a != null else 0.0




func _blend_for(clip: String, at: float) -> float:
	var gap =  _pose_gap(clip, at)
	if gap <= 0.0:
		return BLEND
	return clampf(gap / BLEND_RATE, BLEND_MIN, BLEND_MAX)






func _pose_gap(clip: String, at: float) -> float:
	var anim =  _clip_anim(clip)
	if _skel == null or anim == null:
		return 0.0
	var tracks: Dictionary = _rot_tracks(clip)
	var worst =  0.0
	var now: Array[Basis] = []
	var next: Array[Basis] = []
	now.resize(_skel.get_bone_count())
	next.resize(_skel.get_bone_count())
	for i in range(_skel.get_bone_count()):


		var par =  _skel.get_bone_parent(i)
		var l_now =  Basis(_skel.get_bone_pose_rotation(i))
		var l_next =  (Basis(anim.rotation_track_interpolate(tracks[i], at))
			if tracks.has(i) else _skel.get_bone_rest(i).basis.orthonormalized())
		now[i] = (now[par] * l_now) if par >= 0 else l_now
		next[i] = (next[par] * l_next) if par >= 0 else l_next
		worst = maxf(worst, rad_to_deg(now[i].get_rotation_quaternion().angle_to(
			next[i].get_rotation_quaternion())))
	return worst




func _rot_tracks(clip: String) -> Dictionary:
	if _tracks.has(clip):
		return _tracks[clip]
	var out =  {}
	var anim =  _clip_anim(clip)
	if anim != null and _skel != null:
		for tr in range(anim.get_track_count()):
			if anim.track_get_type(tr) != Animation.TYPE_ROTATION_3D:
				continue
			var path =  anim.track_get_path(tr)
			if path.get_subname_count() == 0:
				continue
			var idx =  _skel.find_bone(path.get_subname(0))
			if idx >= 0:
				out[idx] = tr
	_tracks[clip] = out
	return out


func _start(clip: String, rate: float, blend: float) -> void :
	_prev_clip = _clip
	_clip = clip
	_rate = rate
	_blend_left = blend
	_blend_len = blend
	_anim.play(clip, blend, rate)


func _turn_apply() -> void :
	if _turn == null:
		return
	var settled =  _blend_left <= 0.0 or _still_clip(_prev_clip)
	_turn.set("engaged", state == State.GROUND and not _moving and _anim.is_playing() and _still_clip(_clip) and settled)
	_turn.set("active_ms", Time.get_ticks_msec())


func _ground_apply(grounded: bool) -> void :
	if _ground == null:
		return
	_ground.set("engaged", grounded and (state == State.GROUND or state == State.LAND or state == State.HARD))
	_ground.set("active_ms", Time.get_ticks_msec())


func _still_clip(c: String) -> bool:
	return c != "" and (c == clip_for("stand") or c == clip_for("crouch_still"))


func _dir_list() -> Array:
	if _dir_crouch:
		return CDIR_BACK if _dir_back == 1 else CDIR_FWD
	if _dir_run:
		if _dir_back == 1:
			return DIR_RUN_BACK
		return [[_first_of(["run", "jog"] if _fast else ["jog", "run"]), 0.0], ["rdir_fl", 45.0], ["rdir_l", 90.0], 
			["rdir_fr", -45.0], ["rdir_r", -90.0]]
	return DIR_BACK if _dir_back == 1 else DIR_FWD


func _dir_angle(clip: String) -> float:
	for e in _dir_list():
		if str(e[0]) == clip:
			return float(e[1])
	return INF


func _dir_member(clip: String) -> bool:
	return _dir_angle(clip) != INF


func _dir_at(angle: float) -> String:
	for e in _dir_list():
		if absf(wrapf(float(e[1]) - angle, -180.0, 180.0)) < 1.0:
			return str(e[0])
	return ""


func _dir_td(a: Animation) -> float:
	var st: PackedFloat32Array = a.get_meta("dir_steps", PackedFloat32Array([0.0]))
	return st[0] if st.size() > 0 else 0.0


func _dir_map(from: Animation, to: Animation, t: float) -> float:
	if from == null or to == null or from.length <= 0.0 or to.length <= 0.0:
		return 0.0
	var u =  fposmod((t - _dir_td(from)) / from.length, 1.0)
	return fposmod(u * to.length + _dir_td(to), to.length)


func _dir_pick(dt: float, forward_speed: float, side_speed: float, crouched: bool, injured: bool, running: bool) -> void :
	_dir_run = (running and _anim.has_animation("rdir_l") and _anim.has_animation("rdir_b")
		and not mod_remap.has("run") and not mod_remap.has("jog"))
	_dir_crouch = (crouched and _anim.has_animation("cdir_l") and _anim.has_animation("cdir_lb")
		and not remap.has("crouch") and not mod_remap.has("crouch"))
	if crouched:
		_dir_on = _dir != null and _moving and _dir_crouch
	else:
		_dir_on = (_dir != null and _moving and not injured and ( not running or _dir_run)
			and not remap.has("walk") and not mod_remap.has("walk") and not mod_remap.has("back") and _anim.has_animation("dir_l") and _anim.has_animation("dir_lb"))
	if not _dir_on:
		_dir_clip = ""
		return
	var raw =  rad_to_deg(atan2( - side_speed, forward_speed))
	if _dir_clip == "":
		_dir_head = raw
	else:
		var step =  DIR_TURN * dt
		_dir_head = wrapf(_dir_head + clampf(wrapf(raw - _dir_head, -180.0, 180.0), - step, step), -180.0, 180.0)
	var th =  _dir_head
	var a =  absf(th)
	if _dir_clip == "":
		_dir_back = 1 if a > 91.0 else 0
	elif _dir_back == 0 and a > 90.0 + DIR_FLIP:
		_dir_back = 1
	elif _dir_back == 1 and a < 90.0 - DIR_FLIP:
		_dir_back = 0
	if _dir_back == 0:
		th = clampf(th, -90.0, 90.0)
	elif a < 90.0:
		th = 90.0 if th >= 0.0 else -90.0
	_dir_target = th
	var cur =  _dir_angle(_dir_clip)
	if cur != INF:
		var diff =  wrapf(th - cur, -180.0, 180.0)
		if absf(diff) > DIR_SPAN * 0.5 + DIR_HOLD:
			var nxt =  _dir_at(cur + signf(diff) * DIR_SPAN)
			if nxt != "":
				_dir_clip = nxt
		return
	var best =  ""
	var best_d =  INF
	for e in _dir_list():
		var d =  absf(wrapf(th - float(e[1]), -180.0, 180.0))
		if d < best_d:
			best_d = d
			best = str(e[0])
	_dir_clip = best


func _dir_swap(clip: String) -> bool:
	if not _dir_on or state != State.GROUND or _anim.current_animation != _clip or not _anim.is_playing():
		return false
	var a =  _dir_angle(clip)
	var b =  _dir_angle(_clip)
	if a == INF or b == INF:
		return false
	return absf(wrapf(a - b, -180.0, 180.0)) <= DIR_SPAN + 0.5


func _dir_rate(clip: String, speed: float) -> float:
	var a =  _clip_anim(clip)
	if a == null or a.length <= 0.0:
		return 1.0
	var b =  _clip_anim(_dir_next) if clip == _clip and _dir_next != "" else null
	var mix =  _dir_mix if b != null else 0.0
	var la =  a.length
	var sa =  float(a.get_meta("root_speed", 0.0)) * la
	var lb =  b.length if b != null else la
	var sb =  float(b.get_meta("root_speed", 0.0)) * lb if b != null else sa
	var cycle =  lerpf(la, lb, mix)
	var stride =  lerpf(sa, sb, mix)
	if stride <= MIN_STRIDE * la or cycle <= 0.0:
		return 1.0
	return clampf(speed / stride, RATE_MIN / cycle, RATE_MAX / cycle) * la


func _dir_apply(dt: float) -> void :
	if _dir == null:
		return
	var a =  _clip_anim(_clip)
	var fam =  (_dir_on and state == State.GROUND and _dir_member(_clip) and a != null
		and _anim.current_animation == _clip and a.length > 0.0)
	if not fam:
		_dir_next = ""
		_dir_mix = 0.0
		var fade =  maxf(_blend_len, BLEND_MIN)
		_dir_w = move_toward(_dir_w, 0.0, dt / fade)
		var held: Animation = _dir.get("clip")
		if held != null and _dir.get("anchor") != null:
			_dir.set("time", _dir.call("current_time"))
			_dir.set("anchor", null)
		if _dir_w <= 0.0:
			_dir.set("weight", 0.0)
			_dir.set("clip", null)
			return
		if held != null and held.length > 0.0:
			_dir.set("time", fposmod(float(_dir.get("time")) + dt * _rate, held.length))
		_dir.set("weight", _dir_w)
		return
	var diff =  wrapf(_dir_target - _dir_angle(_clip), -180.0, 180.0)
	var mix =  clampf(absf(diff) / DIR_SPAN, 0.0, 1.0)
	var nb =  _dir_at(_dir_angle(_clip) + signf(diff) * DIR_SPAN) if mix > 0.001 else ""
	var b =  _clip_anim(nb) if nb != "" else null
	if b == null or b.length <= 0.0:
		nb = ""
		mix = 0.0
	_dir_next = nb
	_dir_mix = mix
	var p =  1.0
	if _blend_left > 0.0 and _blend_len > 0.0:
		p = clampf(1.0 - _blend_left / _blend_len, 0.0, 1.0)
	if b != null:
		_dir.set("player", _anim)
		_dir.set("anchor", a)
		_dir.set("anchor_name", _clip)
		_dir.set("clip", b)
		_dir.set("time", _dir_map(a, b, _anim.current_animation_position))
	_dir_w = mix * p
	_dir.set("weight", _dir_w)






func _event(kind: int, clip: String = "", at: float = 0.0) -> void :
	event_kind = kind
	event_clip = clip
	event_at = at
	event_serial = (event_serial + 1) & 255


func replay_event(kind: int, clip: String, at: float) -> void :
	match kind:
		Event.PRONE:
			start_prone(clip, at)
		Event.ENTER_LYING:
			enter_lying(clip)
		Event.HARD_LAND:
			start_hard_land()
		Event.LAND:
			start_land()
		Event.RELEASE_HARD:
			release_hard()
		Event.END_HARD:
			end_hard_land()


func start_prone(clip: String, at: float = 0.0) -> void :
	if not _anim.has_animation(clip):
		return
	_event(Event.PRONE, clip, at)
	state = State.PRONE
	_start(clip, 1.0, _blend_for(clip, at))
	_seek_now(at)


func enter_lying(clip: String) -> void :
	_event(Event.ENTER_LYING, clip)
	state = State.PRONE
	_clip = clip
	_rate = 1.0
	_blend_left = 0.0
	_prone_moving = false
	_prone_backwards = false
	_prone_side = false



func clip_time() -> float:
	if _anim == null:
		return 0.0
	if _anim.is_playing() and _anim.current_animation == _clip:
		return _anim.current_animation_position
	return _clip_length(_clip)





func travel_at(clip: String, t: float) -> Vector3:
	var a =  _clip_anim(clip)
	if a == null or not a.has_meta("root_travel"):
		return Vector3.ZERO
	var tr: PackedVector3Array = a.get_meta("root_travel")
	if tr.is_empty():
		return Vector3.ZERO
	var f =  clampf(t / a.length, 0.0, 1.0) * float(tr.size() - 1)
	var i =  int(floor(f))
	var j =  mini(i + 1, tr.size() - 1)
	return tr[i].lerp(tr[j], f - float(i))



func hips_y_at(clip: String, t: float) -> float:
	var a =  _clip_anim(clip)
	if a == null:
		return 0.0
	for tr in range(a.get_track_count()):
		if (a.track_get_type(tr) == Animation.TYPE_POSITION_3D
				and str(a.track_get_path(tr)).ends_with(":mixamorig_Hips")):
			return a.position_track_interpolate(tr, t).y
	return 0.0




func time_at_hips(clip: String, height: float, rising: bool = false) -> float:
	var a =  _clip_anim(clip)
	if a == null:
		return 0.0
	var steps =  maxi(2, int(ceil(a.length * 60.0)))
	for k in range(steps + 1):
		var t =  a.length * float(k) / float(steps)
		var y =  hips_y_at(clip, t)
		if (y >= height) if rising else (y <= height):
			return t
	return a.length





func settle_time(clip: String) -> float:
	if _settle.has(clip):
		return _settle[clip]
	var a =  _clip_anim(clip)
	if a == null:
		return 0.0
	var tracks: Dictionary = _rot_tracks(clip)
	var end_y =  hips_y_at(clip, a.length)
	var end_tr =  travel_at(clip, a.length)
	var end_rot =  {}
	for i in tracks:
		end_rot[i] = a.rotation_track_interpolate(tracks[i], a.length)
	var steps =  maxi(2, int(ceil(a.length * 60.0)))
	var settled =  a.length
	for k in range(steps, -1, -1):
		var t =  a.length * float(k) / float(steps)
		if absf(hips_y_at(clip, t) - end_y) > PRONE_SETTLE_M:
			break
		if travel_at(clip, t).distance_to(end_tr) > PRONE_SETTLE_M:
			break
		var moving =  false
		for i in tracks:
			var q: Quaternion = a.rotation_track_interpolate(tracks[i], t)
			if rad_to_deg(q.angle_to(end_rot[i])) > PRONE_SETTLE_DEG:
				moving = true
				break
		if moving:
			break
		settled = t
	_settle[clip] = settled
	return settled








func _begin_jump() -> void :
	state = State.AIR
	_air_vy = 0.0
	if not _anim.has_animation("jump"):
		return
	_start("jump", 1.0, _blend_for("jump", _jump_takeoff))
	_seek_now(_jump_takeoff)




func _begin_land() -> void :
	state = State.LAND
	_land_t = 0.0
	_leg_w = 0.0
	_leg_handoff = false

	var impact =  clampf(( - _air_vy - LAND_SOFT_VY) / (LAND_HARD_VY - LAND_SOFT_VY), 0.0, 1.0)
	_land_from = _range_soft + (_range_start - _range_soft) * impact
	_land_to = _range_end
	_air_vy = 0.0

	var length =  _clip_length("land")
	var span =  maxf(0.0, _land_to - _land_from) * length
	_land_dur = maxf(LAND_MIN_TIME, span)

	_start("land", (span / _land_dur) if _land_dur > 0.0 else 1.0, 
		_blend_for("land", _land_from * length))
	_seek_now(_land_from * length)


func start_hard_land() -> void :
	_event(Event.HARD_LAND)
	state = State.HARD
	_hard_t = 0.0
	_air_vy = 0.0
	_airborne_t = 0.0
	_leg_handoff = false
	if _anim.has_animation(HARD_CLIP):
		_hard_clip = HARD_CLIP
		_hard_from = 0.0
		_hard_end = settle_time(HARD_CLIP)
		_hard_release = minf(_hard_end, _rise_time(HARD_CLIP, HARD_RELEASE_RISE))
		_start(HARD_CLIP, 1.0, _blend_for(HARD_CLIP, 0.0))
		_seek_now(0.0)
		return
	_hard_clip = "land"
	var length =  _clip_length("land")
	var from =  _range_start * length
	_hard_from = from
	_hard_end = maxf(LAND_MIN_TIME, length - from)
	_hard_release = _hard_end
	_start("land", 1.0, _blend_for("land", from))
	_seek_now(from)


func _rise_time(clip: String, rise: float) -> float:
	var a =  _clip_anim(clip)
	if a == null:
		return 0.0
	var steps =  maxi(2, int(ceil(a.length * 60.0)))
	var low_t =  0.0
	var low_y =  INF
	for k in range(steps + 1):
		var t =  a.length * float(k) / float(steps)
		var y =  hips_y_at(clip, t)
		if y < low_y:
			low_y = y
			low_t = t
	var target =  lerpf(low_y, hips_y_at(clip, a.length), rise)
	for k in range(steps + 1):
		var t =  a.length * float(k) / float(steps)
		if t >= low_t and hips_y_at(clip, t) >= target:
			return t
	return a.length


func start_land() -> void :
	_event(Event.LAND)
	if state == State.GROUND:
		_begin_land()


func hard_landing() -> bool:
	return state == State.HARD


func hard_locked() -> bool:
	return state == State.HARD and _hard_t < _hard_release


func release_hard() -> void :
	if state != State.HARD:
		return
	_event(Event.RELEASE_HARD)
	state = State.LAND
	_land_t = 0.0
	_land_dur = maxf(0.0, _hard_end - _hard_t)
	_leg_w = 0.0
	_leg_handoff = false


func hard_clip() -> String:
	return _hard_clip


func hard_time() -> float:
	return _hard_from + _hard_t


func end_hard_land() -> void :
	if state == State.HARD:
		_event(Event.END_HARD)
		state = State.GROUND
	_legs_clear()





func _compute_land_range() -> void :
	var y =  _hips_heights("land")
	if y.size() < 3:
		return
	var last =  y.size() - 1
	var stand_y: float = y[last]

	var low =  0
	for k in range(1, y.size()):
		if y[k] < y[low]:
			low = k

	var touch =  0
	while touch < low and y[touch] > stand_y:
		touch += 1

	var soft =  low
	while soft < last and stand_y - y[soft] > LAND_SOFT_DIP:
		soft += 1

	var span =  float(maxi(1, last))
	_range_start = float(touch) / span
	_range_soft = float(soft) / span
	_range_end = 1.0





func _compute_jump_range() -> void :
	var y =  _hips_heights("jump")
	if y.size() < 3:
		return
	var last =  y.size() - 1
	var stand_y: float = y[0]

	var peak =  0
	for k in range(y.size()):
		if y[k] > y[peak]:
			peak = k

	var takeoff =  0
	for k in range(peak + 1):
		if y[k] < y[takeoff]:
			takeoff = k

	var touchdown =  last
	for k in range(peak, y.size()):
		if y[k] <= stand_y:
			touchdown = k
			break

	var length =  _clip_length("jump")
	var span =  float(maxi(1, last))
	_jump_takeoff = float(takeoff) / span * length
	_jump_touchdown = float(touchdown) / span * length


func _level_jump_hips() -> void :
	var anim =  _clip_anim("jump")
	if anim == null:
		return
	for t in range(anim.get_track_count()):
		if anim.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not str(anim.track_get_path(t)).ends_with(":mixamorig_Hips"):
			continue
		var n =  anim.track_get_key_count(t)
		if n == 0:
			return
		var stand: float = (anim.track_get_key_value(t, 0) as Vector3).y
		for k in range(n):
			var v: Vector3 = anim.track_get_key_value(t, k)
			if v.y > stand:
				v.y = stand
				anim.track_set_key_value(t, k, v)
		return



func _hips_heights(clip: String) -> PackedFloat32Array:
	var out =  PackedFloat32Array()
	var anim =  _clip_anim(clip)
	if anim == null:
		return out
	for t in range(anim.get_track_count()):
		if anim.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not str(anim.track_get_path(t)).ends_with(":mixamorig_Hips"):
			continue
		for k in range(anim.track_get_key_count(t)):
			out.append((anim.track_get_key_value(t, k) as Vector3).y)
		return out
	return out


func _clip_anim(clip: String) -> Animation:
	if _anim == null or not _anim.has_animation(clip):
		return null
	return _anim.get_animation(clip)


func _clip_length(clip: String) -> float:
	var a =  _clip_anim(clip)
	return a.length if a != null else 1.0


func state_name() -> String:
	match state:
		State.SWIM: return "swim"
		State.AIR: return "air"
		State.FALL: return "fall"
		State.LAND: return "land legs=%.2f" % _leg_w
		State.HARD: return "hard:%s %.2f/%.2f free %.2f" % [_hard_clip, _hard_t, _hard_end, _hard_release]
		State.PRONE: return "prone:%s x%.2f" % [_clip, _rate]
		State.FLY: return "fly"
		State.SLIDE: return "slide:%s" % _clip
		State.DANCE: return "dance:%s %.2f" % [_clip, dance_time]
		_: return "ground:%s x%.2f" % [_clip, _rate]


func _seek_now(at: float) -> void :
	_anim.seek(at, true)
	seeked = true
