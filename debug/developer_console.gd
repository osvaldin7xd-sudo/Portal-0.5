class_name DeveloperConsole
extends Control
## Console para tela de toque: histórico, campo de texto e sugestões.

signal closed

var registry := CommandRegistry.new()
var _log: RichTextLabel
var _input: LineEdit
var _hints: HFlowContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := ColorRect.new()
	background.color = Color(0.03, 0.05, 0.08, 0.92)
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)

	# O campo fica no alto para o teclado virtual não cobri-lo.
	var row := HBoxContainer.new()
	box.add_child(row)
	_input = LineEdit.new()
	_input.placeholder_text = "digite um comando (help)"
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.add_theme_font_size_override("font_size", 26)
	_input.custom_minimum_size.y = 60.0
	_input.text_changed.connect(_show_hints)
	_input.text_submitted.connect(submit)
	row.add_child(_input)
	UiFactory.button(row, " OK ", func() -> void: submit(_input.text))
	UiFactory.button(row, " Fechar ", close)
	_hints = HFlowContainer.new()
	box.add_child(_hints)
	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", 22)
	box.add_child(_log)
	visible = false


func setup(chamber: ChamberManager) -> void:
	registry.chamber = chamber
	_show_hints("")


func open() -> void:
	visible = true


func close() -> void:
	visible = false
	_input.release_focus()
	closed.emit()


func submit(line: String) -> void:
	if line.strip_edges().is_empty():
		return
	var result: String = registry.execute(line)
	print("[console] %s -> %s" % [line, result])
	if result == "\f":
		_log.clear()
	else:
		_log.add_text("> %s\n%s\n" % [line, result])
	_input.clear()
	_show_hints("")


func _show_hints(prefix: String) -> void:
	for child: Node in _hints.get_children():
		_hints.remove_child(child)
		child.queue_free()
	for command: String in registry.suggestions(prefix).slice(0, 9):
		var button := Button.new()
		button.text = command
		button.add_theme_font_size_override("font_size", 20)
		button.custom_minimum_size.y = 48.0
		button.pressed.connect(func() -> void:
			_input.text = command + " "
			_input.caret_column = _input.text.length())
		_hints.add_child(button)
