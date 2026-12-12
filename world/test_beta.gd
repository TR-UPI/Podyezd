extends SceneTree
## godot --headless --fixed-fps 60 --script res://world/test_beta.gd
var failures := 0
var actor: CharacterBody3D
var tenant: CharacterBody3D
var level: Node3D

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(n: int) -> void:
	for i in n:
		await physics_frame

func visit(slot: String, at: Vector3) -> void:
	var door := level.get_node("Items/" + slot).get_child(0)
	var start := Vector3(-2.45 if at.x < 0 else 2.33, at.y, 1.51)
	tenant.position = start
	for target: Vector3 in [at, start]:
		tenant.set("ai_enabled", true)
		tenant.call("_hear", target, 15.0)
		for i in 540:
			await physics_frame
			if tenant.position.distance_to(target) < 0.7:
				break
		tenant.set("ai_enabled", false)
		print(slot, " to ", target, " reached ", tenant.position)
		check(tenant.position.distance_to(target) < 0.7, slot + " route blocked")
		check(door.get("is_open"), slot + " failed to open")
		if door.get("is_open"):
			door.call("interact", actor)
			await frames(36)

func run() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	actor = view.get_node("Player")
	tenant = view.get_node("Monster")
	level = view.get_node("Level")
	actor.set_physics_process(false)
	await frames(14)
	level.get_node("Yard/Entrance").call("interact", actor)
	tenant.set("ai_enabled", false)
	await frames(10)
	var eyes := main.get_node("Exposure")
	var environment: Environment = level.get("interior_environment")
	var initial := environment.ambient_light_energy
	actor.set("flashlight_on", false)
	eyes.call("_process", 30.0)
	check(environment.ambient_light_energy > initial and eyes.get("adaptation") == 1.0, "No adaptation")
	level.call("_power", true)
	eyes.call("_process", 2.0)
	check(is_equal_approx(eyes.get("adaptation"), 0.3), "Lamp cap")
	actor.set("flashlight_on", true)
	eyes.call("_process", 1.0)
	check(eyes.get("adaptation") == 0.0, "Torch reset")
	actor.set("flashlight_on", false)
	var key := level.get_node("Items/PanelKey") as Marker3D
	var pickup := key.get_child(0) as Node3D
	var camera := actor.call("get_camera") as Camera3D
	var ray := camera.get_node("InteractRay") as RayCast3D
	var matched := 0
	var original := key.global_position
	for marker: Node3D in get_nodes_in_group("key_spot"):
		if marker.global_position == original:
			matched += 1
		key.global_position = marker.global_position
		actor.position = marker.global_position + Vector3(0,-0.79,1.10)
		await frames(3)
		camera.look_at(pickup.get_node("Shape").global_position)
		ray.force_raycast_update()
		check(ray.get_collider() == pickup, "Unreachable key at " + str(marker.global_position))
		check(view.get_node("Audio").get("zone") == "room", "Apartment ambience")
	check(matched == 1, "Unexpected key spawn")
	var audio := view.get_node("Audio")
	var door := level.get_node("Items/Door16").get_child(0)
	actor.position = Vector3(2.8,9.01,1.51)
	tenant.position = Vector3(5.48,9.01,1.51)
	await frames(24)
	check(audio.get("obstructed") and audio.get("muffled").cutoff_hz < 1400.0, "Closed door leaked sound")
	door.call("interact", actor)
	await frames(56)
	check(not audio.get("obstructed") and audio.get("muffled").cutoff_hz > 16000.0, "Open door muffled sound")
	door.call("interact", actor)
	await frames(36)
	actor.set("is_hidden", true)
	actor.position = Vector3(-2,0,1)
	await visit("Door8", Vector3(8.3,3.05,-0.85))
	await visit("Door16", Vector3(9.45,9.05,1.25))
	actor.position = Vector3(2,0.01,2)
	await visit("ServiceDoor", Vector3(-6.16,0.05,-1.55))
	main.queue_free()
	await frames(5)
	OS.delay_msec(150)
	print("Beta failures: ", failures)
	quit(1 if failures else 0)
