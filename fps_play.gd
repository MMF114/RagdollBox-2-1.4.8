class_name FpsPlay
extends MenuPage

signal quick_wanted
signal lobby_wanted

const GAP =  28
const HEADING =  76

var _quick: FpsCard
var _lobby: FpsCard
var _fetching =  false


func _ready() -> void :
	_build_page("开始游戏")
	slant_back()
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	_quick = _card("随机匹配", "quick")
	_quick.pressed.connect( func() -> void : quick_wanted.emit())
	row.add_child(_quick)
	_lobby = _card("公开大厅", "lobby")
	_lobby.pressed.connect( func() -> void : lobby_wanted.emit())
	row.add_child(_lobby)
	_quick.focus_neighbor_right = _quick.get_path_to(_lobby)
	_lobby.focus_neighbor_left = _lobby.get_path_to(_quick)
	hide()


func _card(title: String, art: String) -> FpsCard:
	var c =  FpsCard.new()
	c.name = art.capitalize()
	c.heading = Lang.t(title)
	c.heading_size = HEADING
	c.caption_size = 22
	c.cut = 46.0
	c.picture = FpsJoin.art(art)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func _opening() -> void :
	if _fetching:
		return
	_fetching = true
	NetLobby.find(self, _on_rooms)


func _on_rooms(rooms: Array, ok: bool, final: bool) -> void :
	if final:
		_fetching = false
	if not is_inside_tree():
		return
	var list =  FpsJoin.fps_rooms(rooms)
	var people =  0
	for r in list:
		people += int((r as Dictionary).get("players", 0))
	if not final and list.is_empty():
		return
	_quick.caption = Lang.t("在线玩家 %d") % people if ok or not list.is_empty() else Lang.t("离线")
	_lobby.caption = Lang.t("房间 %d") % list.size() if ok or not list.is_empty() else Lang.t("离线")


func _initial_focus() -> Control:
	return _quick
