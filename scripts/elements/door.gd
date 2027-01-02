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
	add_child(AssetLibrary.model("door", 0.0, 22.0))
	for side: float in [-0.16, 0.16]:
		var stripe: MeshInstance3D = LabBuilder.mesh(Vector3(1.6, 0.06, 0.01), Color(0.3, 0.9, 1.0), 1.0)
		stripe.position = Vector3(0.0, 0.4, side)
		add_child(stripe)
	add_child(LabBuilder.occluder(Vector3(2.4, HEIGHT, 0.24)))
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
