class_name LaserMirror
extends StaticBody3D
## Espelho giratório: cada uso gira 22,5°.

const STEP: float = PI / 8.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT
	collision_mask = 0
	var size := Vector3(1.2, 1.2, 0.08)
	add_child(LabBuilder.shape(size))
	add_child(LabBuilder.mesh(size, Color(0.75, 0.9, 1.0), 0.35))
	add_child(LabBuilder.mesh(Vector3(1.3, 0.1, 0.14), Color(1.0, 0.72, 0.15), 0.4))


func interact() -> void:
	rotate_y(STEP)
