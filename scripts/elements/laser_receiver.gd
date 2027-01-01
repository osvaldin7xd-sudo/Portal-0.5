class_name LaserReceiver
extends StaticBody3D
## Receptor: só liga se o feixe chegar pela face da frente (eixo +Z local).

signal state_changed(on: bool)

var on: bool = false
var _lit: bool = false
var _eye: MeshInstance3D


func _ready() -> void:
	collision_layer = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT
	collision_mask = 0
	process_physics_priority = 10
	var size := Vector3(2.0, 0.8, 0.3)
	add_child(LabBuilder.shape(size))
	add_child(LabBuilder.mesh(size, Color(0.2, 0.22, 0.26)))
	_eye = LabBuilder.mesh(Vector3(1.6, 0.3, 0.04), Color(0.5, 0.18, 0.18), 0.4)
	_eye.position.z = 0.16
	add_child(_eye)


func light(beam: Vector3) -> void:
	if beam.dot(-global_transform.basis.z) > 0.6:
		_lit = true


func _physics_process(_delta: float) -> void:
	if _lit != on:
		on = _lit
		_eye.material_override = LabBuilder.material(Color(0.3, 1.0, 0.55) if on else Color(0.5, 0.18, 0.18), 1.5 if on else 0.4)
		state_changed.emit(on)
	_lit = false
