class_name HeadLamp
extends Node

const NODE_NAME =  "HeadLamp"
const MODEL =  "res://resources/model/props/headlamp.gltf"
const FIT =  0.65
const AT =  Vector3(0.0, 0.0948, 0.0186)
const LENS =  Vector3(-0.001, -0.026, 0.252)
const LENS_WHITE =  0.9
const TILT =  0.12
const AIM_TILT =  0.05
const COLOR =  Color(1.0, 0.96, 0.9)
const ENERGY =  3.2
const RANGE =  26.0
const ANGLE =  24.0
const ANGLE_ATT =  1.5
const ATT =  1.1
const LENS_GLOW =  7.0
const CLICK =  "ui_toggle"
const CLICK_DB =  -8.0

signal changed

static var _mesh: ArrayMesh
static var _lens: Array[int] = []
static var _lit =  {}

var ragdoll: Ragdoll
var holder: Node3D
var on =  false
var _mi: MeshInstance3D
var _light: SpotLight3D
var _host: MeshInstance3D


static func of(rd: Ragdoll) -> HeadLamp:
	if rd == null or not is_instance_valid(rd):
		return null
	var n =  rd.get_node_or_null(NODE_NAME) as HeadLamp
	return n if n != null and not n.is_queued_for_deletion() else null


static func worn(rd: Ragdoll) -> bool:
	return of(rd) != null


static func ensure(rd: Ragdoll, who: Node3D) -> HeadLamp:
	var lamp =  of(rd)
	if lamp != null:
		return lamp
	if rd == null:
		return null
	lamp = HeadLamp.new()
	lamp.name = NODE_NAME
	lamp.ragdoll = rd
	lamp.holder = who
	rd.add_child(lamp)
	NetLamp.changed(rd)
	return lamp


static func remove(rd: Ragdoll) -> void :
	var lamp =  of(rd)
	if lamp == null:
		return
	lamp._drop_visual()
	lamp.queue_free()
	NetLamp.changed(rd)


static func toggle(p: Player) -> void :
	if p == null or not is_instance_valid(p) or p.is_dead() or p.zombie:
		return
	var lamp =  of(p.ragdoll)
	if lamp == null:
		return
	if Net.is_client():
		NetLamp.send_toggle()
		return
	lamp.set_on( not lamp.on, true)
	NetLamp.changed(p.ragdoll)


func _ready() -> void :
	process_priority = 110
	_build()


func _exit_tree() -> void :
	_drop_visual()


func set_on(v: bool, animate: bool) -> void :
	var was =  on
	on = v
	_show()
	if animate and was != v and _mi != null and is_instance_valid(_mi) and _mi.is_inside_tree():
		Sfx.play_point(self, _mi.global_position, CLICK, CLICK_DB, "handling")
	if was != v:
		changed.emit()


func _build() -> void :
	if Net.dedicated or ragdoll == null or ragdoll.avatar == null:
		return
	var head =  ragdoll.avatar.part("head")
	if head == null:
		return
	_host = head
	_mi = MeshInstance3D.new()
	_mi.name = "HeadLampMesh"
	_mi.mesh = mesh()
	var sc =  head.transform.basis.get_scale()
	_mi.transform = Transform3D(Basis.from_scale(Vector3(1.0 / sc.x, 1.0 / sc.y, 1.0 / sc.z)), Vector3.ZERO)
	_mi.layers = head.layers
	head.add_child(_mi)
	ragdoll.avatar.gear_added(_mi)
	_light = SpotLight3D.new()
	_light.name = "Beam"
	_light.light_color = COLOR
	_light.light_energy = ENERGY
	_light.spot_range = RANGE
	_light.spot_angle = ANGLE
	_light.spot_angle_attenuation = ANGLE_ATT
	_light.spot_attenuation = ATT
	_light.shadow_enabled = true
	_light.shadow_bias = 0.04
	_light.transform = _rest()
	_mi.add_child(_light)
	_show()


func _rest() -> Transform3D:
	var at =  Transform3D(Basis.from_scale(Vector3.ONE * FIT), AT) * LENS
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, - TILT), at)


func _drop_visual() -> void :
	if _mi != null and is_instance_valid(_mi):
		if ragdoll != null and is_instance_valid(ragdoll) and ragdoll.avatar != null:
			ragdoll.avatar.gear_removed(_mi)
		_mi.queue_free()
	_mi = null
	_light = null
	_host = null


func _show() -> void :
	if _mi == null or not is_instance_valid(_mi):
		return
	for s in _lens:
		_mi.set_surface_override_material(s, _lens_lit(s) if on else null)
	if _light != null:
		_light.visible = on


func _process(_dt: float) -> void :
	if Net.dedicated or ragdoll == null or ragdoll.avatar == null:
		return
	var head =  ragdoll.avatar.part("head")
	if head != _host or (_mi != null and not is_instance_valid(_mi)):
		_drop_visual()
		_build()
	if not on or _light == null:
		return
	var p =  holder as Player
	if p == null or not is_instance_valid(p) or p.is_dead() or p.is_down():
		_light.transform = _rest()
		return
	var aim =  Basis.from_euler(Vector3(p.pitch, p.yaw, 0.0))
	if p.role == Player.Role.LOCAL and p.camera != null and p.camera.current:
		aim = p.camera.global_basis.orthonormalized()
	_light.global_basis = aim * Basis(Vector3.RIGHT, - AIM_TILT)


static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var ps =  load(MODEL) as PackedScene
	var scene =  ps.instantiate() as Node3D
	var place =  Transform3D(Basis.from_scale(Vector3.ONE * FIT), AT)
	var groups =  {}
	var mats =  {}
	var order: Array = []
	for n in scene.find_children("*", "MeshInstance3D", true, false):
		var mi =  n as MeshInstance3D
		if mi.mesh == null:
			continue
		var xf =  place * MapProp._in_frame(mi, scene)
		for i in mi.mesh.get_surface_count():
			var mat =  mi.get_active_material(i)
			var key =  _key(mat)
			if not groups.has(key):
				groups[key] = MeshBatch.new()
				mats[key] = mat
				order.append(key)
			(groups[key] as MeshBatch).add_arrays(mi.mesh.surface_get_arrays(i), xf, Vector3.ONE)
	_mesh = ArrayMesh.new()
	_lens.clear()
	for key in order:
		var mat: Material = mats[key]
		var before =  _mesh.get_surface_count()
		(groups[key] as MeshBatch).commit(_mesh, MapProp._look(mat))
		var bm =  mat as BaseMaterial3D
		if bm != null and _mesh.get_surface_count() > before:
			var c =  bm.albedo_color.srgb_to_linear()
			if c.r >= LENS_WHITE and c.g >= LENS_WHITE and c.b >= LENS_WHITE:
				for s in range(before, _mesh.get_surface_count()):
					_lens.append(s)
	scene.free()
	return _mesh


static func _key(mat: Material) -> String:
	var bm =  mat as BaseMaterial3D
	if bm == null:
		return str(mat.get_instance_id()) if mat != null else ""
	return "%s|%.2f|%.2f" % [bm.albedo_color.to_html(), bm.metallic, bm.roughness]


static func _lens_lit(s: int) -> Material:
	if _lit.has(s):
		return _lit[s]
	var base =  _mesh.surface_get_material(s) as StandardMaterial3D if _mesh != null else null
	var m =  base.duplicate() as StandardMaterial3D if base != null else StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission = COLOR
	m.emission_energy_multiplier = LENS_GLOW
	_lit[s] = m
	return m


func write_state(w: NetWriter) -> void :
	w.u8(1 | (2 if on else 0))
