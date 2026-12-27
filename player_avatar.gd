













class_name PlayerAvatar
extends Node3D



const RIG_SCENE =  "res://resources/animation/player/Ready Idle.fbx"
const ANIM_LIBRARY =  "res://resources/animation/player_anims.res"
const DirBlend =  preload("res://scripts/player/dir_blend.gd")
const TurnFeet =  preload("res://scripts/player/turn_feet.gd")
const FootGround =  preload("res://scripts/player/foot_ground.gd")
const GetupGround =  preload("res://scripts/player/getup_ground.gd")



const FP_HIDDEN_PARTS =  ["head", "neck"]


const EYE_IN_HEAD =  Vector3(0.0, 0.152, 0.145)

const HEAD_BONE =  "mixamorig_Head"
const HIPS_BONE =  "mixamorig_Hips"
const FLY_HOVER =  "fly/hover"




const DOLL_COLORS =  {
	"skin": Color8(230, 195, 156), 
	"shirt": Color8(154, 160, 166), 
	"shirtD": Color8(135, 141, 147), 
	"pants": Color8(65, 70, 77), 
	"shoe": Color8(83, 56, 31), 
	"glove": Color8(51, 41, 31), 
}

const DEFAULT_APPEARANCE =  Appearance.DEFAULT

const LOOK_KIND =  {"pelvis": 1, "waist": 2, "chestL": 3, "chestU": 4, "neck": 5, "head": 6, 
	"uarmL": 7, "uarmR": 7, "farmL": 8, "farmR": 8, "handL": 9, "handR": 9, 
	"thighL": 10, "thighR": 10, "shinL": 11, "shinR": 11, "footL": 12, "footR": 12}




const SLEEVE_FAT =  1.075
const SUIT_PRINT =  preload("res://resources/model/look/ragdollbox_print.png")
const SUIT_BONES =  preload("res://resources/model/look/skeleton_print.png")

var skeleton: Skeleton3D
var anim: AnimationPlayer
var head_look: SkeletonModifier3D
var arm_ik: SkeletonModifier3D
var grapple_pose: GrapplePose
var pose_fade: PoseFade
var leg_walk: LegWalk
var dir_blend: SkeletonModifier3D
var turn_feet: SkeletonModifier3D
var foot_ground: SkeletonModifier3D
var getup_ground: GetupGround
var fly_pose: FlyPose
var clutch_lean: ClutchLean
var pickup_pose: PickupPose
var swim_pose: SwimPose
var slide_pose: SlidePose
var seat_pose: SeatPose
var climb_pose: ClimbPose
var car_transit: CarTransit

var face: DollFace




var wounds: DollWounds
var gore: DollGore
var appearance: Dictionary = Appearance.DEFAULT.duplicate()
var _palette: Dictionary = {}
var _palette_of: Dictionary = {}
var _palette_hash =  0





var report: Dictionary = {"rig": false, "skeleton": false, "bones": 0, "parts": 0, 
	"clips": 0, "error": ""}

var _parts: Dictionary = {}
var _head_idx: int = -1
var _hips_idx: int = -1
var _hips_posed =  Vector3.ZERO
var _hips_posed_ok =  false


var _head_attach: BoneAttachment3D
var _fp_hidden: bool = false
var _blood_hidden =  false
var _acc_nodes: Array[MeshInstance3D] = []
var _armor_nodes: Array[MeshInstance3D] = []
var _gear_nodes: Array[MeshInstance3D] = []
const HELMET_HIDES =  ["hat", "whole"]
static var _tint_cache =  {}


func _ready() -> void :
	_build()





func _process(_dt: float) -> void :
	if gore != null:
		gore.poll()


static var _bare_rig: PackedScene


static func _rig_scene() -> PackedScene:
	if _bare_rig != null:
		return _bare_rig
	var ps =  load(RIG_SCENE) as PackedScene
	if ps == null:
		return null
	var raw =  ps.instantiate()
	var stack: Array[Node] = [raw]
	var doomed: Array[Node] = []
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n != raw and (n is AnimationPlayer or n is MeshInstance3D):
			doomed.append(n)
			continue
		n.scene_file_path = ""
		if n != raw:
			n.owner = raw
		for c in n.get_children():
			stack.append(c)
	for n in doomed:
		n.get_parent().remove_child(n)
		n.free()
	var bare =  PackedScene.new()
	if bare.pack(raw) == OK:
		_bare_rig = bare
	raw.free()
	return _bare_rig if _bare_rig != null else ps


func _build() -> void :
	var ps =  _rig_scene()
	if ps == null:
		report["error"] = "cannot load " + RIG_SCENE
		push_error("PlayerAvatar: cannot load %s" % RIG_SCENE)
		return
	report["rig"] = true
	var rig =  ps.instantiate()
	rig.name = "Rig"
	add_child(rig)




	var stack: Array[Node] = [rig]
	var doomed: Array[Node] = []
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Skeleton3D:
			skeleton = n
		elif n is AnimationPlayer or n is MeshInstance3D:
			doomed.append(n)
		for c in n.get_children():
			stack.append(c)

	for n in doomed:
		n.get_parent().remove_child(n)
		n.queue_free()

	if skeleton == null:
		report["error"] = "no Skeleton3D in " + RIG_SCENE
		push_error("PlayerAvatar: no Skeleton3D in %s" % RIG_SCENE)
		return
	report["skeleton"] = true
	report["bones"] = skeleton.get_bone_count()
	_head_idx = skeleton.find_bone(HEAD_BONE)

	_build_parts()
	report["parts"] = _parts.size()

	anim = AnimationPlayer.new()
	anim.name = "Anim"
	add_child(anim)



	anim.root_node = anim.get_path_to(rig)
	var lib =  load(ANIM_LIBRARY) as AnimationLibrary
	if lib == null:
		report["error"] = "cannot load " + ANIM_LIBRARY
		push_error("PlayerAvatar: cannot load %s -- run tools/build_player_anims.gd" % ANIM_LIBRARY)
	else:
		anim.add_animation_library("", lib)
		report["clips"] = lib.get_animation_list().size()

	dir_blend = pose_modifier("DirBlend", Native.pose)
	skeleton.add_child(dir_blend)

	turn_feet = pose_modifier("TurnFeet", Native.pose)
	skeleton.add_child(turn_feet)

	foot_ground = pose_modifier("FootGround", Native.pose)
	skeleton.add_child(foot_ground)
	getup_ground = GetupGround.new()
	getup_ground.name = "GetupGround"
	skeleton.add_child(getup_ground)

	fly_pose = FlyPose.new()
	fly_pose.name = "FlyPose"
	skeleton.add_child(fly_pose)
	swim_pose = SwimPose.new()
	swim_pose.name = "SwimPose"
	skeleton.add_child(swim_pose)

	slide_pose = SlidePose.new()
	slide_pose.name = "SlidePose"
	skeleton.add_child(slide_pose)
	seat_pose = SeatPose.new()
	seat_pose.name = "SeatPose"
	skeleton.add_child(seat_pose)
	car_transit = CarTransit.new()
	car_transit.name = "CarTransit"
	skeleton.add_child(car_transit)
	var slide_audio =  SlideAudio.new()
	slide_audio.name = "SlideAudio"
	slide_audio.pose = slide_pose
	add_child(slide_audio)

	leg_walk = LegWalk.new()
	leg_walk.name = "LegWalk"
	skeleton.add_child(leg_walk)

	climb_pose = ClimbPose.new()
	climb_pose.name = "ClimbPose"
	skeleton.add_child(climb_pose)

	clutch_lean = ClutchLean.new()
	clutch_lean.name = "ClutchLean"
	skeleton.add_child(clutch_lean)

	pickup_pose = PickupPose.new()
	pickup_pose.name = "PickupPose"
	pickup_pose.active = false
	skeleton.add_child(pickup_pose)

	head_look = pose_modifier("HeadLook", Native.pose)
	skeleton.add_child(head_look)
	var swim_neck =  SwimNeck.new()
	swim_neck.name = "SwimNeck"
	swim_neck.swim = swim_pose
	skeleton.add_child(swim_neck)



	arm_ik = pose_modifier("ArmIK", Native.pose)
	skeleton.add_child(arm_ik)
	grapple_pose = GrapplePose.new()
	grapple_pose.name = "GrapplePose"
	skeleton.add_child(grapple_pose)
	pose_fade = PoseFade.new()
	pose_fade.name = "PoseFade"
	skeleton.add_child(pose_fade)
	_hips_idx = skeleton.find_bone(HIPS_BONE)
	skeleton.skeleton_updated.connect(_on_posed)


static func pose_modifier(kind: String, native: bool) -> SkeletonModifier3D:
	var m: SkeletonModifier3D = Native.make(StringName(kind + "Native")) as SkeletonModifier3D if native else null
	if m != null and kind == "ArmIK":
		m.set("hand_from_socket", ArmIK.socket_frames())
	if m == null:
		match kind:
			"DirBlend":
				m = DirBlend.new()
			"TurnFeet":
				m = TurnFeet.new()
			"FootGround":
				m = FootGround.new()
			"HeadLook":
				m = HeadLook.new()
			_:
				m = ArmIK.new()
	m.name = kind
	return m












static func palette_for(a: Dictionary) -> Dictionary:
	var skin: Color = a["skin_color"]
	var top: Color = a["top_color"]
	var pants: Color = a["pants_color"]
	var hand: Color = a["glove_color"] if a["gloves"] else skin
	var uarm: Color = skin if a["top_sleeve"] == "vest" else top
	var farm: Color = top if a["top_sleeve"] == "long" else skin
	var shin: Color = pants if a["pants_long"] else skin
	return {
		"head": skin, "neck": skin, 
		"chestU": top, "chestL": top, "waist": top, 
		"uarmL": uarm, "uarmR": uarm, 
		"farmL": farm, "farmR": farm, 
		"handL": hand, "handR": hand, 
		"pelvis": pants, "thighL": pants, "thighR": pants, 
		"shinL": shin, "shinR": shin, 
	}




static func sleeve_fat_for(a: Dictionary, part_name: String) -> float:
	if ZombieLook.bare_part(a, part_name):
		return 1.0
	if part_name == "uarmL" or part_name == "uarmR":
		return 1.0 if a["top_sleeve"] == "vest" else SLEEVE_FAT
	if part_name == "farmL" or part_name == "farmR":
		return SLEEVE_FAT if a["top_sleeve"] == "long" else 1.0
	return 1.0





func _build_parts() -> void :
	var palette =  palette_for(appearance)
	wounds = DollWounds.new(self)
	gore = DollGore.new(self)

	for part_name in DollGeometry.PARTS:
		var spec: Dictionary = DollGeometry.PARTS[part_name]
		var bone_idx =  skeleton.find_bone(spec.bone)
		if bone_idx < 0:
			push_warning("PlayerAvatar: no bone %s for part %s" % [spec.bone, part_name])
			continue

		var attach =  BoneAttachment3D.new()
		attach.name = "A_" + part_name
		skeleton.add_child(attach)
		attach.bone_name = spec.bone

		var mi =  MeshInstance3D.new()
		mi.name = part_name
		mi.mesh = rebuild_part_mesh(part_name)


		var mat =  VoxelMesh.make_material(part_name == "head")
		DollWounds.configure(mat, part_name, appearance)
		mi.material_override = mat





		var basis =  Basis(spec.bone_basis)
		var fat =  sleeve_fat_for(appearance, part_name)
		if fat != 1.0:


			basis = basis * Basis.from_scale(Vector3(fat, 1.0, fat))
		mi.transform = Transform3D(basis, spec.bone_offset)
		attach.add_child(mi)

		_parts[part_name] = mi
		if part_name == "head":
			_head_attach = attach



			face = DollFace.new()
			face.name = "Face"
			face.iris_color = appearance["eye_color"]
			face.all_white = appearance["eye_all_white"]
			mi.add_child(face)
	apply_look()


func apply_look() -> void :
	var a =  appearance
	var skin =  (a["skin_color"] as Color).srgb_to_linear()
	var top =  (a["top_color"] as Color).srgb_to_linear()
	var pants =  (a["pants_color"] as Color).srgb_to_linear()
	var glove =  (a["glove_color"] as Color).srgb_to_linear()
	var hair =  (a["hair_color"] as Color).srgb_to_linear()
	var sleeve =  float(Appearance.SLEEVES.find(a["top_sleeve"]) + 4 * int(a.get("suit", 0)))
	var zombie =  ZombieLook.expand(a)
	for part_name in _parts:
		var mi: MeshInstance3D = _parts[part_name]
		var spec: Dictionary = DollGeometry.PARTS[part_name]
		var base =  part_colour(part_name).srgb_to_linear()
		var mat =  mi.material_override as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter(&"lk_skin", Vector4(skin.r, skin.g, skin.b, float(LOOK_KIND.get(part_name, 0))))
		mat.set_shader_parameter(&"lk_base", Vector4(base.r, base.g, base.b, 
			signf((spec.rest_center as Vector3).x)))
		mat.set_shader_parameter(&"lk_top", Vector4(top.r, top.g, top.b, sleeve))
		mat.set_shader_parameter(&"lk_pants", Vector4(pants.r, pants.g, pants.b, 
			0.0 if a["pants_long"] else 1.0))
		mat.set_shader_parameter(&"lk_hand", Vector4(glove.r, glove.g, glove.b, 1.0 if a["gloves"] else 0.0))
		mat.set_shader_parameter(&"lk_hair", Vector4(hair.r, hair.g, hair.b, 
			float(int(a["hair_style"]) + 16 * int(a["beard"]))))
		_dress_zombie(mat, zombie.get(part_name, {}))
		mat.set_shader_parameter(&"lk_bones", SUIT_BONES if int(a.get("suit", 0)) > 0 else null)
		if part_name == "chestU":
			mat.set_shader_parameter(&"lk_print", SUIT_PRINT if int(a.get("suit", 0)) > 0 else null)
	if face != null:
		face.brow_style = int(a["brows"])
		face.zombie = ZombieLook.stage_of(a)
		face.set_rest(int(a["eye_expr"]), int(a["mouth_expr"]))
	_dress_accessories()


const _ZB_HOLES: Array[StringName] = [&"zb_h0", &"zb_h1", &"zb_h2"]
const _ZB_SORES: Array[StringName] = [&"zb_s0", &"zb_s1", &"zb_s2"]


func _dress_zombie(mat: ShaderMaterial, z: Dictionary) -> void :
	mat.set_shader_parameter(&"zb_a", z.get("a", Vector4.ZERO))
	mat.set_shader_parameter(&"zb_tear", z.get("tear", Vector4.ZERO))
	var holes: Array = z.get("holes", [])
	var sores: Array = z.get("sores", [])
	for i in _ZB_HOLES.size():
		mat.set_shader_parameter(_ZB_HOLES[i], holes[i] if i < holes.size() else Vector4.ZERO)
		mat.set_shader_parameter(_ZB_SORES[i], sores[i] if i < sores.size() else Vector4.ZERO)


func _dress_accessories() -> void :
	for n in _acc_nodes:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	_acc_nodes.clear()
	var head: MeshInstance3D = _parts.get("head")
	if head == null:
		return
	var tints: Dictionary = appearance.get("acc_tints", {})
	for id in appearance.get("accessories", []):
		var i =  Appearance.acc_index(id)
		var mesh =  Appearance.acc_mesh(id)
		if i < 0 or mesh == null:
			continue
		var item: Array = Appearance.ACCESSORIES[i]
		var mi =  MeshInstance3D.new()
		mi.name = "Acc_" + str(id)
		mi.mesh = mesh
		var sc =  float(item[5]) if item.size() > 5 else 1.0
		mi.transform = Transform3D(Basis(Vector3.UP, float(item[3])).scaled(Vector3.ONE * sc), item[2])
		mi.layers = head.layers
		mi.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _fp_hidden
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		if tints.has(id):
			var mats =  _tinted(str(id), mesh, tints[id])
			for k in mats.size():
				mi.set_surface_override_material(k, mats[k])
		mi.set_meta("slot", str(item[4]))
		mi.visible = not (_armor_nodes.size() > 0 and str(item[4]) in HELMET_HIDES)
		head.add_child(mi)
		_acc_nodes.append(mi)


static func _tinted(id: String, mesh: Mesh, tint: Color) -> Array:
	var key =  id + tint.to_html(false)
	if _tint_cache.has(key):
		return _tint_cache[key]
	var base: Array = []
	var ref_l =  0.0
	var max_s =  0.0
	for k in mesh.get_surface_count():
		var m =  mesh.surface_get_material(k) as BaseMaterial3D
		base.append(m)
		if m != null:
			var hsl =  _hsl(m.albedo_color)
			ref_l += hsl.z
			max_s = maxf(max_s, hsl.y)
	var count =  base.filter( func(m: Variant) -> bool: return m != null).size()
	ref_l /= maxf(1.0, float(count))
	var t =  _hsl(tint)
	var out: Array = []
	for m in base:
		if m == null:
			out.append(null)
			continue
		var hsl =  _hsl((m as BaseMaterial3D).albedo_color)
		var l =  clampf(t.z + (hsl.z - ref_l) * 0.85, 0.04, 0.96)
		var sat =  t.y * (0.45 + 0.55 * clampf(hsl.y / max_s, 0.0, 1.0)) if max_s > 0.02 else t.y
		var c =  (m as BaseMaterial3D).duplicate() as BaseMaterial3D
		var a =  c.albedo_color.a
		c.albedo_color = _from_hsl(t.x, clampf(sat, 0.0, 1.0), l)
		c.albedo_color.a = a
		out.append(c)
	_tint_cache[key] = out
	return out


static func _hsl(c: Color) -> Vector3:
	var mx =  maxf(c.r, maxf(c.g, c.b))
	var mn =  minf(c.r, minf(c.g, c.b))
	var l =  (mx + mn) * 0.5
	if mx - mn < 1e-06:
		return Vector3(0.0, 0.0, l)
	var d =  mx - mn
	var sat =  d / (2.0 - mx - mn) if l > 0.5 else d / (mx + mn)
	var h =  0.0
	if mx == c.r:
		h = (c.g - c.b) / d + (6.0 if c.g < c.b else 0.0)
	elif mx == c.g:
		h = (c.b - c.r) / d + 2.0
	else:
		h = (c.r - c.g) / d + 4.0
	return Vector3(h / 6.0, sat, l)


static func _from_hsl(h: float, sat: float, l: float) -> Color:
	if sat <= 0.0:
		return Color(l, l, l)
	var q =  l * (1.0 + sat) if l < 0.5 else l + sat - l * sat
	var p =  2.0 * l - q
	return Color(_hue(p, q, h + 1.0 / 3.0), _hue(p, q, h), _hue(p, q, h - 1.0 / 3.0))


static func _hue(p: float, q: float, t: float) -> float:
	t = fposmod(t, 1.0)
	if t < 1.0 / 6.0:
		return p + (q - p) * 6.0 * t
	if t < 0.5:
		return q
	if t < 2.0 / 3.0:
		return p + (q - p) * (2.0 / 3.0 - t) * 6.0
	return p


func set_appearance(a: Dictionary) -> void :
	appearance = Appearance.normalize(a)
	for part_name in _parts:
		var mi: MeshInstance3D = _parts[part_name]
		var spec: Dictionary = DollGeometry.PARTS[part_name]
		mi.mesh = rebuild_part_mesh(part_name)
		DollWounds.configure(mi.material_override as ShaderMaterial, part_name, appearance)
		var basis =  Basis(spec.bone_basis)
		var fat =  sleeve_fat_for(appearance, part_name)
		if fat != 1.0:
			basis = basis * Basis.from_scale(Vector3(fat, 1.0, fat))
		mi.transform = Transform3D(basis, spec.bone_offset)
	if face != null:
		face.iris_color = appearance["eye_color"]
		face.all_white = appearance["eye_all_white"]
	apply_look()


func add_fly_clip() -> void :
	if anim == null or skeleton == null or fly_pose == null or anim.has_animation(FLY_HOVER):
		return
	var lib =  AnimationLibrary.new()
	var prefix =  str(anim.get_node(anim.root_node).get_path_to(skeleton)) + ":"
	lib.add_animation("hover", fly_pose.hover_clip(skeleton, prefix))
	anim.add_animation_library("fly", lib)
















func eye_transform() -> Transform3D:
	if _head_attach == null:
		return global_transform
	return _head_attach.global_transform





func body_frame(yaw: float) -> Transform3D:
	var origin =  global_position
	if skeleton != null and _hips_idx >= 0:
		origin = skeleton.global_transform * skeleton.get_bone_global_pose(_hips_idx).origin
		if foot_ground != null:
			origin.y += float(foot_ground.call("drop"))
		var sw =  _seated_k()
		if sw > 0.0 and _hips_posed_ok:
			origin = origin.lerp(skeleton.global_transform * _hips_posed, sw)
	var basis =  Basis(Vector3.UP, yaw)
	var w =  slide_pose.weight() if slide_pose != null and skeleton != null else 0.0
	if w > 0.0:
		var f =  slide_pose.hips_frame()
		var sk =  skeleton.global_basis.orthonormalized()
		var upright =  global_basis.orthonormalized() * Basis(Vector3.UP, PI)
		var slid =  sk * f.basis * sk.inverse() * upright
		origin = origin.lerp(skeleton.global_transform * f.origin, w)
		basis = Basis(basis.get_rotation_quaternion().slerp(slid.orthonormalized().get_rotation_quaternion(), w))
	return Transform3D(basis, origin)


func _seated_k() -> float:
	var k =  0.0
	if seat_pose != null:
		k = seat_pose.weight()
	if car_transit != null:
		k = maxf(k, car_transit.weight)
	return clampf(k, 0.0, 1.0)


func _on_posed() -> void :
	if _hips_idx < 0 or _seated_k() <= 0.0:
		_hips_posed_ok = false
		return
	_hips_posed = skeleton.get_bone_global_pose(_hips_idx).origin
	_hips_posed_ok = true


func eye_position() -> Vector3:
	var t =  eye_transform()
	var lift: float = foot_ground.call("eye_lift") if foot_ground != null else 0.0



	return t.origin + t.basis.orthonormalized() * EYE_IN_HEAD + Vector3.UP * lift



















func set_fp_hidden(on: bool) -> void :
	_hide_head_blood(on)
	if on == _fp_hidden:
		return
	_fp_hidden = on
	for part_name in FP_HIDDEN_PARTS:
		var mi: MeshInstance3D = _parts.get(part_name)
		if mi != null:
			mi.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	if face != null:
		face.visible = not on
	for n in _acc_nodes:
		if is_instance_valid(n):
			n.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for n in _armor_nodes:
		if is_instance_valid(n):
			n.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for n in _gear_nodes:
		if is_instance_valid(n):
			n.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func fp_hidden() -> bool:
	return _fp_hidden


func _hide_head_blood(on: bool) -> void :
	if not on and not _blood_hidden:
		return
	_blood_hidden = on
	var mask =  1 << (BloodFX.RENDER_LAYER - 1)
	for part_name in FP_HIDDEN_PARTS:
		var mi: MeshInstance3D = _parts.get(part_name)
		if mi == null or not is_instance_valid(mi):
			continue
		for c in mi.get_children():
			var vi =  c as VisualInstance3D
			if vi != null and (vi.layers & mask) != 0 and vi.visible == on:
				vi.visible = not on


func gear_added(mi: MeshInstance3D) -> void :
	_gear_nodes.append(mi)
	if _fp_hidden:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func gear_removed(mi: MeshInstance3D) -> void :
	_gear_nodes.erase(mi)


func armor_added(mi: MeshInstance3D, part_name: String) -> void :
	if part_name in FP_HIDDEN_PARTS:
		_armor_nodes.append(mi)
		if _fp_hidden:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_helmet_shows()


func armor_removed(mi: MeshInstance3D) -> void :
	_armor_nodes.erase(mi)
	_helmet_shows()


func _helmet_shows() -> void :
	var on =  false
	for n in _armor_nodes:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			on = true
	for n in _acc_nodes:
		if is_instance_valid(n):
			n.visible = not (on and str(n.get_meta("slot", "")) in HELMET_HIDES)


func part(part_name: String) -> MeshInstance3D:
	return _parts.get(part_name)




func part_colour(part_name: String) -> Color:
	var spec: Dictionary = DollGeometry.PARTS[part_name]
	var h =  appearance.hash()
	if not is_same(_palette_of, appearance) or h != _palette_hash:
		_palette = palette_for(appearance)
		_palette_of = appearance
		_palette_hash = h
	return _palette.get(part_name, DOLL_COLORS.get(spec.material, DOLL_COLORS["shirt"]))






func rebuild_part_mesh(part_name: String) -> ArrayMesh:
	var spec: Dictionary = DollGeometry.PARTS[part_name]
	return VoxelMesh.build(spec.size, spec.voxels, part_colour(part_name), hash(part_name))


func part_names() -> Array:
	return _parts.keys()
