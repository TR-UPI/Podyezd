extends SceneTree
## U4 checks: brightness setting, first-launch calibration and the menu picture reading it.
## godot --headless --fixed-fps 60 --path . --script res://ui/test_settings.gd
## Backs up user://settings.cfg first and restores it at the end (or on the next run after a crash).
## Settings is loaded at run time: naming it here would compile it before the Strings autoload exists.

const BACKUP_SUFFIX: String = ".test_backup"

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func run() -> void:
	var settings = load("res://core/settings.gd")  # untyped: its static fields are read by name
	var real: String = ProjectSettings.globalize_path(settings.PATH)
	var backup: String = real + BACKUP_SUFFIX
	# A crashed earlier run left its backup behind: that is the player's file, put it back first.
	if FileAccess.file_exists(backup):
		DirAccess.rename_absolute(backup, real)
	var had_file: bool = FileAccess.file_exists(real)
	if had_file:
		DirAccess.copy_absolute(real, backup)

	# fx/exposure.gd reads the static field through the script resource, not the class name.
	settings.brightness = 1.3
	check(is_equal_approx(float(settings.get("brightness")), 1.3), "Script.get misses Settings.brightness")

	# Same gamma as fx/psx_post.gdshader: brighter setting lifts the dark figure, 1.0 leaves it alone.
	var calibration_script: Script = load("res://ui/calibration.gd")
	var dim: float = calibration_script.call("shade", Tuning.CALIBRATION_VISIBLE, 1.0)
	var lifted: float = calibration_script.call("shade", Tuning.CALIBRATION_VISIBLE, 1.5)
	check(is_equal_approx(dim, Tuning.CALIBRATION_VISIBLE) and lifted > dim, "Calibration gamma")

	# First launch: the menu opens calibration and hides its buttons.
	settings.brightness = 1.0
	settings.calibrated = false
	var menu: Control = (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await frames(3)
	var calibration: Control = menu.get_node("%Calibration")
	var buttons: Control = menu.get_node("%Buttons")
	check(calibration.visible and not buttons.visible, "Calibration not shown on first launch")

	# The slider drives the setting, and the backdrop's post-process follows within a frame.
	var slider: HSlider = calibration.get_node("%Slider")
	slider.value = 140.0
	check(is_equal_approx(settings.brightness, 1.4), "Slider does not set brightness")
	await frames(2)
	var post := (menu.get_node("%World") as SubViewportContainer).material as ShaderMaterial
	var applied: Variant = post.get_shader_parameter("brightness")
	print("Menu post brightness: ", applied)
	check(applied != null and is_equal_approx(float(applied), 1.4), "Menu picture ignores brightness")

	# Done: remembered, saved, menu back.
	calibration.call("close")
	check(settings.calibrated and buttons.visible and not calibration.visible, "Calibration did not close")
	var config := ConfigFile.new()
	check(config.load(settings.PATH) == OK and is_equal_approx(float(config.get_value(settings.SECTION, "brightness", 0.0)), 1.4)
			and bool(config.get_value(settings.SECTION, "calibrated", false)), "Brightness not saved")
	menu.queue_free()
	await frames(2)

	# A second menu does not ask again; the settings panel shows the saved value.
	menu = (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await frames(3)
	check(not menu.get_node("%Calibration").visible, "Calibration shown again")
	var panel: Control = menu.get_node("%Settings")
	panel.call("open")
	check(is_equal_approx((panel.get_node("%Brightness") as HSlider).value, 140.0), "Settings slider out of sync")
	menu.queue_free()
	await frames(2)

	# Out-of-range values from an edited file are clamped.
	config = ConfigFile.new()
	config.set_value(settings.SECTION, "brightness", 9.0)
	config.save(settings.PATH)
	settings.load_and_apply()
	check(is_equal_approx(settings.brightness, Tuning.BRIGHTNESS_MAX), "Brightness not clamped")

	if had_file:
		DirAccess.remove_absolute(real)
		DirAccess.rename_absolute(backup, real)
	else:
		DirAccess.remove_absolute(real)
	print("Settings failures: ", failures)
	quit(1 if failures else 0)
