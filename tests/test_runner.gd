extends Node
## Testes de ponta a ponta: um "jogador automático" resolve cada sala usando os
## mesmos sistemas do jogo.
## godot --headless --fixed-fps 60 --path . res://tests/TestRunner.tscn

var _failures: int = 0
var _passes: int = 0
var lab: ChamberManager
var player: PlayerController


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.path = "user://settings_test.cfg"
	DirAccess.remove_absolute(SaveManager.path)
	SaveManager.load_settings()
	var only: String = OS.get_environment("SO_SALA")
	for test: Callable in [_test_main, _test_travel, _test_weight, _test_energy, _test_combined, _test_props, _test_movement, _test_world, _test_systems, _test_console, _test_ui]:
		if only.is_empty() or only in test.get_method():
			await test.call()
			await _unload()
	print("RESULTADO: %d passaram, %d falharam" % [_passes, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


# --- Laboratório principal ---

func _test_main() -> void:
	await _load("res://scenes/MainTestLab.tscn")
	var z: Vector3 = _origin(0)
	_check("Z1 começa apoiado no chão", player.is_on_floor())
	_check("Z1 parede escura recusa fenda", not await _shoot(0, z + Vector3(6.9, 0.5, -3.0)))
	_check("Z1 fenda A no painel próximo", await _shoot(0, z + Vector3(-6.9, 0.0, -4.5)))
	_check("Z1 fenda B no painel distante", await _shoot(1, z + Vector3(-3.5, 1.2, -19.4)))
	await _walk(z + Vector3(-7.5, 0, -4.5), func() -> bool: return _local(0).z < -13.0)
	_check("Z1 travessia leva ao outro lado do vão", _local(0).z < -13.0 and player.global_position.y > -0.2)
	await _frames(30)
	await _walk(z + Vector3(3.0, 0, -17.5))
	await _frames(60)
	await _walk(z + Vector3(3.0, 0, -22.0))
	_check("Z1 porta automática leva à Z2", lab.current == 1)

	z = _origin(1)
	await _walk(z + Vector3(-2.0, 0, -2.0))
	_check("Z2 fenda no chão", await _shoot(0, z + Vector3(1.7, 0.02, -1.9)))
	_check("Z2 fenda alta na parede", await _shoot(1, z + Vector3(-3.5, 5.0, -0.1)))
	await _walk(z + Vector3(-2.0, 0, -4.0))
	await _walk(z + Vector3(5.5, 0, -4.0))
	var lift: MoverPlatform = _find(1, "MoverPlatform")
	await _until(func() -> bool: return lift.state == MoverPlatform.State.AT_A)
	await _walk(z + Vector3(5.5, 0, -1.2))
	await _until(func() -> bool: return lift.state == MoverPlatform.State.AT_B)
	_check("Z2 elevador leva o jogador", player.global_position.y > 6.0)
	await _walk(z + Vector3(1.7, 7.0, -1.9), func() -> bool: return _local(1).x < 3.9)
	var fastest: float = 0.0
	for i: int in 400:
		await get_tree().physics_frame
		fastest = maxf(fastest, -player.velocity.z)
		if player.is_on_floor() and _local(1).z < -8.0:
			break
	_check("Z2 queda vira velocidade horizontal (%.1f m/s)" % fastest, fastest > 13.0)
	_check("Z2 arremesso atravessa o vão", _local(1).z < -9.5 and player.global_position.y > -0.2)
	await _walk(z + Vector3(-4.8, 0, -12.0))
	await _use(z + Vector3(-5.8, 0.9, -12.0))
	await _frames(90)
	await _walk(z + Vector3(-4.0, 0, -14.3))
	await _use(_cube(1).global_position)
	_check("Z2 pega o cubo", player.held != null)
	await _walk(z + Vector3(4.0, 0, -19.98))
	await _put_down()
	await _frames(90)
	await _walk(z + Vector3(0.0, 0, -26.0))
	await _walk(z + Vector3(0.0, 0, -30.0))
	_check("Z2 cubo no botão abre a porta", lab.current == 2)

	z = _origin(2)
	await _walk(z + Vector3(-3.0, 0, -2.3))
	await _use(_cube(2).global_position)
	_check("Z3 pega o prisma", player.held != null)
	await _walk(z + Vector3(3.0, 0, -8.0))
	await _put_down()
	await _frames(90)
	var eye: LaserReceiver = _find(2, "LaserReceiver")
	_check("Z3 prisma leva o feixe ao receptor", eye.on)
	await _walk(z + Vector3(0.5, 0, -7.5))
	await _walk(z + Vector3(-4.0, 0, -19.0))
	await _frames(30)
	await _walk(z + Vector3(-4.0, 0, -23.2))
	_check("Z3 porta aberta pelo feixe", lab.current == 3)

	z = _origin(3)
	await _walk(z + Vector3(-1.0, 0, -1.2))
	_check("Z4 fenda A onde a ponte bate", await _shoot(0, z + Vector3(6.9, 0.55, -3.0)))
	_check("Z4 fenda B atrás", await _shoot(1, z + Vector3(1.5, 1.2, -0.1)))
	await _frames(10)
	# Pulo com corrida: no ar o controle é limitado, como no motor Source.
	await _walk(z + Vector3(1.5, 0, -0.7))
	var hop: Array = [false]
	await _walk(z + Vector3(1.5, 0, -3.0), func() -> bool:
		if not hop[0] and _local(3).z < -1.1:
			hop[0] = true
			player.request_jump()
		return _local(3).z < -2.9 and player.is_on_floor())
	await _frames(30)
	_check("Z4 sobe na ponte", player.global_position.y > 0.5)
	await _walk(z + Vector3(1.5, 0, -13.5))
	await _frames(30)
	_check("Z4 ponte redirecionada cruza o vão", _local(3).z < -12.0 and player.global_position.y > -0.2)
	await _walk(z + Vector3(-3.0, 0, -12.5))
	await _use(z + Vector3(-3.0, 0.9, -13.5))
	await _walk(z + Vector3(0.0, 0, -15.5))
	await _walk(z + Vector3(0.0, 0, -22.0), func() -> bool: return player.global_position.y > 3.9 and _local(3).z < -19.0)
	_check("Z4 corrente levanta até a plataforma", player.global_position.y > 3.9)
	await _walk(z + Vector3(0.0, 4.0, -22.0), func() -> bool: return player.launched)
	await _until(func() -> bool: return player.is_on_floor() and not player.launched)
	_check("Z4 placa de impulso cruza o vão", _local(3).z < -27.0 and player.global_position.y < 0.5)
	await _frames(60)
	await _walk(z + Vector3(0.0, 0, -35.5))
	_check("Z4 saída para a Z5", lab.current == 4)

	z = _origin(4)
	var jump: Array = [false, 0.0]
	await _walk(z + Vector3(0.0, 0, -22.0), func() -> bool:
		if not jump[0] and _local(4).z < -11.3:
			jump[0] = true
			jump[1] = -player.velocity.z
			player.request_jump()
		return _local(4).z < -17.8 and player.is_on_floor())
	_check("Z5 gel de aceleração aumenta a velocidade (%.1f m/s)" % jump[1], jump[1] > 8.0)
	await _frames(30)
	_check("Z5 salto longo atravessa o vão", _local(4).z < -17.5 and player.global_position.y > -0.2)
	await _walk(z + Vector3(0.0, 0, -24.5), func() -> bool: return player.global_position.y > 2.9 and player.is_on_floor() and _local(4).z < -23.3)
	_check("Z5 gel de repulsão alcança a plataforma", player.global_position.y > 2.9)
	await _walk(z + Vector3(0.0, 3.0, -25.4))
	var ferry: MoverPlatform = _find(4, "MoverPlatform")
	await _until(func() -> bool: return ferry.state == MoverPlatform.State.TO_A)
	await _until(func() -> bool: return ferry.state == MoverPlatform.State.AT_A)
	await _walk(z + Vector3(0.0, 3.0, -27.3))
	await _until(func() -> bool: return ferry.state == MoverPlatform.State.AT_B)
	_check("Z5 plataforma móvel carrega o jogador", _local(4).z < -29.5 and player.global_position.y > 2.8)
	await _walk(z + Vector3(0.0, 0, -34.0))
	await _frames(60)
	await _walk(z + Vector3(0.0, 0, -39.5))
	_check("Z5 saída para a Z6", lab.current == 5)
	_check("barreira fecha as fendas", not lab.portals.portals[0].placed)

	z = _origin(5)
	var guard: Sentinel = _find(5, "Sentinel")
	await _walk(z + Vector3(-4.5, 0, -1.5))
	await _use(z + Vector3(-5.5, 0.9, -1.5))
	await _walk(z + Vector3(0.0, 0, -2.0))
	_check("Z6 fenda A no laser", await _shoot(0, z + Vector3(6.9, 0.55, -4.0)))
	_check("Z6 fenda B de frente ao receptor", await _shoot(1, z + Vector3(-6.9, 1.2, -9.0)))
	await _frames(20)
	_check("Z6 laser pela fenda liga o receptor", (_find(5, "LaserReceiver") as LaserReceiver).on)
	_check("Z6 sentinela desligado", guard.state == Sentinel.State.DISABLED)
	await _walk(z + Vector3(-3.0, 0, -1.0))
	await _use(_cube(5).global_position)
	_check("Z6 pega o cubo", player.held != null)
	await _walk(z + Vector3(0.0, 0, -13.0))
	await _walk(z + Vector3(0.0, 0, -21.0))
	_check("Z6 ponte ligada cruza o vão", player.global_position.y > -0.2)
	await _walk(z + Vector3(-3.0, 0, -21.98))
	await _put_down()
	await _frames(90)
	await _walk(z + Vector3(0.0, 0, -26.0))
	await _walk(z + Vector3(0.0, 0, -29.7))
	await _frames(20)
	_check("Z6 saída final conclui o laboratório", lab.finished and SaveManager.is_completed("principal"))


# --- Desafios ---

func _test_travel() -> void:
	await _load("res://scenes/chambers/Travel.tscn")
	await _walk(Vector3(0.75, 0, -3.0))
	_check("Travessia: fenda no fosso", await _shoot(0, Vector3(3.0, -6.95, -3.0)))
	_check("Travessia: fenda na parede", await _shoot(1, Vector3(-3.5, 5.0, -0.1)))
	await _walk(Vector3(3.0, 0, -3.0), func() -> bool: return player.global_position.x > 1.3)
	await _until(func() -> bool: return player.is_on_floor() and player.global_position.y > -0.5 and player.global_position.z < -8.0, 400)
	_check("Travessia: arremesso cruza o vão", player.global_position.z < -11.0)
	await _walk(Vector3(0, 0, -21.0))
	await _frames(20)
	_check("Travessia: concluída", lab.finished)
	lab.reset_room()
	await _frames(20)
	_check("Travessia: reinicia", not lab.finished and player.global_position.z > -4.0)
	player.global_position = Vector3(5, -6.9, -3)
	await _walk(Vector3(6.0, -7, -3.0), func() -> bool: return player.launched)
	await _until(func() -> bool: return player.is_on_floor() and not player.launched)
	_check("Travessia: placa tira o jogador do fosso", player.global_position.y > -0.2 and player.global_position.x < 1.0)


func _test_weight() -> void:
	await _load("res://scenes/chambers/Weight.tscn")
	await _walk(Vector3(-4.0, 0, -2.3))
	await _use(_cube(0).global_position)
	await _walk(Vector3(-4.0, 0, -10.98))
	await _put_down()
	await _frames(120)
	var second: Dispenser = lab.zones[0].get_children().filter(func(n: Node) -> bool: return n is Dispenser)[1]
	_check("Peso: primeiro botão libera o segundo cubo", is_instance_valid(second.cube))
	await _walk(Vector3(4.0, 0, -2.3))
	await _use(second.cube.global_position)
	await _walk(Vector3(4.0, 0, -10.6))
	player.request_jump()
	await _walk(Vector3(4.0, 0.8, -11.98))
	await _put_down()
	await _frames(90)
	await _walk(Vector3(0, 0, -12.0))
	await _walk(Vector3(0, 0, -17.5))
	await _walk(Vector3(0, 0, -21.5))
	await _frames(20)
	_check("Peso: dois botões abrem a porta e concluem", lab.finished)


func _test_energy() -> void:
	await _load("res://scenes/chambers/Energy.tscn")
	await _walk(Vector3(3.0, 0, -4.0))
	await _use(Vector3(3.0, 0.9, -6.0))
	await _use(Vector3(3.0, 0.9, -6.0))
	await _frames(10)
	var eyes: Array = lab.zones[0].get_children().filter(func(n: Node) -> bool: return n is LaserReceiver)
	_check("Energia: espelho leva o feixe ao receptor", eyes[0].on)
	var door: Door = _find(0, "Door")
	_check("Energia: um receptor só não abre", door.state == Door.State.CLOSED)
	await _walk(Vector3(0.0, 0, -1.5))
	await _use(_cube(0).global_position)
	await _walk(Vector3(-3.0, 0, -10.98))
	await _put_down()
	await _frames(120)
	_check("Energia: prisma acende o segundo receptor", eyes[1].on)
	await _walk(Vector3(-1.0, 0, -10.5))
	await _walk(Vector3(0, 0, -17.0))
	await _walk(Vector3(0, 0, -22.8))
	await _frames(20)
	_check("Energia: concluída", lab.finished)


func _test_combined() -> void:
	await _load("res://scenes/chambers/Combined.tscn")
	_check("Combinado: fenda A na corrente", await _shoot(0, Vector3(6.9, 1.0, -3.0)))
	_check("Combinado: fenda B atrás", await _shoot(1, Vector3(1.5, 1.2, -0.1)))
	await _walk(Vector3(0, 0, -3.0), func() -> bool: return not FieldEmitter.current_at(get_tree(), player.center()).is_empty())
	await _until(func() -> bool: return player.is_on_floor() and player.global_position.z < -16.0, 900)
	_check("Combinado: corrente redirecionada cruza o vão", player.global_position.z < -16.0 and player.global_position.y > -0.2)
	await _walk(Vector3(0, 0, -20.5))
	await _walk(Vector3(0, 0, -22.0), func() -> bool: return player.launched)
	await _until(func() -> bool: return player.is_on_floor() and not player.launched)
	await _frames(20)
	_check("Combinado: impulso leva à saída", lab.finished)


# --- Objetos soltos, movimento e cenário ---

func _test_props() -> void:
	await _load("res://scenes/MainTestLab.tscn")
	var zone: Zone = lab.zones[0]
	var items: Array = get_tree().get_nodes_in_group("props")
	_check("há objetos espalhados pelas salas (%d)" % items.size(), items.size() >= 60)
	var chair: PhysicsProp = zone.prop("chair", Vector3(1.0, -1.2, -3.0))
	await _frames(30)
	_check("cadeira fica apoiada no chão", absf(chair.global_position.y - (-1.2 + chair.half.y)) < 0.05)
	player.respawn(Vector3(1.0, -1.15, -1.5))
	await _use(chair.global_position)
	_check("pega a cadeira", player.held == chair)
	player.head.rotation.x = 0.0
	await _frames(30)
	lab.shoot(0)
	await _frames(6)
	_check("botão de disparo arremessa o que está na mão (%.1f m/s)" % chair.linear_velocity.length(),
		player.held == null and chair.linear_velocity.length() > 6.0)
	var table: PhysicsProp = zone.prop("table", Vector3(-2.0, -1.2, -3.0))
	player.respawn(Vector3(-2.0, -1.15, -1.5))
	await _use(table.global_position + Vector3(0, 0.35, 0))
	_check("mesa é pesada demais para carregar", player.held == null)
	var barrel: PhysicsProp = zone.prop("barrel", Vector3(3.0, -1.2, -4.0))
	await _frames(10)
	var before: Vector3 = barrel.global_position
	player.respawn(Vector3(3.0, -1.15, -2.0))
	await _walk(Vector3(3.0, -1.2, -5.0), Callable(), 90)
	_check("andar contra um objeto o empurra", before.z - barrel.global_position.z > 0.4)

	# Objeto pela fenda.
	await _shoot(0, Vector3(-6.9, 0.0, -4.5))
	await _shoot(1, Vector3(-3.5, 1.2, -19.4))
	var crate: PhysicsProp = zone.prop("crate", Vector3(-5.0, -0.7, -4.5))
	crate.sleeping = false
	crate.linear_velocity = Vector3(-7, 2, 0)
	var crossed: bool = false
	for i: int in 90:
		await get_tree().physics_frame
		crossed = crossed or crate.global_position.z < -13.0
	_check("objeto solto atravessa as fendas", crossed)

	# Caindo no vão, volta ao lugar.
	crate.warp(Vector3(0, -11.9, -10))
	await _frames(60)
	_check("objeto que cai no vão volta ao lugar", crate.global_position.y > -2.0)


func _test_movement() -> void:
	await _load("res://scenes/chambers/Energy.tscn")
	player.respawn(Vector3(-1.0, 0.05, -1.0))
	await _frames(10)
	player.touch_move = Vector2(0, -1)
	await _frames(3)
	var early: float = -player.velocity.z
	await _frames(40)
	var top: float = -player.velocity.z
	_check("aceleração gradual (%.1f → %.1f m/s)" % [early, top], early < top - 1.0 and absf(top - GameConfig.WALK_SPEED) < 0.2)
	player.touch_move = Vector2.ZERO
	await _frames(3)
	var sliding: float = -player.velocity.z
	await _frames(60)
	_check("atrito faz deslizar antes de parar", sliding > 2.0 and player.velocity.length() < 0.1)
	# No ar o momento é preservado e o controle é limitado.
	var air := PlayerController.accelerate(Vector3(0, 0, -12), Vector3.FORWARD, 5.0, GameConfig.AIR_WISH_CAP, 10.0, 1.0 / 60.0)
	_check("no ar, segurar para a frente não freia o arremesso", air.is_equal_approx(Vector3(0, 0, -12)))
	var strafe := PlayerController.accelerate(Vector3(0, 0, -12), Vector3.RIGHT, 5.0, GameConfig.AIR_WISH_CAP, 10.0, 1.0 / 60.0)
	_check("no ar, dá para curvar de leve", strafe.x > 0.5 and strafe.x <= GameConfig.AIR_WISH_CAP and strafe.z == -12.0)


func _test_world() -> void:
	await _load("res://scenes/MainTestLab.tscn")
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var up := PhysicsRayQueryParameters3D.create(Vector3(1, 1, -3), Vector3(1, 30, -3), GameConfig.LAYER_WORLD)
	var hit: Dictionary = space.intersect_ray(up)
	_check("há teto sólido", not hit.is_empty() and absf((hit["position"] as Vector3).y - Zone.CEILING) < 0.01)
	var lamps: Array = get_tree().get_nodes_in_group("lamp_lights")
	_check("luminárias com luz (%d)" % lamps.size(), lamps.size() >= 12 and (lamps[0] as Light3D).visible)
	SaveManager.set_value("quality", 0)
	_check("qualidade Baixa desliga as luzes pontuais", not (lamps[0] as Light3D).visible)
	SaveManager.set_value("quality", 1)
	_check("paredes viram oclusores", not lab.zones[0].find_children("*", "OccluderInstance3D", true, false).is_empty())
	var cube_model: Node = lab.zones[1].find_children("LOD1", "MeshInstance3D", true, false)[0]
	_check("modelos têm dois níveis de detalhe", (cube_model as MeshInstance3D).visibility_range_begin > 0.0)
	await _frames(12)
	_check("porta fechada esconde a zona seguinte", lab.zones[0].visible and not lab.zones[1].visible)
	# Escondida, a zona continua com física.
	var hidden: PhysicsProp = lab.zones[3].prop("crate", Vector3(2, 2, -16))
	hidden.sleeping = false
	await _frames(60)
	_check("zona escondida continua calculando colisões",
		not lab.zones[3].visible and absf(hidden.position.y - hidden.half.y) < 0.1)
	lab.zones[0].exit_door.set_active(true)
	await _frames(40)
	_check("porta aberta mostra a zona seguinte", lab.zones[1].visible)


# --- Sistemas ---

func _test_systems() -> void:
	await _load("res://scenes/MainTestLab.tscn")
	var portals: PortalManager = lab.portals
	await _shoot(0, Vector3(-6.9, 0.0, -4.5))
	_check("fenda não sobrepõe a outra", not await _shoot(1, Vector3(-6.9, 0.0, -4.5)) \
		or portals.portals[1].global_position.distance_to(portals.portals[0].global_position) > 1.2)
	await _shoot(1, Vector3(-3.5, 1.2, -19.4))
	await _walk(Vector3(-7.5, 0, -4.5), func() -> bool: return player.global_position.z < -13.0)
	_check("travessia A→B", player.global_position.z < -13.0)
	await _frames(20)
	await _walk(portals.portals[1].global_position + Vector3(0, -1, -1), func() -> bool: return player.global_position.z > -7.0)
	_check("travessia B→A", player.global_position.z > -7.0)
	portals.clear()
	_check("fechar as fendas", not portals.portals[0].placed and not portals.portals[1].placed)

	# Cubo pela fenda, conservando a velocidade.
	lab.reset_room()
	await _shoot(0, Vector3(-6.9, 0.0, -4.5))
	await _shoot(1, Vector3(-3.5, 1.2, -19.4))
	var cube := PhysicsCube.new()
	cube.setup(false)
	cube.portals = portals
	lab.current_zone().add_child(cube)
	cube.home = Transform3D(Basis.IDENTITY, Vector3(-5.5, 0.2, -4.5))
	cube.global_transform = cube.home
	cube.linear_velocity = Vector3(-7, 2, 0)
	var speed: float = 0.0
	for i: int in 60:
		await get_tree().physics_frame
		if cube.global_position.z < -13.0:
			speed = cube.linear_velocity.length()
			break
	_check("cubo atravessa conservando o momento (%.1f m/s)" % speed, speed > 6.0)

	# Saída ocupada: não teletransporta.
	var blocker: StaticBody3D = StaticBody3D.new()
	blocker.add_child(LabBuilder.shape(Vector3(2, 2.4, 0.6)))
	lab.current_zone().add_child(blocker)
	blocker.global_position = Vector3(-3.5, 1.2, -18.9)
	lab.player.respawn(Vector3(-4.0, -1.15, -4.5))
	await _walk(Vector3(-7.5, 0, -4.5), func() -> bool: return player.global_position.z < -13.0, 90)
	_check("saída bloqueada não prende o jogador", player.global_position.z > -7.0 and player.global_position.x > -7.0)
	blocker.free()

	# Fendas no chão: queda sem travar.
	lab.reset_player()
	_check("reset_player volta ao início", player.global_position.distance_to(lab.checkpoint()) < 0.1)
	player.global_position = Vector3(0, 0, -10)
	await _frames(120)
	_check("queda no vão volta ao ponto seguro", player.global_position.z > -4.0)

	# Pausa.
	player.touch_move = Vector2(0, -1)
	lab.set_paused(true)
	var frozen: Vector3 = player.global_position
	for i: int in 30:
		await get_tree().process_frame
	_check("pausa congela o jogo", player.global_position == frozen and not lab.controls.visible)
	lab.set_paused(false)
	lab.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check("app em segundo plano pausa", get_tree().paused)
	lab.set_paused(false)

	# Sentinela.
	var guard: Sentinel = lab.current_zone().sentinel(Vector3(0, -1.2, -6.0), Vector3.BACK)
	player.respawn(Vector3(0, -1.15, -1.5))
	await _frames(100)
	_check("sentinela alerta e atira", guard.state == Sentinel.State.FIRING and player.health < 100.0)
	var wall := PhysicsCube.new()
	wall.setup(false)
	lab.current_zone().add_child(wall)
	wall.freeze = true
	wall.global_position = Vector3(0, 0.05, -4.5)
	player.global_position = Vector3(0, -1.15, -1.5)
	await _frames(10)
	_check("cubo bloqueia a visão do sentinela", guard.state == Sentinel.State.IDLE)


func _test_console() -> void:
	await _load("res://scenes/MainTestLab.tscn")
	var console: CommandRegistry = lab.console.registry
	lab.open_console()
	_check("console fechado sem modo desenvolvedor", not lab.console.visible and not get_tree().paused)
	SaveManager.set_value("dev_mode", true)
	lab.open_console()
	_check("console abre no modo desenvolvedor", lab.console.visible and get_tree().paused)
	lab.console.close()
	_check("fechar o console devolve o controle", not get_tree().paused and lab.controls.visible)
	_check("help lista os comandos", "set_gravity" in console.execute("help"))
	_check("comando desconhecido avisa", "desconhecido" in console.execute("voar"))
	for bad: String in ["tp 1 2", "tp a b c", "tp 1 -50 1", "tp inf 0 0", "set_gravity -1", "set_gravity abc", "set_timescale 0"]:
		_check("recusa '%s'" % bad, console.execute(bad).begins_with("erro"))
	console.execute("tp 2 3 -5")
	_check("tp move o jogador", player.global_position.is_equal_approx(Vector3(2, 3, -5)))
	console.execute("noclip")
	await _frames(30)
	_check("noclip flutua sem colisão", player.noclip and player.collision_layer == 0 and absf(player.global_position.y - 3.0) < 0.01)
	console.execute("clip")
	_check("clip restaura as colisões", not player.noclip and player.collision_layer == GameConfig.LAYER_PLAYER)
	console.execute("god")
	player.damage(500.0)
	_check("god impede dano", player.health == 100.0)
	console.execute("set_gravity 9")
	_check("set_gravity vale para jogador e cubos", GameConfig.gravity == 9.0)
	console.execute("set_timescale 0.5")
	_check("set_timescale", Engine.time_scale == 0.5)
	console.execute("set_timescale 1")
	console.execute("set_gravity 18")
	player.set_device(false)
	_check("sem dispositivo não dispara", not lab.shoot(0))
	console.execute("give_portal_device")
	_check("give_portal_device", player.has_device)
	console.execute("reset_player")
	await _frames(5)
	var before: int = lab.current_zone().get_child_count()
	console.execute("spawn_cube")
	console.execute("spawn_turret")
	_check("spawn_cube e spawn_turret", lab.current_zone().get_child_count() == before + 2)
	for i: int in 20:
		console.execute("spawn_cube")
	_check("limite de objetos criados", console.execute("spawn_cube").begins_with("erro"))
	console.execute("reset_room")
	await _frames(5)
	_check("reset_room remove o que foi criado", lab.current_zone().get_child_count() <= before)
	console.execute("portal_debug")
	_check("status mostra coordenadas e fendas", "fenda A" in console.execute("status"))
	console.execute("show_fps")
	_check("show_fps", SaveManager.get_value("show_fps"))


func _test_ui() -> void:
	await _load("res://scenes/chambers/Weight.tscn")
	var controls: MobileControls = lab.controls
	var start: Vector3 = player.global_position
	_touch(controls, 0, controls.joystick_home(), true)
	_drag(controls, 0, controls.joystick_home() + Vector2(0, -200), Vector2(0, -200))
	await _frames(40)
	_check("joystick move para a frente", player.global_position.z < start.z - 2.0)
	var yaw: float = player.rotation.y
	var look := Vector2(controls.size.x * 0.6, controls.size.y * 0.3)
	_touch(controls, 1, look, true)
	_drag(controls, 1, look + Vector2(40, 0), Vector2(40, 0))
	_touch(controls, 2, controls.button_center("jump"), true)
	await _frames(6)
	_check("multitoque: andar, olhar e pular", player.rotation.y < yaw and player.velocity.y > 0.0 and player.touch_move.y < -0.9)
	controls.release_all()
	_check("soltar zera o movimento", player.touch_move == Vector2.ZERO)
	SaveManager.set_value("dev_mode", true)
	for screen: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(960, 720)]:
		for s: float in [0.7, 1.0, 1.4]:
			SaveManager.set_value("control_scale", s)
			controls.size = screen
			var ok: bool = true
			var names: Array[String] = controls.button_names()
			for i: int in names.size():
				var at: Vector2 = controls.button_center(names[i])
				ok = ok and Rect2(Vector2.ZERO, screen).has_point(at)
				for j: int in range(i + 1, names.size()):
					ok = ok and at.distance_to(controls.button_center(names[j])) > (controls.button_radius(names[i]) + controls.button_radius(names[j])) * 0.95
			_check("botões sem sobreposição em %dx%d escala %.1f" % [screen.x, screen.y, s], ok)
	SaveManager.set_value("sensitivity", 99.0)
	SaveManager.load_settings()
	_check("opções limitadas e salvas", is_equal_approx(SaveManager.get_value("sensitivity"), 3.0))


# --- Ferramentas do jogador automático ---

func _load(path: String) -> void:
	SaveManager.set_value("sensitivity", 1.0)
	SaveManager.set_value("control_scale", 1.0)
	SaveManager.set_value("dev_mode", false)
	lab = load(path).instantiate()
	add_child(lab)
	player = lab.player
	await _frames(40)


func _unload() -> void:
	get_tree().paused = false
	if is_instance_valid(lab):
		lab.queue_free()
		await _frames(3)


func _origin(zone: int) -> Vector3:
	return lab.zones[zone].position


func _local(zone: int) -> Vector3:
	return player.global_position - _origin(zone)


func _find(zone: int, type: String) -> Node:
	for node: Node in lab.zones[zone].get_children():
		var script: Script = node.get_script()
		if script != null and script.get_global_name() == type:
			return node
	return null


func _cube(zone: int) -> PhysicsCube:
	return _find(zone, "PhysicsCube")


func _aim(point: Vector3) -> void:
	var to: Vector3 = point - player.camera.global_position
	player.rotation.y = atan2(-to.x, -to.z)
	player.head.rotation.x = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.54, 1.54)
	await _frames(3)


func _shoot(index: int, point: Vector3) -> bool:
	await _aim(point)
	var ok: bool = lab.shoot(index)
	await _frames(3)
	return ok


func _use(point: Vector3) -> void:
	await _aim(point)
	player.interact()
	await _frames(15)


func _put_down() -> void:
	player.rotation.y = 0.0
	player.head.rotation.x = -0.75
	await _frames(30)
	player.drop()


## Anda até o ponto (ou até a condição). Para ao chegar.
func _walk(target: Vector3, done: Callable = Callable(), limit: int = 600) -> void:
	for i: int in limit:
		if done.is_valid() and done.call():
			break
		var to: Vector3 = target - player.global_position
		to.y = 0.0
		if not done.is_valid() and to.length() < 0.12:
			break
		var local: Vector3 = player.global_transform.basis.inverse() * to
		player.touch_move = Vector2(local.x, local.z).limit_length(1.0) if to.length() < 0.6 \
			else Vector2(local.x, local.z).normalized()
		await get_tree().physics_frame
	player.touch_move = Vector2.ZERO
	await _frames(8)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _until(condition: Callable, limit: int = 900) -> void:
	for i: int in limit:
		if condition.call():
			return
		await get_tree().physics_frame


func _touch(controls: MobileControls, index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	controls._input(event)


func _drag(controls: MobileControls, index: int, at: Vector2, relative: Vector2) -> void:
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
		var where: String = str(player.global_position) if is_instance_valid(player) else ""
		print("FALHOU  ", title, "  ", where)
