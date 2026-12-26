extends SceneTree
## Integration checks using the real input pipeline, bottle body and tenant.
var failures := 0
var steps := 0
var noises := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func press(code: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func command(line: String) -> void:
	for i in line.length():
		press(line.to_upper().unicode_at(i) as Key, line.unicode_at(i))
	press(KEY_ENTER)

func run() -> void:
	var game := root.get_node("Game")
	game.call("start_run")
	await scene_changed
	press(KEY_F1)
	check(not current_scene.has_node("Overlays/DevConsole"), "Console available before opt-in")
	current_scene.get("console_option").button_pressed = true
	current_scene.call("_start_at", 1)
	var console := current_scene.get_node("Overlays/DevConsole") as Control
	var view := current_scene.get_node("World/SubViewport")
	var actor := view.get_node("Player") as CharacterBody3D
	var tenant := view.get_node("Monster") as CharacterBody3D
	await frames(12)
	view.get_node("Level/Yard/Entrance").call("interact", actor)
	await frames(10)
	press(KEY_F1)
	await process_frame
	check(paused and console.visible and game.get("input_locked"), "Console did not pause")
	command("give bottle 5")
	command("god on")
	command("noclip on")
	command("status")
	check(console.get("history").size() == 4, "Console lost keyboard focus")
	check(game.get("inventory").count(&"bottle") == 5 and actor.get("god_mode") and actor.get("noclip"), "Typed commands")
	press(KEY_ESCAPE)
	check(not paused and not console.visible and not game.get("input_locked"), "Console did not resume")
	if paused or not actor.get("noclip"):
		quit(1)
		return
	var origin := actor.position
	Input.action_press(&"move_back")
	await frames(55)
	Input.action_release(&"move_back")
	check(actor.position.z > 5.5 and actor.get_node("Shape").disabled, "Noclip wall crossing")
	press(KEY_QUOTELEFT)
	command("return")
	press(KEY_F1)
	check(not actor.get("noclip") and actor.position.distance_to(origin) < 0.01 and not actor.get_node("Shape").disabled, "Flight return")
	press(KEY_F1)
	command("noclip 1")
	command("noclip 0")
	command("give bottle -2")
	check(not actor.get("noclip") and game.get("inventory").size() == 5, "Landing or invalid give")
	press(KEY_F1)
	# Creep up to the tenant from behind on an open landing.
	tenant.position = Vector3(1.2, 0.01, 2.2)
	tenant.rotation.y = -PI / 2
	tenant.get("brain").wait = 30.0
	actor.position = Vector3(-1.55, 0.01, 2.2)
	actor.rotation.y = -PI / 2
	actor.connect("footstep", func(_surface: StringName) -> void: steps += 1)
	root.get_node("Noise").connect("noise_emitted", func(_at: Vector3, radius: float) -> void:
		if radius > 0.0: noises += 1)
	var ctrl := InputEventKey.new()
	ctrl.physical_keycode = KEY_CTRL
	check(InputMap.event_is_action(ctrl, &"crouch"), "Control binding")
	Input.action_press(&"crouch")
	Input.action_press(&"move_forward")
	await frames(76)
	Input.action_release(&"move_forward")
	check(actor.get("is_crouching") and steps > 0 and noises == 0, "Crouch noise")
	check(actor.position.distance_to(tenant.position) < 1.1 and tenant.call("get_state") == &"PATROL", "Stealth approach")
	Input.action_release(&"crouch")
	actor.position = Vector3(-2.45, 0.01, 2.2)
	await frames(20)
	tenant.rotation.y = PI / 2
	actor.get_node("Camera").look_at(tenant.position + Vector3.UP * 1.48)
	check(actor.call("throw_bottle"), "Throw failed")
	for i in 45:
		await physics_frame
		if tenant.get("stun_left") > 0.0:
			break
	var stopped := tenant.position
	check(tenant.call("get_state") == &"STUNNED", "Bottle missed")
	actor.position = stopped + Vector3.LEFT * 0.9
	actor.set("god_mode", false)
	await frames(145)
	check(actor.get("is_alive") and tenant.position.distance_to(stopped) < 0.01 and tenant.get("stun_left") > 0, "Moved or killed during stun")
	actor.set("god_mode", true)
	actor.position = stopped + Vector3.LEFT * 2.1
	await frames(32)
	check(tenant.get("stun_left") <= 0.0 and tenant.position.distance_to(stopped) > 0.1, "Did not resume")
	actor.position = tenant.position + Vector3.LEFT * 0.85
	await frames(8)
	check(actor.get("is_alive") and game.get("lives") == 3 and tenant.call("get_state") != &"KILL", "God mode")
	press(KEY_F1)
	command("god off")
	command("invisible on")
	press(KEY_F1)
	actor.set("flashlight_on", true)
	root.get_node("Noise").call("emit", actor.position, Tuning.NOISE_SPRINT)
	await frames(12)
	check(actor.get("is_alive") and tenant.call("get_state") == &"PATROL" and tenant.get("heard") == Vector3.INF, "Invisible player detected")
	actor.position = tenant.position - tenant.global_basis.z * 0.85
	press(KEY_F1)
	command("invisible off")
	press(KEY_F1)
	await frames(5)
	check(not actor.get("is_alive") and game.get("lives") == 2, "God off")
	print("Developer checks failed: ", failures)
	await frames(165)
	game.call("go_to_menu")
	await scene_changed
	await frames(10)
	OS.delay_msec(200)
	quit(1 if failures else 0)
