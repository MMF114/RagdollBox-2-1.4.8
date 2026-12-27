class_name FpsHitMarker
extends Control

const GAP =  8.0
const LEN =  10.0
const WIDTH =  2.4
const OUTLINE =  1.5
const POP =  0.08
const POP_K =  0.55
const FADE =  0.16
const BODY_HOLD =  0.09
const HEAD_HOLD =  0.14
const KILL_HOLD =  0.3
const BODY =  Color(1.0, 1.0, 1.0)
const HEAD =  Color(1.0, 0.36, 0.22)
const KILL =  Color(0.96, 0.14, 0.1)
const SOUND_GAP =  0.05

static var current: FpsHitMarker

var _t =  9.0
var _hold =  BODY_HOLD
var _len =  1.0
var _width =  1.0
var _color =  BODY
var _rank =  0


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null


static func hit(head: bool) -> void :
	if head:
		if Sfx.spaced("fps_hitmark", SOUND_GAP):
			UISound.play("fps_hithead")
	elif Sfx.spaced("fps_hitmark", SOUND_GAP):
		UISound.play("fps_hitbody")
	if current != null:
		current._show(1 if head else 0)


static func kill(head: bool) -> void :
	if current != null:
		current._show(3 if head else 2)


func _show(rank: int) -> void :
	var live =  _t < _hold + FADE
	if live and rank < _rank and _t < _hold:
		_t = minf(_t, POP)
		return
	_rank = rank
	_t = 0.0
	match rank:
		0:
			_hold = BODY_HOLD
			_len = 1.0
			_width = 1.0
			_color = BODY
		1:
			_hold = HEAD_HOLD
			_len = 1.2
			_width = 1.25
			_color = HEAD
		_:
			_hold = KILL_HOLD
			_len = 1.6 if rank == 3 else 1.45
			_width = 1.6
			_color = KILL
	queue_redraw()


func _process(dt: float) -> void :
	if _t < _hold + FADE:
		_t += dt
		queue_redraw()


func _draw() -> void :
	if _t >= _hold + FADE:
		return
	var a =  1.0 if _t < _hold else 1.0 - (_t - _hold) / FADE
	var px =  maxf(1.0, get_viewport_rect().size.y / 1080.0)
	var pop =  1.0 + POP_K * pow(maxf(0.0, 1.0 - _t / POP), 2.0)
	var g =  GAP * px * (1.0 + (pop - 1.0) * 0.5)
	var l =  LEN * _len * px * pop
	var w =  WIDTH * _width * px
	var edge =  Color(0.0, 0.0, 0.0, 0.55 * a)
	var c =  Color(_color, a)
	for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var u =  (d as Vector2).normalized()
		draw_line(u * (g - OUTLINE * px * 0.5), u * (g + l + OUTLINE * px * 0.5), edge, w + OUTLINE * px * 2.0, true)
	for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var u =  (d as Vector2).normalized()
		draw_line(u * g, u * (g + l), c, w, true)
