class_name ModMenu
extends Node

const BUTTONS_MAX =  6
const LAYER =  20

static var runs: Array[ModLua] = []
static var current: ModMenu
static var clock =  0.0
static var buttons: Array = []
static var front_hidden =  {}

var menu: Node
var layer: CanvasLayer
var _audio: AudioStreamPlayer
var _sig =  ""
var _sig_t =  0.0


static func start(owner_menu: Node) -> void :
	stop()
	var n =  ModMenu.new()
	n.name = "ModMenu"
	n.menu = owner_menu
	current = n
	owner_menu.add_child(n)


static func live() -> bool:
	return current != null and is_instance_valid(current) and current.is_inside_tree()


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new()
	layer.name = "ModMenuLayer"
	layer.layer = LAYER
	add_child(layer)
	ModGui.menu_layer = layer
	_audio = AudioStreamPlayer.new()
	_audio.bus = &"UI" if AudioServer.get_bus_index(&"UI") >= 0 else &"Master"
	_audio.max_polyphony = 8
	add_child(_audio)
	clock = 0.0
	_boot()


func _signature() -> String:
	ModSync._read_trust()
	var parts =  PackedStringArray()
	for p in Mods.active():
		parts.append("%s@%s" % [p.id, p.version])
	parts.append(str(ModSync.trust.hash()))
	return ",".join(parts)


func _boot() -> void :
	for r in runs:
		r.stop()
	runs.clear()
	buttons.clear()
	ModGui.reset_menu()
	for k: String in front_hidden.keys():
		set_front(k, true)
	_sig = _signature()
	if ModLua.supported() and ModScripts.allowed():
		var all =  Mods.active()
		for p in all:
			if p.parent != "" and all.any( func(q: ModPack) -> bool: return q.layers.has(p)):
				continue
			if not ModLua.has_scripts(p, ModLua.Side.MENU):
				continue
			if not ModSync.trusted(p) and not ModSync.acked(p):
				continue
			var r =  ModLua.new(p, true, true)
			for l: Variant in p.layers:
				if not ModSync.trusted(l as ModPack) and not ModSync.acked(l as ModPack):
					r.skip[(l as ModPack).id] = true
			runs.append(r)
			if not r.start():
				runs.erase(r)
	emit("start", {})


func _exit_tree() -> void :
	if current == self:
		stop()


static func stop() -> void :
	if not runs.is_empty():
		emit("stop", {})
	for r in runs:
		r.stop()
	ModSound.reset(true)
	runs.clear()
	buttons.clear()
	front_hidden.clear()
	ModGui.reset_menu()
	if current != null and is_instance_valid(current):
		current._sync_buttons()
	current = null


static func run_of(mod_id: String) -> ModLua:
	for r in runs:
		if r.pack.id == mod_id and r.running():
			return r
	return null


static func emit(event: String, payload: Variant) -> void :
	for r in runs.duplicate():
		if r.wants(event):
			r.emit(event, payload)


static func ui_event(mod_id: String, key: String, id: String, value: Variant, extra: Dictionary) -> void :
	var r =  run_of(mod_id)
	if r == null:
		return
	var e =  {"panel": key, "id": id, "value": value}
	e.merge(extra, true)
	r.emit("ui", e)


func _process(dt: float) -> void :
	clock += dt
	_sig_t += dt
	if _sig_t >= 1.0:
		_sig_t = 0.0
		if _signature() != _sig:
			if not runs.is_empty():
				emit("stop", {})
			_boot()
			_sync_buttons()
			return
	for r in runs.duplicate():
		if r.running():
			r.tick(dt, clock)
			r.frame_done()


func _unhandled_key_input(event: InputEvent) -> void :
	var k =  event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE and ModGui.close_top():
		get_viewport().set_input_as_handled()
		return
	var code =  Keys.code_of(event)
	for r in runs.duplicate():
		for row: Dictionary in r.keys:
			if int(row.code) == code and r.running():
				r.press(int(row.index), null)
				get_viewport().set_input_as_handled()


static func play(group: String, db: float, pitch: float) -> bool:
	if not live() or not ModContent.sound_exists(group):
		return false
	var s =  Sfx.stream(group)
	if s == null:
		return false
	var a =  current._audio
	if not a.playing:
		a.stream = AudioStreamPolyphonic.new()
		(a.stream as AudioStreamPolyphonic).polyphony = 8
		a.play()
	var pb =  a.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if pb == null:
		return false
	pb.play_stream(s, 0.0, db, pitch)
	return true


static func add_button(mod_id: String, id: String, text: String, icon: String) -> String:
	for b: Dictionary in buttons:
		if b.mod == mod_id and b.id == id:
			b.text = text
			b.icon = icon
			if live():
				current._sync_buttons()
			return ""
	if buttons.size() >= BUTTONS_MAX:
		return Lang.t("主菜单按钮最多 %d 个") % BUTTONS_MAX
	buttons.append({"mod": mod_id, "id": id, "text": text, "icon": icon})
	if live():
		current._sync_buttons()
	return ""


static func remove_button(mod_id: String, id: String) -> void :
	buttons = buttons.filter( func(b: Dictionary) -> bool: return not (b.mod == mod_id and (id == "" or b.id == id)))
	if live():
		current._sync_buttons()


static func set_front(mod_id: String, shown: bool) -> void :
	if shown:
		front_hidden.erase(mod_id)
	else:
		front_hidden[mod_id] = true
	if live():
		var f: Variant = current.menu.get("_front")
		if f is CanvasItem and is_instance_valid(f):
			(f as CanvasItem).visible = front_hidden.is_empty()


func _sync_buttons() -> void :
	if menu == null or not is_instance_valid(menu):
		return
	var anchor =  _menu_column()
	if anchor == null:
		return
	var host =  anchor.get_parent()
	var changed =  not buttons.is_empty()
	for c in host.get_children():
		if c.has_meta("mod_button"):
			host.remove_child(c)
			c.queue_free()
			changed = true
	var at =  anchor.get_index() + 1
	for b: Dictionary in buttons:
		var btn =  anchor.duplicate(Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS) as Button
		btn.name = ("Mod_%s_%s" % [b.mod, b.id]).validate_node_name()
		btn.set_meta("mod_button", true)
		for conn in btn.pressed.get_connections():
			btn.pressed.disconnect(conn.callable)
		var text =  btn.find_child("Text", true, false) as Label
		if text != null:
			text.text = str(b.text)
			text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		else:
			btn.text = str(b.text)
		var icon =  btn.find_child("Icon", true, false) as TextureRect
		if icon != null:
			var tex =  ModGui.texture(str(b.mod), str(b.icon)) if str(b.icon) != "" else null
			if tex != null:
				icon.texture = tex
		var mod_id =  str(b.mod)
		var bid =  str(b.id)
		btn.pressed.connect( func() -> void :
			var r =  ModMenu.run_of(mod_id)
			if r != null:
				r.emit("menu", {"id": bid}))
		host.add_child(btn)
		host.move_child(btn, at)
		at += 1
	if changed and not (host is Container) and menu.has_method("relayout_nav"):
		menu.call("relayout_nav")


func _menu_column() -> Button:
	var ui: Variant = menu.get("_front")
	if not ui is Node or not is_instance_valid(ui):
		return null
	for name in ["Workshop", "Weapons", "Custom", "Settings"]:
		var b =  (ui as Node).find_child(name, true, false) as Button
		if b != null and (b.get_parent() is BoxContainer or b.get_parent().name == &"Nav"):
			return b
	return null
