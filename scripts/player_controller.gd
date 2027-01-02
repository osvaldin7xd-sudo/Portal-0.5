class_name PlayerController
extends CharacterBody3D
## Movimentação em primeira pessoa no estilo Source (atrito, aceleração e controle
## limitado no ar, com o momento preservado), fendas, superfícies, correntes,
## objetos e vida.

signal died
signal too_heavy

const CENTER: Vector3 = Vector3(0.0, 0.85, 0.0)

## Direção vinda do joystick: x = lateral, y negativo = para a frente.
var touch_move: Vector2 = Vector2.ZERO
var portals: PortalManager
var held: PhysicsProp
var health: float = GameConfig.MAX_HEALTH
var noclip: bool = false
var god: bool = false
var has_device: bool = true
var launched: bool = false
var _jump_buffer: float = 0.0
var _cooldown: float = 0.0
var _funnel_block: int = -1
var _fall_speed: float = 0.0
var _safe_time: float = 0.0
var _device: Node3D

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera


func _ready() -> void:
	collision_layer = GameConfig.LAYER_PLAYER
	collision_mask = GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE | GameConfig.LAYER_FIELD | GameConfig.LAYER_PROP
	_device = AssetLibrary.model("portal_device")
	_device.position = Vector3(0.18, -0.17, -0.4)
	_device.scale = Vector3.ONE * 0.72
	for part: Node in _device.get_children():
		(part as MeshInstance3D).layers = Portal.VISUAL_LAYER
	camera.add_child(_device)


func center() -> Vector3:
	return global_position + CENTER


func set_device(enabled: bool) -> void:
	has_device = enabled
	_device.visible = enabled


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_safe_time += delta
	# Depois de uma fenda, a câmera volta a ficar em pé aos poucos.
	camera.rotation.z = move_toward(camera.rotation.z, 0.0, 5.0 * delta)
	if _safe_time > 2.0:
		health = minf(health + GameConfig.HEALTH_REGEN * delta, GameConfig.MAX_HEALTH)

	var input: Vector2 = touch_move + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input = input.limit_length(1.0)
	if Input.is_action_just_pressed("jump"):
		request_jump()
	if noclip:
		_fly(input, delta)
		return

	var wish: Vector3 = global_transform.basis * Vector3(input.x, 0.0, input.y)
	var on_floor: bool = is_on_floor()
	var gel: String = Gel.kind_at(get_tree(), global_position) if on_floor else ""
	var tunnel: Dictionary = FieldEmitter.current_at(get_tree(), center(), velocity)

	if not tunnel.is_empty():
		launched = false
		velocity = (tunnel["flow"] as Vector3) + wish * 4.0
	else:
		# Quem pula no instante em que toca o chão não perde velocidade no atrito.
		_walk(wish, on_floor and _jump_buffer <= 0.0, gel, delta)
		velocity.y = maxf(velocity.y - GameConfig.gravity * delta, -GameConfig.MAX_FALL_SPEED)
		if not on_floor and input.length() < 0.2:
			_funnel()

	if _jump_buffer > 0.0:
		_jump_buffer -= delta
		if on_floor:
			velocity.y = GameConfig.JUMP_SPEED
			_jump_buffer = 0.0
	if gel == "repulsao":
		velocity.y = maxf(GameConfig.GEL_BOUNCE, _fall_speed * 0.9)

	if portals != null and _cooldown <= 0.0:
		portals.try_teleport_player(self, delta)
	_fall_speed = maxf(-velocity.y, 0.0)
	var pushing: Vector3 = velocity
	move_and_slide()

	if is_on_floor():
		_funnel_block = -1
		if velocity.y <= 0.1:
			launched = false
	for i: int in get_slide_collision_count():
		var collision: KinematicCollision3D = get_slide_collision(i)
		var item := collision.get_collider() as PhysicsProp
		if item != null and absf(collision.get_normal().y) < 0.6:
			_push(item, pushing, collision)
	_update_held()


# Empurra o objeto na proporção da velocidade e da massa, no ponto de contato.
func _push(item: PhysicsProp, moving: Vector3, collision: KinematicCollision3D) -> void:
	var direction: Vector3 = -collision.get_normal()
	direction.y = 0.0
	direction = direction.normalized()
	var closing: float = moving.dot(direction) - item.linear_velocity.dot(direction)
	if closing <= 0.0:
		return
	var offset: Vector3 = collision.get_position() - item.global_position
	offset.y = clampf(offset.y, -0.1, 0.1)
	item.apply_impulse(direction * closing * minf(item.mass, 25.0) * GameConfig.PUSH_FACTOR, offset)


func _walk(wish: Vector3, on_floor: bool, gel: String, delta: float) -> void:
	if launched:
		return
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var direction: Vector3 = wish.normalized()
	var wish_speed: float = minf(wish.length(), 1.0) * GameConfig.WALK_SPEED
	if on_floor:
		var friction: float = GameConfig.FRICTION
		var accel: float = GameConfig.ACCELERATE
		if gel == "aceleracao":
			wish_speed *= GameConfig.GEL_SPEED_FACTOR
			friction = 0.4
			accel = 3.0
		elif gel == "aderencia":
			friction *= GameConfig.GEL_GRIP_FACTOR
		var speed: float = horizontal.length()
		if speed > 0.0:
			var drop: float = maxf(speed, GameConfig.STOP_SPEED) * friction * delta
			horizontal *= maxf(speed - drop, 0.0) / speed
		horizontal = accelerate(horizontal, direction, wish_speed, wish_speed, accel, delta)
	else:
		horizontal = accelerate(horizontal, direction, wish_speed, minf(wish_speed, GameConfig.AIR_WISH_CAP),
			GameConfig.AIR_ACCELERATE, delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z


## Aceleração do motor Source: só soma até a velocidade na direção desejada chegar a "cap".
static func accelerate(current: Vector3, direction: Vector3, wish_speed: float, cap: float,
		accel: float, delta: float) -> Vector3:
	var missing: float = cap - current.dot(direction)
	if missing <= 0.0 or wish_speed <= 0.0:
		return current
	return current + direction * minf(accel * wish_speed * delta, missing)


# Ajuda a acertar uma fenda no chão durante uma queda, quando o joystick está solto.
func _funnel() -> void:
	if portals == null or velocity.y > -4.0 or not portals.both_placed():
		return
	for i: int in 2:
		var portal: Portal = portals.portals[i]
		if i == _funnel_block or portal.global_transform.basis.z.y < 0.7:
			continue
		var offset: Vector3 = center() - portal.global_position
		var flat := Vector3(offset.x, 0.0, offset.z)
		if offset.y <= 0.0 or flat.length() > 2.2:
			continue
		var time: float = maxf((offset.y - CENTER.y) / -velocity.y, 0.08)
		var wanted: Vector3 = (-flat / time).limit_length(8.0)
		velocity.x = lerpf(velocity.x, wanted.x, 0.25)
		velocity.z = lerpf(velocity.z, wanted.z, 0.25)


func _fly(input: Vector2, delta: float) -> void:
	var direction: Vector3 = camera.global_transform.basis * Vector3(input.x, 0.0, input.y)
	global_position += direction * 9.0 * delta
	if _jump_buffer > 0.0:
		_jump_buffer = 0.0
		global_position.y += 1.0
	velocity = Vector3.ZERO
	_update_held()


func set_noclip(enabled: bool) -> void:
	noclip = enabled
	collision_layer = 0 if enabled else GameConfig.LAYER_PLAYER
	velocity = Vector3.ZERO
	launched = false


func on_crossed(exit_index: int) -> void:
	_cooldown = GameConfig.PORTAL_COOLDOWN
	_funnel_block = exit_index
	if held != null:
		held.warp(_hold_point())


func launch(with_velocity: Vector3) -> void:
	velocity = with_velocity
	launched = true


func damage(amount: float) -> void:
	if god or noclip:
		return
	_safe_time = 0.0
	health -= amount
	if health <= 0.0:
		died.emit()


# --- Interação ---

func look_target() -> Object:
	var from: Vector3 = camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_transform.basis.z * GameConfig.INTERACT_RANGE,
		GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE | GameConfig.LAYER_INTERACT | GameConfig.LAYER_PROP)
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider")


func interact() -> void:
	if held != null:
		drop()
		return
	var target: Object = look_target()
	if target is PhysicsProp:
		if not (target as PhysicsProp).can_carry():
			too_heavy.emit()
			return
		held = target
		held.pick_up(self)
		_update_held()
	elif target != null and target.has_method("interact"):
		target.call("interact")


func drop() -> void:
	if is_instance_valid(held):
		held.release()
	held = null


func throw_held() -> void:
	if is_instance_valid(held):
		held.throw(-camera.global_transform.basis.z)
	held = null


func _hold_point() -> Vector3:
	return camera.global_position - camera.global_transform.basis.z * 1.4


func _update_held() -> void:
	if held == null:
		return
	if not is_instance_valid(held) or held.holder != self or held.global_position.distance_to(_hold_point()) > 2.5:
		drop()
		return
	held.hold(_hold_point(), rotation.y)


# --- Câmera e estado ---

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


func respawn(at: Vector3) -> void:
	drop()
	global_position = at
	rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	touch_move = Vector2.ZERO
	health = GameConfig.MAX_HEALTH
	launched = false
	_jump_buffer = 0.0
	_fall_speed = 0.0
	_funnel_block = -1
	reset_physics_interpolation()
