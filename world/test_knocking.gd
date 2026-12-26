extends SceneTree

var failures := 0
var knocks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var game := root.get_node("Game")
	game.call("start_run")
	await scene_changed
	current_scene.call("_start_at", 1)
	var view := current_scene.get_node("World/SubViewport")
	var actor := view.get_node("Player") as CharacterBody3D
	actor.set_physics_process(false)
	var camera := actor.get_node("Camera") as Camera3D
	var ray := camera.get_node("InteractRay") as RayCast3D
	for i in 16: await physics_frame
	view.get_node("Level/Yard/Entrance").call("interact", actor)
	view.get_node("Monster").set("ai_enabled", false)
	root.get_node("Noise").connect("noise_emitted", func(_at: Vector3, radius: float) -> void:
		if radius == Tuning.NOISE_KNOCK: knocks += 1)
	var panels := get_nodes_in_group("knock_door")
	check(panels.size() == 17, "Missing knockable flats")
	var numbers: Array[int] = []
	var spoken := {}
	for panel: StaticBody3D in panels:
		var flat: int = panel.get("flat")
		check(flat not in [8, 12, 16] and flat not in numbers, "Wrong number")
		numbers.append(flat)
		var seen := []
		for i in 8:
			var lines: Array = panel.call("_draw")
			check(lines not in seen, "Repeated dialogue at flat %d" % flat)
			seen.append(lines)
			var has_voice := false
			for line: String in lines:
				check(root.get_node("Strings").call("has", line), "Missing " + line)
				if line.begins_with("kid"):
					continue
				has_voice = true
				if not spoken.has(line):
					var stream := load("res://audio/residents/%s.ogg" % line) as AudioStreamOggVorbis
					check(stream != null and stream.get_length() > 0.4, "Missing voice " + line)
					spoken[line] = stream
			check(has_voice, "Silent dialogue at flat %d" % flat)
		actor.global_position = panel.global_position + panel.global_basis.z * 1.12
		actor.position.y = 3.0 * floorf((flat - 1) / 4.0) + 0.01
		camera.look_at(panel.global_position)
		ray.force_raycast_update()
		check(ray.get_collider() == panel, "Ray blocked at flat %d by %s" % [flat, ray.get_collider()])
		var event := InputEventAction.new()
		event.action = &"interact"
		event.pressed = true
		view.push_input(event)
		check(panel.get("busy") and panel.get("knock").playing, "No knock at %d" % flat)
		panel.call("interact", actor)
		if flat == 1:
			for i in 103: await physics_frame
			var voice := panel.get("voice") as AudioStreamPlayer3D
			check(voice.playing and voice.stream == spoken[panel.get("conversation")[0]], "No audible reply")
		if flat != 20:
			panel.call("_finish")
	check(spoken.size() == 30, "Wrong voice line count: %d" % spoken.size())
	check(knocks == 17, "Duplicate knock or missed noise: %d" % knocks)
	for i in 103: await physics_frame
	var hud := get_first_node_in_group("resident_subtitles")
	check(hud.get("_reply").visible, "Missing response")
	print("Reply: ", hud.get("_reply").text)
	var family := panels.filter(func(p): return p.flat == 20).front() as StaticBody3D
	for i in 240:
		if family.get("voice").playing: break
		await physics_frame
	check(family.get("voice").playing, "Missing grown-up response to child")
	actor.position = Vector3.ZERO
	for i in 3: await physics_frame
	check(not family.get("voice").playing, "Voice still playing after leaving")
	check(not hud.get("_reply").visible, "Subtitle still visible after leaving")
	game.call("go_to_menu")
	await scene_changed
	await process_frame
	OS.delay_msec(180)
	print("Knocking failures: ", failures)
	quit(1 if failures else 0)
