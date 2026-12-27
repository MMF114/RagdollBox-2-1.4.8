







class_name DollRig


const PARENT =  {
	"waist": "pelvis", 
	"chestL": "waist", 
	"chestU": "chestL", 
	"neck": "chestU", 
	"head": "neck", 
	"uarmL": "chestU", 
	"farmL": "uarmL", 
	"handL": "farmL", 
	"uarmR": "chestU", 
	"farmR": "uarmR", 
	"handR": "farmR", 
	"thighL": "pelvis", 
	"shinL": "thighL", 
	"footL": "shinL", 
	"thighR": "pelvis", 
	"shinR": "thighR", 
	"footR": "shinR", 
}



const TRUNK =  ["pelvis", "waist", "chestL", "chestU"]











const MASS =  {
	"pelvis": 11.0, "waist": 8.0, "chestL": 10.0, "chestU": 10.5, 
	"neck": 3.0, "head": 5.5, 
	"uarmL": 2.2, "farmL": 1.4, "handL": 0.5, 
	"uarmR": 2.2, "farmR": 1.4, "handR": 0.5, 
	"thighL": 8.5, "shinL": 3.6, "footL": 1.2, 
	"thighR": 8.5, "shinR": 3.6, "footR": 1.2, 
}












const ROM =  {
	"waist": {"toward": "fwd", "swing": [27.0, 10.0], "side": [12.0, 12.0], "twist": 15.0}, 
	"chestL": {"toward": "fwd", "swing": [27.0, 10.0], "side": [12.0, 12.0], "twist": 15.0}, 
	"chestU": {"toward": "fwd", "swing": [26.0, 10.0], "side": [11.0, 11.0], "twist": 15.0}, 
	"neck": {"toward": "fwd", "swing": [30.0, 30.0], "side": [22.0, 22.0], "twist": 35.0}, 
	"head": {"toward": "fwd", "swing": [30.0, 30.0], "side": [23.0, 23.0], "twist": 35.0}, 
	"uarmL": {"toward": "fwd", "swing": [140.0, 50.0], "side": [140.0, 40.0], "twist": 80.0}, 
	"uarmR": {"toward": "fwd", "swing": [140.0, 50.0], "side": [140.0, 40.0], "twist": 80.0}, 
	"farmL": {"toward": "fwd", "swing": [145.0, 5.0], "side": [3.0, 3.0], "twist": 80.0}, 
	"farmR": {"toward": "fwd", "swing": [145.0, 5.0], "side": [3.0, 3.0], "twist": 80.0}, 
	"handL": {"toward": "fwd", "swing": [70.0, 70.0], "side": [30.0, 30.0], "twist": 10.0}, 
	"handR": {"toward": "fwd", "swing": [70.0, 70.0], "side": [30.0, 30.0], "twist": 10.0}, 
	"thighL": {"toward": "fwd", "swing": [120.0, 25.0], "side": [45.0, 25.0], "twist": 40.0}, 
	"thighR": {"toward": "fwd", "swing": [120.0, 25.0], "side": [45.0, 25.0], "twist": 40.0}, 
	"shinL": {"toward": "back", "swing": [150.0, 5.0], "side": [3.0, 3.0], "twist": 15.0}, 
	"shinR": {"toward": "back", "swing": [150.0, 5.0], "side": [3.0, 3.0], "twist": 15.0}, 
	"footL": {"toward": "up", "swing": [25.0, 45.0], "side": [25.0, 25.0], "twist": 10.0}, 
	"footR": {"toward": "up", "swing": [25.0, 45.0], "side": [25.0, 25.0], "twist": 10.0}, 
}





const TORQUE =  {
	"waist": 160.0, "chestL": 160.0, "chestU": 140.0, 
	"neck": 50.0, "head": 30.0, 
	"uarmL": 70.0, "farmL": 40.0, "handL": 10.0, 
	"uarmR": 70.0, "farmR": 40.0, "handR": 10.0, 
	"thighL": 180.0, "shinL": 110.0, "footL": 40.0, 
	"thighR": 180.0, "shinR": 110.0, "footR": 40.0, 
}


static func subtree(part: String) -> Array[String]:
	var out: Array[String] = [part]
	var i =  0
	while i < out.size():
		for child in PARENT:
			if PARENT[child] == out[i]:
				out.append(child)
		i += 1
	return out




static func path(a: String, b: String) -> Vector2i:
	var up_a =  {}
	var n =  a
	var d =  0
	while true:
		up_a[n] = d
		if not PARENT.has(n):
			break
		n = PARENT[n]
		d += 1
	n = b
	d = 0
	while not up_a.has(n):
		n = PARENT[n]
		d += 1
	return Vector2i(up_a[n], d)



static func hops(a: String, b: String) -> int:
	var up_a =  {}
	var n =  a
	var d =  0
	while true:
		up_a[n] = d
		if not PARENT.has(n):
			break
		n = PARENT[n]
		d += 1
	n = b
	d = 0
	while true:
		if up_a.has(n):
			return up_a[n] + d
		if not PARENT.has(n):
			break
		n = PARENT[n]
		d += 1
	return 99
