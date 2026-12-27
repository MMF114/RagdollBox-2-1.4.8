class_name BodyLayers
extends SkeletonModifier3D

const PREFIX =  "mixamorig_"
const MASKS =  ["full", "upper", "lower", "arms", "left_arm", "right_arm", "head", "spine", "legs"]
const SUSPEND_FADE =  0.2
const WATCH_WAIT =  2.0
const LATE_ARM =  1
const LATE_HEAD =  2

static var live =  {}
static var _refs =  {}

var body: Node3D
var main: BodyLayers
var post: BodyLayers
var layers: Array[Layer] = []
var _late =  PackedByteArray()
var _susp =  1.0
var _follow =  false


class Layer:
	var key =  ""
	var clip =  ""
	var anim: Animation
	var mask_src: Variant = "full"
	var weight =  1.0
	var w =  0.0
	var blend =  0.2
	var speed =  1.0
	var loop =  false
	var hold =  false
	var additive =  false
	var ik =  false
	var t =  0.0
	var events: Array = []
	var stopping =  false
	var done =  false
	var fresh =  true
	var watch =  0
	var wait =  0.0
	var seen =  false
	var bones =  PackedInt32Array()
	var tracks =  PackedInt32Array()
	var ws =  PackedFloat32Array()
	var late =  PackedByteArray()
	var refs: Array[Quaternion] = []
	var pbones =  PackedInt32Array()
	var ptracks =  PackedInt32Array()
	var pws =  PackedFloat32Array()
	var prefs =  PackedVector3Array()

	func length() -> float:
		return anim.length if anim != null else 0.0


static func avatar_of(n: Node) -> PlayerAvatar:
	if n is Player:
		return (n as Player).avatar
	if n is TrainingDummy:
		return (n as TrainingDummy).avatar
	return null


static func of(n: Node, make: bool) -> BodyLayers:
	if n == null or not is_instance_valid(n):
		return null
	var iid =  n.get_instance_id()
	var have: Variant = live.get(iid)
	if have != null and is_instance_valid(have):
		return have as BodyLayers
	live.erase(iid)
	if not make:
		return null
	var av =  avatar_of(n)
	if av == null or av.skeleton == null or av.anim == null or av.head_look == null:
		return null
	var skel =  av.skeleton
	var bl =  BodyLayers.new()
	bl.name = "BodyLayers"
	bl.body = n as Node3D
	var tail =  BodyLayers.new()
	tail.name = "BodyLayersPost"
	tail.main = bl
	tail.set_process(false)
	bl.post = tail
	skel.add_child(bl)
	skel.move_child(bl, av.head_look.get_index())
	skel.add_child(tail)
	var last =  av.grapple_pose if av.grapple_pose != null else av.arm_ik
	if last != null and last.get_parent() == skel:
		skel.move_child(tail, last.get_index() + 1)
	live[iid] = bl
	return bl


static func _subtree(skel: Skeleton3D, root: int) -> Array[int]:
	var out: Array[int] = []
	if root < 0:
		return out
	for i in skel.get_bone_count():
		var b =  i
		while b >= 0 and b != root:
			b = skel.get_bone_parent(b)
		if b == root:
			out.append(i)
	return out


static func _bone(skel: Skeleton3D, name: String) -> int:
	var i =  skel.find_bone(name)
	if i < 0 and not name.begins_with(PREFIX):
		i = skel.find_bone(PREFIX + name)
	return i


static func bones_of(skel: Skeleton3D, name: String) -> Array[int]:
	var out: Array[int] = []
	match name:
		"full":
			for i in skel.get_bone_count():
				out.append(i)
			return out
		"upper":
			return _subtree(skel, _bone(skel, "Spine"))
		"lower":
			out.append(_bone(skel, "Hips"))
			out.append_array(_subtree(skel, _bone(skel, "LeftUpLeg")))
			out.append_array(_subtree(skel, _bone(skel, "RightUpLeg")))
			return out
		"legs":
			out.append_array(_subtree(skel, _bone(skel, "LeftUpLeg")))
			out.append_array(_subtree(skel, _bone(skel, "RightUpLeg")))
			return out
		"arms":
			out.append_array(_subtree(skel, _bone(skel, "LeftShoulder")))
			out.append_array(_subtree(skel, _bone(skel, "RightShoulder")))
			return out
		"left_arm":
			return _subtree(skel, _bone(skel, "LeftShoulder"))
		"right_arm":
			return _subtree(skel, _bone(skel, "RightShoulder"))
		"head":
			return _subtree(skel, _bone(skel, "Neck"))
		"spine":
			for b in ["Spine", "Spine1", "Spine2"]:
				var i =  _bone(skel, b)
				if i >= 0:
					out.append(i)
			return out
	var tree =  name.ends_with("*")
	var base =  name.trim_suffix("*")
	if DollGeometry.PARTS.has(base):
		base = str((DollGeometry.PARTS[base] as Dictionary).bone)
	var idx =  _bone(skel, base)
	if idx < 0:
		return out
	if tree:
		return _subtree(skel, idx)
	out.append(idx)
	return out


static func mask_of(skel: Skeleton3D, spec: Variant) -> Variant:
	var out =  PackedFloat32Array()
	out.resize(skel.get_bone_count())
	out.fill(0.0)
	if spec == null:
		spec = "full"
	if spec is String or spec is StringName:
		spec = [str(spec)]
	if spec is Array:
		if (spec as Array).is_empty():
			return "{}"
		for e: Variant in spec:
			var got =  bones_of(skel, str(e))
			if got.is_empty():
				return str(e)
			for b in got:
				out[b] = 1.0
		return out
	if spec is Dictionary:
		if (spec as Dictionary).is_empty():
			return "{}"
		for k: Variant in spec:
			var v: Variant = (spec as Dictionary)[k]
			if not (v is float or v is int):
				return "%s = %s" % [k, v]
			var got =  bones_of(skel, str(k))
			if got.is_empty():
				return str(k)
			for b in got:
				out[b] = clampf(float(v), 0.0, 1.0)
		return out
	return str(spec)


static func _map(skel: Skeleton3D, a: Animation) -> Dictionary:
	var iid =  a.get_instance_id()
	var have: Variant = _refs.get(iid)
	if have != null:
		return have
	var rot =  {}
	var pos =  {}
	for tr in a.get_track_count():
		var path =  a.track_get_path(tr)
		if path.get_subname_count() == 0:
			continue
		var b =  skel.find_bone(path.get_subname(0))
		if b < 0:
			continue
		match a.track_get_type(tr):
			Animation.TYPE_ROTATION_3D:
				rot[b] = tr
			Animation.TYPE_POSITION_3D:
				pos[b] = tr
	var out =  {"rot": rot, "pos": pos}
	if _refs.size() > 512:
		_refs.clear()
	_refs[iid] = out
	return out


func _ready() -> void :
	if main == null:
		tree_exiting.connect(_gone)


func _gone() -> void :
	if body != null and is_instance_valid(body) and live.get(body.get_instance_id()) == self:
		live.erase(body.get_instance_id())
	if post != null and is_instance_valid(post) and not post.is_queued_for_deletion():
		post.queue_free()


func _late_of(skel: Skeleton3D) -> PackedByteArray:
	if _late.size() == skel.get_bone_count():
		return _late
	_late.resize(skel.get_bone_count())
	_late.fill(0)
	for b in bones_of(skel, "arms"):
		_late[b] = LATE_ARM
	for b in bones_of(skel, "head"):
		_late[b] = LATE_HEAD
	return _late


func find(key: String) -> Layer:
	for l in layers:
		if l.key == key and l.watch == 0:
			return l
	return null


func count() -> int:
	var n =  0
	for l in layers:
		if l.key != "" and l.watch == 0:
			n += 1
	return n


func has_any(key: String) -> bool:
	for l in layers:
		if l.watch == 0 and l.key != "" and not l.stopping and (key == "" or l.key == key):
			return true
	return false


func _rows(l: Layer, mask: PackedFloat32Array) -> void :
	var skel =  get_skeleton()
	var late =  _late_of(skel)
	var m =  _map(skel, l.anim)
	l.bones = PackedInt32Array()
	l.tracks = PackedInt32Array()
	l.ws = PackedFloat32Array()
	l.late = PackedByteArray()
	l.refs.clear()
	l.pbones = PackedInt32Array()
	l.ptracks = PackedInt32Array()
	l.pws = PackedFloat32Array()
	l.prefs = PackedVector3Array()
	var rot: Dictionary = m.rot
	for b: int in rot:
		if b >= mask.size() or mask[b] <= 0.0:
			continue
		l.bones.append(b)
		l.tracks.append(int(rot[b]))
		l.ws.append(mask[b])
		l.late.append(1 if not l.ik and late[b] != 0 else 0)
		l.refs.append(l.anim.rotation_track_interpolate(int(rot[b]), 0.0).inverse())
	var pos: Dictionary = m.pos
	for b: int in pos:
		if b >= mask.size() or mask[b] <= 0.0:
			continue
		l.pbones.append(b)
		l.ptracks.append(int(pos[b]))
		l.pws.append(mask[b])
		l.prefs.append(l.anim.position_track_interpolate(int(pos[b]), 0.0))


func start(key: String, clip: String, o: Dictionary, at: float) -> bool:
	var av =  avatar_of(body)
	var skel =  get_skeleton()
	if av == null or skel == null or av.anim == null or not av.anim.has_animation(clip):
		return false
	var a =  av.anim.get_animation(clip)
	if a == null or a.length <= 0.0:
		return false
	var mask: Variant = mask_of(skel, o.get("mask", "full"))
	if not mask is PackedFloat32Array:
		return false
	var old =  find(key)
	var l =  old
	if old == null or old.clip != clip or old.stopping:
		l = Layer.new()
		l.key = key
		l.clip = clip
		l.anim = a
		if old != null:
			old.key = ""
			old.stopping = true
			old.blend = float(o.get("blend", old.blend))
			layers.insert(layers.find(old) + 1, l)
		else:
			layers.append(l)
	l.mask_src = o.get("mask", "full")
	l.weight = clampf(float(o.get("weight", 1.0)), 0.0, 1.0)
	l.blend = maxf(0.0, float(o.get("blend", 0.2)))
	l.speed = float(o.get("speed", 1.0))
	l.loop = bool(o.get("loop", false))
	l.hold = bool(o.get("hold", false))
	l.additive = bool(o.get("additive", false))
	l.ik = bool(o.get("ik", false))
	l.t = clampf(at, 0.0, a.length)
	l.done = false
	l.fresh = true
	if l.blend <= 0.0:
		l.w = l.weight
	_rows(l, mask as PackedFloat32Array)
	set_process(true)
	return true


func watch(clip: String, kind: int, events: Array) -> void :
	for l in layers:
		if l.watch > 0:
			layers.erase(l)
			break
	if events.is_empty():
		return
	var l =  Layer.new()
	l.key = "full"
	l.clip = clip
	l.watch = kind
	l.wait = WATCH_WAIT
	l.events = events
	l.t = 0.0
	l.fresh = true
	layers.append(l)
	set_process(true)


func stop(key: String, blend: Variant = null) -> void :
	for l in layers:
		if l.watch > 0:
			if key == "" or key == "full":
				l.stopping = true
				l.w = 0.0
			continue
		if l.key == "" or (key != "" and l.key != key):
			continue
		l.stopping = true
		if blend is float or blend is int:
			l.blend = maxf(0.0, float(blend))
		if l.blend <= 0.0:
			l.w = 0.0


func clear() -> void :
	layers.clear()
	_set_follow(false)


func rows() -> Array:
	var out =  []
	for l in layers:
		if l.watch > 0 or l.key == "":
			continue
		out.append({"layer": l.key, "clip": ModAnims.short(l.clip), "t": l.t, "length": l.length(), "weight": l.w * _susp, 
			"target": 0.0 if l.stopping else l.weight, "speed": l.speed, "loop": l.loop, "hold": l.hold, "additive": l.additive, 
			"ik": l.ik, "mask": l.mask_src, "stopping": l.stopping, "done": l.done})
	return out


func net_rows() -> Array:
	var out =  []
	for l in layers:
		if l.watch > 0 or l.key == "" or l.stopping:
			continue
		out.append([l.key, l.clip, {"mask": l.mask_src, "weight": l.weight, "blend": l.blend, "speed": l.speed, "loop": l.loop, 
			"hold": l.hold, "additive": l.additive, "ik": l.ik}, l.t])
	return out


func _suspended() -> bool:
	if Bodies.getting_up(body):
		return true
	if body is Player:
		return (body as Player).is_down()
	var td =  body as TrainingDummy
	if td == null:
		return true
	return td.is_down() or (td.ragdoll != null and td.ragdoll.net_driven)


func _set_follow(on: bool) -> void :
	if on == _follow:
		return
	_follow = on
	var rd =  Bodies.ragdoll_of(body) if body != null and is_instance_valid(body) else null
	if rd != null:
		rd.follow_layers = on


func _process(dt: float) -> void :
	if main != null or body == null or not is_instance_valid(body):
		return
	if layers.is_empty():
		_set_follow(false)
		set_process(false)
		return
	if Bodies.dead(body):
		var had =  has_any("")
		clear()
		if had:
			ModBodyAnim.cleared(body)
		return
	_susp = move_toward(_susp, 0.0 if _suspended() else 1.0, dt / SUSPEND_FADE)
	var fire =  []
	for l: Layer in layers.duplicate():
		if l.watch > 0:
			_tick_watch(l, dt, fire)
			continue
		var target =  0.0 if l.stopping else l.weight
		l.w = target if l.blend <= 0.0 else move_toward(l.w, target, dt / l.blend)
		if l.stopping and l.w <= 0.0:
			layers.erase(l)
			continue
		if _susp <= 0.0 or l.done:
			continue
		var length =  l.length()
		var prev =  l.t
		var nt =  l.t + dt * l.speed
		if l.loop and length > 0.0:
			_cross(l, prev, nt, length, fire)
			l.t = fposmod(nt, length)
		else:
			nt = clampf(nt, 0.0, length)
			_cross(l, prev, nt, length, fire)
			l.t = nt
			if (l.speed > 0.0 and nt >= length) or (l.speed < 0.0 and nt <= 0.0):
				l.done = true
				fire.append(["anim_end", {"clip": ModAnims.short(l.clip), "layer": l.key}])
				if not l.hold:
					l.stopping = true
		l.fresh = false
	var any =  false
	for l in layers:
		if l.watch == 0 and l.w > 0.0:
			any = true
	_set_follow(any and _susp > 0.0)
	for e: Array in fire:
		ModScripts.body_event(str(e[0]), body, e[1] as Dictionary)


func _cross(l: Layer, a: float, b: float, length: float, fire: Array) -> void :
	if l.events.is_empty() or (is_equal_approx(a, b) and not l.fresh):
		return
	var lo =  a - (0.0001 if l.fresh else 0.0)
	if b >= a:
		if b <= length or not l.loop:
			_fire_range(l, lo, b, fire)
		else:
			_fire_range(l, lo, length, fire)
			_fire_range(l, -0.0001, fposmod(b, length), fire)
	else:
		var hi =  a + (0.0001 if l.fresh else 0.0)
		if b >= 0.0 or not l.loop:
			_fire_back(l, b, hi, fire)
		else:
			_fire_back(l, 0.0, hi, fire)
			_fire_back(l, fposmod(b, length), length + 0.0001, fire)


func _fire_range(l: Layer, lo: float, hi: float, fire: Array) -> void :
	for e: Array in l.events:
		var t =  float(e[0])
		if t > lo and t <= hi:
			fire.append(["anim_event", {"layer": l.key, "clip": ModAnims.short(l.clip), "name": e[1], "t": t}])


func _fire_back(l: Layer, lo: float, hi: float, fire: Array) -> void :
	for i in range(l.events.size() - 1, -1, -1):
		var e: Array = l.events[i]
		var t =  float(e[0])
		if t >= lo and t < hi:
			fire.append(["anim_event", {"layer": l.key, "clip": ModAnims.short(l.clip), "name": e[1], "t": t}])


func _watch_time(l: Layer) -> float:
	if body is Player:
		var p =  body as Player
		if p.dance.active() and p.dance.index == Dances.MOD and p.dance.mod_clip == l.clip:
			return p.dance.t
		return -1.0
	var td =  body as TrainingDummy
	if td == null or td.mod_anim != l.clip:
		return -1.0
	var ap =  td.avatar.anim
	if ap.current_animation == l.clip:
		return ap.current_animation_position
	if ap.assigned_animation == l.clip and td.mod_anim_done:
		var a =  ap.get_animation(l.clip)
		return a.length if a != null else -1.0
	return -1.0


func _tick_watch(l: Layer, dt: float, fire: Array) -> void :
	if l.stopping:
		layers.erase(l)
		return
	var now =  _watch_time(l)
	if now < 0.0:
		l.wait -= dt
		if l.seen or l.wait <= 0.0:
			layers.erase(l)
		return
	if not l.seen:
		l.seen = true
		l.t = 0.0
	if now + 0.0001 < l.t:
		var av =  avatar_of(body)
		var a: Animation = av.anim.get_animation(l.clip) if av != null and av.anim.has_animation(l.clip) else null
		_fire_range(l, l.t, a.length if a != null else l.t, fire)
		_fire_range(l, -0.0001, now, fire)
	else:
		_fire_range(l, l.t - (0.0001 if l.fresh else 0.0), now, fire)
	l.fresh = false
	l.t = now


func _process_modification() -> void :
	var m =  main if main != null else self
	if m == null or not is_instance_valid(m):
		return
	var skel =  get_skeleton()
	if skel != null:
		m._apply(skel, main != null)


func _apply(skel: Skeleton3D, late: bool) -> void :
	if layers.is_empty() or _susp <= 0.0:
		return
	for l in layers:
		if l.watch > 0 or l.anim == null:
			continue
		var k0 =  l.w * _susp
		if k0 <= 0.0005:
			continue
		var a =  l.anim
		var t =  l.t
		for i in l.bones.size():
			if (l.late[i] == 1) != late:
				continue
			var b =  l.bones[i]
			var k =  k0 * l.ws[i]
			var q =  a.rotation_track_interpolate(l.tracks[i], t)
			var cur =  skel.get_bone_pose_rotation(b)
			if l.additive:
				skel.set_bone_pose_rotation(b, (cur * Quaternion.IDENTITY.slerp(l.refs[i] * q, k)).normalized())
			else:
				skel.set_bone_pose_rotation(b, cur.slerp(q, k).normalized())
		if late:
			continue
		for i in l.pbones.size():
			var b =  l.pbones[i]
			var k =  k0 * l.pws[i]
			var p =  a.position_track_interpolate(l.ptracks[i], t)
			var cur =  skel.get_bone_pose_position(b)
			if l.additive:
				skel.set_bone_pose_position(b, cur + (p - l.prefs[i]) * k)
			else:
				skel.set_bone_pose_position(b, cur.lerp(p, k))
