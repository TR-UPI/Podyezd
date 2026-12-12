extends CharacterBody3D
## Player stub (C2): walk, look, interact, flashlight toggle, hiding and a placeholder death.
## P1-P5 replace the internals; the public API below is the AGENTS.md §6 contract.

var is_hidden: bool = false
var is_alive: bool = true
var flashlight_on: bool = false:
	set(value):
		flashlight_on = value
		if is_node_ready():
			_flashlight.visible = value
## Prompt key of the interactable under the crosshair (&"" = nothing). Read by the HUD.
var current_prompt: StringName = &""

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hide_return: Transform3D

@onready var _camera: Camera3D = $Camera
@onready var _ray: RayCast3D = $Camera/InteractRay
@onready var _flashlight: SpotLight3D = $Camera/Flashlight
@onready var _shape: CollisionShape3D = $Shape


func _ready() -> void:
	_ray.target_position = Vector3.FORWARD * Tuning.INTERACT_DISTANCE
	_ray.add_exception(self)
	_flashlight.visible = flashlight_on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_camera() -> Camera3D:
	return _camera


func hide_in(closet: Node3D) -> void:
	if is_hidden:
		return
	_hide_return = global_transform
	is_hidden = true
	velocity = Vector3.ZERO
	_shape.disabled = true
	global_position = closet.global_position
	reset_physics_interpolation()


func leave_hiding() -> void:
	if not is_hidden:
		return
	is_hidden = false
	global_transform = _hide_return
	_shape.disabled = false
	reset_physics_interpolation()


func play_death(monster: Node3D) -> void:
	if not is_alive:
		return
	is_alive = false
	print("player: caught by ", monster.name)
	var anchor: Node3D = monster.call("get_face_anchor") if monster.has_method("get_face_anchor") else monster
	_camera.look_at(anchor.global_position)
	Game.deaths += 1
	Game.player_died.emit()
	# Placeholder until P5 (scare) and U2 (death screen) exist.
	get_tree().create_timer(2.0).timeout.connect(Game.go_to_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if not is_alive or Game.input_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * Tuning.MOUSE_SENSITIVITY)
		_camera.rotation.x = clampf(_camera.rotation.x - motion.relative.y * Tuning.MOUSE_SENSITIVITY, -1.5, 1.5)
	elif event.is_action_pressed(&"flashlight"):
		flashlight_on = not flashlight_on
	elif event.is_action_pressed(&"interact"):
		if is_hidden:
			leave_hiding()
		else:
			var target := _target()
			if target:
				target.call("interact", self)


func _physics_process(delta: float) -> void:
	current_prompt = &""
	if not is_alive or is_hidden:
		return
	var target := _target()
	if target:
		current_prompt = target.call("get_prompt")
	var input := Vector2.ZERO
	if not Game.input_locked:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var speed: float = Tuning.SPRINT_SPEED if Input.is_action_pressed(&"sprint") else Tuning.WALK_SPEED
	var wish := basis * Vector3(input.x, 0.0, input.y)
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()


func _target() -> Node:
	var hit := _ray.get_collider() as Node
	if hit and hit.is_in_group(&"interactable"):
		return hit
	return null
