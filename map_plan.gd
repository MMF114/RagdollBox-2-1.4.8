



class_name MapPlan
extends Control


const TEX_COLOR =  {
	"ground": Color("#9f9c92"), "grass": Color("#5e863e"), "brick": Color("#b0a9a2"), 
	"plaster": Color("#cfcfcf"), "wood": Color("#7c552e"), "metal": Color("#d1d2d4"), 
	"stone": Color("#a9a9a9"), "tile": Color("#d3e6e6"), "sand": Color("#d7c39a"), 
	"roof": Color("#989898"), "asphalt": Color("#3d3e40"), "concrete": Color("#a09d96"), "cmu": Color("#d8d4cc"), 
	"ceiling": Color("#e5e3dd"), "carpet": Color("#4a3f56"), "fabric": Color("#b3b3b3"), "corrugated": Color("#afb1b2"), 
	"goods": Color("#b1b1b1"), "carton": Color("#d9d9d9"), "bottles": Color("#858585"), 
}
const BG =  Color(0.06, 0.07, 0.08)
const PAD =  0.06

var map: Dictionary = {}:
	set(v):
		map = v
		plan = plan_of(v)

var plan: Dictionary = {}:
	set(v):
		plan = v
		_polys = v.get("polys", []) if v.get("polys") is Array else []
		_rect = v.get("rect", Rect2()) if v.get("rect") is Rect2 else Rect2()
		_spawns.clear()
		for sp in (v.get("spawns", []) if v.get("spawns") is Array else []):
			if sp is Vector2:
				_spawns.append(sp)
		queue_redraw()

var frame =  Rect2(0.0, 0.0, 1.0, 1.0):
	set(v):
		frame = v
		queue_redraw()

var _polys: Array = []
var _rect =  Rect2()
var _spawns: Array[Vector2] = []


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


static func plan_of(m: Dictionary, sum: Dictionary = {}) -> Dictionary:
	var polys: Array = []
	var radians =  m.has("version") or m.has("exportedAt")
	var objects: Array = m.get("objects") if m.get("objects") is Array else []
	for obj in objects:
		if not (obj is Dictionary) or not (obj as Dictionary).has("type"):
			continue
		var b =  MapBuilder.read_basis(obj, radians)
		var p =  MapBuilder.vec3_of(obj.get("position"), Vector3.ZERO)
		var s =  MapBuilder.vec3_of(obj.get("scale"), Vector3.ONE).abs() * 0.5
		var pts =  PackedVector2Array()
		for c: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
			var w =  p + b * (c * s)
			pts.append(Vector2(w.x, w.z))
		var col: Color = TEX_COLOR.get(str(obj.get("tex", "")), MapBuilder.color_of(obj.get("color"), Color("#c5c9cf")))
		var top =  p.y + absf((b * Vector3(0, s.y, 0)).y)
		if MapBuilder.flag(obj.get("transparent"), false):
			col.a = 0.35
		polys.append([pts, col, top])
	polys.sort_custom( func(a: Array, c: Array) -> bool: return float(a[2]) < float(c[2]))
	if sum.is_empty():
		sum = MapBuilder.summarize(m)
	var spawns: Array = []
	for sp: Vector3 in sum.spawns:
		spawns.append(Vector2(sp.x, sp.z))
	return {"polys": polys, "rect": sum.rect, "spawns": spawns}


func _draw() -> void :
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if _rect.size.x <= 0.0 or _rect.size.y <= 0.0:
		return
	var area =  Rect2(size * frame.position, size * frame.size)
	var avail =  area.size * (1.0 - PAD * 2.0)
	var k =  minf(avail.x / _rect.size.x, avail.y / _rect.size.y)
	var off =  area.position + (area.size - _rect.size * k) * 0.5 - _rect.position * k
	var pts =  PackedVector2Array()
	var cols =  PackedColorArray()
	var idx =  PackedInt32Array()
	pts.resize(_polys.size() * 20)
	cols.resize(_polys.size() * 20)
	idx.resize(_polys.size() * 30)
	var edge =  Color(0, 0, 0, 0.35)
	var v =  0
	var t =  0
	for poly in _polys:
		var src: PackedVector2Array = poly[0]
		if src.size() != 4:
			continue

		var col: Color = poly[1]
		var lift =  clampf(float(poly[2]) / 12.0, 0.0, 0.35)
		col = col.lerp(Color(1, 1, 1, col.a), lift) * Color(0.8, 0.8, 0.8, 1.0)
		var q: Array[Vector2] = []
		for j in 4:
			q.append(src[j] * k + off)
		_quad(pts, cols, idx, v, t, q[0], q[1], q[2], q[3], col)
		v += 4
		t += 6
		for j in 4:
			var a =  q[j]
			var c =  q[(j + 1) % 4]
			var nrm =  (c - a).normalized().orthogonal() * 0.5
			_quad(pts, cols, idx, v, t, a + nrm, c + nrm, c - nrm, a - nrm, edge)
			v += 4
			t += 6
	if t > 0:
		pts.resize(v)
		cols.resize(v)
		idx.resize(t)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	for s in _spawns:
		var sp =  s * k + off
		draw_circle(sp, 6.0, Color(0, 0, 0, 0.6))
		draw_circle(sp, 4.5, UIStyle.ACCENT)


static func _quad(pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, v: int, t: int, 
		a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void :
	pts[v] = a
	pts[v + 1] = b
	pts[v + 2] = c
	pts[v + 3] = d
	for j in 4:
		cols[v + j] = col
	idx[t] = v
	idx[t + 1] = v + 1
	idx[t + 2] = v + 2
	idx[t + 3] = v
	idx[t + 4] = v + 2
	idx[t + 5] = v + 3
