class_name WorkshopPage
extends MenuPage

signal start(entry: Dictionary)

const TAB_HOME =  0
const TAB_MAPS =  1
const TAB_MODS =  2
const TAB_INSTALLED =  3
const TABS =  [["首页", "home.svg"], ["地图", "map.svg"], ["模组", "mods.svg"], ["已安装", "ws_installed.svg"]]
const SORT_NAMES =  ["综合", "最新", "下载最多"]
const SHELVES =  [["热门地图", "map", 0], ["热门模组", "mod", 0], ["最新地图", "map", 1], ["最新模组", "mod", 1]]
const MODAPI =  "https://modapi.riftcrown.com"
const RAIL_W =  230.0
const RAIL_ROW =  40.0
const CARD_MIN =  262.0
const GAP =  18
const HERO_H =  380.0
const SHELF_CARDS =  5
const SEARCH_DELAY =  0.5
const MORE_EDGE =  600.0
const BACKDROP =  Color(0.035, 0.037, 0.043)
const ART_ALPHA =  0.45
const ERROR_COLOR =  Color(0.95, 0.45, 0.35)
const OK_COLOR =  Color(0.8, 0.9, 0.8)
const DIM =  Color(0.6, 0.62, 0.66)
const BLUR =  "shader_type canvas_item;\nuniform float lod = 5.0;\nvoid fragment() {\n\tCOLOR = textureLod(TEXTURE, UV, lod) * COLOR;\n}\n"

var _tab =  TAB_HOME
var _tabs: Array[SlantButton] = []
var _search: LineEdit
var _search_t =  -1.0
var _query =  ""
var _account: SlantButton
var _refresh: SlantButton
var _status: Label
var _art: TextureRect
var _art_tw: Tween

var _home: ScrollContainer
var _hero: WorkshopHero
var _shelves: Array[Dictionary] = []
var _home_gen =  0
var _home_loaded =  false
var _home_reqs: Array = []

var _browse: HBoxContainer
var _rail: VBoxContainer
var _rail_group =  ButtonGroup.new()
var _scroll: ScrollContainer
var _count: Label
var _grid: GridContainer
var _empty: Label
var _sort =  0
var _tag =  ""
var _inst_kind =  "map"
var _page =  1
var _total =  0
var _gen =  0
var _busy =  false
var _failed =  false
var _loading: HTTPRequest
var _mods: Array[Dictionary] = []
var _cards =  {}

var _item: WorkshopItem
var _mod: Dictionary = {}
var _details =  {}
var _back_to =  TAB_HOME

var _dl: HTTPRequest
var _dl_slug =  ""


func _ready() -> void :
	_build_page("创意工坊")
	for c in get_children():
		if c is ColorRect or c is TextureRect:
			(c as CanvasItem).hide()
	var backdrop =  ColorRect.new()
	backdrop.color = BACKDROP
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	move_child(backdrop, 0)
	_art = TextureRect.new()
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.modulate.a = 0.0
	var mat =  ShaderMaterial.new()
	var sh =  Shader.new()
	sh.code = BLUR
	mat.shader = sh
	_art.material = mat
	add_child(_art)
	move_child(_art, 1)
	var shade =  TextureRect.new()
	shade.texture = _shade_tex()
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	move_child(shade, 2)

	header_extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_extra.add_theme_constant_override("separation", 10)
	var group =  ButtonGroup.new()
	for i in TABS.size():
		var b =  MenuPage.slant("Tab%d" % i, str(TABS[i][0]), str(TABS[i][1]), SLANT_TAB)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == _tab
		b.toggled.connect( func(on: bool) -> void :
			if on:
				_go(i))
		header_extra.add_child(b)
		_tabs.append(b)
	var push =  Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_extra.add_child(push)
	_search = _field(280)
	_search.placeholder_text = "搜索"
	_search.max_length = 40
	_search.clear_button_enabled = true
	_search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_search.text_changed.connect( func(_t: String) -> void : _search_t = SEARCH_DELAY)
	_search.text_submitted.connect( func(_t: String) -> void : _search_t = 0.0)
	header_extra.add_child(_search)
	_account = MenuPage.slant("Account", "登录", "ws_user.svg", Vector2(200, 48))
	_account.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_account.pressed.connect(_on_account)
	header_extra.add_child(_account)

	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stack =  Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(stack)
	_home = _build_home()
	_browse = _build_browse()
	_item = _build_item()
	for v: Control in [_home, _browse, _item]:
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stack.add_child(v)

	_refresh = MenuPage.slant("Refresh", "刷新", "restart.svg", SLANT_FOOT)
	_refresh.pressed.connect( func() -> void :
		_details.clear()
		_home_loaded = false
		if _item.visible:
			_open_item(_mod)
		elif _tab == TAB_HOME:
			_load_home()
		else:
			_reload())
	footer_left.add_child(_refresh)
	_status = footer_hint("")
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slant_back()
	WorkshopSocial.events.account_changed.connect(_sync_account)
	_sync_account()
	_show_view(_home)
	hide()


static func _shade_tex() -> GradientTexture2D:
	var g =  Gradient.new()
	g.set_color(0, Color(BACKDROP, 0.55))
	g.set_color(1, Color(BACKDROP, 0.97))
	var t =  GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.5, 0.0)
	t.fill_to = Vector2(0.5, 1.0)
	t.width = 4
	t.height = 64
	return t


func _build_home() -> ScrollContainer:
	var s =  ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var pad =  MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_bottom", 20)
	s.add_child(pad)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 30)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(col)
	_hero = WorkshopHero.new()
	_hero.custom_minimum_size = Vector2(0, HERO_H)
	_hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero.opened.connect(_open_item)
	col.add_child(_hero)
	for i in SHELVES.size():
		var shelf =  VBoxContainer.new()
		shelf.add_theme_constant_override("separation", 12)
		col.add_child(shelf)
		var head =  HBoxContainer.new()
		head.add_theme_constant_override("separation", 12)
		shelf.add_child(head)
		head.add_child(UIStyle.title(str(SHELVES[i][0]), 28))
		var push =  Control.new()
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		push.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(push)
		var all =  WorkshopComments.link_button("查看全部")
		all.add_theme_font_size_override("font_size", 16)
		all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		all.pressed.connect( func() -> void :
			_sort = int(SHELVES[i][2])
			_tag = ""
			_tabs[TAB_MODS if str(SHELVES[i][1]) == "mod" else TAB_MAPS].button_pressed = true)
		head.add_child(all)
		var row =  HBoxContainer.new()
		row.add_theme_constant_override("separation", GAP)
		shelf.add_child(row)
		var note =  UIStyle.label("", 16, DIM)
		note.custom_minimum_size = Vector2(0, 60)
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		shelf.add_child(note)
		_shelves.append({"row": row, "note": note, "box": shelf})
	var links =  VBoxContainer.new()
	links.add_theme_constant_override("separation", 12)
	col.add_child(links)
	links.add_child(UIStyle.title("链接", 28))
	var flow =  HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", GAP)
	flow.add_theme_constant_override("v_separation", GAP)
	links.add_child(flow)
	var items: Array = [["Site", "创意工坊网站", Workshop.site(), "ws_web.svg", "网站"], 
		["ModApi", "模组接口", MODAPI, "mods.svg", "文档"]]
	items.append_array(LinksPage.ITEMS)
	for item: Array in items:
		flow.add_child(LinksPage.make_tile(item))
	return s


func _build_browse() -> HBoxContainer:
	var b =  HBoxContainer.new()
	b.add_theme_constant_override("separation", 28)
	var rail_scroll =  ScrollContainer.new()
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail_scroll.custom_minimum_size = Vector2(RAIL_W, 0)
	b.add_child(rail_scroll)
	_rail = VBoxContainer.new()
	_rail.add_theme_constant_override("separation", 2)
	_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail_scroll.add_child(_rail)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.get_v_scroll_bar().value_changed.connect( func(_v: float) -> void : _maybe_more())
	b.add_child(_scroll)
	var pad =  MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_bottom", 20)
	_scroll.add_child(pad)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(col)
	_count = UIStyle.label("", 15, DIM, 600)
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(_count)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_grid.resized.connect(_fit_columns)
	col.add_child(_grid)
	_empty = UIStyle.label("", 18, DIM, 600)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty.custom_minimum_size = Vector2(0, 160)
	col.add_child(_empty)
	return b


func _build_item() -> WorkshopItem:
	var it =  WorkshopItem.new()
	it.primary_pressed.connect(_on_primary)
	it.remove_pressed.connect(_on_remove)
	it.sign_in_wanted.connect(_sign_in_dialog)
	it.backdrop.connect(_set_art)
	it.liked.connect( func(m: Dictionary) -> void :
		var slug =  str(m.get("slug", ""))
		if _details.has(slug):
			(_details[slug] as Dictionary)["liked"] = m.get("liked", false)
			(_details[slug] as Dictionary)["likes"] = m.get("likes", 0))
	it.comments.posted.connect( func() -> void :
		var slug =  str(_mod.get("slug", ""))
		_details.erase(slug))
	return it


func _fit_columns() -> void :
	var cols =  maxi(1, int(floor((_grid.size.x + GAP) / (CARD_MIN + GAP))))
	if cols != _grid.columns:
		_grid.columns = cols


func _show_view(v: Control) -> void :
	for x: Control in [_home, _browse, _item]:
		x.visible = x == v
	if v != _item:
		_set_art(null)


func set_kind(k: String) -> void :
	_tabs[TAB_MODS if k == "mod" else TAB_MAPS].button_pressed = true


func _go(i: int) -> void :
	var same =  i == _tab and not _item.visible
	_tab = i
	if same and is_visible_in_tree():
		return
	if i == TAB_HOME:
		_show_view(_home)
		if not _home_loaded:
			_load_home()
		return
	_show_view(_browse)
	_fill_rail()
	_reload()


func _kind() -> String:
	if _tab == TAB_INSTALLED:
		return _inst_kind
	return "mod" if _tab == TAB_MODS else "map"


func _opening() -> void :
	Workshop.prune_cache()
	_sync_account()
	if _item.visible:
		_show_view(_home if _tab == TAB_HOME else _browse)
	if _tab == TAB_HOME:
		_show_view(_home)
		_load_home()
	else:
		_go(_tab)


func _closing() -> void :
	_cancel_list()
	_cancel_home()
	_clear(_grid)
	_cards.clear()
	_mods.clear()
	_home_loaded = false
	_set_art(null)
	Workshop.forget()


func close() -> void :
	if visible and _item.visible:
		_leave_item()
		return
	super.close()


func _initial_focus() -> Control:
	return _tabs[_tab]


func _process(dt: float) -> void :
	if not visible:
		return
	if _search_t >= 0.0:
		_search_t -= dt
		if _search_t <= 0.0:
			_search_t = -1.0
			var q =  _search.text.strip_edges()
			if q != _query:
				_query = q
				if q != "" and _tab == TAB_HOME:
					_tabs[TAB_MAPS].button_pressed = true
				elif _tab != TAB_HOME:
					if _item.visible:
						_leave_item()
					_reload()
	if is_instance_valid(_dl):
		var total =  _dl.get_body_size()
		if total <= 0:
			total = int(_mod.get("size", 0))
		if str(_mod.get("slug", "")) == _dl_slug:
			_item.set_progress(true, clampf(float(_dl.get_downloaded_bytes()) / maxf(1.0, float(total)), 0.0, 1.0))


func _cancel_home() -> void :
	_home_gen += 1
	for h: Variant in _home_reqs:
		if is_instance_valid(h):
			(h as HTTPRequest).cancel_request()
			(h as HTTPRequest).queue_free()
	_home_reqs.clear()


func _load_home() -> void :
	_cancel_home()
	_home_loaded = true
	var gen =  _home_gen
	var pool =  {}
	var got =  [0]
	var featured: Array = []
	var feat_done =  [false]
	var settle =  func() -> void :
		if gen != _home_gen or not feat_done[0] or int(got[0]) < SHELVES.size():
			return
		if not featured.is_empty():
			_hero.set_items(featured, "官方推荐")
			return
		var mix: Array = []
		var maps: Array = pool.get(0, [])
		var mods: Array = pool.get(1, [])
		for k in 5:
			if k < maps.size():
				mix.append(maps[k])
			if k < mods.size():
				mix.append(mods[k])
		_hero.set_items(mix.slice(0, WorkshopHero.ROWS), "热门")
		_hero.visible = not mix.is_empty()
	_hero.set_items([], "官方推荐")
	_set_status("", false)
	_home_reqs.append(WorkshopSocial.featured(self, func(list: Array, _ok: bool) -> void :
		if gen != _home_gen:
			return
		featured.assign(list)
		feat_done[0] = true
		_hero.visible = true
		settle.call()))
	for i in SHELVES.size():
		var shelf: Dictionary = _shelves[i]
		_clear(shelf.row)
		(shelf.note as Label).text = Lang.t("加载中")
		(shelf.note as Label).show()
		var sort =  str(Workshop.SORTS[int(SHELVES[i][2])])
		_home_reqs.append(Workshop.list(self, sort, "", "", 1, func(data: Dictionary) -> void :
			if gen != _home_gen:
				return
			got[0] = int(got[0]) + 1
			var rows: Array = data.get("mods", []) if data.get("mods") is Array else []
			pool[i] = rows
			_fill_shelf(i, rows, data.is_empty())
			settle.call(), str(SHELVES[i][1])))


func _fill_shelf(i: int, rows: Array, failed: bool) -> void :
	var shelf: Dictionary = _shelves[i]
	var row: HBoxContainer = shelf.row
	_clear(row)
	var note: Label = shelf.note
	note.visible = rows.is_empty()
	note.text = Lang.t("无法连接创意工坊") if failed else Lang.t("暂无内容")
	if failed:
		_set_status("无法连接创意工坊", true)
	var n =  0
	for m: Variant in rows:
		if not m is Dictionary or n >= SHELF_CARDS:
			continue
		var card =  _make_card(m)
		row.add_child(card)
		n += 1
	for k in SHELF_CARDS - n:
		if n == 0:
			break
		var hole =  Control.new()
		hole.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hole)


func _make_card(m: Dictionary) -> WorkshopCard:
	var card =  WorkshopCard.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.setup(m)
	card.set_state(_state_text(m))
	card.pressed.connect( func() -> void : _open_item(card.mod))
	return card


func _fill_rail() -> void :
	for c in _rail.get_children():
		_rail.remove_child(c)
		c.queue_free()
	_rail_group = ButtonGroup.new()
	if _tab == TAB_INSTALLED:
		_rail_head("类型")
		for k: Array in [["地图", "map"], ["模组", "mod"]]:
			var kind =  str(k[1])
			_rail_row(str(k[0]), _inst_kind == kind, func() -> void :
				_inst_kind = kind
				_reload())
		return
	_rail_head("排序")
	for i in SORT_NAMES.size():
		_rail_row(str(SORT_NAMES[i]), i == _sort, func() -> void :
			_sort = i
			_reload())
	_rail_head("标签")
	var group =  ButtonGroup.new()
	var tags: Array = [""]
	tags.append_array(Workshop.MOD_TAGS if _kind() == "mod" else Workshop.TAGS)
	if not tags.has(_tag):
		_tag = ""
	for t: Variant in tags:
		var tag =  str(t)
		_rail_row(tag if tag != "" else "全部", tag == _tag, func() -> void :
			_tag = tag
			_reload(), group)


func _rail_head(text: String) -> void :
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 12 if _rail.get_child_count() > 0 else 0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail.add_child(gap)
	var l =  UIStyle.label(text, 15, DIM, 700)
	_rail.add_child(l)
	var gap2 =  Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rail.add_child(gap2)


func _rail_row(text: String, on: bool, act: Callable, group: ButtonGroup = null) -> void :
	var b =  Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group if group != null else _rail_group
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, RAIL_ROW)
	b.add_theme_font_override("font", UIStyle.font(600))
	b.add_theme_font_size_override("font_size", 16)
	for st: Array in [["normal", Color(0, 0, 0, 0)], ["hover", Color(1, 1, 1, 0.08)], ["disabled", Color(0, 0, 0, 0)], 
			["pressed", Color.WHITE], ["hover_pressed", Color.WHITE]]:
		var box =  StyleBoxFlat.new()
		box.bg_color = st[1]
		box.content_margin_left = 16.0
		box.content_margin_right = 10.0
		b.add_theme_stylebox_override(str(st[0]), box)
	var ring =  StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(1, 1, 1, 0.7)
	ring.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", ring)
	for c in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color(0.78, 0.8, 0.84))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	for c in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color.BLACK)
	b.button_pressed = on
	b.toggled.connect( func(pressed: bool) -> void :
		if pressed:
			act.call())
	_rail.add_child(b)


func _cancel_list() -> void :
	if is_instance_valid(_loading):
		_loading.cancel_request()
		_loading.queue_free()
	_loading = null
	_busy = false


func _reload() -> void :
	_gen += 1
	_cancel_list()
	_page = 1
	_total = 0
	_failed = false
	_mods.clear()
	_cards.clear()
	_clear(_grid)
	_scroll.scroll_vertical = 0
	if _tab == TAB_INSTALLED:
		var q =  _query.to_lower()
		for row in Workshop.installed_list(_inst_kind):
			if q == "" or str(row.get("title", "")).to_lower().contains(q) or str(row.get("author", "")).to_lower().contains(q):
				_add_card(row)
		_total = _mods.size()
		_after_fill()
		return
	_fetch_page()


func _fetch_page() -> void :
	var gen =  _gen
	_failed = false
	_busy = true
	_after_fill()
	_loading = Workshop.list(self, str(Workshop.SORTS[_sort]), _query, _tag, _page, func(data: Dictionary) -> void :
		if gen != _gen:
			return
		_loading = null
		_busy = false
		if data.is_empty():
			_failed = true
			_set_status("无法连接创意工坊", true)
			_after_fill()
			return
		_set_status("", false)
		_total = int(data.get("total", 0))
		for m: Variant in data.mods:
			if m is Dictionary and not _cards.has(str((m as Dictionary).get("slug", ""))):
				_add_card(m)
		_after_fill()
		_maybe_more.call_deferred(), _kind())


func _maybe_more() -> void :
	if _busy or _failed or _tab == TAB_INSTALLED or _mods.size() >= _total or _mods.is_empty() or not _browse.visible:
		return
	var bar =  _scroll.get_v_scroll_bar()
	if bar.max_value - bar.page - _scroll.scroll_vertical < MORE_EDGE:
		_page += 1
		_fetch_page()


func _after_fill() -> void :
	_empty.visible = _cards.is_empty() or _busy
	if _failed:
		_empty.text = Lang.t("无法连接创意工坊")
	elif _busy:
		_empty.text = Lang.t("加载中")
	elif _tab == TAB_INSTALLED:
		_empty.text = Lang.t("还没有安装任何内容")
	else:
		_empty.text = Lang.t("没有找到内容")
	if _empty.visible and not _cards.is_empty():
		_empty.custom_minimum_size.y = 60
	else:
		_empty.custom_minimum_size.y = 160
	var n =  _total if _tab != TAB_INSTALLED else _mods.size()
	_count.text = Lang.t("共 %d 项") % n if n > 0 else ""
	_count.visible = n > 0


func _add_card(mod: Dictionary) -> void :
	var slug =  str(mod.get("slug", ""))
	if slug == "":
		return
	_mods.append(mod)
	var card =  _make_card(mod)
	_grid.add_child(card)
	_cards[slug] = card


func _open_item(mod: Dictionary) -> void :
	if mod.is_empty():
		return
	if not _item.visible:
		_back_to = _tab
	var slug =  str(mod.get("slug", ""))
	_mod = _merged(slug, mod)
	if Workshop.adopt(_mod):
		_refresh_states()
	_show_view(_item)
	_item.show_mod(_mod)
	_refresh_actions()
	if not mod.has("downloads") and not _details.has(slug):
		_details[slug] = {}
	if _details.has(slug) and not (_details[slug] as Dictionary).is_empty():
		return
	Workshop.detail(self, slug, func(d: Dictionary) -> void :
		if d.is_empty():
			return
		_details[slug] = d
		if str(_mod.get("slug", "")) == slug:
			_mod = _merged(slug, _mod)
			_item.show_mod(_mod)
			_refresh_actions()
		_refresh_states())


func _leave_item() -> void :
	_show_view(_home if _tab == TAB_HOME else _browse)
	var card: WorkshopCard = _cards.get(str(_mod.get("slug", "")))
	if is_instance_valid(card) and card.is_visible_in_tree():
		card.grab_focus()
	else:
		_tabs[_tab].grab_focus()


func _merged(slug: String, mod: Dictionary) -> Dictionary:
	var d: Dictionary = _details.get(slug, {})
	if d.is_empty():
		return mod
	var out =  mod.duplicate()
	out.merge(d, true)
	return out


func _set_art(tex: Texture2D) -> void :
	if _art_tw != null and _art_tw.is_valid():
		_art_tw.kill()
	if tex == null:
		_art.modulate.a = 0.0
		_art.texture = null
		return
	_art.texture = tex
	_art.modulate.a = 0.0
	_art_tw = create_tween()
	_art_tw.tween_property(_art, "modulate:a", ART_ALPHA, 0.5).set_trans(Tween.TRANS_SINE)


func _state_text(mod: Dictionary) -> String:
	var slug =  str(mod.get("slug", ""))
	if slug != "" and slug == _dl_slug:
		return "安装中"
	if not Workshop.have(mod):
		return ""
	return "可更新" if Workshop.outdated(mod) else "已安装"


func _refresh_states() -> void :
	for c in find_children("*", "WorkshopCard", true, false):
		var card =  c as WorkshopCard
		card.set_state(_state_text(_merged(str(card.mod.get("slug", "")), card.mod)))
	if _item.visible:
		_refresh_actions()


func _refresh_actions() -> void :
	var slug =  str(_mod.get("slug", ""))
	var have =  slug != "" and Workshop.have(_mod)
	var busy =  is_instance_valid(_dl)
	var mine =  busy and slug == _dl_slug
	var is_mod =  str(_mod.get("kind", "map")) in ["mod", "pack"]
	_item.show_progress(mine)
	if slug == "":
		_item.set_action("安装", "workshop.svg", true, false)
	elif mine:
		_item.set_action("安装中", "workshop.svg", true, false)
	elif not have:
		_item.set_action("安装", "workshop.svg", busy, false)
	elif Workshop.outdated(_mod):
		_item.set_action("更新", "workshop.svg", busy, true)
	elif is_mod:
		_item.set_action("已安装", "ws_installed.svg", true, true)
	else:
		_item.set_action("开始游戏", "play.png", false, true)


func _on_primary(mod: Dictionary) -> void :
	if mod.is_empty() or is_instance_valid(_dl):
		return
	var slug =  str(mod.get("slug", ""))
	if Workshop.have(mod) and not Workshop.outdated(mod):
		if not str(mod.get("kind", "map")) in ["mod", "pack"]:
			_play(slug)
		return
	var mine =  Workshop.local_mod(mod) if Workshop.installed(slug).is_empty() else null
	if mine != null:
		var d =  UIDialog.new("更新模组", 600.0)
		d.text(Lang.t("本地已有同 id 的模组「%s」（v%s），不是从创意工坊安装的。更新会用创意工坊的 v%s 覆盖它，是否继续？") % [
			ModContent.text(mine.manifest.get("name", mine.id)), mine.version, str(mod.get("modVersion", ""))], 
			18, UIStyle.TEXT, true)
		d.add_button("取消", func() -> void : d.dismiss())
		d.add_button("覆盖", func() -> void :
			d.dismiss()
			_install_paid(mod, true), true)
		add_child(d)
		return
	_install_paid(mod, false)


func _install_paid(mod: Dictionary, replace: bool) -> void :
	var slug =  str(mod.get("slug", ""))
	if str(mod.get("kind", "map")) in ["mod", "pack"] and Workshop.installed(slug).is_empty():
		Ads.gate_mod(self, WordFilter.other(str(mod.get("title", ""))), _install.bind(mod, replace))
		return
	_install(mod, replace)


func _install(mod: Dictionary, replace: bool) -> void :
	if mod.is_empty() or is_instance_valid(_dl):
		return
	var slug =  str(mod.get("slug", ""))
	var job =  mod.duplicate()
	_dl_slug = slug
	_set_status("", false)
	_item.set_status("", false)
	_item.reset_progress()
	var done =  func(r: Dictionary) -> void :
		_dl = null
		_dl_slug = ""
		if r.has("error"):
			_set_status(str(r.error), true)
			if str(_mod.get("slug", "")) == slug:
				_item.set_status(str(r.error), true)
		else:
			_set_status(Lang.t("已安装：%s") % WordFilter.other(str(r.name)), false)
			if str(_mod.get("slug", "")) == slug:
				_item.set_status(Lang.t("已安装：%s") % WordFilter.other(str(r.name)), false)
		_refresh_states()
		_refresh_actions()
	match str(job.get("kind", "map")):
		"mod":
			_dl = Workshop.install_mod(self, job, done, replace)
		"pack":
			_dl = Workshop.install_pack(self, job, done)
		_:
			_dl = Workshop.install(self, job, done)
	_refresh_states()
	_refresh_actions()


func _play(slug: String) -> void :
	MapCatalog.refresh()
	var e =  MapCatalog.find(Workshop.entry_id(slug))
	if e.is_empty():
		_set_status("未找到地图文件", true)
		return
	MapCatalog.choose(str(e.id))
	start.emit(e)


func _on_remove(mod: Dictionary) -> void :
	var slug =  str(mod.get("slug", ""))
	if slug == "" or not Workshop.have(mod):
		return
	var title =  WordFilter.other(str(mod.get("title", "")))
	var is_mod =  str(mod.get("kind", "map")) in ["mod", "pack"]
	var mine =  Workshop.local_mod(mod) if Workshop.installed(slug).is_empty() else null
	var d =  UIDialog.new("删除模组" if is_mod else "删除地图")
	d.text(Lang.t("确定要删除这个模组吗？删除后无法恢复。") if is_mod else Lang.t("确定要删除这张地图吗？删除后无法恢复。"), 
		18, UIStyle.TEXT, true)
	d.row("模组" if is_mod else "地图", title).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	d.add_button("删除", func() -> void :
		d.dismiss()
		if mine != null:
			Mods.delete(mine.id)
		else:
			Workshop.uninstall(slug)
		_set_status(Lang.t("已删除：%s") % title, false)
		_item.set_status(Lang.t("已删除：%s") % title, false)
		_refresh_states()
		_refresh_actions()
		if _tab == TAB_INSTALLED and not _item.visible:
			_reload(), true)
	d.add_button("取消", func() -> void : d.dismiss())
	add_child(d)


func _sync_account() -> void :
	var l =  _account.get_node_or_null("Text") as Label
	if l == null:
		return
	l.text = WorkshopSocial.user_name() if WorkshopSocial.signed_in() else "登录"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if WorkshopSocial.signed_in() else Node.AUTO_TRANSLATE_MODE_INHERIT
	_account.call("_fit_text")


func _on_account() -> void :
	if not WorkshopSocial.signed_in():
		_sign_in_dialog()
		return
	var d =  UIDialog.new("创意工坊账号", 600.0)
	d.row("已登录", WorkshopSocial.user_name()).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	d.add_button("退出登录", func() -> void :
		d.dismiss()
		WorkshopSocial.sign_out(self)
		_set_status("已退出登录", false))
	d.add_button("关闭", func() -> void : d.dismiss(), true)
	add_child(d)


func _sign_in_dialog() -> void :
	var d =  UIDialog.new("登录创意工坊", 660.0)
	d.text(Lang.t("在 mods.riftcrown.com 使用游戏账号登录，打开「我的」页面生成关联码，然后在下方输入。"), 17, UIStyle.TEXT)
	var code =  _field(0)
	code.placeholder_text = Lang.t("关联码")
	code.max_length = 12
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.add_theme_font_size_override("font_size", 24)
	code.custom_minimum_size = Vector2(0, 54)
	code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	d.content.add_child(code)
	var err =  UIStyle.label("", 16, ERROR_COLOR, 600)
	err.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.content.add_child(err)
	var busy =  [false]
	var go =  func() -> void :
		if busy[0] or code.text.strip_edges().length() < 8:
			err.text = Lang.t("关联码无效或已过期") if code.text.strip_edges() != "" else ""
			return
		busy[0] = true
		err.text = Lang.t("登录中")
		err.add_theme_color_override("font_color", DIM)
		WorkshopSocial.sign_in(self, code.text, func(r: Dictionary) -> void :
			busy[0] = false
			if not is_instance_valid(d):
				return
			if not bool(r.get("ok", false)):
				err.add_theme_color_override("font_color", ERROR_COLOR)
				err.text = WorkshopSocial.error_text(r)
				return
			d.dismiss()
			_set_status(Lang.t("已登录：%s") % WorkshopSocial.user_name(), false))
	code.text_submitted.connect( func(_t: String) -> void : go.call())
	d.add_button("取消", func() -> void : d.dismiss())
	d.add_button("注册账号", func() -> void : OS.shell_open(Workshop.site() + "/register?back=%2Fme"))
	d.add_button("打开网站", func() -> void : OS.shell_open(Workshop.site() + "/me"))
	d.add_button("登录", go, true)
	add_child(d)
	code.grab_focus.call_deferred()


func _set_status(text: String, error: bool) -> void :
	_status.text = Lang.t(text) if text != "" else ""
	_status.add_theme_color_override("font_color", ERROR_COLOR if error else OK_COLOR)


func _field(width: int) -> LineEdit:
	var e =  LineEdit.new()
	e.custom_minimum_size = Vector2(width, 46)
	e.add_theme_font_size_override("font_size", 18)
	e.add_theme_font_override("font", UIStyle.font(500))
	e.add_theme_color_override("font_placeholder_color", Color(DIM, 0.7))
	e.add_theme_color_override("font_color", Color.WHITE)
	e.add_theme_color_override("caret_color", Color.WHITE)
	e.add_theme_stylebox_override("normal", WorkshopComments.ink_box(Color(1, 1, 1, 0.22)))
	var focus =  WorkshopComments.ink_box(Color.WHITE)
	e.add_theme_stylebox_override("focus", focus)
	return e


static func _clear(n: Node) -> void :
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
