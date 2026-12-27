










class_name WeaponDef
extends RefCounted

const RIG_PATH =  "res://resources/weapons/rdb2_fp_rig.json"
const HAND_KEYS =  ["R", "L"]





const FORMAT_GUN =  "rdb2fp/1"
const FORMAT_THROWABLE =  "rdb2fp_throwable/1"
const FORMAT_REVOLVER =  "rdb2fp_revolver/1"
const FORMAT_TOOL =  "rdb2fp_tool/1"
const FORMAT_FISTS =  "rdb2fp_fists/1"
const FORMAT_MELEE =  "rdb2fp_melee/1"
const FORMAT_KNIFE =  "rdb2fp_knife/1"
const FORMAT_MED =  "rdb2fp_med/1"



const PART_KEYS =  ["Magazine", "Magazine_New", "Bolt", "Pin", "Pump", "Shell", "Shell_2", "ChargingHandle", "Arrow", "StringNock", "Barrels", "Lever", "Shroud"]
const MED_PART_KEYS =  ["Bottle", "Cap", "Pill_1", "Pill_2", "Roll", "Wrapper", "WrapperTop", "Case", "Lid", "Zip", "Syringe", "Plunger"]



const REVOLVER_PART_KEYS =  ["CylinderSwing", "Cylinder", "Ejector", "CylinderRelease", "Cases", 
	"Round_01", "Round_02", "Round_03", "Round_04", "Round_05", "Round_06", 
	"Round_New_01", "Round_New_02", "Round_New_03", "Round_New_04", "Round_New_05", "Round_New_06", 
	"Speedloader", "SpeedloaderKnob"]




const GUN_SOCKETS =  ["IK_Grip_R", "IK_Grip_L", "Socket_Eject", "FirePoint"]
const REVOLVER_SOCKETS =  ["IK_Grip_R", "IK_Grip_L", "FirePoint"]
const MELEE_SOCKETS =  ["IK_Grip_R", "IK_Grip_L"]
const TOOL_SOCKETS =  ["IK_Grip_R", "IK_Grip_L", "FirePoint", "Nozzle"]
const FP_KEYS =  ["IK_Hand_R", "IK_Hand_L", "IK_Pole_R", "IK_Pole_L"]

static var _rig: Dictionary = {}

var id: String
var sidecar: Dictionary
var fp_scene: PackedScene

var root_name: String


var rest: Dictionary = {}

var sockets: Dictionary = {}

var free_parts: Array = []
var _anims: Dictionary = {}
var _tracks: Dictionary = {}


static func rig() -> Dictionary:
	if _rig.is_empty():
		var f =  FileAccess.open(RIG_PATH, FileAccess.READ)
		if f == null:
			push_error("WeaponDef: cannot read %s" % RIG_PATH)
			return {}
		_rig = JSON.parse_string(f.get_as_text())
	return _rig


static func vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static var _scenes =  {}
static var _loaded =  {}
static var sources =  {}
static var keep_loaded =  not OS.has_feature("mobile")


static func trim() -> void :
	if keep_loaded:
		return
	_scenes.clear()
	_loaded.clear()


static func known(weapon_id: String) -> bool:
	if _loaded.has(weapon_id) or sources.has(weapon_id):
		return true
	if weapon_id == "" or weapon_id.length() > 48 or weapon_id.contains("/") or weapon_id.contains("\\") or weapon_id.contains(".."):
		return false
	return FileAccess.file_exists("res://resources/weapons/%s/%s.rdb2fp.json" % [weapon_id, weapon_id])


static func load_weapon(weapon_id: String) -> WeaponDef:
	var known: WeaponDef = _loaded.get(weapon_id)
	if known != null:
		return known._copy()
	var d =  WeaponDef.new()
	if not d._load(weapon_id):
		return null
	_loaded[weapon_id] = d._copy()
	return d


func _copy() -> WeaponDef:
	var d =  WeaponDef.new()
	d.id = id
	d.sidecar = sidecar.duplicate(true)
	d.fp_scene = fp_scene
	d.root_name = root_name
	d.rest = rest.duplicate(true)
	d.sockets = sockets.duplicate(true)
	d.free_parts = free_parts.duplicate()
	d._anims = _anims.duplicate()
	d._tracks = _tracks
	d.free_parts = free_parts.duplicate()
	return d


func _load(weapon_id: String) -> bool:
	id = weapon_id
	var src: Dictionary = sources.get(weapon_id, {})
	var dir =  str(src.get("dir", "res://resources/weapons/%s/" % weapon_id))
	var f =  FileAccess.open(str(src.get("sidecar", dir + "%s.rdb2fp.json" % weapon_id)), FileAccess.READ)
	if f == null:
		push_error("WeaponDef: no sidecar for %s" % weapon_id)
		return false
	sidecar = JSON.parse_string(f.get_as_text())
	if src.get("patch") is Dictionary:
		patch(sidecar, src.patch)
	if sidecar.get("format") not in [FORMAT_GUN, FORMAT_THROWABLE, FORMAT_REVOLVER, FORMAT_TOOL, FORMAT_FISTS, FORMAT_MELEE, FORMAT_KNIFE, FORMAT_MED]:
		push_error("WeaponDef: %s sidecar format %s" % [weapon_id, sidecar.get("format")])
		return false

	fp_scene = _scenes.get(weapon_id)
	if fp_scene == null:
		var fp =  str(src.get("fp", dir + str(sidecar.files.fp)))
		fp_scene = load(fp) as PackedScene if fp.begins_with("res://") else ModAssets.scene(fp)
		if fp_scene != null:
			_scenes[weapon_id] = fp_scene
	if fp_scene == null:
		push_error("WeaponDef: cannot load %s" % sidecar.files.fp)
		return false


	var inst =  fp_scene.instantiate()
	var fp_root =  inst.get_node_or_null("FP_Root") as Node3D
	if fp_root == null:
		push_error("WeaponDef: %s has no FP_Root" % sidecar.files.fp)
		inst.free()
		return false
	for c in fp_root.get_children():
		if c is Node3D and not str(c.name).begins_with("IK_"):
			root_name = c.name
	var weapon =  fp_root.get_node(root_name) as Node3D

	rest["weapon"] = weapon.transform
	for key in part_keys() + FP_KEYS:
		var n =  (fp_root.get_node_or_null(NodePath(key)) if key in FP_KEYS else _find(weapon, key)) as Node3D
		if n != null:
			rest[key] = n.transform
	for s in _socket_names():
		var n =  weapon.get_node_or_null(NodePath(s)) as Node3D
		if n == null:
			push_warning("WeaponDef: %s missing socket %s" % [weapon_id, s])
			continue
		sockets[s] = _local_to(weapon, n)

	var ap =  inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap != null:
		for clip in ap.get_animation_list():
			var anim =  ap.get_animation(clip)
			_anims[clip] = anim
			var map =  {}
			for i in anim.get_track_count():
				var path =  str(anim.track_get_path(i))
				var key =  _key_for_path(path)
				if key == "":
					continue
				if not rest.has(key):
					var fn =  weapon.get_node_or_null(NodePath(key)) as Node3D
					if fn == null:
						continue
					rest[key] = fn.transform
					free_parts.append(key)
				if not map.has(key):
					map[key] = {}
				match anim.track_get_type(i):
					Animation.TYPE_POSITION_3D:
						map[key]["pos"] = i
					Animation.TYPE_ROTATION_3D:
						map[key]["rot"] = i
					Animation.TYPE_SCALE_3D:
						if key in free_parts:
							map[key]["scl"] = i
			_tracks[clip] = map
	inst.free()

	if sidecar.get("format") in [FORMAT_GUN, FORMAT_REVOLVER] and sidecar.has("ads"):
		if not sidecar.has("clips"):
			sidecar.clips = {}
		for c: String in _anims:
			if not sidecar.clips.has(c) and not c.begins_with("_") and c != "RESET":
				sidecar.clips[c] = {"duration": (_anims[c] as Animation).length, "events": []}
	for clip in sidecar.clips:
		if not _anims.has(clip):
			push_error("WeaponDef: %s sidecar names clip '%s' the GLB does not have" % [weapon_id, clip])
			return false
		if not (sidecar.clips[clip] as Dictionary).has("events"):
			sidecar.clips[clip].events = []
		if not (sidecar.clips[clip] as Dictionary).has("duration"):
			sidecar.clips[clip].duration = (_anims[clip] as Animation).length
		(sidecar.clips[clip].events as Array).sort_custom( func(a, b): return a.t < b.t)
	return true




func _local_to(ancestor: Node3D, n: Node3D) -> Transform3D:
	var t =  Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != ancestor:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _key_for_path(path: String) -> String:
	var tail =  path.get_slice(":", 0)
	if tail == "FP_Root/" + root_name:
		return "weapon"
	for key in part_keys() + FP_KEYS:
		if tail.ends_with("/" + key):
			return key
	var pre =  "FP_Root/" + root_name + "/"
	if tail.begins_with(pre) and tail.length() > pre.length():
		return tail.substr(pre.length())
	return ""


static func patch(into: Dictionary, with: Dictionary) -> void :
	for k: Variant in with:
		var v: Variant = with[k]
		if v == null:
			into.erase(k)
		elif v is Dictionary and into.get(k) is Dictionary:
			patch(into[k], v)
		else:
			into[k] = (v as Dictionary).duplicate(true) if v is Dictionary else ((v as Array).duplicate(true) if v is Array else v)




func _find(under: Node, key: String) -> Node3D:
	var n =  under.get_node_or_null(NodePath(key)) as Node3D
	if n != null:
		return n
	for c in under.get_children():
		var hit =  _find(c, key)
		if hit != null:
			return hit
	return null


func is_throwable() -> bool:
	return sidecar.get("format") == FORMAT_THROWABLE


func is_revolver() -> bool:
	return sidecar.get("format") == FORMAT_REVOLVER


func is_pump() -> bool:
	return sidecar.get("mechanics", {}).get("action", "") == "pump"


func is_break() -> bool:
	return sidecar.get("mechanics", {}).get("action", "") == "break"


func is_bolt() -> bool:
	return sidecar.get("mechanics", {}).get("action", "") == "bolt"


func is_crossbow() -> bool:
	return sidecar.get("mechanics", {}).get("action", "") == "crossbow"






func is_melee() -> bool:
	return not is_throwable() and not is_tool() and not is_med() and not sidecar.has("ads")


func is_fists() -> bool:
	return sidecar.get("format") == FORMAT_FISTS


func is_knife() -> bool:
	return sidecar.get("format") == FORMAT_KNIFE


func is_club() -> bool:
	return is_knife() and bool(sidecar.get("blunt", false))


func is_tool() -> bool:
	return sidecar.get("format") == FORMAT_TOOL


func is_med() -> bool:
	return sidecar.get("format") == FORMAT_MED


func part_keys() -> Array:
	if is_med():
		return MED_PART_KEYS
	return PART_KEYS + REVOLVER_PART_KEYS if is_revolver() else PART_KEYS



func _socket_names() -> Array:
	if is_throwable() or is_fists() or is_med():
		return []
	if is_tool():
		return TOOL_SOCKETS
	if is_melee():
		return MELEE_SOCKETS
	var names =  REVOLVER_SOCKETS if is_revolver() else GUN_SOCKETS
	return names + [sidecar.ads.sight_node]


func has_clip(clip: String) -> bool:
	return sidecar.clips.has(clip) and _anims.has(clip)


func clip_duration(clip: String) -> float:
	return float(sidecar.clips[clip].duration)


func clip_events(clip: String) -> Array:
	return sidecar.clips[clip].events





func sample(clip: String, key: String, t: float) -> Transform3D:
	var base: Transform3D = rest.get(key, Transform3D.IDENTITY)
	var anim: Animation = _anims.get(clip)
	var map: Dictionary = _tracks.get(clip, {}).get(key, {})
	if anim == null or map.is_empty():
		return base
	t = clampf(t, 0.0, anim.length)
	var basis =  base.basis
	var origin =  base.origin
	if map.has("rot"):
		basis = Basis(anim.rotation_track_interpolate(map.rot, t))
	if map.has("pos"):
		origin = anim.position_track_interpolate(map.pos, t)
	if map.has("scl"):
		basis = basis.orthonormalized() * Basis.from_scale(anim.scale_track_interpolate(map.scl, t))
	return Transform3D(basis, origin)



func channel_float(clip: String, channel: String, t: float, fallback: float = 0.0) -> float:
	var keys: Array = _channel(clip, channel)
	if keys.is_empty():
		return fallback
	if t <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var span: float = b[0] - a[0]
			return lerpf(a[1], b[1], (t - a[0]) / span if span > 0.0 else 1.0)
	return keys[keys.size() - 1][1]




func channel_state(clip: String, channel: String, t: float, fallback: String) -> String:
	var keys: Array = _channel(clip, channel)
	var v =  fallback
	for k in keys:
		if k[0] <= t + 1e-06:
			v = k[1]
	return v



func _channel(clip: String, channel: String) -> Array:
	var data: Dictionary = sidecar.clips.get(clip, {})
	return (data.get("channels", {}) as Dictionary).get(channel, [])


func has_track(c: String, key: String) -> bool:
	return (_tracks.get(c, {}) as Dictionary).has(key)
