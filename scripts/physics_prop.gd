class_name PhysicsProp
extends RigidBody3D
## Objeto físico no estilo Source: tem massa, é empurrado, carregado (até 35 kg),
## arremessado, atravessa as fendas e reage a correntes, géis e placas de impulso.

const CARRY_LIMIT: float = 35.0
const THROW_IMPULSE: float = 130.0
const THROW_MAX_SPEED: float = 13.0

## tipo: massa em kg e caixas de colisão [centro, tamanho]. Vazio = cilindro.
const KINDS: Dictionary = {
	"chair": {"mass": 8.0, "boxes": [
		[Vector3(0, 0.01, 0), Vector3(0.48, 0.07, 0.47)],
		[Vector3(0, 0.31, 0.215), Vector3(0.48, 0.26, 0.06)],
		[Vector3(-0.2, -0.235, -0.2), Vector3(0.05, 0.43, 0.05)],
		[Vector3(0.2, -0.235, -0.2), Vector3(0.05, 0.43, 0.05)],
		[Vector3(-0.2, -0.235, 0.2), Vector3(0.05, 0.43, 0.05)],
		[Vector3(0.2, -0.235, 0.2), Vector3(0.05, 0.43, 0.05)]]},
	"table": {"mass": 42.0, "boxes": [
		[Vector3(0, 0.35, 0), Vector3(1.4, 0.05, 0.7)],
		[Vector3(-0.64, -0.025, -0.29), Vector3(0.05, 0.7, 0.05)],
		[Vector3(0.64, -0.025, -0.29), Vector3(0.05, 0.7, 0.05)],
		[Vector3(-0.64, -0.025, 0.29), Vector3(0.05, 0.7, 0.05)],
		[Vector3(0.64, -0.025, 0.29), Vector3(0.05, 0.7, 0.05)]]},
	"monitor": {"mass": 5.0, "boxes": [
		[Vector3(0, -0.2, 0), Vector3(0.22, 0.02, 0.18)],
		[Vector3(0, 0.04, 0), Vector3(0.56, 0.34, 0.06)]]},
	"keyboard": {"mass": 1.0, "boxes": [[Vector3(0, -0.002, 0), Vector3(0.44, 0.034, 0.16)]]},
	"mug": {"mass": 0.4, "boxes": [[Vector3(0, 0, 0), Vector3(0.09, 0.1, 0.09)]]},
	"crate": {"mass": 12.0, "boxes": [[Vector3(0, 0, 0), Vector3(0.5, 0.5, 0.5)]]},
	"barrel": {"mass": 30.0, "boxes": []},
	"cabinet": {"mass": 55.0, "boxes": [[Vector3(0, 0, 0), Vector3(0.5, 1.1, 0.54)]]},
}
const BARREL_RADIUS: float = 0.29
const BARREL_HEIGHT: float = 0.9

var holder: PlayerController
var portals: PortalManager
var home: Transform3D
## Metade do tamanho, no espaço do objeto.
var half: Vector3 = Vector3.ONE * 0.3
var _warp_to: Variant = null
var _target: Vector3
var _yaw: float = 0.0
var _cooldown: float = 0.0
var _carry: Basis = Basis.IDENTITY
var _sleeps: bool = true


static func create(kind: String) -> PhysicsProp:
	var data: Dictionary = KINDS[kind]
	var item := PhysicsProp.new()
	item.configure(data["mass"], 0.2, 0.65)
	item.set_meta("kind", kind)
	if (data["boxes"] as Array).is_empty():
		var collision := CollisionShape3D.new()
		var cylinder := CylinderShape3D.new()
		cylinder.radius = BARREL_RADIUS
		cylinder.height = BARREL_HEIGHT
		collision.shape = cylinder
		item.add_child(collision)
		item.half = Vector3(BARREL_RADIUS, BARREL_HEIGHT * 0.5, BARREL_RADIUS)
	else:
		var extent := Vector3.ZERO
		for box: Array in data["boxes"]:
			var collision: CollisionShape3D = LabBuilder.shape(box[1])
			collision.position = box[0]
			(collision.shape as BoxShape3D).margin = 0.004
			item.add_child(collision)
			extent = extent.max((box[0] as Vector3).abs() + (box[1] as Vector3) * 0.5)
		item.half = extent
	item.add_child(AssetLibrary.model(kind, AssetLibrary.FAR_LIMIT))
	return item


func configure(mass_kg: float, bounce: float, friction: float) -> void:
	mass = mass_kg
	collision_layer = GameConfig.LAYER_PROP
	collision_mask = GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE | GameConfig.LAYER_PROP \
		| GameConfig.LAYER_FIELD | GameConfig.LAYER_INTERACT
	continuous_cd = true
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 0.6
	var surface := PhysicsMaterial.new()
	surface.bounce = bounce
	surface.friction = friction
	physics_material_override = surface
	add_to_group("props")


func can_carry() -> bool:
	return mass <= CARRY_LIMIT


func pick_up(player: PlayerController) -> void:
	holder = player
	_carry = _carry_basis(player)
	_target = global_position
	_yaw = player.rotation.y
	gravity_scale = 0.0
	can_sleep = false
	sleeping = false
	add_collision_exception_with(player)


# Mantém a orientação que o objeto tinha em relação a quem o pegou.
func _carry_basis(player: PlayerController) -> Basis:
	return Basis(Vector3.UP, -player.rotation.y) * global_transform.basis.orthonormalized()


func release() -> void:
	if holder != null:
		remove_collision_exception_with(holder)
		linear_velocity = holder.velocity.limit_length(8.0)
	holder = null
	gravity_scale = 1.0
	can_sleep = _sleeps


## Arremesso: objetos leves saem mais rápido.
func throw(direction: Vector3) -> void:
	var base: Vector3 = holder.velocity.limit_length(8.0) if holder != null else Vector3.ZERO
	release()
	linear_velocity = base + direction.normalized() * minf(THROW_MAX_SPEED, THROW_IMPULSE / mass)
	angular_velocity = Vector3(1.5, 0.5, 0.8) if not lock_rotation else Vector3.ZERO


func hold(target: Vector3, yaw: float) -> void:
	_target = target
	_yaw = yaw


func warp(to: Vector3) -> void:
	_warp_to = to
	sleeping = false


func reset() -> void:
	release()
	warp(home.origin)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_cooldown = maxf(_cooldown - state.step, 0.0)
	if holder == null and state.transform.origin.y < GameConfig.KILL_HEIGHT and _warp_to == null:
		_warp_to = home.origin
	if _warp_to != null:
		state.transform = Transform3D(home.basis, _warp_to)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_warp_to = null
		reset_physics_interpolation()
		return
	if holder != null:
		state.linear_velocity = ((_target - state.transform.origin) * 16.0).limit_length(14.0)
		state.angular_velocity = Vector3.ZERO
		state.transform = Transform3D(Basis(Vector3.UP, _yaw) * _carry, state.transform.origin)
	else:
		_apply_surfaces(state)
		if portals != null and _cooldown <= 0.0:
			_cross(state)


# Meio tamanho alinhado aos eixos do mundo, com a rotação atual.
func _world_half(basis: Basis) -> Vector3:
	return basis.x.abs() * half.x + basis.y.abs() * half.y + basis.z.abs() * half.z


func _cross(state: PhysicsDirectBodyState3D) -> void:
	var size: Vector3 = _world_half(state.transform.basis)
	var radius: float = maxf(size.x, size.z)
	if radius > GameConfig.PORTAL_HALF_WIDTH - 0.03:
		return
	var entry: int = portals.find_entry(state.transform.origin, state.linear_velocity, radius, size.y, state.step * 2.0)
	if entry < 0:
		return
	var out: Dictionary = portals.exit_state(entry, state.transform.origin, state.linear_velocity, radius, size.y, 3.0)
	var probe := BoxShape3D.new()
	var narrow: float = maxf(minf(size.x, size.z) * 2.0 - 0.08, 0.04)
	probe.size = Vector3(narrow, maxf(size.y * 2.0 - 0.08, 0.04), narrow)
	if not portals.is_free(out["position"], probe, GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE, [get_rid()]):
		return
	var turned: Basis = (portals.mapping(entry).basis * state.transform.basis).orthonormalized()
	if lock_rotation:
		turned = Basis(Vector3.UP, turned.get_euler().y)
	state.transform = Transform3D(turned, out["position"])
	state.angular_velocity = portals.mapping(entry).basis * state.angular_velocity
	state.linear_velocity = out["velocity"]
	_cooldown = GameConfig.PORTAL_COOLDOWN
	reset_physics_interpolation()
	portals.debug_text = "objeto %s→%s" % ["AB"[entry], "AB"[1 - entry]]


func _apply_surfaces(state: PhysicsDirectBodyState3D) -> void:
	var origin: Vector3 = state.transform.origin
	var tunnel: Dictionary = FieldEmitter.current_at(get_tree(), origin, state.linear_velocity)
	if not tunnel.is_empty():
		state.linear_velocity = tunnel["flow"]
		return
	match Gel.kind_at(get_tree(), origin + Vector3.DOWN * _world_half(state.transform.basis).y):
		"repulsao":
			if state.linear_velocity.y < 1.0:
				state.linear_velocity.y = GameConfig.GEL_BOUNCE * 0.8
		"aceleracao":
			var flat := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
			if flat.length() > 0.3 and flat.length() < 10.0:
				state.linear_velocity += flat.normalized() * 20.0 * state.step
		"aderencia":
			state.linear_velocity.x *= 0.85
			state.linear_velocity.z *= 0.85
