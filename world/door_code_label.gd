extends Label3D

func _ready() -> void:
	var game := get_node_or_null("/root/Game")
	text = str(game.get("door_code")) if game else "---"
