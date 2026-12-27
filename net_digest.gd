class_name NetDigest
extends RefCounted


static func build(scene: Node) -> Dictionary:
	var ents =  {}
	for id in Net.entities:
		var e: NetEntity = Net.entities[id]
		if not e.alive() or e.ragdoll_of() == null:
			continue
		var rd =  e.ragdoll_of()
		var carved =  {}
		var gore =  rd.avatar.gore
		if gore != null:
			for part in gore.blocks:
				var n: int = (gore.blocks[part] as DollVoxels).removed
				if n > 0:
					carved[part] = n
		var holes =  0
		var scrapes =  0
		if rd.avatar.wounds != null:
			for part in rd.avatar.wounds._by_part:
				holes += (rd.avatar.wounds._by_part[part] as Array).size()
			for part in rd.avatar.wounds._abrasions:
				scrapes += (rd.avatar.wounds._abrasions[part] as Array).size()
		var b =  e.bleeding_of()
		var rate =  0.0
		for w in b.wounds:
			rate += float(w.rate)
		var free =  rd.free_parts.keys()
		free.sort()
		var gone =  rd.gone_parts.keys()
		gone.sort()
		var stumps =  rd.stump_keep.keys()
		stumps.sort()
		var limb_hp =  0.0
		var joints =  0.0
		if rd.limbs != null:
			for p in rd.bodies:
				limb_hp += rd.limbs.hp_of(p)
				joints += maxf(rd.limbs.joint_of(p), 0.0)
		var freepos =  {}
		for p in rd.free_parts:
			var at =  (rd.bodies[p] as Node3D).global_position
			freepos[p] = [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)]
		var guts: Array = []
		var gd =  DollGuts.of(rd)
		if gd != null:
			for lp: Dictionary in gd.loops:
				guts.append("%d:%.2f%s" % [int(lp.slab), float(lp.want), "f" if bool(lp.free) else ""])
			guts.sort()
		ents[str(id)] = {"guts": guts, "carved": carved, "holes": holes, "scrapes": scrapes, "wounds": b.wounds.size(), "rate": snappedf(rate, 0.001), 
			"life": snappedf(b.life, 0.001), "blood": roundi(b.blood_ml), "dead": b.dead, 
			"soaked": snappedf(b.soaked_ml, 0.1), "free": free, "gone": gone, "stumps": stumps, 
			"cuts": rd.limbs.cuts.size() if rd.limbs != null else 0, "freepos": freepos, 
			"limb_hp": snappedf(limb_hp, 1.0), "joints": snappedf(joints, 0.01)}
	var fx =  BloodFX.of(scene)
	fx.settle()
	var film =  {}
	var cells =  {}
	var area =  BloodProps.cell * BloodProps.cell * 1000.0
	for key in fx.surfaces:
		var surf: BloodSurface = fx.surfaces[key]
		if not surf.valid():
			continue
		var name =  _name(surf.body)
		var ml =  0.0
		var wet =  0
		for k in surf.tiles:
			var t: BloodTile = surf.tiles[k]
			var hh: PackedFloat32Array = (surf.grid.tile_arrays(k)[0] as PackedFloat32Array) if surf.grid != null else t.height
			for y in t.h:
				var row =  t.idx(0, y)
				for x in t.w:
					var v =  hh[row + x]
					if v > 0.0:
						ml += v
						wet += 1
		film[name] = snappedf(float(film.get(name, 0.0)) + ml * area, 0.01)
		cells[name] = int(cells.get(name, 0)) + wet
	var specks =  {}
	for c in fx.specks._chunks:
		var parent =  instance_from_id(c.parent_id) as Node
		var co =  NetRef.collider_of_drawn(parent) if parent != null else null
		var name =  _name(co)
		var alive_n =  0
		for i in c.count:
			if c.buf[i * BloodSpecks.STRIDE] != 0.0 or c.buf[i * BloodSpecks.STRIDE + 1] != 0.0:
				alive_n += 1
		specks[name] = int(specks.get(name, 0)) + alive_n
	var decals =  0
	var wfx =  WeaponFX.of(scene)
	for d in wfx._decals:
		if is_instance_valid(d):
			decals += 1
	return {"ents": ents, "film": film, "cells": cells, "specks": specks, "decals": decals, 
		"props": _props()}


static func _props() -> int:
	var n =  0
	for id in Net.entities:
		if Net.entities[id] is NetBody and (Net.entities[id] as NetEntity).alive():
			n += 1
	return n


static func _name(n: Node) -> String:
	if n == null:
		return "?"
	if n is DollPart:
		return "E%d.%s" % [Net.entity_of(n), (n as DollPart).part_name]
	if n.has_meta("net_id"):
		return "E%d" % int(n.get_meta("net_id"))
	if n.has_meta("net_static"):
		return "S%d" % int(n.get_meta("net_static"))
	return "local:" + str(n.name)
