



class_name ExplosionDef
extends Resource

@export_group("Blast")



@export var power: float = 38.0
@export var push: float = -1.0

@export var radius: float = 6.2


@export_range(0.0, 1.0) var cover_factor: float = 0.25
@export_range(0.0, 1.0) var tear_reach: float = 0.3
@export var charge: float = -1.0

@export_group("Fragments")


@export var fragments: int = 0
@export var fragment_range: float = 15.0

@export var fragment_impulse: float = 4.0

@export var fragment_power: float = 0.35

@export var fragment_decal: float = 0.45
@export var fragment_yield: float = 70.0
@export var fragment_mass: float = 0.0003
@export var fragment_speed: float = 1500.0

@export_group("Look")

@export var fireball: float = 1.0
@export_range(-1.0, 1.0) var fuel: float = -1.0
@export var smoke: float = 1.0
@export var debris: float = 1.0
@export var sparks: float = 1.0

@export var flash: float = 14.0

@export var scorch: float = 3.0

@export var shockwave: bool = true

@export_group("Sound")

@export var sound: String = "explosion_frag"

@export var shake: float = 1.0


func shove() -> float:
	return power if push < 0.0 else push


func fueled() -> float:
	return fuel if fuel >= 0.0 else clampf((fireball - 1.0) / 0.8, 0.0, 1.0)
