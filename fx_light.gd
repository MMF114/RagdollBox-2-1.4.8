class_name FXLight
extends Node

const SHADES =  8.0
const RAYS =  [Vector3.ZERO, Vector3(0.45, 0.0, 0.0), Vector3(-0.2, 0.0, 0.4)]
const REACH =  150.0
const LIFT =  0.3
const HOPS =  4
const REUSE_DIST =  0.6
const REUSE_TIME =  0.25

static var _node: FXLight
static var _sun_dir =  Vector3(0.5, 0.7, 0.3).normalized()
static var _shadows =  true
static var _query: PhysicsRayQueryParameters3D
static var _at =  Vector3.INF
static var _at_t =  -1.0
static var _at_q =  0.0

var _sun: DirectionalLight3D
var _env: Environment
var _scene_id =  0


static func ensure(tree: SceneTree) -> void :
	if is_instance_valid(_node) or tree == null:
		return
	_node = FXLight.new()
	_node.name = "FXLight"
	tree.root.add_child.call_deferred(_node)


static func shaded_seed(p: Node3D, at: Vector3, seed: float) -> float:
	return seed - floorf(seed) + _shade(p, at)


static func _shade(p: Node3D, at: Vector3) -> float:
	if not _shadows or not p.is_inside_tree():
		return 0.0
	var now =  Time.get_ticks_msec() / 1000.0
	if now - _at_t < REUSE_TIME and at.distance_to(_at) < REUSE_DIST:
		return _at_q
	var space =  p.get_world_3d().direct_space_state
	if _query == null:
		_query = PhysicsRayQueryParameters3D.new()
	var side =  _sun_dir.cross(Vector3.UP)
	side = side.normalized() if side.length_squared() > 1e-06 else Vector3.RIGHT
	var up =  side.cross(_sun_dir).normalized()
	var blocked =  0
	for o in RAYS:
		var from: Vector3 = at + side * o.x + up * o.z + _sun_dir * LIFT
		if _blocked(space, from, from + _sun_dir * REACH):
			blocked += 1
	_at = at
	_at_t = now
	_at_q = roundf(SHADES * blocked / RAYS.size())
	return _at_q


static func _blocked(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	_query.from = from
	_query.to = to
	var skip: Array[RID] = []
	for i in HOPS:
		_query.exclude = skip
		var hit =  space.intersect_ray(_query)
		if hit.is_empty():
			return false
		if hit.collider is StaticBody3D:
			return true
		skip.append(hit.rid)
	return false


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100


func _process(_dt: float) -> void :
	var scene =  get_tree().current_scene
	var id =  scene.get_instance_id() if scene != null else 0
	if id != _scene_id or not is_instance_valid(_sun) or _env == null:
		_scene_id = id
		_sun = null
		_env = null
		if scene != null:
			for s in Graphics._suns(scene):
				if s.visible:
					_sun = s
					break
			_env = Graphics._environment(scene)
	var sun =  Vector3.ZERO
	if is_instance_valid(_sun) and _sun.is_visible_in_tree():
		_sun_dir = _sun.global_transform.basis.z.normalized()
		var c =  _sun.light_color.srgb_to_linear() * _sun.light_energy
		sun = Vector3(c.r, c.g, c.b)
		_shadows = _sun.shadow_enabled
	else:
		_shadows = false
	var amb =  Vector3.ZERO
	if _env != null and _env.ambient_light_source != Environment.AMBIENT_SOURCE_DISABLED:
		var a =  _env.ambient_light_color.srgb_to_linear() * _env.ambient_light_energy
		amb = Vector3(a.r, a.g, a.b)
	RenderingServer.global_shader_parameter_set(&"fx_sun_dir", _sun_dir)
	RenderingServer.global_shader_parameter_set(&"fx_sun", sun)
	RenderingServer.global_shader_parameter_set(&"fx_ambient", amb)
