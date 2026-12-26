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
	check(not current_scene.has_node("Overlays/DevConsole"), "Console should be opt-in")
	check(game.get("lives") == [3, 3, 1][choice], "Wrong starting lives")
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

func check_stash() -> void:
	var panel := level.get_node("NavigationRegion3D/Interior/Flat16/SlidingPanel") as Node3D
	var feet := Vector3(8.34,9.01,-0.81)
	actor.global_position = feet
	var camera := actor.call("get_camera") as Camera3D
	var ray := camera.get_node("InteractRay") as RayCast3D
	camera.look_at(item("Battery16").get_node("Shape").global_position)
	ray.force_raycast_update()
	check(ray.get_collider() == panel and panel.call("get_prompt") == &"prompt_open", "Battery exposed through the panel")
	panel.call("interact",actor)
	check(panel.call("get_prompt") == &"", "Moving panel still interactive")
	await frames(34)
	check(panel.call("get_prompt") == &"prompt_close", "Panel failed to slide")
	await use_item("Battery16",feet)
	check(level.get_node("Items/Battery16").get_child_count() == 0, "Battery stayed in stash")
	camera.look_at(panel.global_position)
	ray.force_raycast_update()
	check(ray.get_collider() == panel, "Cannot close stash")
	panel.call("interact",actor)
	await frames(34)
	check(panel.call("get_prompt") == &"prompt_open", "Panel stayed open")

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
		check(not door.get("is_open"), "Tenant left door open")
		await frames(35)
	check(not item("ExitDoor").get("is_open"), "Tenant unlocked exit")

func check_closet_capture(slot: String, offset: Vector3) -> void:
	var closet := item(slot)
	actor.global_position = closet.to_global(Vector3(0, 0.01, 1.15))
	tenant.global_position = closet.to_global(offset)
	tenant.look_at(actor.global_position)
	# Entering before the tenant arrives must be safe, even within four metres.
	closet.call("interact", actor)
	var perception: Dictionary = tenant.call("_perception", 1.0 / 60.0)
	check(perception.hidden and not perception.sees and not perception.light, "Exposed in " + slot)
	actor.call("leave_hiding")
	actor.look_at(tenant.global_position)
	tenant.set("ai_enabled", true)
	await frames(3)
	check(tenant.call("get_state") == &"CHASE", "No chase at " + slot)
	closet.call("interact", actor)
	check(closet.get_node("Inside").visible, "Missing closet interior")
	await frames(145)
	print(slot, " capture ", tenant.call("get_state"), " at ", tenant.position)
	check(not actor.get("is_alive"), "Tenant lost witnessed hiding spot " + slot)
	check(not closet.get_node("Inside").visible, "Closet doors block death camera")
	await frames(360)

func check_cover() -> void:
	var bed := level.get_node("NavigationRegion3D/Interior/Flat16/UnderBed") as Node3D
	var camera := actor.call("get_camera") as Camera3D
	var ray := camera.get_node("InteractRay") as RayCast3D
	var feet := Vector3(9.3, 9.01, 2.35)
	actor.position = feet
	camera.look_at(bed.get_node("Shape").global_position)
	ray.force_raycast_update()
	check(ray.get_collider() == bed, "Bed interaction blocked")
	bed.call("interact", actor)
	check(actor.get("is_hidden") and camera.position.y < 0.2, "Bed camera")
	actor.call("leave_hiding")
	check(actor.position.is_equal_approx(feet) and camera.position.y > 1.4, "Bed exit")
	var closet := item("ClosetFlat")
	actor.position = closet.to_global(Vector3(0, 0.01, 1.15))
	tenant.position = closet.to_global(Vector3(0, 0.01, 3.1))
	tenant.look_at(actor.position)
	actor.look_at(tenant.position)
	camera.rotation = Vector3.ZERO
	tenant.set("ai_enabled", true)
	await frames(4)
	check(tenant.call("get_state") == &"CHASE", "Expected pursuit")
	tenant.rotate_y(PI)
	closet.call("interact", actor)
	await frames(300)
	check(actor.get("is_alive") and not tenant.get("brain").tracked_hiding, "Spotted behind his back")
	check(tenant.position.distance_to(closet.global_position) > 2.2, "Camping near closet")
	actor.call("leave_hiding")
	actor.position = feet
	tenant.position = Vector3(8.0, 9.01, 2.35)
	tenant.look_at(feet)
	bed.call("interact", actor)
	await frames(110)
	check(not actor.get("is_alive"), "Ignored witnessed bed entry")
	await frames(ceili((Tuning.SCARE_DURATION + Tuning.SCARE_FADE_DURATION) * 60) + 5)
	check(actor.get("is_alive") and not actor.get("is_hidden") and camera.position.y > 1.4, "Still under bed on respawn")
	tenant.set("ai_enabled", false)

func run() -> void:
	game = root.get_node("Game")
	game.connect("player_escaped",func() -> void: wins += 1)
	game.connect("player_died",func() -> void: deaths += 1)
	await begin()
	await check_cover()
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
	await use_item("Door8Back",Vector3(3.11,3.01,1.3))
	await use_item("Door16",Vector3(2.85,9.01,1.51))
	await check_stash()
	await use_item("ServiceDoor",Vector3(-6.1,0.01,1.3))
	await frames(32)
	check(item("ServiceDoor").get("is_open"), "Service door blocked")
	for slot: String in ["ClosetFlat","ClosetCellar","Closet8","ServiceLocker"]:
		var from := item(slot).to_global(Vector3(0,0.01,1.5))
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
	var saved_code: String = game.get("door_code")
	game.call("add_item", &"bottle")
	for remaining in [2, 1]:
		await use_item("Intercom",Vector3(-1.1,0.01,2.3))
		tenant.position = actor.position + Vector3.FORWARD
		tenant.rotation.y = PI
		tenant.set("ai_enabled", true)
		await frames(190)
		check(actor.get("is_alive") and game.get("lives") == remaining, "Respawn failed")
		check(game.get("door_code") == saved_code and game.get("power_on") and game.call("has_item", &"bottle"), "Lost progress")
		check(not game.get("input_locked") and tenant.get("seated") and not view.get_node("Audio").get("finished_run"), "Incomplete respawn")
		tenant.set("ai_enabled", false)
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
	check(game.get("deaths") == 4 and not item("ExitDoor").get("is_open"),"Restart state")
	await check_closet_capture("ClosetFlat", Vector3(0,0.01,3.1))
	await begin()
	await check_closet_capture("ServiceLocker", Vector3(1.0,0.01,2.35))
	await begin()
	await check_closet_capture("Closet8", Vector3(1.86,0.01,2.6))
	await begin()
	await check_closet_capture("ClosetCellar", Vector3(1.31,0.01,2.58))
	await begin()
	await check_door_route()
	game.call("go_to_menu")
	await scene_changed
	await frames(10)
	OS.delay_msec(200)
	print("Full run failures: ",failures)
	quit(1 if failures else 0)
