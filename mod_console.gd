class_name ModConsole
extends PanelContainer

const LINES =  40
const HISTORY =  40

static var lua: ModLua
static var _history =  PackedStringArray()

var _out: Label
var _stats: Label
var _input: LineEdit
var _hist_i =  -1
var _stats_t =  0.0


static func vm() -> ModLua:
	if lua != null and lua.running():
		return lua
	var p =  ModPack.new()
	p.id = "console"
	p.name = "console"
	p.dir = Mods.root().path_join("_console")
	DirAccess.make_dir_recursive_absolute(p.dir.path_join("scripts"))
	lua = ModLua.new(p)
	if not lua.start():
		lua = null
		return null
	ModScripts.runs.append(lua)
	ModScripts.listens_changed()
	return lua


static func close_vm() -> void :
	if lua != null:
		ModScripts.runs.erase(lua)
		lua.stop()
	lua = null


static func execute(code: String) -> PackedStringArray:
	var v =  vm()
	if v == null:
		return PackedStringArray([Lang.t("当前平台不支持模组脚本")])
	var before =  v.logged
	var src =  code
	if str(v.vm.call("check", "console", "return " + code)) == "":
		src = "local r = table.pack(" + code + ") if r.n > 0 then print(table.unpack(r, 1, r.n)) end"
	var err =  str(v.vm.call("run", "console", src))
	var out =  v.output.slice(maxi(0, v.output.size() - (v.logged - before)))
	if err != "":
		out.append("[error] " + err)
	ModScripts.listens_changed()
	return out


func _ready() -> void :
	theme = UIStyle.theme()
	add_theme_stylebox_override("panel", UIStyle.box(Color(0.02, 0.022, 0.026, 0.92), UIStyle.PANEL_EDGE))
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_left = 16.0
	offset_right = -16.0
	offset_top = 16.0
	custom_minimum_size = Vector2(0, 360 if TouchInput.active else 300)
	var col =  VBoxContainer.new()
	add_child(col)
	_stats = UIStyle.label("", 14, UIStyle.TEXT_DIM)
	col.add_child(_stats)
	_out = UIStyle.label("", 15)
	_out.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_out.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_out.clip_text = true
	_out.add_theme_font_override("font", UIStyle.font(400))
	col.add_child(_out)
	_input = LineEdit.new()
	_input.placeholder_text = "rdb.spawn(\"crate\", rdb.aim(rdb.local_player()).pos)"
	_input.custom_minimum_size = Vector2(0, 52 if TouchInput.active else 38)
	_input.text_submitted.connect(_submit)
	_input.gui_input.connect(_keys)
	col.add_child(_input)
	visible = false


func toggle(on: bool) -> void :
	visible = on
	var p =  ModNet.local_player()
	if on:
		if p != null:
			p.set_mouse_captured(false)
		_input.grab_focus()
		_refresh()
	else:
		_input.release_focus()
		if p != null and not ModUI.modal_open():
			p.set_mouse_captured(true)


func _submit(text: String) -> void :
	var code =  text.strip_edges()
	_input.clear()
	if code == "":
		return
	_history.append(code)
	if _history.size() > HISTORY:
		_history = _history.slice(_history.size() - HISTORY)
	_hist_i = -1
	_print("> " + code)
	for line in execute(code):
		_print(line)


func _keys(e: InputEvent) -> void :
	var k =  e as InputEventKey
	if k == null or not k.pressed or _history.is_empty():
		return
	if k.keycode == KEY_UP:
		_hist_i = _history.size() - 1 if _hist_i < 0 else maxi(0, _hist_i - 1)
	elif k.keycode == KEY_DOWN and _hist_i >= 0:
		_hist_i = mini(_history.size() - 1, _hist_i + 1)
	else:
		return
	_input.text = _history[_hist_i]
	_input.caret_column = _input.text.length()
	_input.accept_event()


func _print(line: String) -> void :
	var rows =  _out.text.split("\n") if _out.text != "" else PackedStringArray()
	rows.append(line.left(300))
	if rows.size() > LINES:
		rows = rows.slice(rows.size() - LINES)
	_out.text = "\n".join(rows)


func _process(dt: float) -> void :
	if not visible:
		return
	_stats_t -= dt
	if _stats_t <= 0.0:
		_stats_t = 0.5
		_refresh()


func _refresh() -> void :
	var parts =  PackedStringArray([Lang.t("模组脚本每帧 %.2f ms（预算 %.0f）") % [ModScripts.frame_ms, ModScripts.FRAME_BUDGET_MS]])
	for list: Array[ModLua] in [ModScripts.runs, ModScripts.client_runs]:
		for r in list:
			parts.append("%s%s %.2f" % [r.pack.id, "·c" if r.client else "", r.ms_avg])
	_stats.text = "   ".join(parts)
