class_name BarrierGrill
extends Area3D
## Barreira de segurança: fecha as fendas de quem passa, devolve objetos ao início
## e bloqueia disparos.

signal passed(body: Node3D)


func setup(size: Vector3) -> void:
	collision_layer = GameConfig.LAYER_GRILL
	collision_mask = GameConfig.LAYER_PLAYER | GameConfig.LAYER_CUBE | GameConfig.LAYER_PROP
	add_child(LabBuilder.shape(size))
	add_child(LabBuilder.mesh(Vector3(size.x, size.y, 0.02), Color(0.5, 0.8, 1.0, 0.18), 0.7))
	body_entered.connect(func(body: Node3D) -> void: passed.emit(body))
