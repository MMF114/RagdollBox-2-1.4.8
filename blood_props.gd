

















class_name BloodProps
extends RefCounted

const RHO =  1060.0
const GAMMA =  0.055
const MU =  0.004
const G =  9.81

const CAP_LEN =  0.0023

const PUDDLE_MM =  2.3

const BEAD_MAX_H =  0.0028


const DRIP_ML =  0.05









const DRY_T0 =  260.0
const DRY_T1 =  440.0


const TILE_CELLS =  128
const CELL =  0.5 / 128.0

const CELL_ML =  CELL * CELL * 1000.0
const LOW_K =  4
const LOW_SHIFT =  5
static var cell =  CELL
static var tile_shift =  7


const DCOS_WET =  0.05


const K_DYN =  0.55



const K_DISS =  120.0





const K_DISS_WET =  20.0
const U_MAX =  1.2

const U_DETACH =  0.45


const RES_MIN_MM =  0.04
const RES_MAX_MM =  0.3












const BODY_MM =  0.9


const STAIN_MM =  0.3

const KEEP_MM =  0.07

const SIN_FLAT =  0.035













const SURFACES =  {
	"concrete": {"dcos": 0.35, "rough": 0.55, "res": 1.25, "puddle": 1.0, "dry_rough": 0.72, "splash": 45.0, "relief": 1.6}, 
	"wood": {"dcos": 0.3, "rough": 0.45, "res": 1.35, "puddle": 1.0, "dry_rough": 0.66, "splash": 60.0, "relief": 1.1}, 
	"metal": {"dcos": 0.15, "rough": 0.25, "res": 0.75, "puddle": 1.1, "dry_rough": 0.32, "splash": 110.0, "relief": 0.5}, 
	"glass": {"dcos": 0.12, "rough": 0.15, "res": 0.7, "puddle": 1.15, "dry_rough": 0.25, "splash": 120.0, "relief": 0.35}, 
	"fabric": {"dcos": 0.55, "rough": 0.6, "res": 1.8, "puddle": 0.6, "dry_rough": 0.85, "splash": 35.0, "relief": 1.3}, 
	"flesh": {"dcos": 0.22, "rough": 0.35, "res": 1.0, "puddle": 1.0, "dry_rough": 0.5, "splash": 70.0, "relief": 0.8}, 
}



const CROWN_WE =  300.0


static func lowres() -> bool:
	return cell > CELL


static func low_k() -> float:
	return cell / CELL


static func surface(key: String) -> Dictionary:
	return SURFACES.get(key, SURFACES["concrete"])





static func bead(ml: float) -> Vector3:
	var v =  maxf(ml, 1e-06) * 1e-06
	var r =  pow(v / 0.906, 1.0 / 3.0)
	var h =  0.577 * r
	if h > BEAD_MAX_H:
		h = BEAD_MAX_H
		r = sqrt(2.0 * v / (PI * h))
	return Vector3(r, h, 2.0 * r)



static func drive(ml: float, sin_a: float) -> float:
	return RHO * ml * 1e-06 * G * sin_a



static func pinning(w: float, dcos: float) -> float:
	return GAMMA * w * dcos



static func residual_mm(u: float, mult: float) -> float:
	var ca =  MU * maxf(u, 0.005) / GAMMA
	return clampf(0.94 * CAP_LEN * pow(ca, 2.0 / 3.0) * 1000.0 * mult, RES_MIN_MM, RES_MAX_MM)


static func dry_time(mm: float) -> float:
	return DRY_T0 + DRY_T1 * mm




static func critical_ml(sin_a: float, dcos: float) -> float:
	if sin_a <= 0.0001:
		return INF
	var lo =  1e-05
	var hi =  10000.0
	for i in 60:
		var mid =  sqrt(lo * hi)
		if drive(mid, sin_a) > pinning(bead(mid).z, dcos):
			hi = mid
		else:
			lo = mid
	return hi




static func drag_k(ml: float) -> float:
	return 0.000382 / drop_radius(ml)


static func drop_radius(ml: float) -> float:
	return pow(3.0 * maxf(ml, 1e-06) * 1e-06 / (4.0 * PI), 1.0 / 3.0)




static func spread_ratio(ml: float, speed: float) -> float:
	var d =  2.0 * drop_radius(ml)
	var we =  RHO * speed * speed * d / GAMMA
	var re =  maxf(RHO * speed * d / MU, 1.0)
	return clampf(sqrt((we + 12.0) / (1.5 + 4.0 * we / sqrt(re))), 1.1, 6.0)






static func splash_k(ml: float, speed: float) -> float:
	var d =  2.0 * drop_radius(ml)
	var we =  RHO * speed * speed * d / GAMMA
	var re =  RHO * speed * d / MU
	return sqrt(we) * pow(re, 0.25)


static func weber(ml: float, speed: float) -> float:
	return RHO * speed * speed * 2.0 * drop_radius(ml) / GAMMA




static func spine_count(ml: float, speed: float) -> float:
	var d =  2.0 * drop_radius(ml)
	var we =  RHO * speed * speed * d / GAMMA
	var re =  RHO * speed * d / MU
	return sqrt(re) * pow(we, 0.25) / 4.0



static func ml_of_diameter(d_m: float) -> float:
	return PI / 6.0 * d_m * d_m * d_m * 1000000.0
