class_name Appearance
extends RefCounted

const FILE =  "user://appearance.cfg"
const ACC_DIR =  "res://resources/model/accessories/"

const SLEEVES =  ["long", "short", "vest"]
const SUITS =  ["无", "RagdollBox", "骷髅服", "赛车服"]
const SUIT_IDS =  ["", "suit", "suit_skeleton", "suit_racing"]
const SUIT_TOPS =  [0, 15249978, 2369067, 13114916]
const SUIT_AD =  [false, true, true, true]
const SUIT_COLOR =  15249978
const SUIT_GLOVES =  1118481
const HAIR_STYLES =  ["光头", "寸头", "短发", "侧分", "刘海", "长发", "莫西干", "背头"]
const BEARDS =  ["无", "胡茬", "八字胡", "山羊胡", "络腮胡", "环胡", "铅笔胡", "马蹄胡", "下巴帘", "唇下胡"]
const BROWS =  ["普通", "浓眉", "细眉", "短眉", "剑眉", "一字眉", "断眉"]
const EYE_EXPRS =  ["普通", "困倦", "凶狠", "忧郁", "惊讶", "眯眼"]
const MOUTH_EXPRS =  ["普通", "微笑", "撇嘴", "坏笑", "微张"]
const MAX_ACCESSORIES =  3
const FREE_ACC =  ["shipin_cap", "shipin_mask"]

const ACCESSORIES =  [
	["shipin_cap", "鸭舌帽", Vector3(0.0, 0.12, 0.09), 1.57, "hat"], 
	["shipin_cap2", "鸭舌帽 2", Vector3(0.0, 0.12, 0.09), 1.57, "hat"], 
	["acc_army_cap", "军绿布帽", Vector3(-0.008, 0.128, 0.007), 0.0, "hat"], 
	["shipin_beanie", "毛线帽", Vector3(0.0, 0.12, 0.0), 1.57, "hat"], 
	["acc_ushanka", "大棉帽", Vector3(0.0, 0.103, 0.011), 0.0, "hat"], 
	["shipin_cowboy", "牛仔帽", Vector3(0.0, 0.125, 0.0), 1.57, "hat"], 
	["shipin_straw", "草帽", Vector3(0.0, 0.12, 0.0), 1.57, "hat"], 
	["shipin_hat", "礼帽", Vector3(0.0, 0.12, 0.0), 1.57, "hat"], 
	["shipin_tophat", "高礼帽", Vector3(0.0, 0.235, 0.0), 1.57, "hat"], 
	["shipin_safety", "安全帽", Vector3(0.0, 0.04, 0.012), 1.57, "hat"], 
	["acc_chef_hat", "厨师帽", Vector3(0.0, 0.255, 0.0), 0.0, "hat"], 
	["acc_santa_hat", "圣诞帽", Vector3(0.0, 0.173, -0.036), 0.0, "hat"], 
	["acc_goggles_red", "战术护目镜（红）", Vector3(0.0, 0.025, 0.011), 0.0, "eyes", 0.97], 
	["acc_goggles_green", "战术护目镜（绿）", Vector3(0.0, 0.025, 0.011), 0.0, "eyes", 0.97], 
	["acc_goggles_white", "战术护目镜（白）", Vector3(0.0, 0.025, 0.011), 0.0, "eyes", 0.97], 
	["acc_dive_goggles", "潜水镜", Vector3(0.009, 0.049, 0.001), 0.0, "eyes"], 
	["acc_headphones", "耳机", Vector3(0.0, 0.001, 0.027), 0.0, "ears"], 
	["shipin_mask", "口罩", Vector3(0.0, -0.06, 0.04), 1.57, "face"], 
	["shipin_mask_dark", "黑色口罩", Vector3(0.0, -0.06, 0.04), 1.57, "face"], 
	["shipin_face_mask", "面具", Vector3(0.0, 0.0, 0.01), 1.57, "face"], 
	["shipin_hockey_mask", "曲棍球面具", Vector3(0.0, 0.0, 0.01), 1.57, "face"], 
	["acc_gas_mask", "防毒面具", Vector3(0.0, -0.005, 0.044), 0.0, "face"], 
	["acc_gasmask_heavy", "重型防毒面具", Vector3(0.0, -0.004, 0.044), 0.0, "face"], 
	["acc_plague_mask", "瘟疫医生面具", Vector3(0.0, 0.037, 0.057), 0.0, "face"], 
	["acc_hood_mask", "面罩兜帽", Vector3(0.0, 0.0, 0.0), 0.0, "whole"], 
	["acc_box_hood", "土匪头套", Vector3.ZERO, 0.0, "whole"], 
	["acc_cat_ears", "猫耳", Vector3(0.0, 0.069, -0.01), 0.0, "hat"], 
]

const DEFAULT =  {
	"top_sleeve": "short", 
	"top_color": Color8(154, 160, 166), 
	"pants_long": true, 
	"pants_color": Color8(65, 70, 77), 
	"gloves": true, 
	"glove_color": Color8(51, 41, 31), 
	"skin_color": Color8(230, 195, 156), 
	"eye_color": Color8(91, 53, 24), 
	"eye_all_white": false, 
	"hair_style": 2, 
	"hair_color": Color8(46, 38, 32), 
	"beard": 0, 
	"brows": 0, 
	"eye_expr": 0, 
	"mouth_expr": 0, 
	"accessories": [], 
	"acc_tints": {}, 
	"zombie": 0, 
	"zseed": 0, 
	"suit": 0, 
}

const ZOMBIE_STAGES =  3
const W_ZOMBIE_STAGE =  [35.0, 40.0, 25.0]
const ZOMBIE_IDENTITY =  ["civilian", "militia", "police", "thug"]
const W_ZOMBIE_IDENTITY =  [70.0, 15.0, 10.0, 5.0]
const ZOMBIE_KEEP_HAT =  0.5
const ZOMBIE_KEEP_FACE =  0.4

const TOP_COLORS =  [10133670, 13384498, 3108784, 3055195, 14722862, 8211408, 15130322, 2369067]
const PANTS_COLORS =  [4277837, 2237482, 5916211, 2902627, 4020794, 7025984, 9080726, 1053206]
const GLOVE_COLORS =  [3352863, 1118481, 9080726, 13384498, 3108784, 3055195, 14722862, 15855078]
const SKIN_COLORS =  [16769220, 16176048, 15123356, 14133368, 12881503, 11104586, 9065781, 6634533, 4860955, 3481619]
const EYE_COLORS =  [2824720, 5977368, 9067050, 11569200, 4157258, 3108784, 7317705, 8028038, 7996677, 9125828]
const HAIR_COLORS =  [1315087, 3024416, 4862756, 8016948, 12159570, 14269828, 9189916, 9276038, 
	14999768, 12071467, 3104688, 12600730]
const ACC_COLORS =  [15855078, 13225169, 9080726, 4869974, 1776929, 13384498, 14706222, 14722862, 
	3055195, 2062957, 3108784, 3820464, 8211408, 12600730, 9065781]

const W_SKIN =  [14.0, 18.0, 16.0, 8.0, 5.0, 2.5, 2.0, 1.5, 1.0, 1.0]
const W_EYE =  [10.0, 12.0, 6.0, 2.0, 1.5, 1.5, 1.2, 1.0, 0.15, 0.15]
const W_HAIR =  [6.0, 14.0, 30.0, 16.0, 12.0, 12.0, 3.0, 7.0]
const W_HAIR_COLOR =  [25.0, 30.0, 15.0, 8.0, 6.0, 4.0, 4.0, 4.0, 2.0, 0.7, 0.7, 0.6]
const W_BEARD =  [60.0, 15.0, 8.0, 8.0, 9.0, 4.0, 2.0, 3.0, 3.0, 2.0]
const W_BROWS =  [40.0, 18.0, 14.0, 10.0, 10.0, 4.0, 4.0]
const W_EYE_EXPR =  [55.0, 12.0, 10.0, 10.0, 6.0, 7.0]
const W_MOUTH_EXPR =  [55.0, 15.0, 15.0, 8.0, 7.0]
const ALL_WHITE_CHANCE =  0.004
const HAT_CHANCE =  0.3
const EYEWEAR_CHANCE =  0.08
const MASK_CHANCE =  0.05
const COVER_CHANCE =  0.015
const TINT_CHANCE =  0.3

const _KEYS_COLOR =  ["top_color", "pants_color", "glove_color", "skin_color", "eye_color", "hair_color"]
const _KEYS_INDEX =  ["hair_style", "beard", "brows", "eye_expr", "mouth_expr"]

static var _current: Dictionary = {}
static var _meshes =  {}


static func suit_key(i: int) -> String:
	return "suit_%d" % i


static func acc_key(id: String) -> String:
	return "acc_" + id


static func ad_ids() -> Array:
	var out =  []
	for i in SUIT_AD.size():
		if SUIT_AD[i]:
			out.append(suit_key(i))
	for item: Array in ACCESSORIES:
		if not FREE_ACC.has(str(item[0])):
			out.append(acc_key(str(item[0])))
	return out


static func acc_locked(id: String) -> bool:
	return not FREE_ACC.has(id) and acc_index(id) >= 0 and not Ads.owns(acc_key(id))


static func hex(v: int) -> Color:
	return Color8((v >> 16) & 255, (v >> 8) & 255, v & 255)


static func current() -> Dictionary:
	if _current.is_empty():
		_current = load_from_disk()
	var out =  _current.duplicate(true)
	var s =  int(out.get("suit", 0))
	if s > 0 and s < SUIT_AD.size() and bool(SUIT_AD[s]) and not Ads.owns(suit_key(s)):
		out["suit"] = 0
	var worn: Array = out.get("accessories", [])
	var keep =  []
	for id: Variant in worn:
		if not acc_locked(str(id)):
			keep.append(id)
	if keep.size() != worn.size():
		out["accessories"] = keep
	return out


static func set_current(a: Dictionary) -> void :
	_current = normalize(a)
	save_to_disk(_current)


static func choices(key: String) -> Array:
	match key:
		"hair_style":
			return HAIR_STYLES
		"beard":
			return BEARDS
		"brows":
			return BROWS
		"eye_expr":
			return EYE_EXPRS
		"mouth_expr":
			return MOUTH_EXPRS
	return []


static func acc_index(id: String) -> int:
	for i in ACCESSORIES.size():
		if ACCESSORIES[i][0] == id:
			return i
	return -1


static func acc_mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var path =  ACC_DIR + id + ".res"
		var raw =  load(path) as Mesh if ResourceLoader.exists(path) else null
		_meshes[id] = _two_sided(raw) if raw != null else null
	return _meshes[id]


static func _two_sided(src: Mesh) -> Mesh:
	var out =  ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays =  src.surface_get_arrays(s)
		var mat =  src.surface_get_material(s)
		var base =  mat as BaseMaterial3D
		if base != null and base.cull_mode == BaseMaterial3D.CULL_DISABLED:
			arrays = _with_backs(arrays)
			base = base.duplicate() as BaseMaterial3D
			base.cull_mode = BaseMaterial3D.CULL_BACK
			mat = base
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


static func _with_backs(arrays: Array) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n =  verts.size()
	var idx =  PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		idx = arrays[Mesh.ARRAY_INDEX]
	else:
		idx.resize(n)
		for i in n:
			idx[i] = i
	var out =  []
	out.resize(Mesh.ARRAY_MAX)
	var v2 =  verts.duplicate()
	v2.append_array(verts)
	out[Mesh.ARRAY_VERTEX] = v2
	if arrays[Mesh.ARRAY_NORMAL] != null:
		var nr: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var n2 =  nr.duplicate()
		for v in nr:
			n2.append( - v)
		out[Mesh.ARRAY_NORMAL] = n2
	if arrays[Mesh.ARRAY_TANGENT] != null:
		var tg: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var t2 =  tg.duplicate()
		for i in range(0, tg.size(), 4):
			t2.append_array([tg[i], tg[i + 1], tg[i + 2], - tg[i + 3]])
		out[Mesh.ARRAY_TANGENT] = t2
	for k in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if arrays[k] != null:
			var a = arrays[k].duplicate()
			a.append_array(arrays[k])
			out[k] = a
	var i2 =  idx.duplicate()
	for t in range(0, idx.size(), 3):
		i2.append_array([idx[t] + n, idx[t + 2] + n, idx[t + 1] + n])
	out[Mesh.ARRAY_INDEX] = i2
	return out


static func normalize(a: Dictionary) -> Dictionary:
	var out =  DEFAULT.duplicate(true)
	for key in DEFAULT:
		if not a.has(key):
			continue
		var v: Variant = a[key]
		var def: Variant = DEFAULT[key]
		if def is Color:
			if v is Color:
				out[key] = Color((v as Color).r, (v as Color).g, (v as Color).b, 1.0)
			elif v is String and Color.html_is_valid(v):
				out[key] = Color.html(v)
		elif def is bool:
			out[key] = bool(v)
		elif key == "top_sleeve":
			out[key] = v if str(v) in SLEEVES else DEFAULT[key]
		elif key in _KEYS_INDEX:
			out[key] = clampi(int(v), 0, choices(key).size() - 1)
		elif key == "zombie":
			out[key] = clampi(int(v), 0, ZOMBIE_STAGES)
		elif key == "zseed":
			out[key] = int(v) & 4294967295
		elif key == "suit":
			out[key] = clampi(int(v), 0, SUITS.size() - 1)
	if int(out.suit) > 0:
		out["top_sleeve"] = "long"
		out["pants_long"] = true
		out["pants_color"] = out["top_color"]
	var ids: Array = []
	var raw: Variant = a.get("accessories", [])
	if raw is Array:
		for id in raw:
			if acc_index(str(id)) >= 0 and not ids.has(str(id)) and ids.size() < MAX_ACCESSORIES:
				ids.append(str(id))
	out["accessories"] = ids
	var tints =  {}
	var rt: Variant = a.get("acc_tints", {})
	if rt is Dictionary:
		for id in ids:
			var c: Variant = (rt as Dictionary).get(id)
			if c is Color:
				tints[id] = Color((c as Color).r, (c as Color).g, (c as Color).b, 1.0)
			elif c is String and Color.html_is_valid(c):
				tints[id] = Color.html(c)
	out["acc_tints"] = tints
	return out


static func load_from_disk() -> Dictionary:
	var cfg =  ConfigFile.new()
	if cfg.load(FILE) != OK:
		return DEFAULT.duplicate(true)
	var a =  {}
	for key in DEFAULT:
		if not cfg.has_section_key("look", key):
			continue
		var v: Variant = cfg.get_value("look", key)
		a[key] = Color.html(v) if DEFAULT[key] is Color and v is String and Color.html_is_valid(v) else v
	a["zombie"] = 0
	return normalize(a)


static func save_to_disk(a: Dictionary) -> void :
	var cfg =  ConfigFile.new()
	for key in DEFAULT:
		var v: Variant = a.get(key, DEFAULT[key])
		if v is Color:
			v = (v as Color).to_html(false)
		elif key == "acc_tints":
			var t =  {}
			for id in (v as Dictionary):
				t[id] = ((v as Dictionary)[id] as Color).to_html(false)
			v = t
		cfg.set_value("look", key, v)
	cfg.save(FILE)


static func to_bytes(a: Dictionary) -> PackedByteArray:
	a = normalize(a)
	var w =  NetWriter.new()
	var flags =  SLEEVES.find(a.top_sleeve) | (4 if a.pants_long else 0) | (8 if a.gloves else 0)\
	| (16 if a.eye_all_white else 0) | (int(a.suit) << 5)
	w.u8(flags)
	for key in _KEYS_INDEX:
		w.u8(int(a[key]))
	for key in _KEYS_COLOR:
		_rgb(w, a[key])
	var ids: Array = a.accessories
	w.u8(ids.size())
	for id in ids:
		w.u8(acc_index(id))
		var tinted: bool = (a.acc_tints as Dictionary).has(id)
		w.u8(1 if tinted else 0)
		_rgb(w, a.acc_tints[id] if tinted else Color.BLACK)
	w.u8(int(a.zombie))
	w.u32(int(a.zseed))
	return w.bytes()


static func from_bytes(data: PackedByteArray) -> Dictionary:
	if data.size() < 25:
		return DEFAULT.duplicate(true)
	var r =  NetReader.new(data)
	var flags =  r.u8()
	var a =  {
		"top_sleeve": SLEEVES[clampi(flags & 3, 0, 2)], 
		"pants_long": (flags & 4) != 0, 
		"gloves": (flags & 8) != 0, 
		"eye_all_white": (flags & 16) != 0, 
		"suit": (flags >> 5) & 7, 
	}
	for key in _KEYS_INDEX:
		a[key] = r.u8()
	for key in _KEYS_COLOR:
		a[key] = Color8(r.u8(), r.u8(), r.u8())
	var ids: Array = []
	var tints =  {}
	var n =  mini(r.u8(), MAX_ACCESSORIES)
	for i in n:
		var idx =  r.u8()
		var tinted =  r.u8() == 1
		var c =  Color8(r.u8(), r.u8(), r.u8())
		if idx < ACCESSORIES.size():
			var id: String = ACCESSORIES[idx][0]
			ids.append(id)
			if tinted:
				tints[id] = c
	a["accessories"] = ids
	a["acc_tints"] = tints
	if r.ok and r.left() >= 5:
		a["zombie"] = r.u8()
		a["zseed"] = r.u32()
	if not r.ok:
		return DEFAULT.duplicate(true)
	return normalize(a)


static func clean(data: PackedByteArray) -> PackedByteArray:
	var a =  from_bytes(data)
	a["zombie"] = 0
	a["zseed"] = 0
	return to_bytes(a)


static func zombie_random(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = hash([randi(), randi(), Time.get_ticks_usec()])
	var who =  NpcProfile.new()
	who.preset = ZOMBIE_IDENTITY[rng.rand_weighted(PackedFloat32Array(W_ZOMBIE_IDENTITY))]
	var a =  who.look(rng)
	var ids: Array = []
	for id in a.accessories:
		var slot: String = ACCESSORIES[acc_index(id)][4]
		if rng.randf() < (ZOMBIE_KEEP_HAT if slot == "hat" else ZOMBIE_KEEP_FACE):
			ids.append(id)
	var tints =  {}
	for id in ids:
		if (a.acc_tints as Dictionary).has(id):
			tints[id] = a.acc_tints[id]
	a.accessories = ids
	a.acc_tints = tints
	a.eye_all_white = false
	a.zombie = rng.rand_weighted(PackedFloat32Array(W_ZOMBIE_STAGE)) + 1
	a.zseed = rng.randi()
	return a


static func random(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = hash([randi(), randi(), Time.get_ticks_usec()])
	var a =  DEFAULT.duplicate(true)
	var r =  rng.randf()
	a.top_sleeve = "short" if r < 0.55 else ("long" if r < 0.9 else "vest")
	a.top_color = hex(TOP_COLORS[rng.randi_range(0, TOP_COLORS.size() - 1)])
	a.pants_long = rng.randf() < 0.85
	a.pants_color = hex(PANTS_COLORS[rng.randi_range(0, PANTS_COLORS.size() - 1)])
	a.gloves = rng.randf() < 0.3
	a.glove_color = hex(GLOVE_COLORS[rng.randi_range(0, 2)])
	a.skin_color = hex(SKIN_COLORS[rng.rand_weighted(PackedFloat32Array(W_SKIN))])
	a.eye_color = hex(EYE_COLORS[rng.rand_weighted(PackedFloat32Array(W_EYE))])
	a.eye_all_white = rng.randf() < ALL_WHITE_CHANCE
	a.hair_style = rng.rand_weighted(PackedFloat32Array(W_HAIR))
	a.hair_color = hex(HAIR_COLORS[rng.rand_weighted(PackedFloat32Array(W_HAIR_COLOR))])
	a.beard = rng.rand_weighted(PackedFloat32Array(W_BEARD))
	a.brows = rng.rand_weighted(PackedFloat32Array(W_BROWS))
	a.eye_expr = rng.rand_weighted(PackedFloat32Array(W_EYE_EXPR))
	a.mouth_expr = rng.rand_weighted(PackedFloat32Array(W_MOUTH_EXPR))
	var ids: Array = []
	var tints =  {}
	if rng.randf() < COVER_CHANCE:
		ids.append(_pick(rng, "whole"))
	else:
		if rng.randf() < HAT_CHANCE:
			ids.append(_pick(rng, "hat"))
		if rng.randf() < EYEWEAR_CHANCE:
			ids.append(_pick(rng, "eyes"))
		elif rng.randf() < MASK_CHANCE:
			ids.append(_pick(rng, "face"))
	for id in ids:
		if rng.randf() < TINT_CHANCE:
			tints[id] = hex(ACC_COLORS[rng.randi_range(0, ACC_COLORS.size() - 1)])
	a.accessories = ids
	a.acc_tints = tints
	return a


static func _pick(rng: RandomNumberGenerator, slot: String) -> String:
	var pool: Array = []
	for item in ACCESSORIES:
		if item[4] == slot:
			pool.append(item[0])
	return pool[rng.randi_range(0, pool.size() - 1)]


static func _rgb(w: NetWriter, c: Color) -> void :
	w.u8(c.r8)
	w.u8(c.g8)
	w.u8(c.b8)
