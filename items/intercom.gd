extends StaticBody3D
## Intercom stub (C2). Works only with power; U-task keypad opens from interact().


func get_prompt() -> StringName:
	return &"prompt_use" if Game.power_on else &""


func interact(_player: Node) -> void:
	if not Game.power_on:
		return
	print("intercom: keypad not implemented yet (code %s)" % Game.door_code)
