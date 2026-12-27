class_name DollCells
extends RefCounted

const SLIVER =  6e-05
const THIN =  0.012
const CELLS_MAX =  6
const PATCH_N =  5
const EDGE_MIN =  2
const PATCH_IN =  0.006
const SCRAP_MIN =  6e-05


class Cell extends RefCounted:
	var id =  0
	var part =  ""
	var half =  Vector3.ONE
	var off =  Vector3.ZERO
	var planes: Array = []
	var host =  ""
	var rel =  Transform3D.IDENTITY
	var points =  PackedVector3Array()
	var volume =  0.0
	var centre =  Vector3.ZERO
	var node: MeshInstance3D
	var scrap: SawScrap

	func has(p: Vector3, slack =  0.0) -> bool:
		for pl: Array in planes:
			if (pl[0] as Vector3).dot(p) > float(pl[1]) + slack:
				return false
		return true

	func on_side(n: Vector3, d: float) -> Cell:
		var c =  Cell.new()
		c.part = part
		c.half = half
		c.off = off
		c.planes = planes.duplicate()
		c.planes.append([n, d])
		c.host = host
		c.rel = rel
		c.measure()
		return c

	func measure() -> void :
		points = DollCells.hull_points(half, off, planes)
		volume = 0.0
		centre = Vector3.ZERO
		if points.size() < 4:
			return
		const N =  7
		var hit =  0
		for i in N:
			for j in N:
				for k in N:
					var p =  off + Vector3((i + 0.5) / N * 2.0 - 1.0, (j + 0.5) / N * 2.0 - 1.0, (k + 0.5) / N * 2.0 - 1.0) * half
					if has(p):
						hit += 1
						centre += p
		if hit == 0:
			return
		centre /= hit
		volume = 8.0 * half.x * half.y * half.z * hit / float(N * N * N)


var rd: Ragdoll
var parts: Dictionary = {}
var faces: Dictionary = {}
var scraps: Dictionary = {}
var hidden: Array[MeshInstance3D] = []
var _patches =  {}
var _whole =  {}
var version =  0

var _next =  1
var _scrap_next =  1


func _init(doll: Ragdoll) -> void :
	rd = doll


static var verbose =  false


static func hull_points(half: Vector3, off: Vector3, planes: Array) -> PackedVector3Array:
	var polys: Array[PackedVector3Array] = []
	for a in 3:
		for s in [-1.0, 1.0]:
			var u =  (a + 1) % 3
			var v =  (a + 2) % 3
			var poly =  PackedVector3Array()
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p =  Vector3.ZERO
				p[a] = float(s) * half[a]
				p[u] = c.x * half[u]
				p[v] = c.y * half[v]
				poly.append(p + off)
			polys.append(poly)
	for pl: Array in planes:
		var n: Vector3 = pl[0]
		var d: float = pl[1]
		var next: Array[PackedVector3Array] = []
		var rim =  PackedVector3Array()
		for poly in polys:
			var out =  PackedVector3Array()
			var m =  poly.size()
			for i in m:
				var p =  poly[i]
				var q =  poly[(i + 1) % m]
				var hp =  n.dot(p) - d
				var hq =  n.dot(q) - d
				if hp <= 0.0:
					out.append(p)
				if (hp < 0.0 and hq > 0.0) or (hp > 0.0 and hq < 0.0):
					var x =  p.lerp(q, hp / (hp - hq))
					out.append(x)
					rim.append(x)
			if out.size() >= 3:
				next.append(out)
		if rim.size() >= 3:
			var f =  SawCut.frame(n)
			var mid =  Vector3.ZERO
			for p in rim:
				mid += p
			mid /= rim.size()
			var flat =  PackedVector2Array()
			for p in rim:
				flat.append(Vector2((p - mid).dot(f[0]), (p - mid).dot(f[1])))
			var ring =  Geometry2D.convex_hull(flat)
			var cap =  PackedVector3Array()
			for q in ring:
				cap.append(mid + (f[0] as Vector3) * q.x + (f[1] as Vector3) * q.y)
			if cap.size() >= 3:
				next.append(cap)
		polys = next
	var seen =  {}
	var pts =  PackedVector3Array()
	for poly in polys:
		for p in poly:
			var key =  (p * 2000.0).round()
			if not seen.has(key):
				seen[key] = true
				pts.append(p)
	return pts


func whole(part: String) -> bool:
	return not parts.has(part)


func of(part: String) -> Array:
	if parts.has(part):
		return parts[part]
	var b =  SawCut.box_of(rd.body(part))
	var c =  Cell.new()
	c.part = part
	c.half = b[0]
	c.off = b[1]
	c.host = part
	var m: Array = _whole.get(part, [])
	if m.is_empty() or m[0] != c.half or m[1] != c.off:
		c.measure()
		_whole[part] = [c.half, c.off, c.points, c.volume, c.centre]
	else:
		c.points = m[2]
		c.volume = m[3]
		c.centre = m[4]
	return [c]


func find(part: String, id: int) -> Cell:
	for c: Cell in of(part):
		if c.id == id:
			return c
	return null


func carried(body: String) -> Array:
	var out =  []
	if not rd.bodies.has(body):
		return out
	for c: Cell in of(body):
		if c.host == body:
			out.append(c)
	for p: String in parts:
		if p == body:
			continue
		for c: Cell in parts[p]:
			if c.host == body:
				out.append(c)
	return out


func split(part: String, id: int, n: Vector3, d: float, rest: bool) -> Array[String]:
	var fresh_list =  not parts.has(part)
	var list: Array = of(part)
	var cell: Cell = null
	for c: Cell in list:
		if c.id == id:
			cell = c
	if cell == null or cell.host == "" or list.size() >= CELLS_MAX or cell.planes.size() >= DollSection.CELL_PLANES:
		return []
	var a =  cell.on_side(n, d - DollSaw.KERF_R)
	var b =  cell.on_side( - n, - d - DollSaw.KERF_R)
	if verbose:
		print("  split %s.%d n %s d %.3f -> %.2f L + %.2f L" % [part, id, n.snapped(Vector3.ONE * 0.01), d, a.volume * 1000.0, b.volume * 1000.0])
	var keep: Array = []
	for c: Cell in [a, b]:
		if not _tiny(c, n):
			keep.append(c)
	if keep.is_empty():
		return []
	if keep.size() == 1 and cell.volume - (keep[0] as Cell).volume < SLIVER:
		return []
	if fresh_list and not rd.bodies.has(part):
		return []
	list.erase(cell)
	for c: Cell in keep:
		c.id = _next
		_next += 1
		list.append(c)
	if is_instance_valid(cell.node):
		cell.node.queue_free()
	if cell.scrap != null:
		a.scrap = cell.scrap
		b.scrap = cell.scrap
	parts[part] = list
	version += 1
	if rd.avatar != null and rd.avatar.gore != null:
		rd.avatar.gore.unsaw(part)
	return _resolve(part, keep, n, d, rest)


func remesh(part: String, mesh: Mesh) -> void :
	for c: Cell in parts.get(part, []):
		if is_instance_valid(c.node):
			c.node.mesh = mesh
		elif is_instance_valid(c.scrap):
			var p =  c.scrap.piece(c)
			if p != null:
				p.mesh = mesh


func _tiny(c: Cell, n: Vector3) -> bool:
	if c.volume < SLIVER or c.points.size() < 4:
		return true
	var lo =  INF
	var hi =  - INF
	for p in c.points:
		var t =  n.dot(p)
		lo = minf(lo, t)
		hi = maxf(hi, t)
	return hi - lo < THIN


func _resolve(part: String, fresh: Array, n: Vector3, d: float, rest: bool) -> Array[String]:
	var nodes: Array[Cell] = []
	var index =  {}
	for p: String in rd.bodies:
		if rd.gone_parts.has(p) and not parts.has(p):
			continue
		for c: Cell in of(p):
			if c.host != "" and not rd.gone_parts.has(c.host):
				index[c] = nodes.size()
				nodes.append(c)
	var links: Array = []
	links.resize(nodes.size())
	for i in nodes.size():
		links[i] = []
	var by_part =  {}
	for c in nodes:
		if not by_part.has(c.part):
			by_part[c.part] = []
		(by_part[c.part] as Array).append(c)
	var joint_edge =  {}
	for child: String in DollRig.PARENT:
		var parent: String = DollRig.PARENT[child]
		if not by_part.has(child) or not by_part.has(parent):
			continue
		var tally =  {}
		for s: Array in _patch(child, parent):
			var pc =  _at(by_part[parent], s[0])
			var cc =  _at(by_part[child], s[1])
			if pc == null or cc == null:
				continue
			var joined =  (pc.host == parent and cc.host == child and not rd.cut_at.has(child)) or pc.host == cc.host
			if joined:
				var key =  [pc, cc]
				tally[key] = int(tally.get(key, 0)) + 1
		var pcs =  {}
		var ccs =  {}
		for key: Array in tally:
			if int(tally[key]) >= EDGE_MIN:
				pcs[key[0]] = true
				ccs[key[1]] = true
		var keep: Array = []
		if pcs.size() > 1 and ccs.size() == 1:
			keep = [_pivot_key(tally, 0, rd.joint_offset(child, parent))]
		elif ccs.size() > 1 and pcs.size() == 1:
			keep = [_pivot_key(tally, 1, rd.joint_offset(child, child))]
		else:
			var top =  {}
			for key: Array in tally:
				if int(tally[key]) < EDGE_MIN:
					continue
				var cc: Cell = key[1]
				if not top.has(cc) or int(tally[key]) > int(tally[top[cc]]):
					top[cc] = key
			keep = top.values()
		for key: Array in keep:
			(links[index[key[0]]] as Array).append(key[1])
			(links[index[key[1]]] as Array).append(key[0])
			if (key[0] as Cell).host == parent and (key[1] as Cell).host == child:
				joint_edge[child] = true
	var comp =  {}
	var comps: Array = []
	for c in nodes:
		if comp.has(c):
			continue
		var group: Array[Cell] = [c]
		comp[c] = comps.size()
		var at =  0
		while at < group.size():
			for o: Cell in links[index[group[at]]]:
				if not comp.has(o):
					comp[o] = comps.size()
					group.append(o)
			at += 1
		comps.append(group)
	var stays =  {}
	for body: String in rd.bodies:
		var own: Array[Cell] = []
		for c in nodes:
			if c.host == body:
				own.append(c)
		if own.is_empty():
			continue
		var best =  -1
		var best_score =  -1.0
		for c in own:
			var ci: int = comp[c]
			var score =  0.0
			for o in own:
				if comp[o] != ci or o.part != body:
					continue
				score += o.volume
				for l: Cell in links[index[o]]:
					if l.host != body:
						score += 1.0
			if score > best_score:
				best_score = score
				best = ci
		stays[body] = best
	var touched =  {}
	for c: Cell in fresh:
		if c.host != "":
			touched[c.host] = true
	var homeless =  {}
	for c in nodes:
		if stays.get(c.host, -1) == comp[c]:
			continue
		var target =  ""
		var seen =  {c: true}
		var queue: Array[Cell] = [c]
		var at =  0
		while at < queue.size() and target == "":
			for o: Cell in links[index[queue[at]]]:
				if seen.has(o):
					continue
				seen[o] = true
				if stays.get(o.host, -1) == comp[c]:
					target = o.host
					break
				queue.append(o)
			at += 1
		touched[c.host] = true
		if target == "":
			var key: int = comp[c]
			if not homeless.has(key):
				homeless[key] = []
			(homeless[key] as Array).append(c)
			continue
		_move(c, target, rest)
		touched[target] = true
	var joints: Array[String] = []
	for child: String in DollRig.PARENT:
		var parent: String = DollRig.PARENT[child]
		if rd.cut_at.has(child) or rd.gone_parts.has(child) or rd.gone_parts.has(parent) or not rd.bodies.has(child):
			continue
		if not stays.has(child) or not stays.has(parent):
			continue
		if stays[child] != stays[parent] or not joint_edge.has(child):
			joints.append(child)
	for key: int in homeless:
		_loose(homeless[key], rest)
	for body: String in touched:
		settle(body)
	carry(part)
	_note_faces(joints, part, fresh, n, d)
	if verbose:
		print("    comps %d joints %s moved %s" % [comps.size(), joints, fresh.map( func(c: Cell) -> String: return "%s.%d>%s" % [c.part, c.id, c.host if c.host != "" else "scrap"])])
	return joints


func _pivot_key(tally: Dictionary, side: int, pivot: Vector3) -> Array:
	var best: Array = []
	var best_out =  INF
	for key: Array in tally:
		if int(tally[key]) < EDGE_MIN:
			continue
		var out =  _outside(key[side], pivot)
		if best.is_empty() or out < best_out - 0.0005 or (absf(out - best_out) <= 0.0005 and int(tally[key]) > int(tally[best])):
			best = key
			best_out = out
	return best


static func _outside(c: Cell, p: Vector3) -> float:
	var out =  - INF
	for a in 3:
		out = maxf(out, absf(p[a] - c.off[a]) - c.half[a])
	for pl: Array in c.planes:
		out = maxf(out, (pl[0] as Vector3).dot(p) - float(pl[1]))
	return out


func _patch(child: String, parent: String) -> Array:
	if _patches.has(child):
		return _patches[child]
	var out =  []
	_patches[child] = out
	var stumps: DollStumps = rd.limbs.stumps if rd.limbs != null else null
	if stumps == null:
		return out
	var f =  stumps.face(parent, child)
	var ax: int = f.ax
	var ua: int = f.ua
	var va: int = f.va
	var sgn =  float(f.sgn)
	var centre: Vector2 = f.centre
	var ph: Vector2 = f.ph
	var to_child =  rd.rest_offset(child).affine_inverse()
	var hc =  rd.full_box(child) * 0.5
	for i in PATCH_N:
		for j in PATCH_N:
			var p =  Vector3.ZERO
			p[ax] = float(f.d) - sgn * PATCH_IN
			p[ua] = centre.x + ((i + 0.5) / PATCH_N * 2.0 - 1.0) * ph.x * 0.95
			p[va] = centre.y + ((j + 0.5) / PATCH_N * 2.0 - 1.0) * ph.y * 0.95
			var far =  p
			far[ax] = float(f.d) + sgn * PATCH_IN
			var q =  (to_child * far).clamp( - hc + Vector3.ONE * 0.002, hc - Vector3.ONE * 0.002)
			out.append([p, q])
	return out


func _at(list: Array, p: Vector3) -> Cell:
	for c: Cell in list:
		if c.has(p):
			return c
	return null


func rest_pose(part: String) -> Transform3D:
	var xf =  Transform3D.IDENTITY
	var p =  part
	while DollRig.PARENT.has(p):
		xf = rd.rest_offset(p) * xf
		p = DollRig.PARENT[p]
	return xf


func _move(c: Cell, target: String, rest: bool) -> void :
	var from =  c.host
	var shift: Transform3D
	if rest:
		shift = rest_pose(target).affine_inverse() * rest_pose(from)
	else:
		shift = rd.body(target).global_transform.affine_inverse() * rd.body(from).global_transform
	shift = Transform3D(shift.basis.orthonormalized(), shift.origin)
	_take(c, from)
	c.rel = shift * c.rel
	c.host = target
	if c.part == target:
		c.rel = Transform3D.IDENTITY


func _take(c: Cell, _from: String) -> void :
	if is_instance_valid(c.node):
		c.node.queue_free()
	c.node = null


func _loose(list: Array, rest: bool) -> void :
	var vol =  0.0
	for c: Cell in list:
		vol += c.volume
		_take(c, c.host)
	if not rest and vol >= SCRAP_MIN:
		var s =  SawScrap.make(rd, list, _scrap_next)
		if s != null:
			scraps[_scrap_next] = s
			for c: Cell in list:
				c.scrap = s
	_scrap_next += 1
	for c: Cell in list:
		c.host = ""
		c.node = null


func settle(body: String) -> void :
	var b =  rd.body(body)
	if b == null or rd.gone_parts.has(body):
		return
	var g =  rd.avatar.gore if rd.avatar != null else null
	if g != null:
		g.ragdoll = rd
	var own: Array = []
	var guests: Array = []
	for c: Cell in carried(body):
		if c.part == body:
			own.append(c)
		else:
			guests.append(c)
	if not parts.has(body):
		rd.set_solid(body, [], guests)
	else:
		rd.set_solid(body, own, guests)
		if g != null:
			g.keep_cells(body, own)
		if rd.limbs.structure != null:
			rd.limbs.structure.keep_cells(body, own)
	if Net.dedicated or rd.avatar == null:
		return
	var mi =  rd.avatar.part(body)
	if mi != null and parts.has(body):
		DollSection.dress(mi, rd, body, own)
	for c: Cell in guests:
		_show(c, body)


func _show(c: Cell, body: String) -> void :
	if is_instance_valid(c.node):
		return
	var src =  rd.avatar.part(c.part)
	var host =  rd.avatar.part(body)
	if src == null or host == null:
		return
	var node =  MeshInstance3D.new()
	node.name = "SawPiece_" + c.part
	node.mesh = src.mesh
	node.material_override = src.material_override.duplicate() if src.material_override != null else null
	node.material_overlay = src.material_overlay
	node.layers = src.layers
	node.cast_shadow = src.cast_shadow
	var kh =  (DollGeometry.PARTS[body].size as Vector3) / rd.full_box(body)
	var kc =  (DollGeometry.PARTS[c.part].size as Vector3) / rd.full_box(c.part)
	node.transform = Transform3D(Basis.from_scale(kh), Vector3.ZERO) * c.rel * Transform3D(Basis.from_scale(Vector3.ONE / kc), Vector3.ZERO)
	host.add_child(node)
	if body in PlayerAvatar.FP_HIDDEN_PARTS:
		rd.avatar.gear_added(node)
		node.tree_exiting.connect(rd.avatar.gear_removed.bind(node))
	c.node = node
	DollSection.dress(node, rd, c.part, [c])


func covered(part: String, joint: String) -> bool:
	if parts.is_empty():
		return false
	var parent: String = DollRig.PARENT.get(joint, "")
	if parent == "":
		return false
	if not parts.has(parent) and not parts.has(joint):
		return false
	if faces.has(joint):
		return true
	var mine =  0
	var all =  0
	for s: Array in _patch(joint, parent):
		all += 1
		var here =  _at(of(part), s[0] if part == parent else s[1])
		if here != null and here.host == part:
			mine += 1
	return mine * 10 < all * 9


func carry(part: String) -> void :
	var home =  rd.body(part)
	var b =  rd.bleeding
	if b != null:
		b.carry_wounds(part, func(p: Vector3) -> Array:
			var c =  _near(part, p)
			if c == null or c.host == "":
				return []
			return [c.host, c.rel])
	var mi =  rd.avatar.part(part) if rd.avatar != null else null
	if mi == null or Net.dedicated:
		return
	var k =  (DollGeometry.PARTS[part].size as Vector3) / rd.full_box(part)
	StuckBolts.carry(mi, func(p: Vector3) -> Variant:
		var c =  _near(part, p / k)
		if c == null:
			return false
		if c.host == part:
			return null
		if is_instance_valid(c.node):
			return c.node
		if is_instance_valid(c.scrap):
			return c.scrap
		return false)
	for m: MeshInstance3D in _gear(mi):
		var xf =  _local(mi, m)
		var c =  _owner(part, m.mesh.get_aabb(), xf, k)
		if c == null or c.host == part or not m.visible or hidden.has(m):
			continue
		hidden.append(m)
		m.visible = false
		var dest: MeshInstance3D = c.node if is_instance_valid(c.node) else (c.scrap.piece(c) if is_instance_valid(c.scrap) else null)
		if dest == null:
			continue
		var copy =  MeshInstance3D.new()
		copy.name = "SawGear"
		copy.mesh = m.mesh
		copy.material_override = m.material_override
		for i in m.get_surface_override_material_count():
			copy.set_surface_override_material(i, m.get_surface_override_material(i))
		copy.layers = m.layers
		copy.cast_shadow = m.cast_shadow
		copy.transform = xf
		dest.add_child(copy)
	_shed_armor(part, home)


func _gear(mi: MeshInstance3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n in mi.find_children("*", "MeshInstance3D", true, false):
		var m =  n as MeshInstance3D
		if m.mesh == null:
			continue
		var skip =  false
		var at: Node = m
		while at != mi and at != null:
			var nm =  str(at.name)
			if at.has_meta("saw_face") or nm.begins_with("Stump_") or nm.begins_with("SawPiece_") or nm.begins_with("StuckBolt") or nm == "SawGear":
				skip = true
				break
			at = at.get_parent()
		if not skip:
			out.append(m)
	return out


func _local(mi: Node3D, m: Node3D) -> Transform3D:
	var xf =  Transform3D.IDENTITY
	var at: Node = m
	while at != mi and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


func _owner(part: String, box: AABB, xf: Transform3D, k: Vector3) -> Cell:
	var count =  {}
	var best: Cell = null
	var most =  0
	for i in 3:
		for j in 3:
			for l in 3:
				var p =  (xf * (box.position + box.size * Vector3(i, j, l) * 0.5)) / k
				for c: Cell in of(part):
					if c.has(p):
						count[c] = int(count.get(c, 0)) + 1
						if int(count[c]) > most:
							most = count[c]
							best = c
						break
	if best != null:
		return best
	var mid =  (xf * box.get_center()) / k
	var least =  INF
	for c: Cell in of(part):
		var out =  0.0
		for pl: Array in c.planes:
			out = maxf(out, (pl[0] as Vector3).dot(mid) - float(pl[1]))
		if out < least:
			least = out
			best = c
	return best


func _shed_armor(part: String, home: DollPart) -> void :
	var a =  rd.armor
	if a == null or not is_instance_valid(home):
		return
	for slot in a.pieces.size():
		var p: Variant = a.pieces[slot]
		if p == null or not (ArmorKit.def(str(p.id)).parts as Array).has(part):
			continue
		if rd.is_inside_tree() and not Net.dedicated:
			for n in p.nodes:
				var src =  n as MeshInstance3D
				if is_instance_valid(src) and src.is_inside_tree() and src.mesh != null:
					LooseBody.from_part(src, rd.get_tree().current_scene, "ArmorPiece", src.global_transform, home.linear_velocity, 1.5)
		if rd.limbs == null or rd.limbs._authority():
			a.take_off(slot)


func _near(part: String, p: Vector3) -> Cell:
	var best: Cell = null
	var least =  0.03
	for c: Cell in of(part):
		var out =  0.0
		for pl: Array in c.planes:
			out = maxf(out, (pl[0] as Vector3).dot(p) - float(pl[1]))
		if out < least:
			least = out
			best = c
	return best


func destroyed(part: String) -> void :
	version += 1
	var lone: Array = []
	for c: Cell in carried(part):
		if c.part == part:
			c.host = ""
			c.node = null
		else:
			lone.append(c)
	if not lone.is_empty():
		_loose(lone, false)
	rd.set_solid(part, [], [])


func _note_faces(joints: Array[String], part: String, fresh: Array, n: Vector3, d: float) -> void :
	var list =  []
	for c: Cell in fresh:
		if c.host == "":
			continue
		var s =  1.0 if n.dot(c.centre) < d else -1.0
		var at =  c.centre - n * (n.dot(c.centre) - d)
		list.append([c.host, c.rel * at, (c.rel.basis * (n * s)).normalized()])
	for j in joints:
		faces[j] = list


func clear() -> void :
	for p: String in parts:
		for c: Cell in parts[p]:
			if is_instance_valid(c.node):
				c.node.queue_free()
	for m in hidden:
		if is_instance_valid(m):
			m.visible = true
	hidden.clear()
	if rd.avatar != null:
		for p: String in parts:
			var mi =  rd.avatar.part(p)
			if mi != null:
				DollSection.dress(mi, rd, p, [])
	for s in scraps.values():
		if is_instance_valid(s):
			(s as SawScrap).queue_free()
	parts.clear()
	faces.clear()
	scraps.clear()
