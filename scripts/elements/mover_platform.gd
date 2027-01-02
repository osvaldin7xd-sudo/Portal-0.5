class_name MoverPlatform
extends AnimatableBody3D
## Plataforma móvel entre dois pontos, automática ou ligada por circuito.

enum State { AT_A, TO_B, AT_B, TO_A }

const SPEED: float = 2.0
const WAIT: float = 2.0

var state: State = State.AT_A
var active: bool = true
var automatic: bool = true
var _a: Vector3
var _b: Vector3
var _timer: float = WAIT


func setup(a: Vector3, b: Vector3, size: Vector3) -> void:
	_a = a
	_b = b
	position = a
	collision_layer = GameConfig.LAYER_WORLD
	collision_mask = 0
	sync_to_physics = true
	add_child(LabBuilder.shape(size))
	var body: Node3D = AssetLibrary.model("platform")
	body.scale = Vector3(size.x, size.y / 0.4, size.z)
	add_child(body)


func set_active(on: bool) -> void:
	# Ligada por circuito: vai para B quando ligada e volta para A quando desligada.
	automatic = false
	active = on


func _physics_process(delta: float) -> void:
	if not automatic:
		position = position.move_toward(_b if active else _a, SPEED * delta)
		return
	match state:
		State.AT_A, State.AT_B:
			_timer -= delta
			if _timer <= 0.0:
				state = State.TO_B if state == State.AT_A else State.TO_A
		State.TO_B, State.TO_A:
			var goal: Vector3 = _b if state == State.TO_B else _a
			position = position.move_toward(goal, SPEED * delta)
			if position.is_equal_approx(goal):
				state = State.AT_B if state == State.TO_B else State.AT_A
				_timer = WAIT
