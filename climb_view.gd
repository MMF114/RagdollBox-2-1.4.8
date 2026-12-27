class_name ClimbView
extends RefCounted

const GRAB_DB =  -10.0
const STEP_DB =  -8.0
const LAND_DB =  -12.0

var net_motion: ClimbMotion
var net_frame =  Transform3D.IDENTITY
var net_t =  0.0
var net_serial =  -1
var _sounds =  PackedFloat32Array()
var _sound_i =  0
var _kinds =  PackedByteArray()


static func write(w: NetWriter, run: ClimbRun, serial: int) -> void :
	if run == null:
		w.u8(0)
		return
	w.u8(1 + serial % 255)
	w.u8(clampi(roundi(run.t * 255.0), 0, 255))
	w.pos(run.frame.origin)
	w.angle(run.yaw())
	run.motion.write(w)


static func read(r: NetReader) -> Dictionary:
	var s =  r.u8()
	if s == 0:
		return {}
	var out =  {"serial": s, "t": r.u8() / 255.0, "lip": r.pos(), "yaw": r.angle()}
	out["motion"] = ClimbMotion.read(r)
	return out


func plan_sounds(m: ClimbMotion, from_t: float) -> void :
	_sounds = PackedFloat32Array()
	_kinds = PackedByteArray()
	_sound_i = 0
	if m.hands_on and m.from != ClimbMotion.From.WATER:
		_sounds.append(m.plant)
		_kinds.append(1)
	if m.over and m.from != ClimbMotion.From.WATER and m.step_t >= 0.0:
		_sounds.append(m.at(m.step_t))
		_kinds.append(0)
		if not m.falls():
			_sounds.append(m.at(0.84))
			_kinds.append(2)
	else:
		match m.tier:
			ClimbProbe.Tier.LOW:
				_sounds.append_array([m.at(0.42), m.at(0.84)])
			ClimbProbe.Tier.MID:
				_sounds.append_array([m.at(0.63), m.at(0.9)])
			_:
				_sounds.append_array([m.at(0.81), m.at(0.96)])
		_kinds.append_array([0, 2])
	while _sound_i < _sounds.size() and _sounds[_sound_i] < from_t - 0.001:
		_sound_i += 1


func tick_sounds(t: float, m: ClimbMotion, body: Object, at: Node3D) -> void :
	while _sound_i < _sounds.size() and t >= _sounds[_sound_i]:
		var last =  _kinds[_sound_i] == 2
		var grab =  _kinds[_sound_i] == 1
		_sound_i += 1
		var id =  "char_land_concrete" if last or grab else "foot_walk_%s" % surface(body)
		Sfx.play_at(at, id, LAND_DB if last else (GRAB_DB if grab else STEP_DB), "step")


static func surface(body: Object) -> String:
	var s =  SurfaceFX.of(body) if body != null and is_instance_valid(body) else SurfaceFX.DEFAULT
	return s if PlayerAudio.STEP_SURFACES.has(s) else "concrete"


func show(pose: ClimbPose, a: Dictionary, b: Dictionary, k: float, at: Node3D) -> void :
	if pose == null:
		return
	if a.is_empty():
		if net_motion != null and pose.on:
			var done =  net_t > 0.8
			pose.t = 1.0 if done else net_t
			pose.finish(ClimbPose.FADE_OUT if done else ClimbPose.ABORT_OUT)
		net_motion = null
		net_serial = -1
		return
	var t =  float(a.t)
	if not b.is_empty() and int(b.serial) == int(a.serial):
		t = lerpf(t, float(b.t), k)
	var dir =  Basis(Vector3.UP, float(a.yaw)) * Vector3.FORWARD
	net_frame = ClimbRun.frame_of(a.lip, dir)
	if int(a.serial) != net_serial or net_motion == null:
		net_serial = int(a.serial)
		net_motion = a.motion
		pose.begin(net_motion, net_frame, t)
		plan_sounds(net_motion, t - 0.05)
	net_t = t
	tick_sounds(t, net_motion, null, at)
	pose.smooth = false
	pose.frame = net_frame
	pose.t = t
	pose.t_prev = t


func showing(pose: ClimbPose) -> bool:
	return net_motion != null and net_t < 1.0 and pose != null and pose.on
