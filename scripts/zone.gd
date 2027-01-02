class_name Zone
extends Node3D
## Um trecho de instalação. Vai de z = 0 até z = -length (coordenadas locais).
## Reiniciar a sala = destruir a zona e montá-la de novo.

const WALL := "wall"
const FLOOR := "floor"
const PANEL := "portal_panel"
const BLOCK := "concrete"
## Altura do teto (a maior subida do jogo passa pouco de 9 m).
const CEILING: float = 10.0
const EDGE := Color(1.0, 0.72, 0.15)
const LIGHT := Color(0.7, 0.9, 1.0)

var index: int = 0
var length: float = 20.0
var title: String = ""
var hint: String = ""
var start: Vector3 = Vector3(0.0, 0.05, -1.5)
var portals: PortalManager
var player: PlayerController
var exit_reached: bool = false
var builder := LabBuilder.new()
## Porta no fim da zona: fechada, ela esconde a zona seguinte.
var exit_door: Door


func block(center: Vector3, size: Vector3, surface: String = BLOCK) -> void:
	builder.add(self, center, size, AssetLibrary.material(surface))


func strip(center: Vector3, size: Vector3, color: Color = EDGE, glow: float = 0.5) -> void:
	builder.add(self, center, size, LabBuilder.material(color, glow), false)


## Piso de z_from até z_to (valores negativos), com o topo em "top".
func floor_part(z_from: float, z_to: float, top: float = 0.0, x_from: float = -7.0, x_to: float = 7.0) -> void:
	block(Vector3((x_from + x_to) * 0.5, top - 0.5, (z_from + z_to) * 0.5),
		Vector3(x_to - x_from, 1.0, z_from - z_to), FLOOR)


## Faixas de aviso nas duas bordas de um vão.
func pit_marks(z_near: float, z_far: float, top_near: float = 0.0, top_far: float = 0.0) -> void:
	strip(Vector3(0, top_near + 0.006, z_near + 0.15), Vector3(14, 0.012, 0.3))
	strip(Vector3(0, top_far + 0.006, z_far - 0.15), Vector3(14, 0.012, 0.3))


## Superfície que aceita fendas (painel claro). Fica em um corpo separado.
func panel(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = GameConfig.LAYER_WORLD
	body.collision_mask = 0
	body.set_meta("portalable", true)
	body.add_child(LabBuilder.shape(size))
	var mesh_builder := LabBuilder.new()
	mesh_builder.add(body, Vector3.ZERO, size, AssetLibrary.material(PANEL), false)
	mesh_builder.commit(body)
	add_child(body)
	return body


## Paredes laterais, iluminação e, se pedido, a parede do fim com um vão de porta.
func shell(door_x: float = 0.0, with_door_wall: bool = true) -> void:
	for side: float in [-1.0, 1.0]:
		block(Vector3(side * 7.5, 2.0, -length * 0.5), Vector3(1.0, 20.0, length), WALL)
		var z: float = 3.0
		while z < length:
			strip(Vector3(side * 6.99, 8.0, -z), Vector3(0.02, 0.18, 3.0), LIGHT, 1.5)
			z += 7.0
	if index == 0:
		block(Vector3(0, 2.0, 0.5), Vector3(16, 20, 1.0), WALL)
	if with_door_wall:
		door_wall(-length + 0.25, door_x)
	block(Vector3(0, CEILING + 0.5, -length * 0.5), Vector3(16, 1.0, length), "ceiling")
	_lamps()


## Luminárias no teto, cada uma com uma luz de verdade (desligada na qualidade Baixa).
func _lamps() -> void:
	var count: int = maxi(2, roundi(length / 9.0))
	for i: int in count:
		var at := Vector3(0.0, CEILING, -(i + 0.5) * length / count)
		_place(AssetLibrary.model("lamp", 0.0, 22.0), at)
		var light := OmniLight3D.new()
		light.omni_range = 15.0
		light.omni_attenuation = 0.35
		light.light_energy = 1.5
		light.light_color = Color(0.96, 0.97, 1.0)
		light.add_to_group("lamp_lights")
		light.visible = int(SaveManager.get_value("quality")) > 0
		_place(light, at + Vector3(0, -0.8, 0))


## Objeto solto apoiado em "at" (ponto no chão).
func prop(kind: String, at: Vector3, yaw: float = 0.0) -> PhysicsProp:
	var node: PhysicsProp = PhysicsProp.create(kind)
	node.portals = portals
	node.rotation.y = yaw
	node.position = at + Vector3(0.0, node.half.y + 0.002, 0.0)
	add_child(node)
	node.home = node.global_transform
	node.sleeping = true
	return node


## Posto de trabalho: mesa, cadeira, monitor, teclado e caneca. A cadeira fica no
## lado +Z local da mesa (yaw -90° encosta na parede direita; +90°, na esquerda).
func desk(at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	prop("table", at, yaw)
	prop("chair", at + turn * Vector3(0.05, 0.0, 0.62), yaw + 0.15)
	var top: Vector3 = at + Vector3(0.0, 0.752, 0.0)
	prop("monitor", top + turn * Vector3(-0.08, 0.0, -0.14), yaw + PI)
	prop("keyboard", top + turn * Vector3(-0.08, 0.0, 0.16), yaw)
	prop("mug", top + turn * Vector3(0.46, 0.0, 0.08), yaw + 0.6)


## Parede divisória com abertura de 2,4 x 3 m em door_x.
func door_wall(z: float, door_x: float, base_y: float = 0.0) -> void:
	var left: float = door_x - 1.2 + 8.0
	var right: float = 8.0 - (door_x + 1.2)
	block(Vector3(-8.0 + left * 0.5, 2.0, z), Vector3(left, 20.0, 0.5), WALL)
	block(Vector3(8.0 - right * 0.5, 2.0, z), Vector3(right, 20.0, 0.5), WALL)
	block(Vector3(door_x, base_y + 7.5, z), Vector3(2.4, 9.0, 0.5), WALL)
	block(Vector3(door_x, (base_y - 8.0) * 0.5, z), Vector3(2.4, base_y + 8.0, 0.5), WALL)
	strip(Vector3(door_x, base_y + 3.1, z + 0.26), Vector3(2.6, 0.1, 0.02))


func _place(node: Node3D, at: Vector3) -> Node3D:
	node.position = at
	add_child(node)
	return node


func door(x: float, z: float, base_y: float = 0.0) -> Door:
	exit_door = _place(Door.new(), Vector3(x, base_y + Door.HEIGHT * 0.5, z)) as Door
	return exit_door


func button(at: Vector3) -> PressureButton:
	return _place(PressureButton.new(), at) as PressureButton


func lever(at: Vector3) -> LeverSwitch:
	return _place(LeverSwitch.new(), at) as LeverSwitch


func sensor(center: Vector3, size: Vector3) -> PresenceSensor:
	var node := PresenceSensor.new()
	node.setup(size)
	return _place(node, center) as PresenceSensor


func dispenser(at: Vector3, prism: bool = false, automatic: bool = true) -> Dispenser:
	var node := Dispenser.new()
	node.prism = prism
	node.automatic = automatic
	node.portals = portals
	return _place(node, at) as Dispenser


func laser(at: Vector3, direction: Vector3) -> LaserEmitter:
	var node := LaserEmitter.new()
	node.setup(direction)
	node.portals = portals
	return _place(node, at) as LaserEmitter


## "front" é a direção para onde a face do receptor aponta.
func receiver(at: Vector3, front: Vector3) -> LaserReceiver:
	var node := LaserReceiver.new()
	node.rotation.y = atan2(front.x, front.z)
	return _place(node, at) as LaserReceiver


func mirror(at: Vector3, yaw: float) -> LaserMirror:
	var node := LaserMirror.new()
	node.rotation.y = yaw
	return _place(node, at) as LaserMirror


func field(is_tunnel: bool, at: Vector3, direction: Vector3, max_length: float) -> FieldEmitter:
	var node := FieldEmitter.new()
	node.setup(is_tunnel, direction, max_length)
	node.portals = portals
	return _place(node, at) as FieldEmitter


func impulse(at: Vector3, target_local: Vector3, seconds: float) -> ImpulsePlate:
	var node := ImpulsePlate.new()
	node.setup(position + target_local, seconds)
	return _place(node, at) as ImpulsePlate


func gel(kind: String, at: Vector3, area: Vector2) -> Gel:
	var node := Gel.new()
	node.setup(kind, area)
	return _place(node, at) as Gel


func grill(center: Vector3, size: Vector3) -> BarrierGrill:
	var node := BarrierGrill.new()
	node.setup(size)
	node.passed.connect(_on_grill)
	return _place(node, center) as BarrierGrill


func mover(a: Vector3, b: Vector3, size: Vector3) -> MoverPlatform:
	var node := MoverPlatform.new()
	node.setup(a, b, size)
	add_child(node)
	return node


func sentinel(at: Vector3, facing: Vector3) -> Sentinel:
	var node := Sentinel.new()
	node.player = player
	node.rotation.y = atan2(-facing.x, -facing.z)
	return _place(node, at) as Sentinel


func exit_pad(at: Vector3) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = GameConfig.LAYER_PLAYER
	var shape: CollisionShape3D = LabBuilder.shape(Vector3(2.4, 1.0, 2.0))
	shape.position.y = 0.5
	area.add_child(shape)
	area.add_child(LabBuilder.mesh(Vector3(2.4, 0.03, 2.0), Color(0.25, 0.88, 0.55), 0.9))
	# A posição é conferida porque, logo após um reinício, a física ainda pode
	# informar o lugar antigo do jogador.
	area.body_entered.connect(func(body: Node3D) -> void:
		if area.global_position.distance_to(body.global_position) < 3.0:
			exit_reached = true)
	_place(area, at)
	return area


func _on_grill(body: Node3D) -> void:
	if body is PlayerController:
		(body as PlayerController).drop()
		portals.clear()
	elif body is PhysicsProp:
		(body as PhysicsProp).reset()


func finish_build() -> void:
	builder.commit(self)
