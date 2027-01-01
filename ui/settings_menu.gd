class_name SettingsMenu
extends Control
## Tela de opções: sensibilidade, eixo vertical, tamanho dos controles, gráficos e FPS.

signal closed


func _ready() -> void:
	var box: VBoxContainer = UiFactory.column(self, "Opções")
	box.add_theme_constant_override("separation", 6)
	_slider(box, "Sensibilidade da câmera", "sensitivity")
	_slider(box, "Tamanho dos controles", "control_scale")
	var row := HBoxContainer.new()
	box.add_child(row)
	_check(row, "Inverter eixo Y", "invert_y")
	_check(row, "Mostrar FPS", "show_fps")

	var quality := OptionButton.new()
	quality.custom_minimum_size.y = 52.0
	quality.add_theme_font_size_override("font_size", 24)
	quality.get_popup().add_theme_font_size_override("font_size", 28)
	for quality_name: String in GameConfig.QUALITY_NAMES:
		quality.add_item("Qualidade gráfica: " + quality_name)
	quality.selected = SaveManager.get_value("quality")
	quality.item_selected.connect(func(index: int) -> void: SaveManager.set_value("quality", index))
	box.add_child(quality)

	var fps := OptionButton.new()
	fps.custom_minimum_size.y = 52.0
	fps.add_theme_font_size_override("font_size", 24)
	fps.get_popup().add_theme_font_size_override("font_size", 28)
	for limit: int in GameConfig.FPS_LIMITS:
		fps.add_item("Limite de FPS: " + ("sem limite" if limit == 0 else str(limit)))
	fps.selected = SaveManager.get_value("max_fps")
	fps.item_selected.connect(func(index: int) -> void: SaveManager.set_value("max_fps", index))
	box.add_child(fps)
	_check(box, "Modo desenvolvedor (console)", "dev_mode")

	UiFactory.button(box, "Voltar", func() -> void: closed.emit())


func _slider(box: VBoxContainer, text: String, key: String) -> void:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 24)
	box.add_child(label)
	var slider := HSlider.new()
	var limit: Vector2 = SaveManager.LIMITS[key]
	slider.min_value = limit.x
	slider.max_value = limit.y
	slider.step = 0.1
	slider.custom_minimum_size.y = 40.0
	slider.value = SaveManager.get_value(key)
	label.text = "%s: %.1f" % [text, slider.value]
	slider.value_changed.connect(func(value: float) -> void:
		SaveManager.set_value(key, value)
		label.text = "%s: %.1f" % [text, value])
	box.add_child(slider)


func _check(box: BoxContainer, text: String, key: String) -> void:
	var check := Button.new()
	check.toggle_mode = true
	check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	check.custom_minimum_size.y = 52.0
	check.add_theme_font_size_override("font_size", 24)
	check.button_pressed = SaveManager.get_value(key)
	var describe := func(on: bool) -> String: return "%s: %s" % [text, "Sim" if on else "Não"]
	check.text = describe.call(check.button_pressed)
	check.toggled.connect(func(on: bool) -> void:
		SaveManager.set_value(key, on)
		check.text = describe.call(on))
	box.add_child(check)
