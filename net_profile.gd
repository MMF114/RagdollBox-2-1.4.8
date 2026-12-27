class_name NetProfile
extends Node

class Events extends RefCounted:
	signal changed

enum {ADMIN, STAFF, CREATOR, NEW, STREAK7, DAYS7, DAYS30, DAYS128, DAYS356, FAME, KILLS13, KILLS100, KILLS1000}
enum Fx{PLAIN, BOLD, NEON, HIGHLIGHT, WAVE, PULSE, SPIN, SHAKE, GLITCH}
enum State{IDLE, BUSY, OK, FAILED, KEY}

const CFG =  "user://profile.cfg"
const API_KEY_PEM =  "-----BEGIN PUBLIC KEY-----\nMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAvcClHIOk3CjfAp04/jx7\noL440h4Fc9wQWAXHe5r10l3s2UxJFoasL8e3MzgxblXMFqKj7hJfMaBoYsTnz4Cd\n4tzU8Wh3e6QuMuvhm3FTDLR5xqpF4L+cgUyhjdTqOodX3dnamSaerQ6GcwvT75+Z\nsPbCRx0hjIRa1ixyZGZXHPgFTDZmUTzsK1f9kGDbj0B21uFcC2u8WUQfq0Op+Amb\nDtv5WHKee/0Kma08TLssNQao/qsafJMm6Fji8HIL5kjdDrqUG9PZGoE0CPIu7/x3\nz9KaB93nqCQ/6upRuP0xMaQ2ItBuCMg2zLSOXCvQfHaWVPLQQ2ioe0LPX1geG/ok\npQIDAQAB\n-----END PUBLIC KEY-----"
const REFRESH_SECS =  1800
const RENEW_BEFORE =  86400
const TIMEOUT =  12.0
const KEY_BITS =  2048
const SIGN_PREFIX =  "rdb2-profile|"
const TICKET_MAX =  2000
const PUB_MAX =  1200
const ICON_DIR =  "res://resources/ui/badges/"

const BADGE_IDS =  ["admin", "staff", "creator", "new", "streak7", "days7", "days30", "days128", "days356", "fame", 
	"kills13", "kills100", "kills1000"]
const BADGE_NAMES =  ["管理员", "工作人员", "地图创作者", "新玩家", "连续 7 天", "7 天", "30 天", "128 天", "356 天", "知名社区创作者", 
	"杀手", "死神", "阎王"]
const ALL_BITS =  (1 << 13) - 1
const SHOW_ORDER =  [ADMIN, STAFF, FAME, CREATOR, KILLS1000, KILLS100, KILLS13, DAYS356, DAYS128, DAYS30, DAYS7, STREAK7, NEW]
const DAY_TIERS =  [DAYS356, DAYS128, DAYS30, DAYS7]
const KILL_TIERS =  [KILLS1000, KILLS100, KILLS13]
const TIERS =  [DAY_TIERS, KILL_TIERS, [FAME, CREATOR]]
const SHOW_MAX =  3

const COLORS =  [Color(0, 0, 0, 0), Color("f2f3f5"), Color("ff5a5a"), Color("ff9a3c"), Color("ffd24a"), 
	Color("b8f04a"), Color("4cdb6e"), Color("3fe0d0"), Color("4fc3ff"), Color("7a94ff"), Color("b682ff"), 
	Color("ff7ac8"), Color("a8adb5"), Color(0, 0, 0, 0), Color("ff7a1f"), Color("37c8ff"), Color("8fd8ff"), 
	Color("ff8fc8")]
const COLOR_NAMES =  ["默认", "白", "红", "橙", "金", "黄绿", "绿", "青", "天蓝", "蓝", "紫", "粉", "灰", "彩虹", 
	"熔岩", "极光", "冰川", "樱花"]
const RAINBOW =  13
const GRADS =  {
	14: [Color("ff2d1a"), Color("ff7a1f"), Color("ffd84a")], 
	15: [Color("3cf0a0"), Color("37c8ff"), Color("b06bff")], 
	16: [Color("ffffff"), Color("8fd8ff"), Color("3d7bff")], 
	17: [Color("ffe3f1"), Color("ff8fc8"), Color("d65cff")], 
}
const FX_NAMES =  ["普通", "粗体", "霓虹", "高亮", "波浪", "脉冲", "旋风", "震动", "故障"]
const STAFF_BITS =  (1 << ADMIN) | (1 << STAFF)
const AD =  1 << 20
const COLOR_NEED =  [0, 0, 0, 0, 0, 1 << DAYS7, 0, 1 << DAYS7, 0, 1 << STREAK7, 1 << STREAK7, 1 << DAYS7, 0, 
	(1 << DAYS30) | (1 << CREATOR), AD, AD, AD, AD]
const FX_NEED =  [0, 0, 1 << STREAK7, 0, 1 << DAYS7, 1 << DAYS7, AD, AD, AD]
const GLITCH_EDGE =  Color("ff2fd2")
const RAINBOW_SAT =  0.62
const RAINBOW_HZ =  0.12

static var events =  Events.new()
static var state =  State.IDLE
static var name_color =  0
static var chat_color =  0
static var chat_fx =  0
static var hidden =  0
static var ticket =  ""
static var info =  {}
static var fetched =  0
static var link_error =  ""

static var _node: NetProfile
static var _loaded =  false
static var _key: CryptoKey
static var _pub =  ""
static var _api_key: CryptoKey
static var _icons =  {}

var _task =  -1
var _made: CryptoKey


static func start() -> void :
	load_prefs()
	if is_instance_valid(_node) or not enabled():
		return
	var tree =  Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_node = NetProfile.new()
	_node.name = "NetProfile"
	tree.root.add_child.call_deferred(_node)


static func enabled() -> bool:
	var env =  OS.get_environment("RDB2_PROFILE").strip_edges()
	if env == "1":
		return true
	return env != "0" and not Net.dedicated and DisplayServer.get_name() != "headless"


static func load_prefs() -> void :
	if _loaded:
		return
	_loaded = true
	var cfg =  ConfigFile.new()
	cfg.load(CFG)
	name_color = clean_color(int(cfg.get_value("look", "name_color", 0)))
	chat_color = clean_color(int(cfg.get_value("look", "chat_color", 0)))
	chat_fx = clean_fx(int(cfg.get_value("look", "chat_fx", 0)))
	hidden = int(cfg.get_value("look", "hidden", 0)) & ALL_BITS
	ticket = str(cfg.get_value("badge", "ticket", ""))
	var i: Variant = cfg.get_value("badge", "info", {})
	info = i if i is Dictionary else {}
	fetched = int(cfg.get_value("badge", "fetched", 0))
	_load_key()


static func save_prefs() -> void :
	var cfg =  ConfigFile.new()
	cfg.set_value("look", "name_color", name_color)
	cfg.set_value("look", "chat_color", chat_color)
	cfg.set_value("look", "chat_fx", chat_fx)
	cfg.set_value("look", "hidden", hidden)
	cfg.set_value("badge", "ticket", ticket)
	cfg.set_value("badge", "info", info)
	cfg.set_value("badge", "fetched", fetched)
	cfg.save(CFG)


static func set_look(nc: int, cc: int, fx: int, hide: int) -> void :
	name_color = clean_color(nc)
	chat_color = clean_color(cc)
	chat_fx = clean_fx(fx)
	hidden = hide & ALL_BITS
	save_prefs()
	events.changed.emit()
	push_live()


static func clean_color(i: int) -> int:
	return i if i >= 0 and i < COLORS.size() else 0


static func clean_fx(i: int) -> int:
	return i if i >= 0 and i < FX_NAMES.size() else 0


static func color_open(i: int, bits: int) -> bool:
	i = clean_color(i)
	var need =  int(COLOR_NEED[i])
	if need == AD:
		return bits & (AD | STAFF_BITS) != 0 or Ads.owns(color_key(i))
	return need == 0 or bits & (need | STAFF_BITS) != 0


static func fx_open(i: int, bits: int) -> bool:
	i = clean_fx(i)
	var need =  int(FX_NEED[i])
	if need == AD:
		return bits & (AD | STAFF_BITS) != 0 or Ads.owns(fx_key(i))
	return need == 0 or bits & (need | STAFF_BITS) != 0


static func ad_ids() -> Array:
	var out =  []
	for i in COLOR_NEED.size():
		if int(COLOR_NEED[i]) == AD:
			out.append(color_key(i))
	for i in FX_NEED.size():
		if int(FX_NEED[i]) == AD:
			out.append(fx_key(i))
	return out


static func color_key(i: int) -> String:
	return "color_%d" % i


static func fx_key(i: int) -> String:
	return "fx_%d" % i


static func worn_color(i: int) -> int:
	return 0 if color_ad_locked(i) else clean_color(i)


static func worn_fx(i: int) -> int:
	return 0 if fx_ad_locked(i) else clean_fx(i)


static func color_ad_locked(i: int) -> bool:
	return int(COLOR_NEED[clean_color(i)]) == AD and not color_open(i, earned())


static func fx_ad_locked(i: int) -> bool:
	return int(FX_NEED[clean_fx(i)]) == AD and not fx_open(i, earned())


static func allowed_color(i: int, bits: int) -> int:
	i = clean_color(i)
	return i if color_open(i, bits) else 0


static func allowed_fx(i: int, bits: int) -> int:
	i = clean_fx(i)
	return i if fx_open(i, bits) else 0


static func live_name_color() -> int:
	return allowed_color(name_color, earned())


static func live_chat_color() -> int:
	return allowed_color(chat_color, earned())


static func live_fx() -> int:
	return allowed_fx(chat_fx, earned())


static func need_text(need: int) -> String:
	if need == AD:
		return Lang.t("使用解锁机会解锁") if Ads.earns() else Lang.t("观看视频广告解锁")
	var names =  PackedStringArray()
	for b in SHOW_ORDER:
		if need & (1 << b) != 0:
			names.append(badge_name(b))
	return Lang.t("需要徽章：%s") % Lang.t(" 或 ").join(names)


static func earned() -> int:
	return int(info.get("badges", 0)) & ALL_BITS if ticket != "" else 0


static func player_id() -> String:
	var raw =  str(info.get("id", ""))
	if raw == "":
		raw = NetStats.id()
	raw = raw.left(12).to_upper()
	return "%s %s %s" % [raw.substr(0, 4), raw.substr(4, 4), raw.substr(8, 4)]


static func has_key() -> bool:
	return _key != null and _pub != ""


static func _load_key() -> void :
	if _key != null:
		return
	var cfg =  ConfigFile.new()
	cfg.load(Net.IDENTITY)
	var pem =  str(cfg.get_value("net", "badge_key", ""))
	if pem == "":
		return
	var k =  CryptoKey.new()
	if k.load_from_string(pem, false) == OK:
		_key = k
		_pub = k.save_to_string(true).strip_edges()


static func _store_key(k: CryptoKey) -> void :
	var cfg =  ConfigFile.new()
	cfg.load(Net.IDENTITY)
	cfg.set_value("net", "badge_key", k.save_to_string(false))
	cfg.save(Net.IDENTITY)
	_key = k
	_pub = k.save_to_string(true).strip_edges()


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	if has_key():
		refresh()
	else:
		_task = WorkerThreadPool.add_task(_make_key)


func _make_key() -> void :
	_made = Crypto.new().generate_rsa(KEY_BITS)


func _process(_dt: float) -> void :
	if _task < 0 or not WorkerThreadPool.is_task_completed(_task):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if _made != null and not has_key():
		NetProfile._store_key(_made)
	_made = null
	refresh(true)
	push_live()


static func refresh(force: bool = false) -> void :
	if not is_instance_valid(_node) or state == State.BUSY or not has_key():
		return
	var now =  int(Time.get_unix_time_from_system())
	if not force and ticket != "" and now - fetched < REFRESH_SECS and int(info.get("exp", 0)) - now > RENEW_BEFORE:
		return
	_post("/rdb2/badge", {}, func(code: int, d: Dictionary) -> void :
		_take(code, d))


static func link(code: String) -> void :
	if not is_instance_valid(_node) or state == State.BUSY or not has_key():
		return
	link_error = ""
	_post("/rdb2/badge/link", {"code": code.strip_edges().to_upper()}, func(code_: int, d: Dictionary) -> void :
		if not bool(d.get("ok", false)):
			link_error = str(d.get("err", "net"))
		_take(code_, d))


static func unlink() -> void :
	if not is_instance_valid(_node) or state == State.BUSY or not has_key():
		return
	_post("/rdb2/badge/unlink", {}, func(code: int, d: Dictionary) -> void :
		_take(code, d))


static func _post(path: String, extra: Dictionary, done: Callable) -> void :
	state = State.BUSY
	events.changed.emit()
	var body =  {"u": Net.uid(), "k": _pub}
	body.merge(extra)
	var h =  HTTPRequest.new()
	h.timeout = TIMEOUT
	_node.add_child(h)
	h.request_completed.connect( func(result: int, code: int, _hd: PackedStringArray, raw: PackedByteArray) -> void :
		var d: Variant = null
		if result == HTTPRequest.RESULT_SUCCESS:
			d = JSON.parse_string(raw.get_string_from_utf8())
		h.queue_free()
		done.call(code if result == HTTPRequest.RESULT_SUCCESS else 0, d if d is Dictionary else {}))
	if h.request(NetNews.api() + path, PackedStringArray(["content-type: application/json"]), HTTPClient.METHOD_POST, 
			JSON.stringify(body)) != OK:
		h.queue_free()
		done.call(0, {})


static func _take(code: int, d: Dictionary) -> void :
	if code == 200 and bool(d.get("ok", false)) and str(d.get("ticket", "")) != "":
		ticket = str(d.ticket)
		var keep =  d.duplicate()
		keep.erase("ticket")
		info = keep
		fetched = int(Time.get_unix_time_from_system())
		state = State.OK
		save_prefs()
		push_live()
	elif code == 403 and str(d.get("err", "")) == "key":
		ticket = ""
		state = State.KEY
		save_prefs()
		push_live()
	elif code == 200 and d.has("err"):
		state = State.OK if ticket != "" else State.FAILED
	else:
		state = State.FAILED
	events.changed.emit()


static func push_live() -> void :
	if Net.mode == Net.Mode.HOST:
		apply_host()
	elif Net.mode == Net.Mode.CLIENT and Net.world_ready:
		send_to_host()


static func apply_host() -> void :
	if Net.mode != Net.Mode.HOST or Net.dedicated or not Net.peers.has(1):
		return
	load_prefs()
	var p: Dictionary = Net.peers[1]
	var bits =  ticket_bits(ticket, _pub)
	p.nc = allowed_color(name_color, bits)
	p.cc = allowed_color(chat_color, bits)
	p.fx = allowed_fx(chat_fx, bits)
	p.bd = cap(bits & ~ hidden)
	Net._broadcast_peers()


static func send_to_host() -> void :
	load_prefs()
	var w =  NetWriter.new(Net.Msg.PROFILE)
	w.u8(worn_color(name_color))
	w.u8(worn_color(chat_color))
	w.u8(worn_fx(chat_fx))
	w.u16(hidden)
	var ok =  has_key() and ticket != "" and Net.nonce != ""
	w.text(ticket if ok else "")
	w.text(_pub if ok else "")
	var sig =  PackedByteArray()
	if ok:
		sig = Crypto.new().sign(HashingContext.HASH_SHA256, _signed(Net.nonce, _pub.sha256_text().left(32)), _key)
	w.blob(sig)
	Net.send_server(w.bytes(), true)


static func _signed(nonce: String, key_hash: String) -> PackedByteArray:
	return (SIGN_PREFIX + nonce + "|" + key_hash).sha256_buffer()


static func _sha(bytes: PackedByteArray) -> PackedByteArray:
	var h =  HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish()


static func _api() -> CryptoKey:
	if _api_key == null:
		_api_key = CryptoKey.new()
		_api_key.load_from_string(API_KEY_PEM, true)
	return _api_key


static func _payload(text: String, pub: String) -> Dictionary:
	var dot =  text.find(".")
	if dot <= 0 or text.length() > TICKET_MAX or pub.length() > PUB_MAX or pub == "":
		return {}
	var payload =  Marshalls.base64_to_raw(text.left(dot))
	var sig =  Marshalls.base64_to_raw(text.substr(dot + 1))
	if payload.is_empty() or sig.size() != 256:
		return {}
	if not Crypto.new().verify(HashingContext.HASH_SHA256, _sha(payload), sig, _api()):
		return {}
	var d: Variant = JSON.parse_string(payload.get_string_from_utf8())
	if not d is Dictionary:
		return {}
	if float((d as Dictionary).get("e", 0)) < Time.get_unix_time_from_system():
		return {}
	if str((d as Dictionary).get("k", "")) != pub.strip_edges().sha256_text().left(32):
		return {}
	return d


static func ticket_bits(text: String, pub: String) -> int:
	var d =  _payload(text, pub)
	return int(d.get("b", 0)) & ALL_BITS if not d.is_empty() else 0


static func verify(text: String, pub: String, sig: PackedByteArray, nonce: String) -> int:
	if text == "" or sig.is_empty() or nonce == "":
		return 0
	var d =  _payload(text, pub)
	if d.is_empty():
		return 0
	var k =  CryptoKey.new()
	if k.load_from_string(pub.strip_edges(), true) != OK:
		return 0
	if not Crypto.new().verify(HashingContext.HASH_SHA256, _signed(nonce, str(d.k)), sig, k):
		return 0
	return int(d.get("b", 0)) & ALL_BITS


static func tier_mask(b: int) -> int:
	for t: Array in TIERS:
		if t.has(b):
			var m =  0
			for x: int in t:
				m |= 1 << x
			return m
	return 0


static func shown(bits: int) -> Array[int]:
	var out: Array[int] = []
	var used =  0
	for b in SHOW_ORDER:
		if bits & (1 << b) == 0:
			continue
		var m =  tier_mask(b)
		if used & m != 0:
			continue
		used |= m
		out.append(b)
		if out.size() >= SHOW_MAX:
			break
	return out


static func cap(bits: int) -> int:
	var out =  0
	for b in shown(bits):
		out |= 1 << b
	return out


static func shown_bits() -> int:
	return cap(earned() & ~ hidden)


static func toggle_shown(b: int, on: bool) -> void :
	var now =  shown_bits()
	if on:
		now &= ~ tier_mask(b)
		if shown(now).size() >= SHOW_MAX:
			return
		now |= 1 << b
	else:
		now &= ~ (1 << b)
	set_look(name_color, chat_color, chat_fx, earned() & ~ now)


static func icon(b: int) -> Texture2D:
	if not _icons.has(b):
		_icons[b] = load(ICON_DIR + str(BADGE_IDS[b]) + ".png")
	return _icons[b]


static func badge_name(b: int) -> String:
	return Lang.t(str(BADGE_NAMES[b]))


static func grad_at(i: int, f: float) -> Color:
	var stops: Array = GRADS.get(clean_color(i), [])
	if stops.is_empty():
		return Color.WHITE
	f = clampf(f, 0.0, 1.0) * (stops.size() - 1)
	var k =  mini(int(f), stops.size() - 2)
	return (stops[k] as Color).lerp(stops[k + 1] as Color, f - k)


static func _grad_text(text: String, i: int, alpha: float) -> String:
	var units =  PackedStringArray()
	var p =  0
	while p < text.length():
		if text.substr(p, 4) == "[lb]":
			units.append("[lb]")
			p += 4
		else:
			units.append(text[p])
			p += 1
	var out =  ""
	var n =  units.size()
	for k in n:
		var c =  grad_at(i, float(k) / float(maxi(n - 1, 1)))
		out += "[color=#%s]%s[/color]" % [Color(c, alpha).to_html(true), units[k]]
	return out


static func color_of(i: int, fallback: Color) -> Color:
	i = clean_color(i)
	if i == 0 or i == RAINBOW:
		return fallback
	return COLORS[i]


static func rainbow_at(t: float, x: float) -> Color:
	return Color.from_hsv(fposmod(t * RAINBOW_HZ + x / 50.0 * RAINBOW_HZ, 1.0), RAINBOW_SAT, 1.0)


static func badges_bbcode(bits: int, px: int, alpha: float) -> String:
	var out =  ""
	for b in shown(bits):
		out += "[img width=%d height=%d color=#%s tooltip=%s]%s[/img] " % [px, px, Color(1, 1, 1, alpha).to_html(true), 
			badge_name(b).replace(" ", " "), icon(b).resource_path]
	return out


static func _rainbow(inner: String) -> String:
	return "[rainbow freq=%.2f sat=%.2f val=1.0]%s[/rainbow]" % [RAINBOW_HZ, RAINBOW_SAT, inner]


static func name_bbcode(text: String, nc: int, fallback: Color, alpha: float) -> String:
	nc = clean_color(nc)
	if GRADS.has(nc):
		return _grad_text(text, nc, alpha)
	if nc == RAINBOW:
		return "[color=#%s]%s[/color]" % [Color(1, 1, 1, alpha).to_html(true), _rainbow(text)]
	return "[color=#%s]%s[/color]" % [Color(color_of(nc, fallback), alpha).to_html(true), text]


static func text_bbcode(text: String, cc: int, fx: int, fallback: Color, accent: Color, alpha: float) -> String:
	cc = clean_color(cc)
	fx = clean_fx(fx)
	var tint =  color_of(cc, accent if fx == Fx.NEON or fx == Fx.HIGHLIGHT else fallback)
	var face =  Color(tint, alpha)
	var grad =  GRADS.has(cc) and fx != Fx.NEON and fx != Fx.HIGHLIGHT
	var inner =  _grad_text(text, cc, alpha) if grad else text
	match fx:
		Fx.BOLD:
			inner = "[b]%s[/b]" % inner
		Fx.NEON:
			face = Color(1, 1, 1, alpha)
			inner = "[outline_size=7][outline_color=#%s]%s[/outline_color][/outline_size]" % [
				Color(tint.darkened(0.15), 0.9 * alpha).to_html(true), inner]
		Fx.HIGHLIGHT:
			face = Color(1, 1, 1, alpha)
			inner = "[bgcolor=#%s]%s[/bgcolor]" % [Color(tint.darkened(0.35), 0.55 * alpha).to_html(true), inner]
		Fx.WAVE:
			inner = "[wave amp=22.0 freq=4.0 connected=1]%s[/wave]" % inner
		Fx.PULSE:
			inner = "[pulse freq=1.4 color=#ffffff40 ease=-2.0]%s[/pulse]" % inner
		Fx.SPIN:
			inner = "[tornado radius=2.5 freq=3.0 connected=1]%s[/tornado]" % inner
		Fx.SHAKE:
			inner = "[shake rate=22.0 level=7 connected=1]%s[/shake]" % inner
		Fx.GLITCH:
			inner = "[shake rate=40.0 level=3 connected=1][outline_size=5][outline_color=#%s]%s[/outline_color][/outline_size][/shake]" % [
				Color(GLITCH_EDGE, 0.75 * alpha).to_html(true), inner]
	if grad:
		return inner
	if cc == RAINBOW:
		return "[color=#%s]%s[/color]" % [Color(1, 1, 1, alpha).to_html(true), _rainbow(inner)]
	return "[color=#%s]%s[/color]" % [face.to_html(true), inner]


static func draw_badges(ci: CanvasItem, at: Vector2, bits: int, px: float, gap: float, alpha: float) -> float:
	var x =  at.x
	for b in shown(bits):
		var tex =  icon(b)
		if tex != null:
			ci.draw_texture_rect(tex, Rect2(Vector2(x, at.y - px), Vector2(px, px)), false, Color(1, 1, 1, alpha))
		x += px + gap
	return x - at.x


static func badges_width(bits: int, px: float, gap: float) -> float:
	var n =  shown(bits).size()
	return n * (px + gap)


static func draw_name(ci: CanvasItem, font: Font, at: Vector2, text: String, size: int, nc: int, fallback: Color, 
		alpha: float, outline: Color) -> void :
	nc = clean_color(nc)
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, outline)
	if GRADS.has(nc):
		var w =  maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, 1.0)
		var gx =  at.x
		for ch in text:
			var cw =  font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			ci.draw_string(font, Vector2(gx, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 
				Color(grad_at(nc, (gx - at.x + cw * 0.5) / w), alpha))
			gx += cw
		return
	if nc != RAINBOW:
		ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color_of(nc, fallback), alpha))
		return
	var t =  Time.get_ticks_msec() / 1000.0
	var x =  at.x
	for ch in text:
		ci.draw_string(font, Vector2(x, at.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 
			Color(rainbow_at(t, x - at.x), alpha))
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func style_of(p: Dictionary) -> Dictionary:
	return {"nc": clean_color(int(p.get("nc", 0))), "cc": clean_color(int(p.get("cc", 0))), 
		"fx": clean_fx(int(p.get("fx", 0))), "bd": int(p.get("bd", 0)) & ALL_BITS}
