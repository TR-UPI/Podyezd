class_name Objectives
extends RefCounted
## Pure objective-chain logic (AGENTS.md §1). No nodes, so it ports to any engine.


## Returns the string key of the first unfinished objective.
static func current(inventory: Array[StringName], power_on: bool) -> StringName:
	if not power_on:
		if not inventory.has(&"panel_key"):
			return &"obj_find_key"
		if not inventory.has(&"fuse"):
			return &"obj_find_fuse"
		return &"obj_power_on"
	return &"obj_find_code"
