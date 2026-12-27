







class_name DollAnatomy
extends RefCounted

enum {NONE, BRAIN, C_SPINE, SPINE, HEART, LUNG, LIVER, KIDNEY, STOMACH, GUT, EYE, BONE, CORD}
const NAMES =  ["none", "brain", "c_spine", "spine", "heart", "lung", "liver", "kidney", 
	"stomach", "gut", "eye", "bone", "cord"]

const DATA =  "res://resources/anatomy/anatomy.res"

const ORGANS =  ["brain", "eye_r", "eye_l", "cord", "heart", "lung_r", "lung_l", "liver", "stomach", 
	"kidney_r", "kidney_l", "gut", "spine"]
const ORGAN_NAMES =  {
	"brain": "脑", "eye_r": "右眼", "eye_l": "左眼", "cord": "颈髓", "heart": "心脏", "lung_r": "右肺", 
	"lung_l": "左肺", "liver": "肝脏", "stomach": "胃", "kidney_r": "右肾", "kidney_l": "左肾", "gut": "肠", 
	"spine": "脊髓", 
}
const ORGAN_CAP =  {
	"brain": 0.5, "eye_r": 0.3, "eye_l": 0.3, "cord": 0.5, "heart": 0.6, "lung_r": 0.7, "lung_l": 0.7, 
	"liver": 0.7, "stomach": 0.75, "kidney_r": 0.45, "kidney_l": 0.45, "gut": 1.15, "spine": 0.5, 
}






const RIFLE_DEPTH =  0.6
const PISTOL_DEPTH =  0.35
const FRAGMENT_DEPTH =  0.06
const BLUNT_POWER =  0.3
const CORD_R =  0.0085
const CORD_STEP =  0.001

static var _data: DollAnatomyData
static var _cords: Dictionary = {}


static func data() -> DollAnatomyData:
	if _data == null and ResourceLoader.exists(DATA):
		_data = load(DATA) as DollAnatomyData
	return _data


static func depth_of(power: float) -> float:
	if power >= BloodSpray.RIFLE_POWER:
		return RIFLE_DEPTH
	if power >= BloodSpray.PISTOL_POWER:
		return PISTOL_DEPTH
	if power > BLUNT_POWER:
		return FRAGMENT_DEPTH
	return 0.0



static func at(part: String, local: Vector3) -> int:
	var d =  data()
	if d == null or not d.parts.has(part):
		return NONE
	var p: Dictionary = d.parts[part]
	var dims: Vector3i = p.dims
	var cell: float = p.cell
	var size =  Vector3(dims) * cell
	var q =  (local + size * 0.5) / cell
	var i =  floori(q.x)
	var j =  floori(q.y)
	var k =  floori(q.z)
	if i < 0 or j < 0 or k < 0 or i >= dims.x or j >= dims.y or k >= dims.z:
		return NONE
	return (p.tags as PackedByteArray)[(i * dims.y + j) * dims.z + k]





static func along(part: String, from: Vector3, dir: Vector3, length: float) -> Array:
	var out: Array = []
	var d =  data()
	if d == null or not d.parts.has(part) or length <= 0.0:
		return out
	var cell: float = (d.parts[part] as Dictionary).cell
	var step =  cell * 0.5
	var seen =  {}
	var n =  int(ceil(length / step))
	var u =  dir.normalized()
	for s in n + 1:
		var t =  minf(s * step, length)
		var tag =  at(part, from + u * t)
		if tag != NONE and not seen.has(tag):
			seen[tag] = true
			out.append([tag, t, from + u * t])
	if seen.has(C_SPINE):
		var m =  int(ceil(length / CORD_STEP))
		for s in m + 1:
			var t =  minf(s * CORD_STEP, length)
			if on_cord(part, from + u * t):
				var at =  0
				while at < out.size() and float(out[at][1]) <= t:
					at += 1
				out.insert(at, [CORD, t, from + u * t])
				break
	return out


static func cord_line(part: String) -> Dictionary:
	if _cords.has(part):
		return _cords[part]
	var line =  {}
	var d =  data()
	if d != null and d.parts.has(part):
		var p: Dictionary = d.parts[part]
		var dims: Vector3i = p.dims
		var cell: float = p.cell
		var size =  Vector3(dims) * cell
		var tags: PackedByteArray = p.tags
		var rows =  {}
		for i in dims.x:
			for j in dims.y:
				for k in dims.z:
					if tags[(i * dims.y + j) * dims.z + k] != C_SPINE:
						continue
					var c: Vector3 = rows.get(j, Vector3.ZERO)
					rows[j] = c + Vector3((i + 0.5) * cell - size.x * 0.5, (k + 0.5) * cell - size.z * 0.5, 1.0)
		for j in rows:
			var c: Vector3 = rows[j]
			line[j] = Vector2(c.x / c.z, c.y / c.z)
		if not line.is_empty():
			line["cell"] = cell
			line["half_y"] = size.y * 0.5
	_cords[part] = line
	return line


static func on_cord(part: String, local: Vector3) -> bool:
	var line =  cord_line(part)
	if line.is_empty():
		return false
	var j =  floori((local.y + float(line.half_y)) / float(line.cell))
	if not line.has(j):
		return false
	var c: Vector2 = line[j]
	return Vector2(local.x - c.x, local.z - c.y).length() <= CORD_R


static func organ_key(tag: int, local: Vector3) -> String:
	match tag:
		BRAIN: return "brain"
		CORD: return "cord"
		SPINE: return "spine"
		HEART: return "heart"
		LIVER: return "liver"
		STOMACH: return "stomach"
		GUT: return "gut"
		LUNG: return "lung_r" if local.x < 0.0 else "lung_l"
		KIDNEY: return "kidney_r" if local.x < 0.0 else "kidney_l"
		EYE: return "eye_r" if local.x < 0.0 else "eye_l"
	return ""


static func has(track: Array, tag: int) -> bool:
	for e in track:
		if int(e[0]) == tag:
			return true
	return false
