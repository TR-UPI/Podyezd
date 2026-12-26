extends SceneTree
## Run with --headless --fixed-fps 30. Exercise natural end-of-stream events.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	var actor := view.get_node("Player") as CharacterBody3D
	var tenant := view.get_node("Monster")
	var tv := view.get_node("Level/NavigationRegion3D/Interior/Flat12/TenantTV") as StaticBody3D
	actor.set_physics_process(false)
	# The dummy audio driver uses real time, even during accelerated simulation.
	tv.get("movie").audio_track = -1
	for i in 8: await physics_frame
	view.get_node("Level/Yard/Entrance").call("interact", actor)
	tenant.call("set_ignore_player", true)
	actor.position = Vector3(9.95, 6.01, -0.72)
	actor.get_node("Camera").look_at(tv.global_position)
	for i in 8: await physics_frame
	check(actor.get("current_prompt") == &"tv_next", "TV interaction ray blocked")
	for channel in 3:
		check(tv.get("powered") and tenant.get("seated") and tv.get("channel") == channel, "Wrong channel")
		var elapsed := 0.0
		while tv.get("powered") and tv.get("channel") == channel and elapsed < 182.0:
			await process_frame
			elapsed += main.get_process_delta_time()
		print("Channel ", channel + 1, " watched for ", elapsed, " stream position ", tv.get("movie").stream_position)
		check(absf(elapsed - [60.35, 50.48, 175.75][channel]) < 2.0, "Unexpected duration")
	for i in 80: await physics_frame
	check(not tenant.get("seated") and not tv.get("powered"), "TV left on")
	for key in [KEY_E, KEY_E, KEY_Q]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = true
		view.push_input(event)
		if key == KEY_E:
			check(tv.get("powered"), "Failed to turn on")
		event.pressed = false
		view.push_input(event)
		await physics_frame
	check(tv.get("channel") == 1 and not tv.get("powered"), "Manual switching or power failed")
	main.queue_free()
	await process_frame
	await process_frame
	print("TV failures: ", failures)
	quit(1 if failures else 0)
