class_name PropBoard
extends MapProp

const KIND =  "board"
const MAX_CHARS =  240
const MAX_LINES =  12
const MARGIN =  0.07
const LIFT =  0.0015
const PAPER_FRONT =  0.004
const PX =  0.001
const INK =  Color(0.11, 0.1, 0.09)
const SIZES =  [120, 100, 84, 70, 58, 48, 40, 34, 28, 24, 20]
const FIT =  0.94

var text =  ""
var open =  true
var allow =  {}
var owner_key =  ""
var _faces: Array[Label3D] = []
var _area =  Vector2.ZERO


func _setup(id: String) -> void :
	super (id)
	var size: Vector3 = (KINDS[kind] as Dictionary).get("box", (KINDS[KIND] as Dictionary).box)
	_area = Vector2(size.x * 0.93, size.y * 0.87) - Vector2.ONE * MARGIN * 2.0
	if Net.dedicated:
		return
	for side in [1.0, -1.0]:
		var l =  Label3D.new()
		l.font = UIStyle.font(500)
		l.modulate = INK
		l.outline_size = 0
		l.pixel_size = PX
		l.double_sided = false
		l.shaded = true
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = _area.x / PX
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.position = Vector3( - _area.x * 0.5 * side, _area.y * 0.5, side * (size.z * 0.5 + PAPER_FRONT + LIFT))
		if side < 0.0:
			l.rotation.y = PI
		add_child(l)
		_faces.append(l)


static func clean(t: String) -> String:
	var out =  ""
	for ch in t.left(MAX_CHARS * 4 + MAX_LINES * 2):
		var c =  ch.unicode_at(0)
		if c == 13 or (c < 32 and c != 10) or c == 127 or (c >= 8203 and c <= 8207)\
		or (c >= 8234 and c <= 8238) or (c >= 8294 and c <= 8297):
			continue
		out += ch
	var lines =  out.split("\n")
	if lines.size() > MAX_LINES:
		lines = lines.slice(0, MAX_LINES)
	return "\n".join(lines).strip_edges().left(MAX_CHARS)


func set_text(t: String) -> void :
	text = t
	if _faces.is_empty():
		return
	var px =  _fit(t)
	for l in _faces:
		l.text = t
		l.font_size = px


func _fit(t: String) -> int:
	if t == "":
		return SIZES[0]
	var f =  UIStyle.font(500)
	var w =  _area.x / PX
	var h =  _area.y / PX * FIT
	for s in SIZES:
		var sz =  f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, s, -1, 
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE)
		if sz.y <= h:
			return s
	return SIZES[SIZES.size() - 1]


func use_icon() -> String:
	return "edit"


func use(by: Node) -> void :
	var p =  by as Player
	if p != null and p.role == Player.Role.REMOTE:
		NetItems.board_open(p.peer, self)
		return
	var me =  Net.local_id() if Net.active() else 0
	var main =  get_tree().current_scene
	if main != null and main.has_method("open_board"):
		main.call("open_board", self, Net.active() and can_manage(me), roster(me))


static func key_of(peer: int) -> String:
	var uid =  str((RoomRules.members.get(peer, {}) as Dictionary).get("uid", ""))
	return uid if uid != "" else "peer%d" % peer


func can_manage(peer: int) -> bool:
	return not Net.active() or peer == 1 or (owner_key != "" and key_of(peer) == owner_key)


func can_edit(peer: int) -> bool:
	return can_manage(peer) or bool(allow.get(key_of(peer), open))


func roster(peer: int) -> Dictionary:
	var rows: Array = []
	for other in RoomRules.members:
		var id =  int(other)
		if id == peer or id == 1:
			continue
		var key =  key_of(id)
		var fixed =  owner_key != "" and key == owner_key
		rows.append({"peer": id, "name": str((RoomRules.members[other] as Dictionary).get("name", "")), 
			"allow": fixed or bool(allow.get(key, open)), "fixed": fixed})
	return {"open": open, "rows": rows}


func edit(peer: int, t: String, perms: Variant) -> void :
	if not can_edit(peer):
		return
	t = clean(t)
	if Net.active() and t != "" and not Moderation.check(t.replace("\n", " "), MAX_CHARS):
		t = text
	if perms is Dictionary and Net.active() and can_manage(peer):
		open = bool((perms as Dictionary).get("open", open))
		var per: Dictionary = (perms as Dictionary).get("peers", {})
		for other in per:
			var id =  int(other)
			if RoomRules.members.has(id) and id != 1:
				allow[key_of(id)] = bool(per[other])
	if t != text:
		set_text(t)
		NetItems.board_changed(self)


func net_write(w: NetWriter) -> void :
	w.text(text)


func net_read(r: NetReader) -> void :
	var t =  r.text()
	if r.ok:
		set_text(clean(t))
