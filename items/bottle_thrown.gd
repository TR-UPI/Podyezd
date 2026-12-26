extends RigidBody3D
## Thrown bottle (I5). The player spawns it with a velocity; on the first hit it makes a noise of
## Tuning.NOISE_BOTTLE (audio/ plays the glass sound for that noise), bursts into shards and is gone.

const SHARD_COLOR: Color = Color(0.2, 0.45, 0.25)

var _broken: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	# Safety net: a bottle that never lands (thrown out of the level) still goes away.
	get_tree().create_timer(Tuning.BOTTLE_LIFETIME).timeout.connect(queue_free)


## Launch along `direction` at Tuning.BOTTLE_THROW_SPEED, keeping the thrower's own velocity.
func launch(direction: Vector3, carried: Vector3) -> void:
	linear_velocity = direction.normalized() * Tuning.BOTTLE_THROW_SPEED + carried
	angular_velocity = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 12.0


func _on_body_entered(body: Node) -> void:
	if _broken:
		return
	_broken = true
	if body.is_in_group(&"monster") and body.has_method(&"stun"):
		body.call(&"stun", Tuning.BOTTLE_STUN_TIME)
	# The "Noise" autoload is shadowed by the engine class Noise, so reach it by path.
	get_node("/root/Noise").call("emit", global_position, Tuning.NOISE_BOTTLE)
	_burst()
	queue_free()


## Short shard burst, parented to the level so it outlives the bottle.
func _burst() -> void:
	var shards := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.03, 0.03, 0.01)
	var material := StandardMaterial3D.new()
	material.albedo_color = SHARD_COLOR
	mesh.material = material
	shards.mesh = mesh
	shards.one_shot = true
	shards.amount = 14
	shards.lifetime = 0.7
	shards.explosiveness = 1.0
	shards.direction = Vector3.UP
	shards.spread = 80.0
	shards.initial_velocity_min = 1.0
	shards.initial_velocity_max = 2.5
	shards.gravity = Vector3(0.0, -9.8, 0.0)
	shards.finished.connect(shards.queue_free)
	get_parent().add_child(shards)
	shards.global_position = global_position
	shards.emitting = true
