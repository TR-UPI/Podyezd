extends SceneTree
## godot --headless --fixed-fps 60 --script res://world/test_yard.gd

const PROP_COUNTS := {
	"Седан": 3, "Скамья": 6, "Тополь": 8, "Фонарь": 4, "Контейнеры": 1,
	"Секции ограды": 1, "Горка": 1, "Карусель": 1, "Качели": 1,
	"Песочница": 1, "Ракета": 1,
}
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _run() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var viewport := main.get_node("World/SubViewport") as SubViewport
	var body := viewport.get_node("Player") as CharacterBody3D
	var level := viewport.get_node("Level")
	var yard := level.get_node("Yard") as Node3D
	var model := yard.get_node("Model")
	var lights := model.find_children("*", "Light3D", true, false)
	var bodies := model.find_children("*", "StaticBody3D", true, false)
	print("Imported lights: ", lights.size(), ", prop colliders: ", bodies.size())
	var counts: Dictionary = {}
	for collider: StaticBody3D in bodies:
		var name := String(collider.get_parent().name)
		check(collider.collision_layer == 1 and collider.get_child_count() == 1, name)
		check((collider.get_child(0) as CollisionShape3D).shape is ConcavePolygonShape3D, name)
		for prefix: String in PROP_COUNTS:
			if name.begins_with(prefix):
				counts[prefix] = counts.get(prefix, 0) + 1
	check(counts == PROP_COUNTS and bodies.size() == 28, str(counts))
	check(lights.size() == 12, "Missing yard lights")
	for node: Light3D in lights:
		check(node.light_energy <= 2.0, "Overexposed " + str(node.name))
		check(node.shadow_enabled == String(node.name).begins_with("Плафон 17"), str(node.name))
	var seen: Dictionary = {}
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in instance.mesh.get_surface_count():
			var mat := instance.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null:
				continue
			check(mat.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS, "Filter")
			seen[mat.resource_name] = mat.emission_energy_multiplier
	for key_name: String in ["warm", "tv", "bulb"]:
		check(is_equal_approx(seen.get(key_name, 0.0), 2.0 if key_name == "bulb" else 0.6), key_name)
	check(model.find_children("Уличный фасад*", "", true, false).is_empty(), "Hidden facade")
	check(get_nodes_in_group("navmesh_source") == [level.get_node("NavigationRegion3D/Interior")], "Navmesh")
	check(body.global_transform == yard.get_node("PlayerSpawn").global_transform, "Wrong spawn")
	check(viewport.size == Vector2i(320, 240), str(viewport.size))
	var door := yard.get_node("Entrance")
	await physics_frame
	await physics_frame
	var preview := body.has_method("build_preview")
	if preview:
		key(KEY_W, true)
	else:
		body.set_physics_process(false)
	for i in 630:
		if not preview:
			body.velocity = Vector3(0, -1.0, -3.0)
			body.move_and_slide()
		await physics_frame
		if body.position.z < 84.96:
			break
	if preview:
		key(KEY_W, false)
	await physics_frame
	print("At porch: ", body.position)
	check(absf(body.position.y - 0.45) < 0.02 and body.position.z < 85.0, "Cannot reach porch")
	var eye := body.position + Vector3.UP * 1.62
	var hit := body.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(eye, eye + Vector3.FORWARD * 2, 9))
	check(hit.get("collider") == door and door.get_prompt() == &"prompt_enter", "No prompt")
	if preview:
		check(body.get("hint").text.contains("[E]"), "Missing HUD")
		key(KEY_E, true)
		key(KEY_E, false)
	else:
		door.interact(body)
	check(body.velocity == Vector3.ZERO, "Velocity not cleared")
	check(body.global_transform == get_first_node_in_group("interior_entry").global_transform, "Entry")
	check(not yard.visible and door.get_prompt() == &"", "Yard still active")
	for i in 35:
		await physics_frame
	check(yard.process_mode == Node.PROCESS_MODE_DISABLED, "Yard processing")
	check(yard.get_node("Transition/Black").color.a < 0.01, "Blackout stuck")
	check(not lights[0].is_visible_in_tree(), "Exterior lighting leaked")
	check(level.get_node("Environment").environment == level.get("interior_environment"), "Fog")
	check(body.position.y > -0.02, "Fell through interior")
	var slam := level.get_node("DoorSlam") as AudioStreamPlayer3D
	check(slam.playing, "Missing door slam")
	slam.stop()
	viewport.get_node("Monster").set("ai_enabled", false)
	for voice: Node in main.find_children("*", "AudioStreamPlayer3D", true, false):
		voice.call("stop")
	for voice: Node in main.find_children("*", "AudioStreamPlayer", true, false):
		voice.call("stop")
	await physics_frame
	OS.delay_msec(150)
	main.queue_free()
	await process_frame
	await process_frame
	print("Yard failures: ", failures)
	quit(1 if failures else 0)

