class_name NetDolls
extends Node

const KIND_DOLL =  2

var main: Node3D
var holder: Node3D


func setup(game: Node3D, dolls: Node3D) -> void :
	main = game
	holder = dolls


func _ready() -> void :
	Net.factories[KIND_DOLL] = _make
	if Net.is_host():
		Net.on(Net.Msg.DOLL_REQ, _on_request)


func register(doll: TrainingDummy, fx_at =  Vector3.INF) -> int:
	if not Net.is_host() or doll == null:
		return 0
	return Net.spawn(NetDoll.new(doll), KIND_DOLL, spawn_bytes(doll, fx_at))


static func rearmed(npc: Npc) -> void :
	if not Net.is_host() or npc == null or npc.profile == null:
		return
	var ent =  Net.entity_of(npc)
	var e: NetEntity = Net.entities.get(ent)
	if e == null:
		return
	e.spawn_data = spawn_bytes(npc)
	var slots =  []
	for i in npc.profile.loadout.size():
		slots.append([i + 1, npc.profile.loadout[i]])
	var w =  NetWriter.new(Net.Msg.ARM)
	w.u16(ent)
	w.text(Net.loadout_text(slots))
	Net.send_all(w.bytes(), true)


static func moved(npc: Npc) -> void :
	if not Net.is_host() or npc == null:
		return
	var e: NetEntity = Net.entities.get(Net.entity_of(npc))
	if e != null:
		e.spawn_data = spawn_bytes(npc)


static func spawn_bytes(doll: TrainingDummy, fx_at =  Vector3.INF) -> PackedByteArray:
	var w =  NetWriter.new()
	var av =  doll.avatar.global_transform
	w.pos(av.origin)
	w.angle(av.basis.get_euler().y)
	w.u8(0 if fx_at == Vector3.INF else 1)
	if fx_at != Vector3.INF:
		w.pos(fx_at)
	w.u8(1 if doll is Npc else 0)
	w.blob(Appearance.to_bytes(doll.avatar.appearance) if doll is Npc else PackedByteArray())
	if doll is Npc:
		var p =  (doll as Npc).profile
		w.text(p.preset if p != null else NpcProfile.DEFAULT)
		w.text(",".join(p.loadout) if p != null else "")
		w.u8(p.faction if p != null else NpcProfile.Faction.CIVIL)
	var flags =  0
	if doll.bleeding != null and doll.bleeding.immortal:
		flags |= 1
	if doll is Npc and (doll as Npc).profile != null and (doll as Npc).profile.hostile:
		flags |= 2
	w.u8(flags)
	return w.bytes()


func request() -> void :
	Net.send_server(NetWriter.new(Net.Msg.DOLL_REQ).bytes(), true)


func _on_request(from: int, _r: NetReader) -> void :
	var p: Player = NetPlayers.current.player_of(from) if is_instance_valid(NetPlayers.current) else null
	if p == null or p.is_down() or not RoomRules.allowed(from, "doll") or RoomRules.place_wait(from) > 0.0:
		return
	var doll: TrainingDummy = main.call("spawn_doll_for", p)
	if doll != null:
		RoomRules.take_place(from)
	register(doll)


func _make(_id: int, data: PackedByteArray) -> NetEntity:
	var r =  NetReader.new(data)
	var at =  r.pos()
	var yaw =  r.angle()
	var fx =  r.u8() == 1
	var fx_at =  r.pos() if fx else Vector3.ZERO
	var npc =  r.u8() == 1
	var look =  r.blob()
	var preset =  r.text() if npc else ""
	var kit =  r.text() if npc else ""
	var faction =  r.u8() if npc else 0
	var flags =  r.u8()
	var doll: TrainingDummy = Npc.new() if npc else TrainingDummy.new()
	doll.name = "Npc" if npc else "Doll"
	if npc:
		doll.look = Appearance.from_bytes(look)
		var ids: Array = Array(kit.split(",", false)) if kit != "" else []
		var p =  NpcProfile.with_loadout(preset if NpcProfile.valid(preset) else NpcProfile.DEFAULT, ids)
		if r.ok:
			p.faction = faction as NpcProfile.Faction
			p.hostile = flags & 2 != 0
		(doll as Npc).profile = p
	holder.add_child(doll, true)
	if r.ok and doll.bleeding != null:
		doll.bleeding.immortal = flags & 1 != 0
	doll.global_transform = Transform3D(Basis(Vector3.UP, yaw), at) * doll.avatar.transform.affine_inverse()
	var e =  NetDoll.new(doll)
	e.make_replica()
	if fx and not Net.catching_up():
		ToolFX.of(main).materialize(doll, fx_at)
	return e
