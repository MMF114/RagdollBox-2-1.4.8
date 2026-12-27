class_name ArmorPiece
extends RefCounted

const MAX_MARKS =  24
const HOLE_R =  0.02
const HOLE_R_PER_POWER =  0.012
const DENT_R =  0.05
const DENT_W =  0.25
const HOLE_W =  0.5
const LOCAL_FLOOR =  0.3
const WEAR_EXP =  1.5
const WEAR_STOP =  10.0
const WEAR_THROUGH =  6.0
const WEAR_OPEN =  2.0
const WEAR_BLADE =  4.0
const BLAST_WEAR =  18.0
const DENT_SOFT =  Vector2(0.018, 0.028)
const DENT_HARD =  Vector2(0.014, 0.022)
const SCRATCH_LEN =  0.035
const ARROW_SOFT_COS =  0.8
const ARROW_EMBED_COS =  0.42
const ARROW_PLATE_COS =  0.62
const ARROW_HOLE_R =  0.006
const ARROW_DEPTH_K =  0.45
const ARROW_POWER_K =  0.5
const ARROW_SOFT_EMBED =  0.045
const ARROW_PLATE_EMBED =  0.022
const DUR_FLOOR =  0.4
const SLOPE =  [0.5, 1.0, 1.0]
const SLOPE_COS_MIN =  0.35
const RICOCHET_COS =  0.26
const RICOCHET_WEAR =  1.5
const TRANSFER =  [1.0, 0.5, 0.6]
const TRAUMA_K =  0.3
const RIB_BREAK =  0.6


static func make(id: String, hp =  -1.0, marks =  PackedVector4Array(), info =  PackedVector4Array(), 
		lost =  {}) -> Dictionary:
	var mx =  float(ArmorKit.def(id).get("hp", 1.0))
	return {"id": id, "hp": mx if hp < 0.0 else clampf(hp, 0.0, mx), "max": mx, 
		"marks": marks.duplicate(), "info": info.duplicate(), "lost": lost.duplicate(true), 
		"st": {}, "stale": true, "dirty": true, "added": 0}


static func touch(p: Dictionary) -> void :
	if p.is_empty():
		return
	p.stale = true
	p.dirty = true


static func restore(p: Dictionary) -> void :
	p.hp = float(p.max)
	p.marks = PackedVector4Array()
	p.info = PackedVector4Array()
	p.lost = {}
	touch(p)


static func fresh(p: Dictionary) -> void :
	if p.is_empty() or not bool(p.get("stale", true)):
		return
	p.stale = false
	p.added = 0
	var d =  ArmorKit.def(str(p.id))
	var lost: Dictionary = p.lost
	var st =  {}
	var whole =  ArmorFrac.intact(float(p.hp), float(p.max), p.marks)
	for part in d.get("parts", []):
		var a =  str(part)
		var f =  ArmorFrac.of(str(p.id), a)
		if f == null:
			continue
		var was: PackedByteArray = lost.get(a, PackedByteArray())
		if whole and not ArmorFrac.any(was):
			continue
		var one =  f.damage(p.marks, p.info, float(p.hp), float(p.max), DollGeometry.PARTS[a].rest_center, 
			float(d.rating), was)
		lost[a] = f.merge(one, was)
		st[a] = one
	p.st = st


static func dur_k(p: Dictionary) -> float:
	return lerpf(DUR_FLOOR, 1.0, clampf(float(p.hp) / maxf(float(p.max), 0.001), 0.0, 1.0))


static func eff(p: Dictionary, at: Vector3, cos_in =  1.0) -> float:
	var d =  ArmorKit.def(str(p.id))
	var rating =  float(d.rating)
	var slope =  pow(maxf(clampf(cos_in, 0.0, 1.0), SLOPE_COS_MIN), float(SLOPE[int(d.mat)]))
	return rating * local(p, at, rating) * dur_k(p) / slope


static func ricochet(p: Dictionary, cos_in: float) -> bool:
	return int(ArmorKit.def(str(p.id)).mat) != ArmorKit.Mat.SOFT and cos_in < RICOCHET_COS


static func trauma(p: Dictionary, power: float, e: float) -> float:
	var ratio =  clampf(power / maxf(e, 0.001), 0.0, 1.0)
	return clampf(power, 0.0, 3.0) * float(TRANSFER[int(ArmorKit.def(str(p.id)).mat)]) * ratio * ratio


static func judge(p: Dictionary, at: Vector3, back: float, power: float, blade =  false, cos_in =  1.0) -> Dictionary:
	var d =  ArmorKit.def(str(p.id))
	var out =  {"at": at, "back": back, "power": power, "seed": randi() % 256, "blood": 0.0}
	var hp =  float(p.hp)
	if hp <= 0.0:
		out.out = DollArmor.Out.BROKEN
		out.mark = DollArmor.Mark.HOLE
		out.r = hole_r(power) * 0.8
		out.hp = 0.0
		out.blood = 1.0
		return out
	if in_hole(p, at) or lost_at(p, at):
		out.out = DollArmor.Out.OPEN
		out.mark = -1
		out.r = 0.0
		out.hp = maxf(0.0, hp - pow(clampf(power, 0.0, 3.0), WEAR_EXP) * WEAR_OPEN)
		return out
	var e =  eff(p, at, cos_in)
	var hurt =  pow(clampf(power, 0.0, 3.0), WEAR_EXP)
	if blade:
		out.out = DollArmor.Out.STOP
		out.mark = DollArmor.Mark.SCRATCH
		out.r = SCRATCH_LEN
		out.hp = maxf(0.0, hp - hurt * WEAR_BLADE)
	elif ricochet(p, cos_in):
		out.out = DollArmor.Out.STOP
		out.mark = DollArmor.Mark.SCRATCH
		out.r = SCRATCH_LEN
		out.hp = maxf(0.0, hp - hurt * RICOCHET_WEAR)
		out["rico"] = true
		out["trauma"] = trauma(p, power, e) * TRAUMA_K * clampf(cos_in, 0.0, 1.0)
	elif power > e:
		out.out = DollArmor.Out.THROUGH
		out.mark = DollArmor.Mark.HOLE
		out.r = hole_r(power)
		out.power = power * (1.0 - float(d.reduce))
		out.hp = maxf(0.0, hp - hurt * WEAR_THROUGH)
		out.blood = 1.0
	else:
		out.out = DollArmor.Out.STOP
		out.mark = DollArmor.Mark.DENT
		var span =  DENT_SOFT if int(d.mat) == ArmorKit.Mat.SOFT else DENT_HARD
		out.r = lerpf(span.x, span.y, clampf(power / 1.5, 0.0, 1.0))
		out.hp = maxf(0.0, hp - hurt * WEAR_STOP)
		var t =  trauma(p, power, e)
		out["trauma"] = t * TRAUMA_K
		out["rib"] = int(d.slot) == ArmorKit.Slot.BODY and t >= RIB_BREAK
	return out


static func passes(p: Dictionary, at: Vector3, power: float, cos_in =  1.0) -> float:
	if float(p.hp) <= 0.0 or in_hole(p, at) or lost_at(p, at):
		return 1.0
	if ricochet(p, cos_in) or power <= eff(p, at, cos_in):
		return 0.0
	return 1.0 - float(ArmorKit.def(str(p.id)).reduce)


static func arrow(p: Dictionary, out: Dictionary, nw: Vector3, dn: Vector3, power: float) -> Dictionary:
	var o =  int(out.out)
	if o == DollArmor.Out.OPEN or o == DollArmor.Out.BROKEN:
		return out
	var d =  ArmorKit.def(str(p.id))
	var mat =  int(d.mat)
	if nw == Vector3.ZERO:
		nw = - dn
	if nw.dot(dn) > 0.0:
		nw = - nw
	var c =  clampf( - dn.dot(nw), 0.0, 1.0)
	var hp =  float(p.hp)
	var hurt =  pow(clampf(power, 0.0, 3.0), WEAR_EXP)
	out["n_world"] = nw
	if mat == ArmorKit.Mat.SOFT and c >= ARROW_SOFT_COS:
		out.out = DollArmor.Out.THROUGH
		out.mark = DollArmor.Mark.HOLE
		out.r = ARROW_HOLE_R
		out.power = power * ARROW_POWER_K
		out.hp = maxf(0.0, hp - hurt * WEAR_OPEN)
		out.blood = 1.0
		out["depth_k"] = ARROW_DEPTH_K
		return out
	out.out = DollArmor.Out.STOP
	out.blood = 0.0
	if mat == ArmorKit.Mat.SOFT:
		out.mark = DollArmor.Mark.HOLE
		out.r = ARROW_HOLE_R
		out.hp = maxf(0.0, hp - hurt * WEAR_BLADE)
		out["embed"] = c >= ARROW_EMBED_COS
		out["embed_d"] = ARROW_SOFT_EMBED
	elif mat == ArmorKit.Mat.PLATE and int(d.slot) == ArmorKit.Slot.BODY:
		out.mark = DollArmor.Mark.DENT
		out.r = DENT_HARD.x
		out.hp = maxf(0.0, hp - hurt * WEAR_BLADE)
		out["embed"] = c >= ARROW_PLATE_COS
		out["embed_d"] = ARROW_PLATE_EMBED
	else:
		out.mark = DollArmor.Mark.SCRATCH
		out.r = SCRATCH_LEN * 0.6
		out.hp = maxf(0.0, hp - hurt * WEAR_BLADE * 0.5)
		out["embed"] = false
	return out


static func apply(p: Dictionary, out: Dictionary) -> bool:
	var was =  float(p.hp)
	p.hp = float(out.hp)
	var marked =  int(out.get("mark", -1)) >= 0
	if marked:
		add_mark(p, out.at as Vector3, float(out.r), int(out.mark), float(out.power), int(out.seed), float(out.blood))
	touch(p)
	return (was > 0.0) != (float(p.hp) > 0.0) or marked


static func blast(p: Dictionary, strength: float) -> bool:
	if p.is_empty() or float(p.hp) <= 0.0 or strength <= 0.0:
		return false
	p.hp = maxf(0.0, float(p.hp) - strength * BLAST_WEAR)
	touch(p)
	return true


static func hole_r(power: float) -> float:
	return HOLE_R + HOLE_R_PER_POWER * clampf(power, 0.0, 2.0)


static func in_hole(p: Dictionary, at: Vector3) -> bool:
	var marks: PackedVector4Array = p.marks
	var info: PackedVector4Array = p.info
	for i in marks.size():
		if int(info[i].x) != DollArmor.Mark.HOLE:
			continue
		var m =  marks[i]
		if Vector3(m.x, m.y, m.z).distance_to(at) < m.w:
			return true
	return false


static func lost_at(p: Dictionary, at: Vector3) -> bool:
	fresh(p)
	var best =  INF
	var out =  false
	for part in ArmorKit.def(str(p.id)).get("parts", []):
		var f =  ArmorFrac.of(str(p.id), str(part))
		if f == null:
			continue
		var near =  f.nearest(at - (DollGeometry.PARTS[part].rest_center as Vector3))
		if near.x < 0.0 or near.y >= best:
			continue
		best = near.y
		var lost: PackedByteArray = (p.lost as Dictionary).get(str(part), PackedByteArray())
		out = lost.size() > int(near.x) and lost[int(near.x)] != 0
	return out


static func local(p: Dictionary, at: Vector3, rating: float) -> float:
	var k =  1.0
	var marks: PackedVector4Array = p.marks
	var info: PackedVector4Array = p.info
	for i in marks.size():
		var kind =  int(info[i].x)
		if kind == DollArmor.Mark.SCRATCH:
			continue
		var m =  marks[i]
		var dist =  Vector3(m.x, m.y, m.z).distance_to(at)
		if dist >= DENT_R:
			continue
		var share =  1.0 if kind == DollArmor.Mark.HOLE else minf(1.0, info[i].y / maxf(rating, 0.01))
		k -= (HOLE_W if kind == DollArmor.Mark.HOLE else DENT_W) * share * (1.0 - dist / DENT_R)
	return maxf(LOCAL_FLOOR, k)


static func add_mark(p: Dictionary, at: Vector3, r: float, kind: int, power: float, sd: int, blood: float) -> void :
	var marks: PackedVector4Array = p.marks
	var info: PackedVector4Array = p.info
	p.added = int(p.get("added", 0)) + 1
	if marks.size() >= MAX_MARKS:
		if int(p.added) > MAX_MARKS / 2:
			p.stale = true
			fresh(p)
		var drop =  0
		for i in info.size():
			if int(info[i].x) != DollArmor.Mark.HOLE:
				drop = i
				break
		marks.remove_at(drop)
		info.remove_at(drop)
	marks.append(Vector4(at.x, at.y, at.z, r))
	info.append(Vector4(float(kind), clampf(power, 0.0, 2.0), float(sd) / 255.0, blood))
	p.marks = marks
	p.info = info


static func shown(p: Dictionary) -> Dictionary:
	fresh(p)
	p.dirty = false
	return p.st
