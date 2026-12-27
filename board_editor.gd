class_name BoardEditor
extends UIDialog

const WIDE =  1080.0
const NARROW =  760.0
const SIDE =  320.0
const PAPER =  Color("f2e8d2")
const WOOD =  Color("4a3a28")
const INK =  Color(0.11, 0.1, 0.09)
const TEXT_SIZE =  24
const LIST_HEIGHT =  250.0
const ROW_HEIGHT =  46.0

static var current: BoardEditor

var board: PropBoard
var manage =  false
var _edit: TextEdit
var _count: Label
var _all: CheckBox
var _rows =  {}
var _last =  ""


func _init(target: PropBoard, can_manage: bool, roster: Dictionary) -> void :
	super ("公告牌", WIDE if can_manage else NARROW)
	board = target
	manage = can_manage
	var cols =  HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	content.add_child(cols)

	var left =  VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var frame =  PanelContainer.new()
	var wood =  StyleBoxFlat.new()
	wood.bg_color = WOOD
	wood.set_content_margin_all(14)
	frame.add_theme_stylebox_override("panel", wood)
	left.add_child(frame)
	_edit = TextEdit.new()
	_edit.custom_minimum_size = Vector2(0, 360)
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_edit.placeholder_text = Lang.t("输入内容")
	var paper =  StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_content_margin_all(18)
	_edit.add_theme_stylebox_override("normal", paper)
	_edit.add_theme_stylebox_override("focus", paper)
	_edit.add_theme_stylebox_override("read_only", paper)
	_edit.add_theme_font_override("font", UIStyle.font(500))
	_edit.add_theme_font_size_override("font_size", TEXT_SIZE)
	_edit.add_theme_color_override("font_color", INK)
	_edit.add_theme_color_override("font_placeholder_color", Color(INK, 0.38))
	_edit.add_theme_color_override("caret_color", INK)
	_edit.add_theme_color_override("selection_color", Color(0.93, 0.66, 0.26, 0.45))
	_edit.add_theme_color_override("font_selected_color", INK)
	_edit.text = board.text
	_last = board.text
	_edit.text_changed.connect(_on_text)
	_edit.gui_input.connect(_on_edit_key)
	frame.add_child(_edit)
	_count = UIStyle.label("", 18, UIStyle.TEXT_DIM, 500)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	left.add_child(_count)
	_recount()

	if manage:
		cols.add_child(_build_side(roster))
	add_button("保存", _save, true)
	add_button("取消", dismiss)


func _build_side(roster: Dictionary) -> Control:
	var side =  VBoxContainer.new()
	side.custom_minimum_size = Vector2(SIDE, 0)
	side.add_theme_constant_override("separation", 12)
	side.add_child(UIStyle.label("成员权限", 24, Color.WHITE, 700))
	side.add_child(UIStyle.rule())
	_all = _switch_row(side, "所有成员可编辑", bool(roster.get("open", true)), false, true)
	_all.toggled.connect(_on_all)
	side.add_child(UIStyle.rule())
	var rows: Array = roster.get("rows", [])
	if rows.is_empty():
		var none =  UIStyle.label("房间里没有其他成员", 18, UIStyle.TEXT_DIM)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		side.add_child(none)
		return side
	var scroll =  ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, minf(LIST_HEIGHT, rows.size() * (ROW_HEIGHT + 6.0)))
	side.add_child(scroll)
	var list =  VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for row in rows:
		var r: Dictionary = row
		var who =  str(r.get("name", ""))
		if bool(r.get("fixed", false)):
			who += "  " + Lang.t("（放置者）")
		var box =  _switch_row(list, who, bool(r.get("allow", true)), bool(r.get("fixed", false)), false)
		if not bool(r.get("fixed", false)):
			_rows[int(r.get("peer", 0))] = box
	return side


func _switch_row(parent: Control, text: String, on: bool, locked: bool, translate: bool) -> CheckBox:
	var row =  HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var name_label =  UIStyle.label(text, 20, UIStyle.TEXT if not locked else UIStyle.TEXT_DIM, 500)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if not translate:
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(name_label)
	var box =  CheckBox.new()
	box.button_pressed = on
	box.disabled = locked
	box.focus_mode = Control.FOCUS_NONE
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(box)
	return box


static func live() -> bool:
	return current != null and is_instance_valid(current) and current.is_inside_tree()


func _enter_tree() -> void :
	super ()
	current = self


func _exit_tree() -> void :
	super ()
	if current == self:
		current = null


func _ready() -> void :
	super ()
	_edit.grab_focus.call_deferred()
	_edit.set_caret_line.call_deferred(_edit.get_line_count() - 1)
	_edit.set_caret_column.call_deferred(_edit.get_line(_edit.get_line_count() - 1).length())


func _process(_dt: float) -> void :
	if not is_instance_valid(board) or board.is_queued_for_deletion():
		dismiss()


func _on_all(on: bool) -> void :
	for p in _rows:
		(_rows[p] as CheckBox).button_pressed = on


func _on_text() -> void :
	var t =  _edit.text
	if t.length() > PropBoard.MAX_CHARS or t.count("\n") >= PropBoard.MAX_LINES:
		var line =  _edit.get_caret_line()
		var col =  _edit.get_caret_column()
		_edit.text = _last
		_edit.set_caret_line(mini(line, _edit.get_line_count() - 1))
		_edit.set_caret_column(mini(col, _edit.get_line(_edit.get_caret_line()).length()))
	_last = _edit.text
	_recount()


func _recount() -> void :
	_count.text = "%d / %d" % [_edit.text.length(), PropBoard.MAX_CHARS]


func _on_edit_key(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if k != null and k.pressed and not k.echo and k.ctrl_pressed\
	and (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER):
		_edit.accept_event()
		_save()


func _save() -> void :
	if _closing:
		return
	var t =  PropBoard.clean(_edit.text)
	var perms: Variant = null
	if manage and _all != null:
		var peers =  {}
		for p in _rows:
			peers[p] = (_rows[p] as CheckBox).button_pressed
		perms = {"open": _all.button_pressed, "peers": peers}
	if is_instance_valid(board):
		if Net.is_client():
			NetItems.send_board(board, t, perms)
		else:
			board.edit(Net.local_id() if Net.active() else 0, t, perms)
	dismiss()
