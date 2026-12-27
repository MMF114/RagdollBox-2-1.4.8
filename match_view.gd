class_name MatchView
extends CanvasLayer

const ORBIT_TIME =  80.0
const SIDE_W =  640
const TEAM_W =  520
const PAD =  22
const ROW_H =  46
const FEED_LIFE =  7.0
const GO_TIME =  1.0
const MARGIN =  Vector2(48, 40)
const SPEC_DELAY =  2.5
const SPEC_BACK =  2.8
const SPEC_UP =  0.55
const SPEC_LOSE =  2.0

var main: Node3D
var player: Player
var weapon_hud: CanvasLayer
var touch: TouchControls

var _cam: Camera3D
var _angle =  0.0
var _orbit =  false
var _seen =  -1
var _state =  -1
var _face_seen =  0
var _feed_seen =  0
var _go_t =  0.0
var _built =  false
var _stale =  false
var _map_name_id =  ""
var _map_name =  ""
var _colors =  {}
var _out_t =  -1.0
var _spec =  0
var _spec_lost =  0.0
var _spec_pos =  Vector3.ZERO
var _spec_live =  false
var _banner: Label
var _kills: FpsKillNotice
var _flash_t =  0.0
var _flash_c =  Color.WHITE
var _tick_seen =  -9
var _phase_seen =  -1
var _infected_seen =  false
var _team_seen =  -2
var _end_heard =  false

var _screen: Control
var _lobby: Control
var _results: Control
var _hud: Control
var _shade: ColorRect
var _title: Label
var _summary: Label
var _teams_box: VBoxContainer
var _settings_box: VBoxContainer
var _start: Button
var _start_note: Label
var _refreshers: Array[Callable] = []
var _host_edit =  false
var _bar: HBoxContainer
var _bar_left: Label
var _bar_mid: Label
var _bar_right: Label
var _bar_left_box: PanelContainer
var _bar_right_box: PanelContainer
var _big: Label
var _note: Label
var _feed: VBoxContainer
var _res_title: Label
var _res_sub: Label
var _res_table: VBoxContainer
var _res_you: HBoxContainer
var _res_back: Label


func _ready() -> void :
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Net.is_client():
		Net.on(Net.Msg.MATCH, Match.on_msg)
		Net.on(Net.Msg.MATCH_MARK, Match.on_mark)
	_cam = Camera3D.new()
	_cam.name = "MatchCamera"
	_cam.fov = 60.0
	_cam.far = 900.0
	main.add_child.call_deferred(_cam)
	_screen = Control.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.theme = UIStyle.theme()
	add_child(_screen)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color(0, 0, 0, 0.0)
	_screen.add_child(_shade)
	_screen.visible = false


func _build() -> void :
	_built = true
	_build_hud()
	_build_lobby()
	_build_results()
	UIStyle.refont(_screen)


func _exit_tree() -> void :
	FpsRules.release()
	if Net.is_client() and Match.on:
		Match.reset()


func _process(dt: float) -> void :
	FpsRules.sync()
	_screen.visible = Match.active()
	if not Match.active():
		if _orbit:
			_set_orbit(false)
		return
	if not _built:
		_build()
	var mine =  Net.local_id()
	var spectating =  not Match.in_play(mine)
	var round_on =  Match.state == Match.State.PLAYING or Match.state == Match.State.BETWEEN
	if round_on and Match.in_play(mine) and Match.out(mine):
		_out_t = maxf(_out_t, 0.0) + dt
	else:
		_out_t = -1.0
	var down =  _out_t >= SPEC_DELAY
	var watching =  round_on and (spectating or down)
	if not watching:
		_spec = 0
	var want_orbit =  Match.state == Match.State.WAITING or Match.state == Match.State.RESULTS or spectating or down
	if want_orbit != _orbit:
		_set_orbit(want_orbit)
	if _orbit:
		_move_cam(dt)
	if Match.state != _state:
		_on_state(_state, Match.state)
		_state = Match.state
	if Match.serial != _seen:
		_seen = Match.serial
		_stale = true
	_apply_face()
	var cursor =  Match.state == Match.State.WAITING or Match.state == Match.State.RESULTS
	if cursor and player != null and player.has_focus():
		player.set_mouse_captured(false)
	_lobby.visible = Match.state == Match.State.WAITING
	_results.visible = Match.state == Match.State.RESULTS
	_hud.visible = Match.state == Match.State.COUNTDOWN or Match.state == Match.State.PLAYING\
	or Match.state == Match.State.BETWEEN
	if _stale and (_lobby.visible or _results.visible):
		_refresh()
	_shade.color.a = 0.25 if cursor else 0.0
	_tick_hud(dt)
	if _results.visible:
		_res_back.text = Lang.t("%d 秒后返回等待") % ceili(Match.left())
	if _start != null and Match.state == Match.State.WAITING:
		var ok =  MatchHost.current != null and MatchHost.current.can_start()
		_start.disabled = not ok
		_start_note.text = "" if ok else Lang.t("人数不足")
	if Match.state == Match.State.WAITING and Match.fps() and _start_note != null:
		if Match.ends_at > 0.0:
			_start_note.text = Lang.t("%d 秒后开始") % ceili(Match.left())
		elif _start == null:
			_start_note.text = Lang.t("等待玩家")
	_tick_sounds()


func _sfx(id: String) -> void :
	if Match.fps():
		UISound.play(id)


func _flash(text: String, c: Color) -> void :
	_banner.text = text
	_font_color(_banner, c)
	_flash_t = 2.2


func _tick_sounds() -> void :
	var mine =  Net.local_id()
	var tick =  -1
	if Match.state == Match.State.COUNTDOWN or (Match.state == Match.State.WAITING and Match.fps() and Match.ends_at > 0.0):
		tick = ceili(Match.left())
	elif Match.state == Match.State.PLAYING and Match.infection() and not Match.infected and Match.infect_at > 0.0:
		tick = ceili(Match.infect_left()) + 100
	if tick != _tick_seen:
		var n =  tick % 100
		if tick >= 0 and n >= 1 and n <= (3 if tick < 100 else 5) and _tick_seen != -9:
			_sfx("fps_tick")
		_tick_seen = tick
	var phase =  Match.live()
	if phase != _phase_seen:
		if phase == Match.State.PLAYING and (_phase_seen == Match.State.COUNTDOWN):
			_sfx("fps_go")
		if phase == Match.State.BETWEEN and Match.in_play(mine):
			var w =  Match.round_winner
			var won =  w != Match.DRAW and (w == Match.team_of(mine) if Match.teams() else w == mine)
			_sfx("fps_round_win" if won else "fps_round_lose")
		_end_heard = phase == Match.State.RESULTS and _end_heard
		_phase_seen = phase
	if Match.state == Match.State.RESULTS and not _end_heard and Match.in_play(mine):
		_end_heard = true
		var w =  Match.winner
		var won =  w != Match.DRAW and (w == Match.team_of(mine) if Match.teams() else w == mine)
		_sfx("fps_win" if won else "fps_lose")
	if Match.infection():
		if Match.infected and not _infected_seen and Match.state == Match.State.PLAYING:
			_sfx("fps_infect")
			_flash(Lang.t("感染开始"), Match.team_color(Match.ZOMBIES))
		_infected_seen = Match.infected
		var team =  Match.team_of(mine)
		if team == Match.ZOMBIES and _team_seen == Match.HUMANS and Match.state == Match.State.PLAYING:
			_sfx("fps_turned")
			_flash(Lang.t("你已被感染"), Match.team_color(Match.ZOMBIES))
		_team_seen = team
	else:
		_infected_seen = false
		_team_seen = -2


func _on_state(from: int, to: int) -> void :
	if (to == Match.State.COUNTDOWN or to == Match.State.PLAYING) and Match.in_play(Net.local_id()) and player != null:
		if not player.has_focus() and not _paused():
			player.set_mouse_captured(true)
	if to == Match.State.WAITING:
		_feed_seen = _top_feed()
		for c in _feed.get_children():
			c.queue_free()


func _paused() -> bool:
	var pause =  main.get_node_or_null("PauseMenu") as PauseMenu
	return pause != null and pause.is_open()


func _set_orbit(on: bool) -> void :
	_orbit = on
	if on:
		_angle = randf() * TAU
		_move_cam(0.0)
		if weapon_hud != null:
			weapon_hud.visible = false
		if touch != null:
			touch.set_lobby(true)
	else:
		if player != null and is_instance_valid(player.camera):
			player.camera.make_current()
		if weapon_hud != null:
			weapon_hud.visible = true
		if touch != null:
			touch.set_lobby(false)
	if player != null:
		player.refresh_fp_hidden()


func _unhandled_input(event: InputEvent) -> void :
	if not _orbit or not _watching() or _paused():
		return
	if event is PadEvent and (Keys.pressed(event, "fire") or Keys.pressed(event, "aim")):
		_cycle(1 if Keys.matches(event, "fire") else -1)
		get_viewport().set_input_as_handled()
		return
	var mb =  event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
		_cycle(1 if mb.button_index == MOUSE_BUTTON_LEFT else -1)
		get_viewport().set_input_as_handled()


func _watching() -> bool:
	if not Match.active() or (Match.state != Match.State.PLAYING and Match.state != Match.State.BETWEEN):
		return false
	var mine =  Net.local_id()
	return not Match.in_play(mine) or _out_t >= SPEC_DELAY


func _spec_list() -> Array:
	var mine =  Net.local_id()
	var mates: Array = []
	var rest: Array = []
	for id in Match.players_in():
		if id == mine or Match.out(id):
			continue
		var n =  Match.body_of(id)
		if n == null or Bodies.dead(n):
			continue
		(mates if Match.allies(mine, id) else rest).append(id)
	mates.sort()
	rest.sort()
	mates.append_array(rest)
	return mates


func _cycle(step: int) -> void :
	var list =  _spec_list()
	list.append(0)
	var at =  list.find(_spec)
	_spec = int(list[posmod(at + step, list.size())]) if at >= 0 else int(list[0])
	_spec_live = false
	_spec_lost = 0.0


func _move_cam(dt: float) -> void :
	if not is_instance_valid(_cam) or not _cam.is_inside_tree():
		return
	if not _cam.current:
		_cam.make_current()
	if _watching() and _follow(dt):
		return
	_spec_live = false
	_angle = fmod(_angle + dt * TAU / ORBIT_TIME, TAU)
	var c =  MatchMaps.center(Match.map_id)
	var r =  MatchMaps.radius(Match.map_id)
	var at =  c + Vector3(cos(_angle) * r * 0.95, r * 0.62 + 6.0, sin(_angle) * r * 0.95)
	_cam.look_at_from_position(at, c + Vector3.UP * 1.5)


func _follow(dt: float) -> bool:
	if _spec == 0 and _out_t >= 0.0 and _out_t < SPEC_DELAY + 0.1:
		var first =  _spec_list()
		_spec = int(first[0]) if not first.is_empty() else 0
	if _spec == 0:
		return false
	var n =  Match.body_of(_spec)
	if n == null or Match.out(_spec) or Bodies.dead(n):
		_spec_lost += dt
		if n == null or _spec_lost >= SPEC_LOSE:
			var list =  _spec_list()
			_spec = int(list[0]) if not list.is_empty() else 0
			_spec_live = false
			_spec_lost = 0.0
			if _spec == 0:
				return false
			n = Match.body_of(_spec)
			if n == null:
				return false
	else:
		_spec_lost = 0.0
	var head =  Bodies.head(n)
	var fwd =  Bodies.view(n)
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.0001 else Vector3.FORWARD
	var want =  head - fwd * SPEC_BACK + Vector3.UP * SPEC_UP
	var q =  PhysicsRayQueryParameters3D.create(head, want)
	q.exclude = Bodies.rids(n)
	var hit =  _cam.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = (hit.position as Vector3) + (head - want).normalized() * 0.25
	_spec_pos = want if not _spec_live else _spec_pos.lerp(want, 1.0 - exp( - dt * 10.0))
	_spec_live = true
	_cam.look_at_from_position(_spec_pos, head + fwd * 3.0 + Vector3.DOWN * 0.25)
	return true


func _apply_face() -> void :
	if player == null:
		return
	var e: Dictionary = Match.roster.get(Net.local_id(), {})
	var face: Array = e.get("face", [0, 0.0])
	if face.size() < 2 or int(face[0]) == _face_seen:
		return
	_face_seen = int(face[0])
	player.yaw = float(face[1])
	player.pitch = 0.0


func _top_feed() -> int:
	return int((Match.feed.back() as Array)[0]) if not Match.feed.is_empty() else 0




func _build_hud() -> void :
	_hud = Control.new()
	_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_hud)
	var top =  CenterContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 14
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(top)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 4)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_bar)
	_bar_left_box = _chip()
	_bar.add_child(_bar_left_box)
	_bar_left = _chip_label(_bar_left_box, 26)
	var mid_box =  _chip()
	_bar.add_child(mid_box)
	_bar_mid = _chip_label(mid_box, 26)
	_bar_mid.custom_minimum_size.x = 110
	_bar_right_box = _chip()
	_bar.add_child(_bar_right_box)
	_bar_right = _chip_label(_bar_right_box, 26)

	_big = UIStyle.label("", 150, Color.WHITE, 800)
	_big.add_theme_font_override("font", UIStyle.display())
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_big.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_big.grow_vertical = Control.GROW_DIRECTION_BOTH
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.offset_top = -260
	_big.offset_bottom = -60
	_outline(_big, 12)
	_hud.add_child(_big)

	_banner = UIStyle.title("", 72)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.offset_top = -230
	_banner.offset_bottom = -110
	_outline(_banner, 10)
	_hud.add_child(_banner)
	_kills = FpsKillNotice.new()
	_hud.add_child(_kills)

	_note = UIStyle.label("", 22, UIStyle.TEXT, 700)
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.offset_top = 74
	_outline(_note, 6)
	_screen.add_child(_note)

	_feed = VBoxContainer.new()
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.offset_top = 92
	_feed.offset_right = -24
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_feed.add_theme_constant_override("separation", 4)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_feed)


func _chip() -> PanelContainer:
	var p =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.045, 0.82)
	sb.border_color = Color(1, 1, 1, 0.1)
	sb.set_border_width_all(1)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _chip_label(box: PanelContainer, size: int) -> Label:
	var l =  UIStyle.label("", size, Color.WHITE, 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


func _tint(box: PanelContainer, c: Color) -> void :
	var sb =  box.get_theme_stylebox("panel") as StyleBoxFlat
	if sb == null:
		return
	var w =  3 if c.a > 0.5 else 1
	if sb.border_color == c and sb.border_width_bottom == w:
		return
	sb.border_color = c
	sb.border_width_bottom = w


func _font_color(l: Label, c: Variant) -> void :
	var id =  l.get_instance_id()
	if _colors.has(id) and typeof(_colors[id]) == typeof(c) and _colors[id] == c:
		return
	_colors[id] = c
	if c == null:
		l.remove_theme_color_override("font_color")
	else:
		l.add_theme_color_override("font_color", c as Color)


func _outline(l: Label, px: int) -> void :
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", px)


func _tick_hud(dt: float) -> void :
	var mine =  Net.local_id()
	var t =  Match.left()
	_bar_mid.text = Match.time_text(t) if Match.ends_at > 0.0 and Match.state == Match.State.PLAYING else (
		"--:--" if Match.state == Match.State.PLAYING or Match.state == Match.State.BETWEEN
		else Match.time_text(float(Match.settings.get("time", 0)) * 60.0))
	if Match.teams():
		_bar_left.text = "%s  %d" % [_side_name(0), Match.team_total(0)]
		_bar_right.text = "%d  %s" % [Match.team_total(1), _side_name(1)]
		_font_color(_bar_left, Match.team_color(0))
		_font_color(_bar_right, Match.team_color(1))
		var team =  Match.team_of(mine)
		_tint(_bar_left_box, Match.team_color(0) if team == 0 else Color(1, 1, 1, 0.1))
		_tint(_bar_right_box, Match.team_color(1) if team == 1 else Color(1, 1, 1, 0.1))
	elif Match.kind() == Match.Kind.GUNGAME:
		var rank =  Match.rank_of(mine)
		var lv =  mini(Match.metric(mine) + 1, Match.GUN_GAME.size())
		_bar_left.text = (Lang.t("第 %d 名") % rank + "  " + Lang.t("等级 %d/%d") % [lv, Match.GUN_GAME.size()])\
		if rank > 0 else Lang.t("观战")
		_font_color(_bar_left, null)
		var at =  Match.level(mine)
		var next =  Lang.t("最后一把") if at >= Match.GUN_GAME.size() - 1 else Loadout.display_name(str(Match.GUN_GAME[at + 1]))
		_bar_right.text = Loadout.display_name(Match.gun_of(mine)) + "  ›  " + next if rank > 0 else ""
		_font_color(_bar_right, null)
		_tint(_bar_left_box, UIStyle.ACCENT)
		_tint(_bar_right_box, Color(1, 1, 1, 0.1))
	else:
		var rank =  Match.rank_of(mine)
		_bar_left.text = (Lang.t("第 %d 名") % rank + "  %d" % Match.metric(mine)) if rank > 0 else Lang.t("观战")
		_font_color(_bar_left, null)
		var r =  Match.ranking()
		var best =  Match.metric(r[0]) if not r.is_empty() else 0
		_bar_right.text = (Lang.t("目标 %d") % Match.target()) if Match.target() > 0 else (Lang.t("最高 %d") % best)
		_font_color(_bar_right, null)
		_tint(_bar_left_box, UIStyle.ACCENT)
		_tint(_bar_right_box, Color(1, 1, 1, 0.1))
	if Match.state == Match.State.COUNTDOWN and Match.left() > 0.0:
		_big.text = str(ceili(Match.left()))
		_big.modulate.a = 1.0
		_go_t = GO_TIME
	elif _go_t > 0.0 and (Match.state == Match.State.COUNTDOWN or Match.state == Match.State.PLAYING):
		_go_t -= dt
		_big.text = Lang.t("开始")
		_big.modulate.a = clampf(_go_t / GO_TIME * 2.0, 0.0, 1.0)
	else:
		_go_t = 0.0
		_big.text = ""
	var spect =  not Match.in_play(mine) and (Match.state == Match.State.PLAYING or Match.state == Match.State.COUNTDOWN)
	var note =  ""
	if Match.infection() and _hud.visible and Match.state == Match.State.PLAYING:
		if not Match.infected and Match.infect_at > 0.0:
			note = Lang.t("感染倒计时 %d") % ceili(Match.infect_left())
		elif Match.team_of(mine) == Match.ZOMBIES:
			note = Lang.t("感染所有人类")
		elif Match.team_of(mine) == Match.HUMANS:
			note = Lang.t("坚持到时间结束")
	if Match.one_life() and _hud.visible:
		note = Lang.t("第 %d 局") % maxi(1, Match.round_no)
		if Match.teams():
			note += "    " + Lang.t("存活 %d : %d") % [Match.alive(0).size(), Match.alive(1).size()]
		else:
			note += "    " + Lang.t("存活 %d") % Match.alive(0).size()
	if _watching() and _orbit:
		var who =  Lang.t("全场") if _spec == 0 else WordFilter.other(Match.name_of(_spec))
		note = Lang.t("观战 · %s") % who + "    " + (Lang.t("%s 切换") % Gamepad.short("fire") if Gamepad.active else (Lang.t("点击屏幕切换") if TouchInput.wanted() else Lang.t("左键切换"))) + ("\n" + note if note != "" else "")
	elif spect:
		note = Lang.t("观战中") + ("\n" + note if note != "" else "")
	_note.text = note
	_tick_banner()
	_tick_feed(dt)


func _tick_banner() -> void :
	if Match.state != Match.State.BETWEEN:
		_flash_t -= get_process_delta_time()
		if _flash_t <= 0.0:
			_banner.text = ""
		_banner.modulate.a = clampf(_flash_t / 0.4, 0.0, 1.0)
		return
	_banner.modulate.a = 1.0
	var w =  Match.round_winner
	var c =  Color.WHITE
	if w == Match.DRAW:
		_banner.text = Lang.t("本局平局")
	elif Match.teams():
		var solo =  Match.members(w)
		var who =  WordFilter.other(Match.name_of(int(solo[0]))) if Match.team_size() == 1 and solo.size() == 1\
		else Lang.t(Match.team_name(w))
		_banner.text = Lang.t("%s 赢下本局") % who
		c = Match.team_color(w)
	else:
		_banner.text = Lang.t("%s 赢下本局") % WordFilter.other(Match.name_of(w))
		c = UIStyle.ACCENT if w == Net.local_id() else Color.WHITE
	_font_color(_banner, c)


func _side_name(team: int) -> String:
	var list =  Match.members(team)
	if Match.team_size() == 1 and list.size() == 1:
		return WordFilter.other(Match.name_of(int(list[0]))).left(14)
	return Lang.t(Match.team_name(team))


func _tick_feed(dt: float) -> void :
	for row in Match.feed:
		var a: Array = row
		if int(a[0]) <= _feed_seen:
			continue
		_feed_seen = int(a[0])
		if Match.state == Match.State.PLAYING or Match.state == Match.State.RESULTS:
			_feed.add_child(_feed_row(a))
			if _my_kill(a):
				NetStats.add_kill()
				Achievements.pvp_kill()
			_feed_sound(a)
	for c in _feed.get_children():
		var life =  float(c.get_meta("life", FEED_LIFE)) - dt
		c.set_meta("life", life)
		(c as Control).modulate.a = clampf(life / 0.6, 0.0, 1.0)
		if life <= 0.0:
			c.queue_free()
	while _feed.get_child_count() > Match.FEED_MAX:
		var old =  _feed.get_child(0)
		_feed.remove_child(old)
		old.queue_free()


func _feed_sound(a: Array) -> void :
	var mine =  Net.local_id()
	var flags =  int(a[4])
	var victim =  int(a[2])
	if Match.state != Match.State.PLAYING:
		return
	var helped: Array = a[5] if a.size() > 5 and a[5] is Array else []
	if Match.fps() and int(a[1]) != mine and victim != mine and helped.has(mine) and flags & (Match.F_TEAM | Match.F_SELF) == 0:
		_kills.assist(WordFilter.other(Match.name_of(victim)), Match.ASSIST_POINTS)
	if int(a[1]) != mine or victim == mine or flags & (Match.F_TEAM | Match.F_SELF) != 0:
		return
	var head =  flags & Match.F_HEAD != 0
	if flags & Match.F_LEVEL != 0:
		_sfx("fps_levelup")
		if Match.fps():
			_flash(Lang.t("升级") + "  " + Loadout.display_name(Match.gun_of(mine)), UIStyle.ACCENT)
	elif head:
		_sfx("fps_headshot")
	else:
		_sfx("fps_kill")
	if Match.fps():
		var melee =  flags & Match.F_MELEE != 0
		var pts =  Match.KILL_POINTS + (Match.HEAD_POINTS if head else 0) + (Match.MELEE_POINTS if melee else 0)
		FpsHitMarker.kill(head)
		_kills.kill(WordFilter.other(Match.name_of(victim)), str(a[3]), head, melee, flags & Match.F_INFECT != 0, pts)


static func _my_kill(a: Array) -> bool:
	var killer =  int(a[1])
	var victim =  int(a[2])
	return killer == Net.local_id() and victim != killer and victim != 0 and not Match.is_bot(victim) and int(a[4]) & (Match.F_TEAM | Match.F_SELF) == 0


func _feed_row(a: Array) -> Control:
	var killer =  int(a[1])
	var victim =  int(a[2])
	var flags =  int(a[4])
	var helped: Array = a[5] if a.size() > 5 and a[5] is Array else []
	var box =  _chip()
	var mine =  Net.local_id()
	if killer == mine or victim == mine or helped.has(mine):
		_tint(box, UIStyle.ACCENT)
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	if killer != 0 and flags & Match.F_SELF == 0:
		line.add_child(_name_label(killer, 19))
		if not helped.is_empty():
			line.add_child(UIStyle.label("+", 17, UIStyle.TEXT_DIM, 600))
			line.add_child(_name_label(int(helped[0]), 17))
	var how =  Match.weapon_name(str(a[3]))
	if flags & Match.F_HEAD != 0:
		how = (how + " · " if how != "" else "") + Lang.t("爆头")
	if flags & Match.F_TEAM != 0:
		how = (how + " · " if how != "" else "") + Lang.t("误伤")
	if flags & Match.F_INFECT != 0:
		how = Lang.t("感染")
	if flags & Match.F_SELF != 0:
		how = Lang.t("自杀")
	elif how == "" and killer == 0:
		how = Lang.t("阵亡")
	var w =  UIStyle.label("[%s]" % how, 17, UIStyle.TEXT_DIM, 600)
	line.add_child(w)
	line.add_child(_name_label(victim, 19))
	box.set_meta("life", FEED_LIFE)
	UIStyle.refont(box)
	return box


func _name_label(peer: int, size: int) -> Label:
	var l =  UIStyle.label(WordFilter.other(Match.name_of(peer)), size, Color.WHITE, 700)
	if Match.teams():
		var t =  Match.team_of(peer)
		if t >= 0:
			l.add_theme_color_override("font_color", Match.team_color(t))
	elif peer == Net.local_id():
		l.add_theme_color_override("font_color", UIStyle.ACCENT)
	return l




func _panel(width: int) -> VBoxContainer:
	var panel =  PanelContainer.new()
	var bg =  StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.035, 0.045, 0.9)
	bg.border_color = Color(1, 1, 1, 0.08)
	bg.set_border_width_all(1)
	bg.set_content_margin_all(PAD)
	panel.add_theme_stylebox_override("panel", bg)
	panel.custom_minimum_size = Vector2(width, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	return col


func _section(text: String) -> Control:
	var box =  VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UIStyle.label(text, 17, UIStyle.TEXT_DIM, 700))
	box.add_child(UIStyle.rule())
	return box


func _build_lobby() -> void :
	_lobby = MarginContainer.new()
	_lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lobby.add_theme_constant_override("margin_left", int(MARGIN.x))
	_lobby.add_theme_constant_override("margin_right", int(MARGIN.x))
	_lobby.add_theme_constant_override("margin_top", int(MARGIN.y))
	_lobby.add_theme_constant_override("margin_bottom", int(MARGIN.y))
	_lobby.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_lobby)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lobby.add_child(col)

	var head =  HBoxContainer.new()
	head.add_theme_constant_override("separation", 22)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_title = UIStyle.title(Lang.t("对战"), 54)
	_outline(_title, 8)
	head.add_child(_title)
	_summary = UIStyle.label("", 26, UIStyle.TEXT, 700)
	_summary.size_flags_vertical = Control.SIZE_SHRINK_END
	_outline(_summary, 6)
	head.add_child(_summary)

	var cols =  HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(cols)
	var left =  _panel(TEAM_W)
	cols.add_child(left.get_parent())
	left.add_child(_section(Lang.t("玩家")))
	var lscroll =  ScrollContainer.new()
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(lscroll)
	_teams_box = VBoxContainer.new()
	_teams_box.add_theme_constant_override("separation", 8)
	_teams_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lscroll.add_child(_teams_box)

	var gap =  Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cols.add_child(gap)

	var right_col =  VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 14)
	right_col.custom_minimum_size = Vector2(SIDE_W, 0)
	cols.add_child(right_col)
	var right =  _panel(SIDE_W)
	right_col.add_child(right.get_parent())
	right.add_child(_section(Lang.t("本局设置")))
	var rscroll =  ScrollContainer.new()
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rscroll)
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 4)
	_settings_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.add_child(_settings_box)
	_host_edit = Net.is_host()
	_build_settings()

	var foot =  HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	right_col.add_child(foot)
	_start_note = UIStyle.label("", 20, UIStyle.TEXT_DIM, 600)
	_start_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_start_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_outline(_start_note, 5)
	foot.add_child(_start_note)
	if Net.is_host():
		_start = UIStyle.menu_button(Lang.t("开始"), "PrimaryButton")
		_start.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_start.custom_minimum_size = Vector2(260, 66)
		_start.pressed.connect( func() -> void :
			if MatchHost.current != null:
				MatchHost.current.start())
		foot.add_child(_start)
	else:
		_start_note.text = Lang.t("等待房主开始")


func _row(title: String, control: Control, enabled =  Callable()) -> Control:
	var row =  PanelContainer.new()
	row.theme_type_variation = "SettingsRow"
	row.custom_minimum_size = Vector2(0, ROW_H)
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	row.add_child(line)
	var name_label =  UIStyle.label(title, 19)
	name_label.custom_minimum_size.x = 112
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(name_label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(control)
	if enabled.is_valid():
		var sync =  func() -> void : row.visible = bool(enabled.call())
		sync.call()
		_refreshers.append(sync)
	return row


func _drop(values: Callable, label_of: Callable, key: String) -> OptionButton:
	var ob =  OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 38)
	ob.add_theme_font_size_override("font_size", 17)
	ob.disabled = not _host_edit
	var shown: Array = []
	ob.item_selected.connect( func(i: int) -> void :
		if _host_edit and i >= 0 and i < shown.size() and MatchHost.current != null:
			MatchHost.current.set_setting(key, shown[i])
		_refresh())
	var sync =  func() -> void :
		var opts: Array = values.call()
		var labels: Array = []
		for v in opts:
			labels.append(str(label_of.call(v)))
		var same =  ob.item_count == labels.size()
		for i in labels.size():
			if same and ob.get_item_text(i) != str(labels[i]):
				same = false
		if not same:
			ob.clear()
			for l in labels:
				ob.add_item(str(l))
		shown.clear()
		shown.append_array(opts)
		var at =  -1
		var cur: Variant = Match.settings.get(key)
		for i in opts.size():
			if str(opts[i]) == str(cur):
				at = i
		if ob.selected != at:
			ob.select(at)
	sync.call()
	_refreshers.append(sync)
	return ob


func _choice(values: Callable, label_of: Callable, key: String) -> Control:
	if Match.fps():
		return _drop(values, label_of, key)
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var sync =  func() -> void :
		var opts: Array = values.call()
		var cur: Variant = Match.settings.get(key)
		while row.get_child_count() > opts.size():
			var gone =  row.get_child(row.get_child_count() - 1)
			row.remove_child(gone)
			gone.queue_free()
		while row.get_child_count() < opts.size():
			var b =  Button.new()
			b.toggle_mode = true
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 38)
			if not _host_edit:
				b.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect( func() -> void :
				var i =  b.get_index()
				var now: Array = values.call()
				if _host_edit and i < now.size() and MatchHost.current != null:
					MatchHost.current.set_setting(key, now[i])
				_refresh())
			row.add_child(b)
		for i in opts.size():
			var b =  row.get_child(i) as Button
			b.text = str(label_of.call(opts[i]))
			b.add_theme_font_size_override("font_size", 17 if opts.size() <= 4 else 15)
			b.set_pressed_no_signal(str(opts[i]) == str(cur))
	sync.call()
	_refreshers.append(sync)
	return row


func _stepper(values: Callable, label_of: Callable, key: String) -> Control:
	if Match.fps():
		return _drop(values, label_of, key)
	var row =  HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var prev =  Button.new()
	prev.text = "‹"
	var next =  Button.new()
	next.text = "›"
	var well =  PanelContainer.new()
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.35)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	well.add_theme_stylebox_override("panel", sb)
	var value =  UIStyle.label("", 19, Color.WHITE, 700)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	well.add_child(value)
	for b: Button in [prev, next]:
		b.custom_minimum_size = Vector2(56, 38)
		b.add_theme_font_size_override("font_size", 22)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.visible = _host_edit
		var step =  -1 if b == prev else 1
		b.pressed.connect( func() -> void :
			var opts: Array = values.call()
			var at =  opts.find(Match.settings.get(key))
			var to =  clampi(at + step, 0, opts.size() - 1)
			if to != at and MatchHost.current != null:
				MatchHost.current.set_setting(key, opts[to])
			_refresh())
	row.add_child(prev)
	row.add_child(well)
	row.add_child(next)
	var sync =  func() -> void :
		var opts: Array = values.call()
		var cur: Variant = Match.settings.get(key)
		var at =  opts.find(cur)
		value.text = str(label_of.call(cur)) if at >= 0 else ""
		prev.disabled = at <= 0
		next.disabled = at < 0 or at >= opts.size() - 1
	sync.call()
	_refreshers.append(sync)
	return row


func _pick(slot: String) -> OptionButton:
	var ob =  OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 38)
	ob.add_theme_font_size_override("font_size", 17)
	var opts: Array = RoomRules.choices(slot)
	for id in opts:
		ob.add_item(RoomRules.choice_name(str(id)))
	ob.disabled = not _host_edit
	ob.item_selected.connect( func(i: int) -> void :
		if not _host_edit or MatchHost.current == null:
			return
		var kit: Dictionary = (Match.settings.get("kit", {}) as Dictionary).duplicate()
		kit[slot] = opts[i]
		MatchHost.current.set_setting("kit", kit))
	_refreshers.append( func() -> void :
		var kit: Dictionary = Match.settings.get("kit", {})
		var at =  opts.find(str(kit.get(slot, "")))
		if at >= 0 and ob.selected != at:
			ob.select(at))
	return ob


func _build_settings() -> void :
	var s =  _settings_box
	s.add_child(_row(Lang.t("玩法"), _choice( func() -> Array: return Match.SANDBOX_KINDS, 
		func(v: Variant) -> String: return Lang.t(Match.kind_name(int(v))), "kind"), 
		func() -> bool: return not Match.fps()))
	s.add_child(_row(Lang.t("模式"), _choice( func() -> Array: return MatchMaps.formats(Match.map_id), 
		func(v: Variant) -> String: return Lang.t(str(Match.FORMAT_NAMES.get(str(v), str(v)))), "format"), 
		func() -> bool: return not Match.fps() and not Match.SOLO_KINDS.has(Match.kind()) and not Match.infection()))
	s.add_child(_row(Lang.t("机器人"), _choice( func() -> Array: return [true, false], 
		func(v: Variant) -> String: return Lang.t("补位") if bool(v) else Lang.t("关"), "bots")))
	s.add_child(_row(Lang.t("人数"), _stepper( func() -> Array: return Match.BOT_FILLS, 
		func(v: Variant) -> String: return Lang.t("%d 人") % int(v), "bot_fill"), 
		func() -> bool: return ( not Match.teams() or Match.infection()) and bool(Match.settings.get("bots", false))))
	s.add_child(_row(Lang.t("难度"), _choice( func() -> Array: return [0, 1, 2], 
		func(v: Variant) -> String: return Lang.t(Match.BOT_LEVELS[int(v)]), "bot_level"), 
		func() -> bool: return bool(Match.settings.get("bots", false))))
	s.add_child(_row(Lang.t("目标胜局"), _stepper( func() -> Array: return Match.ROUND_TARGETS, 
		func(v: Variant) -> String: return Lang.t("%d 局") % int(v), "target"), 
		func() -> bool: return Match.one_life()))
	s.add_child(_row(Lang.t("目标分数"), _stepper( func() -> Array: return Match.SCORE_TARGETS, 
		func(v: Variant) -> String: return Lang.t("不限") if int(v) == 0 else str(v), "target"), 
		func() -> bool: return Match.kind() == Match.Kind.SCORE))
	s.add_child(_row(Lang.t("目标击杀"), _stepper( func() -> Array: return Match.FFA_TARGETS, 
		func(v: Variant) -> String: return Lang.t("不限") if int(v) == 0 else str(v), "target"), 
		func() -> bool: return Match.kind() == Match.Kind.FFA))
	s.add_child(_row(Lang.t("每局时间"), _stepper( func() -> Array: return Match.ROUND_TIMES, 
		func(v: Variant) -> String: return Lang.t("不限") if int(v) == 0 else (Lang.t("%d 分钟") % int(v)), "time"), 
		func() -> bool: return Match.one_life()))
	s.add_child(_row(Lang.t("时间"), _stepper( func() -> Array: return Match.times(Match.kind()), 
		func(v: Variant) -> String: return Lang.t("不限") if int(v) == 0 else (Lang.t("%d 分钟") % int(v)), "time"), 
		func() -> bool: return not Match.one_life()))
	s.add_child(_row(Lang.t("感染倒计时"), _stepper( func() -> Array: return Match.INFECT_DELAYS, 
		func(v: Variant) -> String: return "%d s" % int(v), "infect"), 
		func() -> bool: return Match.infection()))
	s.add_child(_row(Lang.t("重生等待"), _stepper( func() -> Array: return Match.RESPAWNS, 
		func(v: Variant) -> String: return "%d s" % int(v), "respawn"), 
		func() -> bool: return not Match.one_life()))
	s.add_child(_row(Lang.t("重生位置"), _choice( func() -> Array: return ["random", "side"], 
		func(v: Variant) -> String: return Lang.t("随机") if str(v) == "random" else Lang.t("阵营"), "spawn"), 
		func() -> bool: return Match.teams() and MatchMaps.random_ok(Match.map_id) and not Match.one_life()\
		and not Match.infection()))
	s.add_child(_row(Lang.t("友军伤害"), _choice( func() -> Array: return [false, true], 
		func(v: Variant) -> String: return Lang.t("开") if bool(v) else Lang.t("关"), "ff"), 
		func() -> bool: return Match.teams() and not Match.infection()))
	s.add_child(_row(Lang.t("倒计时"), _stepper( func() -> Array: return Match.COUNTDOWNS, 
		func(v: Variant) -> String: return "%d s" % int(v), "countdown")))
	s.add_child(_row(Lang.t("护甲"), _choice( func() -> Array: return [true, false], 
		func(v: Variant) -> String: return Lang.t("允许") if bool(v) else Lang.t("禁止"), "armor")))
	s.add_child(_row(Lang.t("武器"), _choice( func() -> Array: return [Match.KIT_RANDOM, Match.KIT_OWN, Match.KIT_ROOM] if Match.fps() else [Match.KIT_OWN, Match.KIT_ROOM, Match.KIT_RANDOM], 
		func(v: Variant) -> String: return Lang.t(Match.KIT_MODES[int(v)]), "kit_mode"), 
		func() -> bool: return Match.kind() != Match.Kind.GUNGAME))
	s.add_child(_row(Lang.t("配件"), _choice( func() -> Array: return [RoomRules.Attach.RANDOM, RoomRules.Attach.NONE, RoomRules.Attach.OWN], 
		func(v: Variant) -> String: return Lang.t(RoomRules.ATTACH_MODES[int(v)]), "attach")))
	for slot in RoomRules.KIT_SLOTS:
		var key =  str(slot)
		s.add_child(_row(Lang.t(str(RoomRules.KIT_NAMES[key])), _pick(key), 
			func() -> bool: return int(Match.settings.get("kit_mode", 0)) == 1 and Match.kind() != Match.Kind.GUNGAME))


func _refresh() -> void :
	_stale = false
	for r in _refreshers:
		r.call()
	if _map_name_id != Match.map_id or _map_name == "":
		_map_name_id = Match.map_id
		_map_name = str(MapCatalog.find(Match.map_id).get("name", Match.map_id))
	var fmt =  "" if Match.SOLO_KINDS.has(Match.kind()) or Match.infection()\
	else Lang.t(str(Match.FORMAT_NAMES.get(Match.format(), ""))) + " · "
	_summary.text = "%s · %s%s" % [Lang.t(_map_name), fmt, Lang.t(Match.kind_name(Match.kind()))]
	_title.text = Lang.t("FPS") if Match.fps() else Lang.t("对战")
	_rebuild_teams()
	if Match.state == Match.State.RESULTS:
		_fill_results()


func _rebuild_teams() -> void :
	for c in _teams_box.get_children():
		_teams_box.remove_child(c)
		c.queue_free()
	var mine =  Net.local_id()
	if Match.teams() and not Match.infection():
		var size =  Match.team_size()
		var row =  HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_teams_box.add_child(row)
		for t in 2:
			var col =  VBoxContainer.new()
			col.add_theme_constant_override("separation", 6)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(col)
			var list =  Match.members(t)
			list.sort()
			var head =  UIStyle.label("%s  %d/%d" % [Lang.t(Match.team_name(t)), list.size(), size], 22, 
				Match.team_color(t), 800)
			col.add_child(head)
			for i in size:
				col.add_child(_slot(int(list[i]) if i < list.size() else 0, Match.team_color(t)))
			if Match.team_of(mine) != t and Match.humans(t).size() < size:
				var join =  Button.new()
				join.text = Lang.t("加入")
				join.custom_minimum_size = Vector2(0, 40)
				var team =  t
				join.pressed.connect( func() -> void : Match.wish_team(team))
				col.add_child(join)
	else:
		var list =  Match.players_in()
		list.sort()
		_teams_box.add_child(UIStyle.label("%s  %d/%d" % [Lang.t("玩家"), list.size(), Match.team_size()], 22, 
			Color.WHITE, 800))
		for peer in list:
			_teams_box.add_child(_slot(int(peer), Match.team_color(Match.team_of(int(peer))) if Match.infection() else UIStyle.ACCENT))
		if Match.team_of(mine) != 0:
			var join =  Button.new()
			join.text = Lang.t("加入")
			join.custom_minimum_size = Vector2(0, 40)
			join.pressed.connect( func() -> void : Match.wish_team(0))
			_teams_box.add_child(join)
	var watch =  Match.members(Match.SPECTATOR)
	watch.sort()
	var gap =  Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	_teams_box.add_child(gap)
	_teams_box.add_child(UIStyle.label("%s  %d" % [Lang.t("观战"), watch.size()], 20, UIStyle.TEXT_DIM, 700))
	for peer in watch:
		_teams_box.add_child(_slot(int(peer), Color(1, 1, 1, 0.2)))
	if Match.in_play(mine):
		var leave =  Button.new()
		leave.text = Lang.t("观战")
		leave.custom_minimum_size = Vector2(0, 40)
		leave.pressed.connect( func() -> void : Match.wish_team(Match.SPECTATOR))
		_teams_box.add_child(leave)
	UIStyle.refont(_teams_box)


func _slot(peer: int, edge: Color) -> Control:
	var p =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.05) if peer != 0 else Color(1, 1, 1, 0.015)
	sb.border_color = edge if peer != 0 else Color(1, 1, 1, 0.06)
	sb.border_width_left = 4
	sb.content_margin_left = 14
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(0, 42)
	var line =  HBoxContainer.new()
	p.add_child(line)
	var text =  WordFilter.other(Match.name_of(peer)) if peer != 0 else Lang.t("空位")
	var l =  UIStyle.label(text, 19, Color.WHITE if peer != 0 else UIStyle.TEXT_DIM, 700 if peer != 0 else 400)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if peer == Net.local_id():
		l.add_theme_color_override("font_color", UIStyle.ACCENT)
	line.add_child(l)
	if peer == 1:
		line.add_child(UIStyle.label(Lang.t("房主"), 15, UIStyle.TEXT_DIM, 600))
	elif Match.is_bot(peer):
		l.add_theme_color_override("font_color", UIStyle.TEXT_DIM)
		line.add_child(UIStyle.label(Lang.t(Match.BOT_LEVELS[int(Match.settings.get("bot_level", 1))]), 15, 
			UIStyle.TEXT_DIM, 600))
	return p




func _build_results() -> void :
	_results = CenterContainer.new()
	_results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_results.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_results)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size = Vector2(980, 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_results.add_child(col)
	_res_title = UIStyle.title("", 76)
	_res_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(_res_title, 10)
	col.add_child(_res_title)
	_res_sub = UIStyle.label("", 24, UIStyle.TEXT, 600)
	_res_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(_res_sub, 6)
	col.add_child(_res_sub)
	var board =  _panel(980)
	var board_panel =  board.get_parent() as Control
	board_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(board_panel)
	_res_table = VBoxContainer.new()
	_res_table.add_theme_constant_override("separation", 3)
	board.add_child(_res_table)
	_res_you = HBoxContainer.new()
	_res_you.add_theme_constant_override("separation", 10)
	_res_you.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_res_you)
	_res_back = UIStyle.label("", 18, UIStyle.TEXT_DIM, 500)
	_res_back.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(_res_back, 5)
	col.add_child(_res_back)


func _fill_results() -> void :
	var mine =  Net.local_id()
	var w =  Match.winner
	var won =  false
	if Match.teams():
		if w == Match.DRAW:
			_res_title.text = Lang.t("平局")
			_res_title.add_theme_color_override("font_color", Color.WHITE)
		else:
			var solo =  Match.members(w)
			if Match.team_size() == 1 and solo.size() == 1:
				_res_title.text = Lang.t("%s 获胜") % WordFilter.other(Match.name_of(int(solo[0])))
			else:
				_res_title.text = Lang.t("%s获胜") % Lang.t(Match.team_name(w))
			_res_title.add_theme_color_override("font_color", Match.team_color(w))
			won = Match.team_of(mine) == w
		_res_sub.text = "%s %d  :  %d %s" % [Lang.t(Match.team_name(0)), Match.team_total(0), Match.team_total(1), 
			Lang.t(Match.team_name(1))]
	else:
		if w == Match.DRAW or not Match.roster.has(w):
			_res_title.text = Lang.t("平局")
		else:
			_res_title.text = Lang.t("%s 获胜") % WordFilter.other(Match.name_of(w))
			won = w == mine
		_res_title.add_theme_color_override("font_color", UIStyle.ACCENT if won else Color.WHITE)
		_res_sub.text = ""
	if Match.in_play(mine) and w != Match.DRAW:
		_res_sub.text = (Lang.t("胜利") if won else Lang.t("失败")) + ("   " + _res_sub.text if _res_sub.text != "" else "")
	for c in _res_table.get_children():
		_res_table.remove_child(c)
		c.queue_free()
	var last =  Match.metric_key()
	var last_name =  Lang.t(Match.metric_name())
	_res_table.add_child(_table_row(["#", Lang.t("玩家"), Lang.t("击杀"), Lang.t("助攻"), Lang.t("死亡"), last_name], true, -2, 
		false))
	var order =  Match.ranking()
	for i in order.size():
		var peer =  int(order[i])
		var e: Dictionary = Match.roster[peer]
		_res_table.add_child(_table_row([str(i + 1), WordFilter.other(Match.name_of(peer)), str(e.get("kills", 0)), 
			str(e.get("assists", 0)), str(e.get("deaths", 0)), _last_cell(e, last)], false, Match.team_of(peer), peer == mine))
	for c in _res_you.get_children():
		_res_you.remove_child(c)
		c.queue_free()
	if Match.in_play(mine):
		var e: Dictionary = Match.roster[mine]
		for pair in [[Lang.t("名次"), "%d / %d" % [Match.rank_of(mine), order.size()]], [Lang.t("击杀"), str(e.get("kills", 0))], 
				[Lang.t("助攻"), str(e.get("assists", 0))], [Lang.t("死亡"), str(e.get("deaths", 0))], 
				[last_name, _last_cell(e, last)]]:
			_res_you.add_child(_stat(str(pair[0]), str(pair[1])))
	UIStyle.refont(_results)


static func _last_cell(e: Dictionary, key: String) -> String:
	if key == "lvl":
		return "%d/%d" % [mini(int(e.get("lvl", 0)) + 1, Match.GUN_GAME.size()), Match.GUN_GAME.size()]
	return str(e.get(key, 0))


func _table_row(cells: Array, head: bool, team: int, you: bool) -> Control:
	var p =  PanelContainer.new()
	var sb =  StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.0 if head else (0.09 if you else 0.035))
	sb.border_color = Match.team_color(team) if team >= 0 and Match.teams() else (UIStyle.ACCENT if you else Color(0, 0, 0, 0))
	sb.border_width_left = 4 if not head else 0
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	var line =  HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	p.add_child(line)
	var widths =  [60, 0, 110, 110, 110, 140]
	for i in cells.size():
		var l =  UIStyle.label(str(cells[i]), 17 if head else 21, UIStyle.TEXT_DIM if head else Color.WHITE, 600 if head else 700)
		if you and not head:
			l.add_theme_color_override("font_color", UIStyle.ACCENT)
		if int(widths[i]) > 0:
			l.custom_minimum_size.x = int(widths[i])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if i > 1 else HORIZONTAL_ALIGNMENT_LEFT
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(l)
	return p


func _stat(key: String, value: String) -> Control:
	var p =  _chip()
	p.custom_minimum_size = Vector2(180, 0)
	var v =  VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	var a =  UIStyle.label(key, 16, UIStyle.TEXT_DIM, 600)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(a)
	var b =  UIStyle.label(value, 32, Color.WHITE, 800)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	return p
