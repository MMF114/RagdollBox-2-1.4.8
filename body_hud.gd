class_name BodyHud
extends Control

const MARGIN =  24.0
const HEIGHT_K =  0.2
const MIN_H =  110.0
const TOUCH_MIN_H =  72.0
const ASPECT =  0.6
const GAP =  10.0
const CALM =  0.72
const HURT =  1.0
const FADE =  3.0
const CALM_RATE =  0.25
const HURT_RATE =  0.1

var player: Player
var touch: TouchControls

var _fig: BodyFigure
var _a =  CALM
var _placed =  Rect2()


static func shown() -> bool:
	return GameSettings.body_hud


static func reserve(vp: Vector2) -> float:
	if not shown():
		return 0.0
	return maxf(vp.y * HEIGHT_K, MIN_H) * ASPECT + GAP


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fig = BodyFigure.new()
	_fig.name = "Figure"
	_fig.rate = CALM_RATE
	add_child(_fig)
	_fig.modulate.a = _a


func body() -> Ragdoll:
	if player == null or not is_instance_valid(player):
		return null
	return player.ragdoll


func _process(dt: float) -> void :
	var rd =  body()
	var on =  shown() and BodyFigure.live(rd) and not player.is_dead()
	if on and not _place():
		on = false
	_fig.visible = on
	if not on:
		return
	if _fig.ragdoll != rd:
		_fig.ragdoll = rd
		_fig.refresh()
	var bad =  hurt(rd)
	_fig.rate = HURT_RATE if bad else CALM_RATE
	_a = move_toward(_a, HURT if bad else CALM, FADE * dt)
	_fig.modulate.a = _a


static func hurt(rd: Ragdoll) -> bool:
	var lb =  rd.limbs
	if lb != null and ( not lb.lost.is_empty() or not lb.load_of.is_empty()):
		return true
	var bl =  rd.bleeding
	return bl != null and ( not bl.wounds.is_empty() or not bl.bone_broken.is_empty() or bl.life < 0.999
		or bl.lost_fraction() > 0.01)


func _place() -> bool:
	var vp =  get_viewport_rect().size
	var h =  maxf(vp.y * HEIGHT_K, MIN_H)
	var at =  Vector2(MARGIN, vp.y - MARGIN - h)
	if touch != null and is_instance_valid(touch):
		var spot: Rect2 = touch.body_spot(h * ASPECT, h)
		if spot.size.y < TOUCH_MIN_H:
			return false
		h = minf(h, spot.size.y)
		at = Vector2(spot.position.x, spot.end.y - h)
	var r =  Rect2(at, Vector2(h * ASPECT, h))
	if r != _placed:
		_placed = r
		_fig.position = r.position
		_fig.size = r.size
	return true
