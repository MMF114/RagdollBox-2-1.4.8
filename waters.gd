class_name Waters

const BOTTOM_SLACK =  0.1
const RIPPLE_REACH =  0.6
const COLUMN_TRIES =  6

static var bodies: Array[WaterBody] = []


static func body_at(p: Vector3, above: float = 0.0) -> WaterBody:
	var best: WaterBody = null
	for w in bodies:
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var top =  w.surface_y()
		if p.y > top + above or (best != null and top <= best.surface_y()):
			continue
		if p.y >= w.floor_at(p) - BOTTOM_SLACK:
			best = w
	return best


static func in_water(p: Vector3) -> bool:
	return body_at(p) != null


static func surface_at(p: Vector3, above: float = 0.0) -> float:
	var w =  body_at(p, above)
	return w.surface_y() if w != null else - INF


static func depth_at(p: Vector3) -> float:
	var w =  body_at(p)
	return maxf(0.0, w.surface_y() - p.y) if w != null else 0.0


static func column_at(space: PhysicsDirectSpaceState3D, p: Vector3, mask: int = 1) -> float:
	var w =  body_at(p, RIPPLE_REACH)
	if w == null:
		return 0.0
	var top =  w.surface_y()
	var bottom =  w.floor_at(p) - BOTTOM_SLACK
	if space != null:
		var q =  PhysicsRayQueryParameters3D.create(Vector3(p.x, minf(p.y, top) + 0.01, p.z), Vector3(p.x, bottom, p.z), mask)
		var skip: Array[RID] = []
		for i in COLUMN_TRIES:
			var hit =  space.intersect_ray(q)
			if hit.is_empty():
				break
			if hit.collider is PhysicsBody3D and not (hit.collider is StaticBody3D):
				skip.append(hit.rid)
				q.exclude = skip
				continue
			bottom = maxf(bottom, (hit.position as Vector3).y)
			break
	return maxf(0.0, top - bottom)


static func ray_under(from: Vector3, dir: Vector3, max_d: float) -> Array:
	var out: Array = []
	for w in bodies:
		if not is_instance_valid(w) or not w.is_inside_tree():
			continue
		var s =  w.ray_span(from, dir, max_d)
		if s.y > s.x and s.y > 0.0:
			out.append([s.x, s.y, w])
	out.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


static func ripple(p: Vector3, strength: float) -> void :
	var w =  body_at(p, RIPPLE_REACH)
	if w != null and absf(p.y - w.surface_y()) <= RIPPLE_REACH:
		w.ripple(p, strength)
