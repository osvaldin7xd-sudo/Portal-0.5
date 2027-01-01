class_name Dispenser
extends Node3D
## Solta um cubo do teto e repõe quando ele se perde.

var prism: bool = false
var automatic: bool = true
var cube: PhysicsCube
var portals: PortalManager


func _ready() -> void:
	add_child(LabBuilder.mesh(Vector3(0.9, 0.2, 0.9), Color(0.25, 0.27, 0.32)))
	add_child(LabBuilder.mesh(Vector3(0.7, 0.24, 0.7), Color(1.0, 0.72, 0.15), 0.3))
	if automatic:
		dispense.call_deferred()


func set_active(on: bool) -> void:
	if on:
		dispense()


## Cria o cubo, ou o traz de volta se já existir.
func dispense() -> void:
	var spawn: Vector3 = global_position + Vector3.DOWN * 0.5
	if is_instance_valid(cube):
		if cube.holder == null:
			cube.warp(spawn)
		return
	cube = PhysicsCube.new()
	cube.setup(prism)
	cube.portals = portals
	get_parent().add_child(cube)
	cube.global_position = spawn
	cube.home = cube.global_transform


func _physics_process(_delta: float) -> void:
	if is_instance_valid(cube) and cube.global_position.y < GameConfig.KILL_HEIGHT:
		cube.reset()
