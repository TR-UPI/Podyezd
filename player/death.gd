class_name PlayerDeath
extends Node
## Death scare (AGENTS.md §1): the camera snaps to the monster's face, shakes and screams,
## then the screen fades to black. Added to the player by play_death(); emits finished at the end.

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
		var jitter := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0)
		_camera.position = _rest + _camera.basis * jitter * Tuning.SCARE_SHAKE * calm
		return
	_camera.position = _rest
	_scream.stop()
	var fade: float = (_time - Tuning.SCARE_DURATION) / Tuning.SCARE_FADE_DURATION
	_fade.color.a = clampf(fade, 0.0, 1.0)
	if fade >= 1.0:
		set_process(false)
		finished.emit()


## Turns the camera towards the face over SCARE_TURN_TIME and narrows the FOV.
func _aim() -> void:
	var face: Vector3 = _anchor.global_position if is_instance_valid(_anchor) else _fallback
	var to_face: Vector3 = face - _camera.global_position
	var t: float = ease(minf(1.0, _time / Tuning.SCARE_TURN_TIME), 0.4)  # fast start, soft stop
	_camera.fov = lerpf(_start_fov, Tuning.SCARE_FOV, t)
	if to_face.length_squared() < 0.0001:
		return
	var up: Vector3 = Vector3.FORWARD if absf(to_face.normalized().y) > 0.99 else Vector3.UP
	var target: Quaternion = Basis.looking_at(to_face, up).get_rotation_quaternion()
	_camera.global_basis = Basis(_from.slerp(target, t))


## Black overlay drawn in the root viewport so it also covers the full-resolution HUD.
func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.custom_viewport = get_tree().root
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)
