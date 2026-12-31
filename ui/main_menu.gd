extends Control
## Menu principal. A seleção de salas entra na Etapa 5, quando houver mais salas.


func _ready() -> void:
	get_tree().paused = false
	var box: VBoxContainer = UiFactory.column(self, "Laboratório de Fendas")
	var version := Label.new()
	version.text = "Protótipo %s — Etapa 1: movimentação e toque" % ProjectSettings.get_setting("application/config/version")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(version)
	UiFactory.button(box, "Iniciar treinamento", func() -> void:
		get_tree().change_scene_to_file("res://scenes/MainTestLab.tscn"))
	UiFactory.button(box, "Opções", _open_settings)
	UiFactory.button(box, "Sair", func() -> void: get_tree().quit())


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _open_settings() -> void:
	var settings: SettingsMenu = load("res://ui/settings_menu.tscn").instantiate()
	settings.closed.connect(settings.queue_free)
	add_child(settings)
