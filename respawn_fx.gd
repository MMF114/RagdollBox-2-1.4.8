class_name RespawnFX
extends Node3D

const COLUMN_SHADER =  preload("res://resources/fx/shaders/respawn_column.gdshader")
const RING_SHADER =  preload("res://resources/fx/shaders/respawn_ring.gdshader")
const LIFE =  1.6
const COLOR =  Color(0.52, 0.72, 1.0)
const CORE =  Color(0.84, 0.93, 1.0)
const HEIGHT =  2.6
const RADIUS =  0.55
const RING =  1.9
const LIFT =  0.02
const SPARKS =  48
const SPARK_TIME =  0.75
const LIGHT_ENERGY =  5.0
const LIGHT_REACH =  5.5
const LIGHT_LIFE =  1.0
const LOCAL_DELAY =  0.05

static var _column: CylinderMesh
static var _ring: PlaneMesh

var _t =  0.0
var _sparks =  0
var _col_mat: ShaderMaterial
var _ring_mat: ShaderMaterial


static func respawned(p: Player, at: Vector3) -> void :
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return
	if Net.is_host():
		var ent =  Net.entity_of(p)
		if ent != 0:
			var w =  NetWriter.new(Net.Msg.REBORN)
			w.u16(ent)
			w.pos(at)
			Net.send_all(w.bytes(), true)
	play(p, at)


static func listen() -> void :
	if Net.is_client():
		Net.on(Net.Msg.REBORN, _on_msg)


static func _on_msg(_from: int, r: NetReader) -> void :
	var e: NetEntity = Net.entities.get(r.u16())
	var at =  r.pos()
	if not r.ok or e == null or not e.alive() or Net.catching_up():
		return
	var p =  e.node as Player
	if p == null or not p.is_inside_tree():
		return
	var wait =  LOCAL_DELAY if p.role == Player.Role.LOCAL else Net.interp_ms / 1000.0
	await p.get_tree().create_timer(wait).timeout
	if is_instance_valid(p) and p.is_inside_tree():
		play(p, at)


static func play(p: Player, at: Vector3) -> void :
	if Net.dedicated:
		return
	var tree =  p.get_tree()
	var floor_at =  at - Vector3.UP * (Player.FOOT_DROP + 0.01)
	var fx =  RespawnFX.new()
	fx.name = "RespawnFX"
	(tree.current_scene if tree.current_scene != null else tree.root).add_child(fx)
	fx.global_position = floor_at
	var tool =  ToolFX.of(p)
	if p.avatar != null:
		tool.materialize(p.avatar, floor_at)
	tool.flash(floor_at + Vector3.UP * 1.1, COLOR, LIGHT_ENERGY, LIGHT_REACH, LIGHT_LIFE)
	if p.role == Player.Role.LOCAL:
		RespawnScreen.play(p)


func _ready() -> void :
	if _column == null:
		_column = CylinderMesh.new()
		_column.top_radius = RADIUS * 0.82
		_column.bottom_radius = RADIUS
		_column.height = HEIGHT
		_column.radial_segments = 40
		_column.rings = 1
		_column.cap_top = false
		_column.cap_bottom = false
		_ring = PlaneMesh.new()
		_ring.size = Vector2.ONE * RING * 2.0
	_col_mat = ShaderMaterial.new()
	_col_mat.shader = COLUMN_SHADER
	_col_mat.set_shader_parameter("height", HEIGHT)
	_col_mat.set_shader_parameter("seed", randf())
	_col_mat.set_shader_parameter("color", COLOR)
	_col_mat.set_shader_parameter("core", CORE)
	var col =  MeshInstance3D.new()
	col.mesh = _column
	col.material_override = _col_mat
	col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	col.position = Vector3.UP * HEIGHT * 0.5
	add_child(col)
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = RING_SHADER
	_ring_mat.set_shader_parameter("color", COLOR)
	_ring_mat.set_shader_parameter("core", CORE)
	var ring =  MeshInstance3D.new()
	ring.mesh = _ring
	ring.material_override = _ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3.UP * LIFT
	add_child(ring)
	_tick(0.0)


func _process(dt: float) -> void :
	_tick(dt)


func _tick(dt: float) -> void :
	_t += dt
	var k =  clampf(_t / LIFE, 0.0, 1.0)
	_col_mat.set_shader_parameter("t", k)
	_ring_mat.set_shader_parameter("t", k)
	var want =  int(float(SPARKS) * clampf(_t / SPARK_TIME, 0.0, 1.0))
	if want > _sparks:
		var wfx =  WeaponFX.of(self)
		while _sparks < want:
			_sparks += 1
			if wfx == null:
				continue
			var a =  randf() * TAU
			var out =  Vector3(cos(a), 0.0, sin(a))
			var p =  global_position + out * RADIUS * randf_range(0.55, 1.05) + Vector3.UP * randf_range(0.0, 0.25)
			var v =  Vector3.UP * randf_range(1.8, 3.8) + out * randf_range(0.05, 0.3)
			FXParticles.emit(wfx.sparks, Transform3D(Basis.IDENTITY, p), v, Color(1, 1, 1, randf_range(0.35, 0.8)), 
				Color(randf_range(0.25, 0.55), randf_range(0.0006, 0.0011), randf(), 0.0), FXParticles.EMIT)
	if k >= 1.0:
		queue_free()
