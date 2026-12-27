class_name Lang
extends RefCounted

const FILE =  "user://language.cfg"
const TABLE =  "res://resources/i18n/en.json"
const CODES: Array[String] = ["zh", "en"]
const NAMES: Array[String] = ["简体中文", "English"]

static var current =  "zh"
static var _en: Translation
static var _loaded =  false
static var _chosen =  false


static func setup() -> void :
	if _loaded:
		return
	_loaded = true
	_en = Translation.new()
	_en.locale = "en"
	var raw =  FileAccess.get_file_as_string(TABLE)
	var data: Variant = JSON.parse_string(raw) if raw != "" else null
	if data is Dictionary:
		for k in data:
			var v =  str(data[k])
			if v != "":
				_en.add_message(str(k), v)
	else:
		push_error("Lang: %s did not load" % TABLE)
	var cfg =  ConfigFile.new()
	if cfg.load(FILE) == OK and CODES.has(str(cfg.get_value("lang", "code", ""))):
		_chosen = true
		_apply(str(cfg.get_value("lang", "code")))
	else:
		_apply(guess())


static func guess() -> String:
	return "zh" if OS.get_locale_language() == "zh" else "en"


static func chosen() -> bool:
	setup()
	return _chosen


static func choose(code: String) -> void :
	setup()
	if not CODES.has(code):
		return
	_chosen = true
	var cfg =  ConfigFile.new()
	cfg.set_value("lang", "code", code)
	cfg.save(FILE)
	if code != current:
		_apply(code)


static func index() -> int:
	return maxi(CODES.find(current), 0)


static func is_en() -> bool:
	return current == "en"


static func t(s: String) -> String:
	if current == "zh" or _en == null:
		return s
	var out =  _en.get_message(s)
	return str(out) if out != StringName() else s


static func _apply(code: String) -> void :
	current = code
	if code == "en":
		if not TranslationServer.get_loaded_locales().has("en"):
			TranslationServer.add_translation(_en)
	else:
		TranslationServer.remove_translation(_en)
	TranslationServer.set_locale(code)
