class_name NetBlood
extends RefCounted

enum {TIME, TILE, SPECKS}


static func plan(fx: BloodFX) -> Array[Callable]:
	fx.settle()
	var out: Array[Callable] = [_time_msg.bind(fx)]
	for key in fx.surfaces:
		var surf: BloodSurface = fx.surfaces[key]
		if not surf.valid() or not _portable(surf.body):
			continue
		for k in surf.tiles:
			out.append(_tile_msg.bind(fx, surf, k))
	var owners =  {}
	for key in fx.surfaces:
		var surf: BloodSurface = fx.surfaces[key]
		if surf.valid() and is_instance_valid(surf.render_parent):
			owners[surf.render_parent.get_instance_id()] = surf.body
	for c in fx.specks._chunks:
		if c.count <= 0 or not is_instance_valid(c.mmi):
			continue
		var co: Node = owners.get(c.parent_id)
		if co == null:
			co = NetRef.collider_of_drawn(instance_from_id(c.parent_id) as Node)
		if co != null and _portable(co):
			out.append(_specks_msg.bind(c, c.count, co))
	return out


static func _portable(n: Node) -> bool:
	return n is DollPart or n.has_meta("net_id") or n.has_meta("net_static")


static func _time_msg(fx: BloodFX) -> PackedByteArray:
	var w =  NetWriter.new(Net.Msg.BLOOD)
	w.u8(TIME)
	w.f32(fx.time)
	return w.bytes()


static func _tile_msg(fx: BloodFX, surf: BloodSurface, k: Vector2i) -> PackedByteArray:
	var tile: BloodTile = surf.tiles.get(k) if surf.valid() else null
	if tile == null:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.BLOOD)
	w.u8(TILE)
	w.u8(roundi(surf.cell / BloodProps.CELL))
	if not NetRef.write(w, surf.body):
		return PackedByteArray()
	w.u8(surf.owner_id)
	w.u8(surf.face)
	w.u8(k.x)
	w.u8(k.y)
	w.f32(tile.touched)
	if surf.grid != null:
		var arr: Array = surf.grid.tile_arrays(k)
		_pack(w, arr[0])
		_pack(w, arr[1])
		_pack(w, arr[2])
	else:
		_pack(w, tile.height)
		_pack(w, tile.mask)
		_pack(w, tile.wet)
	return w.bytes()


static func _specks_msg(c: BloodSpecks.Chunk, n: int, co: Node) -> PackedByteArray:
	if not is_instance_valid(c.mmi) or not is_instance_valid(co):
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.BLOOD)
	w.u8(SPECKS)
	if not NetRef.write(w, co):
		return PackedByteArray()
	n = mini(n, c.count)
	w.u16(n)
	_pack(w, c.buf.slice(0, n * BloodSpecks.STRIDE))
	return w.bytes()


static func _pack(w: NetWriter, a: PackedFloat32Array) -> void :
	var raw =  a.to_byte_array()
	w.u32(raw.size())
	w.blob(raw.compress(FileAccess.COMPRESSION_ZSTD))


static func _unpack(r: NetReader) -> PackedFloat32Array:
	var size =  r.u32()
	var packed =  r.blob()
	if not r.ok or size > 4 * 1024 * 1024:
		return PackedFloat32Array()
	return packed.decompress(size, FileAccess.COMPRESSION_ZSTD).to_float32_array()


static func apply(fx: BloodFX, r: NetReader) -> void :
	fx.settle()
	match r.u8():
		TIME:
			var t =  r.f32()
			if r.ok:
				fx.time = t
		TILE:
			if GameSettings.blood_on:
				_install_tile(fx, r)
		SPECKS:
			var co =  NetRef.read(r)
			var n =  r.u16()
			var buf =  _unpack(r)
			if r.ok and co != null and GameSettings.blood_on:
				fx.specks.adopt(NetRef.draw_parent(co), buf, n)


static func _install_tile(fx: BloodFX, r: NetReader) -> void :
	var lk =  r.u8()
	var co =  NetRef.read(r) as CollisionObject3D
	var owner_id =  r.u8()
	var face =  r.u8()
	var k =  Vector2i(r.u8(), r.u8())
	var touched =  r.f32()
	var h =  _unpack(r)
	var m =  _unpack(r)
	var wet =  _unpack(r)
	if not r.ok or co == null or not co.get_shape_owners().has(owner_id):
		return
	var box =  co.shape_owner_get_shape(owner_id, 0) as BoxShape3D
	if box == null:
		return
	var surf =  fx.surface_of_face(co, owner_id, box, face)
	if surf == null:
		return
	if lk != roundi(surf.cell / BloodProps.CELL):
		_resample(surf, lk, k, h, wet)
		return
	var had: BloodTile = surf.tiles.get(k)
	var tile =  surf.tile_at(k.x * surf.tc, k.y * surf.tc, true)
	if tile != null and surf.grid != null:
		if h.size() != surf.grid.tile_size(k) or m.size() != h.size() or wet.size() != h.size():
			return
		surf.grid.apply_tile(k, h, m, wet, had != null)
		fx.mark_dirty(tile)
		if had == null:
			tile.touched = touched
		return
	if tile == null or h.size() != tile.height.size() or m.size() != h.size() or wet.size() != h.size():
		return
	if had == null:
		tile.height = h
		tile.mask = m
		tile.wet = wet
	else:
		var th =  tile.height
		var tm =  tile.mask
		var tw =  tile.wet
		for i in h.size():
			if h[i] > th[i]:
				th[i] = h[i]
				tm[i] = m[i]
				tw[i] = wet[i]
		tile.height = th
		tile.mask = tm
		tile.wet = tw
	tile.dirty_hm = true
	tile.dirty_w = true
	fx.mark_dirty(tile)
	if had == null:
		tile.touched = touched


static func _resample(surf: BloodSurface, lk: int, k: Vector2i, h: PackedFloat32Array, wet: PackedFloat32Array) -> void :
	var src =  BloodProps.CELL * maxi(lk, 1)
	var nu =  maxi(1, int(surf.size.x / src))
	var nv =  maxi(1, int(surf.size.y / src))
	var tc =  BloodProps.TILE_CELLS / maxi(lk, 1)
	var ap =  BloodTile.APRON
	var w =  mini(tc, nu - k.x * tc)
	var th =  mini(tc, nv - k.y * tc)
	var stride =  w + 2 * ap
	if w <= 0 or th <= 0 or h.size() != stride * (th + 2 * ap) or wet.size() != h.size():
		return
	var ratio =  src / surf.cell
	for y in th:
		for x in w:
			var i =  (y + ap) * stride + x + ap
			var mm =  h[i]
			if mm <= 0.0:
				continue
			var s0 =  (k.x * tc + x) * src
			var t0 =  (k.y * tc + y) * src
			if ratio >= 1.0:
				var n =  roundi(ratio)
				for b in n:
					for a in n:
						surf.add_h(floori(s0 / surf.cell) + a, floori(t0 / surf.cell) + b, mm, wet[i])
			else:
				var ci =  floori((s0 + src * 0.5) / surf.cell)
				var cj =  floori((t0 + src * 0.5) / surf.cell)
				surf.add_h(ci, cj, mm * ratio * ratio, wet[i])
