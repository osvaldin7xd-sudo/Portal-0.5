class_name PresenceSensor
extends Area3D
## Liga enquanto o jogador estiver dentro da área.

signal state_changed(on: bool)

var on: bool = false
var latch: bool = true
var _size: Vector3


func setup(size: Vector3) -> void:
	collision_layer = 0
	collision_mask = GameConfig.LAYER_PLAYER
	_size = size
	add_child(LabBuilder.shape(size))


func _physics_process(_delta: float) -> void:
	var present: bool = false
	for body: Node3D in get_overlapping_bodies():
		# Ignora a posição antiga que a física ainda informa logo após um reinício.
		var local: Vector3 = to_local(body.global_position)
		if absf(local.x) <= _size.x * 0.5 + 0.5 and absf(local.z) <= _size.z * 0.5 + 0.5:
			present = true
	if present != on and (present or not latch):
		on = present
		state_changed.emit(on)
