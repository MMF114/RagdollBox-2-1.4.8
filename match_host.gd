class_name MatchHost
extends Node

const CFG =  "user://match.cfg"
const BENCH_DEPTH =  60.0
const BENCH_OVER_VOID =  6.0
const BENCH_HALF =  9.0
const BENCH_STEP =  1.8
const BENCH_WALL =  3.0
const TAKEN =  1.0
const PICK =  3

static var current: MatchHost

var main: Node3D
var _bench_at =  Vector3.ZERO
var _dead =  {}
var _hurt =  {}
var _dealt =  {}
var _seen =  {}
var _feed_serial =  0
var _face_serial =  0
var _dirty =  false
var _benched =  {}
var _turned =  {}
var _zeros: Array = []
var _rng =  RandomNumberGenerator.new()
var _gun_won =  0
var _section =  "match"
var bots: MatchBots


func _ready() -> void :
	current = self
	_rng.randomize()
	Match.state = Match.State.WAITING
	Net.on(Net.Msg.MATCH_WISH, _on_wish)
	Net.events.peer_ready.connect(_on_joined)
	Net.events.peer_left.connect(_on_left)
	Match.map_id = str((main.get("map_entry") as Dictionary).get("id", ""))
	var fps =  not Match.fps_pick.is_empty()
	_section = Match.FPS_CFG if fps else "match"
	var cfg =  ConfigFile.new()
	var saved: Variant = cfg.get_value(_section, Match.map_id, {}) if cfg.load(CFG) == OK else {}
	var base: Dictionary = (saved as Dictionary).duplicate(true) if saved is Dictionary else {}
	if fps:
		base.merge(Match.fps_pick, true)
		base.fps = true
		Match.fps_pick = {}
	Match.settings = Match.clean(base, Match.map_id)
	Match.infected = false
	Match.infect_at = 0.0
	if Match.bots_pick >= 0:
		Match.settings.bots = Match.bots_pick == 1
		Match.bots_pick = -1
	Match.roster = {}
	Match.feed = []
	Match.winner = Match.DRAW
	Match.bank = [[0, 0], [0, 0]]
	bots = MatchBots.new(main)
	_build_bench()
	if not Net.dedicated:
		_add(1)
	_fill_bots()
	_enter.call_deferred(Match.State.WAITING)


func _exit_tree() -> void :
	FpsRules.release()
	if current == self:
		current = null
	if Net.events.peer_ready.is_connected(_on_joined):
		Net.events.peer_ready.disconnect(_on_joined)
	if Net.events.peer_left.is_connected(_on_left):
		Net.events.peer_left.disconnect(_on_left)


func _build_bench() -> void :
	var c =  MatchMaps.center(Match.map_id)
	var void_y: float = main.call("match_void_y")
	_bench_at = Vector3(c.x, maxf(minf(c.y, 0.0) - BENCH_DEPTH, void_y + BENCH_OVER_VOID), c.z)
	var body =  StaticBody3D.new()
	body.name = "MatchBench"
	main.add_child(body)
	body.global_position = _bench_at
	var span =  BENCH_HALF * 2.0
	var boxes =  [
		[Vector3(0.0, -0.5, 0.0), Vector3(span + 2.0, 1.0, span + 2.0)], 
		[Vector3(BENCH_HALF + 0.5, BENCH_WALL * 0.5, 0.0), Vector3(1.0, BENCH_WALL, span + 2.0)], 
		[Vector3( - BENCH_HALF - 0.5, BENCH_WALL * 0.5, 0.0), Vector3(1.0, BENCH_WALL, span + 2.0)], 
		[Vector3(0.0, BENCH_WALL * 0.5, BENCH_HALF + 0.5), Vector3(span + 2.0, BENCH_WALL, 1.0)], 
		[Vector3(0.0, BENCH_WALL * 0.5, - BENCH_HALF - 0.5), Vector3(span + 2.0, BENCH_WALL, 1.0)], 
		[Vector3(0.0, BENCH_WALL + 0.5, 0.0), Vector3(span + 2.0, 1.0, span + 2.0)], 
	]
	for b in boxes:
		var cs =  CollisionShape3D.new()
		var sh =  BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		body.add_child(cs)


func _physics_process(dt: float) -> void :
	FpsRules.sync()
	match Match.state:
		Match.State.WAITING:
			if Match.fps():
				_tick_auto()
		Match.State.COUNTDOWN:
			if Match.left() <= 0.0:
				_enter(Match.State.PLAYING)
		Match.State.PLAYING:
			if Match.infection():
				_tick_infection()
			_tick_deaths(dt)
			if Match.state == Match.State.PLAYING:
				_check_end()
		Match.State.BETWEEN:
			if Match.left() <= 0.0:
				if _match_won():
					_finish(-2)
				else:
					_begin_round()
		Match.State.RESULTS:
			if Match.left() <= 0.0:
				_enter(Match.State.WAITING)
	_hold_bench()
	if _dirty:
		_dirty = false
		Match.serial += 1
		Match.send(0)


func _enter(s: int) -> void :
	Match.state = s
	match s:
		Match.State.WAITING:
			Match.ends_at = 0.0
			_reassign()
			_fill_bots()
			for peer in Match.roster:
				_bench(peer)
		Match.State.COUNTDOWN:
			var wait =  float(Match.settings.countdown) if Match.round_no <= 1 else float(Match.ROUND_COUNTDOWN)
			Match.ends_at = Match.now() + wait
		Match.State.PLAYING:
			Match.ends_at = Match.now() + float(Match.settings.time) * 60.0 if int(Match.settings.time) > 0 else 0.0
			if Match.infection():
				Match.infected = false
				Match.infect_at = Match.now() + float(Match.settings.get("infect", Match.INFECT_DELAY))
		Match.State.BETWEEN:
			Match.ends_at = Match.now() + Match.ROUND_END_TIME
		Match.State.RESULTS:
			Match.ends_at = Match.now() + Match.RESULTS_TIME
	_dirty = true


func _reset_match() -> void :
	Match.feed = []
	Match.winner = Match.DRAW
	Match.bank = [[0, 0], [0, 0]]
	Match.round_no = 0
	Match.wins = [0, 0]
	Match.round_winner = Match.DRAW
	_gun_won = 0
	for peer in Match.roster:
		var e: Dictionary = Match.roster[peer]
		e.kills = 0
		e.assists = 0
		e.deaths = 0
		e.score = 0
		e.wins = 0
		e.lvl = 0


func _begin_round() -> void :
	Match.round_no += 1
	Match.round_winner = Match.DRAW
	_hurt.clear()
	_dealt.clear()
	_seen.clear()
	_dead.clear()
	_turned.clear()
	Match.infected = false
	Match.infect_at = 0.0
	Match.zeros = []
	if Match.infection():
		for id in Match.roster:
			if Match.team_of(id) == Match.ZOMBIES:
				Match.roster[id].team = Match.HUMANS
	_reassign()
	_fill_bots(false)
	for peer in Match.roster:
		(Match.roster[peer] as Dictionary).erase("out")
	bots.clear()
	main.call("match_wipe")
	if NetPlayers.current != null:
		NetPlayers.current.apply_kits()
	_first_spawns()
	_enter(Match.State.COUNTDOWN)


func _tick_auto() -> void :
	if not can_start():
		if Match.ends_at != 0.0:
			Match.ends_at = 0.0
			_dirty = true
		return
	if Match.ends_at == 0.0:
		Match.ends_at = Match.now() + Match.AUTO_START
		_dirty = true
	elif Match.left() <= 0.0:
		start()


func _tick_infection() -> void :
	if Match.infected:
		if Match.members(Match.ZOMBIES).is_empty() and Match.members(Match.HUMANS).size() > 1:
			_pick_zombies(1)
		return
	if Match.infect_at > 0.0 and Match.now() >= Match.infect_at:
		Match.infected = true
		Match.infect_at = 0.0
		_pick_zombies(Match.zombie_count(Match.players_in().size()))
		_dirty = true


func _pick_zombies(n: int) -> void :
	var fresh: Array = []
	var again: Array = []
	for id in Match.members(Match.HUMANS):
		var b =  _body(id)
		if b != null and not Bodies.dead(b):
			(again if _zeros.has(id) else fresh).append(id)
	_shuffle(fresh)
	_shuffle(again)
	var pool =  fresh + again
	n = mini(n, pool.size() - 1)
	var picked: Array = []
	for i in n:
		var id =  int(pool[i])
		picked.append(id)
		Match.roster[id].team = Match.ZOMBIES
		_feed_serial += 1
		Match.feed.append([_feed_serial, 0, id, "infect", Match.F_INFECT])
		while Match.feed.size() > Match.FEED_MAX:
			Match.feed.pop_front()
		var b =  _body(id)
		if Match.is_bot(id):
			var at: Vector3 = b.global_position if b != null else _respawn_point(id)[0]
			var yaw: float = (b as Npc).yaw if b is Npc else 0.0
			bots.spawn(id, at, yaw)
		elif b is Player:
			_outfit(id, b as Player)
	if not picked.is_empty():
		_zeros = picked
		Match.zeros.append_array(picked)
	_dirty = true


func _shuffle(list: Array) -> void :
	for i in range(list.size() - 1, 0, -1):
		var j =  _rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t


func _outfit(peer: int, p: Player) -> void :
	if p == null or Match.is_bot(peer):
		return
	var k =  Match.kind()
	if k != Match.Kind.GUNGAME and k != Match.Kind.INFECTION and int(Match.settings.get("kit_mode", 0)) != Match.KIT_RANDOM\
	and RoomRules.attach_mode() != RoomRules.Attach.RANDOM:
		return
	if NetPlayers.current != null:
		NetPlayers.current.kit_peer(peer, true)
	if k == Match.Kind.INFECTION and Match.team_of(peer) == Match.ZOMBIES and not p.zombie:
		p.set_zombie(ZombieInfection.STAGE, randi())
		NetPlayers.zombie_changed(p)


func _level_up(peer: int) -> void :
	var b =  _body(peer)
	if b == null or Bodies.dead(b):
		return
	if Match.is_bot(peer):
		bots.rearm(peer)
	elif b is Player:
		_outfit(peer, b as Player)


func can_start() -> bool:
	if Match.state != Match.State.WAITING:
		return false
	if Match.teams() and not Match.infection():
		return not Match.members(0).is_empty() and not Match.members(1).is_empty()
	return Match.players_in().size() >= 2


func start() -> void :
	if can_start():
		_reset_match()
		_begin_round()


func set_setting(key: String, value: Variant) -> void :
	if Match.state != Match.State.WAITING:
		return
	var s =  Match.settings.duplicate(true)
	s[key] = value
	if key == "kind" or key == "format":
		s.target = Match.target_default(int(s.kind), str(s.format))
	if key == "kind":
		s.time = Match.time_default(int(s.kind))
	Match.settings = Match.clean(s, Match.map_id)
	if key == "format" or key == "kind":
		if not Match.infection():
			for id in Match.roster:
				if Match.is_bot(id) and Match.team_of(id) == Match.ZOMBIES and not Match.teams():
					Match.roster[id].team = Match.HUMANS
		_reassign()
	_fill_bots()
	var cfg =  ConfigFile.new()
	cfg.load(CFG)
	cfg.set_value(_section, Match.map_id, Match.settings)
	cfg.save(CFG)
	_dirty = true


func refill() -> void :
	_fill_bots()
	_dirty = true


func move(peer: int, team: int) -> void :
	if Match.state != Match.State.WAITING or not Match.roster.has(peer):
		return
	if team == Match.SPECTATOR:
		Match.roster[peer].team = Match.SPECTATOR
		Match.roster[peer].watch = true
	elif Match.infection():
		if team != Match.HUMANS or Match.team_of(peer) == Match.HUMANS:
			return
		Match.roster[peer].team = Match.HUMANS
		Match.roster[peer].erase("watch")
	elif Match.teams() and (team == 0 or team == 1):
		if Match.team_of(peer) == team or Match.humans(team).size() >= Match.team_size():
			return
		Match.roster[peer].team = team
		Match.roster[peer].erase("watch")
	elif not Match.teams() and team == 0:
		if Match.humans(0).size() >= Match.team_size():
			return
		Match.roster[peer].team = 0
		Match.roster[peer].erase("watch")
	else:
		return
	_fill_bots()
	_dirty = true


func hurt(victim: int, from: int, weapon: String, melee: bool) -> void :
	if Match.state != Match.State.PLAYING or not Match.roster.has(victim):
		return
	var b =  _body(victim)
	if b != null and Bodies.dead(b):
		return
	_settle(victim, b)
	_hurt[victim] = [from, Match.now(), weapon, melee]
	if not _seen.has(victim) and b != null:
		_seen[victim] = _harm(b)
	var by: Dictionary = _dealt.get_or_add(victim, {})
	var row: Array = by.get(from, [0.0, weapon, melee])
	row[1] = weapon
	row[2] = melee
	by[from] = row


static func _harm(b: Node) -> float:
	var bl: DollBleeding = b.get("bleeding")
	if bl == null:
		return 0.0
	var life =  clampf(1.0 - bl.life, 0.0, 1.0)
	return life + clampf(bl.lost_fraction() / maxf(bl._lethal(), 0.01), 0.0, 1.0)


func _settle(victim: int, b: Node = null) -> void :
	if not _seen.has(victim):
		return
	if b == null:
		b = _body(victim)
	if b == null:
		return
	var now_h =  _harm(b)
	var was =  float(_seen[victim])
	_seen[victim] = now_h
	var by: Dictionary = _dealt.get(victim, {})
	if now_h < was:
		var k =  now_h / was if was > 0.0 else 0.0
		for id: Variant in by:
			var row: Array = by[id]
			row[0] = float(row[0]) * k
		return
	var rec: Array = _hurt.get(victim, [])
	if now_h == was or rec.is_empty() or Match.now() - float(rec[1]) > Match.BLAME_TIME:
		return
	var from =  int(rec[0])
	var row: Array = by.get(from, [0.0, str(rec[2]), bool(rec[3])])
	row[0] = float(row[0]) + now_h - was
	by[from] = row
	_dealt[victim] = by


func _forget(victim: int) -> void :
	_hurt.erase(victim)
	_dealt.erase(victim)
	_seen.erase(victim)


func _on_wish(from: int, r: NetReader) -> void :
	var team =  r.u8() - 1
	if r.ok:
		move(from, team)


func _on_joined(id: int) -> void :
	_add(id)
	_fill_bots()
	if Match.in_play(id) and _late(id):
		_bench(id)
	elif Match.in_play(id) and (Match.state == Match.State.PLAYING or Match.state == Match.State.COUNTDOWN):
		var pick =  _respawn_point(id)
		_place(id, pick[0], pick[1])
	else:
		_bench(id)
	_dirty = true


func _on_left(id: int) -> void :
	_drop(id)
	_fill_bots()
	_dirty = true


func _drop(id: int) -> void :
	if not Match.roster.has(id):
		return
	var team =  Match.team_of(id)
	if Match.teams() and team >= 0 and (Match.state == Match.State.COUNTDOWN or Match.state == Match.State.PLAYING):
		var e: Dictionary = Match.roster[id]
		var b: Array = Match.bank[team]
		b[0] = int(b[0]) + int(e.get("kills", 0))
		b[1] = int(b[1]) + int(e.get("score", 0))
	if Match.is_bot(id):
		bots.despawn(id)
		bots.forget(id)
	Match.roster.erase(id)
	_dead.erase(id)
	_forget(id)
	_turned.erase(id)


func _fill_bots(spawn_now =  true) -> void :
	if Match.state == Match.State.RESULTS or bots == null:
		return
	if Match.infection():
		_fill_infection(spawn_now)
		return
	var want =  {0: 0, 1: 0}
	if bool(Match.settings.get("bots", false)):
		if Match.teams():
			for t in 2:
				want[t] = maxi(0, Match.team_size() - Match.humans(t).size())
		else:
			var total =  mini(int(Match.settings.get("bot_fill", 4)), mini(Match.team_size(), MatchBots.MAX + 1))
			want[0] = clampi(total - Match.humans(0).size(), 0, MatchBots.MAX)
	for id in Match.roster.keys():
		if Match.is_bot(id) and (Match.team_of(id) < 0 or ( not Match.teams() and Match.team_of(id) != 0)):
			_drop(id)
			_dirty = true
	for t in 2:
		var have =  Match.bots(t)
		var n =  int(want[t])
		while have.size() > n:
			_drop(int(have.pop_back()))
			_dirty = true
		while have.size() < n:
			have.append(_new_bot(t, spawn_now))
			_dirty = true


func _fill_infection(spawn_now: bool) -> void :
	for id in Match.roster.keys():
		if Match.is_bot(id) and Match.team_of(id) < 0:
			_drop(id)
			_dirty = true
	var n =  0
	if bool(Match.settings.get("bots", false)):
		var people =  Match.humans(Match.HUMANS).size() + Match.humans(Match.ZOMBIES).size()
		var total =  mini(int(Match.settings.get("bot_fill", 4)), mini(Match.team_size(), MatchBots.MAX + 1))
		n = clampi(total - people, 0, MatchBots.MAX)
	var have =  Match.bots(Match.HUMANS)
	have.append_array(Match.bots(Match.ZOMBIES))
	have.sort()
	have.reverse()
	while have.size() > n:
		_drop(int(have.pop_back()))
		_dirty = true
	while have.size() < n:
		have.append(_new_bot(_free_team(), spawn_now))
		_dirty = true


func _new_bot(team: int, spawn_now: bool) -> int:
	var k =  0
	while Match.roster.has(Match.BOT_BASE - k):
		k += 1
	var id =  Match.BOT_BASE - k
	Match.roster[id] = {"bot": k + 1, "team": team, "kills": 0, "assists": 0, "deaths": 0, "score": 0, "wins": 0, "lvl": 0, 
		"face": [0, 0.0], "ent": 0}
	if _late(id):
		return id
	if spawn_now and (Match.state == Match.State.COUNTDOWN or Match.state == Match.State.PLAYING):
		var pick =  _respawn_point(id)
		_place(id, pick[0], pick[1])
	return id


func _late(id: int) -> bool:
	if not Match.one_life() or not (Match.state == Match.State.PLAYING or Match.state == Match.State.BETWEEN):
		return false
	Match.roster[id].out = true
	return true


func _add(peer: int) -> void :
	var who =  str((Net.peers.get(peer, {}) as Dictionary).get("name", "玩家"))
	Match.roster[peer] = {"name": who, "team": Match.SPECTATOR, "kills": 0, "assists": 0, "deaths": 0, "score": 0, "wins": 0, 
		"lvl": 0, "face": [0, 0.0]}
	if Match.state != Match.State.RESULTS:
		Match.roster[peer].team = _free_team()


func _free_team() -> int:
	if Match.infection():
		var count =  Match.humans(Match.HUMANS).size() + Match.humans(Match.ZOMBIES).size()
		if count >= Match.team_size():
			return Match.SPECTATOR
		return Match.ZOMBIES if Match.infected and Match.state == Match.State.PLAYING else Match.HUMANS
	if not Match.teams():
		return 0 if Match.humans(0).size() < Match.team_size() else Match.SPECTATOR
	var a =  Match.humans(0).size()
	var b =  Match.humans(1).size()
	var n =  Match.team_size()
	if a <= b and a < n:
		return 0
	if b < n:
		return 1
	if a < n:
		return 0
	return Match.SPECTATOR


func _reassign() -> void :
	var order: Array = []
	for id in Match.roster:
		if not Match.is_bot(id):
			order.append(id)
	order.sort()
	if Match.infection():
		var m =  0
		for peer in order:
			if bool(Match.roster[peer].get("watch", false)):
				continue
			if m >= Match.team_size():
				Match.roster[peer].team = Match.SPECTATOR
			elif Match.team_of(peer) < 0 or Match.state != Match.State.PLAYING:
				Match.roster[peer].team = Match.ZOMBIES if Match.infected and Match.state == Match.State.PLAYING\
				and Match.team_of(peer) == Match.ZOMBIES else Match.HUMANS
			m += 1
		return
	if not Match.teams():
		var n =  0
		for peer in order:
			if bool(Match.roster[peer].get("watch", false)):
				continue
			Match.roster[peer].team = 0 if n < Match.team_size() else Match.SPECTATOR
			n += 1
		return
	var size =  Match.team_size()
	for t in 2:
		var list =  Match.humans(t)
		list.sort()
		for i in range(size, list.size()):
			Match.roster[list[i]].team = Match.SPECTATOR
	for peer in order:
		if Match.team_of(peer) < 0 and not bool(Match.roster[peer].get("watch", false)):
			Match.roster[peer].team = _free_team()


func _player(peer: int) -> Player:
	if NetPlayers.current == null:
		return null
	return NetPlayers.current.player_of(peer)


func _body(id: int) -> Node3D:
	if Match.is_bot(id):
		return bots.body(id) if bots != null else null
	return _player(id)


func _first_spawns() -> void :
	var used: Array[Vector3] = []
	var by_team =  [0, 0]
	var order: Array = []
	var later: Array = []
	for id in Match.roster:
		(later if Match.is_bot(id) else order).append(id)
	order.sort()
	later.sort()
	later.reverse()
	order.append_array(later)
	for peer in order:
		var team =  Match.team_of(peer)
		if team < 0:
			_bench(peer)
			continue
		var at: Vector3
		if Match.teams() and not Match.infection():
			var side =  MatchMaps.side(Match.map_id, team)
			at = side[by_team[team] %side.size()]
			by_team[team] += 1
		else:
			at = _spread(used)
		used.append(at)
		_place(peer, at, _face(at, team))


func _spread(used: Array[Vector3]) -> Vector3:
	var pts =  MatchMaps.points(Match.map_id, "ffa")
	if used.is_empty():
		return pts[randi() % pts.size()]
	var best: Vector3 = pts[0]
	var best_d =  -1.0
	for p: Vector3 in pts:
		var d =  INF
		for u in used:
			d = minf(d, p.distance_to(u))
		if d > best_d:
			best_d = d
			best = p
	return best


func _respawn_point(peer: int) -> Array:
	var team =  Match.team_of(peer)
	var random =  not Match.teams() or Match.infection() or str(Match.settings.spawn) == "random"
	var pts: Array = MatchMaps.points(Match.map_id, "ffa") if random else MatchMaps.side(Match.map_id, maxi(team, 0))
	var foes: Array[Vector3] = []
	var near: Array[Vector3] = []
	for other in Match.roster:
		if other == peer or not Match.in_play(other):
			continue
		var p =  _body(other)
		if p == null or Bodies.dead(p):
			continue
		near.append(p.global_position)
		if not Match.allies(peer, other):
			foes.append(p.global_position)
	var scored: Array = []
	for at: Vector3 in pts:
		var taken =  false
		for q in near:
			if Vector2(q.x - at.x, q.z - at.z).length() < TAKEN and absf(q.y - at.y) < 2.5:
				taken = true
				break
		if taken:
			continue
		var d =  1000.0
		for f in foes:
			d = minf(d, at.distance_to(f))
		scored.append([d + randf(), at])
	if scored.is_empty():
		var any: Vector3 = pts[randi() % pts.size()]
		return [any, _face(any, team)]
	scored.sort_custom( func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var pick: Vector3 = scored[randi() % mini(PICK, scored.size())][1] if random else scored[randi() % scored.size()][1]
	return [pick, _face(pick, team)]


func _face(at: Vector3, team: int) -> float:
	var look =  MatchMaps.center(Match.map_id)
	if Match.teams() and team >= 0 and not Match.infection():
		var other =  MatchMaps.side(Match.map_id, 1 - team)
		var c =  Vector3.ZERO
		for p: Vector3 in other:
			c += p
		look = c / maxf(1.0, other.size())
		var door =  MatchMaps.look(Match.map_id, team)
		if door != Vector3.INF and MatchMaps.side(Match.map_id, team).has(at):
			look = door
	var d =  look - at
	if Vector2(d.x, d.z).length() < 0.5:
		return 0.0
	return atan2( - d.x, - d.z)


func _place(peer: int, at: Vector3, yaw: float) -> void :
	if Match.roster.has(peer) and int(Match.settings.get("kit_mode", 0)) == Match.KIT_RANDOM:
		var rolled =  bots.next_kit(peer)
		Match.roster[peer].rk = rolled if rolled.size() == 2 else Match.roll_kit(_rng)
	_forget(peer)
	if Match.is_bot(peer):
		_dead.erase(peer)
		bots.spawn(peer, at, yaw)
		_dirty = true
		return
	var p =  _player(peer)
	if p == null:
		return
	var floor_at: Vector3 = main.call("match_floor", at)
	if peer == 1 and not Net.dedicated:
		main.call("match_place", floor_at, yaw)
	else:
		p.revive(floor_at, yaw)
		NetPlayers.settle(p)
	_outfit(peer, p)
	_face_serial += 1
	if Match.roster.has(peer):
		Match.roster[peer].face = [_face_serial, yaw]
	_dirty = true


func bench_point(peer: int) -> Vector3:
	var order: Array = Net.peers.keys()
	order.sort()
	var i =  maxi(0, order.find(peer))
	var x =  (float(i % 8) - 3.5) * BENCH_STEP
	var z =  (float(i / 8) - 0.5) * BENCH_STEP * 2.0
	return _bench_at + Vector3(x, Player.FOOT_DROP + 0.05, z)


func _bench(peer: int) -> void :
	if Match.is_bot(peer):
		bots.despawn(peer)
		return
	var p =  _player(peer)
	if p == null:
		return
	_benched[peer] = Engine.get_physics_frames()
	var at =  bench_point(peer)
	if peer == 1 and not Net.dedicated:
		main.call("match_place", at, 0.0)
	else:
		p.revive(at, 0.0)
		NetPlayers.settle(p)


func benched(peer: int) -> bool:
	return Match.state == Match.State.WAITING or not Match.in_play(peer)


func _hold_bench() -> void :
	if Match.state == Match.State.RESULTS:
		return
	for peer in Match.roster:
		if Match.is_bot(peer) or not benched(peer):
			continue
		var p =  _player(peer)
		if p == null or Engine.get_physics_frames() - int(_benched.get(peer, -1000)) < 30:
			continue
		if p.is_dead() or p.global_position.y > _bench_at.y + BENCH_WALL + 2.0 or p.global_position.y < _bench_at.y - 2.0:
			_bench(peer)


func spawn_for(who: Player) -> Vector3:
	if who == null or not Match.in_play(who.peer) or Match.state == Match.State.WAITING\
	or Match.state == Match.State.RESULTS or Match.out(who.peer):
		return bench_point(who.peer if who != null else 1)
	return main.call("match_floor", _respawn_point(who.peer)[0])


func fell(peer: int) -> bool:
	if not Match.one_life() or not Match.roster.has(peer) or not Match.in_play(peer):
		return false
	if Match.state != Match.State.PLAYING and Match.state != Match.State.BETWEEN:
		return false
	if Match.state == Match.State.PLAYING and not Match.out(peer):
		var p =  _body(peer)
		if p != null:
			_score_death(peer, p)
		Match.roster[peer].out = true
		_dirty = true
	_bench(peer)
	return true


func _tick_deaths(dt: float) -> void :
	var wait =  float(Match.settings.respawn)
	var one =  Match.one_life()
	for peer in Match.roster.keys():
		if not Match.in_play(peer) or (one and Match.out(peer)):
			continue
		var p =  _body(peer)
		if p == null:
			if one:
				Match.roster[peer].out = true
				_dirty = true
			elif Match.is_bot(peer):
				var spot =  _respawn_point(peer)
				_place(peer, spot[0], spot[1])
			continue
		if Bodies.dead(p):
			if not _dead.has(peer):
				_dead[peer] = 0.0
				_score_death(peer, p)
				if one:
					Match.roster[peer].out = true
					_dead.erase(peer)
					continue
				if Match.infection() and Match.infected and Match.team_of(peer) == Match.HUMANS:
					Match.roster[peer].team = Match.ZOMBIES
					_turned[peer] = Bodies.feet(p)
					_dirty = true
			_dead[peer] = float(_dead[peer]) + dt
			if Match.is_bot(peer) and not _turned.has(peer):
				bots.prepare(peer, float(_dead[peer]), _rng)
			var need =  Match.ZOMBIE_TURN if _turned.has(peer) else wait
			if FpsRules.infection and FpsRules.balance and not _turned.has(peer) and Match.team_of(peer) == Match.ZOMBIES:
				need = maxf(need, FpsRules.ZOMBIE_RESPAWN)
			if float(_dead[peer]) >= need and not (p is Player and ZombieInfection.turning(p as Player)):
				_dead.erase(peer)
				if _turned.has(peer):
					var spot: Vector3 = _turned[peer]
					_turned.erase(peer)
					_place(peer, spot, _face(spot, Match.ZOMBIES))
				else:
					var pick =  _respawn_point(peer)
					_place(peer, pick[0], pick[1])
		else:
			_dead.erase(peer)
			_settle(peer, p)


func _score_death(peer: int, p: Node3D) -> void :
	_settle(peer, p)
	var rec: Array = _hurt.get(peer, [])
	var by: Dictionary = _dealt.get(peer, {})
	_forget(peer)
	var killer =  0
	var weapon =  ""
	var melee =  false
	var bleeding: DollBleeding = p.get("bleeding")
	var kind: int = bleeding.death_kind if bleeding != null else -1
	var head =  kind == DollBleeding.Death.BRAIN or kind == DollBleeding.Death.DECAP
	var assists: Array = []
	if not rec.is_empty() and Match.now() - float(rec[1]) <= Match.BLAME_TIME:
		killer = int(rec[0])
		weapon = str(rec[2])
		melee = bool(rec[3])
		var finisher =  killer
		var top =  _top_foe(peer, by, finisher)
		if top != 0 and top != finisher:
			var row: Array = by[top]
			killer = top
			weapon = str(row[1])
			melee = false
			head = false
		assists = _assists(peer, by, killer, finisher)
	var victim: Dictionary = Match.roster[peer]
	victim.deaths = int(victim.deaths) + 1
	var flags =  0
	if killer == peer:
		victim.score = int(victim.score) + Match.SELF_POINTS
		flags |= Match.F_SELF
	elif killer != 0 and Match.roster.has(killer):
		var k: Dictionary = Match.roster[killer]
		if Match.allies(killer, peer):
			k.score = int(k.score) + Match.TEAM_POINTS
			flags |= Match.F_TEAM
		else:
			k.kills = int(k.kills) + 1
			var pts =  Match.KILL_POINTS
			if head:
				pts += Match.HEAD_POINTS
			if melee:
				pts += Match.MELEE_POINTS
			k.score = int(k.score) + pts
			if Match.infection() and Match.infected and Match.team_of(peer) == Match.HUMANS and Match.team_of(killer) == Match.ZOMBIES:
				flags |= Match.F_INFECT
			if Match.kind() == Match.Kind.GUNGAME:
				k.lvl = int(k.get("lvl", 0)) + 1
				flags |= Match.F_LEVEL
				if int(k.lvl) >= Match.GUN_GAME.size():
					if _gun_won == 0:
						_gun_won = killer
				else:
					_level_up.call_deferred(killer)
	else:
		killer = 0
	if killer == peer and Match.kind() == Match.Kind.GUNGAME:
		victim.lvl = maxi(0, int(victim.get("lvl", 0)) - 1)
	if head:
		flags |= Match.F_HEAD
	if melee:
		flags |= Match.F_MELEE
	for id: int in assists:
		var a: Dictionary = Match.roster[id]
		a.assists = int(a.get("assists", 0)) + 1
		a.score = int(a.score) + Match.ASSIST_POINTS
	_feed_serial += 1
	Match.feed.append([_feed_serial, killer, peer, weapon, flags, assists])
	while Match.feed.size() > Match.FEED_MAX:
		Match.feed.pop_front()
	_dirty = true


func _foe(id: int, victim: int) -> bool:
	return id != 0 and id != victim and Match.roster.has(id) and not Match.allies(id, victim)


func _top_foe(victim: int, by: Dictionary, finisher: int) -> int:
	var best =  0
	var most =  0.0
	if _foe(finisher, victim) and by.has(finisher):
		best = finisher
		most = float((by[finisher] as Array)[0])
	for id: Variant in by:
		var dmg =  float((by[id] as Array)[0])
		if _foe(int(id), victim) and dmg > most + 1e-06:
			best = int(id)
			most = dmg
	return best


func _assists(victim: int, by: Dictionary, killer: int, finisher: int) -> Array:
	var rows: Array = []
	for id: Variant in by:
		var who =  int(id)
		var dmg =  float((by[id] as Array)[0])
		if who == killer or not _foe(who, victim):
			continue
		if dmg >= Match.ASSIST_MIN or who == finisher:
			rows.append([who, dmg])
	rows.sort_custom( func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	return rows.map( func(r: Array) -> int: return int(r[0]))


func _check_end() -> void :
	if Match.one_life():
		_check_round()
		return
	if Match.infection():
		_check_infection()
		return
	if _gun_won != 0 and Match.roster.has(_gun_won):
		_finish(_gun_won)
		return
	if Match.teams():
		var a =  Match.members(0).size()
		var b =  Match.members(1).size()
		if a == 0 or b == 0:
			_finish(Match.DRAW if a == b else (0 if b == 0 else 1))
			return
	elif Match.players_in().size() < 2:
		var left =  Match.players_in()
		_finish(int(left[0]) if left.size() == 1 else Match.DRAW)
		return
	var t =  Match.target()
	if t > 0:
		if Match.teams():
			for team in 2:
				if Match.team_total(team) >= t:
					_finish(-2)
					return
		else:
			for peer in Match.players_in():
				if Match.metric(peer) >= t:
					_finish(-2)
					return
	if Match.ends_at > 0.0 and Match.left() <= 0.0:
		_finish(-2)


func _check_infection() -> void :
	if Match.players_in().size() < 2:
		var only =  Match.players_in()
		_finish(Match.team_of(int(only[0])) if only.size() == 1 else Match.DRAW)
		return
	if Match.infected:
		var alive =  0
		for id in Match.members(Match.HUMANS):
			var b =  _body(id)
			if b != null and not Bodies.dead(b):
				alive += 1
		if Match.members(Match.HUMANS).is_empty() or (alive == 0 and _turned.is_empty()):
			_finish(Match.ZOMBIES)
			return
	if Match.ends_at > 0.0 and Match.left() <= 0.0:
		_finish(Match.HUMANS if Match.infected else Match.DRAW)


func _check_round() -> void :
	if Match.teams():
		if Match.members(0).is_empty() or Match.members(1).is_empty():
			var a =  Match.members(0).size()
			var b =  Match.members(1).size()
			_finish(Match.DRAW if a == b else (0 if b == 0 else 1))
			return
		var a =  Match.alive(0).size()
		var b =  Match.alive(1).size()
		if a == 0 or b == 0:
			_end_round(Match.DRAW if a == b else (0 if b == 0 else 1))
		elif Match.ends_at > 0.0 and Match.left() <= 0.0:
			_end_round(Match.DRAW if a == b else (0 if a > b else 1))
		return
	if Match.players_in().size() < 2:
		var only =  Match.players_in()
		_finish(int(only[0]) if only.size() == 1 else Match.DRAW)
		return
	var left =  Match.alive(0)
	if left.size() <= 1:
		_end_round(int(left[0]) if left.size() == 1 else Match.DRAW)
	elif Match.ends_at > 0.0 and Match.left() <= 0.0:
		_end_round(Match.DRAW)


func _end_round(w: int) -> void :
	Match.round_winner = w
	if w != Match.DRAW:
		if Match.teams():
			Match.wins[w] = int(Match.wins[w]) + 1
		elif Match.roster.has(w):
			Match.roster[w].wins = int(Match.roster[w].get("wins", 0)) + 1
	_enter(Match.State.BETWEEN)


func _match_won() -> bool:
	var t =  Match.target()
	if t <= 0:
		return false
	if Match.teams():
		return Match.team_total(0) >= t or Match.team_total(1) >= t
	for peer in Match.players_in():
		if Match.metric(peer) >= t:
			return true
	return false


func _finish(forced: int) -> void :
	Match.winner = forced if forced != -2 else _winner()
	_enter(Match.State.RESULTS)


func _winner() -> int:
	if Match.teams():
		var a =  Match.team_total(0)
		var b =  Match.team_total(1)
		if a == b:
			return Match.DRAW
		return 0 if a > b else 1
	var r =  Match.ranking()
	if r.is_empty():
		return Match.DRAW
	if r.size() > 1 and Match.metric(r[0]) == Match.metric(r[1]):
		return Match.DRAW
	return int(r[0])
