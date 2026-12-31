class_name PauseMenu
extends Control
## Menu de pausa. Continua processando enquanto o jogo está pausado.

signal resume_requested
signal restart_requested
signal menu_requested

var _settings: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box: VBoxContainer = UiFactory.column(self, "Pausa", true)
	UiFactory.button(box, "Continuar", func() -> void: resume_requested.emit())
	UiFactory.button(box, "Reiniciar sala", func() -> void: restart_requested.emit())
	UiFactory.button(box, "Opções", _open_settings)
	UiFactory.button(box, "Menu principal", func() -> void: menu_requested.emit())
	visible = false


func open() -> void:
	visible = true


func close() -> void:
	if _settings != null:
		_settings.queue_free()
		_settings = null
	visible = false


func _open_settings() -> void:
	if _settings != null:
		return
	var settings: SettingsMenu = load("res://ui/settings_menu.tscn").instantiate()
	_settings = settings
	settings.closed.connect(func() -> void:
		settings.queue_free()
		_settings = null)
	add_child(settings)
