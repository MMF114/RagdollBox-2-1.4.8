class_name CameraView
extends Node

const FOV =  55.0
const NEAR =  0.02
const SCAN =  4
const SETTLE =  3

static var current: CameraView

var player: Player
var prop: Node3D
var cam: Camera3D
var _armed =  false
var _gone =  false
var _hidden: Array[CanvasLayer] = []
var _scan =  0
var _frame =  0


static func enter(p: Player, target: Node3D) -> void :
	if p == null or not is_instance_valid(p) or target == null or not is_instance_valid(target):
		return
	if p.is_down() or p.is_dead() or not p.view_camera().current:
		return
	if live():
		current.leave()
	var v =  CameraView.new()
	v.name = "CameraView"
	v.player = p
	v.prop = target
	p.add_child(v)


static func live() -> bool:
	return current != null and is_instance_valid(current) and not current._gone


func _ready() -> void :
	current = self
	process_priority = 60
	var pc =  player.camera
	cam = Camera3D.new()
	cam.name = "PropCameraView"
	cam.top_level = true
	cam.near = NEAR
	cam.far = pc.far
	cam.cull_mask = pc.cull_mask
	cam.attributes = pc.attributes
	cam.environment = pc.environment
	cam.fov = FOV
	add_child(cam)
	if player.weapon != null:
		player.weapon.trigger = false
		player.weapon.ads = false
	player.input_enabled = false
	_place()
	cam.current = true
	player.refresh_fp_hidden()
	_hide_ui(true)


func _exit_tree() -> void :
	if not _gone:
		leave()
	if current == self:
		current = null


func _valid() -> bool:
	return is_instance_valid(prop) and prop.is_inside_tree() and not prop.is_queued_for_deletion()\
	and is_instance_valid(player) and not player.is_down() and not player.is_dead()


func _process(_dt: float) -> void :
	if _gone:
		return
	if not _valid() or not cam.current:
		leave()
		return
	_place()
	_frame += 1
	_hide_ui(_frame <= SETTLE)
	var down =  (Keys.held("use") or TouchInput.grab) and player._mouse_captured and not get_tree().paused
	if not down:
		_armed = true
	elif _armed:
		leave()


func _place() -> void :
	var xf =  prop.global_transform
	cam.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin) * PropCamera.eye()


func leave() -> void :
	if _gone:
		return
	_gone = true
	_show_ui()
	var was =  cam != null and cam.current
	if cam != null:
		cam.current = false
	if is_instance_valid(player):
		if was:
			player.input_enabled = true
			player.camera.current = true
		player.swallow_use()
		player.refresh_fp_hidden()
	if current == self:
		current = null
	if is_inside_tree():
		queue_free()


func _hide_ui(now: bool) -> void :
	_scan -= 1
	if _scan > 0 and not now:
		return
	_scan = SCAN
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var l =  n as CanvasLayer
		if not l.visible or not Bodycam.is_hud(l):
			continue
		l.visible = false
		_hidden.append(l)


func _show_ui() -> void :
	for l in _hidden:
		if is_instance_valid(l):
			l.visible = true
	_hidden.clear()
