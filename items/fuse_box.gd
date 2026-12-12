extends StaticBody3D
## Fuse box stub (C2): needs the panel key and a fuse, then turns the power on. I2 adds feedback.


func get_prompt() -> StringName:
	return &"" if Game.power_on else &"prompt_use"


func interact(_player: Node) -> void:
	if Game.power_on:
		return
	if not (Game.has_item(&"panel_key") and Game.has_item(&"fuse")):
		print("fuse_box: need panel_key and fuse")
		return
	Game.remove_item(&"fuse")
	Game.power_on = true
