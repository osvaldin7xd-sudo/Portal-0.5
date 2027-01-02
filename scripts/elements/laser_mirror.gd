class_name LaserMirror
extends StaticBody3D
## Espelho giratório: cada uso gira 22,5°.

const STEP: float = PI / 8.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT
	collision_mask = 0
	var size := Vector3(1.2, 1.2, 0.08)
	add_child(LabBuilder.shape(size))
	add_child(AssetLibrary.model("mirror"))


func interact() -> void:
	rotate_y(STEP)
