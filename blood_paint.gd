class_name BloodPaint
extends RefCounted

const SHEET =  "res://resources/fx/textures/machine_blood.png"
const ABSORB =  preload("res://resources/fx/shaders/machine_blood_absorb.gdshader")
const LIT =  preload("res://resources/fx/shaders/machine_blood.gdshader")
const GAP =  16
const STAMPS =  {
	"smear": [224, 28, 6, 2, 256, 0], 
	"scrape": [224, 28, 4, 2, 256, 96], 
	"spatter": [48, 48, 8, 8, 60, 160], 
	"fling": [32, 80, 8, 8, 60, 216], 
	"specks": [64, 64, 6, 6, 80, 304], 
	"curtain": [112, 96, 4, 4, 124, 376], 
	"drip": [14, 36, 8, 8, 60, 474], 
}

static var _bank =  {}

var cols: int
var rows: int
var dirty =  false

var _mi: MeshInstance3D
var _wrap: bool
var _frame: Vector4
var _img: Image
var _tex: ImageTexture
var _mats: Array[ShaderMaterial] = []
var _landed =  0.0


func _init(mi: MeshInstance3D, wide: int, tall: int, wrap: bool, frame: Vector4) -> void :
	_mi = mi
	cols = wide
	rows = tall
	_wrap = wrap
	_frame = frame
	if not Net.dedicated and DisplayServer.get_name() != "headless":
		BloodPaint.stamps("smear")
		_ready()


static func stamps(kind: String) -> Array:
	if _bank.is_empty():
		var sheet =  (load(SHEET) as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_LA8)
		for key: String in STAMPS:
			var sp: Array = STAMPS[key]
			var list: Array[Image] = []
			for i in int(sp[2]):
				var cut =  sheet.get_region(Rect2i((i % int(sp[3])) * int(sp[4]), int(sp[5]) + (i / int(sp[3])) * (int(sp[1]) + 4), int(sp[0]), int(sp[1])))
				list.append(cut)
				if key != "fling":
					var turned =  cut.duplicate() as Image
					turned.flip_x()
					list.append(turned)
			_bank[key] = list
	return _bank[kind]


func put(kind: String, face: int, at: Vector2i) -> void :
	_ready()
	var list =  BloodPaint.stamps(kind)
	var s: Image = list[randi() % list.size()]
	var size =  s.get_size()
	var top =  maxi(0, - at.y)
	var bottom =  mini(size.y, rows - at.y)
	if bottom <= top:
		return
	var src =  Rect2i(0, top, size.x, bottom - top)
	var y =  face * (rows + GAP) + at.y + top
	var x =  posmod(at.x, cols) if _wrap else at.x
	_img.blend_rect(s, src, Vector2i(x, y))
	if _wrap and x + size.x > cols:
		_img.blend_rect(s, src, Vector2i(x - cols, y))
	dirty = true


func put_at(kind: String, face: int, centre: Vector2) -> void :
	var sp: Array = STAMPS[kind]
	put(kind, face, Vector2i(roundi(centre.x) - int(sp[0]) / 2, roundi(centre.y) - int(sp[1]) / 2))


func flush(time: float) -> void :
	if not dirty:
		return
	dirty = false
	_landed = time
	_tex.update(_img)
	for m in _mats:
		m.set_shader_parameter("landed", _landed)


func wash() -> void :
	if _img == null:
		return
	_img = null
	_tex = null
	_mats.clear()
	dirty = false
	if is_instance_valid(_mi):
		_mi.material_overlay = null


func _ready() -> void :
	if _img != null:
		return
	var h =  (rows + GAP) * 2
	_img = Image.create(cols, h, false, Image.FORMAT_LA8)
	_tex = ImageTexture.create_from_image(_img)
	for shader: Shader in [ABSORB, LIT]:
		var m =  ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("paint", _tex)
		m.set_shader_parameter("polar", _wrap)
		m.set_shader_parameter("frame", _frame)
		m.set_shader_parameter("texel", Vector2(1.0 / cols, 1.0 / h))
		m.set_shader_parameter("used", float(rows) / float(rows + GAP))
		_mats.append(m)
	_mats[0].render_priority = BloodSpecks.PRIORITY
	_mats[1].render_priority = BloodSpecks.LIT_PRIORITY
	_mats[0].next_pass = _mats[1]
	_mi.material_overlay = _mats[0]
