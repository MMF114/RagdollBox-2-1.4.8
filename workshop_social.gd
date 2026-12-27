class_name WorkshopSocial
extends RefCounted

const ACCOUNT =  "user://workshop/account.cfg"
const TIMEOUT =  15.0
const BODY_MAX =  500
const FEATURED_MAX =  12

static var events =  Events.new()
static var token =  ""
static var display =  ""
static var _read =  false


class Events:
	signal account_changed


static func _path() -> String:
	var env =  OS.get_environment("RDB2_WORKSHOP_ACCOUNT").strip_edges()
	return env if env != "" else ACCOUNT


static func _load() -> void :
	if _read:
		return
	_read = true
	var cfg =  ConfigFile.new()
	if cfg.load(_path()) != OK:
		return
	token = str(cfg.get_value("account", "token", ""))
	display = str(cfg.get_value("account", "name", ""))


static func _save() -> void :
	var path =  _path()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var cfg =  ConfigFile.new()
	cfg.set_value("account", "token", token)
	cfg.set_value("account", "name", display)
	cfg.save(path)


static func signed_in() -> bool:
	_load()
	return token != ""


static func user_name() -> String:
	_load()
	return display


static func headers(json =  false) -> PackedStringArray:
	_load()
	var out =  PackedStringArray()
	if token != "":
		out.append("authorization: Bearer " + token)
	if json:
		out.append("content-type: application/json")
	return out


static func _request(owner: Node, method: int, path: String, body: Variant, cb: Callable) -> HTTPRequest:
	var h =  HTTPRequest.new()
	h.timeout = TIMEOUT
	h.body_size_limit = 4 * 1024 * 1024
	owner.add_child(h)
	h.request_completed.connect( func(result: int, code: int, _hd: PackedStringArray, raw: PackedByteArray) -> void :
		h.queue_free()
		var data: Variant = JSON.parse_string(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
		var d: Dictionary = data if data is Dictionary else {}
		if code == 401 and token != "" and str(d.get("err", "")) == "auth":
			_forget()
		cb.call(d if not d.is_empty() else {"ok": false, "err": "net" if result != HTTPRequest.RESULT_SUCCESS else "bad"}))
	var text =  JSON.stringify(body) if body != null else ""
	if h.request(Workshop.site() + path, headers(body != null), method, text) != OK:
		h.queue_free()
		cb.call({"ok": false, "err": "net"})
		return null
	return h


static func _forget() -> void :
	token = ""
	display = ""
	_save()
	events.account_changed.emit()


static func sign_in(owner: Node, code: String, cb: Callable) -> HTTPRequest:
	var clean =  code.strip_edges().to_upper()
	return _request(owner, HTTPClient.METHOD_POST, "/api/rdb2/token", {"code": clean}, func(d: Dictionary) -> void :
		if not bool(d.get("ok", false)) or str(d.get("token", "")) == "":
			if str(d.get("err", "")) == "notfound":
				d["err"] = "old"
			cb.call(d)
			return
		_read = true
		token = str(d.token)
		display = str(d.get("display", d.get("name", "")))
		_save()
		events.account_changed.emit()
		if str(NetProfile.info.get("ws", "")) == "" and str(d.get("link", "")) != "":
			NetProfile.link(str(d.link))
		cb.call(d))


static func sign_out(owner: Node) -> void :
	if not signed_in():
		return
	_request(owner, HTTPClient.METHOD_POST, "/api/auth/logout", {}, func(_d: Dictionary) -> void : pass)
	_forget()


static func featured(owner: Node, cb: Callable) -> HTTPRequest:
	return _request(owner, HTTPClient.METHOD_GET, "/api/featured", null, func(d: Dictionary) -> void :
		var out: Array = []
		if bool(d.get("ok", false)) and d.get("mods") is Array:
			for m: Variant in d.mods:
				if m is Dictionary and out.size() < FEATURED_MAX:
					out.append(m)
		cb.call(out, bool(d.get("ok", false))))


static func comments(owner: Node, mod_id: int, page: int, cb: Callable) -> HTTPRequest:
	return _request(owner, HTTPClient.METHOD_GET, "/api/comments?mod=%d&page=%d" % [mod_id, page], null, cb)


static func post(owner: Node, mod_id: int, body: String, parent: int, cb: Callable) -> HTTPRequest:
	return _request(owner, HTTPClient.METHOD_POST, "/api/comment", 
		{"mod": mod_id, "body": body.strip_edges().left(BODY_MAX), "parent": parent}, cb)


static func remove(owner: Node, id: int, cb: Callable) -> HTTPRequest:
	return _request(owner, HTTPClient.METHOD_POST, "/api/comment/delete", {"id": id}, cb)


static func like(owner: Node, mod_id: int, cb: Callable) -> HTTPRequest:
	return _request(owner, HTTPClient.METHOD_POST, "/api/like", {"id": mod_id}, cb)


static func error_text(d: Dictionary) -> String:
	match str(d.get("err", "")):
		"net":
			return Lang.t("无法连接创意工坊")
		"code":
			return Lang.t("关联码无效或已过期")
		"auth":
			return Lang.t("登录已失效，请重新登录")
		"rate":
			return Lang.t("操作过于频繁，请稍后再试")
		"banned":
			return Lang.t("账号已被禁言")
		"mod":
			return Lang.t("评论未通过审核")
		"notfound":
			return Lang.t("内容不存在或已删除")
		"forbidden":
			return Lang.t("没有权限")
		"old":
			return Lang.t("服务器暂不支持此功能")
	return Lang.t("操作失败")
