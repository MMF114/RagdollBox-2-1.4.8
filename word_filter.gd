class_name WordFilter
extends RefCounted

const LIST =  "res://resources/moderation/blocked_words.json"
const SEP =  "._~`!@#$%^&*()+={}|\\:;\"'<>,/?，。！？、；：“”‘’（）【】《》…·—-"
const CACHE_MAX =  512

static var _words: Array = []
static var _loaded =  false
static var _cache =  {}
static var _cache_mode =  -1


static func chat(text: String) -> String:
	return mask(text) if GameSettings.chat_filter else text


static func other(text: String) -> String:
	if text.begins_with("玩家") and text.substr(2).is_valid_int():
		return Lang.t("玩家%d") % text.substr(2).to_int()
	return mask(text) if GameSettings.chat_filter and GameSettings.chat_filter_other else text


static func mask(text: String) -> String:
	if text == "":
		return text
	var mode =  GameSettings.chat_filter_mode
	if mode != _cache_mode or _cache.size() > CACHE_MAX:
		_cache.clear()
		_cache_mode = mode
	if _cache.has(text):
		return _cache[text]
	var out =  text
	var hits =  _hits(text)
	if not hits.is_empty():
		if mode == 1:
			out = "*".repeat(text.length())
		else:
			var chars =  PackedStringArray()
			for ch in text:
				chars.append(ch)
			for h in hits:
				for i in range(int(h[0]), int(h[1]) + 1):
					chars[i] = "*"
			out = "".join(chars)
	_cache[text] = out
	return out


static func _zero_width(c: int) -> bool:
	return (c >= 8203 and c <= 8207) or (c >= 8234 and c <= 8238) or c == 8288 or c == 65279


static func _space(c: int) -> bool:
	return (c >= 9 and c <= 13) or c == 32 or c == 160 or c == 5760 or (c >= 8192 and c <= 8202)\
	or c == 8232 or c == 8233 or c == 8239 or c == 8287 or c == 12288


static func _fold(c: int) -> String:
	if c >= 65281 and c <= 65374:
		c -= 65248
	elif c == 12288:
		c = 32
	return String.chr(c).to_lower()


static func _alnum(ch: String) -> bool:
	var c =  ch.unicode_at(0)
	return (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122)


static func _skip(f: String) -> bool:
	var c =  f.unicode_at(0)
	return _space(c) or SEP.contains(f)


static func _normalize(word: String) -> String:
	var out =  ""
	for ch in word:
		var c =  ch.unicode_at(0)
		if _zero_width(c):
			continue
		for f in _fold(c):
			if not _skip(f):
				out += f
	return out


static func _list() -> Array:
	if _loaded:
		return _words
	_loaded = true
	var raw =  FileAccess.get_file_as_string(LIST)
	var data: Variant = JSON.parse_string(raw) if raw != "" else null
	if not data is Dictionary:
		push_error("WordFilter: %s did not load" % LIST)
		return _words
	var seen =  {}
	for cat in data:
		for entry in data[cat]:
			var w =  _normalize(str(entry))
			if w == "" or seen.has(w):
				continue
			seen[w] = true
			var ascii =  true
			for ch in w:
				if not _alnum(ch):
					ascii = false
					break
			_words.append([w, ascii and w.length() <= 4])
	_words.sort_custom( func(a: Array, b: Array) -> bool: return (a[0] as String).length() > (b[0] as String).length())
	return _words


static func _edge_free(src: String, index: int, step: int) -> bool:
	var at =  index + step
	if at < 0 or at >= src.length():
		return true
	return not _alnum(src[at])


static func _hits(text: String) -> Array:
	var norm =  ""
	var map =  PackedInt32Array()
	for i in text.length():
		var c =  text.unicode_at(i)
		if _zero_width(c):
			continue
		for f in _fold(c):
			if _skip(f):
				continue
			norm += f
			map.append(i)
	var hits =  []
	if norm == "":
		return hits
	for entry in _list():
		var w: String = entry[0]
		var from =  0
		while true:
			var at =  norm.find(w, from)
			if at < 0:
				break
			from = at + 1
			var head =  map[at]
			var tail =  map[at + w.length() - 1]
			if bool(entry[1]) and not (_edge_free(text, head, -1) and _edge_free(text, tail, 1)):
				continue
			hits.append([head, tail])
	return hits
