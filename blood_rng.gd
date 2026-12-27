class_name BloodRng
extends RefCounted

static var rng: RandomNumberGenerator = null


static func f() -> float:
	return rng.randf() if rng != null else randf()


static func r(a: float, b: float) -> float:
	return rng.randf_range(a, b) if rng != null else randf_range(a, b)


static func n(mean: float, dev: float) -> float:
	return rng.randfn(mean, dev) if rng != null else randfn(mean, dev)


static func ri(a: int, b: int) -> int:
	return rng.randi_range(a, b) if rng != null else randi_range(a, b)


static func i() -> int:
	return rng.randi() if rng != null else randi()


static func unit() -> Vector3:
	if rng == null:
		return FXParticles.unit()
	return Vector3(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)).normalized()
