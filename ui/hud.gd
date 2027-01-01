class_name Hud
extends Control
## Mira (mostra as fendas abertas), objetivo, mensagens, vida e FPS.

var _message_time: float = 0.0
var _objective: Label
var _message: Label
var _fps: Label
var _portals: Array[bool] = [false, false]
var _aim_valid: bool = false
var _health: float = 1.0


func _ready() -> void:
	_objective = _label(24, Control.PRESET_TOP_WIDE, 20.0)
	_message = _label(22, Control.PRESET_TOP_WIDE, 62.0)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.offset_left = 270.0
	_message.offset_right = -270.0
	_fps = _label(20, Control.PRESET_TOP_LEFT, 20.0)
	_fps.position.x = 24.0


func _process(delta: float) -> void:
	_fps.visible = SaveManager.get_value("show_fps")
	if _fps.visible:
		_fps.text = "%d FPS" % Engine.get_frames_per_second()
	if _message_time > 0.0:
		_message_time -= delta / maxf(Engine.time_scale, 0.1)
		_message.visible = _message_time > 0.0


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	draw_circle(middle, 3.0, Color(0.25, 0.9, 0.5) if _aim_valid else Color(1, 1, 1, 0.9))
	for i: int in 2:
		var from: float = PI * 0.6 if i == 0 else -PI * 0.4
		draw_arc(middle, 13.0, from, from + PI * 0.8, 16, Color(Portal.COLORS[i], 1.0 if _portals[i] else 0.25), 4.0 if _portals[i] else 2.0)
	if _health < 1.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0, 0, (1.0 - _health) * 0.35))


func set_objective(text: String) -> void:
	_objective.text = text


func set_portals(a: bool, b: bool) -> void:
	_portals = [a, b]
	queue_redraw()


func set_aim(valid: bool) -> void:
	if valid != _aim_valid:
		_aim_valid = valid
		queue_redraw()


func set_health(fraction: float) -> void:
	if not is_equal_approx(fraction, _health):
		_health = fraction
		queue_redraw()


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
