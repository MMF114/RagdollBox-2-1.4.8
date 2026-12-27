class_name UISound
extends RefCounted

const LEVEL_DB =  {
	"ui_hover": -28.0, 
	"ui_click": -20.0, 
	"ui_toggle": -20.0, 
	"ui_slider": -30.0, 
	"fps_tick": -12.0, 
	"fps_go": -14.0, 
	"fps_hit": -12.0, 
	"fps_hitbody": -11.0, 
	"fps_hithead": -9.0, 
	"fps_kill": -10.0, 
	"fps_headshot": -9.0, 
	"fps_levelup": -11.0, 
	"fps_round_win": -5.0, 
	"fps_round_lose": -7.0, 
	"fps_win": -14.0, 
	"fps_lose": -13.0, 
	"fps_infect": -12.0, 
	"fps_turned": -12.0, 
	"fps_found": -16.0, 
	"fps_select": -17.0, 
}
const HOVER_GAP =  0.04
const SLIDER_GAP =  0.06
const POLYPHONY =  8

static var _tree: SceneTree
static var _player: AudioStreamPlayer
static var _last =  {}


static func install(tree: SceneTree) -> void :
	if _tree == tree:
		return
	_tree = tree
	tree.node_added.connect(_hook)
	_walk(tree.root)


static func play(id: String) -> void :
	if _tree == null or Sfx.silent:
		return
	var s =  Sfx.stream(id)
	var voice =  _voice()
	if s == null or voice == null:
		return
	if not voice.playing:
		voice.play()
	var pb =  voice.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if pb != null:
		pb.play_stream(s, 0.0, float(LEVEL_DB.get(id, -18.0)))


static func _walk(n: Node) -> void :
	_hook(n)
	for c in n.get_children():
		_walk(c)


static func _hook(n: Node) -> void :
	if not (n is BaseButton or n is Slider) or n.has_meta(&"ui_sound"):
		return
	n.set_meta(&"ui_sound", true)
	if n is BaseButton:
		var b =  n as BaseButton
		b.mouse_entered.connect(_hover.bind(b))
		b.pressed.connect(_press.bind(b))
	else:
		(n as Slider).value_changed.connect(_slide.bind(n))


static func _hover(b: BaseButton) -> void :
	if b.disabled or TouchInput.active or not _gap("hover", HOVER_GAP):
		return
	play("ui_hover")


static func _press(b: BaseButton) -> void :
	play("ui_toggle" if b.toggle_mode else "ui_click")


static func _slide(_value: float, s: Slider) -> void :
	if not s.is_visible_in_tree():
		return
	if not (s.has_focus() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		return
	if _gap("slider", SLIDER_GAP):
		play("ui_slider")


static func _gap(key: String, gap: float) -> bool:
	var now =  Time.get_ticks_msec() * 0.001
	if now - float(_last.get(key, -1000000000.0)) < gap:
		return false
	_last[key] = now
	return true


static func _voice() -> AudioStreamPlayer:
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		return _player
	var p =  AudioStreamPolyphonic.new()
	p.polyphony = POLYPHONY
	_player = AudioStreamPlayer.new()
	_player.name = "UISound"
	_player.stream = p
	_player.bus = Audio.bus_of("ui")
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_tree.root.add_child(_player)
	return _player
