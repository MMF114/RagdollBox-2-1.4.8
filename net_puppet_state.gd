class_name NetPuppetState
extends RefCounted

const F_FLOOR =  1
const F_JUMPING =  2
const F_CROUCH =  4
const F_RUN =  8
const F_INJURED =  16
const F_SWIM =  32
const F_DOWN =  64
const F_ADS =  128
const F_EQUIPPED =  256
const F_WRAPPED =  512
const PRONE_SHIFT =  10
const F_AWAKE =  4096
const F_CAN_STAND =  8192
const F_FLY =  16384
const F_SLIDE =  32768

var pos =  Vector3.ZERO
var yaw =  0.0
var pitch =  0.0
var body_yaw =  0.0
var tilt =  Vector2.ZERO
var lean =  0.0
var speed =  0.0
var forward =  0.0
var side =  0.0
var vy =  0.0
var flags =  0
var prone =  0
var slot =  0
var clip_serial =  -1
var clip =  ""
var _seen_clip =  -1
var _seen_weapon: Object = null
var ev_kind =  0
var ev_serial =  -1
var ev_clip =  ""
var ev_at =  0.0
var ready =  false

var _seen_serial =  -1
var _shape =  -1
var _fly_from =  Vector3.INF
var _fly_v =  Vector3.ZERO


func has(f: int) -> bool:
	return flags & f != 0


func view(p: Player, _dt: float) -> void :
	if not ready:
		return
	p.global_position = pos
	p.yaw = yaw
	p.pitch = pitch
	p._body_yaw = body_yaw
	p._tilt = tilt
	p._tilt_want = tilt
	p.lean.amount = lean
	p.crouching = has(F_CROUCH)
	p.prone = prone
	p.sliding = has(F_SLIDE)
	if p.avatar.head_look != null:
		p.avatar.head_look.anchor = p._prone_k() if prone != Player.Prone.NONE else 0.0
	FPMed.match_wrap(p, has(F_WRAPPED))
	if slot >= 0 and slot < p.weapons.size() and p.weapons[slot] != p.weapon and p._switch_to != slot:
		p.select_weapon(slot)
	if p.weapon != null and p._switch_to < 0:
		if p.weapon.equipped != has(F_EQUIPPED):
			p.weapon.toggle_equip()
		p.weapon.ads = has(F_ADS)
		if p.weapon != _seen_weapon:
			_seen_weapon = p.weapon
			_seen_clip = clip_serial
		elif clip_serial != _seen_clip:
			_seen_clip = clip_serial
			if clip != "" and p.weapon.equipped:
				p.weapon.play_remote(clip)
		if clip == "" and p.weapon.is_inspecting():
			p.weapon.cancel_inspect()


func physics(p: Player, dt: float) -> void :
	if not ready:
		return
	var want =  Player.Shape.STAND
	if prone == Player.Prone.LYING:
		want = Player.Shape.PRONE
	elif has(F_CROUCH) or prone != Player.Prone.NONE:
		want = Player.Shape.CROUCH
	if want != _shape:
		_shape = want
		p._set_shape(want)
	elif want == Player.Shape.PRONE:
		p._shape.transform = p._prone_xform(body_yaw, tilt, Player.PRONE_RADIUS, 0.0)
	if ev_serial != _seen_serial:
		if _seen_serial >= 0:
			p._anim_sm.replay_event(ev_kind, ev_clip, ev_at)
		_seen_serial = ev_serial
	p._anim_running = has(F_RUN)
	p._anim_speed = speed
	p.injured = has(F_INJURED)
	var fwd =  forward
	var lat =  side
	var up =  vy
	if has(F_FLY) or has(F_SWIM):
		if _fly_from != Vector3.INF and dt > 0.0:
			_fly_v = _fly_v.lerp((pos - _fly_from) / dt, 1.0 - exp( - Player.ANIM_SMOOTH * dt))
		_fly_from = pos
		var b =  Basis(Vector3.UP, yaw)
		fwd = _fly_v.dot(b * Vector3.FORWARD)
		lat = _fly_v.dot(b * Vector3.RIGHT)
		up = _fly_v.y
	else:
		_fly_from = Vector3.INF
		_fly_v = Vector3.ZERO
	p.sliding = has(F_SLIDE)
	p._anim_sm.swim_under = has(F_SWIM) and Waters.depth_at(pos + Vector3(0.0, Player.FOOT_DROP, 0.0)) > 0.0
	p.feed_dance_anim()
	p._anim_sm.update(dt, speed, has(F_FLOOR) or has(F_FLY), has(F_JUMPING), up, has(F_CROUCH), fwd, 
		has(F_INJURED), has(F_RUN), has(F_SWIM), prone, lat, has(F_FLY), has(F_SLIDE))
