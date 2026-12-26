extends StaticBody3D
var pull: Tween
## Keep the baked bed footprint, but let the interaction ray hit the mattress.

func get_prompt() -> StringName:
	return &"prompt_bed"

func interact(player: Node) -> void:
	player.call("hide_in", self)

func get_hide_transform() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-0.28, 0, 0))

func eye_height() -> float:
	return 0.145

func inspection_point() -> Vector3:
	return to_global(Vector3(-1.1, 0, 0))

func inspect() -> void:
	# Pull the viewpoint out from under the rail before the scare.
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var camera := player.call("get_camera") as Camera3D
	pull = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pull.tween_property(camera, "global_position", to_global(Vector3(-0.65, 0.18, 0)), 0.46)
	pull.tween_property(camera, "position:y", 0.85, 0.25)

func set_occupied(occupied: bool) -> void:
	if not occupied and pull:
		pull.kill()
		pull = null
