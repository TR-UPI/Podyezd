class_name Interactor
extends RayCast3D
## Interaction ray on the player camera (AGENTS.md §6 "Взаимодействие").
## Finds the `interactable` under the crosshair, reports its prompt, and calls interact() on E.
## Mask = world + interactable, so walls block interaction.

## Emitted when the prompt under the crosshair changes. &"" = nothing to do.
signal prompt_changed(key: StringName)

var current_prompt: StringName = &""

@onready var _player: Node3D = owner as Node3D


func _ready() -> void:
	target_position = Vector3.FORWARD * Tuning.INTERACT_DISTANCE
	add_exception(_player as CollisionObject3D)


func _physics_process(_delta: float) -> void:
	var key: StringName = &""
	if _can_act():
		if _player.get("is_hidden"):
			key = &"prompt_leave"
		else:
			var target := _target()
			if target:
				key = target.call("get_prompt")
	if key != current_prompt:
		current_prompt = key
		prompt_changed.emit(key)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_Q and event.pressed and not event.echo:
		var tv := _target()
		if _can_act() and not _player.get("is_hidden") and tv and tv.has_method("power_off"):
			tv.call("power_off")
			get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed(&"interact") or not _can_act():
		return
	if _player.get("is_hidden"):
		_player.call("leave_hiding")
	else:
		var target := _target()
		if target and target.call("get_prompt") != &"":
			target.call("interact", _player)
	get_viewport().set_input_as_handled()


func _can_act() -> bool:
	return _player.get("is_alive") and not _player.get("noclip") and not Game.input_locked


func _target() -> Node:
	var hit := get_collider() as Node
	if hit and hit.is_in_group(&"interactable"):
		return hit
	return null
