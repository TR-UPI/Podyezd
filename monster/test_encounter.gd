extends SceneTree
## godot --headless --fixed-fps 60 -s res://monster/test_encounter.gd
## A normal entrance leaves him watching TV. A smashed bottle draws him downstairs.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	for route: String in ["entrance", "up", "down", "hidden"]:
		await encounter(route)
	print("Encounter failures: ", failures)
	quit(1 if failures else 0)

func encounter(route: String) -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	var player := view.get_node("Player") as CharacterBody3D
	var tenant := view.get_node("Monster") as CharacterBody3D
	player.set_physics_process(false)
	player.set("flashlight_on", false)
	for i in 20:
		await physics_frame
	check(not tenant.visible and not tenant.get("ai_enabled"), "Monster active in yard")
	view.get_node("Level/Yard/Entrance").call("interact",player)
	check(tenant.is_visible_in_tree() and tenant.get("ai_enabled"), "Monster inactive indoors")
	var model := tenant.get_node("Model") as Node3D
	check(model.is_visible_in_tree() and model.find_children("*","MeshInstance3D",true,false).size() > 0, "Missing tenant mesh")
	var waypoints: Array[Vector3] = []
	if route in ["up", "down"]:
		var side := -1.0 if route == "up" else 1.0
		waypoints = [Vector3(side,0,1),Vector3(side,-1.5*side,-4),
			Vector3(-side,-1.5*side,-4),Vector3(-side,-3.0*side,1),Vector3(-side*2.4,-3.0*side,2.2)]
	if route == "hidden":
		player.set("is_hidden",true)
	var found := false
	var visited_entry := false
	var start := tenant.position
	for i in 120:
		await physics_frame
	check(tenant.get("seated") and tenant.position.distance_to(Vector3(10.65,6,-0.72)) < 0.1, "Not at home")
	root.get_node("Noise").call("emit", player.position, Tuning.NOISE_BOTTLE)
	for i in 2700:
		await physics_frame
		if i == 2:
			check(tenant.call("get_state") == &"INVESTIGATE", "The tenant did not hear the bottle")
		check(tenant.position.distance_to(start) < 0.22, "Discontinuous movement")
		start = tenant.position
		if not waypoints.is_empty():
			var to_point := waypoints[0] - player.position
			var flat := to_point.slide(Vector3.UP)
			if flat.length() < 0.10 and absf(to_point.y) < 0.25:
				waypoints.pop_front()
			player.velocity = flat.normalized() * 2.6 + Vector3.DOWN
			player.move_and_slide()
		if tenant.position.y < 0.15 and tenant.position.z > 1.5:
			if not visited_entry and route == "down":
				root.get_node("Noise").call("emit", player.position, Tuning.NOISE_SPRINT)
			visited_entry = true
		if route == "hidden":
			if tenant.call("get_state") == &"CHASE":
				break
			found = visited_entry and tenant.get("seated")
		else:
			found = tenant.call("get_state") == &"CHASE" and tenant.position.distance_to(player.position) < 4.5
		if found:
			print(route, " at ", snappedf(i/60.0,0.01), " s. Tenant ", tenant.position, " player ", player.position)
			break
	check(found, "Encounter failed: %s, tenant %s, player %s" % [route, tenant.position, player.position])
	tenant.set("ai_enabled",false)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for voice: Node in main.find_children("*","AudioStreamPlayer3D",true,false) + main.find_children("*","AudioStreamPlayer",true,false):
		voice.call("stop")
	OS.delay_msec(100)
	main.queue_free()
	await process_frame
	await process_frame
