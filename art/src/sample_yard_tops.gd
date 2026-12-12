extends SceneTree
## Samples the top surface of the porch 17 canopy so that
## khrushchevka_props.py can lay a snow cap on it. Writes yard-space heights:
## {name: {"x0", "z0", "step", "rows": [[height or null, ...], ...]}}.
## Run from the project root:
##   godot --headless --path . --script res://art/src/sample_yard_tops.gd -- art/src/yard_tops.json

# Mesh name -> lowest height that still counts as a top (skips ground and steps).
const TARGETS := {"Крыльцо 17": 2.9}
const STEP := 0.1
const LAYER := 1 << 9


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var yard := (load("res://world/yard.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(yard)
	var boxes := {}
	for target: String in TARGETS:
		var mi := yard.get_node("Model").find_child(target, true, false) as MeshInstance3D
		var body: StaticBody3D = null
		for c in mi.get_children():
			if c is StaticBody3D:
				body = c
		if body == null:
			mi.create_trimesh_collision()
			for c in mi.get_children():
				if c is StaticBody3D:
					body = c
		body.collision_layer = LAYER
		boxes[target] = mi.global_transform * mi.get_aabb()
	await physics_frame
	await physics_frame
	var space := yard.get_world_3d().direct_space_state
	var result := {}
	for target: String in boxes:
		var b: AABB = boxes[target]
		var rows: Array = []
		for iz in int(ceil(b.size.z / STEP)) + 1:
			var row: Array = []
			for ix in int(ceil(b.size.x / STEP)) + 1:
				var p := Vector3(b.position.x + ix * STEP, 0, b.position.z + iz * STEP)
				var q := PhysicsRayQueryParameters3D.create(
					p + Vector3.UP * (b.end.y + 1), p + Vector3.UP * (b.position.y - 0.1), LAYER)
				var r := space.intersect_ray(q)
				var top: bool = r and r.normal.y > 0.55 and r.position.y > TARGETS[target]
				row.append(snappedf(r.position.y, 0.001) if top else null)
			rows.append(row)
		result[target] = {"x0": snappedf(b.position.x, 0.0001), "z0": snappedf(b.position.z, 0.0001),
			"step": STEP, "rows": rows}
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	quit()
