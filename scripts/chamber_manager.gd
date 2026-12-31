class_name ChamberManager
extends Node3D
## Sala de treinamento da Etapa 1: monta o cenário, controla objetivos,
## reinício, queda no vazio e pausa.

const TARGETS_TOTAL: int = 3
const AIM_TIME: float = 0.35
const WALL := Color(0.62, 0.66, 0.72)
const FLOOR := Color(0.30, 0.33, 0.39)
const PLATFORM := Color(0.45, 0.49, 0.57)
const RAMP := Color(0.22, 0.46, 0.52)
const EDGE := Color(1.0, 0.72, 0.15)
const TARGET_OFF := Color(0.95, 0.35, 0.30)
const TARGET_ON := Color(0.25, 0.88, 0.55)

var targets_hit: int = 0
var finished: bool = false
var _aimed: StaticBody3D = null
var _aim_time: float = 0.0
var _spawn: Transform3D
var _checkpoint: Transform3D
var _targets: Array[StaticBody3D] = []

@onready var player: PlayerController = $Player
@onready var controls: MobileControls = $Interface/MobileControls
@onready var hud: Hud = $Interface/Hud
@onready var pause_menu: PauseMenu = $Interface/PauseMenu
@onready var environment_root: Node3D = $Environment
@onready var sun: DirectionalLight3D = $Sun


func _ready() -> void:
	_spawn = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 12.0))
	_build_room()
	controls.move_changed.connect(func(value: Vector2) -> void: player.touch_move = value)
	controls.looked.connect(player.add_look)
	controls.jump_pressed.connect(player.request_jump)
	controls.pause_pressed.connect(set_paused.bind(true))
	pause_menu.resume_requested.connect(set_paused.bind(false))
	pause_menu.restart_requested.connect(func() -> void:
		reset_room()
		set_paused(false))
	pause_menu.menu_requested.connect(func() -> void:
		set_paused(false)
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
	SaveManager.settings_changed.connect(_apply_quality)
	_apply_quality()
	reset_room()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if player.global_position.y < GameConfig.KILL_HEIGHT:
		player.respawn(_checkpoint)
		controls.release_all()
		hud.show_message("Você caiu. Voltando ao último ponto seguro.")
	_update_aim(delta)
	var at: Vector3 = player.global_position
	if player.is_on_floor():
		if at.z < -6.0 and at.y > 1.0:
			_checkpoint = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, -6.5))
		if not finished and at.z < -11.5 and absf(at.x) < 2.0 and targets_hit == TARGETS_TOTAL:
			finished = true
			hud.show_message("Treinamento concluído!", 6.0)
			_update_objective()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		set_paused(true)
	elif event is InputEventMouseButton and event.is_pressed() and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		set_paused(not get_tree().paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		set_paused(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"):
		set_paused(true)


func set_paused(paused: bool) -> void:
	controls.release_all()
	get_tree().paused = paused
	controls.visible = not paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_menu.open()
	else:
		pause_menu.close()


func reset_room() -> void:
	targets_hit = 0
	finished = false
	_aimed = null
	_aim_time = 0.0
	_checkpoint = _spawn
	for target: StaticBody3D in _targets:
		_paint(target, TARGET_OFF)
		target.set_meta("hit", false)
	controls.release_all()
	player.respawn(_spawn)
	_update_objective()
	hud.show_message("Arraste à direita para mirar nos 3 painéis vermelhos.", 5.0)


func get_targets() -> Array[StaticBody3D]:
	return _targets


func _update_aim(delta: float) -> void:
	var camera: Camera3D = player.camera
	var from: Vector3 = camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_transform.basis.z * 40.0, 1)
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var collider: Object = result.get("collider")
	var target: StaticBody3D = collider as StaticBody3D
	if target == null or not target.has_meta("hit") or target.get_meta("hit"):
		_aimed = null
		_aim_time = 0.0
		return
	if target != _aimed:
		_aimed = target
		_aim_time = 0.0
	_aim_time += delta
	if _aim_time >= AIM_TIME:
		target.set_meta("hit", true)
		_paint(target, TARGET_ON)
		targets_hit += 1
		_update_objective()
		if targets_hit == TARGETS_TOTAL:
			hud.show_message("Mira concluída. Suba a rampa, salte o vão e chegue à saída.", 5.0)


func _update_objective() -> void:
	if finished:
		hud.set_objective("Objetivos concluídos: 2/2")
	elif targets_hit < TARGETS_TOTAL:
		hud.set_objective("Objetivo 1/2: mire nos painéis (%d/%d)" % [targets_hit, TARGETS_TOTAL])
	else:
		hud.set_objective("Objetivo 2/2: alcance a área verde")


func _paint(body: StaticBody3D, color: Color) -> void:
	(body.get_child(0) as MeshInstance3D).material_override = LabBuilder.material(color, 0.6)


func _apply_quality() -> void:
	var quality: int = SaveManager.get_value("quality")
	var viewport: Viewport = get_viewport()
	viewport.scaling_3d_scale = GameConfig.QUALITY_RENDER_SCALE[quality]
	viewport.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	sun.shadow_enabled = quality == 2


func _build_room() -> void:
	var root: Node3D = environment_root
	# Piso inicial, plataforma, vão (sem piso), segunda plataforma e área final.
	LabBuilder.box(root, Vector3(0, -0.5, 6.0), Vector3(16, 1, 18), FLOOR)
	LabBuilder.box(root, Vector3(0, 0.6, -0.5), Vector3(16, 1.2, 5), PLATFORM)
	LabBuilder.box(root, Vector3(0, 0.6, -7.75), Vector3(16, 1.2, 4.5), PLATFORM)
	LabBuilder.box(root, Vector3(0, -0.5, -12.5), Vector3(16, 1, 5), FLOOR)
	# Rampa de 0 a 1,2 m, entre z = 6 e z = 2.
	var run: float = 4.0
	var rise: float = 1.2
	var angle: float = atan2(rise, run)
	var ramp_size := Vector3(16, 0.2, sqrt(run * run + rise * rise))
	var normal := Vector3(0, cos(angle), sin(angle))
	var ramp: StaticBody3D = LabBuilder.box(root, Vector3(0, rise * 0.5, 4.0) - normal * 0.1, ramp_size, RAMP)
	ramp.rotation.x = angle
	# Linhas do piso para dar noção de distância.
	for z: float in [14.0, 12.0, 10.0, 8.0]:
		LabBuilder.box(root, Vector3(0, 0.003, z), Vector3(16, 0.006, 0.06), PLATFORM)
	# Faixas no começo e no alto da rampa.
	LabBuilder.box(root, Vector3(0, 0.008, 6.1), Vector3(16, 0.016, 0.2), EDGE, 0.5)
	LabBuilder.box(root, Vector3(0, 1.205, 1.9), Vector3(16, 0.02, 0.2), EDGE, 0.5)
	# Faixas de aviso nas bordas do vão.
	LabBuilder.box(root, Vector3(0, 1.205, -2.85), Vector3(16, 0.02, 0.3), EDGE, 0.5)
	LabBuilder.box(root, Vector3(0, 1.205, -5.65), Vector3(16, 0.02, 0.3), EDGE, 0.5)
	# Paredes (descem até o fundo do vão).
	LabBuilder.box(root, Vector3(-8.5, 0.0, 0.0), Vector3(1, 14, 31), WALL)
	LabBuilder.box(root, Vector3(8.5, 0.0, 0.0), Vector3(1, 14, 31), WALL)
	LabBuilder.box(root, Vector3(0, 0.0, 15.5), Vector3(18, 14, 1), WALL)
	LabBuilder.box(root, Vector3(0, 0.0, -15.5), Vector3(18, 14, 1), WALL)
	# Área de saída.
	LabBuilder.box(root, Vector3(0, 0.01, -13.0), Vector3(4, 0.02, 3), TARGET_ON, 0.8)
	# Painéis de mira.
	for spot: Vector3 in [Vector3(-7.95, 2.4, 8.0), Vector3(7.95, 3.6, 6.0), Vector3(-3.0, 4.6, -14.95)]:
		var size := Vector3(0.1, 1.2, 1.2) if absf(spot.x) > 7.0 else Vector3(1.2, 1.2, 0.1)
		var target: StaticBody3D = LabBuilder.box(root, spot, size, TARGET_OFF, 0.6)
		target.set_meta("hit", false)
		_targets.append(target)
	# Iluminação industrial (faixas emissivas, sem custo de luzes extras).
	for z: float in [10.0, 3.0, -4.0, -11.0]:
		LabBuilder.box(root, Vector3(-7.9, 5.5, z), Vector3(0.1, 0.2, 4.0), Color(0.7, 0.9, 1.0), 1.5)
		LabBuilder.box(root, Vector3(7.9, 5.5, z), Vector3(0.1, 0.2, 4.0), Color(0.7, 0.9, 1.0), 1.5)
