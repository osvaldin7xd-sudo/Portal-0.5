class_name Hud
extends Control
## Mira, objetivo atual, mensagens temporárias e contador de FPS.

var _message_time: float = 0.0
var _objective: Label
var _message: Label
var _fps: Label


func _ready() -> void:
	_objective = _label(24, Control.PRESET_TOP_WIDE, 24.0)
	_message = _label(26, Control.PRESET_TOP_WIDE, 70.0)
	_fps = _label(20, Control.PRESET_TOP_LEFT, 24.0)
	_fps.position.x = 24.0


func _process(delta: float) -> void:
	_fps.visible = SaveManager.get_value("show_fps")
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if _message_time > 0.0:
		_message_time -= delta
		_message.visible = _message_time > 0.0


func _draw() -> void:
	draw_circle(size * 0.5, 4.0, Color(1, 1, 1, 0.9))
	draw_arc(size * 0.5, 12.0, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)


func set_objective(text: String) -> void:
	_objective.text = text


func show_message(text: String, seconds: float = 3.0) -> void:
	_message.text = text
	_message.visible = true
	_message_time = seconds


func _label(font_size: int, preset: Control.LayoutPreset, top: float) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	label.set_anchors_and_offsets_preset(preset)
	label.position.y = top
	if preset == Control.PRESET_TOP_WIDE:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label
