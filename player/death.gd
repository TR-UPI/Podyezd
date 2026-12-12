class_name PlayerDeath
extends Node
## Death scare (AGENTS.md §1): a white flash, the camera snaps to the monster's face and keeps
## pushing in, shakes hard and drops frames while he screams, then the screen fades to black.
## Added to the player by play_death(); emits finished at the end.

signal finished

const SCREAM: AudioStream = preload("res://art/sounds/scream.wav")
const FACE_HEIGHT: float = 1.8  # look target when the monster has no face anchor

var _camera: Camera3D
var _anchor: Node3D
var _fallback: Vector3
var _from: Quaternion
var _start_fov: float
var _rest: Vector3
var _time: float = 0.0
var _dropout_left: float = 0.0  # seconds of the current black dropout
var _next_dropout: float = 0.0  # seconds until the next dropout may start
var _fade: ColorRect
var _scream: AudioStreamPlayer


func start(camera: Camera3D, monster: Node3D) -> void:
	_camera = camera
	_from = camera.global_basis.get_rotation_quaternion()
	_start_fov = camera.fov
	_rest = camera.position
	_fallback = monster.global_position + Vector3.UP * FACE_HEIGHT
	if monster.has_method(&"get_face_anchor"):
		_anchor = monster.call(&"get_face_anchor") as Node3D
	_build_fade()
	_scream = AudioStreamPlayer.new()
	_scream.stream = SCREAM
	add_child(_scream)
	_scream.play()


func _process(delta: float) -> void:
	if _camera == null:
		return
	_time += delta
	_aim()
	if _time < Tuning.SCARE_DURATION:
		var calm: float = 1.0 - 0.5 * _time / Tuning.SCARE_DURATION
		if _time < Tuning.SCARE_JOLT_TIME:
			calm *= 3.0
		var jitter := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0)
		_camera.position = _rest + _camera.basis * jitter * Tuning.SCARE_SHAKE * calm
		_flash(delta)
		return
	_camera.position = _rest
	var fade: float = (_time - Tuning.SCARE_DURATION) / Tuning.SCARE_FADE_DURATION
	_fade.color = Color(0.0, 0.0, 0.0, clampf(fade, 0.0, 1.0))
	# The scream has a 1 s tail recorded for the fade: it dies out together with the picture.
	_scream.volume_db = linear_to_db(maxf(1.0 - fade, 0.001))
	if fade >= 1.0:
		_scream.stop()
		set_process(false)
		finished.emit()


## Turns the camera towards the face over SCARE_TURN_TIME and narrows the FOV.
func _aim() -> void:
	var face: Vector3 = _anchor.global_position if is_instance_valid(_anchor) else _fallback
	var to_face: Vector3 = face - _camera.global_position
	var t: float = ease(minf(1.0, _time / Tuning.SCARE_TURN_TIME), 0.4)  # fast start, soft stop
	var lunge: float = clampf((_time - Tuning.SCARE_TURN_TIME) / Tuning.SCARE_DURATION, 0.0, 1.0)
	_camera.fov = lerpf(lerpf(_start_fov, Tuning.SCARE_FOV, t), Tuning.SCARE_LUNGE_FOV, lunge)
	if to_face.length_squared() < 0.0001:
		return
	var up: Vector3 = Vector3.FORWARD if absf(to_face.normalized().y) > 0.99 else Vector3.UP
	var target: Quaternion = Basis.looking_at(to_face, up).get_rotation_quaternion()
	_camera.global_basis = Basis(_from.slerp(target, t))


## White flash at the moment of capture, then random black dropout frames during the scream.
## Timed, so the effect does not depend on the frame rate.
func _flash(delta: float) -> void:
	if _time < Tuning.SCARE_FLASH_TIME:
		_fade.color = Color(1.0, 1.0, 1.0, 0.85 * (1.0 - _time / Tuning.SCARE_FLASH_TIME))
		return
	_dropout_left -= delta
	_next_dropout -= delta
	if _dropout_left <= 0.0 and _next_dropout <= 0.0:
		_dropout_left = Tuning.SCARE_DROPOUT_TIME
		_next_dropout = randf_range(Tuning.SCARE_DROPOUT_GAP_MIN, Tuning.SCARE_DROPOUT_GAP_MAX)
	_fade.color = Color(0.0, 0.0, 0.0, 1.0 if _dropout_left > 0.0 else 0.0)


## Black overlay drawn in the root viewport so it also covers the full-resolution HUD.
func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.custom_viewport = get_tree().root
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	add_child(layer)
	# Anchors would follow the 320x240 SubViewport this node lives in, not the root it draws in.
	_fade.position = Vector2.ZERO
	_fade.size = get_tree().root.get_visible_rect().size
