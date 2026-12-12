extends AnimatableBody3D
## Sliding furniture stays inside the cabinet footprint, clear of the patrol route.
signal slid
var opened := false
var sliding := false
@onready var closed_at := position.z

func get_prompt() -> StringName:
	if sliding:
		return &""
	return &"prompt_close" if opened else &"prompt_open"

func interact(_actor: Node) -> void:
	if sliding:
		return
	sliding = true
	opened = not opened
	var target := closed_at - 0.84 if opened else closed_at
	var slide := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	slide.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_property(self, "position:z", target, Tuning.DOOR_OPEN_TIME)
	slide.tween_callback(func() -> void: sliding = false)
	slid.emit()
	# The sliding panel is audible at the same range as a footstep.
	get_node("/root/Noise").call("emit", global_position, Tuning.NOISE_STEP)
