extends CharacterBody3D
## Walkthrough fallback. The real player scene takes precedence when supplied.

var is_alive := true
var is_hidden := false
var flashlight_on := false
var torch := SpotLight3D.new()
var eye := Camera3D.new()
var aim := RayCast3D.new()
var hint := Label.new()


func build_preview(hud: CanvasLayer) -> void:
	add_to_group("player")
	torch.spot_range = 12.0
	torch.spot_angle = 25.0
	torch.light_energy = 4.0
	torch.shadow_enabled = true
	torch.visible = false
	eye.add_child(torch)
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(40.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	eye.position.y = 1.62
	eye.fov = 67.0
	add_child(eye)
	aim.target_position = Vector3.FORWARD * 2.0
	aim.collision_mask = 9
	eye.add_child(aim)
	hud.add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override("outline_size", 4)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * 0.002)
		eye.rotation.x = clampf(eye.rotation.x - event.relative.y * 0.002, -1.45, 1.45)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_F:
				flashlight_on = not flashlight_on
				torch.visible = flashlight_on
			KEY_R:
				get_tree().reload_current_scene()
			KEY_E:
				var target := _target()
				if target:
					target.call("interact", self)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _target() -> Node:
	var hit := aim.get_collider() as Node
	if hit and hit.is_in_group(&"interactable") and hit.call("get_prompt") == &"prompt_enter":
		return hit
	return null


func get_camera() -> Camera3D:
	return eye

func play_death(monster: Node3D) -> void:
	is_alive = false
	eye.look_at((monster.call("get_face_anchor") as Node3D).global_position)
	hint.text = "[R]"
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	var side := int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A))
	var depth := int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	var wish := basis * Vector3(side, 0, depth).normalized()
	var speed := 5.5 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.0
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	velocity.y = -0.1 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	hint.text = "·"
	if _target():
		var strings := get_node_or_null("/root/Strings")
		hint.text = "[E]  " + str(strings.call("t", &"prompt_enter")) if strings else "[E]"
