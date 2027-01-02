extends Node
## Parâmetros centrais do jogo e mapeamento de teclado (para testes no computador).

# Jogador
const DEFAULT_GRAVITY: float = 18.0
const WALK_SPEED: float = 5.0
# Movimento no estilo Source: atrito, aceleração no chão e no ar.
const FRICTION: float = 4.5
const STOP_SPEED: float = 2.0
const ACCELERATE: float = 10.0
const AIR_ACCELERATE: float = 10.0
## No ar, o controle só soma velocidade até este valor na direção desejada.
const AIR_WISH_CAP: float = 1.2
const PUSH_FACTOR: float = 0.7
const JUMP_SPEED: float = 6.5
const MAX_FALL_SPEED: float = 30.0
const JUMP_BUFFER_TIME: float = 0.12
const LOOK_RADIANS_PER_PIXEL: float = 0.0045
const PITCH_LIMIT: float = 1.54
const KILL_HEIGHT: float = -12.0
const MAX_HEALTH: float = 100.0
const HEALTH_REGEN: float = 25.0

# Fendas
const PORTAL_HALF_WIDTH: float = 0.65
const PORTAL_HALF_HEIGHT: float = 1.15
const PORTAL_RANGE: float = 60.0
const PORTAL_COOLDOWN: float = 0.12

# Puzzles
const TUNNEL_SPEED: float = 4.0
const TUNNEL_RADIUS: float = 0.9
const GEL_BOUNCE: float = 12.0
const GEL_SPEED_FACTOR: float = 2.0
const GEL_GRIP_FACTOR: float = 2.5
const INTERACT_RANGE: float = 2.8
const SENTINEL_DAMAGE: float = 45.0

# Camadas de colisão
const LAYER_WORLD: int = 1
const LAYER_PLAYER: int = 2
const LAYER_CUBE: int = 4
const LAYER_INTERACT: int = 8
const LAYER_FIELD: int = 16
const LAYER_GRILL: int = 32
const LAYER_PROP: int = 64

const QUALITY_NAMES: Array[String] = ["Baixa", "Média", "Alta"]
const QUALITY_RENDER_SCALE: Array[float] = [0.65, 0.8, 1.0]
## Resolução da visão através da fenda, em relação à tela (0 = sem visão).
const QUALITY_PORTAL_SCALE: Array[float] = [0.0, 0.4, 0.65]
const FPS_LIMITS: Array[int] = [30, 60, 0]

var gravity: float = DEFAULT_GRAVITY

const _KEYS: Dictionary = {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE],
	"pause": [KEY_ESCAPE],
	"interact": [KEY_E],
	"fire_a": [KEY_Q],
	"fire_b": [KEY_R],
	"close_portals": [KEY_F],
	"console": [KEY_QUOTELEFT, KEY_F1],
}


func _ready() -> void:
	for action: String in _KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: Key in _KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
