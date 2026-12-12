extends SceneTree
## godot --headless --fixed-fps 60 -s res://world/test_run.gd
## Use real scene transitions and interaction rays. Warp only between rooms:
## test_route and test_encounter cover continuous walking and pursuit.

var game: Node
var view: SubViewport
var actor: CharacterBody3D
var tenant: CharacterBody3D
var level: Node3D
var failures := 0
var run_index := 0
var wins := 0
var deaths := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func begin() -> void:
	game.call("start_run")
	await scene_changed
	var choice := run_index % 3
	run_index += 1
	var panel := current_scene.get_node("Overlays/Difficulty")
	check(paused and game.get("input_locked"), "Run active before selection")
	panel.find_child(["Easy","Medium","Hard"][choice], true, false).emit_signal("pressed")
	check(not paused, "Difficulty selection did not start the run")
	view = current_scene.get_node("World/SubViewport")
	actor = view.get_node("Player")
	tenant = view.get_node("Monster")
	level = view.get_node("Level")
	var rules: Dictionary = tenant.get("brain").get("rules")
	check(is_equal_approx(rules["MONSTER_CHASE_SPEED"], Tuning.MONSTER_CHASE_SPEED * [0.55,1.0,1.25][choice]), "Incorrect speed")
	await frames(10)
	check(game.get("inventory").is_empty() and not game.get("power_on") and not game.get("input_locked"), "Stale run state")
	check(not game.get("code_seen"), "Stale code objective")
	check(not tenant.visible and not tenant.get("ai_enabled"), "Tenant in yard")
	level.get_node("Yard/Entrance").call("interact",actor)
	tenant.set("ai_enabled",false)
	actor.set_physics_process(false)
	await frames(5)
	check(level.get_node("NavigationRegion3D/Interior/Code").text == game.get("door_code"), "Wrong code on wall")

func item(slot: String) -> Node3D:
	return level.get_node("Items/"+slot).get_child(0) as Node3D

func use_item(slot: String, feet: Vector3) -> void:
	actor.global_position = feet
	var target := item(slot)
	var shape := target.get_node("Shape") as CollisionShape3D
	var camera := actor.call("get_camera") as Camera3D
	var ray := camera.get_node("InteractRay") as RayCast3D
	actor.look_at(Vector3(shape.global_position.x,feet.y,shape.global_position.z))
	camera.look_at(shape.global_position)
	ray.force_raycast_update()
	check(ray.get_collider() == target, "Blocked ray: "+slot)
	if ray.get_collider() == target:
		target.call("interact",actor)
	await frames(2)

func code(text: String) -> void:
	var pad := get_first_node_in_group("keypad")
	for digit in text:
		pad.call("press_digit",digit)
	pad.call("submit")

func check_door_route() -> void:
	var door := item("FlatDoor")
	actor.set("is_hidden", true)
	tenant.position = Vector3(2.0, 6.01, 1.51)
	for x: float in [7.5, 1.9]:
		tenant.set("ai_enabled", true)
		tenant.call("_hear", Vector3(x, 6.0, 1.51), 14.0)
		for i in 300:
			await physics_frame
			if absf(tenant.position.x - x) < 0.9:
				break
		tenant.set("ai_enabled", false)
		print("Door route to ", x, " reached ", tenant.position)
		check(absf(tenant.position.x - x) < 0.9, "Tenant stuck at door")
		check(door.get("is_open"), "Tenant crossed closed door")
		if door.get("is_open"):
			door.call("interact", actor)
			await frames(35)
	check(not item("ExitDoor").get("is_open"), "Tenant unlocked exit")

func check_closet_capture() -> void:
	var closet := item("ClosetFlat")
	actor.global_position = closet.to_global(Vector3(0, 0.01, 1.15))
	tenant.global_position = closet.to_global(Vector3(0, 0.01, 3.1))
	tenant.look_at(actor.global_position)
	actor.look_at(tenant.global_position)
	tenant.set("ai_enabled", true)
	await frames(3)
	check(tenant.call("get_state") == &"CHASE", "No chase at closet")
	closet.call("interact", actor)
	check(closet.get_node("Inside").visible, "Missing closet interior")
	await frames(85)
	check(not actor.get("is_alive"), "Tenant lost witnessed hiding spot")
	check(not closet.get_node("Inside").visible, "Closet doors block death camera")
	await frames(360)

func run() -> void:
	game = root.get_node("Game")
	game.connect("player_escaped",func() -> void: wins += 1)
	game.connect("player_died",func() -> void: deaths += 1)
	await begin()
	var pause := current_scene.get_node("Overlays/Pause")
	pause.call("open")
	check(paused, "Pause did not stop the tree")
	pause.call("close")
	check(not paused, "Pause stuck")
	await use_item("Battery2", Vector3(0.4,1.51,-4.02))
	await use_item("Battery4", Vector3(-2.6,9.01,1.48))
	await use_item("BatteryB", Vector3(2.45,-2.99,6.18))
	await use_item("Bottle2", Vector3(-3.4,3.01,1.81))
	await use_item("BottleA", Vector3(1.96,-2.99,2.63))
	await use_item("BottleB", Vector3(-2.96,-2.99,2.20))
	await use_item("BottleC", Vector3(2.27,-2.99,6.54))
	check(game.get("inventory").count(&"bottle") == 4, "Missing bottles")
	check(actor.call("throw_bottle"), "Bottle throw")
	await use_item("FlatDoor",Vector3(2.85,6.01,1.51))
	await frames(30)
	check(item("FlatDoor").get("is_open"), "Apartment locked")
	await use_item("Door8",Vector3(2.85,3.01,1.51))
	await use_item("Door16",Vector3(2.85,9.01,1.51))
	await use_item("Battery16",Vector3(8.28,9.01,-1.05))
	for slot: String in ["ClosetFlat","ClosetCellar","Closet8"]:
		var from := item(slot).global_position + Vector3(0,0.01,-1.5)
		await use_item(slot,from)
		check(actor.get("is_hidden"),slot)
		actor.call("leave_hiding")
		check(actor.global_position.is_equal_approx(from) and not actor.get("is_hidden"), "Closet return")
	await use_item("Intercom",Vector3(-1.1,0.01,2.3))
	var pad := get_first_node_in_group("keypad") as Control
	check(not pad.visible,"Dead keypad")
	var key := item("PanelKey").global_position
	check(get_nodes_in_group("key_spot").size() == 3, "Missing key locations")
	await use_item("PanelKey",key + Vector3(0,-0.79,1.10))
	await use_item("FuseBox",Vector3(-2.71,0.01,1.5))
	check(not game.get("power_on"),"Power without fuse")
	await use_item("Fuse",Vector3(-2.45,-2.99,7.4))
	await use_item("FuseBox",Vector3(-2.71,0.01,1.5))
	check(game.get("power_on") and level.get_node("NavigationRegion3D/Interior/PowerLamp").light_energy > 0.0,"Power failed")
	check(game.call("get_objective") == &"obj_find_code", "Missing code objective")
	actor.global_position = Vector3(-2.53, 12.01, 1.7)
	var camera := actor.call("get_camera") as Camera3D
	var label := level.get_node("NavigationRegion3D/Interior/Code") as Label3D
	camera.look_at(label.global_position)
	await frames(18)
	check(game.get("code_seen") and game.call("get_objective") == &"obj_escape", "Unreadable fifth-floor code")
	await use_item("Intercom",Vector3(-1.1,0.01,2.3))
	check(pad.visible and game.get("input_locked"),"No keypad")
	var correct: String = game.get("door_code")
	code("%03d" % ((int(correct)+1)%1000))
	await frames(56)
	check(wins == 0 and not item("ExitDoor").get("is_open"),"Bad code unlocked exit")
	# Place the tenant within reach just before submitting the correct code.
	tenant.position = actor.position + Vector3.FORWARD
	tenant.rotation.y = PI
	tenant.set("ai_enabled",true)
	var audio := view.get_node("Audio")
	audio.call("_pursue")
	var pursuit := audio.get("sting") as AudioStreamPlayer
	check(is_instance_valid(pursuit) and pursuit.playing, "Missing pursuit cue")
	code(correct)
	check(not pursuit.playing, "Pursuit after escape")
	await frames(35)
	check(item("ExitDoor").get("is_open") and wins == 1, "No win")
	check(not pad.visible and not tenant.get("ai_enabled") and actor.get("is_alive"), "Kill after victory")
	print("Victory: ",wins," deaths: ",deaths)
	await frames(310)
	check(current_scene.scene_file_path == "res://ui/main_menu.tscn","Win did not return to menu")
	await begin()
	game.set("power_on",true)
	await use_item("Intercom",Vector3(-1.1,0.01,2.3))
	pad = get_first_node_in_group("keypad")
	tenant.position = actor.position + Vector3.FORWARD
	tenant.rotation.y = PI
	tenant.set("ai_enabled",true)
	await frames(8)
	check(not actor.get("is_alive") and not pad.visible and not pad.is_processing_input(),"Keypad active during death")
	await frames(365)
	check(deaths == 1 and wins == 1 and current_scene.scene_file_path == "res://ui/main_menu.tscn","Death or return to menu")
	await begin()
	check(game.get("deaths") == 1 and not item("ExitDoor").get("is_open"),"Restart state")
	await check_closet_capture()
	await begin()
	await check_door_route()
	game.call("go_to_menu")
	await scene_changed
	await frames(10)
	OS.delay_msec(200)
	print("Full run failures: ",failures)
	quit(1 if failures else 0)
