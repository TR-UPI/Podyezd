extends SceneTree
const Brain := preload("res://monster/monster_brain.gd")
var failures := 0
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func run() -> void:
	var brain := Brain.new()
	var p := {"player": Vector3.RIGHT, "patrol": Vector3.UP, "pause": 3.0, "hidden": false,
		"sees": false, "light": false, "sound": Vector3.INF, "distance": 3.0, "arrived": false}
	check(brain.tick(0.1,p).state == &"PATROL", "patrol")
	p.sound = Vector3.LEFT
	check(brain.tick(0.1,p).target == Vector3.LEFT, "hearing")
	p.sound = Vector3.INF
	p.light = true
	check(brain.tick(0.1,p).state == &"INVESTIGATE" and brain.target == p.player, "light")
	p.light = false
	p.sees = true
	check(brain.tick(0.1,p).state == &"CHASE", "chase")
	p.sees = false
	p.player = Vector3.DOWN
	check(brain.tick(0.1,p).state == &"SEARCH" and brain.target == Vector3.RIGHT, "last seen")
	p.arrived = true
	check(brain.tick(7.9,p).state == &"SEARCH" and brain.tick(0.2,p).state == &"PATROL", "search time")
	p.sees = true
	brain.tick(0.1,p)
	p.sees = false
	p.hidden = true
	check(brain.tick(0.1,p).state == &"CHASE", "closet")
	p.distance = 1.1
	check(brain.tick(0.1,p).state == &"KILL", "kill")
	var level := (load("res://world/level.tscn") as PackedScene).instantiate()
	root.add_child(level)
	for i in 80:
		await physics_frame
	var body := (load("res://monster/monster.tscn") as PackedScene).instantiate() as CharacterBody3D
	body.position = Vector3(2.6,-2.95,6.9)
	root.add_child(body)
	body.call("_hear",Vector3(2.3,12.05,1.75),30.0)
	for i in 3600:
		await physics_frame
		if i % 480 == 0:
			print("Patrol: ",body.position)
		if body.position.y > 11.95 and body.position.z > 1.1:
			break
	print("Final: ",body.position," ",body.call("get_state"))
	check(body.position.y >= 11.95 and body.position.z > 1.1, "Cannot reach floor five")
	level.queue_free()
	body.queue_free()
	await process_frame
	print("Monster failures: ", failures)
	quit(1 if failures else 0)
