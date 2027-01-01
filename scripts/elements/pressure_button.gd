class_name PressureButton
extends Node3D
## Botão de pressão: fica ligado enquanto um cubo ou o jogador estiver em cima.

signal state_changed(on: bool)

var on: bool = false
var _area: Area3D
var _cap: MeshInstance3D


func _ready() -> void:
	add_child(LabBuilder.mesh(Vector3(1.5, 0.04, 1.5), Color(0.2, 0.22, 0.26)))
	_cap = LabBuilder.mesh(Vector3(1.0, 0.05, 1.0), Color(0.9, 0.3, 0.25), 0.4)
	_cap.position.y = 0.04
	add_child(_cap)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = GameConfig.LAYER_PLAYER | GameConfig.LAYER_CUBE
	var shape: CollisionShape3D = LabBuilder.shape(Vector3(0.9, 0.3, 0.9))
	shape.position.y = 0.15
	_area.add_child(shape)
	add_child(_area)


func _physics_process(_delta: float) -> void:
	var pressed: bool = false
	for body: Node3D in _area.get_overlapping_bodies():
		if not (body is PhysicsCube and (body as PhysicsCube).holder != null):
			pressed = true
	if pressed != on:
		on = pressed
		_cap.position.y = 0.015 if on else 0.04
		_cap.material_override = LabBuilder.material(Color(0.25, 0.88, 0.55) if on else Color(0.9, 0.3, 0.25), 0.4)
		state_changed.emit(on)
