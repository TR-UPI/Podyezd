extends StaticBody3D
## Closet stub (C2). The player hides inside; pressing interact again leaves (handled by the player).


func get_prompt() -> StringName:
	return &"prompt_hide"


func interact(player: Node) -> void:
	player.call("hide_in", self)
