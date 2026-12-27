class_name WorkshopComments
extends VBoxContainer

signal sign_in_wanted
signal posted

const INDENT =  40
const BOX_H =  104
const ERROR_COLOR =  Color(0.95, 0.45, 0.35)
const OK_COLOR =  Color(0.75, 0.9, 0.75)
const DIM =  Color(0.6, 0.62, 0.66)

var mod_id =  0
var author =  ""

var _page =  1
var _total =  0
var _shown =  0
var _gen =  0
var _req: HTTPRequest
var _busy =  false
var _parent =  0
var _busy_post =  false
var _count: Label
var _compose: VBoxContainer
var _guest: HBoxContainer
var _reply_row: HBoxContainer
var _reply_label: Label
var _box: TextEdit
var _chars: Label
var _send: SlantButton
var _status: Label
var _list: VBoxContainer
var _empty: Label
var _more: Button


func _init() -> void :
	add_theme_constant_override("separation", 14)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	add_child(head)
	var title =  UIStyle.title("评论", 30)
	head.add_child(title)
	_count = UIStyle.label("", 18, DIM, 600)
	_count.size_flags_vertical = Control.SIZE_SHRINK_END
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(_count)

	_guest = HBoxContainer.new()
	_guest.add_theme_constant_override("separation", 18)
	add_child(_guest)
	var why =  UIStyle.label("登录创意工坊后可以发表评论和点赞", 17, UIStyle.TEXT)
	why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_guest.add_child(why)
	var login =  MenuPage.slant("Login", "登录", "ws_user.svg", Vector2(170, 46))
	login.pressed.connect( func() -> void : sign_in_wanted.emit())
	_guest.add_child(login)

	_compose = VBoxContainer.new()
	_compose.add_theme_constant_override("separation", 8)
	add_child(_compose)
	_reply_row = HBoxContainer.new()
	_reply_row.add_theme_constant_override("separation", 10)
	_compose.add_child(_reply_row)
	_reply_label = UIStyle.label("", 15, DIM, 600)
	_reply_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_reply_row.add_child(_reply_label)
	var cancel =  WorkshopComments.link_button("取消回复")
	cancel.pressed.connect( func() -> void : reply_to(0, ""))
	_reply_row.add_child(cancel)
	_reply_row.hide()
	_box = TextEdit.new()
	_box.custom_minimum_size = Vector2(0, BOX_H)
	_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_box.placeholder_text = "发表评论"
	_box.add_theme_font_override("font", UIStyle.font(400))
	_box.add_theme_font_size_override("font_size", 17)
	_box.add_theme_color_override("font_placeholder_color", Color(DIM, 0.7))
	_box.add_theme_color_override("font_color", Color.WHITE)
	_box.add_theme_color_override("caret_color", Color.WHITE)
	_box.add_theme_color_override("selection_color", Color(1, 1, 1, 0.25))
	_box.add_theme_stylebox_override("normal", WorkshopComments.ink_box(Color(1, 1, 1, 0.22)))
	_box.add_theme_stylebox_override("focus", WorkshopComments.ink_box(Color.WHITE))
	_box.text_changed.connect(_on_typed)
	_compose.add_child(_box)
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_compose.add_child(row)
	_chars = UIStyle.label("0 / %d" % WorkshopSocial.BODY_MAX, 14, DIM)
	_chars.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_chars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_chars)
	_status = UIStyle.label("", 15, DIM, 600)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(_status)
	_send = MenuPage.slant("Send", "发表", "ws_send.svg", Vector2(170, 46))
	_send.pressed.connect(_post)
	row.add_child(_send)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	add_child(_list)
	_empty = UIStyle.label("", 17, DIM)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.custom_minimum_size = Vector2(0, 90)
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_empty)
	_more = WorkshopComments.link_button("加载更多评论")
	_more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_more.pressed.connect( func() -> void :
		_page += 1
		_fetch())
	add_child(_more)
	WorkshopSocial.events.account_changed.connect(_sync_account)
	_sync_account()


static func ink_box(edge: Color) -> StyleBoxFlat:
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.7)
	sb.border_color = edge
	sb.set_border_width_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


static func link_button(text: String) -> Button:
	var b =  Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", UIStyle.font(700))
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", DIM)
	for c in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	var pad =  StyleBoxEmpty.new()
	pad.content_margin_left = 6
	pad.content_margin_right = 6
	pad.content_margin_top = 2
	pad.content_margin_bottom = 2
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(s, pad)
	var focus =  StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color(1, 1, 1, 0.6)
	focus.set_border_width_all(1)
	b.add_theme_stylebox_override("focus", focus)
	return b


func open_for(id: int, owner_name: String) -> void :
	if id == mod_id and _shown > 0:
		return
	mod_id = id
	author = owner_name
	reply_to(0, "")
	_box.text = ""
	_on_typed()
	_set_status("", false)
	reload()


func reload() -> void :
	_gen += 1
	if is_instance_valid(_req):
		_req.cancel_request()
		_req.queue_free()
	_req = null
	_page = 1
	_total = 0
	_shown = 0
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_count.text = ""
	if mod_id <= 0:
		_empty.text = ""
		_more.hide()
		return
	_fetch()


func _fetch() -> void :
	var gen =  _gen
	_busy = true
	_more.disabled = true
	_empty.visible = _shown == 0
	_empty.text = Lang.t("加载中")
	_req = WorkshopSocial.comments(self, mod_id, _page, func(d: Dictionary) -> void :
		if gen != _gen:
			return
		_req = null
		_busy = false
		_more.disabled = false
		if not bool(d.get("ok", false)):
			_empty.visible = _shown == 0
			_empty.text = WorkshopSocial.error_text(d)
			_more.hide()
			return
		_total = int(d.get("total", 0))
		var list: Array = d.get("comments", []) if d.get("comments") is Array else []
		for c: Variant in list:
			if c is Dictionary:
				_add_thread(c)
		_shown += list.size()
		_count.text = str(_total) if _total > 0 else ""
		_empty.visible = _shown == 0
		_empty.text = Lang.t("暂无评论")
		_more.visible = _shown < _total and not list.is_empty())


func _add_thread(c: Dictionary) -> void :
	_list.add_child(_entry(c, false))
	var replies: Array = c.get("replies", []) if c.get("replies") is Array else []
	for r: Variant in replies:
		if r is Dictionary:
			_list.add_child(_entry(r, true))


func _entry(c: Dictionary, reply: bool) -> Control:
	var wrap =  MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", INDENT if reply else 0)
	var box =  HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	wrap.add_child(box)
	var bar =  ColorRect.new()
	bar.color = Color(1, 1, 1, 0.14 if reply else 0.0)
	bar.custom_minimum_size = Vector2(2, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(col)
	var pad_top =  Control.new()
	pad_top.custom_minimum_size = Vector2(0, 8)
	pad_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pad_top)
	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	var who =  str(c.get("author", ""))
	var who_label =  UIStyle.label(WordFilter.other(who), 16, Color.WHITE, 700)
	who_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.add_child(who_label)
	if who != "" and who == author:
		head.add_child(WorkshopComments.tag("作者"))
	if bool(c.get("mine", false)):
		head.add_child(WorkshopComments.tag("我"))
	var to =  str(c.get("replyTo", ""))
	if reply and to != "":
		var arrow =  UIStyle.label(Lang.t("回复 %s") % WordFilter.other(to), 14, DIM)
		arrow.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(arrow)
	var when  =  UIStyle.label(WorkshopComments.ago(int(c.get("createdAt", 0))), 14, DIM)
	when .auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	when .size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child( when )
	var push =  Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(push)
	var id =  int(c.get("id", 0))
	var root =  int(c.get("parent", 0))
	if WorkshopSocial.signed_in():
		var re =  WorkshopComments.link_button("回复")
		re.pressed.connect( func() -> void : reply_to(root if root > 0 else id, who))
		head.add_child(re)
	if bool(c.get("canDelete", false)):
		var del =  WorkshopComments.link_button("删除")
		del.pressed.connect(_ask_delete.bind(id, str(c.get("body", ""))))
		head.add_child(del)
	var body =  UIStyle.label(WordFilter.other(str(c.get("body", ""))), 16, UIStyle.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	body.add_theme_constant_override("line_spacing", 3)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(body)
	var pad_bottom =  Control.new()
	pad_bottom.custom_minimum_size = Vector2(0, 8)
	pad_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pad_bottom)
	if not reply:
		var line =  ColorRect.new()
		line.color = Color(1, 1, 1, 0.08)
		line.custom_minimum_size = Vector2(0, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stack =  VBoxContainer.new()
		stack.add_theme_constant_override("separation", 0)
		stack.add_child(line)
		stack.add_child(wrap)
		return stack
	return wrap


static func tag(text: String) -> Control:
	var p =  PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 0
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(UIStyle.label(text, 12, Color.BLACK, 700))
	return p


static func ago(ms: int) -> String:
	if ms <= 0:
		return ""
	var s =  int(Time.get_unix_time_from_system()) - ms / 1000
	if s < 60:
		return Lang.t("刚刚")
	if s < 3600:
		return Lang.t("%d 分钟前") % (s / 60)
	if s < 86400:
		return Lang.t("%d 小时前") % (s / 3600)
	if s < 30 * 86400:
		return Lang.t("%d 天前") % (s / 86400)
	return NetNews.date(ms / 1000).left(10)


func reply_to(id: int, who: String) -> void :
	_parent = id
	_reply_row.visible = id > 0
	_reply_label.text = Lang.t("回复 %s") % WordFilter.other(who) if id > 0 else ""
	if id > 0 and _compose.visible:
		_box.grab_focus()


func _sync_account() -> void :
	var on =  WorkshopSocial.signed_in()
	_guest.visible = not on
	_compose.visible = on
	if on:
		_box.placeholder_text = Lang.t("以 %s 的身份发表评论") % WorkshopSocial.user_name()
	if mod_id > 0 and is_inside_tree():
		reload()


func _on_typed() -> void :
	var t =  _box.text
	if t.length() > WorkshopSocial.BODY_MAX:
		var line =  _box.get_caret_line()
		var col =  _box.get_caret_column()
		_box.text = t.left(WorkshopSocial.BODY_MAX)
		_box.set_caret_line(line)
		_box.set_caret_column(col)
	_chars.text = "%d / %d" % [_box.text.length(), WorkshopSocial.BODY_MAX]
	_send.disabled = _box.text.strip_edges() == "" or _busy_post



func _post() -> void :
	var text =  _box.text.strip_edges()
	if text == "" or mod_id <= 0 or _busy_post:
		return
	_busy_post = true
	_send.disabled = true
	_set_status("发送中", false)
	WorkshopSocial.post(self, mod_id, text, _parent, func(d: Dictionary) -> void :
		_busy_post = false
		if not bool(d.get("ok", false)):
			_set_status(WorkshopSocial.error_text(d), true)
			_on_typed()
			return
		_box.text = ""
		reply_to(0, "")
		_on_typed()
		_set_status("已发表", false)
		posted.emit()
		reload())


func _ask_delete(id: int, body: String) -> void :
	var d =  UIDialog.new("删除评论", 600.0)
	d.text(WordFilter.other(body).left(200), 17, UIStyle.TEXT, true)
	d.add_button("删除", func() -> void :
		d.dismiss()
		WorkshopSocial.remove(self, id, func(r: Dictionary) -> void :
			if not bool(r.get("ok", false)):
				_set_status(WorkshopSocial.error_text(r), true)
				return
			_set_status("已删除", false)
			reload()), true)
	d.add_button("取消", func() -> void : d.dismiss())
	get_tree().root.add_child(d)


func _set_status(text: String, error: bool) -> void :
	_status.text = Lang.t(text) if text != "" else ""
	_status.add_theme_color_override("font_color", ERROR_COLOR if error else OK_COLOR)
