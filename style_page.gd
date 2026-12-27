class_name StylePage
extends MenuPage

var profile: ProfilePage


func _ready() -> void :
	_build_page("个性化")
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	profile = ProfilePage.new()
	profile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(profile)
	var refresh =  slant("Refresh", "刷新", "restart.svg", SLANT_FOOT)
	refresh.pressed.connect( func() -> void : NetProfile.refresh(true))
	footer_left.add_child(refresh)
	slant_back()
	hide()


func _opening() -> void :
	profile.opening()


func _closing() -> void :
	profile.closing()


func _initial_focus() -> Control:
	return _page_tabs[_page_me] if _page_me >= 0 and _page_me < _page_tabs.size() else back_button
