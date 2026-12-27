class_name ModGui
extends RefCounted

enum Side{HOST, CLIENT, MENU}
enum Sub{CREATE, SET, ADD, REMOVE, ANIM, DRAW, FOCUS, HUD, CURSOR, STYLE, ANIM_STOP}

const TREES_MAX =  48
const NODES_MAX =  1500
const DEPTH_MAX =  20
const DRAW_MAX =  4000
const TEXT_MAX =  4000
const NET_MAX =  60 * 1024
const DRAW_GAP_MS =  33
const LAYER_BASE =  91
const Z_RANGE =  Vector2i(-20, 12)
const ANCHORS =  {"top_left": Control.PRESET_TOP_LEFT, "top": Control.PRESET_CENTER_TOP, "top_right": Control.PRESET_TOP_RIGHT, 
	"left": Control.PRESET_CENTER_LEFT, "center": Control.PRESET_CENTER, "right": Control.PRESET_CENTER_RIGHT, 
	"bottom_left": Control.PRESET_BOTTOM_LEFT, "bottom": Control.PRESET_CENTER_BOTTOM, "bottom_right": Control.PRESET_BOTTOM_RIGHT, 
	"top_wide": Control.PRESET_TOP_WIDE, "bottom_wide": Control.PRESET_BOTTOM_WIDE, "left_wide": Control.PRESET_LEFT_WIDE, 
	"right_wide": Control.PRESET_RIGHT_WIDE, "hcenter_wide": Control.PRESET_HCENTER_WIDE, "vcenter_wide": Control.PRESET_VCENTER_WIDE, 
	"full": Control.PRESET_FULL_RECT}
const TYPES =  ["box", "panel", "rect", "vbox", "hbox", "grid", "flow", "center", "scroll", "label", "rich", "image", "button", 
	"input", "textarea", "slider", "check", "toggle", "dropdown", "progress", "canvas", "space"]
const CONTAINERS =  ["vbox", "hbox", "grid", "flow", "center", "scroll"]
const EASES =  {"in": Tween.EASE_IN, "out": Tween.EASE_OUT, "in_out": Tween.EASE_IN_OUT, "out_in": Tween.EASE_OUT_IN}
const TRANS =  {"linear": Tween.TRANS_LINEAR, "sine": Tween.TRANS_SINE, "quad": Tween.TRANS_QUAD, "cubic": Tween.TRANS_CUBIC, 
	"quart": Tween.TRANS_QUART, "quint": Tween.TRANS_QUINT, "expo": Tween.TRANS_EXPO, "circ": Tween.TRANS_CIRC, 
	"back": Tween.TRANS_BACK, "elastic": Tween.TRANS_ELASTIC, "bounce": Tween.TRANS_BOUNCE, "spring": Tween.TRANS_SPRING}
const CURSORS =  {"arrow": Control.CURSOR_ARROW, "hand": Control.CURSOR_POINTING_HAND, "text": Control.CURSOR_IBEAM, 
	"move": Control.CURSOR_MOVE, "cross": Control.CURSOR_CROSS, "wait": Control.CURSOR_WAIT, "drag": Control.CURSOR_DRAG, 
	"no": Control.CURSOR_FORBIDDEN, "resize_h": Control.CURSOR_HSIZE, "resize_v": Control.CURSOR_VSIZE}
const HUD_PARTS =  ["crosshair", "ammo", "hint", "stamina", "slots", "keys", "prompts", "chat", "net", "match", "hurt", "death", 
	"labels", "message", "killfeed"]
const BB_BLOCK =  ["img", "url", "font", "hint", "table", "cell", "dropcap", "lang", "fgcolor", "bgcolor"]

static var trees =  {}
static var models =  {}
static var hud_models =  {}
static var style_models =  {}
static var styles =  {}
static var _styler: Styler
static var cursor_models =  {}
static var hidden =  {}
static var hidden_by =  {}
static var cursor_by =  {}
static var menu_layer: CanvasLayer
static var _layers =  {}
static var _mask: Mask
static var _batch =  {}
static var _draws =  {}
static var _bb_re: RegEx
static var _pending =  {}


class GuiTree extends RefCounted:
	var tkey =  ""
	var mod_id =  ""
	var key =  ""
	var side =  0
	var base: Control
	var root: Control
	var ids =  {}
	var count =  0
	var modal =  false
	var esc_ask =  false
	var cursor =  false
	var esc =  false
	var surface: Node


static func tkey_of(side: int, mod_id: String, key: String) -> String:
	return "%d:%s/%s" % [side, mod_id, key]


static func find(side: int, mod_id: String, key: String) -> GuiTree:
	var t: GuiTree = trees.get(tkey_of(side, mod_id, key))
	if t != null and not is_instance_valid(t.base):
		trees.erase(t.tkey)
		return null
	return t


static func reset_world() -> void :
	for k: String in trees.keys():
		var t: GuiTree = trees[k]
		if t.side != Side.MENU:
			_drop(t)
	for k: Variant in _layers.keys():
		if is_instance_valid(_layers[k]):
			(_layers[k] as Node).queue_free()
	_layers.clear()
	models.clear()
	hud_models.clear()
	style_models.clear()
	styles.clear()
	if _styler != null and is_instance_valid(_styler):
		_styler.restore()
		_styler.queue_free()
	_styler = null
	cursor_models.clear()
	hidden_by.clear()
	cursor_by.clear()
	_batch.clear()
	_draws.clear()
	_pending.clear()
	_hud_changed()
	if _mask != null and is_instance_valid(_mask):
		_mask.restore()
		_mask.queue_free()
	_mask = null


static func reset_menu() -> void :
	for k: String in trees.keys():
		var t: GuiTree = trees[k]
		if t.side == Side.MENU:
			_drop(t)


static func clear_mod(mod_id: String, side: int) -> void :
	for k: String in trees.keys():
		var t: GuiTree = trees[k]
		if t.mod_id == mod_id and t.side == side:
			_drop(t)
	if side != Side.MENU:
		hidden_by.erase("%d:%s" % [side, mod_id])
		cursor_by.erase("%d:%s" % [side, mod_id])
		_hud_changed()
		_cursor_changed()


static func _drop(t: GuiTree) -> void :
	trees.erase(t.tkey)
	if t.surface != null and is_instance_valid(t.surface):
		t.surface.queue_free()
	if is_instance_valid(t.base):
		t.base.queue_free()
	if t.modal or t.cursor:
		_cursor_changed()


static func _layer(side: int, z: int) -> Node:
	if side == Side.MENU:
		return menu_layer if menu_layer != null and is_instance_valid(menu_layer) else null
	if not ModScripts.live():
		return null
	z = clampi(z, Z_RANGE.x, Z_RANGE.y)
	var l: Variant = _layers.get(z)
	if l != null and is_instance_valid(l):
		return l
	var cl =  CanvasLayer.new()
	cl.name = "ModGui%d" % (z + 100)
	cl.layer = LAYER_BASE + z
	ModScripts.world.add_child(cl)
	_layers[z] = cl
	return cl


static func count_mod(side: int, mod_id: String) -> int:
	var n =  0
	for k: String in trees:
		var t: GuiTree = trees[k]
		if t.side == side and t.mod_id == mod_id:
			n += 1
	return n


static func create(side: int, mod_id: String, key: String, spec: Dictionary) -> String:
	var old =  find(side, mod_id, key)
	_pending.erase(tkey_of(side, mod_id, key))
	if old != null:
		_drop(old)
	elif count_mod(side, mod_id) >= TREES_MAX:
		return Lang.t("界面数量超过上限（每个模组 %d 个）") % TREES_MAX
	var world_spec: Variant = spec.get("world")
	var parent: Node = null
	var surface: Node = null
	if world_spec is Dictionary and side != Side.MENU:
		surface = ModSurface.make(mod_id, key, world_spec, spec)
		if surface == null:
			if Net.is_client() and (world_spec as Dictionary).has("net"):
				_pending[tkey_of(side, mod_id, key)] = [side, mod_id, key, spec, 0.0, 0.0]
				return ""
			return Lang.t("世界界面挂载的物体不存在")
		parent = (surface as ModSurface).viewport
	else:
		parent = _layer(side, int(_n(spec.get("z"), 0.0)))
	if parent == null:
		return ""
	var t =  GuiTree.new()
	t.tkey = tkey_of(side, mod_id, key)
	t.mod_id = mod_id
	t.key = key
	t.side = side
	t.surface = surface
	var base =  Control.new()
	base.name = ("ModGui_%s_%s" % [mod_id, key]).validate_node_name()
	base.theme = UIStyle.theme()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.base = base
	t.modal = truthy(spec.get("modal", false)) and surface == null
	t.cursor = truthy(spec.get("cursor", false)) and surface == null
	t.esc = truthy(spec.get("esc", t.modal))
	t.esc_ask = str(spec.get("esc", "")) == "ask"
	if t.modal:
		base.mouse_filter = Control.MOUSE_FILTER_STOP
		var dim: Variant = ModFX.color(spec.get("backdrop"))
		if dim != null:
			var back =  ColorRect.new()
			back.color = dim
			back.mouse_filter = Control.MOUSE_FILTER_IGNORE
			back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			base.add_child(back)
	parent.add_child(base)
	if surface != null:
		(surface as ModSurface).tree = t
	trees[t.tkey] = t
	t.root = _build(t, spec, base, 0)
	if t.modal or t.cursor:
		_cursor_changed()
	return ""


static func _inner(c: Node) -> Node:
	return c.get_meta("inner") if c.has_meta("inner") else c


static func _kids(v: Variant) -> Array:
	if v is Array:
		return v
	if v is Dictionary:
		var d: Dictionary = v
		var keys =  d.keys().filter( func(k: Variant) -> bool: return k is int)
		keys.sort()
		var out =  []
		for k: Variant in keys:
			out.append(d[k])
		return out
	return []


static func _build(t: GuiTree, spec: Dictionary, parent: Node, depth: int, index =  -1) -> Control:
	if depth > DEPTH_MAX or t.count >= NODES_MAX:
		return null
	var type =  str(spec.get("type", "box"))
	if not type in TYPES:
		type = "box"
	var c =  _new(type, spec)
	t.count += 1
	c.set_meta("t", type)
	c.set_meta("tree", t.tkey)
	var host =  _inner(parent)
	host.add_child(c)
	if index >= 0 and index < host.get_child_count():
		host.move_child(c, index)
	var id =  str(spec.get("id", ""))
	if id != "":
		if t.ids.has(id) and is_instance_valid(t.ids[id]):
			_unindex(t, t.ids[id])
		t.ids[id] = c
		c.set_meta("id", id)
	var p =  {}
	for k: Variant in spec:
		if k is String and k != "children":
			p[k] = spec[k]
	c.set_meta("p", p)
	_wire(t, c, type, p)
	_apply(t, c, type, p, p)
	for kid: Variant in _kids(spec.get("children")):
		if kid is Dictionary:
			_build(t, kid, c, depth + 1)
	_place(c, p)
	c.resized.connect(_pivot.bind(c))
	return c


static func _unindex(t: GuiTree, c: Node) -> void :
	if c.has_meta("id") and t.ids.get(str(c.get_meta("id"))) == c:
		t.ids.erase(str(c.get_meta("id")))
	for k in c.get_children():
		_unindex(t, k)
		if k.has_meta("t"):
			t.count -= 1


static func _new(type: String, spec: Dictionary) -> Control:
	var c: Control
	match type:
		"box", "panel", "rect":
			c = Panel.new()
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		"vbox", "hbox", "grid", "flow", "center", "scroll":
			var outer =  PanelContainer.new()
			outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			outer.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			var inner: Container
			match type:
				"vbox":
					inner = VBoxContainer.new()
				"hbox":
					inner = HBoxContainer.new()
				"grid":
					inner = GridContainer.new()
				"flow":
					inner = HFlowContainer.new()
				"center":
					inner = CenterContainer.new()
				"scroll":
					var sc =  ScrollContainer.new()
					sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
					outer.add_child(sc)
					outer.set_meta("scroll", sc)
					inner = VBoxContainer.new()
					inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					sc.add_child(inner)
			inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if inner.get_parent() == null:
				outer.add_child(inner)
			outer.set_meta("inner", inner)
			c = outer
		"label":
			var l =  Label.new()
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c = l
		"rich":
			var r =  RichTextLabel.new()
			r.bbcode_enabled = true
			r.fit_content = true
			r.scroll_active = false
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c = r
		"image":
			var i =  TextureRect.new()
			i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			i.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c = i
		"button":
			c = Button.new()
		"input":
			c = LineEdit.new()
		"textarea":
			var te =  TextEdit.new()
			te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
			c = te
		"slider":
			c = VSlider.new() if truthy(spec.get("vertical", false)) else HSlider.new()
		"check":
			c = CheckBox.new()
		"toggle":
			c = CheckButton.new()
		"dropdown":
			c = OptionButton.new()
		"progress":
			var b =  Bar.new()
			b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c = b
		"canvas":
			var cv =  Canvas.new()
			cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c = cv
		_:
			c = Control.new()
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _n(v: Variant, fallback: float) -> float:
	return float(v) if v is float or v is int else fallback


static func _v2(v: Variant, fallback: Vector2) -> Vector2:
	if v is float or v is int:
		return Vector2(float(v), float(v))
	if v is Array and (v as Array).size() >= 2:
		return Vector2(_n(v[0], fallback.x), _n(v[1], fallback.y))
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("x") or d.has("y"):
			return Vector2(_n(d.get("x"), fallback.x), _n(d.get("y"), fallback.y))
		if d.has(1):
			return Vector2(_n(d.get(1), fallback.x), _n(d.get(2), fallback.y))
	return fallback


static func _sides(v: Variant) -> Vector4:
	if v is float or v is int:
		return Vector4(float(v), float(v), float(v), float(v))
	var a =  _kids(v) if v is Dictionary and (v as Dictionary).has(1) else (v as Array if v is Array else [])
	if v is Dictionary and not (v as Dictionary).has(1):
		var d: Dictionary = v
		return Vector4(_n(d.get("l", d.get("left")), 0.0), _n(d.get("t", d.get("top")), 0.0), _n(d.get("r", d.get("right")), 0.0), 
			_n(d.get("b", d.get("bottom")), 0.0))
	if a.size() == 2:
		return Vector4(_n(a[1], 0.0), _n(a[0], 0.0), _n(a[1], 0.0), _n(a[0], 0.0))
	if a.size() >= 4:
		return Vector4(_n(a[0], 0.0), _n(a[1], 0.0), _n(a[2], 0.0), _n(a[3], 0.0))
	return Vector4.ZERO


static func _col(v: Variant, fallback: Color) -> Color:
	var c: Variant = ModFX.color(v)
	return c if c != null else fallback


static func style(mod_id: String, v: Variant) -> StyleBox:
	if v == null or (v is bool and not bool(v)):
		return StyleBoxEmpty.new()
	if v is String:
		v = {"bg": v}
	if not v is Dictionary:
		return StyleBoxEmpty.new()
	var d: Dictionary = v
	var pad =  _sides(d.get("padding", 0))
	if d.has("image"):
		var tex =  texture(mod_id, str(d.image))
		if tex != null:
			var st =  StyleBoxTexture.new()
			st.texture = tex
			var sl =  _sides(d.get("slice", 0))
			st.texture_margin_left = sl.x
			st.texture_margin_top = sl.y
			st.texture_margin_right = sl.z
			st.texture_margin_bottom = sl.w
			st.modulate_color = _col(d.get("tint"), Color.WHITE)
			if truthy(d.get("tile", false)):
				st.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
				st.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			_pad(st, pad)
			return st
	var s =  StyleBoxFlat.new()
	s.bg_color = _col(d.get("bg"), Color(0, 0, 0, 0))
	s.draw_center = d.has("bg")
	var r: Variant = d.get("radius", 0)
	var rs =  _sides(r)
	s.corner_radius_top_left = int(rs.x)
	s.corner_radius_top_right = int(rs.y)
	s.corner_radius_bottom_right = int(rs.z)
	s.corner_radius_bottom_left = int(rs.w)
	s.corner_detail = 8
	var b =  _sides(d.get("border", 0))
	s.border_width_left = int(b.x)
	s.border_width_top = int(b.y)
	s.border_width_right = int(b.z)
	s.border_width_bottom = int(b.w)
	s.border_color = _col(d.get("border_color"), Color(1, 1, 1, 0.3))
	s.border_blend = truthy(d.get("border_blend", false))
	s.shadow_size = int(clampf(_n(d.get("shadow"), 0.0), 0.0, 64.0))
	s.shadow_color = _col(d.get("shadow_color"), Color(0, 0, 0, 0.45))
	s.shadow_offset = _v2(d.get("shadow_offset"), Vector2.ZERO)
	s.skew = _v2(d.get("skew"), Vector2.ZERO).clampf(-2.0, 2.0)
	s.anti_aliasing = truthy(d.get("aa", true))
	var ex =  _sides(d.get("grow", 0))
	s.expand_margin_left = ex.x
	s.expand_margin_top = ex.y
	s.expand_margin_right = ex.z
	s.expand_margin_bottom = ex.w
	_pad(s, pad)
	return s


static func _pad(s: StyleBox, pad: Vector4) -> void :
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w


static func texture(mod_id: String, rel: String) -> Texture2D:
	if rel == "":
		return null
	if rel.begins_with("@weapon:"):
		return ModWeapons.icon(rel.substr(8))
	if rel.begins_with("@weapon_white:"):
		return ModWeapons.icon(rel.substr(14), true)
	if rel.begins_with("@spawn:"):
		return SpawnCatalog.icon(rel.substr(7))
	if rel in ["@dot", "@hard", "@ring", "@star", "@smoke", "@square"]:
		return ModFX.builtin_texture(rel)
	if rel.begins_with("@"):
		return null
	return ModUI._texture(mod_id, rel)


static func font_of(mod_id: String, v: Variant, weight: int) -> Font:
	var face =  str(v) if v != null else "ui"
	match face:
		"ui", "":
			return UIStyle.font(weight)
		"bold":
			return UIStyle.font(700)
		"display":
			return UIStyle.display()
		"mono":
			return ModUI._mono()
	var p =  Mods.find(mod_id)
	if p != null:
		var f =  p.path(face)
		if f != "" and FileAccess.file_exists(f):
			var ft =  ModAssets.font(f)
			if ft != null:
				return ft
	return UIStyle.font(weight)


static func _mod_of(c: Node) -> String:
	var t: GuiTree = trees.get(str(c.get_meta("tree", "")))
	return t.mod_id if t != null else ""


static func _apply(t: GuiTree, c: Control, type: String, p: Dictionary, all: Dictionary) -> void :
	var mod_id =  t.mod_id
	for key: String in p:
		var v: Variant = p[key]
		match key:
			"visible":
				c.visible = truthy(v)
			"z":
				c.z_index = clampi(int(_n(v, 0.0)), -100, 100)
			"clip":
				c.clip_contents = truthy(v)
			"tip":
				c.tooltip_text = str(v).left(400)
			"mouse":
				c.mouse_filter = {"stop": Control.MOUSE_FILTER_STOP, "pass": Control.MOUSE_FILTER_PASS}.get(str(v), Control.MOUSE_FILTER_IGNORE)
			"cursor":
				c.mouse_default_cursor_shape = CURSORS.get(str(v), Control.CURSOR_ARROW)
			"rot":
				c.rotation_degrees = _n(v, 0.0)
			"scale":
				c.scale = _v2(v, Vector2.ONE)
			"disabled":
				if c is BaseButton:
					(c as BaseButton).disabled = truthy(v)
				elif c is LineEdit:
					(c as LineEdit).editable = not truthy(v)
				elif c is TextEdit:
					(c as TextEdit).editable = not truthy(v)
				elif c is Range:
					(c as Range).editable = not truthy(v)
	if p.has("tint") or p.has("alpha"):
		var m =  _col(all.get("tint"), Color.WHITE)
		m.a *= clampf(_n(all.get("alpha"), 1.0), 0.0, 1.0)
		c.modulate = m
	match type:
		"box", "panel", "rect":
			if p.has("style") or p.has("fill") or p.has("radius") or not c.has_meta("styled"):
				c.set_meta("styled", true)
				var st: Variant = all.get("style")
				if st == null and type == "panel":
					c.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.PANEL_FILL, UIStyle.PANEL_EDGE))
				else:
					if st == null and type == "rect":
						st = {"bg": all.get("fill", all.get("color", "#ffffff")), "radius": all.get("radius", 0)}
					c.add_theme_stylebox_override("panel", style(mod_id, st))
		"vbox", "hbox", "grid", "flow", "center", "scroll":
			var inner: Control = c.get_meta("inner")
			if p.has("style"):
				c.add_theme_stylebox_override("panel", style(mod_id, p.style))
			if p.has("gap"):
				var g =  int(_n(p.gap, 4.0))
				inner.add_theme_constant_override("separation", g)
				inner.add_theme_constant_override("h_separation", g)
				inner.add_theme_constant_override("v_separation", g)
			if p.has("hgap"):
				inner.add_theme_constant_override("h_separation", int(_n(p.hgap, 4.0)))
			if p.has("vgap"):
				inner.add_theme_constant_override("v_separation", int(_n(p.vgap, 4.0)))
			if p.has("columns") and inner is GridContainer:
				(inner as GridContainer).columns = clampi(int(_n(p.columns, 1.0)), 1, 64)
			if p.has("align"):
				var al =  {"start": 0, "center": 1, "end": 2}.get(str(p.align), 0) as int
				if inner is BoxContainer:
					(inner as BoxContainer).alignment = al as BoxContainer.AlignmentMode
				elif inner is FlowContainer:
					(inner as FlowContainer).alignment = al as FlowContainer.AlignmentMode
			if c.has_meta("scroll"):
				var sc: ScrollContainer = c.get_meta("scroll")
				if p.has("horizontal"):
					sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if truthy(p.horizontal) else ScrollContainer.SCROLL_MODE_DISABLED
				if p.has("vertical"):
					sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if truthy(p.vertical) else ScrollContainer.SCROLL_MODE_DISABLED
				if p.has("follow"):
					sc.follow_focus = truthy(p.follow)
					if truthy(p.follow):
						var bar =  sc.get_v_scroll_bar()
						if not bar.changed.is_connected(_stick.bind(sc)):
							bar.changed.connect(_stick.bind(sc))
				if p.has("scroll"):
					( func() -> void : sc.scroll_vertical = int(_n(p.scroll, 0.0))).call_deferred()
		"label":
			var l =  c as Label
			if p.has("text"):
				l.text = str(v_text(p.text))
			_text_look(mod_id, l, p, all)
			if p.has("align"):
				l.horizontal_alignment = _halign(str(p.align))
			if p.has("valign"):
				l.vertical_alignment = _valign(str(p.valign))
			if p.has("wrap"):
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if truthy(p.wrap) else TextServer.AUTOWRAP_OFF
			if p.has("upper"):
				l.uppercase = truthy(p.upper)
			if p.has("lines"):
				l.max_lines_visible = int(_n(p.lines, -1.0))
			if p.has("spacing"):
				l.add_theme_constant_override("line_spacing", int(_n(p.spacing, 3.0)))
			if p.has("ellipsis"):
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if truthy(p.ellipsis) else TextServer.OVERRUN_NO_TRIMMING
		"rich":
			var r =  c as RichTextLabel
			if p.has("text"):
				r.text = safe_bbcode(str(v_text(p.text)))
			if p.has("size"):
				var fs =  int(clampf(_n(p.size, 18.0), 6.0, 200.0))
				for nm in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
					r.add_theme_font_size_override(nm, fs)
			if p.has("font") or p.has("weight"):
				r.add_theme_font_override("normal_font", font_of(mod_id, all.get("font"), int(_n(all.get("weight"), 500.0))))
				r.add_theme_font_override("bold_font", font_of(mod_id, all.get("font"), 700) if str(all.get("font", "ui")) in ["ui", "bold"] else font_of(mod_id, all.get("font"), 700))
			if p.has("color"):
				r.add_theme_color_override("default_color", _col(p.color, Color.WHITE))
			if p.has("outline"):
				r.add_theme_color_override("font_outline_color", _col(p.outline, Color(0, 0, 0, 0.8)))
				r.add_theme_constant_override("outline_size", int(_n(all.get("outline_size"), 4.0)))
			if p.has("shadow"):
				r.add_theme_color_override("font_shadow_color", _col(p.shadow, Color(0, 0, 0, 0.6)))
			if p.has("align"):
				r.horizontal_alignment = _halign(str(p.align))
			if p.has("scroll"):
				r.scroll_active = truthy(p.scroll)
				r.fit_content = not truthy(p.scroll)
				r.scroll_following = truthy(p.scroll)
		"image":
			var ir =  c as TextureRect
			if p.has("image") or p.has("region") or p.has("frames") or p.has("frame") or p.has("cut"):
				var tex =  texture(mod_id, ModAssets.with_cut(str(all.get("image", "")), all.get("cut"), all.get("tol")))
				if tex != null and (all.has("region") or all.has("frames")):
					var at =  AtlasTexture.new()
					at.atlas = tex
					if all.has("frames"):
						var fr =  _v2(all.frames, Vector2.ONE).clamp(Vector2.ONE, Vector2(64, 64))
						var cell =  Vector2(tex.get_size()) / fr
						var f =  int(_n(all.get("frame"), 0.0)) % int(fr.x * fr.y)
						at.region = Rect2(Vector2(f % int(fr.x), f / int(fr.x)) * cell, cell)
					else:
						var rg =  _sides(all.region)
						at.region = Rect2(rg.x, rg.y, rg.z, rg.w)
					tex = at
				ir.texture = tex
			if p.has("fit"):
				var fit =  str(p.fit)
				ir.stretch_mode = {"stretch": TextureRect.STRETCH_SCALE, "tile": TextureRect.STRETCH_TILE, "center": TextureRect.STRETCH_KEEP_CENTERED, 
					"cover": TextureRect.STRETCH_KEEP_ASPECT_COVERED, "contain": TextureRect.STRETCH_KEEP_ASPECT_CENTERED, 
					"keep": TextureRect.STRETCH_KEEP}.get(fit, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
				ir.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if fit == "tile" else CanvasItem.TEXTURE_REPEAT_PARENT_NODE
			if p.has("flip_h"):
				ir.flip_h = truthy(p.flip_h)
			if p.has("flip_v"):
				ir.flip_v = truthy(p.flip_v)
			if p.has("filter"):
				ir.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if str(p.filter) == "nearest" else CanvasItem.TEXTURE_FILTER_LINEAR
			if p.has("color"):
				ir.self_modulate = _col(p.color, Color.WHITE)
		"button", "check", "toggle", "dropdown":
			var bt =  c as Button
			if p.has("text"):
				bt.text = str(v_text(p.text)).left(TEXT_MAX)
			_text_look(mod_id, bt, p, all)
			if p.has("icon"):
				bt.icon = texture(mod_id, str(p.icon))
				bt.expand_icon = truthy(all.get("icon_fit", false))
			if p.has("align"):
				bt.alignment = _halign(str(p.align))
			if p.has("toggle") and type == "button":
				bt.toggle_mode = truthy(p.toggle)
			if p.has("value") and type != "dropdown":
				bt.set_pressed_no_signal(truthy(p.value))
			if p.has("flat"):
				bt.flat = truthy(p.flat)
			if p.has("hover_color"):
				bt.add_theme_color_override("font_hover_color", _col(p.hover_color, Color.WHITE))
				bt.add_theme_color_override("font_hover_pressed_color", _col(p.hover_color, Color.WHITE))
			if p.has("pressed_color"):
				bt.add_theme_color_override("font_pressed_color", _col(p.pressed_color, Color.WHITE))
			_button_styles(mod_id, bt, p, all)
			if type == "dropdown":
				var o =  c as OptionButton
				if p.has("items"):
					o.clear()
					for x: Variant in _kids(p.items):
						o.add_item(str(x).left(120))
				if p.has("items") or p.has("value"):
					o.selected = clampi(int(_n(all.get("value"), 1.0)) - 1, 0, maxi(0, o.item_count - 1)) if o.item_count > 0 else -1
		"input", "textarea":
			if p.has("value"):
				if c is LineEdit:
					(c as LineEdit).text = str(p.value).left(TEXT_MAX)
				else:
					(c as TextEdit).text = str(p.value).left(TEXT_MAX * 4)
			if p.has("placeholder") or p.has("text"):
				var ph =  str(all.get("placeholder", all.get("text", "")))
				c.set("placeholder_text", ph.left(200))
			if c is LineEdit:
				var le =  c as LineEdit
				le.max_length = clampi(int(_n(all.get("max"), float(TEXT_MAX))), 1, TEXT_MAX)
				if p.has("secret"):
					le.secret = truthy(p.secret)
				if p.has("align"):
					le.alignment = _halign(str(p.align))
			if p.has("size"):
				c.add_theme_font_size_override("font_size", int(clampf(_n(p.size, 18.0), 6.0, 120.0)))
			if p.has("font") or p.has("weight"):
				c.add_theme_font_override("font", font_of(mod_id, all.get("font"), int(_n(all.get("weight"), 500.0))))
			if p.has("color"):
				c.add_theme_color_override("font_color", _col(p.color, Color.WHITE))
			if p.has("style"):
				c.add_theme_stylebox_override("normal", style(mod_id, p.style))
				c.add_theme_stylebox_override("read_only", style(mod_id, p.style))
			if p.has("focus"):
				c.add_theme_stylebox_override("focus", style(mod_id, p.focus))
		"slider":
			var s =  c as Range
			if p.has("min") or p.has("max") or p.has("step"):
				s.min_value = _n(all.get("min"), 0.0)
				s.max_value = maxf(s.min_value + 0.0001, _n(all.get("max"), 1.0))
				s.step = maxf(0.0, _n(all.get("step"), 0.0))
			if p.has("value"):
				s.set_value_no_signal(_n(p.value, s.min_value))
			if p.has("track"):
				c.add_theme_stylebox_override("slider", style(mod_id, p.track))
			if p.has("fill"):
				c.add_theme_stylebox_override("grabber_area", style(mod_id, p.fill))
				c.add_theme_stylebox_override("grabber_area_highlight", style(mod_id, p.fill))
			if p.has("grabber"):
				var gt =  texture(mod_id, str(p.grabber))
				c.add_theme_icon_override("grabber", gt)
				c.add_theme_icon_override("grabber_highlight", gt)
		"progress":
			(c as Bar).setup(p, all)
		"canvas":
			if p.has("draw"):
				(c as Canvas).set_cmds(mod_id, p.draw)
			if p.has("aim"):
				(c as Canvas).follow_aim(truthy(p.aim))
			if p.get("pin") is Array:
				(c as Canvas).follow_point(p.pin)


static func v_text(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		return d.get("en", d.get("zh", "")) if Lang.is_en() else d.get("zh", d.get("en", ""))
	return v if v != null else ""


static func _text_look(mod_id: String, c: Control, p: Dictionary, all: Dictionary) -> void :
	if p.has("size"):
		c.add_theme_font_size_override("font_size", int(clampf(_n(p.size, 18.0), 6.0, 200.0)))
	if p.has("font") or p.has("weight"):
		c.add_theme_font_override("font", font_of(mod_id, all.get("font"), int(_n(all.get("weight"), 500.0))))
	if p.has("color"):
		var col =  _col(p.color, Color.WHITE)
		c.add_theme_color_override("font_color", col)
		if c is Button:
			for nm in ["font_hover_color", "font_focus_color", "font_hover_pressed_color", "font_pressed_color"]:
				if not all.has("hover_color") or nm == "font_focus_color":
					c.add_theme_color_override(nm, col)
	if p.has("outline") or p.has("outline_size"):
		c.add_theme_color_override("font_outline_color", _col(all.get("outline"), Color(0, 0, 0, 0.8)))
		c.add_theme_constant_override("outline_size", int(clampf(_n(all.get("outline_size"), 4.0), 0.0, 32.0)))
	if p.has("shadow"):
		c.add_theme_color_override("font_shadow_color", _col(p.shadow, Color(0, 0, 0, 0.6)))
		var so =  _v2(all.get("shadow_offset"), Vector2(1, 2))
		c.add_theme_constant_override("shadow_offset_x", int(so.x))
		c.add_theme_constant_override("shadow_offset_y", int(so.y))


static func _button_styles(mod_id: String, bt: Button, p: Dictionary, all: Dictionary) -> void :
	if not (p.has("style") or p.has("hover") or p.has("pressed") or p.has("disabled_style") or p.has("focus")):
		return
	var base_v: Variant = all.get("style")
	if base_v == null:
		return
	var normal =  style(mod_id, base_v)
	bt.add_theme_stylebox_override("normal", normal)
	var hv: Variant = all.get("hover")
	if hv == null and base_v is Dictionary:
		hv = (base_v as Dictionary).duplicate()
		hv.bg = _col((base_v as Dictionary).get("bg"), Color(0, 0, 0, 0)).lightened(0.12)
	var hover =  style(mod_id, hv)
	bt.add_theme_stylebox_override("hover", hover)
	var pv: Variant = all.get("pressed")
	if pv == null and base_v is Dictionary:
		pv = (base_v as Dictionary).duplicate()
		pv.bg = _col((base_v as Dictionary).get("bg"), Color(0, 0, 0, 0)).darkened(0.15)
	bt.add_theme_stylebox_override("pressed", style(mod_id, pv))
	bt.add_theme_stylebox_override("hover_pressed", style(mod_id, pv))
	var dv: Variant = all.get("disabled_style")
	bt.add_theme_stylebox_override("disabled", style(mod_id, dv) if dv != null else normal)
	bt.add_theme_stylebox_override("focus", style(mod_id, all.get("focus")) if all.has("focus") else StyleBoxEmpty.new())


static func safe_bbcode(text: String) -> String:
	if _bb_re == null:
		_bb_re = RegEx.create_from_string("\\[(/?)(" + "|".join(BB_BLOCK) + ")\\b")
	return _bb_re.sub(text.left(TEXT_MAX * 2), "[lb]$1$2", true)


static func _halign(s: String) -> HorizontalAlignment:
	return {"left": HORIZONTAL_ALIGNMENT_LEFT, "center": HORIZONTAL_ALIGNMENT_CENTER, "right": HORIZONTAL_ALIGNMENT_RIGHT, 
		"fill": HORIZONTAL_ALIGNMENT_FILL}.get(s, HORIZONTAL_ALIGNMENT_LEFT)


static func _valign(s: String) -> VerticalAlignment:
	return {"top": VERTICAL_ALIGNMENT_TOP, "center": VERTICAL_ALIGNMENT_CENTER, "bottom": VERTICAL_ALIGNMENT_BOTTOM}.get(s, VERTICAL_ALIGNMENT_TOP)


static func _stick(sc: ScrollContainer) -> void :
	if is_instance_valid(sc):
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


static func _flag(s: String) -> int:
	return {"start": Control.SIZE_SHRINK_BEGIN, "center": Control.SIZE_SHRINK_CENTER, "end": Control.SIZE_SHRINK_END}.get(s, Control.SIZE_FILL)


static func _place(c: Control, p: Dictionary) -> void :
	var parent =  c.get_parent()
	var x =  _n(p.get("x"), 0.0)
	var y =  _n(p.get("y"), 0.0)
	var w =  _n(p.get("w"), 0.0)
	var h =  _n(p.get("h"), 0.0)
	if parent is Container:
		c.custom_minimum_size = Vector2(maxf(w, _n(p.get("min_w"), 0.0)), maxf(h, _n(p.get("min_h"), 0.0)))
		var grow =  _n(p.get("grow"), 0.0)
		var cross =  _flag(str(p.get("place", "fill")))
		var main =  Control.SIZE_EXPAND_FILL if grow > 0.0 else Control.SIZE_FILL
		if parent is VBoxContainer or parent is VFlowContainer:
			c.size_flags_vertical = main
			c.size_flags_horizontal = cross
		elif parent is HBoxContainer or parent is HFlowContainer:
			c.size_flags_horizontal = main
			c.size_flags_vertical = cross
		elif parent is CenterContainer:
			pass
		else:
			c.size_flags_horizontal = main if grow > 0.0 else cross
			c.size_flags_vertical = main if grow > 0.0 else cross
		c.size_flags_stretch_ratio = maxf(grow, 0.01) if grow > 0.0 else 1.0
	else:
		var anchor =  str(p.get("anchor", "top_left"))
		var preset: int = ANCHORS.get(anchor, Control.PRESET_TOP_LEFT)
		c.custom_minimum_size = Vector2(_n(p.get("min_w"), 0.0), _n(p.get("min_h"), 0.0))
		c.size = Vector2(w, h)
		c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_KEEP_SIZE)
		if anchor == "full" or anchor.ends_with("_wide"):
			var m =  _sides(p.get("margin", 0))
			if c.anchor_left == 0.0 and c.anchor_right == 1.0:
				c.offset_left = m.x
				c.offset_right = - m.z
			if c.anchor_top == 0.0 and c.anchor_bottom == 1.0:
				c.offset_top = m.y
				c.offset_bottom = - m.w
		c.offset_left += x
		c.offset_right += x
		c.offset_top += y
		c.offset_bottom += y
	_pivot(c)


static func _pivot(c: Control) -> void :
	if not is_instance_valid(c):
		return
	var p: Dictionary = c.get_meta("p", {})
	var pv: Variant = p.get("pivot", "center")
	var r =  Vector2(0.5, 0.5)
	if pv is String:
		var name =  str(pv)
		r.x = 0.0 if name.ends_with("left") else (1.0 if name.ends_with("right") else 0.5)
		r.y = 0.0 if name.begins_with("top") else (1.0 if name.begins_with("bottom") else 0.5)
	else:
		r = _v2(pv, r)
	c.pivot_offset = c.size * r


static func _wire(t: GuiTree, c: Control, type: String, p: Dictionary) -> void :
	var tk =  t.tkey
	match type:
		"button":
			var b =  c as Button
			b.pressed.connect( func() -> void :
				if b.toggle_mode:
					_emit(tk, c, "toggle", b.button_pressed)
				else:
					_emit(tk, c, "click", true))
		"check", "toggle":
			(c as BaseButton).toggled.connect( func(on: bool) -> void : _emit(tk, c, "change", on))
		"dropdown":
			(c as OptionButton).item_selected.connect( func(i: int) -> void : _emit(tk, c, "change", i + 1))
		"input":
			var le =  c as LineEdit
			le.text_submitted.connect( func(s: String) -> void : _emit(tk, c, "submit", s))
			le.focus_exited.connect( func() -> void : _emit(tk, c, "change", le.text))
			le.text_changed.connect( func(s: String) -> void :
				if truthy((c.get_meta("p", {}) as Dictionary).get("live")):
					_emit(tk, c, "input", s))
		"textarea":
			var te =  c as TextEdit
			te.focus_exited.connect( func() -> void : _emit(tk, c, "change", te.text))
			te.text_changed.connect( func() -> void :
				if truthy((c.get_meta("p", {}) as Dictionary).get("live")):
					_emit(tk, c, "input", te.text))
		"slider":
			var s =  c as Slider
			s.value_changed.connect( func(v: float) -> void :
				if not s.has_meta("drag") or truthy((c.get_meta("p", {}) as Dictionary).get("live")):
					_emit(tk, c, "change", v))
			s.drag_started.connect( func() -> void : s.set_meta("drag", true))
			s.drag_ended.connect( func(_changed: bool) -> void :
				s.remove_meta("drag")
				_emit(tk, c, "change", s.value))
	var wants_click =  truthy(p.get("click"))
	var wants_hover =  truthy(p.get("hover")) and not (p.get("hover") is Dictionary)
	var wants_drag =  truthy(p.get("drag"))
	var wants_wheel =  truthy(p.get("wheel"))
	if wants_hover:
		if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
		c.mouse_entered.connect( func() -> void : _emit(tk, c, "hover", true))
		c.mouse_exited.connect( func() -> void : _emit(tk, c, "leave", false))
	if wants_click or wants_drag or wants_wheel:
		if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.gui_input.connect( func(ev: InputEvent) -> void : _gui(tk, c, ev))


static func truthy(v: Variant) -> bool:
	if v is bool:
		return v
	if v is int or v is float:
		return float(v) != 0.0
	return false


static func _gui(tk: String, c: Control, ev: InputEvent) -> void :
	var p: Dictionary = c.get_meta("p", {})
	var mb =  ev as InputEventMouseButton
	if mb != null:
		if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if mb.pressed and truthy(p.get("wheel")):
				_emit(tk, c, "wheel", -1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1, {"x": mb.position.x, "y": mb.position.y})
				c.accept_event()
			return
		var btn =  {MOUSE_BUTTON_LEFT: "left", MOUSE_BUTTON_RIGHT: "right", MOUSE_BUTTON_MIDDLE: "middle"}.get(mb.button_index, "") as String
		if btn == "":
			return
		var at =  {"x": mb.position.x, "y": mb.position.y, "button": btn, "shift": mb.shift_pressed, "ctrl": mb.ctrl_pressed, 
			"alt": mb.alt_pressed}
		if mb.pressed:
			c.set_meta("down", mb.position)
			c.remove_meta("dragged")
			_emit(tk, c, "press", true, at)
		else:
			var was: Variant = c.get_meta("down", null)
			c.remove_meta("down")
			if c.has_meta("dragged") and truthy(p.get("drag")):
				c.remove_meta("dragged")
				var target =  _drop_target(tk, c, c.get_global_mouse_position())
				if target != null:
					at.drop = str(target.get_meta("id", ""))
					var tp: Dictionary = target.get_meta("p", {})
					_emit(tk, target, "drop", str(c.get_meta("id", "")), {"from": str(c.get_meta("id", "")), "data": p.get("data"), 
						"x": target.get_local_mouse_position().x, "y": target.get_local_mouse_position().y, "accept": tp.get("drop")})
			_emit(tk, c, "release", false, at)
			if was != null and Rect2(Vector2.ZERO, c.size).has_point(mb.position) and truthy(p.get("click")):
				_emit(tk, c, "click", btn, at)
		c.accept_event()
		return
	var mm =  ev as InputEventMouseMotion
	if mm != null and c.has_meta("down") and truthy(p.get("drag")):
		c.set_meta("dragged", true)
		var over =  _drop_target(tk, c, c.get_global_mouse_position())
		_emit(tk, c, "drag", true, {"x": mm.position.x, "y": mm.position.y, "dx": mm.relative.x, "dy": mm.relative.y, 
			"over": str(over.get_meta("id", "")) if over != null else "", "shift": mm.shift_pressed, "ctrl": mm.ctrl_pressed, "alt": mm.alt_pressed})
		c.accept_event()


static func _drop_target(tk: String, from: Control, at: Vector2) -> Control:
	var t: GuiTree = trees.get(tk)
	if t == null:
		return null
	var best: Control = null
	for k: String in trees:
		var o: GuiTree = trees[k]
		if o.mod_id != t.mod_id or o.side != t.side or not is_instance_valid(o.base) or not o.base.is_visible_in_tree():
			continue
		for id: Variant in o.ids:
			var c: Variant = o.ids[id]
			if not (c is Control) or c == from or not is_instance_valid(c) or not (c as Control).is_visible_in_tree():
				continue
			var p: Dictionary = (c as Control).get_meta("p", {})
			if p.get("drop") == null or (p.get("drop") is bool and not bool(p.drop)):
				continue
			if (c as Control).get_global_rect().has_point(at):
				best = c as Control
	return best


static func _emit(tk: String, c: Control, event: String, value: Variant, extra =  {}) -> void :
	var t: GuiTree = trees.get(tk)
	if t == null or not is_instance_valid(c):
		return
	var id =  str(c.get_meta("id", ""))
	if id == "" and event != "close":
		return
	var p: Dictionary = c.get_meta("p", {})
	if event in ["change", "toggle"] and p.has("value"):
		p.value = value
	var e =  {"event": event}
	e.merge(extra)
	deliver(t, id, value, e)


static func deliver(t: GuiTree, id: String, value: Variant, e: Dictionary) -> void :
	match t.side:
		Side.CLIENT:
			ModScripts.ui_event(t.mod_id, true, t.key, id, value, ModNet.local_player(), e)
		Side.MENU:
			ModMenu.ui_event(t.mod_id, t.key, id, value, e)
		_:
			ModNet.wish(ModNet.Wish.UI, [t.mod_id, t.key, id, value, e])


static func set_props(side: int, mod_id: String, key: String, changes: Dictionary) -> void :
	var t =  find(side, mod_id, key)
	if t == null:
		return
	for id: Variant in changes:
		var c =  node(t, str(id))
		var props: Variant = changes[id]
		if c == null or not props is Dictionary:
			continue
		_set_one(t, c, props)


static func node(t: GuiTree, id: String) -> Control:
	if id == "":
		return t.root if is_instance_valid(t.root) else null
	var c: Variant = t.ids.get(id)
	return c as Control if is_instance_valid(c) else null


static func _set_one(t: GuiTree, c: Control, props: Dictionary) -> void :
	var all: Dictionary = c.get_meta("p", {})
	var fresh =  {}
	for k: Variant in props:
		if k is String and k != "children" and k != "type" and k != "id":
			all[k] = props[k]
			fresh[k] = props[k]
	var type =  str(c.get_meta("t", "box"))
	_apply(t, c, type, fresh, all)
	if props.has("children"):
		var host =  _inner(c)
		for k in host.get_children():
			if k.has_meta("t"):
				_unindex(t, k)
				t.count -= 1
				k.queue_free()
				host.remove_child(k)
		for kid: Variant in _kids(props.children):
			if kid is Dictionary:
				_build(t, kid, c, 1)
	for k: String in ["x", "y", "w", "h", "anchor", "margin", "grow", "place", "min_w", "min_h", "text", "size", "font", "image", "pivot"]:
		if fresh.has(k):
			_place(c, all)
			break


static func add(side: int, mod_id: String, key: String, parent_id: String, spec: Dictionary, index: int) -> void :
	var t =  find(side, mod_id, key)
	if t == null:
		return
	var parent =  node(t, parent_id) if parent_id != "" else (t.root if is_instance_valid(t.root) else null)
	if parent == null:
		return
	_build(t, spec, parent, 1, index)


static func tick(dt: float) -> void :
	if _pending.is_empty():
		return
	for k: String in _pending.keys():
		var row: Array = _pending[k]
		row[4] = float(row[4]) + dt
		row[5] = float(row[5]) + dt
		if float(row[4]) > 15.0:
			_pending.erase(k)
		elif float(row[5]) >= 0.5:
			row[5] = 0.0
			_pending.erase(k)
			create(int(row[0]), str(row[1]), str(row[2]), row[3])
			if _pending.has(k):
				(_pending[k] as Array)[4] = row[4]


static func remove(side: int, mod_id: String, key: String, id: String) -> void :
	if id == "":
		_pending.erase(tkey_of(side, mod_id, key))
	var t =  find(side, mod_id, key)
	if t == null:
		return
	if id == "":
		_drop(t)
		return
	var c =  node(t, id)
	if c == null:
		return
	_unindex(t, c)
	t.count -= 1
	c.queue_free()


static func stop_anims(side: int, mod_id: String, key: String, how: String) -> void :
	var t =  find(side, mod_id, key)
	if t == null:
		return
	var id =  how.get_slice("|", 0)
	var finish =  how.get_slice("|", 1) == "finish"
	var list: Array = [node(t, id)] if id != "" else t.root.find_children("*", "Control", true, false) + [t.root]
	for c: Variant in list:
		if not (c is Control) or not is_instance_valid(c):
			continue
		for tw: Variant in ((c as Control).get_meta("tweens", []) as Array):
			if tw is Tween and (tw as Tween).is_valid():
				if finish:
					(tw as Tween).custom_step(1000000.0)
				(tw as Tween).kill()
		(c as Control).set_meta("tweens", [])


static func animate(side: int, mod_id: String, key: String, id: String, props: Dictionary, secs: float, opts: Dictionary) -> void :
	var t =  find(side, mod_id, key)
	if t == null:
		return
	var c =  node(t, id)
	if c == null:
		return
	var all: Dictionary = c.get_meta("p", {})
	var old: Tween = c.get_meta("tween") if c.has_meta("tween") else null
	if old != null and old.is_valid() and not truthy(opts.get("add", false)):
		old.kill()
	var tw =  c.create_tween()
	c.set_meta("tween", tw)
	var live: Array = (c.get_meta("tweens", []) as Array).filter( func(x: Variant) -> bool: return x is Tween and (x as Tween).is_valid())
	live.append(tw)
	c.set_meta("tweens", live)
	tw.set_parallel(true)
	tw.set_ease(EASES.get(str(opts.get("ease", "out")), Tween.EASE_OUT))
	tw.set_trans(TRANS.get(str(opts.get("trans", "cubic")), Tween.TRANS_CUBIC))
	var delay =  clampf(_n(opts.get("delay"), 0.0), 0.0, 60.0)
	secs = clampf(secs, 0.0, 600.0)
	var loops =  int(_n(opts.get("loop"), 0.0)) if not opts.get("loop") is bool else (0 if truthy(opts.get("loop")) else 1)
	var free =  not (c.get_parent() is Container)
	for k: Variant in props:
		var v: Variant = props[k]
		var key_s =  str(k)
		var tp: PropertyTweener = null
		match key_s:
			"x", "y":
				if free:
					var d =  _n(v, 0.0) - _n(all.get(key_s), 0.0)
					var axis =  "position:x" if key_s == "x" else "position:y"
					var now =  c.position.x if key_s == "x" else c.position.y
					tp = tw.tween_property(c, axis, now + d, secs)
			"w", "h":
				if free:
					tp = tw.tween_property(c, "size:x" if key_s == "w" else "size:y", _n(v, 0.0), secs)
				else:
					tp = tw.tween_property(c, "custom_minimum_size:x" if key_s == "w" else "custom_minimum_size:y", _n(v, 0.0), secs)
			"alpha":
				tp = tw.tween_property(c, "modulate:a", clampf(_n(v, 1.0), 0.0, 1.0), secs)
			"tint":
				var m =  _col(v, Color.WHITE)
				m.a = c.modulate.a
				tp = tw.tween_property(c, "modulate", m, secs)
			"rot":
				tp = tw.tween_property(c, "rotation_degrees", _n(v, 0.0), secs)
			"scale":
				tp = tw.tween_property(c, "scale", _v2(v, Vector2.ONE), secs)
			"value":
				if c is Bar:
					tp = tw.tween_property(c, "value", clampf(_n(v, 0.0), 0.0, 1.0), secs)
				elif c is Range:
					tp = tw.tween_property(c, "value", _n(v, 0.0), secs)
			"color":
				if c is Panel and str(c.get_meta("t")) == "rect":
					var sb =  c.get_theme_stylebox("panel") as StyleBoxFlat
					if sb != null:
						tp = tw.tween_property(sb, "bg_color", _col(v, Color.WHITE), secs)
				elif c is Label or c is Button:
					var from =  c.get_theme_color("font_color")
					var to =  _col(v, Color.WHITE)
					tw.tween_method( func(cc: Color) -> void : c.add_theme_color_override("font_color", cc), from, to, secs).set_delay(delay)
		if tp != null and delay > 0.0:
			tp.set_delay(delay)
		if key_s in ["x", "y", "w", "h", "alpha", "tint", "rot", "scale", "value", "color"]:
			all[key_s] = v
	if loops != 1:
		tw.set_loops(maxi(loops, 0))
	var ev =  str(opts.get("event", ""))
	if ev != "" and loops == 1:
		var tk =  t.tkey
		tw.chain().tween_callback( func() -> void : _emit_anim(tk, c, ev))


static func _emit_anim(tk: String, c: Control, ev: String) -> void :
	var t: GuiTree = trees.get(tk)
	if t == null or not is_instance_valid(c):
		return
	deliver(t, str(c.get_meta("id", "")), ev, {"event": "anim"})


static func draw(side: int, mod_id: String, key: String, id: String, cmds: Variant) -> void :
	var t =  find(side, mod_id, key)
	if t == null:
		return
	var c =  node(t, id)
	if c is Canvas:
		(c.get_meta("p", {}) as Dictionary).draw = cmds
		(c as Canvas).set_cmds(mod_id, cmds)


static func focus(side: int, mod_id: String, key: String, id: String) -> void :
	var t =  find(side, mod_id, key)
	var c =  node(t, id) if t != null else null
	if c != null:
		c.focus_mode = Control.FOCUS_ALL if c.focus_mode == Control.FOCUS_NONE else c.focus_mode
		c.grab_focus.call_deferred()


static func state(side: int, mod_id: String, key: String, id: String) -> Variant:
	var t =  find(side, mod_id, key)
	if t == null:
		return null
	var c =  node(t, id)
	if c == null:
		return null
	var r =  c.get_global_rect()
	var out =  {"x": c.position.x, "y": c.position.y, "w": c.size.x, "h": c.size.y, "gx": r.position.x, "gy": r.position.y, 
		"visible": c.is_visible_in_tree(), "hovered": Rect2(Vector2.ZERO, c.size).has_point(c.get_local_mouse_position())}
	if c is LineEdit:
		out.value = (c as LineEdit).text
	elif c is TextEdit:
		out.value = (c as TextEdit).text
	elif c is OptionButton:
		out.value = (c as OptionButton).selected + 1
	elif c is BaseButton:
		out.value = (c as BaseButton).button_pressed
	elif c is Range:
		out.value = (c as Range).value
	elif c is Bar:
		out.value = (c as Bar).value
	elif c is Label:
		out.value = (c as Label).text
	elif c is ScrollContainer or c.has_meta("scroll"):
		out.value = (c.get_meta("scroll") as ScrollContainer).scroll_vertical
	return out


static func list(side: int, mod_id: String) -> Array:
	var out =  []
	for k: String in trees:
		var t: GuiTree = trees[k]
		if t.side == side and t.mod_id == mod_id and is_instance_valid(t.base):
			out.append(t.key)
	return out


static func close_top() -> bool:
	var best: GuiTree = null
	for k: String in trees:
		var t: GuiTree = trees[k]
		if t.esc and is_instance_valid(t.base) and t.base.is_visible_in_tree():
			best = t
	if best == null:
		return false
	var tk =  best.tkey
	var root =  best.root if is_instance_valid(best.root) else best.base
	if best.esc_ask:
		if best.side == Side.HOST:
			ModNet.wish(ModNet.Wish.UI, [best.mod_id, best.key, "close_request", true, {"event": "close_request"}])
		else:
			deliver(best, "close_request", true, {"event": "close_request"})
		return true
	if best.side == Side.HOST:
		ModNet.wish(ModNet.Wish.UI, [best.mod_id, best.key, "close", true, {"event": "close"}])
	else:
		deliver(best, "close", true, {"event": "close"})
	var still: GuiTree = trees.get(tk)
	if still != null and is_instance_valid(root):
		_drop(still)
	return true


static func holds_mouse() -> bool:
	for k: String in trees:
		var t: GuiTree = trees[k]
		if (t.modal or t.cursor) and t.side != Side.MENU and is_instance_valid(t.base) and not t.base.is_queued_for_deletion():
			return true
	for k: String in cursor_by:
		if bool(cursor_by[k]):
			return true
	return false


static func has_modal() -> bool:
	for k: String in trees:
		var t: GuiTree = trees[k]
		if t.modal and t.side != Side.MENU and is_instance_valid(t.base) and not t.base.is_queued_for_deletion():
			return true
	return false


static func _cursor_changed() -> void :
	if not ModScripts.live():
		return
	if holds_mouse():
		ModUI.release(has_modal())
	else:
		ModUI.recapture()


static func set_cursor(side: int, mod_id: String, on: bool) -> void :
	cursor_by["%d:%s" % [side, mod_id]] = on
	_cursor_changed()


static func hide_hud(side: int, mod_id: String, parts: Dictionary) -> void :
	var k =  "%d:%s" % [side, mod_id]
	if parts.is_empty():
		hidden_by.erase(k)
	else:
		hidden_by[k] = parts
	_hud_changed()


static func _hud_changed() -> void :
	hidden.clear()
	for k: String in hidden_by:
		var parts: Dictionary = hidden_by[k]
		for part: String in parts:
			if bool(parts[part]):
				hidden[part] = true
	if hidden.is_empty():
		if _mask != null and is_instance_valid(_mask):
			_mask.restore()
		return
	if (_mask == null or not is_instance_valid(_mask)) and ModScripts.live():
		_mask = Mask.new()
		_mask.name = "ModHudMask"
		ModScripts.world.add_child(_mask)


static func parts_of(v: Variant, on: bool) -> Dictionary:
	var out =  {}
	if v is String:
		if str(v) == "all":
			for p: String in HUD_PARTS:
				out[p] = on
		elif str(v) in HUD_PARTS:
			out[str(v)] = on
	elif v is Array:
		for x: Variant in v:
			out.merge(parts_of(x, on), true)
	elif v is Dictionary:
		for k: Variant in v:
			if k is String and str(k) in HUD_PARTS:
				out[str(k)] = bool((v as Dictionary)[k])
			elif k is int:
				out.merge(parts_of((v as Dictionary)[k], on), true)
	return out


static func hud_nodes(part: String) -> Array:
	if not ModScripts.live():
		return []
	var w =  ModScripts.world
	var wh =  w.get_node_or_null("WeaponHUD")
	var out =  []
	match part:
		"crosshair", "ammo", "hint", "stamina":
			if wh != null:
				out.append(wh.get({"crosshair": "_cross", "ammo": "_ammo_box", "hint": "_hint", "stamina": "_stam"}[part]))
		"slots", "keys", "prompts":
			if wh != null:
				for k in wh.get_children():
					if (part == "slots" and k is WeaponSlots) or (part == "keys" and k is KeyHints)\
					or (part == "prompts" and (k is GrabIcon or k is DoorPrompt or k is GetUpPrompt)):
						out.append(k)
		"chat":
			out.append(w.get_node_or_null("ChatBox"))
		"net":
			out.append(w.get_node_or_null("NetHUD"))
		"match":
			out.append(w.get_node_or_null("MatchView"))
		"killfeed":
			var mv =  w.get_node_or_null("MatchView")
			if mv != null:
				out.append(mv.get("_feed"))
		"hurt":
			out.append(w.get_node_or_null("ScreenFX"))
		"death":
			out.append(w.get_node_or_null("DeathScreen"))
		"labels", "message":
			var h =  ModScripts.hud
			if h != null and is_instance_valid(h):
				out.append(h.get_node_or_null("Labels" if part == "labels" else "Message"))
	return out.filter( func(n: Variant) -> bool: return n != null and is_instance_valid(n) and (n is CanvasItem or n is CanvasLayer))


static func style_hud(side: int, mod_id: String, part: String, st: Dictionary) -> void :
	var k =  "%d:%s:%s" % [side, mod_id, part]
	if st.is_empty():
		styles.erase(k)
	else:
		styles[k] = st
	if (_styler == null or not is_instance_valid(_styler)) and ModScripts.live() and not styles.is_empty():
		_styler = Styler.new()
		_styler.name = "ModHudStyle"
		ModScripts.world.add_child(_styler)


class Styler extends Node:
	var _base =  {}

	func _init() -> void :
		process_priority = 1001
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void :
		var early =  Mask.Early.new()
		early.mask = self
		early.name = "StyleEarly"
		get_parent().add_child.call_deferred(early)

	func restore() -> void :
		for n: Variant in _base.keys():
			if not is_instance_valid(n):
				continue
			var b: Array = _base[n]
			if n is Control:
				var c =  n as Control
				if c.position == b[3]:
					c.position = b[0]
				if c.scale == b[4]:
					c.scale = b[1]
				c.modulate = b[2]
			elif n is CanvasLayer:
				(n as CanvasLayer).offset = b[0]
				(n as CanvasLayer).scale = b[1]
		_base.clear()

	func _process(_dt: float) -> void :
		if ModGui.styles.is_empty():
			return
		for key: String in ModGui.styles:
			var st: Dictionary = ModGui.styles[key]
			var part =  key.get_slice(":", 2)
			for n in ModGui.hud_nodes(part):
				if _base.has(n):
					continue
				var off =  Vector2(float(st.get("x", 0.0)), float(st.get("y", 0.0)))
				var k =  float(st.get("scale", 1.0))
				var col: Color = st.get("color", Color.WHITE)
				col.a *= float(st.get("opacity", 1.0))
				if n is Control:
					var c =  n as Control
					var to_pos =  c.position + off
					var to_scale =  c.scale * k
					_base[n] = [c.position, c.scale, c.modulate, to_pos, to_scale]
					c.position = to_pos
					c.scale = to_scale
					c.modulate = c.modulate * col
				elif n is CanvasLayer:
					var l =  n as CanvasLayer
					_base[n] = [l.offset, l.scale]
					l.offset += off
					l.scale *= k


class Mask extends Node:
	var _was =  {}

	func _init() -> void :
		process_priority = 1000
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void :
		var early =  Early.new()
		early.mask = self
		early.name = "Early"
		get_parent().add_child.call_deferred(early)

	func restore() -> void :
		for n: Variant in _was.keys():
			if is_instance_valid(n) and not bool(n.visible):
				n.visible = bool(_was[n])
		_was.clear()

	func _process(_dt: float) -> void :
		for part: String in ModGui.hidden:
			for n: Variant in ModGui.hud_nodes(part):
				_was[n] = n.visible
				if n.visible:
					n.visible = false

	class Early extends Node:
		var mask: Node

		func _init() -> void :
			process_priority = -1000
			process_mode = Node.PROCESS_MODE_ALWAYS

		func _process(_dt: float) -> void :
			if mask == null or not is_instance_valid(mask):
				queue_free()
				return
			mask.call("restore")


class Bar extends Control:
	var value =  0.0:
		set(v):
			value = v
			queue_redraw()
	var fill =  Color(0.93, 0.66, 0.26)
	var back =  Color(0, 0, 0, 0.5)
	var edge =  Color(0, 0, 0, 0)
	var edge_w =  0.0
	var radius =  0.0
	var dir =  "right"
	var ring =  false
	var thick =  6.0
	var start =  -90.0
	var sweep =  360.0
	var segments =  0
	var gap =  2.0

	func setup(p: Dictionary, all: Dictionary) -> void :
		if p.has("value"):
			value = clampf(ModGui._n(p.value, 0.0), 0.0, 1.0)
		fill = ModGui._col(all.get("color"), fill)
		back = ModGui._col(all.get("bg"), back)
		edge = ModGui._col(all.get("border_color"), edge)
		edge_w = ModGui._n(all.get("border"), 0.0)
		radius = ModGui._n(all.get("radius"), 0.0)
		dir = str(all.get("dir", "right"))
		ring = ModGui.truthy(all.get("ring", false))
		thick = ModGui._n(all.get("thickness"), 6.0)
		start = ModGui._n(all.get("start"), -90.0)
		sweep = ModGui._n(all.get("sweep"), 360.0)
		segments = clampi(int(ModGui._n(all.get("segments"), 0.0)), 0, 200)
		gap = ModGui._n(all.get("gap"), 2.0)
		queue_redraw()

	func _box(r: Rect2, c: Color) -> void :
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return
		if radius <= 0.0:
			draw_rect(r, c)
			return
		var s =  StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(int(minf(radius, minf(r.size.x, r.size.y) * 0.5)))
		draw_style_box(s, r)

	func _draw() -> void :
		var v =  clampf(value, 0.0, 1.0)
		if ring:
			var mid =  size * 0.5
			var r =  minf(size.x, size.y) * 0.5 - thick * 0.5
			var a0 =  deg_to_rad(start)
			draw_arc(mid, r, a0, a0 + deg_to_rad(sweep), 96, back, thick, true)
			if v > 0.0005:
				draw_arc(mid, r, a0, a0 + deg_to_rad(sweep) * v, maxi(4, int(96 * v)), fill, thick, true)
			return
		var full =  Rect2(Vector2.ZERO, size)
		_box(full, back)
		if segments > 1:
			var horiz =  dir == "right" or dir == "left"
			var n =  segments
			var span =  (size.x if horiz else size.y)
			var cell =  (span - gap * (n - 1)) / n
			var lit =  v * n
			for i in n:
				var k =  clampf(lit - i, 0.0, 1.0)
				if k <= 0.0:
					continue
				var j =  i if dir in ["right", "down"] else n - 1 - i
				var at =  j * (cell + gap)
				var rr =  Rect2(at, 0, cell * k, size.y) if horiz else Rect2(0, at, size.x, cell * k)
				if dir == "left":
					rr.position.x += cell * (1.0 - k)
				elif dir == "up":
					rr.position.y += cell * (1.0 - k)
				_box(rr, fill)
		else:
			var r2 =  full
			match dir:
				"left":
					r2 = Rect2(size.x * (1.0 - v), 0, size.x * v, size.y)
				"up":
					r2 = Rect2(0, size.y * (1.0 - v), size.x, size.y * v)
				"down":
					r2 = Rect2(0, 0, size.x, size.y * v)
				_:
					r2 = Rect2(0, 0, size.x * v, size.y)
			_box(r2, fill)
		if edge_w > 0.0:
			var s =  StyleBoxFlat.new()
			s.draw_center = false
			s.border_color = edge
			s.set_border_width_all(int(edge_w))
			s.set_corner_radius_all(int(radius))
			draw_style_box(s, full)


class Canvas extends Control:
	var cmds: Array = []
	var mod_id =  ""
	var aim =  false
	var pin: Array = []

	func _init() -> void :
		process_priority = 101
		set_process(false)

	func set_cmds(of: String, v: Variant) -> void :
		mod_id = of
		cmds = ModGui.parse_draw(of, v)
		queue_redraw()

	func follow_aim(on: bool) -> void :
		aim = on
		set_process(on)
		if on:
			_process(0.0)
		else:
			position = Vector2.ZERO

	func follow_point(v: Array) -> void :
		pin = v if v.size() >= 3 else []
		set_process( not pin.is_empty() or aim)
		if not pin.is_empty():
			_process(0.0)

	func _process(_dt: float) -> void :
		if not pin.is_empty():
			_follow_pin()
			return
		if not aim:
			set_process(false)
			return
		var at =  ModApiGui.aim_pixel()
		if position != at:
			position = at

	func _follow_pin() -> void :
		var r: Array = pin[0] if pin[0] is Array else [0, 0]
		var at: Vector3 = pin[2] if pin[2] is Vector3 else Vector3.ZERO
		if r.size() >= 2 and (int(r[0]) != 0 or int(r[1]) != 0):
			var host =  ModLooks.resolve(r[0], r[1])
			at = ModLooks.point_of(host, str(pin[1]), at) if host != null else Vector3.INF
		if at != Vector3.INF and pin.size() > 3 and pin[3] is Vector3:
			at += pin[3] as Vector3
		var cam =  get_viewport().get_camera_3d() if is_inside_tree() else null
		if at == Vector3.INF or cam == null or cam.is_position_behind(at):
			visible = false
			return
		visible = true
		position = cam.unproject_position(at)

	func _draw() -> void :
		ModGui.render(self, cmds)


static func _c(cmd: Variant, i: int) -> Variant:
	if cmd is Array:
		return (cmd as Array)[i] if i < (cmd as Array).size() else null
	if cmd is Dictionary:
		return (cmd as Dictionary).get(i + 1)
	return null


static func _cn(cmd: Variant, name: String, i: int, fallback: Variant = null) -> Variant:
	if cmd is Dictionary and (cmd as Dictionary).has(name):
		return (cmd as Dictionary)[name]
	var v: Variant = _c(cmd, i)
	return v if v != null else fallback


static func _pts(v: Variant) -> PackedVector2Array:
	var out =  PackedVector2Array()
	var a =  _kids(v) if v is Dictionary else (v as Array if v is Array else [])
	if a.is_empty():
		return out
	if a[0] is float or a[0] is int:
		for i in range(0, a.size() - 1, 2):
			out.append(Vector2(_n(a[i], 0.0), _n(a[i + 1], 0.0)))
	else:
		for x: Variant in a:
			out.append(_v2(x, Vector2.ZERO))
	return out


static func parse_draw(mod_id: String, v: Variant) -> Array:
	var out =  []
	var list =  _kids(v) if v is Dictionary else (v as Array if v is Array else [])
	for cmd: Variant in list:
		if out.size() >= DRAW_MAX:
			break
		var kind =  str(_cn(cmd, "type", 0, ""))
		var col =  _col(_cn(cmd, "color", -1), Color.WHITE)
		match kind:
			"rect":
				var r =  Rect2(_n(_c(cmd, 1), 0.0), _n(_c(cmd, 2), 0.0), _n(_c(cmd, 3), 0.0), _n(_c(cmd, 4), 0.0))
				var filled =  bool(_cn(cmd, "fill", -1, true))
				var rad =  _n(_cn(cmd, "radius", -1), 0.0)
				out.append(["rect", r, _col(_cn(cmd, "color", 5), Color.WHITE), filled, _n(_cn(cmd, "width", -1), 1.0), rad])
			"line":
				out.append(["line", Vector2(_n(_c(cmd, 1), 0.0), _n(_c(cmd, 2), 0.0)), Vector2(_n(_c(cmd, 3), 0.0), _n(_c(cmd, 4), 0.0)), 
					_col(_cn(cmd, "color", 5), Color.WHITE), _n(_cn(cmd, "width", 6), 1.0)])
			"lines", "polyline":
				var pts =  _pts(_cn(cmd, "points", 1))
				if bool(_cn(cmd, "closed", -1, false)) and pts.size() > 2:
					pts.append(pts[0])
				if pts.size() >= 2:
					out.append(["lines", pts, _col(_cn(cmd, "color", 2), Color.WHITE), _n(_cn(cmd, "width", 3), 1.0)])
			"poly", "polygon":
				var pts2 =  _pts(_cn(cmd, "points", 1))
				if pts2.size() >= 3 and not Geometry2D.triangulate_polygon(pts2).is_empty():
					out.append(["poly", pts2, _col(_cn(cmd, "color", 2), Color.WHITE)])
			"circle":
				out.append(["circle", Vector2(_n(_c(cmd, 1), 0.0), _n(_c(cmd, 2), 0.0)), maxf(0.0, _n(_c(cmd, 3), 4.0)), 
					_col(_cn(cmd, "color", 4), Color.WHITE), bool(_cn(cmd, "fill", -1, true)), _n(_cn(cmd, "width", -1), 1.0)])
			"arc":
				out.append(["arc", Vector2(_n(_c(cmd, 1), 0.0), _n(_c(cmd, 2), 0.0)), maxf(0.0, _n(_c(cmd, 3), 4.0)), 
					deg_to_rad(_n(_cn(cmd, "from", 4), 0.0)), deg_to_rad(_n(_cn(cmd, "to", 5), 360.0)), 
					_col(_cn(cmd, "color", 6), Color.WHITE), _n(_cn(cmd, "width", 7), 2.0)])
			"text":
				var size =  int(clampf(_n(_cn(cmd, "size", 4), 18.0), 6.0, 200.0))
				var f =  font_of(mod_id, _cn(cmd, "font", -1), int(_n(_cn(cmd, "weight", -1), 500.0)))
				out.append(["text", Vector2(_n(_c(cmd, 1), 0.0), _n(_c(cmd, 2), 0.0)), str(v_text(_c(cmd, 3))).left(TEXT_MAX), size, 
					_col(_cn(cmd, "color", 5), Color.WHITE), _halign(str(_cn(cmd, "align", -1, "left"))), f, 
					_col(_cn(cmd, "outline", -1), Color(0, 0, 0, 0)), int(_n(_cn(cmd, "outline_size", -1), 0.0)), 
					_n(_cn(cmd, "width", -1), -1.0)])
			"image":
				var tex =  texture(mod_id, str(_c(cmd, 1)))
				if tex != null:
					var dst =  Rect2(_n(_c(cmd, 2), 0.0), _n(_c(cmd, 3), 0.0), _n(_c(cmd, 4), float(tex.get_width())), _n(_c(cmd, 5), float(tex.get_height())))
					var src =  Rect2(Vector2.ZERO, tex.get_size())
					var rg: Variant = _cn(cmd, "region", -1)
					if rg != null:
						var s4 =  _sides(rg)
						src = Rect2(s4.x, s4.y, s4.z, s4.w)
					out.append(["image", tex, dst, src, _col(_cn(cmd, "color", -1), Color.WHITE), deg_to_rad(_n(_cn(cmd, "rot", -1), 0.0))])
			"transform":
				out.append(["xf", Vector2(_n(_c(cmd, 1), 0.0), _n(_c(cmd, 2), 0.0)), deg_to_rad(_n(_cn(cmd, "rot", 3), 0.0)), 
					_v2(_cn(cmd, "scale", 4), Vector2.ONE)])
			"reset":
				out.append(["xf", Vector2.ZERO, 0.0, Vector2.ONE])
		if col == Color.WHITE:
			pass
	return out


static func render(ci: CanvasItem, cmds: Array) -> void :
	for c: Array in cmds:
		match str(c[0]):
			"rect":
				var r: Rect2 = c[1]
				if float(c[5]) > 0.0:
					var s =  StyleBoxFlat.new()
					s.set_corner_radius_all(int(c[5]))
					s.corner_detail = 8
					if bool(c[3]):
						s.bg_color = c[2]
					else:
						s.draw_center = false
						s.border_color = c[2]
						s.set_border_width_all(int(maxf(1.0, float(c[4]))))
					ci.draw_style_box(s, r)
				else:
					ci.draw_rect(r, c[2], bool(c[3]), -1.0 if bool(c[3]) else float(c[4]))
			"line":
				ci.draw_line(c[1], c[2], c[3], float(c[4]), true)
			"lines":
				ci.draw_polyline(c[1], c[2], float(c[3]), true)
			"poly":
				ci.draw_colored_polygon(c[1], c[2])
			"circle":
				if bool(c[4]):
					ci.draw_circle(c[1], float(c[2]), c[3], true, -1.0, true)
				else:
					ci.draw_arc(c[1], float(c[2]), 0.0, TAU, 64, c[3], float(c[5]), true)
			"arc":
				ci.draw_arc(c[1], float(c[2]), float(c[3]), float(c[4]), 64, c[5], float(c[6]), true)
			"text":
				var f: Font = c[6]
				var at: Vector2 = c[1]
				var w =  float(c[9])
				var align: HorizontalAlignment = c[5]
				if align != HORIZONTAL_ALIGNMENT_LEFT and w <= 0.0:
					var tw =  f.get_string_size(c[2], HORIZONTAL_ALIGNMENT_LEFT, -1, int(c[3])).x
					at.x -= tw * (0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0)
					align = HORIZONTAL_ALIGNMENT_LEFT
				at.y += f.get_ascent(int(c[3]))
				if int(c[8]) > 0:
					ci.draw_string_outline(f, at, c[2], align, w, int(c[3]), int(c[8]), c[7])
				ci.draw_string(f, at, c[2], align, w, int(c[3]), c[4])
			"image":
				var dst: Rect2 = c[2]
				var rot =  float(c[5])
				if rot != 0.0:
					var mid =  dst.get_center()
					ci.draw_set_transform(mid, rot)
					ci.draw_texture_rect_region(c[1], Rect2( - dst.size * 0.5, dst.size), c[3], c[4])
					ci.draw_set_transform(Vector2.ZERO)
				else:
					ci.draw_texture_rect_region(c[1], dst, c[3], c[4])
			"xf":
				ci.draw_set_transform(c[1], float(c[2]), c[3])


static func host_send(args: Array, who: Node) -> bool:
	var bytes =  ModNet.pack(args)
	if bytes.size() > NET_MAX:
		return false
	var peer =  ModNet.peer_of(who) if who != null else 0
	if who == null or peer == 1 or not Net.active():
		net_apply(args)
	if who == null:
		_model(args)
	if Net.is_host() and peer != 1:
		var mod_id =  str(args[1])
		var key =  str(args[2])
		match int(args[0]):
			Sub.SET:
				var bk =  "%d|%s/%s" % [peer, mod_id, key]
				var row: Dictionary = _batch.get(bk, {"peer": peer, "mod": mod_id, "key": key, "set": {}})
				var sets: Dictionary = row.set
				var ch: Dictionary = args[3]
				for id: Variant in ch:
					var cur: Dictionary = sets.get(id, {})
					cur.merge(ch[id], true)
					sets[id] = cur
				_batch[bk] = row
			Sub.DRAW:
				var dk =  "%d|%s/%s/%s" % [peer, mod_id, key, str(args[3])]
				var d: Array = _draws.get(dk, [peer, null, 0])
				d[1] = bytes
				_draws[dk] = d
			_:
				_flush_tree(peer, mod_id, key)
				ModNet._write(peer, ModNet.Op.GUI, bytes)
	return true


static func _flush_tree(peer: int, mod_id: String, key: String) -> void :
	var bk =  "%d|%s/%s" % [peer, mod_id, key]
	if _batch.has(bk):
		var row: Dictionary = _batch[bk]
		_batch.erase(bk)
		_send_set(row)
	if peer == 0:
		for k: String in _batch.keys():
			if k.ends_with("|%s/%s" % [mod_id, key]):
				var r: Dictionary = _batch[k]
				_batch.erase(k)
				_send_set(r)


static func _send_set(row: Dictionary) -> void :
	var bytes =  ModNet.pack([Sub.SET, row.mod, row.key, row.set])
	if bytes.size() <= NET_MAX:
		ModNet._write(int(row.peer), ModNet.Op.GUI, bytes)


static func flush() -> void :
	if not _batch.is_empty():
		var rows =  _batch.values()
		_batch.clear()
		for row: Dictionary in rows:
			_send_set(row)
	if not _draws.is_empty():
		var now =  Time.get_ticks_msec()
		for dk: String in _draws.keys():
			var d: Array = _draws[dk]
			if d[1] != null and now - int(d[2]) >= DRAW_GAP_MS:
				ModNet._write(int(d[0]), ModNet.Op.GUI, d[1])
				d[1] = null
				d[2] = now


static func net_apply(a: Array) -> void :
	apply(Side.HOST, a)


static func apply(side: int, a: Array) -> void :
	if a.size() < 3:
		return
	var mod_id =  str(a[1])
	var key =  str(a[2])
	match int(a[0]):
		Sub.CREATE:
			if a.size() > 3 and a[3] is Dictionary:
				create(side, mod_id, key, a[3])
		Sub.SET:
			if a.size() > 3 and a[3] is Dictionary:
				set_props(side, mod_id, key, a[3])
		Sub.ADD:
			if a.size() > 4 and a[4] is Dictionary:
				add(side, mod_id, key, str(a[3]), a[4], int(a[5]) if a.size() > 5 and a[5] is int else -1)
		Sub.REMOVE:
			remove(side, mod_id, key, str(a[3]) if a.size() > 3 else "")
		Sub.ANIM:
			if a.size() > 6 and a[4] is Dictionary:
				animate(side, mod_id, key, str(a[3]), a[4], float(a[5]), a[6] if a[6] is Dictionary else {})
		Sub.DRAW:
			if a.size() > 4:
				draw(side, mod_id, key, str(a[3]), a[4])
		Sub.FOCUS:
			focus(side, mod_id, key, str(a[3]) if a.size() > 3 else "")
		Sub.HUD:
			if a.size() > 3 and a[3] is Dictionary:
				hide_hud(side, mod_id, a[3])
		Sub.CURSOR:
			if a.size() > 3:
				set_cursor(side, mod_id, bool(a[3]))
		Sub.STYLE:
			if a.size() > 3:
				style_hud(side, mod_id, key, a[3] as Dictionary if a[3] is Dictionary else {})
		Sub.ANIM_STOP:
			stop_anims(side, mod_id, key, str(a[3]) if a.size() > 3 else "")


static func _model(a: Array) -> void :
	var mk =  "%s/%s" % [str(a[1]), str(a[2])]
	match int(a[0]):
		Sub.CREATE:
			var spec: Dictionary = (a[3] as Dictionary).duplicate(true)
			var index =  {}
			_index_spec(spec, null, index)
			models[mk] = {"spec": spec, "index": index}
		Sub.SET:
			var m: Dictionary = models.get(mk, {})
			if m.is_empty():
				return
			var ch: Dictionary = a[3]
			for id: Variant in ch:
				var row: Variant = m.index.get(str(id)) if str(id) != "" else [m.spec, null]
				if row == null:
					continue
				var d: Dictionary = row[0]
				var props: Dictionary = ch[id]
				for k: Variant in props:
					if k == "children":
						for old: Variant in _kids(d.get("children")):
							_unindex_spec(old, m.index)
						d.children = _kids(props.children).duplicate(true)
						for kid: Variant in d.children:
							_index_spec(kid, d, m.index)
					elif k != "id" and k != "type":
						d[k] = props[k]
		Sub.ADD:
			var m2: Dictionary = models.get(mk, {})
			if m2.is_empty():
				return
			var prow: Variant = m2.index.get(str(a[3])) if str(a[3]) != "" else [m2.spec, null]
			if prow == null:
				return
			var pd: Dictionary = prow[0]
			var kids =  _kids(pd.get("children")).duplicate()
			var spec2: Dictionary = (a[4] as Dictionary).duplicate(true)
			var at =  int(a[5]) if a.size() > 5 and a[5] is int else -1
			if at >= 0 and at < kids.size():
				kids.insert(at, spec2)
			else:
				kids.append(spec2)
			pd.children = kids
			_index_spec(spec2, pd, m2.index)
		Sub.REMOVE:
			var id =  str(a[3]) if a.size() > 3 else ""
			if id == "":
				models.erase(mk)
				return
			var m3: Dictionary = models.get(mk, {})
			var row3: Variant = m3.get("index", {}).get(id)
			if row3 == null:
				return
			var parent: Variant = row3[1]
			if parent is Dictionary:
				var kids3 =  _kids((parent as Dictionary).get("children")).duplicate()
				kids3.erase(row3[0])
				(parent as Dictionary).children = kids3
			_unindex_spec(row3[0], m3.index)
		Sub.ANIM:
			_model([Sub.SET, a[1], a[2], {str(a[3]): a[4]}])
		Sub.DRAW:
			_model([Sub.SET, a[1], a[2], {str(a[3]): {"draw": a[4]}}])
		Sub.HUD:
			if (a[3] as Dictionary).is_empty():
				hud_models.erase(str(a[1]))
			else:
				hud_models[str(a[1])] = a[3]
		Sub.STYLE:
			var sm: Dictionary = style_models.get(str(a[1]), {})
			if (a[3] as Dictionary).is_empty():
				sm.erase(str(a[2]))
			else:
				sm[str(a[2])] = a[3]
			style_models[str(a[1])] = sm
		Sub.CURSOR:
			cursor_models[str(a[1])] = bool(a[3])


static func _index_spec(d: Variant, parent: Variant, index: Dictionary) -> void :
	if not d is Dictionary:
		return
	var id =  str((d as Dictionary).get("id", ""))
	if id != "":
		index[id] = [d, parent]
	for kid: Variant in _kids((d as Dictionary).get("children")):
		_index_spec(kid, d, index)


static func _unindex_spec(d: Variant, index: Dictionary) -> void :
	if not d is Dictionary:
		return
	var id =  str((d as Dictionary).get("id", ""))
	if id != "":
		index.erase(id)
	for kid: Variant in _kids((d as Dictionary).get("children")):
		_unindex_spec(kid, index)


static func forget_mod(mod_id: String) -> void :
	for k: String in models.keys():
		if k.begins_with(mod_id + "/"):
			models.erase(k)
	hud_models.erase(mod_id)
	style_models.erase(mod_id)
	cursor_models.erase(mod_id)


static func joined(peer: int) -> void :
	for mk: String in models:
		var m: Dictionary = models[mk]
		var mod_id =  mk.get_slice("/", 0)
		var key =  mk.substr(mod_id.length() + 1)
		var spec: Dictionary = m.spec
		var bytes =  ModNet.pack([Sub.CREATE, mod_id, key, spec])
		if bytes.size() <= NET_MAX:
			Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.GUI, [Sub.CREATE, mod_id, key, spec]))
	for mod_id: String in hud_models:
		var parts: Dictionary = hud_models[mod_id]
		Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.GUI, [Sub.HUD, mod_id, "", parts]))
	for mod_id: String in style_models:
		for part: String in style_models[mod_id]:
			var st: Dictionary = style_models[mod_id][part]
			var mid =  mod_id
			var pk =  part
			Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.GUI, [Sub.STYLE, mid, pk, st]))
	for mod_id: String in cursor_models:
		if bool(cursor_models[mod_id]):
			Net.join_push(peer, func() -> PackedByteArray: return ModNet._do_bytes(ModNet.Op.GUI, [Sub.CURSOR, mod_id, "", true]))
