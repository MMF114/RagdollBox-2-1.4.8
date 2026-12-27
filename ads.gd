class_name Ads
extends Node

enum Result{REWARDED, SKIPPED, CANCELLED, NO_FILL, FAILED, OFF}

const CFG =  "user://ads.cfg"
const PLUGIN =  "RDB2Ads"
const TEST_UNIT =  "ca-app-pub-3940256099942544/5224354917"
const REWARDED_UNIT =  "ca-app-pub-1034599926078680/5863920244"
const TICKET_SECS =  600
const LOAD_WAIT =  15.0
const SHOW_STUCK =  180.0
const STALE_MS =  3300000
const FAKE_SECS =  5.0
const SEEN_EVERY =  30.0
const CLOCK_SLACK =  60
const PASS_CODES =  [-1, 1, 3, 8, 9]
const SALT =  "rdb2-ads-7f3c91e2-b04d"
const GAME_SCENE =  "res://scenes/main.tscn"
const LEGACY_SLACK =  60
const TOKEN_SECS =  900.0

static var _node: Ads
static var _plugin: Object
static var _cfg: ConfigFile
static var _uid =  ""
static var _gms =  false
static var _started =  false
static var _done =  Callable()
static var _host: Node
static var _rewarded =  false
static var _showing =  false
static var _shown_for =  0.0
static var _waiting =  false
static var _wait_left =  0.0
static var _retried =  false
static var _loaded_at =  0
static var _mute_was =  false
static var _wait_dialog: UIDialog
static var _fake: CanvasLayer
static var _seen_left =  0.0
static var mark_file =  "user://.unlock_mark"
static var legacy_files =  ["user://settings.cfg", "user://loadout.cfg", "user://appearance.cfg", "user://profile.cfg", 
	"user://language.cfg", "user://map.cfg", "user://keys.cfg", "user://identity.cfg", CFG]


static func mode() -> String:
	if OS.is_debug_build():
		var env =  OS.get_environment("RDB2_ADS").strip_edges().to_lower()
		if env == "0" or env == "off":
			return "off"
		if env == "fake":
			return "fake"
	if OS.get_name() == "Android" and Engine.has_singleton(PLUGIN) and _gms_ok():
		return "admob"
	return "off"


static func _gms_ok() -> bool:
	if not _gms:
		var p =  Engine.get_singleton(PLUGIN)
		_gms = p != null and bool(p.call("gms_ok"))
	return _gms


static func available() -> bool:
	return mode() != "off"


static func earns() -> bool:
	if available():
		return false
	if OS.is_debug_build():
		var env =  OS.get_environment("RDB2_ADS").strip_edges().to_lower()
		if env == "play":
			return true
		if env == "0" or env == "off":
			return false
	return OS.has_feature("pc") and DisplayServer.get_name() != "headless"


static func gated() -> bool:
	return available() or earns()


static func play_value(key: String, d: Variant) -> Variant:
	return _conf().get_value("play", key, d)


static func set_play(key: String, v: Variant) -> void :
	_conf().set_value("play", key, v)
	_save()


static func mark_day() -> bool:
	var today =  Time.get_date_string_from_system()
	var last =  str(play_value("day", ""))
	if today <= last:
		return false
	var c =  _conf()
	c.set_value("play", "day", today)
	c.set_value("play", "days", int(c.get_value("play", "days", 0)) + 1)
	_save()
	return true


static func tokens() -> int:
	var earned =  int(PlayClock.total_secs() / TOKEN_SECS) + int(play_value("days", 0))
	return maxi(earned - int(play_value("spent", 0)), 0)


static func next_token_secs() -> float:
	return TOKEN_SECS - fmod(PlayClock.total_secs(), TOKEN_SECS)


static func spend_token(id: String) -> bool:
	if tokens() <= 0:
		return false
	PlayClock.flush()
	var c =  _conf()
	c.set_value("play", "spent", int(c.get_value("play", "spent", 0)) + 1)
	var ids: Array = c.get_value("owned", "ids", [])
	if not ids.has(id):
		ids.append(id)
	c.set_value("owned", "ids", ids)
	_save()
	return true


static func owned_ids() -> Array:
	var out: Array = []
	var raw: Variant = _conf().get_value("owned", "ids", [])
	if raw is Array:
		for x: Variant in raw:
			out.append(str(x))
	out.sort()
	return out


static func merge_owned(ids: Array) -> bool:
	var known =  all_ids()
	var c =  _conf()
	var have: Array = c.get_value("owned", "ids", [])
	var added =  false
	for x: Variant in ids:
		var id =  str(x)
		if known.has(id) and not have.has(id):
			have.append(id)
			added = true
	if added:
		c.set_value("owned", "ids", have)
		_save()
	return added


static func play_state() -> Dictionary:
	PlayClock.flush()
	return {"secs": int(play_value("secs", 0)), "days": int(play_value("days", 0)), 
		"spent": int(play_value("spent", 0)), "day": str(play_value("day", ""))}


static func merge_play(d: Dictionary) -> bool:
	PlayClock.flush()
	var c =  _conf()
	var changed =  false
	for k: String in ["secs", "days", "spent"]:
		var v =  clampi(int(d.get(k, 0)), 0, 1 << 40)
		if v > int(c.get_value("play", k, 0)):
			c.set_value("play", k, v)
			changed = true
	var day =  str(d.get("day", ""))
	if day.length() == 10 and day > str(c.get_value("play", "day", "")) and day <= Time.get_date_string_from_system():
		c.set_value("play", "day", day)
		changed = true
	if changed:
		_save()
		PlayClock._secs = -1.0
	return changed


static func unit() -> String:
	if OS.is_debug_build() or OS.get_environment("RDB2_ADS_TEST") == "1":
		return TEST_UNIT
	return REWARDED_UNIT if REWARDED_UNIT != "" else TEST_UNIT


static func start() -> void :
	adopt_legacy()
	if _started or mode() != "admob":
		return
	_started = true
	_ensure()
	_plugin = Engine.get_singleton(PLUGIN)
	if _plugin == null:
		return
	_plugin.connect("started", _on_started)
	_plugin.connect("consent", _on_consent)
	_plugin.connect("loaded", _on_loaded)
	_plugin.connect("load_failed", _on_load_failed)
	_plugin.connect("rewarded", _on_rewarded)
	_plugin.connect("closed", _on_closed)
	_plugin.connect("show_failed", _on_show_failed)
	_plugin.call("start")


static func _ensure() -> void :
	if is_instance_valid(_node):
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = Ads.new()
	_node.name = "Ads"
	_node.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child.call_deferred(_node)


static func _conf() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		if _cfg.load(CFG) == OK:
			var got =  str(_cfg.get_value("sig", "v", ""))
			if got != _sig(_cfg) and not (_cfg.has_section("legacy") and got == _sig(_cfg, false)):
				_cfg = ConfigFile.new()
				_cfg.set_value("legacy", "checked", -1)
	return _cfg


static func _save() -> void :
	var c =  _conf()
	c.set_value("sig", "v", _sig(c))
	c.save(CFG)


static func _sig(c: ConfigFile, with_legacy =  true) -> String:
	if _uid == "":
		_uid = OS.get_unique_id()
	var ids =  PackedStringArray()
	var raw: Variant = c.get_value("owned", "ids", [])
	if raw is Array:
		for x: Variant in raw:
			ids.append(str(x))
	ids.sort()
	var msg =  "%s|%d|%d|%s" % [_uid, int(c.get_value("ticket", "until", 0)), int(c.get_value("ticket", "seen", 0)), ",".join(ids)]
	if c.has_section("play"):
		msg += "|%d|%s|%d|%d" % [int(c.get_value("play", "secs", 0)), str(c.get_value("play", "day", "")), 
			int(c.get_value("play", "days", 0)), int(c.get_value("play", "spent", 0))]
	if with_legacy and c.has_section("legacy"):
		msg += "|L%d" % int(c.get_value("legacy", "checked", 0))
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, SALT.to_utf8_buffer(), msg.to_utf8_buffer()).hex_encode()


static func _now() -> int:
	return int(Time.get_unix_time_from_system())


static func ticket_left() -> float:
	var c =  _conf()
	var until =  int(c.get_value("ticket", "until", 0))
	if until <= 0:
		return 0.0
	var now =  _now()
	var seen =  int(c.get_value("ticket", "seen", 0))
	var left =  until - now
	if now + CLOCK_SLACK < seen or left <= 0 or left > TICKET_SECS + 5:
		c.set_value("ticket", "until", 0)
		_save()
		return 0.0
	if now > seen:
		c.set_value("ticket", "seen", now)
		_save()
	return float(left)


static func grant_ticket() -> void :
	var c =  _conf()
	var now =  _now()
	c.set_value("ticket", "until", now + TICKET_SECS)
	c.set_value("ticket", "seen", now)
	_save()


static func owns(id: String) -> bool:
	if not gated():
		return true
	if not _conf().has_section_key("legacy", "checked"):
		adopt_legacy()
	var ids: Array = _conf().get_value("owned", "ids", [])
	return ids.has(id)


static func unlock(id: String) -> void :
	var ids: Array = _conf().get_value("owned", "ids", [])
	if not ids.has(id):
		ids.append(id)
	_conf().set_value("owned", "ids", ids)
	_save()


static func all_ids() -> Array:
	var out =  Appearance.ad_ids()
	out.append_array(NetProfile.ad_ids())
	out.append_array(GunSkin.ad_ids())
	return out


static func adopt_legacy() -> bool:
	if not gated():
		return false
	var c =  _conf()
	if c.has_section_key("legacy", "checked"):
		return false
	var before =  _now() - Time.get_ticks_msec() / 1000 - LEGACY_SLACK
	var old =  false
	for f: String in legacy_files:
		if FileAccess.file_exists(f) and FileAccess.get_modified_time(f) < before:
			old = true
			break
	if mark_file != "" and FileAccess.file_exists(mark_file):
		old = false
	elif mark_file != "":
		var m =  FileAccess.open(mark_file, FileAccess.WRITE)
		if m != null:
			m.store_string(str(_now()))
			m.close()
	c.set_value("legacy", "checked", _now())
	if old:
		var ids: Array = c.get_value("owned", "ids", [])
		for id: String in all_ids():
			if not ids.has(id):
				ids.append(id)
		c.set_value("owned", "ids", ids)
	_save()
	return old


static func cli_allowed() -> bool:
	return not available() or OS.is_debug_build() or ticket_left() > 0.0


static func privacy_required() -> bool:
	return _plugin != null and bool(_plugin.call("privacy_required"))


static func show_privacy() -> void :
	if _plugin != null:
		_plugin.call("privacy")


static func in_game() -> bool:
	return _in_game()


static func tag(corner =  true) -> Control:
	var c =  Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if corner:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		c.custom_minimum_size = Vector2(30.0, 0.0)
	var lock =  earns()
	c.draw.connect( func() -> void :
		var at =  Vector2(c.size.x - 20.0, 20.0) if corner else c.size * 0.5
		var ink =  Color(0.92, 0.93, 0.95)
		c.draw_circle(at, 13.0, Color(0.0, 0.0, 0.0, 0.7))
		c.draw_arc(at, 13.0, 0.0, TAU, 24, ink, 2.0, true)
		if lock:
			c.draw_arc(at + Vector2(0.0, -2.5), 3.6, PI, TAU, 10, ink, 2.0, true)
			c.draw_rect(Rect2(at + Vector2(-5.5, -2.5), Vector2(11.0, 8.5)), ink)
			return
		c.draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, -7.0), at + Vector2(-4.0, 7.0), 
			at + Vector2(7.5, 0.0)]), ink))
	return c


static func _in_game() -> bool:
	if Net.active():
		return true
	var tree =  Engine.get_main_loop() as SceneTree
	return tree != null and tree.current_scene != null and tree.current_scene.scene_file_path == GAME_SCENE


static func busy() -> bool:
	return _showing or _waiting or not _done.is_null()


static func play(host: Node, done: Callable) -> void :
	if busy():
		return
	_done = done
	_host = host
	_rewarded = false
	_retried = false
	if _in_game():
		_finish(Result.CANCELLED)
		return
	match mode():
		"fake":
			_ensure()
			_show_fake()
		"admob":
			if _plugin == null:
				start()
			if _plugin == null:
				_finish(Result.NO_FILL)
			elif bool(_plugin.call("is_loaded")) and Time.get_ticks_msec() - _loaded_at < STALE_MS:
				_show_now()
			else:
				if bool(_plugin.call("is_loaded")):
					_plugin.call("drop")
				_wait_for_load()
		_:
			_finish(Result.OFF)


static func _wait_for_load() -> void :
	_waiting = true
	_wait_left = LOAD_WAIT
	_open_wait()
	if _plugin != null and not bool(_plugin.call("can_request")):
		_plugin.call("start")
	_load()


static func _load() -> void :
	if _plugin != null and bool(_plugin.call("is_started")) and bool(_plugin.call("can_request")):
		_plugin.call("load", unit())


static func _show_now() -> void :
	_close_wait()
	_waiting = false
	_showing = true
	_shown_for = 0.0
	_mute(true)
	_plugin.call("show")


static func _finish(r: Result) -> void :
	_close_wait()
	_waiting = false
	_showing = false
	var cb =  _done
	_done = Callable()
	_host = null
	if cb.is_valid():
		cb.call(r)


static func _mute(on: bool) -> void :
	if on:
		_mute_was = AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, true)
	else:
		AudioServer.set_bus_mute(0, _mute_was)


static func _open_wait() -> void :
	_close_wait()
	if not is_instance_valid(_host) or not _host.is_inside_tree():
		return
	_wait_dialog = UIDialog.new("视频广告", 520.0)
	_wait_dialog.text("正在加载广告…", 19, UIStyle.TEXT)
	_wait_dialog.add_button("取消", func() -> void :
		_waiting = false
		_finish(Result.CANCELLED))
	_host.add_child(_wait_dialog)


static func _close_wait() -> void :
	if is_instance_valid(_wait_dialog):
		_wait_dialog.dismiss()
	_wait_dialog = null


static func _on_started(_can: bool) -> void :
	_load()


static func _on_consent(_can: bool) -> void :
	_load()


static func _on_loaded() -> void :
	_loaded_at = Time.get_ticks_msec()
	if _waiting:
		_show_now()


static func _on_load_failed(code: int, msg: String) -> void :
	print("Ads: load failed %d %s" % [code, msg])
	if _waiting:
		_finish(Result.NO_FILL if PASS_CODES.has(code) else Result.FAILED)


static func _on_rewarded() -> void :
	_rewarded = true


static func _on_closed() -> void :
	_mute(false)
	_finish(Result.REWARDED if _rewarded else Result.SKIPPED)
	_load()


static func _on_show_failed(code: int, msg: String) -> void :
	print("Ads: show failed %d %s" % [code, msg])
	_mute(false)
	_showing = false
	if not _retried and not _rewarded:
		_retried = true
		_wait_for_load()
		return
	_finish(Result.REWARDED if _rewarded else Result.FAILED)
	_load()


func _process(dt: float) -> void :
	_seen_left -= dt
	if _seen_left <= 0.0:
		_seen_left = SEEN_EVERY
		ticket_left()
	if _showing and _fake == null:
		_shown_for += dt
		if _shown_for > SHOW_STUCK:
			_mute(false)
			_finish(Result.REWARDED if _rewarded else Result.FAILED)
		return
	if not _waiting:
		return
	_wait_left -= dt
	if _wait_left <= 0.0:
		_waiting = false
		_finish(Result.FAILED)


static func _why(r: Result) -> String:
	if r == Result.SKIPPED:
		return Lang.t("广告没有看完，未获得奖励。")
	if r == Result.NO_FILL:
		return Lang.t("现在没有可播放的广告，请稍后再试。")
	if r == Result.FAILED:
		return Lang.t("广告加载失败。请检查网络连接；如果开启了广告拦截或拦截广告的私人 DNS，请关闭后重试。")
	return ""


static func offer(host: Node, title: String, body: String, done: Callable, note: String = "", nofill_ok: bool = true) -> void :
	if not available():
		done.call(true)
		return
	if _in_game():
		done.call(false)
		return
	if busy() or not is_instance_valid(host):
		return
	var d =  UIDialog.new(title, 600.0)
	d.title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if note != "":
		d.text(note, 18, UIStyle.ACCENT, true)
	d.text(body, 18, UIStyle.TEXT, true)
	d.add_button("观看广告", func() -> void :
		d.dismiss()
		play(host, func(r: Result) -> void :
			if r == Result.REWARDED or r == Result.OFF or (r == Result.NO_FILL and nofill_ok):
				done.call(true)
				return
			var why =  _why(r)
			if why != "" and is_instance_valid(host) and host.is_inside_tree():
				offer(host, title, body, done, why, nofill_ok)
			else:
				done.call(false)), true)
	d.add_button("取消", func() -> void :
		d.dismiss()
		done.call(false))
	host.add_child(d)


static func gate_online(host: Node, then: Callable) -> void :
	if ticket_left() > 0.0 or not available():
		then.call()
		return
	offer(host, Lang.t("联机门票"), 
		Lang.t("观看一段视频广告后，%d 分钟内可以随时进入联机。进入房间后，游戏过程中不会播放广告。") % (TICKET_SECS / 60), 
		func(ok: bool) -> void :
			if ok:
				grant_ticket()
				then.call())


static func gate_mod(host: Node, title: String, then: Callable) -> void :
	offer(host, Lang.t("下载模组"), 
		Lang.t("每下载一个新模组需要观看一段视频广告。看完后开始下载「%s」。") % title, 
		func(ok: bool) -> void :
			if ok:
				then.call())


static func unlock_offer(host: Node, id: String, shown: String, then: Callable) -> void :
	if owns(id):
		then.call()
		return
	if earns():
		_token_offer(host, id, shown, then)
		return
	offer(host, Lang.t("解锁「%s」") % shown, 
		Lang.t("观看一段视频广告即可永久解锁「%s」。") % shown, 
		func(ok: bool) -> void :
			if ok:
				unlock(id)
				then.call(), "", false)


static func _token_offer(host: Node, id: String, shown: String, then: Callable) -> void :
	if not is_instance_valid(host) or not host.is_inside_tree():
		return
	var left =  tokens()
	var d =  UIDialog.new(Lang.t("解锁「%s」") % shown, 600.0)
	d.title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var rule =  Lang.t("在地图里每游玩 %d 分钟获得 1 次解锁机会，每天第一次进入地图游玩再获得 1 次。") % int(TOKEN_SECS / 60.0)
	if left > 0:
		d.text(Lang.t("使用 1 次解锁机会，永久解锁「%s」。") % shown, 18, UIStyle.TEXT, true)
		d.text(Lang.t("剩余解锁机会：%d") % left, 18, UIStyle.ACCENT, true)
		d.text(rule, 16, UIStyle.TEXT_DIM, true)
		d.add_button("解锁", func() -> void :
			d.dismiss()
			if spend_token(id):
				then.call(), true)
		d.add_button("取消", func() -> void : d.dismiss())
	else:
		d.text(Lang.t("没有可用的解锁机会。"), 18, UIStyle.TEXT, true)
		d.text(rule, 18, UIStyle.TEXT, true)
		d.text(Lang.t("距离下一次：%d 分钟") % ceili(next_token_secs() / 60.0), 18, UIStyle.ACCENT, true)
		d.add_button("确定", func() -> void : d.dismiss(), true)
	host.add_child(d)


static func _show_fake() -> void :
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		_finish(Result.FAILED)
		return
	var auto =  OS.get_environment("RDB2_ADS_AUTO").strip_edges().to_lower()
	if auto != "":
		_showing = true
		var out =  Result.REWARDED
		if auto == "skip":
			out = Result.SKIPPED
		elif auto == "fail":
			out = Result.FAILED
		elif auto == "nofill":
			out = Result.NO_FILL
		elif auto == "cancel":
			out = Result.CANCELLED
		tree.create_timer(0.2, true, false, true).timeout.connect( func() -> void : _finish(out))
		return
	_showing = true
	_mute(true)
	_fake = CanvasLayer.new()
	_fake.layer = 128
	_fake.process_mode = Node.PROCESS_MODE_ALWAYS
	var root =  Control.new()
	root.theme = UIStyle.theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_fake.add_child(root)
	var bg =  ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.025)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var center =  CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var col =  VBoxContainer.new()
	col.add_theme_constant_override("separation", 18)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)
	var head =  UIStyle.title("视频广告（测试）", 40)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var count =  UIStyle.label("", 22, UIStyle.TEXT_DIM)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	col.add_child(count)
	var close =  UIStyle.menu_button("关闭", "InkButton")
	close.custom_minimum_size = Vector2(220, 56)
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(close)
	var left =  [FAKE_SECS]
	var tick =  func() -> void :
		count.text = Lang.t("%d 秒后获得奖励") % ceili(left[0]) if left[0] > 0.0 else Lang.t("已获得奖励")
	tick.call()
	var timer =  Timer.new()
	timer.wait_time = 0.25
	timer.autostart = true
	timer.timeout.connect( func() -> void :
		left[0] = maxf(float(left[0]) - 0.25, 0.0)
		if left[0] <= 0.0:
			_rewarded = true
		tick.call())
	root.add_child(timer)
	close.pressed.connect( func() -> void :
		_fake.queue_free()
		_fake = null
		_mute(false)
		_finish(Result.REWARDED if _rewarded else Result.SKIPPED))
	tree.root.add_child(_fake)
	close.grab_focus.call_deferred()
