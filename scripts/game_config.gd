extends Node
## Parâmetros centrais do jogo e mapeamento de teclado (para testes no computador).

const GRAVITY: float = 18.0
const WALK_SPEED: float = 5.0
const GROUND_ACCEL: float = 45.0
const GROUND_FRICTION: float = 40.0
const AIR_ACCEL: float = 10.0
const JUMP_SPEED: float = 6.5
const MAX_FALL_SPEED: float = 50.0
const JUMP_BUFFER_TIME: float = 0.12
const LOOK_RADIANS_PER_PIXEL: float = 0.0045
const PITCH_LIMIT: float = 1.54
const KILL_HEIGHT: float = -12.0

const QUALITY_NAMES: Array[String] = ["Baixa", "Média", "Alta"]
const QUALITY_RENDER_SCALE: Array[float] = [0.6, 0.8, 1.0]

const _KEYS: Dictionary = {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE],
	"pause": [KEY_ESCAPE],
}


func _ready() -> void:
	for action: String in _KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: Key in _KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
