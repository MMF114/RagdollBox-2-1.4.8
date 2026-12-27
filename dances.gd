class_name Dances
extends RefCounted

const PATH =  "user://dances.cfg"
const SLOTS =  8
const MOD =  30
const SRC_DIR =  "res://resources/animation/dance/"
const ICON_DIR =  "res://resources/ui/dances/"
const LIST =  [
	["chicken", "Chicken Dance.fbx", "小鸡舞"], 
	["house", "House Dancing.fbx", "浩室舞"], 
	["snake", "Snake Hip Hop Dance.fbx", "蛇形嘻哈"], 
	["swing", "Swing Dancing.fbx", "摇摆舞"], 
	["twerk", "Dancing Twerk.fbx", "扭臀舞"], 
	["hiphop", "Hip Hop Dancing.fbx", "嘻哈舞"], 
	["flair", "Flair.fbx", "托马斯回旋"], 
	["jacks", "Jumping Jacks.fbx", "开合跳"], 
	["kiss", "Kiss.fbx", "飞吻"], 
	["samba", "Samba Dancing.fbx", "桑巴舞"], 
	["arguing", "Standing Arguing.fbx", "争论"], 
	["swing2", "Swing Dancing (1).fbx", "摇摆舞 II"], 
]

static var _slots: Array[int] = []
static var _loaded =  false
static var _icons =  {}


static func count() -> int:
	return LIST.size()


static func valid(i: int) -> bool:
	return i >= 0 and i < LIST.size()


static func id_of(i: int) -> String:
	return str(LIST[i][0]) if valid(i) else ""


static func clip(i: int) -> String:
	return "dance_" + id_of(i) if valid(i) else ""


static func index_of_clip(name: String) -> int:
	for i in LIST.size():
		if clip(i) == name:
			return i
	return -1


static func title(i: int) -> String:
	return Lang.t(str(LIST[i][2])) if valid(i) else ""


static func icon(i: int) -> Texture2D:
	if not valid(i):
		return null
	if _icons.has(i):
		return _icons[i]
	var path =  ICON_DIR + id_of(i) + ".png"
	var tex: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	_icons[i] = tex
	return tex


static func defaults() -> Array[int]:
	var out: Array[int] = []
	for i in mini(SLOTS, LIST.size()):
		out.append(i)
	while out.size() < SLOTS:
		out.append(-1)
	return out


static func slots() -> Array[int]:
	_load()
	return _slots.duplicate()


static func slot(k: int) -> int:
	_load()
	return _slots[k] if k >= 0 and k < _slots.size() else -1


static func set_slot(k: int, i: int) -> void :
	_load()
	if k < 0 or k >= SLOTS:
		return
	if valid(i):
		var at =  _slots.find(i)
		if at >= 0 and at != k:
			_slots[at] = _slots[k]
	_slots[k] = i if valid(i) else -1
	save()


static func set_slots(list: Array) -> void :
	_slots = _normalized(list)
	_loaded = true
	save()


static func reset() -> void :
	set_slots(defaults())


static func save() -> void :
	var cfg =  ConfigFile.new()
	var ids: Array[String] = []
	for i in _slots:
		ids.append(id_of(i))
	cfg.set_value("dance", "slots", ids)
	cfg.save(PATH)


static func _load() -> void :
	if _loaded:
		return
	_loaded = true
	var cfg =  ConfigFile.new()
	if cfg.load(PATH) != OK:
		_slots = defaults()
		return
	var raw: Variant = cfg.get_value("dance", "slots", [])
	var list: Array = []
	if raw is Array:
		for v in raw:
			var want =  str(v)
			var found =  -1
			for i in LIST.size():
				if id_of(i) == want:
					found = i
					break
			list.append(found)
	_slots = _normalized(list) if not list.is_empty() else defaults()


static func _normalized(list: Array) -> Array[int]:
	var out: Array[int] = []
	var seen =  {}
	for v in list:
		var i =  int(v) if (v is int or v is float) else -1
		if not valid(i) or seen.has(i):
			i = -1
		if i >= 0:
			seen[i] = true
		out.append(i)
		if out.size() >= SLOTS:
			break
	while out.size() < SLOTS:
		out.append(-1)
	return out
