class_name Moderation
extends RefCounted

const LIST =  "res://resources/moderation/blocked_words.json"
const SEP =  "._~`!@#$%^&*()+={}|\\:;\"'<>,/?，。！？、；：“”‘’（）【】《》…·—-"
const WS =  "\\s\\x{00A0}\\x{1680}\\x{2000}-\\x{200A}\\x{2028}\\x{2029}\\x{202F}\\x{205F}\\x{3000}\\x{FEFF}"
const TLDS =  "com|net|org|cn|com\\.cn|net\\.cn|gg|io|xyz|top|vip|cc|me|app|dev|tv|link|"\
+ "shop|club|online|site|fun|wang|xin|ltd|ren|pro|info|biz|co|us|uk|ru|jp|kr|tw|hk|edu|gov"
const CN_DIGITS =  {
	"零": "0", "〇": "0", "一": "1", "壹": "1", "二": "2", "两": "2", "贰": "2", 
	"三": "3", "叁": "3", "四": "4", "肆": "4", "五": "5", "伍": "5", "六": "6", 
	"陆": "6", "七": "7", "柒": "7", "八": "8", "捌": "8", "九": "9", "玖": "9", 
}

static var _built =  false
static var _politics: Array[String] = []
static var _words: Array[String] = []
static var _links: Array[RegEx] = []
static var _contacts: Array[RegEx] = []
static var _short: RegEx
static var _repeat: RegEx
static var _compact: RegEx


static func check(text: String, max_length: int) -> bool:
	_setup()
	var original =  _trim(text)
	if original == "" or original.length() > max_length:
		return false
	var lower =  _nfkc_lower(original)
	for re in _links:
		if re.search(lower) != null:
			return false
	var normalized =  normalize(original)
	for w in _politics:
		if normalized.contains(w):
			return false
	if _contact(lower):
		return false
	if _short.search(lower) != null:
		return false
	for w in _words:
		if normalized.contains(w):
			return false
	return true


static func normalize(text: String) -> String:
	_setup()
	var out =  ""
	for ch in _nfkc_lower(text):
		var c =  ch.unicode_at(0)
		if space(c) or SEP.contains(ch):
			continue
		out += ch
	return _repeat.sub(out, "$1$1", true)


static func zero_width(c: int) -> bool:
	return (c >= 8203 and c <= 8207) or (c >= 8234 and c <= 8238) or c == 8288 or c == 65279


static func space(c: int) -> bool:
	return (c >= 9 and c <= 13) or c == 32 or c == 160 or c == 5760 or (c >= 8192 and c <= 8202)\
	or c == 8232 or c == 8233 or c == 8239 or c == 8287 or c == 12288 or c == 65279


static func fold(c: int) -> String:
	if c >= 65281 and c <= 65374:
		c -= 65248
	elif c == 160 or c == 12288 or (c >= 8192 and c <= 8202) or c == 8239 or c == 8287:
		c = 32
	elif c >= 9312 and c <= 9320:
		c = 49 + c - 9312
	elif c >= 9398 and c <= 9423:
		c = 97 + c - 9398
	elif c >= 9424 and c <= 9449:
		c = 97 + c - 9424
	elif c >= 8304 and c <= 8313 and c != 8305 and c != 8306 and c != 8307:
		c = 48 + c - 8304
	elif c == 185:
		c = 49
	elif c == 178 or c == 179:
		c = 50 + c - 178
	elif c >= 8320 and c <= 8329:
		c = 48 + c - 8320
	elif c >= 119808 and c <= 120483:
		var k =  (c - 119808) % 52
		c = (65 + k) if k < 26 else (97 + k - 26)
	elif c >= 120782 and c <= 120831:
		c = 48 + (c - 120782) % 10
	return String.chr(c).to_lower()


static func _nfkc_lower(text: String) -> String:
	var out =  ""
	for ch in text:
		var c =  ch.unicode_at(0)
		if zero_width(c):
			continue
		out += fold(c)
	return out


static func _trim(text: String) -> String:
	var a =  0
	var b =  text.length()
	while a < b and space(text.unicode_at(a)):
		a += 1
	while b > a and space(text.unicode_at(b - 1)):
		b -= 1
	return text.substr(a, b - a)


static func _contact(lower: String) -> bool:
	var raw =  ""
	for ch in lower:
		raw += CN_DIGITS.get(ch, ch)
	var compact =  _compact.sub(raw, "", true)
	for i in _contacts.size():
		if _contacts[i].search(raw if i == _contacts.size() - 1 else compact) != null:
			return true
	return false


static func _re(pattern: String) -> RegEx:
	var re =  RegEx.new()
	if re.compile(pattern) != OK:
		push_error("Moderation: bad pattern %s" % pattern)
	return re


static func _setup() -> void :
	if _built:
		return
	_built = true
	_repeat = _re("(.)\\1{3,}")
	_compact = _re("[" + WS + "_\\-—·,，:：]+")
	_short = _re("(?i)(^|[^a-z0-9])(sb|cnm|nmsl|wcnm|mmp|fuck|bitch|cock|anal|cum|tit|tits|rape|fag|slut|whore|shit|ass|hoe|porn|sex|dick)(?=$|[^a-z0-9])")
	_links = [
		_re("(?i)https?://"), 
		_re("(?i)www\\.[a-z0-9-]"), 
		_re("(?i)(?:discord\\.gg|discord(?:app)?\\.com/invite)"), 
		_re("(?i)[a-z0-9-]{2,}\\.(?:" + TLDS + ")/[^" + WS + "]"), 
		_re("(?i)(?:^|[^a-z0-9@.\\-])[a-z0-9-]*[a-z0-9]{3}[a-z0-9-]*\\.(?:" + TLDS + ")(?![a-z0-9-])"), 
	]
	_contacts = [
		_re("(?i)(?:qq|扣扣|企鹅)(?:号|群)?[0-9]{5,12}"), 
		_re("^[0-9]{5,12}$"), 
		_re("(?i)(?:微信|微x|v信|vx|wechat)(?:号)?[a-z][a-z0-9_-]{5,19}"), 
		_re("(?:\\+?86)?1[3-9][0-9]{9}"), 
		_re("(?i)[a-z0-9._%+-]+@[a-z0-9.-]+\\.[a-z]{2,}"), 
	]
	var raw =  FileAccess.get_file_as_string(LIST)
	var data: Variant = JSON.parse_string(raw) if raw != "" else null
	if not data is Dictionary:
		push_error("Moderation: %s did not load" % LIST)
		return
	for cat in data:
		for entry in data[cat]:
			var w =  normalize(str(entry))
			if w == "":
				continue
			if str(cat) == "politics":
				_politics.append(w)
			else:
				_words.append(w)
