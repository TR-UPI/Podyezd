extends StaticBody3D

signal entered

@export var yard_root: Node3D
var _used := false


func get_prompt() -> StringName:
	return &"" if _used else &"prompt_enter"


func interact(player: Node) -> void:
	if _used or not player is CharacterBody3D:
		return
	var entry := get_tree().get_first_node_in_group(&"interior_entry") as Marker3D
	if not entry or not yard_root:
		push_error("Yard entrance requires a yard and an interior_entry marker.")
		return
	_used = true
	var body := player as CharacterBody3D
	var black := yard_root.get_node("Transition/Black") as ColorRect
	black.color = Color.BLACK
	body.global_transform = entry.global_transform
	body.velocity = Vector3.ZERO
	body.reset_physics_interpolation()
	yard_root.hide()
	entered.emit()
	# Bind to the level so the fade outlives the disabled yard.
	var fade := yard_root.get_parent().create_tween()
	fade.tween_interval(0.12)
	fade.tween_property(black, "color:a", 0.0, 0.18)
	yard_root.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
