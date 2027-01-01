class_name Sentinel
extends StaticBody3D
## Obstáculo robótico: vigia um cone, alerta e depois dispara. Cubos bloqueiam a visão;
## um cubo arremessado ou um circuito o desativa.

enum State { IDLE, ALERT, FIRING, DISABLED }

const RANGE: float = 9.0
const HALF_ANGLE: float = 0.61
const WARNING: float = 0.8
const EYE: Vector3 = Vector3(0.0, 1.2, 0.0)

var state: State = State.IDLE
var player: PlayerController
var _timer: float = 0.0
var _lamp: MeshInstance3D
var _beam: MeshInstance3D


func _ready() -> void:
	collision_layer = GameConfig.LAYER_WORLD
	collision_mask = 0
	var shape: CollisionShape3D = LabBuilder.shape(Vector3(0.6, 1.3, 0.6))
	shape.position.y = 0.65
	add_child(shape)
	var legs: MeshInstance3D = LabBuilder.mesh(Vector3(0.18, 0.9, 0.18), Color(0.2, 0.22, 0.26))
	legs.position.y = 0.45
	add_child(legs)
	var head: MeshInstance3D = LabBuilder.mesh(Vector3(0.6, 0.45, 0.5), Color(0.9, 0.9, 0.92))
	head.position.y = EYE.y
	add_child(head)
	_lamp = LabBuilder.mesh(Vector3(0.2, 0.2, 0.05), Color(0.3, 0.8, 1.0), 1.2)
	_lamp.position = EYE + Vector3(0, 0, -0.27)
	add_child(_lamp)
	_beam = LabBuilder.mesh(Vector3(0.03, 0.03, 1.0), Color(1.0, 0.2, 0.2), 2.0)
	_beam.top_level = true
	_beam.visible = false
	add_child(_beam)


func set_active(on: bool) -> void:
	_set_state(State.IDLE if on else State.DISABLED)


func sees_player() -> bool:
	if player == null:
		return false
	var eye: Vector3 = global_transform * EYE
	var to: Vector3 = player.global_position + Vector3(0, 0.9, 0) - eye
	if to.length() > RANGE or (-global_transform.basis.z).angle_to(Vector3(to.x, 0, to.z)) > HALF_ANGLE:
		return false
	var query := PhysicsRayQueryParameters3D.create(eye, eye + to, GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _physics_process(delta: float) -> void:
	if state == State.DISABLED:
		return
	for node: Node in get_parent().get_children():
		var cube := node as PhysicsCube
		if cube != null and cube.holder == null and cube.linear_velocity.length() > 2.0 \
				and cube.global_position.distance_to(global_transform * EYE) < 0.9:
			_set_state(State.DISABLED)
			return
	if not sees_player():
		_set_state(State.IDLE)
		return
	if state == State.IDLE:
		_set_state(State.ALERT)
	elif state == State.ALERT:
		_timer += delta
		if _timer >= WARNING:
			_set_state(State.FIRING)
	else:
		var eye: Vector3 = global_transform * EYE
		var goal: Vector3 = player.global_position + Vector3(0, 0.9, 0)
		var forward: Vector3 = goal - eye
		_beam.global_transform = Transform3D(Basis.looking_at(forward.normalized()).scaled_local(Vector3(1, 1, forward.length())), (eye + goal) * 0.5)
		player.damage(GameConfig.SENTINEL_DAMAGE * delta)


func _set_state(next: State) -> void:
	if next == state:
		return
	state = next
	_timer = 0.0
	_beam.visible = state == State.FIRING
	var colors: Array[Color] = [Color(0.3, 0.8, 1.0), Color(1.0, 0.75, 0.1), Color(1.0, 0.15, 0.1), Color(0.12, 0.12, 0.14)]
	_lamp.material_override = LabBuilder.material(colors[state], 1.2 if state != State.DISABLED else 0.0)
