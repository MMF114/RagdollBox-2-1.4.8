class_name BodyFigure
extends Control

signal picked(part: String)

const ORDER =  ["thighL", "shinL", "footL", "thighR", "shinR", "footR", "pelvis", "waist", "chestL", "chestU", 
	"uarmL", "farmL", "handL", "uarmR", "farmR", "handR", "neck", "head"]
const VIEW_H =  2.06
const MID_Y =  0.98
const RAMP =  [
	[0.0, Color(0.42, 0.06, 0.06)], 
	[0.2, Color(0.84, 0.18, 0.13)], 
	[0.5, Color(0.93, 0.5, 0.17)], 
	[0.75, Color(0.94, 0.79, 0.34)], 
	[1.0, Color(0.74, 0.76, 0.8)], 
]
const MONO =  "#define BODY_MONO\n"

const INCLUDE =  "#include \"res://resources/fx/shaders/body_part"
const WORN =  ["Armor_", "HeadLampMesh", "Holster", "FaceMosaic"]
const PICK =  Color.WHITE
const DROP =  Color(0.86, 0.1, 0.08)
const DROP_ART =  Color(1.0, 0.22, 0.16)
const BONE =  Color(0.96, 0.95, 0.92)
const HALO =  Color(0.0, 0.0, 0.0, 0.75)
const BLEED_MIN =  0.05
const ICON_M =  0.075
const ICON_PX =  Vector2(12.0, 26.0)
const ICON_BLEED =  preload("res://resources/ui/icons/body_bleed.svg")
const ICON_BONE =  preload("res://resources/ui/icons/body_fracture.svg")
const PART_NAMES =  {
	"head": "头部", "neck": "颈部", "chestU": "胸部", "chestL": "上腹部", "waist": "下腹部", "pelvis": "骨盆", 
	"uarmL": "右上臂", "farmL": "右前臂", "handL": "右手", "uarmR": "左上臂", "farmR": "左前臂", "handR": "左手", 
	"thighL": "右大腿", "shinL": "右小腿", "footL": "右脚", "thighR": "左大腿", "shinR": "左小腿", "footR": "左脚", 
}
const STAGE_NAMES =  ["完好", "浅表伤", "中度伤", "重度伤", "撕裂", "粉碎", "断开"]

var ragdoll: Ragdoll
var interactive =  false
var selected =  ""
var hover =  ""
var rate =  0.1

static var _organs_in: Dictionary = {}
static var _mono: Dictionary = {}
static var _params: Dictionary = {}

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _av: PlayerAvatar
var _mirrors: Dictionary = {}
var _wait =  0.0
var _px =  Vector2i.ZERO
var _dressed =  false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.name = "Shot"
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vp.size = Vector2i(64, 64)
	add_child(_vp)
	var env =  Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.78)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we =  WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	for l in [[Vector3(-0.45, -0.55, -1.0), 0.72, Color(1.0, 0.97, 0.92)], [Vector3(0.7, -0.15, -0.8), 0.26, Color(0.78, 0.85, 1.0)]]:
		var sun =  DirectionalLight3D.new()
		sun.light_energy = float(l[1])
		sun.light_color = l[2]
		sun.shadow_enabled = false
		_vp.add_child(sun)
		sun.basis = Basis.looking_at((l[0] as Vector3).normalized(), Vector3.UP)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.size = VIEW_H
	_cam.near = 0.05
	_cam.far = 8.0
	_cam.position = Vector3(0.0, MID_Y, 3.0)
	_cam.current = true
	_vp.add_child(_cam)
	_stage = Node3D.new()
	_stage.name = "Doll"
	_vp.add_child(_stage)
	resized.connect(_fit)
	_fit()


static func part_name(part: String) -> String:
	return Lang.t(str(PART_NAMES.get(part, part)))


static func stage_name(stage: int) -> String:
	return Lang.t(str(STAGE_NAMES[clampi(stage, 0, STAGE_NAMES.size() - 1)]))


static func health_color(f: float) -> Color:
	var prev: Array = RAMP[0]
	if f <= float(prev[0]):
		return prev[1]
	for i in range(1, RAMP.size()):
		var p: Array = RAMP[i]
		if f <= float(p[0]):
			return (prev[1] as Color).lerp(p[1], (f - float(prev[0])) / (float(p[0]) - float(prev[0])))
		prev = p
	return prev[1]


static func stage_color(stage: int, f: float) -> Color:
	if stage == DollLimbs.Stage.SEVERED:
		return Color(0.7, 0.72, 0.76)
	if stage == DollLimbs.Stage.DESTROYED:
		return RAMP[0][1]
	return health_color(f)


static func organs_in(part: String) -> Array:
	if _organs_in.is_empty():
		_bake()
	return _organs_in.get(part, [])


static func live(rd: Ragdoll) -> bool:
	return rd != null and is_instance_valid(rd) and rd.is_inside_tree()


static func hp_frac(rd: Ragdoll, part: String) -> float:
	if rd.limbs == null:
		return 1.0
	return rd.limbs.hp_of(part) / maxf(rd.limbs.hp_max(part), 1.0)


static func stage_of(rd: Ragdoll, part: String) -> int:
	if rd.limbs == null:
		return DollLimbs.Stage.HEALTHY
	return rd.limbs.stage_of(part)


static func lost_kind(rd: Ragdoll, part: String) -> int:
	if rd.limbs != null and rd.limbs.lost.has(part):
		return int(rd.limbs.lost[part])
	return -1


static func flow_of(w: Dictionary) -> float:
	return float(w.get("flow", -1.0))


static func running(w: Dictionary) -> bool:
	var f =  flow_of(w)
	return f > BLEED_MIN or (f < 0.0 and float(w.rate) >= DollBleeding.END_RATE)


static func bleeding(rd: Ragdoll, part: String) -> int:
	var bl =  rd.bleeding
	if bl == null:
		return 0
	var out =  0
	for w in bl.wounds:
		if str(w.part) == part and running(w):
			out = maxi(out, 2 if float(w.get("arterial", 0.0)) > 0.3 else 1)
	return out


static func shown(rd: Ragdoll, part: String) -> bool:
	return rd.is_attached(part) or rd.stump_keep.has(part)


static func whole(rd: Ragdoll, part: String) -> bool:
	return rd.is_attached(part) and lost_kind(rd, part) < 0 and not rd.stump_keep.has(part)


static func _bake() -> void :
	var d =  DollAnatomy.data()
	if d == null:
		return
	for part in d.parts:
		var p: Dictionary = d.parts[part]
		var dims: Vector3i = p.dims
		var cell: float = p.cell
		var tags: PackedByteArray = p.tags
		var sx =  float(dims.x) * cell
		var found =  {}
		for i in dims.x:
			var x =  (i + 0.5) * cell - sx * 0.5
			for j in dims.y:
				var base =  (i * dims.y + j) * dims.z
				for k in dims.z:
					var t =  tags[base + k]
					if t == 0 or t == DollAnatomy.BONE:
						continue
					var key =  "cord" if t == DollAnatomy.C_SPINE else DollAnatomy.organ_key(t, Vector3(x, 0.0, 0.0))
					found[key] = true
		_organs_in[part] = DollAnatomy.ORGANS.filter( func(o: String) -> bool: return found.has(o))


func _fit() -> void :
	if _vp == null:
		return
	var k =  get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	var px =  Vector2i(clampi(roundi(size.x * k), 16, 2048), clampi(roundi(size.y * k), 16, 2048))
	if px != _px:
		_px = px
		_vp.size = px
		_wait = 0.0
	queue_redraw()


func refresh() -> void :
	_wait = 0.0


func _process(dt: float) -> void :
	if not is_visible_in_tree():
		return
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = rate
	_sync()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _clear() -> void :
	for part in _mirrors:
		var m: Dictionary = _mirrors[part]
		(m.holder as Node).queue_free()
	_mirrors.clear()


func _sync() -> void :
	var av: PlayerAvatar = ragdoll.avatar if live(ragdoll) else null
	if av != null and not is_instance_valid(av):
		av = null
	if av != _av:
		_clear()
		_av = av
	if av == null:
		return
	var fp =  av.fp_hidden()
	if GameSettings.body_look != _dressed:
		_dressed = GameSettings.body_look
		_clear()
	for part in ORDER:
		var src =  av.part(part)
		var m: Dictionary = _mirrors.get(part, {})
		if src == null or not is_instance_valid(src):
			if not m.is_empty():
				(m.holder as Node3D).visible = false
			continue
		if m.is_empty():
			var holder =  Node3D.new()
			holder.name = part
			_stage.add_child(holder)
			m = {"holder": holder, "nodes": {}, "mat": ShaderMaterial.new()}
			_mirrors[part] = m
		var holder: Node3D = m.holder
		holder.visible = src.visible and shown(ragdoll, part)
		if not holder.visible:
			continue
		var spec: Dictionary = DollGeometry.PARTS[part]
		holder.transform = Transform3D(Basis.from_scale(src.transform.basis.get_scale()), spec.rest_center)
		_mirror_part(part, src, m, fp)


func _mirror_part(part: String, src: MeshInstance3D, m: Dictionary, fp: bool) -> void :
	var inv =  src.global_transform.affine_inverse()
	var nodes: Dictionary = m.nodes
	var holder: Node3D = m.holder
	var seen =  {}
	var face: Node = _av.face
	var bmask =  1 << (BloodFX.RENDER_LAYER - 1)
	var fp_part =  fp and part in PlayerAvatar.FP_HIDDEN_PARTS
	var stack: Array = [src]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var n3 =  n as Node3D
		if n != src and n.has_meta(DollSeeThrough.META):
			continue
		if n != src and not _dressed and _worn(n):
			continue
		if n != src and n3 != null and not n3.visible:
			var vi =  n3 as VisualInstance3D
			if not (fp_part and (n == face or (vi != null and (vi.layers & bmask) != 0))):
				continue
		var g =  n as GeometryInstance3D
		if g != null:
			var copy =  _copy_of(g, nodes, holder)
			if copy != null:
				seen[g.get_instance_id()] = true
				copy.transform = Transform3D.IDENTITY if n == src else inv * g.global_transform
				copy.material_override = g.material_override
				copy.material_overlay = g.material_overlay
				copy.transparency = DollSeeThrough.shell_transparency(g)
				if n == src:
					_dress(part, copy, src, m)
		for c in n.get_children():
			stack.append(c)
	for id in nodes.keys():
		if not seen.has(id):
			(nodes[id] as Node).queue_free()
			nodes.erase(id)


func _copy_of(g: GeometryInstance3D, nodes: Dictionary, holder: Node3D) -> GeometryInstance3D:
	var mi =  g as MeshInstance3D
	var mm =  g as MultiMeshInstance3D
	if mi == null and mm == null:
		return null
	var id =  g.get_instance_id()
	var copy: GeometryInstance3D = nodes.get(id)
	if copy == null or not is_instance_valid(copy):
		copy = MeshInstance3D.new() if mi != null else MultiMeshInstance3D.new()
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		holder.add_child(copy)
		nodes[id] = copy
	if mi != null:
		var cm =  copy as MeshInstance3D
		if cm.mesh != mi.mesh:
			cm.mesh = mi.mesh
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				cm.set_surface_override_material(s, mi.get_surface_override_material(s))
	else:
		var cmm =  copy as MultiMeshInstance3D
		if cmm.multimesh != mm.multimesh:
			cmm.multimesh = mm.multimesh
	return copy


static func _worn(n: Node) -> bool:
	if n.has_meta(&"slot") or n.has_meta(&"mod_att"):
		return true
	for w in WORN:
		if str(n.name).begins_with(w):
			return true
	return false


static func mono_shader(src: Shader) -> Shader:
	var s: Shader = _mono.get(src)
	if s == null:
		s = Shader.new()
		s.code = src.code.replace(INCLUDE, MONO + INCLUDE)
		_mono[src] = s
		var names =  PackedStringArray()
		for u in src.get_shader_uniform_list():
			names.append(str((u as Dictionary).get("name", "")))
		_params[src] = names
	return s


func _dress(part: String, copy: GeometryInstance3D, src: MeshInstance3D, m: Dictionary) -> void :
	var from =  src.material_override as ShaderMaterial
	if from == null or from.shader == null:
		return
	if _dressed:
		if part == "head" and _av.fp_hidden():
			var face =  from.duplicate() as ShaderMaterial
			var iris: Variant = face.get_shader_parameter(&"fe_iris")
			if iris is Vector4:
				var v: Vector4 = iris
				v.w = float(int(v.w) | 1)
				face.set_shader_parameter(&"fe_iris", v)
			copy.material_override = face
		return
	var mat: ShaderMaterial = m.mat
	var shader =  mono_shader(from.shader)
	if mat.shader != shader:
		mat.shader = shader
	var names: PackedStringArray = _params[from.shader]
	for n in names:
		mat.set_shader_parameter(n, from.get_shader_parameter(n))
	var col: Color = RAMP[0][1]
	if whole(ragdoll, part):
		col = stage_color(stage_of(ragdoll, part), hp_frac(ragdoll, part))
	mat.set_shader_parameter(&"mono_rgb", col)
	copy.material_override = mat


func scale_px() -> float:
	return size.y / VIEW_H


func to_screen(p: Vector2) -> Vector2:
	return Vector2(size.x * 0.5 + p.x * scale_px(), size.y * 0.5 - (p.y - MID_Y) * scale_px())


func part_rect(part: String) -> Rect2:
	var g: Dictionary = DollGeometry.PARTS[part]
	var c: Vector3 = g.rest_center
	var sz: Vector3 = g.size
	return Rect2(to_screen(Vector2(c.x - sz.x * 0.5, c.y + sz.y * 0.5)), Vector2(sz.x, sz.y) * scale_px())


func part_at(pos: Vector2) -> String:
	for i in range(ORDER.size() - 1, -1, -1):
		var part: String = ORDER[i]
		if part_rect(part).grow(3.0).has_point(pos):
			return part
	return ""


func _gui_input(event: InputEvent) -> void :
	if not interactive:
		return
	var mm =  event as InputEventMouseMotion
	if mm != null:
		var h =  part_at(mm.position)
		if h != hover:
			hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
			queue_redraw()
		return
	var mb =  event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		var p =  part_at(mb.position)
		selected = "" if p == selected else p
		picked.emit(selected)
		queue_redraw()
		accept_event()


func _notification(what: int) -> void :
	if what == NOTIFICATION_MOUSE_EXIT and hover != "":
		hover = ""
		queue_redraw()


func _draw() -> void :
	if _vp == null or not live(ragdoll):
		return
	draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, size), false)
	if hover != "" and hover != selected:
		draw_rect(part_rect(hover).grow(3.0), Color(PICK, 0.5), false, 1.0)
	if selected != "":
		draw_rect(part_rect(selected).grow(3.0), PICK, false, 2.0)
	_draw_icons()


func _draw_icons() -> void :
	var bl =  ragdoll.bleeding
	var px =  clampf(ICON_M * scale_px(), ICON_PX.x, ICON_PX.y)
	var step =  px + maxf(2.0, px * 0.15)
	for part in ORDER:
		if not shown(ragdoll, part):
			continue
		var kinds: Array = []
		var bleed =  bleeding(ragdoll, part)
		if bleed > 0:
			kinds.append([ICON_BLEED, DROP_ART if bleed > 1 else DROP])
		if bl != null and bl.bone_broken.has(part) and whole(ragdoll, part):
			kinds.append([ICON_BONE, BONE])
		if kinds.is_empty():
			continue
		var r =  part_rect(part)
		var x =  float((DollGeometry.PARTS[part].rest_center as Vector3).x)
		var side =  -1.0 if x < -0.05 else (1.0 if x > 0.05 or part in ["head", "neck"] else 0.0)
		var at =  r.get_center()
		if side < 0.0:
			at.x = r.position.x - 3.0 - px * 0.5
		elif side > 0.0:
			at.x = r.end.x + 3.0 + px * 0.5
		else:
			at.x -= step * (kinds.size() - 1) * 0.5
		var dir =  side if side != 0.0 else 1.0
		for i in kinds.size():
			var k: Array = kinds[i]
			_icon(k[0], at + Vector2(step * i * dir, 0.0), px, k[1])


func _icon(tex: Texture2D, c: Vector2, px: float, col: Color) -> void :
	var halo =  px * 1.3
	draw_texture_rect(tex, Rect2(c - Vector2(halo, halo) * 0.5, Vector2(halo, halo)), false, HALO)
	draw_texture_rect(tex, Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false, col)
