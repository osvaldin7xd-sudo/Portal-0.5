class_name PlayerController
extends CharacterBody3D
## Movimentação em primeira pessoa. Recebe comandos dos controles por toque ou do teclado.
## No ar, a velocidade horizontal é preservada (necessário para as fendas na Etapa 2).

## Direção vinda do joystick: x = lateral, y negativo = para a frente.
var touch_move: Vector2 = Vector2.ZERO
var _jump_buffer: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera


func _physics_process(delta: float) -> void:
	var input: Vector2 = touch_move + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input = input.limit_length(1.0)
	if Input.is_action_just_pressed("jump"):
		request_jump()

	var wish: Vector3 = global_transform.basis * Vector3(input.x, 0.0, input.y)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)

	if is_on_floor():
		var rate: float = GameConfig.GROUND_ACCEL if input != Vector2.ZERO else GameConfig.GROUND_FRICTION
		horizontal = horizontal.move_toward(wish * GameConfig.WALK_SPEED, rate * delta)
	elif input != Vector2.ZERO:
		var limit: float = maxf(horizontal.length(), GameConfig.WALK_SPEED * input.length())
		horizontal = (horizontal + wish * GameConfig.AIR_ACCEL * delta).limit_length(limit)

	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = maxf(velocity.y - GameConfig.GRAVITY * delta, -GameConfig.MAX_FALL_SPEED)

	if _jump_buffer > 0.0:
		_jump_buffer -= delta
		if is_on_floor():
			velocity.y = GameConfig.JUMP_SPEED
			_jump_buffer = 0.0

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_look((event as InputEventMouseMotion).relative)


func add_look(pixels: Vector2) -> void:
	var factor: float = GameConfig.LOOK_RADIANS_PER_PIXEL * float(SaveManager.get_value("sensitivity"))
	var vertical: float = -1.0 if SaveManager.get_value("invert_y") else 1.0
	rotate_y(-pixels.x * factor)
	head.rotation.x = clampf(head.rotation.x - pixels.y * factor * vertical, -GameConfig.PITCH_LIMIT, GameConfig.PITCH_LIMIT)


func request_jump() -> void:
	_jump_buffer = GameConfig.JUMP_BUFFER_TIME


func respawn(at: Transform3D) -> void:
	global_transform = at
	head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	touch_move = Vector2.ZERO
	_jump_buffer = 0.0
	reset_physics_interpolation()
