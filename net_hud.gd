class_name NetHUD
extends CanvasLayer

const MARGIN =  Vector2(24, 18)
const LOS_EVERY =  0.1
const FADE =  0.15
const NAME_NEAR =  20.0
const NAME_FAR =  60.0
const HEAD_LIFT =  0.25
const WORLD_MASK =  1
const BADGE_SCALE =  1.05
const BADGE_GAP =  3.0

var player: Player

var _info: Control
var _names: Control
var _font: Font
var _font_bold: Font
var _seen =  {}
var _alpha =  {}
var _los_t =  0.0
var _info_key =  ""
var _names_live =  true


static func ping_color(ms: float) -> Color:
	if ms < 80.0:
		return Color(0.55, 0.85, 0.5)
	if ms < 160.0:
		return Color(0.95, 0.78, 0.35)
	return Color(0.95, 0.42, 0.35)


func _ready() -> void :
	layer = 85
	process_priority = 110
	_font = UIStyle.font(500)
	_font_bold = UIStyle.font(700)
	_names = Control.new()
	_names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_names.draw.connect(_draw_names)
	add_child(_names)
	_info = Control.new()
	_info.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.draw.connect(_draw_info)
	add_child(_info)


func _process(dt: float) -> void :
	_los_t -= dt
	if _los_t <= 0.0:
		_los_t = LOS_EVERY
		_check_sight()
	var any =  false
	for id in _seen.keys():
		var want =  1.0 if bool(_seen[id]) else 0.0
		_alpha[id] = move_toward(float(_alpha.get(id, 0.0)), want, dt / FADE)
		if float(_alpha[id]) > 0.0:
			any = true
	if any or _names_live:
		_names.queue_redraw()
	_names_live = any
	var key =  _info_text()
	if key != _info_key:
		_info_key = key
		_info.queue_redraw()


func _info_text() -> String:
	var rect =  _info.get_viewport_rect()
	var key =  "%d/%d|%s" % [RoomRules.player_count(), Net.max_players, rect.size]
	if GameSettings.show_ping:
		var ms =  Net.peer_rtt(Net.local_id())
		key += "|%d ms|%s" % [roundi(ms), ping_color(ms)]
	return key


func _others() -> Array:
	var out =  []
	for e in Net.entities.values():
		var np =  e as NetPlayer
		if np == null or not np.alive() or np.owner_id == Net.local_id() or not is_instance_valid(np.player):
			continue
		if np.player.role == Player.Role.LOCAL:
			continue
		out.append(np)
	return out


func _bots() -> Array:
	var out =  []
	if not Match.active():
		return out
	for id in Match.roster:
		var ent =  int((Match.roster[id] as Dictionary).get("ent", 0))
		if ent == 0:
			continue
		var e: NetEntity = Net.entities.get(ent)
		if e == null or not e.alive() or not (e.node is Npc) or not is_instance_valid(e.node):
			continue
		out.append([ent, e.node, int(id)])
	return out


func _head(p: Node3D) -> Vector3:
	var rd: Ragdoll = p.get("ragdoll")
	return rd.part_position("head") + Vector3.UP * HEAD_LIFT


func _check_sight() -> void :
	var cam =  get_viewport().get_camera_3d()
	var live =  {}
	if cam == null or RoomRules.names == RoomRules.Names.HIDDEN:
		_seen.clear()
		return
	var others =  _others()
	var skip: Array[RID] = []
	if player != null and is_instance_valid(player):
		skip.append_array(player.self_rids())
	for np in others:
		skip.append_array((np as NetPlayer).player.self_rids())
	var space =  cam.get_world_3d().direct_space_state
	var from =  cam.global_position
	for np in others:
		var p: Player = (np as NetPlayer).player
		var id =  (np as NetPlayer).id
		live[id] = true
		var head =  _head(p)
		var on =  not cam.is_position_behind(head) and from.distance_to(head) < NAME_FAR
		if on and RoomRules.names == RoomRules.Names.SIGHT:
			on = _clear(space, from, head - Vector3.UP * HEAD_LIFT, skip) or _clear(space, from, p.ragdoll.part_position("chestU"), skip)
		_seen[id] = on
	for b in _bots():
		var npc: Npc = b[1]
		var head =  _head(npc)
		var on =  not cam.is_position_behind(head) and from.distance_to(head) < NAME_FAR
		if on and RoomRules.names == RoomRules.Names.SIGHT:
			var bskip =  skip.duplicate()
			bskip.append_array(npc.ragdoll.rids())
			on = _clear(space, from, head - Vector3.UP * HEAD_LIFT, bskip) or _clear(space, from, npc.ragdoll.part_position("chestU"), bskip)
		live[b[0]] = true
		_seen[b[0]] = on
	for id in _seen.keys():
		if not live.has(id):
			_seen.erase(id)
			_alpha.erase(id)


func _clear(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, skip: Array[RID]) -> bool:
	var q =  PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
	q.exclude = skip
	return space.intersect_ray(q).is_empty()


func _draw_names() -> void :
	if RoomRules.names == RoomRules.Names.HIDDEN:
		return
	var cam =  get_viewport().get_camera_3d()
	if cam == null:
		return
	var rect =  _names.get_viewport_rect()
	for np in _others():
		var e =  np as NetPlayer
		var a =  float(_alpha.get(e.id, 0.0))
		if a <= 0.0:
			continue
		var head =  _head(e.player)
		if cam.is_position_behind(head):
			continue
		var at =  cam.unproject_position(head)
		if Bodycam.current != null and is_instance_valid(Bodycam.current) and cam == Bodycam.current.cam:
			at = Bodycam.current.to_screen(at)
		if not rect.grow(40.0).has_point(at):
			continue
		var d =  cam.global_position.distance_to(head)
		a *= 1.0 - clampf((d - NAME_NEAR) / (NAME_FAR - NAME_NEAR), 0.0, 1.0)
		if a <= 0.01:
			continue
		var size =  int(lerpf(22.0, 15.0, clampf(d / NAME_FAR, 0.0, 1.0)))
		var text =  WordFilter.other(str(Net.peers.get(e.owner_id, {}).get("name", e.peer_name)))
		if text == "":
			continue
		var look =  NetProfile.style_of(Net.peers.get(e.owner_id, {}))
		var bpx =  float(size) * BADGE_SCALE
		var bw =  NetProfile.badges_width(int(look.bd), bpx, BADGE_GAP)
		var w =  _font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var pos =  at + Vector2( - (w + bw) * 0.5, 0.0)
		var dead =  e.player.is_dead()
		var alpha =  (0.6 if dead else 0.92) * a
		NetProfile.draw_badges(_names, Vector2(pos.x, pos.y + bpx * 0.18), int(look.bd), bpx, BADGE_GAP, alpha)
		pos.x += bw
		var team =  Match.team_of(e.owner_id) if Match.active() and Match.teams() else -1
		var tint: Color = Match.team_color(team) if team >= 0 else Color.WHITE
		NetProfile.draw_name(_names, _font_bold, pos, text, size, 0 if dead or team >= 0 else int(look.nc), 
			Color(0.75, 0.75, 0.75) if dead else tint, alpha, Color(0, 0, 0, 0.75 * a))
	for b in _bots():
		var a =  float(_alpha.get(b[0], 0.0))
		if a <= 0.0:
			continue
		var npc: Npc = b[1]
		var head =  _head(npc)
		if cam.is_position_behind(head):
			continue
		var at =  cam.unproject_position(head)
		if Bodycam.current != null and is_instance_valid(Bodycam.current) and cam == Bodycam.current.cam:
			at = Bodycam.current.to_screen(at)
		if not rect.grow(40.0).has_point(at):
			continue
		var d =  cam.global_position.distance_to(head)
		a *= 1.0 - clampf((d - NAME_NEAR) / (NAME_FAR - NAME_NEAR), 0.0, 1.0)
		if a <= 0.01:
			continue
		var size =  int(lerpf(22.0, 15.0, clampf(d / NAME_FAR, 0.0, 1.0)))
		var text =  Match.name_of(int(b[2]))
		var w =  _font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var dead =  Bodies.dead(npc)
		var team =  Match.team_of(int(b[2])) if Match.teams() else -1
		var tint: Color = Match.team_color(team) if team >= 0 else Color.WHITE
		NetProfile.draw_name(_names, _font_bold, at + Vector2( - w * 0.5, 0.0), text, size, 0, 
			Color(0.75, 0.75, 0.75) if dead else tint, (0.6 if dead else 0.92) * a, Color(0, 0, 0, 0.75 * a))


func _draw_info() -> void :
	var rect =  _info.get_viewport_rect()
	var right =  rect.size.x - MARGIN.x
	var y =  MARGIN.y + 22.0
	var count =  "%d/%d" % [RoomRules.player_count(), Net.max_players]
	var size =  22
	var w =  _font_bold.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x =  right - w
	_info.draw_string_outline(_font_bold, Vector2(x, y), count, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.7))
	_info.draw_string(_font_bold, Vector2(x, y), count, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.92))
	_person(Vector2(x - 16.0, y - 8.0))
	if not GameSettings.show_ping:
		return
	var ms =  Net.peer_rtt(Net.local_id())
	var ping =  "%d ms" % roundi(ms)
	var ps =  18
	y += 26.0
	var pw =  _font.get_string_size(ping, HORIZONTAL_ALIGNMENT_LEFT, -1, ps).x
	_info.draw_string_outline(_font, Vector2(right - pw, y), ping, HORIZONTAL_ALIGNMENT_LEFT, -1, ps, 6, Color(0, 0, 0, 0.7))
	_info.draw_string(_font, Vector2(right - pw, y), ping, HORIZONTAL_ALIGNMENT_LEFT, -1, ps, ping_color(ms))


func _person(c: Vector2) -> void :
	var col =  Color(1, 1, 1, 0.92)
	var shade =  Color(0, 0, 0, 0.6)
	_info.draw_circle(c + Vector2(0, -5.5), 5.2, shade)
	_info.draw_circle(c + Vector2(0, -5.5), 4.0, col)
	var body =  PackedVector2Array([c + Vector2(-7.5, 9.5), c + Vector2(-6.5, 2.5), c + Vector2(-3.0, 0.5), 
		c + Vector2(3.0, 0.5), c + Vector2(6.5, 2.5), c + Vector2(7.5, 9.5)])
	var outline =  PackedVector2Array([c + Vector2(-9.0, 10.8), c + Vector2(-8.0, 1.8), c + Vector2(-3.4, -1.0), 
		c + Vector2(3.4, -1.0), c + Vector2(8.0, 1.8), c + Vector2(9.0, 10.8)])
	_info.draw_colored_polygon(outline, shade)
	_info.draw_colored_polygon(body, col)
