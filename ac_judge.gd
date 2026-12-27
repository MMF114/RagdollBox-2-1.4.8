class_name AcJudge
extends RefCounted

const AIM =  ["peak", "snap", "lock"]
const TRIG =  ["react"]
const FEATURES =  {"peak": 1, "snap": 1, "lock": -1, "react": -1}
const REACT_CAP =  110.0
const CONF =  0.999
const VIEW_P =  1e-06
const QUANTILE_N =  5000
const MID_N =  300
const MID_Q =  0.99
const KEEP_PER_UID =  100
const MAX_UIDS =  3000
const HEAD_MIN_HITS =  30
const HEAD_JUDGE_HITS =  10
const STORE_V =  1

static var min_n =  200
static var min_uids =  5
static var min_head_uids =  10
static var _lf: PackedFloat64Array = PackedFloat64Array([0.0])

var lines =  {}
var calibrated_at =  0
var store =  {"v": STORE_V, "uids": {}, "tainted": {}}


func active() -> bool:
	return not lines.is_empty()


func _row(uid: String, mobile: bool) -> Dictionary:
	var uids: Dictionary = store.uids
	var row: Dictionary = uids.get(uid, {})
	if row.is_empty():
		if uids.size() >= MAX_UIDS:
			var old =  uids.keys()
			old.sort_custom( func(a: String, b: String) -> bool: return int(uids[a].get("t", 0)) < int(uids[b].get("t", 0)))
			for k in old.slice(0, MAX_UIDS / 10):
				uids.erase(k)
		row = {"m": mobile, "s": [], "h": 0, "hd": 0}
		uids[uid] = row
	row.t = int(Time.get_unix_time_from_system())
	return row


func add_honest(uid: String, mobile: bool, j: Dictionary) -> void :
	if uid == "" or (store.tainted as Dictionary).has(uid):
		return
	var row =  _row(uid, mobile)
	var s: Array = row.s
	s.append([float(j.get("peak", -1.0)), float(j.get("snap", -1.0)), float(j.get("lock", -1.0)), float(j.get("react", -1.0))])
	while s.size() > KEEP_PER_UID:
		s.pop_front()


func add_honest_hit(uid: String, mobile: bool, head: bool) -> void :
	if uid == "" or (store.tainted as Dictionary).has(uid):
		return
	var row =  _row(uid, mobile)
	row.h = int(row.h) + 1
	if head:
		row.hd = int(row.hd) + 1


func taint(uid: String) -> void :
	if uid == "":
		return
	store.tainted[uid] = int(Time.get_unix_time_from_system())
	(store.uids as Dictionary).erase(uid)


static func calibrate(st: Dictionary) -> Dictionary:
	var keys =  FEATURES.keys()
	var groups =  {"all": {}, "pc": {}, "mobile": {}}
	for g in groups:
		for k in keys:
			groups[g][k] = [[], {}]
	var head_ratios =  []
	for uid in st.get("uids", {}):
		var row: Dictionary = st.uids[uid]
		var g =  "mobile" if bool(row.get("m", false)) else "pc"
		for s in row.get("s", []):
			for i in keys.size():
				var v =  float(s[i])
				if v < 0.0:
					continue
				for gg in ["all", g]:
					(groups[gg][keys[i]][0] as Array).append(v)
					(groups[gg][keys[i]][1] as Dictionary)[uid] = true
		if int(row.get("h", 0)) >= HEAD_MIN_HITS:
			head_ratios.append(float(row.hd) / float(row.h))
	var out =  {}
	for k in keys:
		var best =  {}
		for g in groups:
			var vals: Array = groups[g][k][0]
			var uids: int = (groups[g][k][1] as Dictionary).size()
			if vals.size() < min_n or uids < min_uids:
				continue
			var line =  _line(vals, int(FEATURES[k]), REACT_CAP if k == "react" else INF)
			line.n = vals.size()
			line.uids = uids
			line.group = g
			if best.is_empty() or _looser(line, best, int(FEATURES[k])):
				best = line
		if best.is_empty():
			continue
		out[k] = best
	if head_ratios.size() >= min_head_uids:
		var h =  _line(head_ratios, 1)
		h.n = head_ratios.size()
		if float(h.line) > 0.0:
			out["head"] = h
	return out


static func _looser(a: Dictionary, b: Dictionary, dir: int) -> bool:
	if dir > 0:
		return float(a.line) > float(b.line)
	return float(a.line) < float(b.line)


static func _line(vals: Array, dir: int, cap: float = INF) -> Dictionary:
	var v =  vals.duplicate()
	v.sort()
	var n =  v.size()
	var q =  CONF if n >= QUANTILE_N else (MID_Q if n >= MID_N else 1.0)
	var line: float
	if dir > 0:
		line = float(v[int(ceil(float(n - 1) * q))])
	else:
		line = minf(float(v[int(floor(float(n - 1) * (1.0 - q)))]), cap)
	var e =  0
	for x in v:
		if (dir > 0 and float(x) >= line) or (dir < 0 and float(x) <= line):
			e += 1
	return {"line": line, "dir": dir, "p0": upper_bound(e, n, CONF)}


func beyond(k: String, v: float) -> bool:
	if v < 0.0 or not lines.has(k):
		return false
	var l: Dictionary = lines[k]
	return v >= float(l.line) if int(l.dir) > 0 else v <= float(l.line)


func view_p0(keys: Array) -> float:
	var p =  0.0
	for k in keys:
		if lines.has(k):
			p += float(lines[k].p0)
	return minf(p, 1.0)


func judge(state: Dictionary, j: Dictionary) -> Array:
	var aim_def =  false
	var aim_bad =  false
	for k in AIM:
		if lines.has(k) and float(j.get(k, -1.0)) >= 0.0:
			aim_def = true
			aim_bad = aim_bad or beyond(k, float(j[k]))
	if aim_def:
		state.aim_n = int(state.get("aim_n", 0)) + 1
		state.aim_k = int(state.get("aim_k", 0)) + (1 if aim_bad else 0)
	if lines.has("react") and float(j.get("react", -1.0)) >= 0.0:
		state.trig_n = int(state.get("trig_n", 0)) + 1
		state.trig_k = int(state.get("trig_k", 0)) + (1 if beyond("react", float(j.react)) else 0)
	return views(state)


func views(state: Dictionary) -> Array:
	var out =  []
	var pa =  view_p0(AIM)
	if pa > 0.0 and binom_sf(int(state.get("aim_k", 0)), int(state.get("aim_n", 0)), pa) < VIEW_P:
		out.append("aim")
	var pt =  view_p0(TRIG)
	if pt > 0.0 and binom_sf(int(state.get("trig_k", 0)), int(state.get("trig_n", 0)), pt) < VIEW_P:
		out.append("trigger")
	var hits =  int(state.get("hits", 0))
	if lines.has("head") and hits >= HEAD_JUDGE_HITS:
		if lower_bound(int(state.get("heads", 0)), hits, CONF) > float(lines.head.line):
			out.append("stats")
	return out


static func ln_fact(n: int) -> float:
	if n < 1024:
		while _lf.size() <= n:
			_lf.append(_lf[_lf.size() - 1] + log(float(_lf.size())))
		return _lf[n]
	var x =  float(n)
	return x * log(x) - x + 0.5 * log(TAU * x) + 1.0 / (12.0 * x)


static func ln_pmf(i: int, n: int, p: float) -> float:
	if p <= 0.0:
		return 0.0 if i == 0 else - INF
	if p >= 1.0:
		return 0.0 if i == n else - INF
	return ln_fact(n) - ln_fact(i) - ln_fact(n - i) + float(i) * log(p) + float(n - i) * log(1.0 - p)


static func binom_sf(k: int, n: int, p: float) -> float:
	if k <= 0:
		return 1.0
	if k > n:
		return 0.0
	var s =  0.0
	var peak =  0.0
	for i in range(k, n + 1):
		var t =  exp(ln_pmf(i, n, p))
		s += t
		peak = maxf(peak, t)
		if t < peak * 1e-12 and float(i) > float(n) * p:
			break
	return minf(s, 1.0)


static func binom_cdf(k: int, n: int, p: float) -> float:
	return 1.0 - binom_sf(k + 1, n, p)


static func upper_bound(e: int, n: int, conf: float) -> float:
	if n <= 0:
		return 1.0
	if e <= 0:
		return 1.0 - pow(1.0 - conf, 1.0 / float(n))
	var lo =  float(e) / float(n)
	var hi =  1.0
	for _i in 60:
		var mid =  (lo + hi) * 0.5
		if binom_cdf(e, n, mid) > 1.0 - conf:
			lo = mid
		else:
			hi = mid
	return hi


static func lower_bound(k: int, n: int, conf: float) -> float:
	if k <= 0 or n <= 0:
		return 0.0
	var lo =  0.0
	var hi =  float(k) / float(n)
	for _i in 60:
		var mid =  (lo + hi) * 0.5
		if binom_sf(k, n, mid) < 1.0 - conf:
			lo = mid
		else:
			hi = mid
	return lo
