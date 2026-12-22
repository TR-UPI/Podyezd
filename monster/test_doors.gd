extends SceneTree
## godot --headless --fixed-fps 60 --path . -s res://monster/test_doors.gd
## The navmesh is baked without doors. The tenant must neither stop flush against a closed
## flat door nor stay pinned behind one he opened onto the landing on his way out.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	# This route used to stop at 160 s flush against the closed door of flat 16.
	await patrol(2, 200)
	# Leaving flat 8 opens its door across the second-floor landing.
	await walk(Vector3(5.2, 3.0, 1.2), Vector3(2.33, 0.05, 1.75), "Door8", -90.0,
		func(at: Vector3) -> bool: return at.y < 1.0, "Pinned behind the open door of flat 8")
	await walk(Vector3(1.9, 9.0, 0.5), Vector3(9.45, 9.05, 1.25), "Door16", 0.0,
		func(at: Vector3) -> bool: return at.x > 6.0, "Never entered flat 16")
	# The back door of flat 8 closes the escape loop, he must get through it both ways.
	await walk(Vector3(3.1, 3.0, 1.2), Vector3(3.1, 3.05, -1.8), "Door8Back", 0.0,
		func(at: Vector3) -> bool: return at.z < -1.0, "Never entered the back door of flat 8")
	await walk(Vector3(3.1, 3.0, -1.8), Vector3(2.9, 3.05, 1.5), "Door8Back", 0.0,
		func(at: Vector3) -> bool: return at.z > 0.8, "Never left through the back door of flat 8")
	print("Door failures: ", failures)
	quit(1 if failures else 0)

# Indoors, with the player out of reach. Returns the tenant.
func enter(main: Node) -> CharacterBody3D:
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	var player := view.get_node("Player") as CharacterBody3D
	player.set_physics_process(false)
	for i in 20:
		await physics_frame
	view.get_node("Level/Yard/Entrance").call("interact", player)
	player.set("is_hidden", true)
	player.global_position = Vector3(40, -50, 40)
	return view.get_node("Monster") as CharacterBody3D

func leave(main: Node) -> void:
	main.get_node("World/SubViewport/Monster").set("ai_enabled", false)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	main.queue_free()
	await process_frame
	await process_frame

func patrol(route_seed: int, seconds: int) -> void:
	seed(route_seed)
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	var tenant: CharacterBody3D = await enter(main)
	var last := tenant.global_position
	var still := 0
	for i in 60 * seconds:
		await physics_frame
		if i % 60:
			continue
		var paused: bool = tenant.get("brain").get("wait") >= 0.0
		still = still + 1 if tenant.global_position.distance_to(last) < 0.05 and not paused else 0
		last = tenant.global_position
		if still >= 6:
			check(false, "Patrol stuck for 6 s at %s, %d s in" % [last, i / 60])
			break
	await leave(main)

func walk(start: Vector3, goal: Vector3, door_name: String, door_angle: float, arrived: Callable, message: String) -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	var tenant: CharacterBody3D = await enter(main)
	var view := main.get_node("World/SubViewport")
	var door := view.get_node("Level/Items/%s/Door" % door_name) as Node3D
	if door_angle != 0.0:
		door.set("is_open", true)
		door.rotation_degrees.y = door_angle
	tenant.global_position = start
	tenant.velocity = Vector3.ZERO
	tenant.set("heard", Vector3.INF)
	for i in 3:
		await physics_frame
	tenant.get("brain").call("go", &"PATROL", goal)
	var done := false
	for i in 60 * 15:
		await physics_frame
		tenant.get("brain").set("wait", -1.0)
		if arrived.call(tenant.global_position):
			done = true
			break
	check(done, "%s: tenant at %s" % [message, tenant.global_position])
	await leave(main)
