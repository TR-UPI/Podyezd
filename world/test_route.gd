extends SceneTree
## Walk with a real capsule, checking every landing in both directions.
var errors := 0
var actor := CharacterBody3D.new()

func _initialize() -> void:
	run.call_deferred()

func walk(target: Vector3) -> void:
	for i in 280:
		var diff := target - actor.position
		if Vector2(diff.x, diff.z).length() < 0.09 and absf(diff.y) < 0.21:
			return
		actor.velocity = Vector3(diff.x, 0, diff.z).normalized() * 3.0
		actor.velocity.y = -1.0
		actor.move_and_slide()
		await physics_frame
	errors += 1
	push_error("Stuck at %s heading for %s" % [actor.position, target])

func run() -> void:
	var scene := (load("res://world/level.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 2.0
	capsule.radius = 0.4
	shape.shape = capsule
	shape.position.y = 1.0
	actor.add_child(shape)
	actor.position = Vector3(-1, -2.95, 1.5)
	actor.floor_snap_length = 0.35
	root.add_child(actor)
	for i in 600:
		await physics_frame
		var nav := actor.get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(nav) > 0 and NavigationServer3D.map_get_closest_point_owner(nav, actor.position).is_valid():
			break
	var points := get_nodes_in_group("patrol_point")
	var map := actor.get_world_3d().navigation_map
	print("map ", NavigationServer3D.map_get_iteration_id(map), " regions ",NavigationServer3D.map_get_regions(map), " closest ", NavigationServer3D.map_get_closest_point(map,actor.position))
	var base := Vector3(2.55, -3, 6.9)
	for point: Node3D in points + [scene.get_node("NavigationRegion3D/Interior/Flat12/Table")]:
		var route := NavigationServer3D.map_get_path(map, base, point.global_position, true)
		print(point.name, " ", route.size(), " ends ", route[-1] if route.size() else Vector3.ZERO)
		if route.is_empty() or route[-1].distance_to(point.global_position) > 1.4:
			errors += 1
	if points.size() != 10:
		errors += 1
	var steps: Array[Vector3] = [actor.position]
	for i in range(-1,4):
		var y := i*3.0
		steps.append_array([Vector3(-1,y,1),Vector3(-1,y+1.5,-4),Vector3(1,y+1.5,-4),Vector3(1,y+3,1)])
		if i == -1:
			steps.append_array([Vector3(1,0,1.55), Vector3(-6.1,0,1.55), Vector3(-6.1,0,-1.55),
				Vector3(-7.28,0,-1.55), Vector3(-6.1,0,-1.55), Vector3(-6.1,0,1.55), Vector3(1,0,1.55)])
		elif i == 0:
			steps.append_array([Vector3(1,3,1.5), Vector3(7.9,3,1.5), Vector3(7.9,3,-1.8),
				Vector3(3.1,3,-1.8), Vector3(3.1,3,1.5), Vector3(1,3,1.5)])
		elif i == 1:
			steps.append_array([Vector3(1,6,1.5), Vector3(7,6,1.5), Vector3(1,6,1.5)])
		elif i == 2:
			steps.append_array([Vector3(1,9,1.5), Vector3(5.45,9,1.5), Vector3(5.45,9,2.6),
				Vector3(8.7,9,2.6), Vector3(8.7,9,-1.6), Vector3(8.7,9,2.6),
				Vector3(5.45,9,2.6), Vector3(5.45,9,1.5), Vector3(1,9,1.5)])
	for step in steps:
		await walk(step)
		if errors > 9:
			break
	print("Upper landing ",actor.position)
	steps.reverse()
	if errors <= 9:
		for step in steps:
			await walk(step)
			if errors > 9:
				break
	print("Lower landing ",actor.position, " errors ",errors)
	scene.queue_free()
	actor.queue_free()
	await process_frame
	quit(1 if errors else 0)
