extends StaticBody3D
## One decoder feeds the CRT. A seated viewer watches one rotation of the channels.
const CHANNELS := [
	preload("res://art/television/channel_1.ogv"),
	preload("res://art/television/channel_2.ogv"),
	preload("res://art/television/channel_3.ogv")
]
var movie := VideoStreamPlayer.new()
var screen := MeshInstance3D.new()
var spill := OmniLight3D.new()
var number := Label3D.new()
var player: Node3D
var channel := 0
var powered := false
var watching := false
var remaining := 0
var display_time := 0.0

func _ready() -> void:
	add_to_group(&"interactable")
	collision_layer = 8
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.13, 0.83, 0.67)
	shape.shape = box
	shape.position.z = 0.035
	add_child(shape)
	movie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	movie.expand = true
	movie.position = Vector2(-8, -8)
	movie.size = Vector2.ONE
	movie.volume_db = -80.0
	add_child(movie)
	movie.finished.connect(_finished)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.54)
	var crt := ShaderMaterial.new()
	crt.shader = preload("res://world/broadcast.gdshader")
	quad.material = crt
	screen.mesh = quad
	screen.position = Vector3(-0.1, 0, 0.37)
	add_child(screen)
	number.position = Vector3(0.17, 0.19, 0.374)
	number.pixel_size = 0.0018
	number.font_size = 40
	number.modulate = Color("a4ffad")
	number.outline_size = 7
	add_child(number)
	spill.light_color = Color(0.44, 0.67, 1.0)
	spill.omni_range = 4.3
	spill.position = Vector3(-0.1, 0, 0.69)
	add_child(spill)
	power_off()

func get_prompt() -> StringName:
	return &"tv_next" if powered else &"tv_on"

func interact(_actor: Node) -> void:
	if powered:
		channel = (channel + 1) % CHANNELS.size()
	_play()

func watch(active: bool) -> void:
	watching = active
	if active:
		remaining = CHANNELS.size()
		if not powered:
			_play()
	else:
		power_off()

func power_off() -> void:
	powered = false
	movie.stop()
	screen.hide()
	spill.hide()
	number.hide()
	set_process(false)

func _play() -> void:
	player = get_tree().get_first_node_in_group(&"player") as Node3D
	powered = true
	movie.stop()
	movie.stream = CHANNELS[channel]
	movie.play()
	var crt := screen.mesh.material as ShaderMaterial
	crt.set_shader_parameter("broadcast", movie.get_video_texture())
	number.text = "%02d" % (channel + 1)
	display_time = 2.0
	number.show()
	screen.show()
	spill.show()
	set_process(true)

func _finished() -> void:
	channel = (channel + 1) % CHANNELS.size()
	if watching:
		remaining -= 1
		if remaining <= 0:
			power_off()
			return
	_play()

func _process(delta: float) -> void:
	display_time -= delta
	number.visible = display_time > 0.0
	spill.light_energy = 0.48 + 0.07 * sin(movie.stream_position * 31.0)
	if is_instance_valid(player):
		var distance := global_position.distance_to(player.global_position)
		var gain := 1.0 - smoothstep(1.3, 7.0, distance)
		if absf(player.global_position.y + 1.2 - global_position.y) > 2.0:
			gain *= 0.06
		movie.volume_db = -11.0 + linear_to_db(maxf(gain, 0.0001))
