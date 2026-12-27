class_name Sandbox
extends Node3D

const GROUP =  &"sandbox_world"

enum Tool{WIND}
enum Op{WIND}

const TOOL_NAMES =  ["强风"]
const TOOL_ICONS =  ["wind"]
const SUBS =  [Tool.WIND]
const SLOTS =  4
const EMPTY_NAME =  "空"

static var current: Sandbox


static func of(n: Node) -> Sandbox:
	if current != null and is_instance_valid(current) and current.is_inside_tree():
		return current
	var tree =  n.get_tree()
	var s =  tree.get_first_node_in_group(GROUP) as Sandbox
	if s == null:
		s = Sandbox.new()
		s.name = "Sandbox"
		(tree.current_scene if tree.current_scene != null else tree.root).add_child(s)
	return s


static func slot_name(i: int) -> String:
	return str(TOOL_NAMES[SUBS[i]]) if i >= 0 and i < SUBS.size() else EMPTY_NAME


func _ready() -> void :
	add_to_group(GROUP)
	current = self


func _exit_tree() -> void :
	if current == self:
		current = null
	if Net.events != null and Net.events.peer_ready.is_connected(_on_peer_ready):
		Net.events.peer_ready.disconnect(_on_peer_ready)




func wind_changed(p: Player, mode: int) -> void :
	if Net.is_host():
		Net.send_all(_wind_msg(p, mode), true)


func _wind_msg(p: Player, mode: int) -> PackedByteArray:
	var ent =  Net.entity_of(p) if is_instance_valid(p) else 0
	if ent == 0:
		return PackedByteArray()
	var w =  NetWriter.new(Net.Msg.SANDBOX)
	w.u8(Op.WIND)
	w.u16(ent)
	w.u8(mode)
	return w.bytes()


func _on_peer_ready(peer: int) -> void :
	if Net.active():
		return
	for n in get_tree().get_nodes_in_group(ToolSandbox.GROUP):
		var ts =  n as ToolSandbox
		if ts.wind != 0:
			Net.join_push(peer, _wind_msg.bind(ts.player, ts.wind))


func _player_of(ent: int) -> Player:
	var p =  NetCombat.holder(ent)
	if p != null:
		return p
	var mine =  local_player()
	if mine != null and Net.entity_of(mine) == ent:
		return mine
	return null


func local_player() -> Player:
	var main =  get_parent()
	var p: Variant = main.get("player") if main != null else null
	return p as Player if p is Player and is_instance_valid(p) else null


func _on_net(_from: int, r: NetReader) -> void :
	if Net.active():
		return
	match r.u8():
		Op.WIND:
			var pl =  _player_of(r.u16())
			var mode =  r.u8()
			if r.ok and pl != null and pl.sandbox != null and pl.role != Player.Role.LOCAL:
				pl.sandbox.wind = clampi(mode, 0, 2)
