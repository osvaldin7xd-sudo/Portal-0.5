class_name ChamberManager
extends Node3D
## Monta a sala escolhida e coordena objetivos, pontos de retorno, reinício,
## pausa, qualidade gráfica e interface.

@export var room_script: Script

var room: Room
var zones: Array[Zone] = []
var current: int = 0
var finished: bool = false
var portal_debug: bool = false
var _frame: int = 0
var _ghost: MeshInstance3D

@onready var player: PlayerController = $Player
@onready var portals: PortalManager = $Portals
@onready var controls: MobileControls = $Interface/MobileControls
@onready var hud: Hud = $Interface/Hud
@onready var pause_menu: PauseMenu = $Interface/PauseMenu
@onready var console: DeveloperConsole = $Interface/Console
@onready var overlay: DebugOverlay = $Interface/DebugOverlay
@onready var sun: DirectionalLight3D = $Sun


func _ready() -> void:
	room = room_script.new() as Room if room_script != null else null
	if room == null:
		var error := Label.new()
		error.text = "Erro ao iniciar: a sala não pôde ser carregada."
		$Interface.add_child(error)
		set_physics_process(false)
		return
	_set_gravity(GameConfig.DEFAULT_GRAVITY)
	portals.player = player
	player.portals = portals
	overlay.chamber = self
	console.setup(self)
	for i: int in room.zone_lengths().size():
		zones.append(_build_zone(i))
	_create_ghost()
	_connect_interface()
	portals.changed.connect(_wake_props)
	player.too_heavy.connect(func() -> void: hud.show_message("Pesado demais para carregar. Empurre.", 2.0))
	SaveManager.settings_changed.connect(_apply_settings)
	_apply_settings()
	player.respawn(checkpoint())
	_enter_zone(0)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameConfig.gravity = GameConfig.DEFAULT_GRAVITY


func _build_zone(index: int) -> Zone:
	AssetLibrary.apply_quality(int(SaveManager.get_value("quality")))
	var lengths: Array[float] = room.zone_lengths()
	var zone := Zone.new()
	zone.name = "Zone%d" % index
	zone.index = index
	zone.length = lengths[index]
	for i: int in index:
		zone.position.z -= lengths[i]
	zone.portals = portals
	zone.player = player
	add_child(zone)
	room.build(zone)
	zone.finish_build()
	return zone


func checkpoint() -> Vector3:
	return zones[current].position + zones[current].start


## Destrói e monta de novo a zona atual, e devolve o jogador ao início dela.
func reset_room() -> void:
	player.drop()
	portals.clear()
	controls.release_all()
	var old: Zone = zones[current]
	# O jogador sai do lugar antes de os novos sensores existirem.
	player.respawn(checkpoint())
	remove_child(old)
	old.queue_free()
	zones[current] = _build_zone(current)
	finished = false
	_enter_zone(current)


## Volta ao ponto inicial da instalação sem remontar as salas.
func reset_player() -> void:
	portals.clear()
	controls.release_all()
	current = 0
	player.respawn(checkpoint())
	_enter_zone(0)


func set_gravity(value: float) -> void:
	_set_gravity(value)
	get_tree().call_group("props", "set_sleeping", false)


# Acorda os objetos e solta os que estão em cima de uma fenda no chão.
func _wake_props() -> void:
	for node: Node in get_tree().get_nodes_in_group("props"):
		var item := node as PhysicsProp
		item.sleeping = false
		if not portals.both_placed() or item.holder != null:
			continue
		for portal: Portal in portals.portals:
			var local: Vector3 = portal.global_transform.affine_inverse() * item.global_position
			if portal.global_transform.basis.z.y > 0.7 and absf(local.z) < item.half.y + 0.1 \
					and Vector2(local.x / GameConfig.PORTAL_HALF_WIDTH, local.y / GameConfig.PORTAL_HALF_HEIGHT).length() < 1.0:
				item.linear_velocity.y = -1.5


func _set_gravity(value: float) -> void:
	GameConfig.gravity = value
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, value)


func current_zone() -> Zone:
	return zones[current]


func _zone_at(z: float) -> int:
	for i: int in zones.size():
		if z > zones[i].position.z - zones[i].length:
			return i
	return zones.size() - 1


func _enter_zone(index: int) -> void:
	current = index
	var zone: Zone = zones[index]
	if zones.size() == 1:
		hud.set_objective("%s: chegue à área verde" % zone.title)
	else:
		hud.set_objective("Zona %d/%d: %s" % [index + 1, zones.size(), zone.title])
	hud.show_message(zone.hint, 8.0)
	_update_visibility()


# Só desenha a zona atual, as que têm uma fenda aberta e as vizinhas delas quando
# a porta entre as duas não está fechada. Física e colisão continuam em todas.
func _update_visibility() -> void:
	var seeds: Array[int] = [current]
	for portal: Portal in portals.portals:
		if portal.placed and is_instance_valid(portal.host):
			for i: int in zones.size():
				if zones[i].is_ancestor_of(portal.host):
					seeds.append(i)
	for i: int in zones.size():
		var wanted: bool = false
		for source: int in seeds:
			if i == source or (absi(i - source) == 1 and (player.noclip or _open_between(mini(i, source)))):
				wanted = true
		zones[i].visible = wanted


func _open_between(first: int) -> bool:
	var gate: Door = zones[first].exit_door
	return gate == null or gate.state != Door.State.CLOSED


func _physics_process(_delta: float) -> void:
	if player.global_position.y < GameConfig.KILL_HEIGHT and not player.noclip:
		_return_player("Você caiu. Voltando ao último ponto seguro.")
	var index: int = _zone_at(player.global_position.z + 1.0)
	if index != current and (player.is_on_floor() or player.noclip):
		if index > current:
			hud.show_message("Zona concluída!", 2.0)
		_enter_zone(index)
	var last: Zone = zones[zones.size() - 1]
	if not finished and last.exit_reached:
		finished = true
		SaveManager.set_completed(room.id())
		hud.set_objective("%s: concluído ✔" % room.title())
		hud.show_message("Sala concluída! Abra a pausa para reiniciar ou voltar ao menu.", 10.0)
	hud.set_health(player.health / GameConfig.MAX_HEALTH)
	_frame += 1
	if _frame % 6 == 0:
		_update_aim()
		_update_visibility()


func _return_player(message: String) -> void:
	controls.release_all()
	player.respawn(checkpoint())
	hud.show_message(message)


# Prévia da fenda e texto do botão USAR (10 vezes por segundo).
func _update_aim() -> void:
	var camera: Camera3D = player.camera
	var found: Dictionary = {}
	if player.has_device:
		found = portals.evaluate(0, camera.global_position, -camera.global_transform.basis.z)
		if found.is_empty():
			found = portals.evaluate(1, camera.global_position, -camera.global_transform.basis.z)
	_ghost.visible = not found.is_empty()
	if _ghost.visible:
		var at: Transform3D = found["transform"]
		_ghost.global_transform = at.translated_local(Vector3(0, 0, 0.04))
	hud.set_aim(_ghost.visible)
	var target: Object = player.look_target()
	var prompt: String = ""
	if player.held != null:
		prompt = "SOLTAR"
	elif target is PhysicsProp:
		prompt = "PEGAR" if (target as PhysicsProp).can_carry() else "PESADO"
	elif target != null and target.has_method("interact"):
		prompt = "USAR"
	controls.set_prompt(prompt)


func _create_ghost() -> void:
	# Contorno oval no plano XY, onde a fenda vai aparecer.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i: int in 41:
		var angle: float = TAU * i / 40.0
		tool.add_vertex(Vector3(cos(angle) * GameConfig.PORTAL_HALF_WIDTH, sin(angle) * GameConfig.PORTAL_HALF_HEIGHT, 0.0))
	_ghost = MeshInstance3D.new()
	_ghost.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.1, 0.1, 0.1)
	_ghost.material_override = material
	_ghost.layers = Portal.VISUAL_LAYER
	_ghost.visible = false
	add_child(_ghost)


func shoot(index: int) -> bool:
	# Com um objeto na mão, os botões de disparo o arremessam.
	if player.held != null:
		player.throw_held()
		return false
	if not player.has_device:
		return false
	var camera: Camera3D = player.camera
	var placed: bool = portals.shoot(index, camera.global_position, -camera.global_transform.basis.z)
	if not placed:
		hud.show_message("Essa superfície não aceita fenda. Mire em um painel claro.", 2.0)
	_update_visibility()
	return placed


func close_portals() -> void:
	portals.clear()
	_update_visibility()


func _connect_interface() -> void:
	controls.move_changed.connect(func(value: Vector2) -> void: player.touch_move = value)
	controls.looked.connect(player.add_look)
	controls.jump_pressed.connect(player.request_jump)
	controls.interact_pressed.connect(player.interact)
	controls.fire_pressed.connect(shoot)
	controls.close_pressed.connect(close_portals)
	controls.pause_pressed.connect(set_paused.bind(true))
	controls.console_pressed.connect(open_console)
	portals.changed.connect(func() -> void:
		hud.set_portals(portals.portals[0].placed, portals.portals[1].placed))
	player.died.connect(_return_player.bind("Você foi atingido. Tente de outro jeito."))
	pause_menu.resume_requested.connect(set_paused.bind(false))
	pause_menu.restart_requested.connect(func() -> void:
		reset_room()
		set_paused(false))
	pause_menu.menu_requested.connect(func() -> void:
		set_paused(false)
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	console.closed.connect(set_paused.bind(false))


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("pause"):
		set_paused(true)
	elif event.is_action_pressed("console"):
		open_console()
	elif event.is_action_pressed("interact"):
		player.interact()
	elif event.is_action_pressed("fire_a"):
		shoot(0)
	elif event.is_action_pressed("fire_b"):
		shoot(1)
	elif event.is_action_pressed("close_portals"):
		close_portals()
	elif event is InputEventMouseButton and event.is_pressed() and not DisplayServer.is_touchscreen_available():
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif button == MOUSE_BUTTON_LEFT:
			shoot(0)
		elif button == MOUSE_BUTTON_RIGHT:
			shoot(1)


func _notification(what: int) -> void:
	if not is_node_ready() or room == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if console.visible:
			console.close()
		else:
			set_paused(not get_tree().paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		set_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile") and not console.visible:
		set_paused(true)


func set_paused(paused: bool) -> void:
	controls.release_all()
	get_tree().paused = paused
	controls.visible = not paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if not console.visible:
			pause_menu.open()
	else:
		pause_menu.close()
		console.visible = false


func open_console() -> void:
	if not SaveManager.get_value("dev_mode"):
		return
	console.open()
	set_paused(true)


func _apply_settings() -> void:
	var quality: int = SaveManager.get_value("quality")
	var viewport: Viewport = get_viewport()
	viewport.scaling_3d_scale = GameConfig.QUALITY_RENDER_SCALE[quality]
	viewport.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	AssetLibrary.apply_quality(quality)
	get_tree().call_group("lamp_lights", "set_visible", quality > 0)
	# Na Baixa não há luzes pontuais: a luz ambiente e a direcional compensam.
	var environment: Environment = $WorldEnvironment.environment
	environment.ambient_light_energy = 0.7 if quality == 0 else 0.42
	sun.light_energy = 0.55 if quality == 0 else 0.22
	Engine.max_fps = GameConfig.FPS_LIMITS[int(SaveManager.get_value("max_fps"))]
