class_name NpcVisualRate
extends RefCounted

const FULL_SHARE =  0.15
const FULL_KEEP =  0.8
const BODY_HEIGHT =  1.8
const RADIUS =  1.6
const OFF_SCREEN_TICKS =  2

static var forced_full =  false
static var defer_on =  true
static var _pf =  -1
static var _phys =  -1
static var _on_tick =  false
static var _free =  0
static var _avg =  1.0 / 60.0
static var _next_slot =  0
static var _flusher: Flusher

var npc: Npc
var throttled =  false
var due =  true
var dt =  0.0
var on_screen =  true
var _acc =  0.0
var _tick =  -1
var _ticks =  0
var _rel =  {}
var deferred =  false
var _slot =  0


class Flusher extends Node:
	var waiting: Array[NpcVisualRate] = []

	func _init() -> void :
		process_physics_priority = -2147483648

	func _physics_process(_d: float) -> void :
		if waiting.is_empty():
			return
		var list =  waiting.duplicate()
		waiting.clear()
		for vr in list:
			if vr.deferred and is_instance_valid(vr.npc) and vr.npc.is_inside_tree():
				vr._catch_up()


func _init(owner_npc: Npc) -> void :
	npc = owner_npc
	_slot = _next_slot
	_next_slot += 1


static func _clock(delta: float) -> void :
	var pf =  Engine.get_process_frames()
	if pf == _pf:
		return
	_pf = pf
	var phys =  Engine.get_physics_frames()
	_on_tick = phys != _phys
	_phys = phys
	_free = 0 if _on_tick else _free + 1
	_avg = lerpf(_avg, delta, 0.1)


static func _spare() -> int:
	return floori(1.0 / float(Engine.physics_ticks_per_second) / maxf(_avg, 0.0001)) - 1


func frame(delta: float) -> void :
	_clock(delta)
	var want =  _wanted()
	if want != throttled:
		_switch(want)
	if not throttled:
		due = true
		dt = delta
		return
	_acc += delta
	var f =  Engine.get_physics_frames()
	if _tick < 0:
		_tick = f
	elif f != _tick:
		_ticks += f - _tick
		_tick = f
	var seeked: bool = npc._walk != null and npc._walk.seeked
	due = seeked or _ticks >= (1 if on_screen else OFF_SCREEN_TICKS)
	if due and not seeked:
		var spare =  _spare()
		if _on_tick and spare >= 1 and not deferred and defer_on and Net.authority():
			_defer()
			return
		if deferred and not _on_tick and _free - 1 < _slot % spare if spare >= 1 else false:
			due = false
			return
	if not due:
		return
	deferred = false
	npc._unshift()
	dt = _acc
	_acc = 0.0
	_ticks = 0
	if seeked:
		npc._walk.seeked = false
		npc.avatar.anim.advance(delta)
	else:
		npc.avatar.anim.advance(dt)
	npc.avatar.skeleton.advance(dt)


func _defer() -> void :
	due = false
	deferred = true
	if _flusher == null or not is_instance_valid(_flusher):
		_flusher = Flusher.new()
		_flusher.name = "NpcVisualFlush"
		npc.get_tree().root.add_child.call_deferred(_flusher)
	_flusher.waiting.append(self)


func _catch_up() -> void :
	deferred = false
	npc._unshift()
	dt = _acc
	_acc = 0.0
	_ticks = 0
	npc.avatar.anim.advance(dt)
	npc.avatar.skeleton.advance(dt)
	if npc.hands != null and is_instance_valid(npc.hands):
		npc.hands._update_hands(dt)
		remember()


func remember() -> void :
	var a =  npc.avatar.global_transform.affine_inverse()
	_rel.clear()
	for w in npc.hands.weapons:
		if is_instance_valid(w) and w.visible:
			_rel[w] = a * w.global_transform


func carry() -> void :
	var a =  npc.avatar.global_transform
	for w: FPItem in _rel:
		if is_instance_valid(w) and w.visible:
			w.global_transform = a * (_rel[w] as Transform3D)


func _wanted() -> bool:
	if forced_full or not DollLod.on() or npc.avatar == null or npc.avatar.anim == null or npc.hands == null:
		return false
	if npc.controller == null or npc.controller.state != RagdollController.State.ANIMATED or npc.ragdoll.is_any_dynamic():
		return false
	if (Possession.live() and Possession.current.npc == npc) or ZombieGrapple.busy(npc) or ZombieMaul.busy(npc) or ChokeHold.of(npc) != null:
		return false
	var cam =  npc.get_viewport().get_camera_3d()
	if cam == null:
		return false
	var c =  npc.avatar.global_position + Vector3.UP
	on_screen = true
	for p in cam.get_frustum():
		if (p as Plane).distance_to(c) > RADIUS:
			on_screen = false
			break
	if not on_screen:
		return true
	if GameSettings.npc_step_pose:
		return true
	if cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return false
	var d =  cam.global_position.distance_to(c)
	return BODY_HEIGHT < FULL_SHARE * (1.0 if throttled else FULL_KEEP) * d * 2.0 * tan(deg_to_rad(cam.fov) * 0.5)


func _switch(want: bool) -> void :
	throttled = want
	deferred = false
	var anim =  npc.avatar.anim
	var skel =  npc.avatar.skeleton
	if want:
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
		_acc = 0.0
		_ticks = 0
		_tick = Engine.get_physics_frames()
		return
	if _acc > 0.0:
		anim.advance(_acc)
		skel.advance(_acc)
	_acc = 0.0
	_rel.clear()
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_IDLE
