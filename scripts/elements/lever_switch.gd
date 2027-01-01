class_name LeverSwitch
extends StaticBody3D
## Interruptor acionado com o botão USAR.

signal state_changed(on: bool)

var on: bool = false
var _knob: MeshInstance3D


func _ready() -> void:
	collision_layer = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT
	collision_mask = 0
	var post: CollisionShape3D = LabBuilder.shape(Vector3(0.4, 1.1, 0.4))
	post.position.y = 0.55
	add_child(post)
	var base: MeshInstance3D = LabBuilder.mesh(Vector3(0.3, 1.0, 0.3), Color(0.25, 0.27, 0.32))
	base.position.y = 0.5
	add_child(base)
	_knob = LabBuilder.mesh(Vector3(0.4, 0.2, 0.4), Color(0.95, 0.35, 0.3), 0.6)
	_knob.position.y = 1.1
	add_child(_knob)


func interact() -> void:
	on = not on
	_knob.material_override = LabBuilder.material(Color(0.25, 0.88, 0.55) if on else Color(0.95, 0.35, 0.3), 0.6)
	state_changed.emit(on)
