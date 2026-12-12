extends StaticBody3D
## Pickup (I1): shows "take <item>" and moves the item into the inventory.
## The level sets item_id before adding it to the tree. Sound is played by audio/ on Game.item_picked.

const COLORS: Dictionary = {
	&"panel_key": Color(0.85, 0.7, 0.2),
	&"fuse": Color(0.8, 0.25, 0.2),
	&"battery": Color(0.2, 0.6, 0.85),
	&"bottle": Color(0.25, 0.6, 0.3),
}

@export var item_id: StringName = &"battery"


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLORS.get(item_id, Color.GRAY)
	($Mesh as MeshInstance3D).material_override = material


func get_prompt() -> StringName:
	var key := StringName("prompt_take_%s" % item_id)
	return key if Strings.has(key) else &"prompt_take"


func interact(_player: Node) -> void:
	if is_queued_for_deletion():
		return
	Game.add_item(item_id)
	queue_free()
