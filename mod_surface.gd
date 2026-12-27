class_name ModSurface
extends Node3D

const PPM =  500.0
const PX_MAX =  2048
const REACH =  3.0
const SIZE_MAX =  20.0

static var pointing: ModSurface
static var press_on =  false

var tree: RefCounted
var viewport: SubViewport
var quad: MeshInstance3D
var mat: StandardMaterial3D
var size_m =  Vector2(1.0, 0.6)
var px =  Vector2i(500, 300)
var body: Node3D
var has_body =  false
var at =  Vector3.ZERO
var offset =  Vector3.ZERO
var rot =  Quaternion.IDENTITY
var reach =  REACH
var interact =  true
var bill =  0
var mouse =  Vector2(-1000, -1000)
var _down =  false
var _dot: Dot


static func make(_mod_id: String, _key: String, w: Dictionary, spec: Dictionary) -> ModSurface:
	var target: Node3D = null
	if w.has("net") and Net.is_client():
		target = ModNet.node_of(int(ModGui._n(w.net, 0.0)))
		if target == null:
			return null
	elif w.has("body"):
		target = ModApi.node(w.body) as Node3D
		if target == null:
			return null
	var s =  ModSurface.new()
	s.name = "ModSurface"
	s.body = target
	s.has_body = target != null
	var pos: Variant = ModApi.vec(w.get("pos"))
	s.at = pos if pos != null else Vector3.ZERO
	var off: Variant = ModApi.vec(w.get("offset"))
	s.offset = off if off != null else Vector3.ZERO
	if w.has("rot"):
		var q: Variant = ModApiPhys.quat_of(w.rot)
		if q is Quaternion:
			s.rot = q
	var ppm =  clampf(ModGui._n(w.get("ppm"), PPM), 50.0, 4000.0)
	var given =  w.has("size")
	var sz =  ModGui._v2(w.get("size"), Vector2(1.0, 0.6)).clamp(Vector2(0.02, 0.02), Vector2(SIZE_MAX, SIZE_MAX))
	var spx =  Vector2(ModGui._n(spec.get("w"), 0.0), ModGui._n(spec.get("h"), 0.0))
	if spx.x > 0.0 and spx.y > 0.0:
		if not given:
			sz = spx / ppm
	else:
		spx = sz * ppm
	s.size_m = sz
	s.px = Vector2i(clampi(int(spx.x), 8, PX_MAX), clampi(int(spx.y), 8, PX_MAX))
	s.reach = clampf(ModGui._n(w.get("reach"), REACH), 0.0, 50.0)
	s.interact = ModGui.truthy(w.get("interact", true))
	s.bill = {"y": 2, "full": 1}.get(str(w.get("billboard", "none")), 0)
	var vp =  SubViewport.new()
	vp.name = "View"
	vp.size = s.px
	vp.transparent_bg = ModGui.truthy(w.get("transparent", true))
	vp.disable_3d = true
	vp.handle_input_locally = true
	vp.gui_embed_subwindows = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	s.viewport = vp
	s.add_child(vp)
	s._dot = Dot.new()
	s._dot.visible = false
	s.quad = MeshInstance3D.new()
	s.quad.name = "Screen"
	var qm =  QuadMesh.new()
	qm.size = sz
	s.quad.mesh = qm
	s.quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m =  StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if not ModGui.truthy(w.get("shaded", false)) else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if vp.transparent_bg else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if ModGui.truthy(w.get("double", false)) else BaseMaterial3D.CULL_BACK
	m.no_depth_test = ModGui.truthy(w.get("through", false))
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var glow =  clampf(ModGui._n(w.get("glow"), 1.0), 0.0, 16.0)
	m.albedo_color = Color(glow, glow, glow) if glow <= 1.0 else Color.WHITE
	if glow > 1.0:
		m.emission_enabled = true
		m.emission_texture = vp.get_texture()
		m.emission_energy_multiplier = glow - 1.0
	s.mat = m
	s.quad.material_override = m
	s.add_child(s.quad)
	ModWorld.root().add_child(s)
	s.place()
	return s


func attach_dot() -> void :
	if _dot.get_parent() == null:
		viewport.add_child(_dot)


func place() -> void :
	if has_body:
		if body == null or not is_instance_valid(body) or not body.is_inside_tree():
			_lost()
			return
		var bt =  body.global_transform.orthonormalized()
		global_transform = bt * Transform3D(Basis(rot), offset)
	else:
		global_transform = Transform3D(Basis(rot), at)
	if bill != 0:
		var cam =  get_viewport().get_camera_3d()
		if cam != null:
			var to =  cam.global_position - global_position
			if bill == 2:
				to.y = 0.0
			if to.length_squared() > 1e-06:
				global_basis = Basis.looking_at( - to.normalized(), Vector3.UP)


func _lost() -> void :
	if tree != null:
		var t: ModGui.GuiTree = tree
		if ModGui.trees.get(t.tkey) == t:
			ModGui._drop(t)
	if pointing == self:
		pointing = null
		press_on = false
	queue_free()


func _exit_tree() -> void :
	if pointing == self:
		pointing = null
		press_on = false


func _process(_dt: float) -> void :
	place()
	if is_queued_for_deletion():
		return
	_point()


func _point() -> void :
	var p =  ModNet.local_player()
	var cam =  get_viewport().get_camera_3d()
	var hit_uv =  Vector2(-1, -1)
	if interact and p != null and cam != null and p.has_focus() and visible:
		var from =  cam.global_position
		var dir =  - cam.global_basis.z
		var n =  global_basis.z
		var denom =  dir.dot(n)
		if absf(denom) > 0.0001:
			var t =  (global_position - from).dot(n) / denom
			if t > 0.0:
				var hit =  from + dir * t
				var eye =  Bodies.eye(p) if p.is_inside_tree() else from
				if hit.distance_to(eye) <= reach:
					var local =  global_transform.affine_inverse() * hit
					var u =  local.x / size_m.x + 0.5
					var v =  0.5 - local.y / size_m.y
					if u >= 0.0 and u <= 1.0 and v >= 0.0 and v <= 1.0 and _clear(from, hit, p):
						hit_uv = Vector2(u, v)
	if hit_uv.x < 0.0:
		if pointing == self:
			pointing = null
			_move(Vector2(-1000, -1000))
			if _down:
				_button(false)
		_dot.visible = false
		return
	if pointing != null and pointing != self and is_instance_valid(pointing):
		return
	pointing = self
	_move(hit_uv * Vector2(px))
	attach_dot()
	_dot.visible = true
	_dot.position = mouse
	var held =  Keys.held("use") or TouchInput.grab
	if held and not _down and not press_on and not _grabbing(p):
		_button(true)
	elif not held and _down:
		_button(false)
	_dot.pressed = _down
	_dot.queue_redraw()


func _grabbing(p: Player) -> bool:
	return p.grab != null and p.grab.holding()


func _clear(from: Vector3, hit: Vector3, p: Player) -> bool:
	var space =  get_world_3d().direct_space_state
	var q =  PhysicsRayQueryParameters3D.create(from, hit - (hit - from).normalized() * 0.03)
	var ex: Array[RID] = []
	if body is CollisionObject3D:
		ex.append((body as CollisionObject3D).get_rid())
	q.exclude = ex
	q.collide_with_areas = false
	var r =  space.intersect_ray(q)
	if r.is_empty():
		return true
	var c: Variant = r.get("collider")
	return c == p or (c is Node and (c as Node).is_ancestor_of(p)) or (c is Node and p.is_ancestor_of(c as Node))


func _move(to: Vector2) -> void :
	if to == mouse:
		return
	var ev =  InputEventMouseMotion.new()
	ev.position = to
	ev.global_position = to
	ev.relative = to - mouse if mouse.x > -500.0 else Vector2.ZERO
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if _down else 0
	mouse = to
	viewport.push_input(ev, true)


func _button(on: bool) -> void :
	_down = on
	press_on = on
	var ev =  InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = on
	ev.position = mouse
	ev.global_position = mouse
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	viewport.push_input(ev, true)


static func swallows_use(p: Player) -> bool:
	if press_on:
		return true
	if pointing == null or not is_instance_valid(pointing) or not pointing.interact:
		return false
	return not (p.grab != null and p.grab.holding())


class Dot extends Control:
	var pressed =  false

	func _init() -> void :
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 100
		top_level = true

	func _draw() -> void :
		draw_circle(Vector2.ZERO, 7.0 if pressed else 9.0, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_circle(Vector2.ZERO, 5.0 if pressed else 6.0, Color(1, 1, 1, 0.95), true, -1.0, true)
