class_name PhysicsCube
extends PhysicsProp
## Cubo de teste: pressiona botões. O cubo "prisma" redireciona feixes na direção
## para onde aponta.

const SIZE: float = 0.6
const MASS: float = 20.0

var prism: bool = false


func setup(is_prism: bool) -> void:
	prism = is_prism
	configure(MASS, 0.15, 0.7)
	collision_layer = GameConfig.LAYER_CUBE
	half = Vector3.ONE * SIZE * 0.5
	_sleeps = false
	can_sleep = false
	angular_damp = 1.0
	lock_rotation = prism
	add_child(LabBuilder.shape(Vector3.ONE * SIZE))
	add_child(AssetLibrary.model("cube_prism" if prism else "cube"))


## Direção do feixe emitido pelo prisma, em passos de 45°.
func beam_direction() -> Vector3:
	var yaw: float = snappedf(global_rotation.y, PI / 4.0)
	return Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, yaw)


# O cubo sempre fica em pé e alinhado com quem o carrega.
func _carry_basis(_player: PlayerController) -> Basis:
	return Basis.IDENTITY
