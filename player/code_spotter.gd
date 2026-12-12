class_name CodeSpotter
extends Node
## Marks the door code as read (objective "Remember the code" -> "Get out", AGENTS.md §1)
## once the player looks at it up close. The code on the wall belongs to world/; it is found as
## the Label3D that shows Game.door_code, so the world side needs no extra hook.

const CHECK_INTERVAL: float = 0.2

var _label: Label3D
var _wait: float = 0.0

@onready var _player: Node3D = owner as Node3D


func _ready() -> void:
	set_physics_process(false)
	_find_label.call_deferred()  # the level may still be finishing its own _ready


func _physics_process(delta: float) -> void:
	if Game.code_seen or not is_instance_valid(_label):
		set_physics_process(false)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_INTERVAL
	if not _player.get("is_alive") or _player.get("is_hidden"):
		return
	var camera := _player.call("get_camera") as Camera3D
	if camera and can_read(camera.global_transform, _label) and _clear_view(camera.global_position):
		Game.mark_code_seen()


## Close enough, near the view centre, and in front of the text (billboards read from anywhere).
static func can_read(eye: Transform3D, label: Label3D) -> bool:
	var to_label: Vector3 = label.global_position - eye.origin
	if to_label.length() > Tuning.CODE_READ_DISTANCE or to_label.is_zero_approx():
		return false
	if -eye.basis.z.dot(to_label.normalized()) < cos(deg_to_rad(Tuning.CODE_READ_ANGLE_DEG)):
		return false
	return label.billboard != BaseMaterial3D.BILLBOARD_DISABLED or label.global_basis.z.dot(-to_label) > 0.0


func _clear_view(from: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, _label.global_position, 1)  # layer 1 = world
	return _player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _find_label() -> void:
	if Game.door_code.is_empty():
		return
	for node: Node in get_tree().root.find_children("*", "Label3D", true, false):
		if (node as Label3D).text == Game.door_code:
			_label = node
			set_physics_process(true)
			return
