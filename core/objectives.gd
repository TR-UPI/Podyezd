class_name Objectives
extends RefCounted
## Pure objective-chain logic (AGENTS.md §1). No nodes, so it ports to any engine.


## Returns the string key of the first unfinished objective.
## code_seen: the player has read the door code on the 5th floor (steps 1, 2 and 4 go in any order).
static func current(inventory: Array[StringName], power_on: bool, code_seen: bool = false) -> StringName:
	if not power_on:
		if not inventory.has(&"panel_key"):
			return &"obj_find_key"
		if not inventory.has(&"fuse"):
			return &"obj_find_fuse"
		return &"obj_power_on"
	return &"obj_escape" if code_seen else &"obj_find_code"
