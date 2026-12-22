extends SceneTree
## Unit and regression tests for pure core classes, B1/B2/B3 fixes, strings.json, and monster unstuck watchdog.
## godot --headless --fixed-fps 60 --path . --script res://docs/test_core.gd

var failures: int = 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func step_frames(n: int) -> void:
	for i in n:
		await physics_frame


func run() -> void:
	_test_stamina()
	await _test_hidden_recovery()
	_test_battery()
	_test_objectives()
	_test_strings()
	await _test_keypad_b2()
	await _test_monster_search_unstuck()
	print("Core failures: ", failures)
	quit(1 if failures else 0)


func _test_stamina() -> void:
	# Continuous sprint drains stamina to 0 and locks until STAMINA_RESUME_FRACTION.
	var s := Stamina.new()
	var dt: float = 1.0 / 60.0
	for i in 400:
		s.tick(dt, true)
	check(is_equal_approx(s.value, 0.0) and s.exhausted, "Stamina did not exhaust after full sprint")
	check(not s.tick(dt, true), "Exhausted stamina still allows sprint")

	# Regen delay (B1): 0.9s pause recovers nothing; after 1.5s recovery resumes.
	var d := Stamina.new()
	for i in 60:
		d.tick(dt, true)
	var after_sprint: float = d.value
	for i in 54:  # 0.9s < 1.0s delay
		d.tick(dt, false)
	check(is_equal_approx(d.value, after_sprint), "Stamina recovered before STAMINA_REGEN_DELAY")
	for i in 36:  # +0.6s => 1.5s total rest
		d.tick(dt, false)
	check(d.value > after_sprint, "Stamina did not recover after STAMINA_REGEN_DELAY")

	# Anti-spam (B1): 10 rapid Shift presses must spend at least as much as 1s continuous sprint.
	var cont := Stamina.new()
	for i in 60:
		cont.tick(dt, true)
	var spent_continuous: float = 1.0 - cont.value

	var spam := Stamina.new()
	for tap in 10:
		for i in 3:  # 0.05s sprint
			spam.tick(dt, true)
		for i in 3:  # 0.05s release
			spam.tick(dt, false)
	var spent_spam: float = 1.0 - spam.value
	check(spent_spam >= spent_continuous, "Shift spam spent less stamina (%.3f) than 1s sprint (%.3f)" % [spent_spam, spent_continuous])

	# Releasing below STAMINA_MIN_START_FRACTION locks sprint until STAMINA_RESUME_FRACTION.
	var low := Stamina.new()
	low.value = 0.12
	low.tick(dt, true)
	check(low.exhausted, "Sprint started below STAMINA_MIN_START_FRACTION without exhausting")
	low.value = 0.25
	low.tick(dt, false)
	check(low.exhausted, "Exhausted cleared before STAMINA_RESUME_FRACTION")
	low.value = 0.30
	low.tick(dt, false)
	check(not low.exhausted, "Exhausted did not clear at STAMINA_RESUME_FRACTION")


func _test_hidden_recovery() -> void:
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as CharacterBody3D
	root.add_child(player)
	await step_frames(2)
	var hide_spot := Node3D.new()
	root.add_child(hide_spot)
	player.call("hide_in", hide_spot)
	var stamina: Stamina = player.get("stamina")
	stamina.value = 0.4
	await step_frames(150)  # 2.5s at 60 FPS -> expected +2.5 * 0.5 / 8.0 = +0.15625
	check(stamina.value > 0.5 and stamina.value < 0.65, "Hidden stamina recovery out of range: %.3f" % stamina.value)
	player.queue_free()
	hide_spot.queue_free()
	await process_frame


func _test_battery() -> void:
	var b := Battery.new()
	check(is_equal_approx(b.fraction(), 1.0) and not b.is_empty() and not b.is_low(), "Battery initial state")
	b.drain(Tuning.FLASHLIGHT_CHARGE * 0.85)
	check(b.is_low() and not b.is_empty(), "Battery should be low below 20%")
	b.drain(Tuning.FLASHLIGHT_CHARGE)
	check(b.is_empty() and is_equal_approx(b.charge, 0.0), "Battery should be empty at 0")
	b.add()
	check(is_equal_approx(b.charge, Tuning.FLASHLIGHT_BATTERY_BONUS), "Battery add bonus")


func _test_objectives() -> void:
	var empty: Array[StringName] = []
	check(Objectives.current(empty, false, false) == &"obj_find_key", "Objective 1: find key")
	var with_key: Array[StringName] = [&"panel_key"]
	check(Objectives.current(with_key, false, false) == &"obj_find_fuse", "Objective 2: find fuse")
	var ready_power: Array[StringName] = [&"panel_key", &"fuse"]
	check(Objectives.current(ready_power, false, false) == &"obj_power_on", "Objective 3: power on")
	check(Objectives.current(ready_power, true, false) == &"obj_find_code", "Objective 4: find code")
	check(Objectives.current(ready_power, true, true) == &"obj_escape", "Objective 5: escape")


func _test_strings() -> void:
	var file := FileAccess.open("res://data/strings.json", FileAccess.READ)
	check(file != null, "Cannot open res://data/strings.json")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	check(parsed is Dictionary, "strings.json is not a Dictionary")
	if not (parsed is Dictionary):
		return
	var table: Dictionary = parsed
	for key: String in table.keys():
		var row: Variant = table[key]
		check(row is Dictionary, "strings.json entry '%s' is not a Dictionary" % key)
		if row is Dictionary:
			var d: Dictionary = row
			var ru: String = str(d.get("ru", ""))
			var en: String = str(d.get("en", ""))
			check(not ru.is_empty() and not en.is_empty(), "Missing translation for '%s' (ru='%s', en='%s')" % [key, ru, en])


func _test_keypad_b2() -> void:
	var game := root.get_node("Game")
	game.call("reset")
	var pad := (load("res://ui/keypad.tscn") as PackedScene).instantiate() as Control
	root.add_child(pad)
	await process_frame
	pad.call("open")
	var wrong: String = "%03d" % ((int(game.get("door_code")) + 1) % 1000)
	for ch in wrong:
		pad.call("press_digit", ch)
	pad.call("submit")
	# Immediately reopen and type new digits before ERROR_TIME (0.8s) elapses.
	pad.call("close")
	pad.call("open")
	pad.call("press_digit", "4")
	pad.call("press_digit", "2")
	await step_frames(57)  # 0.95s > 0.8s
	var entered: String = str(pad.get("entered"))
	check(entered == "42", "B2 regression: old error timer wiped new keypad digits ('%s')" % entered)
	pad.call("close")
	pad.queue_free()
	game.set("input_locked", false)
	await process_frame


func _test_monster_search_unstuck() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var view := main.get_node("World/SubViewport")
	var player := view.get_node("Player") as CharacterBody3D
	var tenant := view.get_node("Monster") as CharacterBody3D
	player.set_physics_process(false)
	await step_frames(5)
	view.get_node("Level/Yard/Entrance").call("interact", player)
	check(tenant.visible and bool(tenant.get("ai_enabled")), "Yard/Entrance did not wake Monster (_on_entered disconnected)")
	var closet := view.get_node("Level/Items/ClosetCellar").get_child(0)
	player.call("hide_in", closet)
	tenant.global_position = Vector3(-2.5, 0.05, -0.1)
	tenant.velocity = Vector3.ZERO
	tenant.set("heard", Vector3.INF)
	# Force SEARCH toward an unreachable spot outside the west wall.
	tenant.get("brain").call("go", &"SEARCH", Vector3(-9.5, 0.05, 3.8))
	var recovered: bool = false
	for i in 720:  # up to 12s (STUCK_LIMIT 1.6s + SEARCH wait 8.0s)
		await physics_frame
		if tenant.call("get_state") == &"PATROL":
			recovered = true
			break
	check(recovered, "Monster remained frozen in %s instead of returning to PATROL" % tenant.call("get_state"))
	tenant.set("ai_enabled", false)
	main.process_mode = Node.PROCESS_MODE_DISABLED
	main.queue_free()
	await process_frame
	await process_frame
