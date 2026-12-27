class_name PoseFade
extends SkeletonModifier3D

var record =  false
var _rot: Array[Quaternion] = []
var _pos: Array[Vector3] = []
var _have =  false
var _from_rot: Array[Quaternion] = []
var _from_pos: Array[Vector3] = []
var _xf =  Transform3D.IDENTITY
var _from_xf =  Transform3D.IDENTITY
var _roots: Array[int] = []
var _t =  0.0
var _len =  0.0


func fade(dur: float) -> void :
	if not _have or dur <= 0.0:
		return
	_from_rot = _rot.duplicate()
	_from_pos = _pos.duplicate()
	_from_xf = _xf
	_t = 0.0
	_len = dur


func fading() -> bool:
	return _len > 0.0


func _process_modification_with_delta(delta: float) -> void :
	var sk =  get_skeleton()
	if sk == null:
		return
	var n =  sk.get_bone_count()
	if _len > 0.0:
		_t += delta
		var k =  smoothstep(0.0, 1.0, _t / _len)
		if k >= 1.0 or _from_rot.size() != n:
			_len = 0.0
		else:
			var m =  sk.global_transform.affine_inverse() * _from_xf
			var mq =  m.basis.get_rotation_quaternion()
			for i in n:
				var fr =  _from_rot[i]
				var fp =  _from_pos[i]
				if _roots.has(i):
					fr = mq * fr
					fp = m * fp
				sk.set_bone_pose_rotation(i, fr.slerp(sk.get_bone_pose_rotation(i), k))
				sk.set_bone_pose_position(i, fp.lerp(sk.get_bone_pose_position(i), k))
	if not record and _len <= 0.0:
		_have = false
		return
	if _rot.size() != n:
		_rot.resize(n)
		_pos.resize(n)
		_roots.clear()
		for i in n:
			if sk.get_bone_parent(i) < 0:
				_roots.append(i)
	_xf = sk.global_transform
	for i in n:
		_rot[i] = sk.get_bone_pose_rotation(i)
		_pos[i] = sk.get_bone_pose_position(i)
	_have = true
