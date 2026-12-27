class_name MatchMaps
extends RefCounted

const MAPS =  {
	"town": {
		"formats": ["ffa", "1v1", "2v2", "3v3", "4v4"], 
		"random": true, 
		"center": Vector3(4.6, 0.0, 3.0), 
		"radius": 46.0, 
		"a_look": Vector3(-32.0, 0.0, 4.3), 
		"b_look": Vector3(43.0, 0.0, 4.3), 
		"a": [Vector3(-33.5, 0.01, -7.5), Vector3(-33.5, 0.01, 14.5), Vector3(-35.5, 0.01, -9.5), 
			Vector3(-35.5, 0.01, 16.5), Vector3(-33.5, 0.01, -4.5), Vector3(-33.5, 0.01, 18.5)], 
		"b": [Vector3(47.3, 0.01, -7.4), Vector3(46.5, 0.01, 13.6), Vector3(45.4, 0.01, -9.4), 
			Vector3(45.3, 0.01, 16.0), Vector3(45.4, 0.01, -5.0), Vector3(47.2, 0.01, 18.3)], 
		"ffa": [Vector3(-25.5, 0.02, -6.5), Vector3(19.5, 0.04, 13.5), Vector3(-8.5, 0.02, 16.5), Vector3(3.5, 0.04, -8.5), 
			Vector3(46.5, 0.01, 17.5), Vector3(46.5, 0.01, -7.5), Vector3(-33.5, 0.01, -7.5), Vector3(-33.5, 0.01, 17.5), 
			Vector3(42.5, 0.01, -12.5), Vector3(41.5, 0.01, 21.5), Vector3(-30.5, 0.01, -12.5), Vector3(-30.5, 0.01, 20.5), 
			Vector3(-16.5, 0.01, 17.5), Vector3(-0.5, 0.01, -7.5), Vector3(-2.5, 0.01, 20.5), Vector3(46.5, 0.01, 13.5)], 
	}, 
	"mall": {
		"formats": ["ffa", "1v1", "2v2", "3v3", "4v4"], 
		"random": true, 
		"center": Vector3(0.0, 0.0, -4.0), 
		"radius": 52.0, 
		"a_look": Vector3(-36.0, 0.0, 0.0), 
		"b_look": Vector3(36.0, 0.0, 0.0), 
		"a": [Vector3(-48.5, 0.0, -9.0), Vector3(-48.5, 0.0, 9.0), Vector3(-48.5, 0.0, -3.0), Vector3(-48.5, 0.0, 3.0), 
			Vector3(-46.5, 0.0, -6.0), Vector3(-46.5, 0.0, 6.0)], 
		"b": [Vector3(48.5, 0.0, 9.0), Vector3(48.5, 0.0, -9.0), Vector3(48.5, 0.0, 3.0), Vector3(48.5, 0.0, -3.0), 
			Vector3(46.5, 0.0, 6.0), Vector3(46.5, 0.0, -6.0)], 
		"ffa": [Vector3(-46.0, 0.0, -14.5), Vector3(46.0, 0.0, 14.5), Vector3(-24.0, 0.0, -14.0), Vector3(24.0, 0.0, 15.6), 
			Vector3(-38.0, 0.0, -25.8), Vector3(40.0, 0.0, -29.0), Vector3(-8.0, 0.0, 31.0), Vector3(8.0, 0.0, 24.0), 
			Vector3(-18.0, 0.0, 19.2), Vector3(31.0, 0.0, 19.2), Vector3(5.0, 5.0, -18.8), Vector3(-7.0, 5.0, 17.0), 
			Vector3(-33.0, 5.0, -7.0), Vector3(33.0, 5.0, 7.0), Vector3(-6.0, 0.0, 18.0), Vector3(6.0, 0.0, -17.5)], 
	}, 
	"proto": {
		"formats": ["ffa", "1v1", "2v2", "3v3", "4v4"], 
		"random": true, 
		"center": Vector3(0.0, 0.0, 0.0), 
		"radius": 48.0, 
		"a_look": Vector3(-36.0, 0.0, 0.0), 
		"b_look": Vector3(36.0, 0.0, 0.0), 
		"a": [Vector3(-44.8, 0.0, 1.3), Vector3(-44.8, 0.0, -1.3), Vector3(-44.8, 0.0, 3.9), 
			Vector3(-44.8, 0.0, -3.9), Vector3(-42.4, 0.0, 2.6), Vector3(-42.4, 0.0, -2.6)], 
		"b": [Vector3(44.8, 0.0, -1.3), Vector3(44.8, 0.0, 1.3), Vector3(44.8, 0.0, -3.9), 
			Vector3(44.8, 0.0, 3.9), Vector3(42.4, 0.0, -2.6), Vector3(42.4, 0.0, 2.6)], 
		"ffa": [Vector3(-43.5, 0.0, -7.0), Vector3(43.5, 0.0, -7.0), Vector3(-44.2, 0.0, -24.3), Vector3(44.2, 0.0, -24.3), 
			Vector3(-28.6, 0.0, -26.0), Vector3(28.6, 0.0, -26.0), Vector3(-15.5, 0.0, -15.5), Vector3(15.5, 0.0, -15.5), 
			Vector3(-7.5, 0.0, -15.5), Vector3(7.5, 0.0, -15.5), Vector3(-30.8, 0.0, 10.8), Vector3(30.8, 0.0, 10.8), 
			Vector3(-21.0, 0.0, 23.5), Vector3(21.0, 0.0, 23.5), Vector3(-10.0, 0.0, 24.0), Vector3(10.0, 0.0, 24.0), 
			Vector3(-26.0, 0.0, 28.3), Vector3(26.0, 0.0, 28.3), Vector3(-43.5, 0.0, 25.5), Vector3(43.5, 0.0, 25.5), 
			Vector3(-5.0, 0.0, 28.6), Vector3(5.0, 0.0, 28.6), Vector3(-3.5, 0.0, -3.0), Vector3(3.5, 0.0, 3.0)], 
	}, 
	"default": {
		"formats": ["1v1", "2v2"], 
		"random": true, 
		"center": Vector3(0.0, 0.0, 0.0), 
		"radius": 36.0, 
		"a": [Vector3(-27.5, 0.0, 3.4), Vector3(-24.5, 0.0, 4.4), Vector3(-29.5, 0.0, 1.4), Vector3(-28.5, 0.0, -2.6), 
			Vector3(-26.5, 0.0, 6.4)], 
		"b": [Vector3(25.5, 0.0, -0.6), Vector3(23.5, 0.0, -2.6), Vector3(27.5, 0.0, -2.6), Vector3(23.5, 0.0, 1.4), 
			Vector3(27.5, 0.0, 1.4)], 
		"ffa": [Vector3(-0.5, 0.0, 0.4), Vector3(23.5, 0.0, -18.6), Vector3(-8.5, 0.1, -28.6), Vector3(27.5, 0.0, 11.4), 
			Vector3(-29.5, 0.0, -4.6), Vector3(-4.5, 0.03, 29.4), Vector3(-23.5, 0.0, 17.4), Vector3(9.5, 0.0, 16.4), 
			Vector3(5.5, 0.0, -16.6), Vector3(-13.5, 0.0, -11.6), Vector3(16.5, 0.0, -2.6), Vector3(-16.5, 0.0, 3.4), 
			Vector3(-4.5, 0.0, 14.4), Vector3(4.5, 0.1, -29.6), Vector3(28.5, 0.0, -6.6), Vector3(-19.5, 0.0, -22.6)], 
	}, 
}
const ORDER =  ["town", "mall", "proto", "default"]


static func has(id: String) -> bool:
	return MAPS.has(id)


static func entry(id: String) -> Dictionary:
	return MAPS.get(id, MAPS.town)


static func formats(id: String) -> Array:
	return entry(id).formats


static func random_ok(id: String) -> bool:
	return bool(entry(id).random)


static func points(id: String, key: String) -> Array:
	return entry(id).get(key, [])


static func side(id: String, team: int) -> Array:
	return points(id, "a" if team == 0 else "b")


static func look(id: String, team: int) -> Vector3:
	var at: Variant = entry(id).get("a_look" if team == 0 else "b_look")
	return at if at is Vector3 else Vector3.INF


static func center(id: String) -> Vector3:
	return entry(id).center


static func radius(id: String) -> float:
	return float(entry(id).radius)
