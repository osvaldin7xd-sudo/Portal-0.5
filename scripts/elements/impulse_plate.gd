class_name ImpulsePlate
extends Area3D
## Placa de impulso: lança jogador ou cubo até um ponto, por uma trajetória balística.

var target: Vector3
var flight_time: float = 1.1


func setup(to: Vector3, seconds: float) -> void:
	target = to
	flight_time = seconds
	collision_layer = 0
	collision_mask = GameConfig.LAYER_PLAYER | GameConfig.LAYER_CUBE | GameConfig.LAYER_PROP
	var shape: CollisionShape3D = LabBuilder.shape(Vector3(1.1, 0.4, 1.1))
	shape.position.y = 0.2
	add_child(shape)
	add_child(AssetLibrary.model("impulse_plate"))
	body_entered.connect(_launch)


func velocity_from(start: Vector3) -> Vector3:
	var drop: Vector3 = target - start
	var result: Vector3 = drop / flight_time
	result.y += 0.5 * GameConfig.gravity * flight_time
	return result


func _launch(body: Node3D) -> void:
	if global_position.distance_to(body.global_position) > 2.0:
		return
	var from: Vector3 = Vector3(global_position.x, body.global_position.y, global_position.z)
	if body is PlayerController:
		var player := body as PlayerController
		player.global_position.x = from.x
		player.global_position.z = from.z
		player.launch(velocity_from(from))
	elif body is PhysicsProp and (body as PhysicsProp).holder == null:
		var item := body as PhysicsProp
		item.set_deferred("linear_velocity", velocity_from(item.global_position))
