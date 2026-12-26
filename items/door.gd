extends StaticBody3D
## Flat/exit door (C2, I4). The parent marker is the centre of the opening at floor level;
## the panel sits 0.17 m behind it (local -Z). The root itself is the hinge, so opening rotates it.
## The hinge lies in the panel, just inside the opening: an open panel never cuts into the wall.
## The exit door stays locked until open() is called (intercom, later task).

const EXIT_WIDTH: float = 1.3
const HEIGHT: float = 2.1
const THICKNESS: float = 0.06
const DEPTH: float = -0.17
const HINGE_INSET: float = 0.035

@export var is_exit: bool = false
@export var width: float = 1.0

var is_open: bool = false
var _tween: Tween


func _ready() -> void:
	if is_exit:
		width = EXIT_WIDTH
	position += Vector3(HINGE_INSET - width * 0.5, 0.0, DEPTH)
	var panel := Vector3(width, HEIGHT, THICKNESS)
	var centre := Vector3(width * 0.5 - HINGE_INSET, HEIGHT * 0.5, 0.0)
	var mesh := BoxMesh.new()
	mesh.size = panel
	$Mesh.mesh = mesh
	$Mesh.position = centre
	var shape := BoxShape3D.new()
	shape.size = panel
	$Shape.shape = shape
	$Shape.position = centre


func get_prompt() -> StringName:
	if is_exit and not is_open:
		return &"prompt_locked"
	return &"prompt_close" if is_open else &"prompt_open"


func is_closing() -> bool:
	return not is_open and _tween != null and _tween.is_running()


func interact(player: Node) -> void:
	if is_exit and not is_open:
		return
	if is_open:
		_swing(0.0)
	else:
		_open_away_from(player as Node3D)


## Opens the door away from the player (or outward for the exit). Safe to call twice.
func open() -> void:
	if not is_open:
		_open_away_from(null)


func _open_away_from(player: Node3D) -> void:
	var side: float = 1.0
	if player:
		side = signf(to_local(player.global_position).z)  # +angle swings the panel to local -Z
	_swing(deg_to_rad(Tuning.DOOR_OPEN_ANGLE_DEG) * (side if side != 0.0 else 1.0))


func _swing(angle: float) -> void:
	is_open = angle != 0.0
	# The "Noise" autoload is shadowed by the engine class Noise, so reach it by path.
	get_node("/root/Noise").call("emit", global_position, Tuning.NOISE_DOOR)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation:y", angle, Tuning.DOOR_OPEN_TIME)
