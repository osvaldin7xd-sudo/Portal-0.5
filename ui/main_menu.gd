extends Control
## Menu principal e seleção de salas.

const ROOMS: Array = [
	["principal", "Laboratório principal", "res://scenes/MainTestLab.tscn"],
	["travessia", "Teste de Travessia", "res://scenes/chambers/Travel.tscn"],
	["peso", "Teste de Peso", "res://scenes/chambers/Weight.tscn"],
	["energia", "Teste de Energia", "res://scenes/chambers/Energy.tscn"],
	["combinado", "Teste Combinado", "res://scenes/chambers/Combined.tscn"],
]


func _ready() -> void:
	get_tree().paused = false
	var box: VBoxContainer = UiFactory.column(self, "Laboratório de Fendas")
	box.add_theme_constant_override("separation", 8)
	for room: Array in ROOMS:
		var done: String = "  ✔" if SaveManager.is_completed(room[0]) else ""
		var path: String = room[2]
		UiFactory.button(box, room[1] + done, func() -> void: get_tree().change_scene_to_file(path))
	var row := HBoxContainer.new()
	box.add_child(row)
	for button: Button in [UiFactory.button(row, "Opções", _open_settings),
			UiFactory.button(row, "Sair", func() -> void: get_tree().quit())]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var version := Label.new()
	version.text = "Versão %s" % ProjectSettings.get_setting("application/config/version")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(version)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _open_settings() -> void:
	var settings: SettingsMenu = load("res://ui/settings_menu.tscn").instantiate()
	settings.closed.connect(settings.queue_free)
	add_child(settings)
