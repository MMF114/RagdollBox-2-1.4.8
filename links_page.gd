class_name LinksPage
extends MenuPage

const DISCORD =  "https://discord.gg/zVhcX7w2ZT"
const QQ_GROUP =  "298407249"
const ITEMS =  [
	["Discord", "Discord", DISCORD, "discord.png", "社群"], 
	["QQ", "QQ 群", QQ_GROUP, "qq.svg", ""], 
	["Itch", "itch.io", "https://jindinghe.itch.io/ragdollbox2", "itch.svg", "下载"], 
	["Box7723", "7723", "http://s.7723.cn/202610220819/e77b5af9e4f530b10fc6a15ad7afa362/up/2406364/440317", 
		"gamepad.svg", "下载"], 
	["MapEditor", "地图编辑器", "https://cnyszb.github.io/rdbmap/map.html", "map.svg", "工具"], 
]
const LOGO =  "res://resources/ui/menu/logo.png"
const LOGO_POS =  Vector2(34.0, 66.0)
const LOGO_H =  86.0
const TITLE_POS =  Vector2(40.0, 176.0)
const TITLE_SIZE =  64
const TILE =  Vector2(174.0, 206.0)
const TILE_GAP =  20
const TILE_BEVEL =  72.0
const ICON =  86.0
const ICON_TOP =  28.0
const NAME_TOP =  124.0
const NAME_SIZE =  30
const CAPTION_SIZE =  16
const SHADE =  Color(0.0, 0.0, 0.0, 0.35)
const COPIED_TIME =  1.6
const IN_TIME =  0.32
const IN_STAGGER =  0.05
const IN_SLIDE =  70.0

var _first: Button
var _tiles: Array[Control] = []


func _ready() -> void :
	theme = UIStyle.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var shade =  ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var slab =  MenuSlab.new()
	slab.anchor_bottom = 1.0
	slab.offset_right = slab.top_width + slab.stripe + 40.0
	slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(slab)
	var logo_tex =  load(LOGO) as Texture2D
	if logo_tex != null:
		var logo =  TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.position = LOGO_POS
		logo.size = Vector2(LOGO_H * logo_tex.get_width() / float(logo_tex.get_height()), LOGO_H)
		slab.add_child(logo)
	title_label = UIStyle.title("社区", TITLE_SIZE, Color.WHITE)
	title_label.position = TITLE_POS
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slab.add_child(title_label)

	var back =  SlantButton.make("Back", "返回", "back.svg", MenuSlab.NAV_SIZE, true)
	(back.get_node("Text") as Label).add_theme_font_override("font", UIStyle.display())
	var r =  MenuSlab.nav_rect(5)
	back.offset_left = r.position.x
	back.offset_top = r.position.y
	back.offset_right = r.end.x
	back.offset_bottom = r.end.y
	back.pressed.connect(close)
	slab.add_child(back)
	back_button = back

	var row =  HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", TILE_GAP)
	row.anchor_right = 1.0
	row.anchor_top = 0.5
	row.anchor_bottom = 0.5
	row.offset_left = slab.top_width + slab.stripe
	row.offset_right = -40.0
	row.offset_top = - TILE.y * 0.5 - 20.0
	row.offset_bottom = TILE.y * 0.5 + 20.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for item: Array in ITEMS:
		var holder =  Control.new()
		holder.custom_minimum_size = TILE
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(holder)
		var tile =  make_tile(item)
		holder.add_child(tile)
		_tiles.append(tile)
		if _first == null:
			_first = tile
	hide()


func _initial_focus() -> Control:
	return _first if _first != null else back_button


func _opening() -> void :
	for i in _tiles.size():
		var tile =  _tiles[i]
		tile.position.x = IN_SLIDE
		tile.modulate.a = 0.0
		var t =  tile.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(tile, "position:x", 0.0, IN_TIME).set_delay(IN_STAGGER * i)
		t.tween_property(tile, "modulate:a", 1.0, IN_TIME * 0.6).set_delay(IN_STAGGER * i)


static func make_tile(item: Array) -> SlantButton:
	var b =  SlantButton.new()
	b.name = str(item[0])
	b.bevel = TILE_BEVEL
	b.grow_from_left = false
	b.custom_minimum_size = TILE
	b.size = TILE
	b.tooltip_text = str(item[2]).trim_prefix("https://").trim_prefix("http://") if str(item[0]) != "QQ" else ""

	var icon =  TextureRect.new()
	icon.name = "Icon"
	icon.texture = load(SlantButton.ART + str(item[3])) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.offset_left = - ICON * 0.5
	icon.offset_right = ICON * 0.5
	icon.offset_top = ICON_TOP
	icon.offset_bottom = ICON_TOP + ICON
	b.add_child(icon)

	var name_label =  UIStyle.title(str(item[1]), NAME_SIZE, Color.WHITE)
	name_label.name = "Text"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.anchor_right = 1.0
	name_label.offset_top = NAME_TOP
	name_label.offset_bottom = NAME_TOP + 40.0
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(name_label)

	var copy =  str(item[0]) == "QQ"
	var caption =  UIStyle.label(QQ_GROUP if copy else str(item[4]), CAPTION_SIZE, SlantButton.CAPTION)
	caption.name = "Caption"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.anchor_right = 1.0
	caption.offset_top = NAME_TOP + 40.0
	caption.offset_bottom = NAME_TOP + 64.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if copy:
		caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.add_child(caption)

	var value =  str(item[2])
	b.pressed.connect( func() -> void :
		if not copy:
			OS.shell_open(value)
			return
		DisplayServer.clipboard_set(value)
		caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
		caption.text = "已复制"
		var n =  int(caption.get_meta("n", 0)) + 1
		caption.set_meta("n", n)
		caption.get_tree().create_timer(COPIED_TIME).timeout.connect( func() -> void :
			if is_instance_valid(caption) and int(caption.get_meta("n", 0)) == n:
				caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				caption.text = QQ_GROUP))
	return b
