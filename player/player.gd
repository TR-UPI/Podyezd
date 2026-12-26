extends CharacterBody3D
## First-person player. Public API is the AGENTS.md §6 contract.
## P1: walk/sprint/crouch with stamina. P2: footsteps. P3: flashlight battery. P4: interaction (Interactor node). P5: death scare (PlayerDeath node).

## One per step, on the head-bob dip. surface comes from the floor's "surface" meta, else &"concrete".
signal footstep(surface: StringName)
## Forwarded from the Interactor for the HUD. &"" = nothing to do.
signal prompt_changed(key: StringName)
## For the HUD: stamina 0..1 whenever it changes.
signal stamina_changed(value: float)
## For the HUD: flashlight charge 0..1 and whether it burns (forwarded from PlayerFlashlight).
signal light_changed(fraction: float, lit: bool)
## The death scare has started (Game.player_died follows after the fade).
signal died
signal revived
signal entering_cover(spot: Node3D, player: CharacterBody3D)
## A bottle left the inventory and is flying (I5). For the HUD's bottle count.
signal bottle_thrown

const BOTTLE: PackedScene = preload("res://items/bottle_thrown.tscn")

var is_hidden: bool = false
var is_alive: bool = true
## True only while the light really burns (switched on and charged). The monster reads this.
var flashlight_on: bool:
	get:
		return _flashlight != null and _flashlight.is_lit()
	set(value):
		if _flashlight and _flashlight.switched_on != value:
			_flashlight.toggle()
## Prompt key under the crosshair (&"" = nothing).
var current_prompt: StringName:
	get:
		return _interactor.current_prompt if _interactor else &""
var stamina: Stamina = Stamina.new()
var is_sprinting: bool = false
var is_crouching: bool = false
var god_mode := false
var noclip := false
var _flight_origin: Transform3D

var _crouch: float = 0.0  # 0 = standing, 1 = fully crouched
var _bob_phase: float = 0.0  # advances PI per step
var _bob_amount: float = 0.0  # current amplitude, eases to the target
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _hide_return: Transform3D
var _hide_spot: Node3D
var _eye_return: Transform3D

@onready var _camera: Camera3D = $Camera
@onready var _interactor: Interactor = $Camera/InteractRay
@onready var _flashlight: PlayerFlashlight = $Camera/Flashlight
@onready var _shape: CollisionShape3D = $Shape
@onready var _capsule: CapsuleShape3D = $Shape.shape


func _ready() -> void:
	_interactor.prompt_changed.connect(prompt_changed.emit)
	_flashlight.changed.connect(light_changed.emit)
	_camera.fov = Tuning.CAMERA_FOV
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func get_camera() -> Camera3D:
	return _camera


func set_flight(enabled: bool, restore := false) -> bool:
	if enabled == noclip:
		return true
	if enabled:
		leave_hiding()
		_flight_origin = global_transform
	elif restore:
		global_transform = _flight_origin
	else:
		# Refuse to solidify in a wall or beyond the playable floor.
		var space := get_world_3d().direct_space_state
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = _capsule
		query.transform = _shape.global_transform.translated(Vector3.UP * 0.015)
		query.collision_mask = collision_mask
		query.exclude = [get_rid()]
		var floor_ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.05, global_position + Vector3.DOWN * 80.0, 1)
		if not space.intersect_shape(query, 1).is_empty() or space.intersect_ray(floor_ray).is_empty():
			return false
	noclip = enabled
	_shape.disabled = enabled
	velocity = Vector3.ZERO
	is_sprinting = false
	_bob_amount = 0.0
	reset_physics_interpolation()
	return true


func _fly(delta: float) -> void:
	if Game.input_locked:
		return
	var stick := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var direction := _camera.global_basis * Vector3(stick.x, 0, stick.y)
	direction.y += float(Input.is_key_pressed(KEY_SPACE)) - Input.get_action_strength(&"crouch")
	var speed := 15.0 if Input.is_action_pressed(&"sprint") else 5.0
	global_position += direction.limit_length() * speed * delta


func hide_in(closet: Node3D) -> void:
	if is_hidden or not is_alive or noclip:
		return
	entering_cover.emit(closet, self)
	_eye_return = _camera.transform
	_hide_return = global_transform
	_hide_spot = closet
	is_hidden = true
	velocity = Vector3.ZERO
	_shape.disabled = true
	# A closet scene puts the player behind its doors, facing out; any other Node3D: its origin.
	if closet.has_method(&"get_hide_transform"):
		global_transform = closet.call(&"get_hide_transform")
		_camera.rotation.x = 0.0
		if closet.has_method("eye_height"):
			_camera.position = Vector3.UP * float(closet.call("eye_height"))
	else:
		global_position = closet.global_position
	if closet.has_method(&"set_occupied"):
		closet.call(&"set_occupied", true)
	reset_physics_interpolation()


func leave_hiding() -> void:
	if not is_hidden:
		return
	is_hidden = false
	if is_instance_valid(_hide_spot) and _hide_spot.has_method(&"set_occupied"):
		_hide_spot.call(&"set_occupied", false)
	_hide_spot = null
	global_transform = _hide_return
	_camera.transform = _eye_return
	_shape.disabled = false
	reset_physics_interpolation()


## Death scare, then Game.player_died. Works with any Node3D; get_face_anchor() is optional.
func play_death(monster: Node3D) -> void:
	if not is_alive or god_mode:
		return
	is_alive = false
	Game.input_locked = true
	velocity = Vector3.ZERO
	Game.lives = maxi(0, Game.lives - 1)
	died.emit()
	Game.deaths += 1
	var death := PlayerDeath.new()
	add_child(death)
	death.finished.connect(_on_death_finished.bind(death))
	death.start(_camera, monster)


func _on_death_finished(death: PlayerDeath) -> void:
	if Game.lives == 0:
		Game.player_died.emit()
		return
	leave_hiding()
	set_flight(false, true)
	var entry := get_tree().get_first_node_in_group(&"interior_entry") as Node3D
	global_transform = entry.global_transform
	_camera.transform = Transform3D(Basis.IDENTITY, Vector3.UP * (Tuning.STAND_HEIGHT - Tuning.EYE_BELOW_TOP))
	_camera.fov = Tuning.CAMERA_FOV
	_crouch = 0.0
	_bob_amount = 0.0
	_update_crouch(0.0, false)
	is_sprinting = false
	stamina = Stamina.new()
	stamina_changed.emit(stamina.value)
	is_alive = true
	Game.input_locked = false
	reset_physics_interpolation()
	revived.emit()
	death.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if not Game.input_locked:  # a UI (keypad, pause) owns the cursor
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if not is_alive or Game.input_locked:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		# screen_relative: inside the scaled 320x240 SubViewport, relative is divided by the scale.
		var turn: Vector2 = motion.screen_relative * Settings.mouse_sensitivity()
		rotate_y(-turn.x)
		_camera.rotation.x = clampf(_camera.rotation.x - turn.y, -1.5, 1.5)
	elif event.is_action_pressed(&"flashlight"):
		_flashlight.toggle()
	elif event.is_action_pressed(&"throw"):
		throw_bottle()


## Throws one bottle from the inventory where the camera looks. False if there is none to throw.
func throw_bottle() -> bool:
	if not is_alive or is_hidden or not Game.has_item(&"bottle"):
		return false
	Game.remove_item(&"bottle")
	var bottle := BOTTLE.instantiate() as RigidBody3D
	var forward: Vector3 = -_camera.global_basis.z
	get_parent().add_child(bottle)
	bottle.global_position = _camera.global_position + forward * Tuning.BOTTLE_SPAWN_AHEAD
	bottle.call(&"launch", forward, velocity)
	bottle_thrown.emit()
	return true


func _physics_process(delta: float) -> void:
	if not is_alive:
		return
	if noclip:
		_fly(delta)
		return
	if is_hidden:
		var hidden_before: float = stamina.value
		is_sprinting = false
		stamina.tick(delta, false, Tuning.STAMINA_HIDDEN_RECOVER_FACTOR)
		if stamina.value != hidden_before:
			stamina_changed.emit(stamina.value)
		return
	var input := Vector2.ZERO
	var wants_crouch: bool = false
	var wants_sprint: bool = false
	if not Game.input_locked:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		wants_crouch = Input.is_action_pressed(&"crouch")
		wants_sprint = Input.is_action_pressed(&"sprint")
	_update_crouch(delta, wants_crouch)
	var stamina_before: float = stamina.value
	is_sprinting = stamina.tick(delta, wants_sprint and not is_crouching and input != Vector2.ZERO)
	if stamina.value != stamina_before:
		stamina_changed.emit(stamina.value)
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
	elif is_sprinting or Vector2(velocity.x, velocity.z).length() > Tuning.WALK_SPEED + 0.4:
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
