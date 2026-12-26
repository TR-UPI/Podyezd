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
	check(brain.tick(0.1,p).state == &"CHASE" and brain.target == Vector3.RIGHT, "Short occlusion")
	check(brain.tick(0.4,p).state == &"SEARCH" and brain.target == Vector3.RIGHT, "last seen")
	p.arrived = true
	check(brain.tick(7.9,p).state == &"SEARCH" and brain.tick(0.2,p).state == &"PATROL", "search time")
	p.sees = true
	brain.tick(0.1,p)
	p.sees = false
	p.hidden = true
	check(brain.tick(0.5,p).state == &"SEARCH" and not brain.tracked_hiding, "Unseen entry")
	p.witnessed = true
	p.approach = Vector3.RIGHT
	p.can_inspect = false
	check(brain.tick(0.1,p).target == p.approach, "Approach the witnessed doors")
	p.distance = 1.1
	check(brain.tick(1.0,p).state == &"CHASE", "No kill through a wall")
	p.can_inspect = true
	check(brain.tick(0.4,p).speed == 0.0, "Stop to inspect")
	check(brain.tick(0.5,p).state == &"KILL", "kill")
	p.witnessed = false
	var stalk := Brain.new()
	p.merge({"player": Vector3.FORWARD * 7, "sees": true, "behind": true, "distance": 7.0,
		"hidden": false, "arrived": false}, true)
	check(stalk.tick(0.1,p).state == &"INVESTIGATE" and stalk.stalking, "Silent approach")
	p.distance = 2.7
	check(stalk.tick(0.2,p).speed == 0.0, "Warning pause")
	check(stalk.tick(0.52,p).state == &"CHASE" and not stalk.stalking, "Ambush")
	stalk.go(&"PATROL", Vector3.ZERO)
	p.distance = 6.0
	check(stalk.tick(0.1,p).state == &"CHASE", "No repeated ambush during cooldown")
	stalk = Brain.new()
	stalk.tick(0.1,p)
	p.behind = false
	check(stalk.tick(0.1,p).state == &"CHASE", "Turning around exposes the stalker")
	stalk = Brain.new()
	p.behind = true
	stalk.tick(0.1,p)
	p.hidden = true
	p.sees = false
	p.player = Vector3.LEFT
	check(stalk.tick(0.1,p).target != p.player and not stalk.stalking, "No tracking through walls")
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
	# Test the actual camera direction, navigation and line of sight on a landing.
	body.queue_free()
	await physics_frame
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	root.add_child(player)
	player.set_physics_process(false)
	player.position = Vector3(2.6,0.02,2.2)
	player.rotation.y = -PI/2
	body = (load("res://monster/monster.tscn") as PackedScene).instantiate() as CharacterBody3D
	body.position = Vector3(-2.6,0.02,2.2)
	body.rotation.y = -PI/2
	root.add_child(body)
	body.set_physics_process(false)
	await physics_frame
	var at := player.position
	var flank: Vector3 = body.call("_flank", at, Vector3.LEFT)
	check(flank.x < at.x-2.9 and absf(flank.y-at.y) < 0.25, "Rear route must be on the same landing")
	check(body.call("_flank", at, Vector3.RIGHT) == at, "No flank through exterior wall")
	body.set_physics_process(true)
	var observed := false
	var paused := false
	var last := body.position
	for i in 150:
		await physics_frame
		var dist := body.position.distance_to(player.position)
		check(last.distance_to(body.position) < 0.15, "Movement discontinuity")
		last = body.position
		if body.call("is_stalking"):
			observed = true
			if dist <= 2.88 and body.velocity.slide(Vector3.UP).length() < 0.1:
				paused = true
		if body.call("get_state") == &"CHASE":
			break
	print("Landing approach: ",observed," pause: ",paused," at ",body.position," ",body.call("get_state"))
	check(observed and paused and body.call("get_state") == &"CHASE", "Landing ambush")
	player.queue_free()
	level.queue_free()
	body.queue_free()
	await process_frame
	print("Monster failures: ", failures)
	quit(1 if failures else 0)
