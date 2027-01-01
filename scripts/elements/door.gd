class_name Door
extends AnimatableBody3D
## Porta que sobe. Máquina de estados: FECHADA → ABRINDO → ABERTA → FECHANDO.

enum State { CLOSED, OPENING, OPEN, CLOSING }

const HEIGHT: float = 3.0
const SPEED: float = 4.0

var state: State = State.CLOSED
var _base_y: float = 0.0
var _progress: float = 0.0


func _ready() -> void:
	collision_layer = GameConfig.LAYER_WORLD
	collision_mask = 0
	sync_to_physics = false
	var size := Vector3(2.4, HEIGHT, 0.3)
	add_child(LabBuilder.shape(size))
	add_child(LabBuilder.mesh(size, Color(0.85, 0.55, 0.15)))
	for side: float in [-0.17, 0.17]:
		var stripe: MeshInstance3D = LabBuilder.mesh(Vector3(2.0, 0.12, 0.02), Color(1.0, 0.85, 0.3), 0.8)
		stripe.position.z = side
		add_child(stripe)
	_base_y = position.y


func set_active(active: bool) -> void:
	if active and state != State.OPEN:
		state = State.OPENING
	elif not active and state != State.CLOSED:
		state = State.CLOSING


func _physics_process(delta: float) -> void:
	if state == State.CLOSED or state == State.OPEN:
		return
	var direction: float = 1.0 if state == State.OPENING else -1.0
	_progress = clampf(_progress + direction * SPEED * delta / HEIGHT, 0.0, 1.0)
	position.y = _base_y + _progress * (HEIGHT - 0.05)
	if _progress >= 1.0:
		state = State.OPEN
	elif _progress <= 0.0:
		state = State.CLOSED
