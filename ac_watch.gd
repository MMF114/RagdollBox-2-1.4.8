class_name AcWatch
extends Node

const RING =  1200
const STRIDE =  9
const PRE =  90
const POST =  15
const PEAK_SPAN =  36
const SETTLE_SPAN =  2
const TRACK_SPAN =  30
const SEQ_DRIFT =  10
const TARGET_RADIUS =  0.3
const PENDING_US =  1000000
const KEEP_EVENTS =  30
const REPORT_GAP_MS =  300000
const DAY_FILE_MAX =  100 * 1024 * 1024
const DAY_CASES_MAX =  300
const DAY_REPORTS_MAX =  120
const F_CROUCH =  1
const F_PRONE =  2
const F_DOWN =  4
const F_DEAD =  8
const F_ADS =  16
const SNAP_MIN =  5.0
const LOCK_MOVE =  3.0
const FRESH =  18
const ENTRY_SPAN =  18
const SLOW_ENTRY =  300.0
const KICK_AT =  3
const SAVE_EVERY =  600.0
const CALIB_EVERY =  3600.0
const NOTICES =  ["检测到数据异常（1/2）", "检测到数据异常（2/2）"]
const KICKED =  "检测到数据异常，已被移出房间"

static var current: AcWatch
static var force_record =  false
static var force_judge =  false
static var upload =  false
static var dir =  "user://ac"
static var _sent =  {}
static var _strikes_uid =  {}
static var _strikes_dev =  {}

var recording =  false
var judging =  false
var events_written =  0
var cases_written =  0
var cases_uploaded =  0
var last_case =  ""
var events: Array = []
var anomalies: Array = []
var notices: Array = []
var judge =  AcJudge.new()

var _state =  {}
var _keys =  {}
var _save_t =  0.0
var _calib_t =  0.0
var _calib_busy =  false
var _tasks: Array[int] = []
var _notice: AcNotice

var _rings =  {}
var _pending: Array = []
var _stats =  {}
var _recent =  {}
var _reported =  {}
var _case_day =  ""
var _case_count =  0
var _report_count =  0


class Ring:
	var data: Array = []
	var head =  0
	var n =  0

	func _init() -> void :
		data.resize(AcWatch.RING * AcWatch.STRIDE)
		data.fill(0.0)

	func at(k: int) -> int:
		return ((head - n + k + AcWatch.RING) % AcWatch.RING) * AcWatch.STRIDE

	func newest_seq() -> int:
		return int(data[at(n - 1) + 1]) if n > 0 else -1


func _ready() -> void :
	current = self
	process_physics_priority = 110
	recording = Net.is_host() and (Net.dedicated or force_record)
	judging = Net.is_host() and (Net.dedicated or force_judge)
	if Net.is_host():
		Net.on(Net.Msg.REPORT, _on_report)
		Net.events.peer_left.connect(_on_peer_left)
	elif Net.is_client():
		Net.on(Net.Msg.NOTICE, _on_notice)
	if judging:
		_load_store()
		calibrate()


func _exit_tree() -> void :
	if recording:
		for peer in _stats.keys():
			_write_stats(peer)
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()
	if judging:
		save_store(true)
	if current == self:
		current = null


func _process(dt: float) -> void :
	if not judging:
		return
	for id in _tasks.duplicate():
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
			_tasks.erase(id)
	_save_t += dt
	_calib_t += dt
	if _save_t >= SAVE_EVERY:
		_save_t = 0.0
		save_store()
	if _calib_t >= CALIB_EVERY:
		_calib_t = 0.0
		calibrate()


func _physics_process(_dt: float) -> void :
	if not Net.is_host():
		return
	if not Net.dedicated and is_instance_valid(NetPlayers.current):
		var p =  NetPlayers.current.player_of(Net.local_id())
		if p != null:
			_push(Net.local_id(), Net.tick, p.yaw, p.pitch, p._cmd.buttons if p._cmd != null else 0, p)
	if not _pending.is_empty():
		_flush()


func on_cmd(peer: int, c: NetCmd, p: Player) -> void :
	_push(peer, c.seq, c.yaw, c.pitch, c.buttons, p)


func _push(peer: int, seq: int, yaw: float, pitch: float, buttons: int, p: Player) -> void :
	var ring: Ring = _rings.get(peer)
	if ring == null:
		ring = Ring.new()
		_rings[peer] = ring
	var flags =  (F_CROUCH if p.crouching else 0) | (F_PRONE if p.prone != Player.Prone.NONE else 0)\
	| (F_DOWN if p.is_down() else 0) | (F_DEAD if p.is_dead() else 0)\
	| (F_ADS if p.weapon != null and p.weapon.ads else 0)
	var pos =  p.global_position
	var d =  ring.data
	var i =  ring.head * STRIDE
	d[i] = float(Net.tick)
	d[i + 1] = float(seq)
	d[i + 2] = yaw
	d[i + 3] = pitch
	d[i + 4] = float(buttons)
	d[i + 5] = pos.x
	d[i + 6] = pos.y
	d[i + 7] = pos.z
	d[i + 8] = float(flags)
	ring.head = (ring.head + 1) % RING
	ring.n = mini(ring.n + 1, RING)


func on_shot(peer: int, w: FPWeapon, seq: int, hit: Dictionary, view_t: float) -> void :
	var p =  w.player
	var weapon =  w.def.id if w.def != null else ""
	var st: Dictionary = _stats.get(peer, {})
	if st.is_empty():
		st = {"uid": _uid(peer), "name": _name(peer), "mobile": _mobile(peer), "w": {}}
		_stats[peer] = st
	var row: Array = (st.w as Dictionary).get(weapon, [0, 0, 0])
	row[0] = int(row[0]) + 1
	var victim =  NetCombat.player_part(hit.get("collider"))
	if victim == null or victim == p or victim.peer == peer:
		st.w[weapon] = row
		return
	var part =  (hit.collider as DollPart).part_name
	row[1] = int(row[1]) + 1
	if part == "head":
		row[2] = int(row[2]) + 1
	st.w[weapon] = row
	if judging:
		var js =  _state_of(peer)
		js.hits = int(js.get("hits", 0)) + 1
		js.heads = int(js.get("heads", 0)) + (1 if part == "head" else 0)
		if not bool(js.get("suspect", false)):
			judge.add_honest_hit(_uid(peer), _mobile(peer), part == "head")
	var ring: Ring = _rings.get(peer)
	if ring == null or ring.n == 0:
		return
	var newest =  ring.newest_seq()
	if peer == Net.local_id():
		seq = newest
	elif absi(seq - newest) > SEQ_DRIFT:
		seq = newest
	_pending.append({"peer": peer, "victim": victim.peer, "seq": seq, "part": part, "weapon": weapon, 
		"dist": snappedf(p.camera.global_position.distance_to(hit.position), 0.01), 
		"offset": float(Net.tick) - view_t, "us": Time.get_ticks_usec(), 
		"eye_dy": p.camera.global_position.y - p.global_position.y, 
		"chest_dy": victim.ragdoll.part_position("chestU").y - victim.global_position.y, 
		"rtt": Net.peer_rtt(peer)})


func _flush() -> void :
	var now =  Time.get_ticks_usec()
	var keep: Array = []
	for ev in _pending:
		var ring: Ring = _rings.get(int(ev.peer))
		if ring == null:
			continue
		if ring.newest_seq() >= int(ev.seq) + POST or now - int(ev.us) > PENDING_US:
			_finish(ev, ring)
		else:
			keep.append(ev)
	_pending = keep


func _finish(ev: Dictionary, ring: Ring) -> void :
	var seq =  int(ev.seq)
	var d =  ring.data
	var rows: Array[int] = []
	var hit_k =  -1
	for k in ring.n:
		var s =  int(d[ring.at(k) + 1])
		if s > seq - PRE and s <= seq + POST:
			rows.append(ring.at(k))
			if s <= seq:
				hit_k = rows.size() - 1
	if rows.size() < 3 or hit_k < 0:
		return
	var vring: Ring = _rings.get(int(ev.victim))
	var offset =  int(round(float(ev.offset)))
	var yaw_deg: Array = []
	var pitch_deg: Array = []
	var err_deg: Array = []
	var fire =  ""
	var speed: Array[float] = []
	var acc_yaw =  0.0
	var prev_view =  Vector3.ZERO
	var los: Array = []
	for j in rows.size():
		var i =  rows[j]
		var yaw =  float(d[i + 2])
		var pitch =  float(d[i + 3])
		if j > 0:
			acc_yaw += angle_difference(float(d[rows[j - 1] + 2]), yaw)
		var view =  - Basis.from_euler(Vector3(pitch, yaw, 0.0)).z
		speed.append(rad_to_deg(prev_view.angle_to(view)) * Net.TICK_RATE if j > 0 else 0.0)
		prev_view = view
		yaw_deg.append(snappedf(rad_to_deg(acc_yaw), 0.01))
		pitch_deg.append(snappedf(rad_to_deg(pitch), 0.01))
		fire += "1" if int(d[i + 4]) & NetCmd.FIRE != 0 else "0"
		var err =  -1.0
		var sight: Variant = null
		if vring != null:
			var v =  _at_tick(vring, int(d[i]) - offset)
			if v >= 0:
				var eye =  Vector3(float(d[i + 5]), float(d[i + 6]) + float(ev.eye_dy), float(d[i + 7]))
				var vd =  vring.data
				var chest =  Vector3(float(vd[v + 5]), float(vd[v + 6]) + float(ev.chest_dy), float(vd[v + 7]))
				err = rad_to_deg(view.angle_to(chest - eye))
				sight = (chest - eye).normalized()
		err_deg.append(snappedf(err, 0.01))
		los.append(sight)
	var radius =  rad_to_deg(atan(TARGET_RADIUS / maxf(float(ev.dist), 0.5)))
	var press =  _press(fire, hit_k)
	var feat =  {
		"peak": _max(speed, hit_k - PEAK_SPAN, hit_k), 
		"settle": _mean(speed, hit_k - SETTLE_SPAN, hit_k), 
		"err": err_deg[hit_k], 
		"track_sd": _sd(err_deg, hit_k - TRACK_SPAN, hit_k), 
		"react_ms": _react(fire, err_deg, speed, press, radius), 
		"snap": _snap(speed, hit_k - PEAK_SPAN, hit_k), 
		"tgt_move": _moved(los, hit_k - TRACK_SPAN, hit_k), 
	}
	var peak_at =  _argmax(speed, hit_k - PEAK_SPAN, hit_k)
	var keys =  {"flick": int(d[rows[peak_at] + 1]) if peak_at >= 0 else -1, 
		"press": int(d[rows[press] + 1]) if press > 0 else -1, "hit": int(d[rows[hit_k] + 1])}
	var j =  _judged(int(ev.peer), feat, keys)
	for k in range(0, hit_k + 1):
		if int(d[rows[k] + 8]) & (F_DOWN | F_DEAD) != 0:
			j = {"peak": -1.0, "snap": -1.0, "lock": -1.0, "react": -1.0}
			break
	var rec =  {"type": "hit", "time": int(Time.get_unix_time_from_system()), "map": Net.map_id, 
		"uid": _uid(int(ev.peer)), "name": _name(int(ev.peer)), "mobile": _mobile(int(ev.peer)), 
		"victim_uid": _uid(int(ev.victim)), "weapon": ev.weapon, "part": ev.part, "dist": ev.dist, 
		"rtt": roundi(float(ev.rtt)), "rewind": offset, "hit_index": hit_k, "feat": feat, "judge": j, 
		"seq": int(ev.seq), "yaw": yaw_deg, "pitch": pitch_deg, "err": err_deg, "fire": fire}
	var mine: Array = _recent.get(int(ev.peer), [])
	mine.append(rec)
	if mine.size() > KEEP_EVENTS:
		mine.pop_front()
	_recent[int(ev.peer)] = mine
	if events.size() < 400:
		events.append(rec)
	if recording:
		_append_line("events_%s.jsonl" % Time.get_date_string_from_system(), rec)
		events_written += 1
	if judging:
		_judge(int(ev.peer), rec, j)


func _judged(peer: int, feat: Dictionary, keys: Dictionary) -> Dictionary:
	var last: Dictionary = _keys.get(peer, {})
	var j =  {"peak": -1.0, "snap": -1.0, "lock": -1.0, "react": -1.0}
	if float(feat.snap) >= 0.0 and int(keys.flick) >= 0 and int(keys.flick) != int(last.get("flick", -2)):
		j.peak = float(feat.peak)
		j.snap = float(feat.snap)
	if int(keys.press) >= 0 and int(keys.press) != int(last.get("press", -2)):
		j.react = float(feat.react_ms)
	if float(feat.tgt_move) >= LOCK_MOVE and float(feat.track_sd) >= 0.0\
	and int(keys.hit) - int(last.get("lock", -100000)) >= TRACK_SPAN:
		j.lock = float(feat.track_sd)
		last.lock = int(keys.hit)
	last.flick = int(keys.flick)
	last.press = int(keys.press)
	_keys[peer] = last
	return j


func _state_of(peer: int) -> Dictionary:
	var st: Dictionary = _state.get(peer, {})
	if st.is_empty():
		_state[peer] = st
	return st


func _judge(peer: int, rec: Dictionary, j: Dictionary) -> void :
	var st =  _state_of(peer)
	var vs =  judge.judge(st, j)
	var uid =  _uid(peer)
	if vs.size() >= 2:
		_anomaly(peer, vs, st)
		return
	if vs.size() == 1 and not bool(st.get("suspect", false)):
		st.suspect = true
		judge.taint(uid)
		write_case(peer, "suspect", 0, {"views": vs, "counts": st.duplicate()})
		anomalies.append({"peer": peer, "uid": uid, "kind": "suspect", "views": vs, "tick": Net.tick})
		return
	if not bool(st.get("suspect", false)):
		judge.add_honest(uid, bool(rec.mobile), j)


func _anomaly(peer: int, vs: Array, st: Dictionary) -> void :
	var uid =  _uid(peer)
	var dev =  _dev(peer)
	var n =  maxi(int(_strikes_uid.get(uid, 0)), int(_strikes_dev.get(dev, 0))) + 1
	if uid != "":
		_strikes_uid[uid] = n
	if dev != "":
		_strikes_dev[dev] = n
	var counts =  st.duplicate()
	_state[peer] = {"suspect": true}
	judge.taint(uid)
	write_case(peer, "auto", 0, {"views": vs, "strike": n, "counts": counts})
	anomalies.append({"peer": peer, "uid": uid, "kind": "kick" if n >= KICK_AT else "warn", "strike": n, 
		"views": vs, "tick": Net.tick})
	if n >= KICK_AT:
		Net.kick_for(peer, KICKED)
	else:
		_send_notice(peer, NOTICES[n - 1])


func _send_notice(peer: int, text: String) -> void :
	if peer == Net.local_id():
		_show_notice(text)
		return
	var w =  NetWriter.new(Net.Msg.NOTICE)
	w.text(text)
	Net.send_to(peer, w.bytes(), true)


func _on_notice(_from: int, r: NetReader) -> void :
	var text =  r.text()
	if r.ok:
		_show_notice(text)


func _show_notice(text: String) -> void :
	notices.append(text)
	if Net.dedicated or DisplayServer.get_name() == "headless":
		print("AcWatch notice: ", text)
		return
	if _notice == null:
		_notice = AcNotice.new()
		_notice.name = "AcNotice"
		add_child(_notice)
	_notice.show_text(text)


func calibrate() -> void :
	if _calib_busy:
		return
	_calib_busy = true
	var copy: Dictionary = judge.store.duplicate(true)
	_tasks.append(WorkerThreadPool.add_task( func() -> void :
		var out =  AcJudge.calibrate(copy)
		_calibrated.call_deferred(out)))


func _calibrated(out: Dictionary) -> void :
	_calib_busy = false
	judge.lines = out
	judge.calibrated_at = int(Time.get_unix_time_from_system())
	var f =  _open_write("calib.json")
	if f != null:
		f.store_string(JSON.stringify({"time": judge.calibrated_at, "lines": out}, "\t"))


func _load_store() -> void :
	var path =  dir.path_join("honest.json")
	if not FileAccess.file_exists(path):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary and int((d as Dictionary).get("v", 0)) == AcJudge.STORE_V:
		judge.store = d
		if not judge.store.get("uids") is Dictionary:
			judge.store.uids = {}
		if not judge.store.get("tainted") is Dictionary:
			judge.store.tainted = {}


func save_store(now =  false) -> void :
	var copy: Dictionary = judge.store.duplicate(true)
	var path =  dir.path_join("honest.json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var write =  func() -> void :
		var f =  FileAccess.open(path + ".tmp", FileAccess.WRITE)
		if f == null:
			return
		f.store_string(JSON.stringify(copy))
		f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
	if now:
		write.call()
	else:
		_tasks.append(WorkerThreadPool.add_task(write))


func _open_write(file: String) -> FileAccess:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	return FileAccess.open(dir.path_join(file), FileAccess.WRITE)


func _at_tick(ring: Ring, tick: int) -> int:
	var lo =  0
	var hi =  ring.n - 1
	if hi < 0 or int(ring.data[ring.at(0)]) > tick:
		return -1
	while lo < hi:
		var mid =  (lo + hi + 1) / 2
		if int(ring.data[ring.at(mid)]) <= tick:
			lo = mid
		else:
			hi = mid - 1
	return ring.at(lo)


static func _max(a: Array[float], from: int, to: int) -> float:
	var m =  0.0
	for k in range(maxi(from, 0), mini(to, a.size() - 1) + 1):
		m = maxf(m, a[k])
	return snappedf(m, 0.1)


static func _argmax(a: Array[float], from: int, to: int) -> int:
	var at =  -1
	var m =  -1.0
	for k in range(maxi(from, 1), mini(to, a.size() - 1) + 1):
		if a[k] > m:
			m = a[k]
			at = k
	return at


static func _snap(a: Array[float], from: int, to: int) -> float:
	var total =  0.0
	var top =  0.0
	for k in range(maxi(from, 1), mini(to, a.size() - 1) + 1):
		var step =  a[k] / Net.TICK_RATE
		total += step
		top = maxf(top, step)
	if total < SNAP_MIN:
		return -1.0
	return snappedf(top / total, 0.001)


static func _moved(los: Array, from: int, to: int) -> float:
	var start: Variant = null
	var m =  0.0
	for k in range(maxi(from, 0), mini(to, los.size() - 1) + 1):
		if los[k] == null:
			continue
		if start == null:
			start = los[k]
			continue
		m = maxf(m, rad_to_deg((start as Vector3).angle_to(los[k] as Vector3)))
	return snappedf(m, 0.01) if start != null else -1.0


static func _mean(a: Array[float], from: int, to: int) -> float:
	var s =  0.0
	var n =  0
	for k in range(maxi(from, 0), mini(to, a.size() - 1) + 1):
		s += a[k]
		n += 1
	return snappedf(s / maxf(n, 1), 0.1)


static func _sd(a: Array, from: int, to: int) -> float:
	var vals: Array[float] = []
	for k in range(maxi(from, 0), mini(to, a.size() - 1) + 1):
		if float(a[k]) >= 0.0:
			vals.append(float(a[k]))
	if vals.size() < 3:
		return -1.0
	var mean =  0.0
	for v in vals:
		mean += v
	mean /= vals.size()
	var s =  0.0
	for v in vals:
		s += (v - mean) * (v - mean)
	return snappedf(sqrt(s / vals.size()), 0.01)


static func _press(fire: String, hit_k: int) -> int:
	var j =  hit_k
	while j > 0 and not (fire[j] == "1" and fire[j - 1] == "0"):
		j -= 1
	return j


static func _react(fire: String, err: Array, speed: Array[float], j: int, radius: float) -> float:
	if j < FRESH or float(err[j]) < 0.0 or float(err[j]) > radius:
		return -1.0
	if fire.substr(j - FRESH, FRESH).contains("1"):
		return -1.0
	var k =  j
	while k > 0 and float(err[k - 1]) >= 0.0 and float(err[k - 1]) <= radius:
		k -= 1
	if k == 0:
		return -1.0
	for i in range(maxi(k - ENTRY_SPAN, 1), k + 1):
		if speed[i] >= SLOW_ENTRY:
			return -1.0
	return snappedf(float(j - k) * 1000.0 / Net.TICK_RATE, 0.1)


static func report(target: int) -> void :
	_sent[target] = Time.get_ticks_msec()
	if Net.is_host():
		if current != null:
			current._take_report(Net.local_id(), target)
	elif Net.is_client():
		var w =  NetWriter.new(Net.Msg.REPORT)
		w.u32(target)
		Net.send_server(w.bytes(), true)


static func reported_recently(target: int) -> bool:
	return _sent.has(target) and Time.get_ticks_msec() - int(_sent[target]) < REPORT_GAP_MS


func _on_report(from: int, r: NetReader) -> void :
	var target =  r.u32()
	if r.ok:
		_take_report(from, target)


func _take_report(from: int, target: int) -> void :
	if target == from or target == 1 or not Net.peers.has(target):
		return
	var key =  _uid(from) + "|" + _uid(target)
	var now =  Time.get_ticks_msec()
	if _reported.has(key) and now - int(_reported[key]) < REPORT_GAP_MS:
		return
	_reported[key] = now
	write_case(target, "report", from)


func write_case(target: int, why: String, by: int, info: Dictionary = {}) -> String:
	var day =  Time.get_date_string_from_system()
	if day != _case_day:
		_case_day = day
		_case_count = 0
		_report_count = 0
	if _case_count >= DAY_CASES_MAX or (why == "report" and _report_count >= DAY_REPORTS_MAX):
		return ""
	_case_count += 1
	if why == "report":
		_report_count += 1
	var players =  {}
	for peer in _rings:
		players[peer] = {"uid": _uid(peer), "name": _name(peer), "mobile": _mobile(peer), "ring": _dump(_rings[peer])}
	var case =  {"why": why, "time": int(Time.get_unix_time_from_system()), "map": Net.map_id, "tick": Net.tick, 
		"stride": STRIDE, "target": target, "target_uid": _uid(target), "target_dev": _dev(target), 
		"target_name": _name(target), "by": by, "by_uid": _uid(by) if by != 0 else "", 
		"players": players, "events": _recent.get(target, []).duplicate(), 
		"stats": _stats.get(target, {}).duplicate(true), "info": info, "lines": judge.lines.duplicate(true)}
	var folder =  dir.path_join("cases")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path =  folder.path_join("%s_%s_%s.case" % [Time.get_datetime_string_from_system().replace(":", "-"), why, 
		_uid(target).left(8)])
	var f =  FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return ""
	f.store_var(case)
	f.close()
	cases_written += 1
	last_case = path
	if Net.dedicated or upload:
		_upload(path, case)
	return path


func _upload(path: String, case: Dictionary) -> void :
	var meta =  {"why": case.why, "time": case.time, "map": case.map, "uid": case.target_uid, "dev": case.target_dev, 
		"name": case.target_name, "by_uid": case.by_uid, "views": (case.info as Dictionary).get("views", []), 
		"strike": int((case.info as Dictionary).get("strike", 0)), "events": (case.events as Array).size()}
	var req =  HTTPRequest.new()
	req.timeout = 30.0
	add_child(req)
	req.request_completed.connect( func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void :
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			cases_uploaded += 1
		else:
			push_warning("AcWatch: case upload failed (%d, %d)" % [result, code])
		req.queue_free())
	var headers =  ["content-type: application/octet-stream", 
		"x-ac-meta: " + Marshalls.utf8_to_base64(JSON.stringify(meta))]
	if req.request_raw(AcBans.api + "/rdb2/ac/case", headers, HTTPClient.METHOD_POST, 
			FileAccess.get_file_as_bytes(path)) != OK:
		req.queue_free()


static func _dump(ring: Ring) -> PackedFloat64Array:
	var out =  PackedFloat64Array()
	out.resize(ring.n * STRIDE)
	for k in ring.n:
		var i =  ring.at(k)
		for s in STRIDE:
			out[k * STRIDE + s] = float(ring.data[i + s])
	return out


func _on_peer_left(id: int) -> void :
	if recording and _stats.has(id):
		_write_stats(id)
	_stats.erase(id)
	_rings.erase(id)
	_recent.erase(id)
	_state.erase(id)
	_keys.erase(id)


func _write_stats(peer: int) -> void :
	var st: Dictionary = _stats.get(peer, {})
	if st.is_empty():
		return
	var rec =  st.duplicate(true)
	rec.type = "stats"
	rec.time = int(Time.get_unix_time_from_system())
	rec.map = Net.map_id
	_append_line("events_%s.jsonl" % Time.get_date_string_from_system(), rec)


func _append_line(file: String, rec: Dictionary) -> void :
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var path =  dir.path_join(file)
	var f =  FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path)\
	else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	if f.get_length() > DAY_FILE_MAX:
		f.close()
		return
	f.seek_end()
	f.store_line(JSON.stringify(rec))
	f.close()


static func _uid(peer: int) -> String:
	if peer == Net.local_id() and Net.is_host():
		return Net.uid()
	return str(Net.peers.get(peer, {}).get("uid", ""))


static func _name(peer: int) -> String:
	return str(Net.peers.get(peer, {}).get("name", Net.local_name if peer == Net.local_id() else ""))


static func _dev(peer: int) -> String:
	if peer == Net.local_id() and Net.is_host():
		return Net.device()
	return str(Net.peers.get(peer, {}).get("dev", ""))


static func _mobile(peer: int) -> bool:
	if peer == Net.local_id():
		return OS.has_feature("mobile")
	return bool(Net.peers.get(peer, {}).get("mobile", false))
