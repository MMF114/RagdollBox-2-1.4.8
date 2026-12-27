class_name DoorPrompt
extends Control

const GAP =  8.0
const ROW =  32.0
const OFFSET =  Vector2(28.0, -22.0)
const FADE =  0.12
const LOOK =  0.05
const FONT_SIZE =  22

static var current: DoorPrompt
static var _live: Array[DoorPrompt] = []

var player: Player

var _door: Door
var _seat =  {}
var _rows: Array = []
var _a =  0.0
var _look_t =  0.0
var _at =  Vector2.ZERO
var _tap =  Rect2()


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.append(self)
	current = self


func _exit_tree() -> void :
	_live.erase(self)
	if current == self:
		current = _live.back() if not _live.is_empty() else null


func _process(dt: float) -> void :
	var g: PlayerGrab = player.grab if player != null and is_instance_valid(player) else null
	var driven =  _driven()
	var want =  0.0
	var shown =  false
	if driven != null:
		shown = Possession.current.focused()
	else:
		shown = g != null and not player.is_down() and player.has_focus() and not g.holding_now() and not _dragging()
	_seat = {}
	if shown and driven == null and player.seat != null:
		_door = null
		_rows = []
		_seat = player.seat.use_target() if not player.seat.chase else {}
		if not _seat.is_empty():
			_rows = [[Keys.short("use"), "关门" if _seat.has("door") else "换座位"]]
			var sp =  player.seat.car.shown_transform() * (_seat.at as Vector3)
			if player.camera != null and not player.camera.is_position_behind(sp):
				_at = player.camera.unproject_position(sp)
				want = 1.0
	elif not shown:
		_door = null
	else:
		_look_t -= dt
		if _look_t <= 0.0:
			_look_t = LOOK
			var hit: Dictionary = Possession.current.use_aim() if driven != null else g._aim()
			_door = hit.collider as Door if not hit.is_empty() and hit.collider is Door else null
			if _door != null:
				var who: Player = driven.hands if driven != null else player
				_rows = who.door_hand.rows(who, _door)
		if _door != null and is_instance_valid(_door):
			var from =  driven.global_position if driven != null else player.global_position
			var cam =  player.view_camera() if driven != null else player.camera
			var p =  _door.handle_point(_door.inside(from))
			if not _rows.is_empty() and cam != null and not cam.is_position_behind(p):
				_at = cam.unproject_position(p)
				want = 1.0
	_a = move_toward(_a, want, dt / FADE)
	visible = _a > 0.0
	if not visible:
		_tap = Rect2()
	queue_redraw()


func _driven() -> Npc:
	var h =  player as NpcHands
	if h == null or not is_instance_valid(h) or not Possession.live() or not Possession.current.driving or Possession.current.npc != h.npc:
		return null
	return h.npc


func _dragging() -> bool:
	return player.weapon is FPToolGun and (player.weapon as FPToolGun).dragging()


func tap_at(pos: Vector2) -> bool:
	return visible and _a > 0.5 and _tap.has_area() and _tap.grow(8.0).has_point(pos)


func _draw() -> void :
	_tap = Rect2()
	if _rows.is_empty():
		return
	var s =  clampf(get_viewport_rect().size.y / 1080.0, 0.7, 2.0)
	var font =  UIStyle.display()
	var fs =  int(FONT_SIZE * s)
	var kfs =  int(fs * 0.9)
	var origin =  _at + OFFSET * s
	var ink =  Color(0, 0, 0, 0.75 * _a)
	var white =  Color(1, 1, 1, _a)
	var line =  int(4 * s)
	for i in _rows.size():
		var row: Array = _rows[i]
		var base =  origin + Vector2(0.0, ROW * s * i + font.get_ascent(fs))
		var letter =  str(row[0])
		var text =  Lang.t(str(row[1]))
		var ks =  SlantButton.key_size(letter, font, kfs)
		var cap =  Rect2(Vector2(base.x, base.y - font.get_ascent(fs) + (font.get_height(fs) - ks.y) * 0.5), ks)
		SlantButton.draw_key(self, cap, letter, font, kfs, false, _a)
		var tx =  base.x + ks.x + GAP * s
		draw_string_outline(font, Vector2(tx, base.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, line, ink)
		draw_string(font, Vector2(tx, base.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, white)
		if i > 0:
			var tw =  font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_tap = Rect2(Vector2(base.x, base.y - font.get_ascent(fs)), Vector2(tx + tw - base.x, ROW * s))
