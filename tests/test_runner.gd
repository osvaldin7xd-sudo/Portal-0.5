extends Node
## Testes da Etapa 1. Executar:
## godot --headless --path . res://tests/TestRunner.tscn

var _failures: int = 0
var _passes: int = 0
var lab: ChamberManager
var player: PlayerController
var controls: MobileControls


func _ready() -> void:
	SaveManager.path = "user://settings_test.cfg"
	SaveManager.load_settings()
	for key: String in SaveManager.DEFAULTS:
		SaveManager.set_value(key, SaveManager.DEFAULTS[key])
	lab = load("res://scenes/MainTestLab.tscn").instantiate()
	add_child(lab)
	player = lab.player
	controls = lab.controls
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("RESULTADO: %d passaram, %d falharam" % [_passes, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	await _frames(30)
	_check("jogador apoiado no chão", player.is_on_floor())

	# Toque: joystick para a frente.
	var start: Vector3 = player.global_position
	_touch(0, controls.joystick_home(), true)
	_drag(0, controls.joystick_home() + Vector2(0, -200), Vector2(0, -200))
	await _frames(60)
	_check("joystick move para a frente", player.global_position.z < start.z - 3.0)

	# Multitoque: olhar e pular enquanto anda.
	var yaw: float = player.rotation.y
	var look_at: Vector2 = Vector2(controls.size.x * 0.7, controls.size.y * 0.3)
	_touch(1, look_at, true)
	_drag(1, look_at + Vector2(40, 0), Vector2(40, 0))
	_check("arraste gira a câmera", player.rotation.y < yaw)
	_check("joystick continua ativo durante o arraste", player.touch_move.y < -0.9)
	_touch(2, controls.jump_center(), true)
	await _frames(6)
	_check("botão PULAR funciona com outros dedos na tela", player.velocity.y > 0.0)
	_touch(0, controls.joystick_home(), false)
	_touch(1, look_at, false)
	_touch(2, controls.jump_center(), false)
	_check("soltar o joystick zera o movimento", player.touch_move == Vector2.ZERO)

	# Câmera.
	lab.reset_room()
	player.add_look(Vector2(0, -10000))
	_check("inclinação limitada para cima", is_equal_approx(player.head.rotation.x, GameConfig.PITCH_LIMIT))
	lab.reset_room()
	SaveManager.set_value("invert_y", true)
	player.add_look(Vector2(0, -50))
	_check("eixo vertical invertido", player.head.rotation.x < 0.0)
	SaveManager.set_value("invert_y", false)

	# Parede.
	lab.reset_room()
	player.rotation.y = PI / 2.0
	await _walk(240)
	_check("parede bloqueia o jogador", player.global_position.x > -8.0)

	# Percurso: rampa, salto sobre o vão e saída.
	lab.reset_room()
	await _frames(5)
	lab.targets_hit = ChamberManager.TARGETS_TOTAL
	player.touch_move = Vector2(0, -1)
	await _until(func() -> bool: return player.global_position.z < -2.5, 400)
	_check("rampa leva à plataforma", player.global_position.y > 1.1)
	player.request_jump()
	await _until(func() -> bool: return player.global_position.z < -12.0, 400)
	_check("salto atravessa o vão e chega à saída", player.global_position.z < -12.0 and player.global_position.y > -0.2)
	await _frames(20)
	_check("treinamento concluído", lab.finished)
	player.touch_move = Vector2.ZERO

	# Queda no vazio.
	lab.reset_room()
	_check("reiniciar limpa a conclusão", not lab.finished and lab.targets_hit == 0)
	player.global_position = Vector3(0, 1.0, -4.2)
	await _frames(150)
	_check("queda no vão retorna ao ponto seguro", player.global_position.z > 11.0 and player.global_position.y > -0.2)

	# Mira nos três painéis.
	lab.reset_room()
	await _frames(5)
	for target: StaticBody3D in lab.get_targets():
		var direction: Vector3 = (target.global_position - player.camera.global_position).normalized()
		player.rotation.y = atan2(-direction.x, -direction.z)
		player.head.rotation.x = asin(direction.y)
		await _frames(40)
	_check("mira registra os 3 painéis", lab.targets_hit == ChamberManager.TARGETS_TOTAL)

	# Pausa.
	_touch(0, controls.joystick_home(), true)
	_drag(0, controls.joystick_home() + Vector2(0, -200), Vector2(0, -200))
	lab.set_paused(true)
	var frozen: Vector3 = player.global_position
	for i: int in 30:
		await get_tree().process_frame
	_check("pausa congela o jogador e solta os controles",
		player.global_position == frozen and player.touch_move == Vector2.ZERO and not controls.visible)
	lab.set_paused(false)
	_check("retomar mostra os controles", controls.visible and not get_tree().paused)
	lab.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check("app em segundo plano pausa o jogo", get_tree().paused)
	lab.set_paused(false)

	# Opções salvas e validadas.
	SaveManager.set_value("sensitivity", 99.0)
	SaveManager.load_settings()
	_check("opções são limitadas e persistem", is_equal_approx(SaveManager.get_value("sensitivity"), 3.0))

	# Proporções de tela.
	for screen: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(960, 720)]:
		controls.size = screen
		var area := Rect2(Vector2.ZERO, screen)
		var inside: bool = area.has_point(controls.jump_center()) and area.has_point(controls.pause_center()) \
			and area.has_point(controls.joystick_home()) \
			and controls.joystick_home().distance_to(controls.jump_center()) > controls.joystick_radius() * 2.0
		_check("controles cabem em %dx%d" % [screen.x, screen.y], inside)


func _walk(frames: int) -> void:
	player.touch_move = Vector2(0, -1)
	await _frames(frames)
	player.touch_move = Vector2.ZERO


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(condition: Callable, limit: int) -> void:
	for i: int in limit:
		if condition.call():
			return
		await get_tree().physics_frame


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	controls._input(event)


func _drag(index: int, at: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	event.relative = relative
	controls._input(event)


func _check(title: String, ok: bool) -> void:
	if ok:
		_passes += 1
		print("PASSOU  ", title)
	else:
		_failures += 1
		print("FALHOU  ", title)
