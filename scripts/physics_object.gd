class_name PhysicsCube
extends RigidBody3D
## Cubo transportável. O cubo "prisma" redireciona feixes na direção para onde aponta.

const SIZE: float = 0.6

var prism: bool = false
var holder: PlayerController
var portals: PortalManager
var home: Transform3D
var _warp_to: Variant = null
var _target: Vector3
var _yaw: float = 0.0
var _cooldown: float = 0.0


func setup(is_prism: bool) -> void:
	prism = is_prism
	collision_layer = GameConfig.LAYER_CUBE
	collision_mask = GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE | GameConfig.LAYER_FIELD | GameConfig.LAYER_INTERACT
	can_sleep = false
	continuous_cd = true
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp = 1.0
	lock_rotation = prism
	var surface := PhysicsMaterial.new()
	surface.bounce = 0.15
	surface.friction = 0.7
	physics_material_override = surface
	var size := Vector3.ONE * SIZE
	add_child(LabBuilder.shape(size))
	add_child(LabBuilder.mesh(size, Color(0.55, 0.75, 0.95) if prism else Color(0.72, 0.72, 0.76)))
	if prism:
		var lens: MeshInstance3D = LabBuilder.mesh(Vector3(0.18, 0.18, 0.06), Color(1.0, 0.35, 0.3), 1.0)
		lens.position.z = -SIZE * 0.5 - 0.01
		add_child(lens)
	else:
		add_child(LabBuilder.mesh(Vector3(SIZE + 0.02, 0.1, SIZE + 0.02), Color(1.0, 0.72, 0.15), 0.3))


## Direção do feixe emitido pelo prisma, em passos de 45°.
func beam_direction() -> Vector3:
	var yaw: float = snappedf(global_rotation.y, PI / 4.0)
	return Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, yaw)


func pick_up(player: PlayerController) -> void:
	holder = player
	gravity_scale = 0.0
	add_collision_exception_with(player)


func release() -> void:
	if holder != null:
		remove_collision_exception_with(holder)
		linear_velocity = holder.velocity.limit_length(8.0)
	holder = null
	gravity_scale = 1.0


func hold(target: Vector3, yaw: float) -> void:
	_target = target
	_yaw = yaw


func warp(to: Vector3) -> void:
	_warp_to = to


func reset() -> void:
	release()
	_warp_to = home.origin


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_cooldown = maxf(_cooldown - state.step, 0.0)
	if _warp_to != null:
		state.transform = Transform3D(Basis.IDENTITY, _warp_to)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		_warp_to = null
		reset_physics_interpolation()
		return
	if holder != null:
		state.linear_velocity = ((_target - state.transform.origin) * 16.0).limit_length(14.0)
		state.angular_velocity = Vector3.ZERO
		state.transform = Transform3D(Basis(Vector3.UP, _yaw), state.transform.origin)
	else:
		_apply_surfaces(state)
	if portals != null and _cooldown <= 0.0:
		_cross(state)


func _cross(state: PhysicsDirectBodyState3D) -> void:
	var half: float = SIZE * 0.5
	var entry: int = portals.find_entry(state.transform.origin, state.linear_velocity, half, half, state.step * 2.0)
	if entry < 0 or holder != null:
		return
	var out: Dictionary = portals.exit_state(entry, state.transform.origin, state.linear_velocity, half, half, 3.0)
	var probe := BoxShape3D.new()
	probe.size = Vector3.ONE * (SIZE - 0.08)
	if not portals.is_free(out["position"], probe, GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE, [get_rid()]):
		return
	var turned: Basis = portals.mapping(entry).basis * state.transform.basis
	var yaw: float = turned.get_euler().y
	state.transform = Transform3D(Basis(Vector3.UP, yaw) if prism else turned.orthonormalized(), out["position"])
	state.linear_velocity = out["velocity"]
	_cooldown = GameConfig.PORTAL_COOLDOWN
	reset_physics_interpolation()
	portals.debug_text = "cubo %s→%s" % ["AB"[entry], "AB"[1 - entry]]


func _apply_surfaces(state: PhysicsDirectBodyState3D) -> void:
	var origin: Vector3 = state.transform.origin
	var tunnel: Dictionary = FieldEmitter.current_at(get_tree(), origin, state.linear_velocity)
	if not tunnel.is_empty():
		state.linear_velocity = tunnel["flow"]
		return
	match Gel.kind_at(get_tree(), origin + Vector3.DOWN * SIZE * 0.5):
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
