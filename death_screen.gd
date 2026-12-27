class_name DeathScreen
extends CanvasLayer

signal respawn

const FADE_TIME =  2.4
const FADE_MAX =  0.72
const RESPAWN_AT =  6.3
const COOLDOWN =  5.0
const CAUSES =  {
	DollBleeding.Death.WOUNDS: "致命伤", 
	DollBleeding.Death.BRAIN: "脑部损毁", 
	DollBleeding.Death.CORD: "颈髓离断", 
	DollBleeding.Death.BLAST: "爆炸冲击", 
	DollBleeding.Death.BLEEDOUT: "失血过多", 
	DollBleeding.Death.DECAP: "身首分离", 
	DollBleeding.Death.SPLIT: "躯干断裂", 
	DollBleeding.Death.DROWN: "溺水", 
	DollBleeding.Death.STRANGLE: "窒息", 
}

var player: Player
var hold =  false
var _turning =  false
var _asked =  false
var _t =  -1.0
var _veil: ColorRect
var _title: Label
var _cause: Label
var _count: Label
var _bar: UIMeter


func _ready() -> void :
	layer = 95
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(0, 0, 0, 0)
	_veil.visible = false
	add_child(_veil)

	var col =  VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_title = UIStyle.label("你死了", 64, Color(0.86, 0.2, 0.17), 800)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_cause = UIStyle.label("", 22, UIStyle.TEXT)
	_cause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_cause)
	_count = UIStyle.label("", 16, UIStyle.TEXT_DIM)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_count)
	var bar_row =  CenterContainer.new()
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar_row)
	_bar = UIMeter.new()
	_bar.custom_minimum_size = Vector2(280, 6)
	_bar.segments = 0
	_bar.ghost = false
	_bar.rate = 30.0
	_bar.color = Color(0.86, 0.2, 0.17)
	bar_row.add_child(_bar)
	for l in [_title, _cause, _count, _bar]:
		(l as Control).modulate.a = 0.0
		if l is Label:
			(l as Label).add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
			(l as Label).add_theme_constant_override("outline_size", 6)


func begin() -> void :
	_t = 0.0
	_turning = false
	hold = GameSettings.ragdoll_death and not Match.active()
	_asked = false
	if hold:
		NetPlayers.send_respawn(false)
	var kind =  player.bleeding.death_kind if player != null else -1
	_cause.text = str(CAUSES.get(kind, "死亡"))


func clear() -> void :
	_t = -1.0
	_veil.color.a = 0.0
	_veil.visible = false
	for l in [_title, _cause, _count, _bar]:
		(l as Control).modulate.a = 0.0
	_bar.set_value(0.0, true)


func _process(dt: float) -> void :
	if _t < 0.0:
		return
	if Match.active() and Match.state != Match.State.PLAYING:
		clear()
		return
	_t += dt
	if player != null and player.is_turning():
		_turning = true
	if _turning:
		_turn_view()
		return
	if hold:
		return
	var k =  minf(FADE_MAX, _t / FADE_TIME * FADE_MAX)
	_veil.color.a = k if GameSettings.fx_on("death") else 0.0
	_veil.visible = _veil.color.a > 0.0
	var m =  clampf((k - 0.4) / 0.35, 0.0, 1.0) if k > 0.4 else 0.0
	_title.modulate.a = m
	_cause.modulate.a = m
	_count.modulate.a = m * 0.9
	_bar.modulate.a = m * 0.9
	if Match.active() and Match.one_life():
		if _t >= MatchView.SPEC_DELAY:
			clear()
			return
		_bar.set_value(0.0)
		_bar.modulate.a = 0.0
		_count.text = Lang.t("等待下一局") if Match.playing() else ""
		return
	if Match.active():
		var wait =  float(Match.settings.get("respawn", RESPAWN_AT))
		_bar.set_value(_t / wait if Match.playing() else 0.0)
		_count.text = Lang.t("%d 秒后重生") % ceili(maxf(0.0, wait - _t)) if Match.playing() else ""
		return
	_bar.set_value(_t / RESPAWN_AT)
	_count.text = Lang.t("%d 秒后在出生点重生") % ceili(maxf(0.0, RESPAWN_AT - _t))
	if _t >= RESPAWN_AT:
		clear()
		respawn.emit()


func _turn_view() -> void :
	if player == null or not player.is_dead():
		clear()
		_turning = false
		return
	var k =  minf(FADE_MAX, _t / FADE_TIME * FADE_MAX)
	_veil.color.a = k if GameSettings.fx_on("death") else 0.0
	_veil.visible = _veil.color.a > 0.0
	var m =  clampf((k - 0.4) / 0.35, 0.0, 1.0) if k > 0.4 else 0.0
	_title.modulate.a = m
	_cause.modulate.a = m
	_count.modulate.a = m * 0.9
	_bar.modulate.a = 0.0
	_count.text = Lang.t("你已被感染，正在尸变……")


func _input(event: InputEvent) -> void :
	if not hold or _t < COOLDOWN or _asked or _turning:
		return
	var mb =  event as InputEventMouseButton
	var pad =  event is PadEvent and (Keys.pressed(event, "fire") or Keys.pressed(event, "jump"))
	if not pad and (mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT):
		return
	get_viewport().set_input_as_handled()
	if Net.is_client():
		_asked = true
		NetPlayers.send_respawn(true)
		return
	clear()
	respawn.emit()
