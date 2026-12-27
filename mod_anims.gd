class_name ModAnims
extends RefCounted

const LIB =  &"mod"
const DIR =  "anims"
const EXTS =  ["glb", "gltf", "fbx"]
const BAKE_FPS =  30.0
const SECONDS_MAX =  120.0
const FILE_MAX =  20 * 1024 * 1024
const HIPS =  "mixamorig_Hips"
const BONE_PREFIX =  "mixamorig_"
const LOOP_TAG =  "@loop"

static var files =  {}
static var errors =  {}
static var lib: AnimationLibrary
static var _skel: Skeleton3D
static var _rest: Array[Basis] = []
static var _hips_y =  0.0
static var _prefix =  ""


static func use(list: Array) -> void :
	files.clear()
	errors.clear()
	if lib != null:
		for n in lib.get_animation_list():
			lib.remove_animation(n)
	for p: ModPack in list:
		for ext: String in EXTS:
			for rel in Mods.files(p, DIR, ext):
				var name =  rel.get_file().get_basename().validate_node_name().replace(".", "_")
				files["%s.%s" % [p.id, name]] = p.path(rel)


static func names_of(mod_id: String) -> Array:
	var out =  []
	var head =  mod_id + "."
	for k: String in files:
		if k.begins_with(head):
			out.append(k.substr(head.length()))
	out.sort()
	return out


static func key_of(mods: Array, name: String) -> String:
	var n =  name.trim_prefix("anims/").get_basename() if name.get_extension().to_lower() in EXTS else name.trim_prefix("anims/")
	n = n.validate_node_name().replace(".", "_")
	for m: String in mods:
		if files.has("%s.%s" % [m, n]):
			return "%s.%s" % [m, n]
	if files.has(name):
		return name
	return ""


static func resolve(mods: Array, name: String, anim: AnimationPlayer) -> String:
	if anim == null or name == "":
		return ""
	if anim.has_animation(name) and not name.begins_with(String(LIB) + "/"):
		return name
	var key =  key_of(mods, name.trim_prefix(String(LIB) + "/"))
	if key == "" or not ensure(key):
		return ""
	attach(anim)
	return "%s/%s" % [LIB, key]


static func short(clip: String) -> String:
	var head =  String(LIB) + "/"
	if not clip.begins_with(head):
		return clip
	var key =  clip.substr(head.length()).trim_suffix(LOOP_TAG)
	if key.begins_with(head.replace("/", "_")):
		key = key.substr(head.length())
	var dot =  key.find(".")
	return key.substr(dot + 1) if dot >= 0 else key


static func looped(anim: AnimationPlayer, clip: String) -> String:
	if anim == null or not anim.has_animation(clip):
		return clip
	var a =  anim.get_animation(clip)
	if a == null or a.loop_mode != Animation.LOOP_NONE:
		return clip
	if lib == null:
		lib = AnimationLibrary.new()
	var key =  clip.replace("/", "_") + LOOP_TAG
	if not lib.has_animation(key):
		var d =  a.duplicate() as Animation
		d.loop_mode = Animation.LOOP_LINEAR
		for m in a.get_meta_list():
			d.set_meta(m, a.get_meta(m))
		lib.add_animation(key, d)
	attach(anim)
	return "%s/%s" % [LIB, key]


static func attach(anim: AnimationPlayer) -> void :
	if anim == null or lib == null:
		return
	if not anim.has_animation_library(LIB):
		anim.add_animation_library(LIB, lib)


static func ensure(key: String) -> bool:
	if lib == null:
		lib = AnimationLibrary.new()
	if lib.has_animation(key):
		return true
	if errors.has(key) or not files.has(key):
		return false
	var a =  _bake(str(files[key]))
	if a == null:
		errors[key] = true
		return false
	lib.add_animation(key, a)
	return true


static func error_of(key: String) -> String:
	return str(errors.get(key, "")) if errors.get(key) is String else ""


static func _target() -> bool:
	if _skel != null:
		return true
	var ps =  load(PlayerAvatar.RIG_SCENE) as PackedScene
	var base =  load(PlayerAvatar.ANIM_LIBRARY) as AnimationLibrary
	if ps == null or base == null:
		return false
	var root =  ps.instantiate()
	_skel = _find(root, "Skeleton3D") as Skeleton3D
	if _skel == null:
		root.free()
		return false
	_skel.get_parent().remove_child(_skel)
	root.free()
	_rest.clear()
	for i in _skel.get_bone_count():
		_rest.append(_global_rest(_skel, i).basis)
	var hips =  _skel.find_bone(HIPS)
	_hips_y = _global_rest(_skel, hips).origin.y if hips >= 0 else 1.0
	for n in base.get_animation_list():
		var a =  base.get_animation(n)
		if a != null and a.get_track_count() > 0:
			var path =  str(a.track_get_path(0))
			if path.contains(":"):
				_prefix = path.get_slice(":", 0) + ":"
				break
	return _prefix != ""


static func _load_scene(file: String) -> Node:
	var f =  FileAccess.open(file, FileAccess.READ)
	if f == null or f.get_length() > FILE_MAX:
		return null
	var ext =  file.get_extension().to_lower()
	if ext != "fbx" and not ModAssets._plain_gltf(f.get_buffer(f.get_length()), file):
		return null
	f = null
	if ext == "fbx":
		if not ClassDB.class_exists(&"FBXDocument"):
			return null
		var fdoc: Object = ClassDB.instantiate(&"FBXDocument")
		var fstate: Object = ClassDB.instantiate(&"FBXState")
		if int(fdoc.call("append_from_file", file, fstate)) != OK:
			return null
		return fdoc.call("generate_scene", fstate) as Node
	var doc =  GLTFDocument.new()
	var state =  GLTFState.new()
	if doc.append_from_file(file, state) != OK:
		return null
	return doc.generate_scene(state)


static func _bake(file: String) -> Animation:
	if not _target():
		return null
	var src_root =  _load_scene(file)
	if src_root == null:
		return null
	var out =  _retarget(src_root)
	src_root.free()
	return out


static func _target_bone(name: String) -> int:
	var ti =  _skel.find_bone(name)
	if ti < 0 and not name.begins_with(BONE_PREFIX):
		ti = _skel.find_bone(BONE_PREFIX + name)
	if ti < 0 and name.contains("_"):
		ti = _skel.find_bone(BONE_PREFIX + name.get_slice("_", name.get_slice_count("_") - 1))
	return ti


static func _retarget(src_root: Node) -> Animation:
	var src_skel =  _find(src_root, "Skeleton3D") as Skeleton3D
	var src_ap =  _find(src_root, "AnimationPlayer") as AnimationPlayer
	if src_skel == null or src_ap == null:
		return null
	var clip =  _pick_clip(src_ap)
	if clip == "":
		return null
	var src_anim =  src_ap.get_animation(clip)
	var length =  minf(src_anim.length, SECONDS_MAX)
	var order: Array[int] = []
	var src_of =  {}
	var src_hips =  -1
	for si in src_skel.get_bone_count():
		var ti =  _target_bone(src_skel.get_bone_name(si))
		if ti < 0 or src_of.has(ti):
			continue
		order.append(ti)
		src_of[ti] = si
		if _skel.get_bone_name(ti) == HIPS:
			src_hips = si
	if order.size() < 8:
		return null
	order.sort()
	var tracks =  _bone_tracks(src_anim, src_skel)
	var scale =  1.0
	var hips_start =  Vector3.ZERO
	if src_hips >= 0:
		scale = _hips_y / maxf(_global_rest(src_skel, src_hips).origin.y, 1e-06)
		hips_start = _sample_pos(src_anim, tracks, src_hips, 0.0, src_skel.get_bone_rest(src_hips).origin)
	var anim =  Animation.new()
	anim.length = maxf(length, 0.05)
	var frames =  maxi(2, int(round(length * BAKE_FPS)) + 1)
	var rot_track =  {}
	for ti in order:
		var tr =  anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(tr, _prefix + _skel.get_bone_name(ti))
		rot_track[ti] = tr
	var pos_track =  -1
	if src_hips >= 0:
		pos_track = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(pos_track, _prefix + HIPS)
	var travel =  PackedVector3Array()
	for f in frames:
		var t =  length * float(f) / float(frames - 1)
		var g_src =  {}
		for si in src_skel.get_bone_count():
			var local =  _sample_rot(src_anim, tracks, si, t, src_skel.get_bone_rest(si).basis)
			var par =  src_skel.get_bone_parent(si)
			g_src[si] = ((g_src[par] as Basis) * local) if par >= 0 else local
		var g_tgt =  {}
		for ti in order:
			g_tgt[ti] = g_src[src_of[ti]] as Basis
		for ti in order:
			var par =  _skel.get_bone_parent(ti)
			var par_basis =  Basis.IDENTITY
			if par >= 0:
				par_basis = (g_tgt[par] as Basis) if g_tgt.has(par) else _rest[par]
			var local: Basis = par_basis.inverse() * (g_tgt[ti] as Basis)
			anim.rotation_track_insert_key(rot_track[ti], t, local.orthonormalized().get_rotation_quaternion())
		if pos_track >= 0:
			var hp =  _sample_pos(src_anim, tracks, src_hips, t, src_skel.get_bone_rest(src_hips).origin)
			anim.position_track_insert_key(pos_track, t, Vector3(0.0, hp.y * scale, 0.0))
			travel.append(Vector3(hp.x - hips_start.x, 0.0, hp.z - hips_start.z) * scale)
	var gone =  travel[travel.size() - 1] if travel.size() > 0 else Vector3.ZERO
	anim.set_meta("root_speed", Vector2(gone.x, gone.z).length() / maxf(length, 0.05))
	anim.set_meta("root_travel", travel)
	anim.loop_mode = Animation.LOOP_NONE
	return anim


static func _bone_tracks(anim: Animation, skel: Skeleton3D) -> Dictionary:
	var out =  {}
	for tr in anim.get_track_count():
		var kind =  anim.track_get_type(tr)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var path =  anim.track_get_path(tr)
		if path.get_subname_count() == 0:
			continue
		var idx =  skel.find_bone(path.get_subname(0))
		if idx < 0:
			continue
		if not out.has(idx):
			out[idx] = {}
		(out[idx] as Dictionary)["rot" if kind == Animation.TYPE_ROTATION_3D else "pos"] = tr
	return out


static func _sample_rot(anim: Animation, tracks: Dictionary, idx: int, t: float, fallback: Basis) -> Basis:
	var e: Dictionary = tracks.get(idx, {})
	if not e.has("rot"):
		return fallback.orthonormalized()
	return Basis(anim.rotation_track_interpolate(int(e.rot), t))


static func _sample_pos(anim: Animation, tracks: Dictionary, idx: int, t: float, fallback: Vector3) -> Vector3:
	var e: Dictionary = tracks.get(idx, {})
	if not e.has("pos"):
		return fallback
	return anim.position_track_interpolate(int(e.pos), t)


static func _pick_clip(ap: AnimationPlayer) -> String:
	var best =  ""
	var length =  0.0
	for n in ap.get_animation_list():
		var a =  ap.get_animation(n)
		if a == null or a.length <= 0.05:
			continue
		if n == "mixamo_com":
			return n
		if best == "" or a.length > length:
			best = n
			length = a.length
	return best


static func _global_rest(skel: Skeleton3D, idx: int) -> Transform3D:
	var t =  skel.get_bone_rest(idx)
	var p =  skel.get_bone_parent(idx)
	while p >= 0:
		t = skel.get_bone_rest(p) * t
		p = skel.get_bone_parent(p)
	t.basis = t.basis.orthonormalized()
	return t


static func _find(n: Node, cls: String) -> Node:
	var stack: Array[Node] = [n]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		if x.is_class(cls):
			return x
		for c in x.get_children():
			stack.append(c)
	return null
