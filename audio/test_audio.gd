extends SceneTree
## godot --headless --fixed-fps 60 --script res://audio/test_audio.gd -- --test-audio
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func check_steps(audio: Node, player: Node3D, bank: String) -> void:
	var last := ""
	var heard: Array[String] = []
	for i in 24:
		if i % 6 == 0:
			heard.clear()
		player.emit_signal("footstep", &"concrete")
		var voice := audio.get_child(-1) as AudioStreamPlayer3D
		var clip := voice.stream.resource_path.get_file()
		check(clip.begins_with(bank) and clip != last, "Unexpected footstep " + clip)
		check(not heard.has(clip) and voice.volume_db < -10.0, "Step bag / gain")
		heard.append(clip)
		last = clip
		voice.stop()
		voice.queue_free()

func check_details(audio: Node, location: String) -> void:
	check(audio.get("zone") == location, "Unexpected zone " + location)
	for i in 3:
		var previous: String = audio.get("last_detail")
		audio.set("detail_delay", 0.0)
		audio.call("_house_sounds", 0.01)
		var sound := audio.get("detail") as AudioStreamPlayer3D
		check(is_instance_valid(sound) and sound.playing, "Silent detail in " + location)
		if not is_instance_valid(sound):
			return
		var clip: String = audio.get("last_detail")
		check(clip != previous and sound.stream is AudioStreamWAV, "Repeating detail " + clip)
		check(audio.get("detail_delay") >= 15.0 and sound.volume_db <= -15.0, "Detail mix")
		audio.call("_hush")
		check(audio.get("detail") == null, "Detail not released")

func run() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	var audio := view.get_node("Audio")
	var player := view.get_node("Player") as CharacterBody3D
	var tracks: Dictionary = audio.get("tracks")
	player.set_physics_process(false)
	check(tracks.outside.playing, "Exterior ambience")
	check_details(audio, "outside")
	for file: String in ["keys","locked","unlock","open","shut","pursuit","omen","snow0","snow1","snow2","road0","road1","road2","snow3","snow4","snow5","road3","road4","road5"]:
		var voice := audio.call("play_at",file,player.position,5.0,-70.0) as AudioStreamPlayer3D
		check(voice.stream is AudioStreamOggVorbis and voice.playing and voice.stream.get_length() > 0.2, file)
		await physics_frame
		voice.stop()
	player.position = Vector3(16,0,114)
	check_steps(audio, player, "snow")
	view.get_node("Level/Yard/Entrance").call("interact",player)
	check(tracks.stairwell.playing and not tracks.underground.playing, "Transition")
	var entry_voice := audio.get_child(-1) as AudioStreamPlayer3D
	check(entry_voice.stream.resource_path.ends_with("open.ogg"), "Yard entrance opens first")
	var hinge := view.get_node("Level/Items/FlatDoor").get_child(0) as Node3D
	audio.call("_noise", hinge.global_position, Tuning.NOISE_SPRINT)
	audio.call("_check_doors")
	check(audio.get("door_voices").is_empty(), "Sprinting cannot toggle the latch")
	for clip: String in ["open", "shut", "open", "shut"]:
		hinge.call("interact", player)
		audio.call("_check_doors")
		var door_sound := audio.get("door_voices")[hinge] as AudioStreamPlayer3D
		check(door_sound.stream.resource_path.ends_with(clip+".ogg"), "Door " + clip)
	check_steps(audio, player, "road")
	view.get_node("Monster").set("ai_enabled",false)
	player.position = Vector3(2,-3,2)
	for i in 110:
		await physics_frame
	check(tracks.underground.playing and not tracks.stairwell.playing and not tracks.outside.playing, "Cellar mix")
	check_details(audio, "underground")
	player.position = Vector3(8,6,2)
	for i in 80:
		await physics_frame
	check(tracks.room.playing and not tracks.underground.playing, "Apartment")
	check_details(audio, "room")
	check_steps(audio, player, "road")
	var section: int = audio.get("previous")["room"]
	audio.set("remaining", 0.01)
	await physics_frame
	await physics_frame
	check(not tracks.room.playing and audio.get("quiet") > 20.0, "Quiet interval")
	audio.set("quiet", 0.01)
	await physics_frame
	await physics_frame
	check(tracks.room.playing and audio.get("previous")["room"] != section, "New section")
	player.position = Vector3(2,6,2)
	for i in 80:
		await physics_frame
	check(tracks.stairwell.playing and not tracks.room.playing, "Return to stairwell")
	check_details(audio, "stairwell")
	audio.call("_power_click", true)
	var relay := audio.get_child(-1) as AudioStreamPlayer3D
	check(relay.stream.resource_path.ends_with("relay.wav"), "No relay at fuse box")
	audio.set_physics_process(false)
	var nearby: Dictionary = audio.get("neighbours")
	check(nearby.size() >= 5 and nearby.size() <= 10, "Unexpected number of active apartments")
	var panel := nearby.keys()[0] as Node3D
	var before := nearby.size()
	var feet := player.position
	player.position = panel.global_position - Vector3.UP
	audio.set("neighbour_delay", 0.0)
	audio.call("_neighbour_event", 0.2)
	check(nearby.size() == before - 1 and not nearby.has(panel), "Neighbour did not react")
	var cue_at_door := audio.get("detail") as AudioStreamPlayer3D
	check(is_instance_valid(cue_at_door) and cue_at_door.playing and cue_at_door.bus == audio.get("scene_bus"), "Missing door sound")
	audio.call("_hush")
	audio.set("neighbour_delay", 0.0)
	audio.call("_neighbour_event", 0.2)
	check(nearby.size() == before - 1, "Door repeated")
	player.position = feet
	for sound: String in ["chute","cough","tap","compressor","peephole"]:
		var clip := load("res://audio/" + sound + ".wav") as AudioStreamWAV
		check(clip and clip.get_length() > 1.0, "Invalid house sound " + sound)
		var heard := {}
		var last := ""
		for i in 6:
			var take: String = (audio.call("_take", sound) as AudioStream).resource_path
			check(take != last, "Same take twice in a row: " + take)
			heard[take] = true
			last = take
		check(heard.size() == 3, "Takes not rotated for " + sound)
	var tenant := view.get_node("Monster") as Node3D
	var brain: RefCounted = tenant.get("brain")
	var bus_name: StringName = audio.get("scene_bus")
	var bus := AudioServer.get_bus_index(bus_name)
	var tenant_bus: StringName = audio.get("tenant_bus")
	check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(tenant_bus)) == 2, "Missing acoustics")
	tenant.position = player.position + Vector3.RIGHT * 6.0
	brain.set("stalking", true)
	audio.call("_update_pursuit", 0.01)
	check(audio.get("pursuit") == null and audio.get("tension") == 0.0, "Stalking revealed")
	brain.set("stalking", false)
	brain.set("state", &"CHASE")
	tenant.emit_signal("chase_started")
	audio.call("_update_pursuit", 0.4)
	var sting := audio.get("sting") as AudioStreamPlayer
	check(sting.playing and sting.stream.get_length() < 1.0 and sting.bus == &"Master", "Detection sting")
	check(audio.get("pulse").playing and audio.get("air").playing, "Silent chase")
	check(AudioServer.is_bus_mute(bus) and relay.bus == bus_name and tracks.room.bus == bus_name, "Background leak")
	tenant.emit_signal("step",tenant.position)
	check(audio.get_child(-1).bus == tenant_bus, "Tenant steps muted")
	var door := audio.call("play_at", "shut", player.position, 4.0) as AudioStreamPlayer3D
	check(door.bus == bus_name, "Door bypassed isolation")
	tenant.position = player.position + Vector3.RIGHT * 9.0
	audio.call("_update_pursuit", 0.01)
	check(not AudioServer.is_bus_mute(bus) and audio.get("pursuit") == null, "Far chase")
	tenant.position = player.position + Vector3.RIGHT * 3.0
	audio.call("_update_pursuit", 0.01)
	check(AudioServer.is_bus_mute(bus), "Close chase")
	brain.set("state", &"SEARCH")
	audio.call("_update_pursuit", 0.8)
	var cue := audio.get("pursuit") as AudioStreamPlayer3D
	check(not AudioServer.is_bus_mute(bus) and cue.playing and cue.stream.loop, "Search cue")
	brain.set("state", &"PATROL")
	audio.call("_update_pursuit", 2.0)
	check(cue.playing and cue.volume_db < -20.0, "Abrupt fade")
	audio.call("_update_pursuit", 2.1)
	check(not cue.playing, "Search loop leaked")
	brain.set("state", &"SEARCH")
	audio.call("_update_pursuit", 0.2)
	brain.set("state", &"CHASE")
	audio.call("_update_pursuit", 0.01)
	check(audio.get("pursuit") == null and audio.get("isolated"), "Reacquisition failed")
	audio.call("_silence_tenant")
	check(not AudioServer.is_bus_mute(bus), "Death stayed muted")
	for node: Node in main.find_children("*","AudioStreamPlayer",true,false) + main.find_children("*","AudioStreamPlayer3D",true,false):
		node.call("stop")
	for i in 6:
		await physics_frame
	OS.delay_msec(180)
	main.queue_free()
	await process_frame
	await process_frame
	check(AudioServer.get_bus_index(bus_name) < 0 and AudioServer.get_bus_index(tenant_bus) < 0, "Leaked level bus")
	print("Audio failures: ", failures)
	quit(1 if failures else 0)
