extends StaticBody3D
## Fuse box (I2): locked -> opened with the panel key -> fuse inserted -> power on.
## The floor 1 lamp reacts to Game.power_changed (world/, teammate side).

enum State { LOCKED, OPEN, POWERED }

const DOOR_OPEN_ANGLE: float = deg_to_rad(-105.0)  # negative swings away from the wall
const DOOR_TIME: float = 0.4

var state: State = State.LOCKED

@onready var _hinge: Node3D = $Hinge
@onready var _fuse: Node3D = $Fuse
@onready var _lamp: MeshInstance3D = $Lamp
@onready var _click: AudioStreamPlayer3D = $Click


func _ready() -> void:
	_fuse.visible = false
	if Game.power_on:
		state = State.POWERED
		_hinge.rotation.y = DOOR_OPEN_ANGLE
		_fuse.visible = true
	_update_lamp()


func get_prompt() -> StringName:
	match state:
		State.LOCKED:
			return &"prompt_fuse_box_open" if Game.has_item(&"panel_key") else &"prompt_locked"
		State.OPEN:
			return &"prompt_insert_fuse" if Game.has_item(&"fuse") else &"prompt_need_fuse"
	return &""


func interact(_player: Node) -> void:
	match state:
		State.LOCKED:
			if Game.has_item(&"panel_key"):
				state = State.OPEN
				create_tween().tween_property(_hinge, "rotation:y", DOOR_OPEN_ANGLE, DOOR_TIME)
			_click.play()
		State.OPEN:
			if Game.has_item(&"fuse"):
				state = State.POWERED
				_fuse.visible = true
				# Power first: removing the fuse while still unpowered would flash "find a fuse" in the HUD.
				Game.power_on = true
				Game.remove_item(&"fuse")
				_update_lamp()
			_click.play()


func _update_lamp() -> void:
	var material := StandardMaterial3D.new()
	var on := state == State.POWERED
	material.albedo_color = Color(0.2, 0.9, 0.3) if on else Color(0.25, 0.05, 0.05)
	material.emission_enabled = on
	material.emission = Color(0.2, 0.9, 0.3)
	material.emission_energy_multiplier = 2.0
	_lamp.material_override = material
