class_name DollIslands
extends RefCounted

const BREAK_AT =  0.5


static func joints_of(part: String) -> Array[String]:
	var out: Array[String] = []
	if DollRig.PARENT.has(part):
		out.append(part)
	for child in DollRig.PARENT:
		if DollRig.PARENT[child] == part:
			out.append(child)
	return out


static func linked(rd: Ragdoll, part: String, joint: String) -> bool:
	if joint == part:
		var parent: String = DollRig.PARENT.get(part, "")
		return parent != "" and not rd.cut_at.has(part) and rd.bodies.has(parent) and not rd.gone_parts.has(parent)
	return rd.bodies.has(joint) and not rd.cut_at.has(joint) and not rd.gone_parts.has(joint)


static func label(block: DollVoxels) -> Array:
	if DollGore._gc != null and DollGore.native_plan:
		return DollGore._gc.label(block.present, block.dims)
	var dy =  block.dims.y
	var dz =  block.dims.z
	var slab =  dy * dz
	var n =  block.present.size()
	var labels =  PackedInt32Array()
	labels.resize(n)
	var queue =  PackedInt32Array()
	queue.resize(n)
	var sizes =  PackedInt32Array([0])
	var present =  block.present
	var count =  0
	for s in n:
		if present[s] == 0 or labels[s] != 0:
			continue
		count += 1
		labels[s] = count
		queue[0] = s
		var head =  0
		var tail =  1
		while head < tail:
			var id =  queue[head]
			head += 1
			var k =  id % dz
			var j =  (id / dz) % dy
			if id >= slab:
				var o =  id - slab
				if present[o] != 0 and labels[o] == 0:
					labels[o] = count
					queue[tail] = o
					tail += 1
			if id + slab < n:
				var o =  id + slab
				if present[o] != 0 and labels[o] == 0:
					labels[o] = count
					queue[tail] = o
					tail += 1
			if j > 0:
				var o =  id - dz
				if present[o] != 0 and labels[o] == 0:
					labels[o] = count
					queue[tail] = o
					tail += 1
			if j < dy - 1:
				var o =  id + dz
				if present[o] != 0 and labels[o] == 0:
					labels[o] = count
					queue[tail] = o
					tail += 1
			if k > 0:
				var o =  id - 1
				if present[o] != 0 and labels[o] == 0:
					labels[o] = count
					queue[tail] = o
					tail += 1
			if k < dz - 1:
				var o =  id + 1
				if present[o] != 0 and labels[o] == 0:
					labels[o] = count
					queue[tail] = o
					tail += 1
		sizes.append(tail)
	return [labels, sizes]


static func largest(sizes: PackedInt32Array) -> int:
	var best =  0
	for id in range(1, sizes.size()):
		if best == 0 or sizes[id] > sizes[best]:
			best = id
	return best


static func comps(labels: PackedInt32Array, cells: PackedInt32Array) -> Dictionary:
	var out =  {}
	for c in cells:
		if labels[c] != 0:
			out[labels[c]] = true
	return out


static func any(block: DollVoxels, cells: PackedInt32Array) -> bool:
	for c in cells:
		if block.present[c] != 0:
			return true
	return false


static func anchor(rd: Ragdoll, block: DollVoxels, part: String, joint: String) -> PackedInt32Array:
	var known: Variant = block.anchors.get(joint)
	if known != null:
		return known
	var cells =  PackedInt32Array()
	var stumps: DollStumps = rd.limbs.stumps if rd != null and rd.limbs != null else null
	if stumps == null or not rd.bodies.has(part) or not DollGeometry.PARTS.has(part):
		return cells
	var mesh_size: Vector3 = DollGeometry.PARTS[part].size
	var full =  rd.full_box(part)
	var k =  Vector3(mesh_size.x / full.x, mesh_size.y / full.y, mesh_size.z / full.z)
	var f =  stumps.face(part, joint)
	var ax: int = f.ax
	var ua: int = f.ua
	var va: int = f.va
	var centre: Vector2 = f.centre
	var ph: Vector2 = f.ph
	var plane =  float(f.d) * k[ax]
	var cu =  centre.x * k[ua]
	var cv =  centre.y * k[va]
	var hu =  ph.x * k[ua]
	var hv =  ph.y * k[va]
	if joint == part:
		var jp =  rd.joint_offset(part, part) * k
		var r: float = float(DollLimbs.SOCKET_R.get(DollLimbs.base(part), 0.06)) * (k[ua] + k[va]) * 0.5
		cu = jp[ua]
		cv = jp[va]
		hu = minf(r, mesh_size[ua] * 0.5)
		hv = minf(r, mesh_size[va] * 0.5)
	var ok: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for a in 3:
		for n in block.dims[a]:
			var q =  Vector3i.ZERO
			q[a] = n
			var c: float = (block.centre(q.x, q.y, q.z) + block.offset)[a]
			if a == ax:
				if absf(c - plane) < block.vox[ax]:
					ok[a].append(n)
			elif a == ua:
				if absf(c - cu) < hu + block.vox[ua] * 0.5:
					ok[a].append(n)
			elif absf(c - cv) < hv + block.vox[va] * 0.5:
				ok[a].append(n)
	for i in ok[0]:
		for j in ok[1]:
			for kk in ok[2]:
				cells.append(block.idx(i, j, kk))
	block.anchors[joint] = cells
	return cells


static func gaps(rd: Ragdoll, block: DollVoxels, part: String) -> Array[String]:
	var out: Array[String] = []
	if block == null or block.removed == 0 or not rd.bodies.has(part) or rd.gone_parts.has(part):
		return out
	var lab =  label(block)
	var labels: PackedInt32Array = lab[0]
	var sizes: PackedInt32Array = lab[1]
	var joints =  joints_of(part)
	var up =  linked(rd, part, part)
	var core =  {}
	if up:
		var base_cells =  anchor(rd, block, part, part)
		if base_cells.is_empty():
			return out
		core = comps(labels, base_cells)
		if core.is_empty():
			out.append(part)
			return out
	else:
		var big =  0
		for child in joints:
			if child == part or not linked(rd, part, child):
				continue
			for id in comps(labels, anchor(rd, block, part, child)):
				if big == 0 or sizes[id] > sizes[big]:
					big = id
		if big == 0:
			big = largest(sizes)
		if big == 0:
			return out
		core[big] = true
	var single =  up and joints.size() == 2
	for child in joints:
		if child == part or not linked(rd, part, child):
			continue
		var cells =  anchor(rd, block, part, child)
		if cells.is_empty():
			continue
		var at =  comps(labels, cells)
		var joined =  false
		for id in at:
			if core.has(id):
				joined = true
				break
		if joined:
			continue
		if single and not at.is_empty() and _break_at(rd, block, labels, part, core, at) < BREAK_AT:
			out.clear()
			out.append(part)
			return out
		out.append(child)
	return out


static func _break_at(rd: Ragdoll, block: DollVoxels, labels: PackedInt32Array, part: String, near: Dictionary, 
		far: Dictionary) -> float:
	var u =  rd.stump_axis(part)
	var ax =  DollStumps._dominant(u)
	var sgn =  signf(u[ax])
	var len_ax: float = (DollGeometry.PARTS[part].size as Vector3)[ax]
	var cell =  block.vox[ax] * 0.5
	var near_end =  0.0
	var far_start =  1.0
	for i in block.dims.x:
		for j in block.dims.y:
			for kk in block.dims.z:
				var id =  labels[block.idx(i, j, kk)]
				if id == 0:
					continue
				var c =  block.centre(i, j, kk) + block.offset
				var s =  (c[ax] * sgn + len_ax * 0.5) / len_ax
				if near.has(id):
					near_end = maxf(near_end, s + cell / len_ax)
				elif far.has(id):
					far_start = minf(far_start, s - cell / len_ax)
	return (near_end + far_start) * 0.5
