extends SceneTree
## godot --headless --fixed-fps 60 --script res://audio/test_audio.gd -- --test-audio
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func run() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	var audio := view.get_node("Audio")
	var player := view.get_node("Player") as CharacterBody3D
	var tracks: Dictionary = audio.get("tracks")
	player.set_physics_process(false)
	check(tracks.outside.playing, "Exterior ambience")
	for file: String in ["keys","locked","unlock","open","shut","pursuit","omen","snow0","snow1","snow2","road0","road1","road2"]:
		var voice := audio.call("play_at",file,player.position,5.0,-70.0) as AudioStreamPlayer3D
		check(voice.stream is AudioStreamOggVorbis and voice.playing and voice.stream.get_length() > 0.2, file)
		await physics_frame
		voice.stop()
	view.get_node("Level/Yard/Entrance").call("interact",player)
	check(not tracks.outside.playing and tracks.stairwell.playing and tracks.underground.playing, "Transition")
	view.get_node("Monster").set("ai_enabled",false)
	player.position = Vector3(2,-3,2)
	for i in 110:
		await physics_frame
	check(tracks.underground.volume_db > tracks.stairwell.volume_db, "Cellar mix")
	for node: Node in main.find_children("*","AudioStreamPlayer",true,false) + main.find_children("*","AudioStreamPlayer3D",true,false):
		node.call("stop")
	for i in 6:
		await physics_frame
	OS.delay_msec(180)
	main.queue_free()
	await process_frame
	await process_frame
	print("Audio failures: ", failures)
	quit(1 if failures else 0)
