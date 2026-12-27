class_name NetEvents
extends RefCounted

signal changed
signal peers_changed
signal welcomed
signal map_needed
signal mods_needed
signal ended(reason: String)
signal peer_ready(id: int)
signal peer_left(id: int)
signal rules_changed
