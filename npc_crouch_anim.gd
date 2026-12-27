class_name NpcCrouchAnim
extends RefCounted

const CLIPS =  {"hide": ["hide_in", "hide", "hide_out"], "squat": ["squat_in", "ground_squat", "squat_out"]}
const WALK_CLIPS =  ["squat_walk_start", "squat_walk", "squat_walk_stop"]
const WALK_JOIN =  0.66
const IN_BLEND =  0.16
const HOLD_BLEND =  0.08
const OUT_BLEND =  0.14
const SWAP_BLEND =  0.1
const WALK_BLEND =  0.06
const RELEASE =  0.06
const MOVE_AT =  0.7
const ENTER_SPEED =  0.5
const WALK_MIN =  0.25
const LOW_SLACK =  0.05

enum Phase{NONE, IN, HOLD, OUT, WALK_IN, WALK, WALK_OUT}

var npc: Npc
var kind =  ""
var phase =  Phase.NONE
var clip =  ""
var _walk_prev =  0.0


func _init(n: Npc) -> void :
	npc = n


func has(k: String) -> bool:
	var anim =  npc.avatar.anim
	for c in CLIPS[k]:
		if not anim.has_animation(c):
			return false
	return true


func can_walk() -> bool:
	var anim =  npc.avatar.anim
	for c in WALK_CLIPS:
		if not anim.has_animation(c):
			return false
	return kind == "squat" and (phase == Phase.HOLD or walking())


func reset() -> void :
	phase = Phase.NONE
	kind = ""
	clip = ""


func busy() -> bool:
	return phase == Phase.IN or (phase == Phase.OUT and _progress() < MOVE_AT)


func walking() -> bool:
	return phase == Phase.WALK_IN or phase == Phase.WALK or phase == Phase.WALK_OUT


func stop_travel() -> float:
	var a =  npc.avatar.anim.get_animation(WALK_CLIPS[2]) if npc.avatar.anim.has_animation(WALK_CLIPS[2]) else null
	if a == null or not a.has_meta("root_travel"):
		return 0.0
	var tr: PackedVector3Array = a.get_meta("root_travel")
	return tr[tr.size() - 1].z if not tr.is_empty() else 0.0


func walk_speed() -> float:
	if not walking():
		return 0.0
	var anim =  npc.avatar.anim
	if anim.current_animation != clip:
		return 0.0
	var a =  anim.get_animation(clip)
	if phase == Phase.WALK:
		return float(a.get_meta("root_speed", 0.0))
	if not a.has_meta("root_travel"):
		return 0.0
	var tr: PackedVector3Array = a.get_meta("root_travel")
	var n =  tr.size()
	if n < 2:
		return 0.0
	var f =  clampf(anim.current_animation_position / a.length * float(n - 1), 0.0, float(n - 2))
	var i =  int(f)
	return (tr[i + 1].z - tr[i].z) * float(n - 1) / a.length


func low_hips() -> float:
	var walk: PlayerAnim = npc._walk
	return walk.hips_y_at(walk.clip_for("crouch_still"), 0.0) if walk != null else 0.0


func hips_now() -> float:
	var anim =  npc.avatar.anim
	var walk: PlayerAnim = npc._walk
	if walk == null or anim.current_animation == "":
		return 0.0
	return walk.hips_y_at(anim.current_animation, anim.current_animation_position)


func low_now() -> bool:
	var y =  hips_now()
	return y > 0.0 and y <= low_hips() + LOW_SLACK


func update(want: String, move =  -1.0, low =  false) -> bool:
	if want != "" and not has(want):
		want = ""
	match phase:
		Phase.NONE:
			if want == "":
				return false
			_go(want, Phase.IN, _enter_at(want), IN_BLEND)
		Phase.IN:
			if want != kind:
				_go(kind, Phase.OUT, _matched(2, true), SWAP_BLEND)
			elif _left() <= 0.0:
				_go(kind, Phase.HOLD, 0.0, HOLD_BLEND)
		Phase.HOLD:
			if want != kind:
				_go(kind, Phase.OUT, 0.0, OUT_BLEND)
			elif move > WALK_MIN and can_walk():
				_walk(Phase.WALK_IN, 0.0, WALK_BLEND)
			elif npc.avatar.anim.current_animation != clip:
				_go(kind, Phase.HOLD, 0.0, HOLD_BLEND)
		Phase.OUT:
			if want == kind:
				_go(kind, Phase.IN, _matched(0, false), SWAP_BLEND)
			elif _left() <= RELEASE or (low and hips_now() >= low_hips()):
				reset()
				return false
		Phase.WALK_IN:
			if want != kind:
				reset()
				return false
			if _left() <= 0.0:
				var a =  npc.avatar.anim.get_animation(WALK_CLIPS[1])
				_walk(Phase.WALK, WALK_JOIN * a.length, 0.0)
		Phase.WALK:
			if want != kind:
				reset()
				return false
			var anim =  npc.avatar.anim
			var pos =  anim.current_animation_position if anim.current_animation == clip else 0.0
			var wrapped =  pos < _walk_prev
			_walk_prev = pos
			var a =  anim.get_animation(clip)
			var stride =  float(a.get_meta("root_speed", 0.0)) * a.length
			if wrapped and move < stop_travel() + stride * 0.5:
				_walk(Phase.WALK_OUT, pos, 0.0)
		Phase.WALK_OUT:
			if want != kind:
				reset()
				return false
			if _left() <= 0.0:
				_go(kind, Phase.HOLD, 0.0, HOLD_BLEND)
	return true


func _go(k: String, ph: Phase, at: float, blend: float) -> void :
	kind = k
	phase = ph
	clip = CLIPS[k][int(ph) - 1]
	var anim =  npc.avatar.anim
	anim.play(clip, blend)
	if at > 0.0:
		anim.seek(at, true)


func _walk(ph: Phase, at: float, blend: float) -> void :
	phase = ph
	clip = WALK_CLIPS[int(ph) - int(Phase.WALK_IN)]
	var anim =  npc.avatar.anim
	anim.play(clip, blend)
	if at > 0.0:
		anim.seek(at, true)
	_walk_prev = at


func _left() -> float:
	var anim =  npc.avatar.anim
	if anim.current_animation != clip or not anim.is_playing():
		return 0.0
	return anim.current_animation_length - anim.current_animation_position


func _progress() -> float:
	var anim =  npc.avatar.anim
	if anim.current_animation != clip or anim.current_animation_length <= 0.0:
		return 1.0
	return anim.current_animation_position / anim.current_animation_length


func _enter_at(k: String) -> float:
	if not low_now():
		return 0.0
	return (npc._walk as PlayerAnim).time_at_hips(CLIPS[k][0], hips_now(), false)


func _matched(to: int, rising: bool) -> float:
	var anim =  npc.avatar.anim
	var walk: PlayerAnim = npc._walk
	if walk == null or anim.current_animation != clip:
		return 0.0
	var y =  walk.hips_y_at(clip, anim.current_animation_position)
	return walk.time_at_hips(CLIPS[kind][to], y, rising)
