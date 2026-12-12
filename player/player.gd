extends CharacterBody3D
## First-person player. Public API is the AGENTS.md §6 contract.
## P1: walk/sprint/crouch with stamina. P2: footsteps. P3: flashlight battery. Still stubs: interactor (P4), death (P5).

## One per step, on the head-bob dip. surface comes from the floor's "surface" meta, else &"concrete".
signal footstep(surface: StringName)

var is_hidden: bool = false
var is_alive: bool = true
## True only while the light really burns (switched on and charged). The monster reads this.
var flashlight_on: bool:
	get:
		return _flashlight != null and _flashlight.is_lit()
	set(value):
		if _flashlight and _flashlight.switched_on != value:
			_flashlight.toggle()
## Prompt key of the interactable under the crosshair (&"" = nothing). Read by the HUD.
var current_prompt: StringName = &""
var stamina: Stamina = Stamina.new()
var is_sprinting: bool = false
var is_crouching: bool = false

var _crouch: float = 0.0  # 0 = standing, 1 = fully crouched
var _bob_phase: float = 0.0  # advances PI per step
var _bob_amount: float = 0.0  # current amplitude, eases to the target
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hide_return: Transform3D

@onready var _camera: Camera3D = $Camera
@onready var _ray: RayCast3D = $Camera/InteractRay
@onready var _flashlight: PlayerFlashlight = $Camera/Flashlight
@onready var _shape: CollisionShape3D = $Shape
@onready var _capsule: CapsuleShape3D = $Shape.shape


func _ready() -> void:
	_ray.target_position = Vector3.FORWARD * Tuning.INTERACT_DISTANCE
	_ray.add_exception(self)
	_camera.fov = Tuning.CAMERA_FOV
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
		_flashlight.toggle()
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
	var wants_crouch: bool = false
	var wants_sprint: bool = false
	if not Game.input_locked:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		wants_crouch = Input.is_action_pressed(&"crouch")
		wants_sprint = Input.is_action_pressed(&"sprint")
	_update_crouch(delta, wants_crouch)
	is_sprinting = stamina.tick(delta, wants_sprint and not is_crouching and input != Vector2.ZERO)
	var speed: float = Tuning.WALK_SPEED
	if is_crouching:
		speed = Tuning.CROUCH_SPEED
	elif is_sprinting:
		speed = Tuning.SPRINT_SPEED
	var wish := basis * Vector3(input.x, 0.0, input.y) * speed
	var flat := Vector2(velocity.x, velocity.z)
	var rate: float = Tuning.AIR_ACCELERATION
	if is_on_floor():
		rate = Tuning.ACCELERATION if input != Vector2.ZERO else Tuning.DECELERATION
	flat = flat.move_toward(Vector2(wish.x, wish.z), rate * delta)
	velocity.x = flat.x
	velocity.z = flat.y
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	move_and_slide()
	_update_camera_feel(delta)


## Head bob tied to distance walked, plus a slight FOV widening while sprinting.
func _update_camera_feel(delta: float) -> void:
	var ground_speed: float = Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	var advanced: float = _bob_phase + ground_speed * delta * PI / Tuning.HEADBOB_STEP_LENGTH
	# The head is lowest at PI/2 + k*PI: that is where the foot lands. Compare before wrapping.
	if ground_speed > 0.3 and floori(_bob_phase / PI + 0.5) != floori(advanced / PI + 0.5):
		_step()
	_bob_phase = fmod(advanced, TAU)
	var target: float = 0.0
	if ground_speed > 0.3:
		target = Tuning.HEADBOB_WALK
		if is_crouching:
			target = Tuning.HEADBOB_CROUCH
		elif is_sprinting:
			target = Tuning.HEADBOB_SPRINT
	_bob_amount = lerpf(_bob_amount, target, minf(1.0, delta * 8.0))
	var eye: float = _capsule.height - Tuning.EYE_BELOW_TOP
	var dip: float = sin(_bob_phase)
	_camera.position = Vector3(dip * _bob_amount * 0.5, eye - dip * dip * _bob_amount, 0.0)
	var fov: float = Tuning.CAMERA_FOV + (Tuning.SPRINT_FOV_BONUS if is_sprinting else 0.0)
	_camera.fov = lerpf(_camera.fov, fov, minf(1.0, delta * 6.0))


## Smoothly changes capsule height; stays down while there is no headroom to stand.
func _update_crouch(delta: float, wants_crouch: bool) -> void:
	is_crouching = wants_crouch or (_crouch > 0.0 and _blocked_above())
	var step: float = delta / Tuning.CROUCH_TRANSITION_TIME
	_crouch = move_toward(_crouch, 1.0 if is_crouching else 0.0, step)
	var height: float = lerpf(Tuning.STAND_HEIGHT, Tuning.CROUCH_HEIGHT, _crouch)
	_capsule.height = height
	_shape.position.y = height * 0.5


func _step() -> void:
	var radius: float = Tuning.NOISE_STEP
	if is_crouching:
		radius = Tuning.NOISE_CROUCH
	elif is_sprinting:
		radius = Tuning.NOISE_SPRINT
	# Emit from the body origin: audio_manager skips noises within 0.12 m of the player.
	get_node("/root/Noise").call("emit", global_position, radius)
	footstep.emit(_floor_surface())


func _floor_surface() -> StringName:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.7:
			var floor_node := hit.get_collider() as Node
			if floor_node and floor_node.has_meta(&"surface"):
				return StringName(floor_node.get_meta(&"surface"))
			break
	return &"concrete"


func _blocked_above() -> bool:
	# Sweep the current capsule up by the missing height. A static overlap query misses
	# thin trimesh slabs when the probe centre ends up inside them.
	var rise: float = Tuning.STAND_HEIGHT - _capsule.height
	return rise > 0.0 and test_move(global_transform, Vector3.UP * rise)


func _target() -> Node:
	var hit := _ray.get_collider() as Node
	if hit and hit.is_in_group(&"interactable"):
		return hit
	return null
