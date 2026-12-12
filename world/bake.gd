extends SceneTree
## Run after changing the collision geometry, then commit stairs_nav.tres.
func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	var scene := (load("res://world/level.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var region := scene.get_node("NavigationRegion3D") as NavigationRegion3D
	region.bake_navigation_mesh(false)
	await process_frame
	var nav := region.navigation_mesh
	print("Baked polygons: ", nav.get_polygon_count())
	var result := ERR_INVALID_DATA
	if nav.get_polygon_count() > 0:
		result = ResourceSaver.save(nav, "res://world/stairs_nav.tres")
	scene.queue_free()
	await process_frame
	quit(result)
