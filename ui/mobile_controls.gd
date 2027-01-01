class_name MobileControls
extends Control
## Controles multitoque: joystick à esquerda, arraste da câmera à direita e botões.
## Cada dedo é rastreado pelo índice; arrastar a partir de um botão também gira a câmera.

signal move_changed(value: Vector2)
signal looked(pixels: Vector2)
signal jump_pressed
signal fire_pressed(index: int)
signal interact_pressed
signal close_pressed
signal pause_pressed
signal console_pressed

const JOYSTICK_RADIUS: float = 95.0
const MARGIN: float = 40.0
const DEAD_ZONE: float = 0.12
## Botões ancorados no canto inferior direito: deslocamento a partir do PULAR e raio.
const BUTTONS: Dictionary = {
	"jump": [Vector2(0, 0), 70.0, "PULAR"],
	"fire_a": [Vector2(-20, -170), 58.0, "A"],
	"fire_b": [Vector2(-160, -105), 58.0, "B"],
	"interact": [Vector2(-175, 30), 48.0, "USAR"],
}

var _move_finger: int = -1
var _look_finger: int = -1
var _held: Dictionary = {}
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO
var _prompt: String = ""


func _ready() -> void:
	SaveManager.settings_changed.connect(queue_redraw)
	resized.connect(release_all)


func control_scale() -> float:
	return float(SaveManager.get_value("control_scale"))


func joystick_radius() -> float:
	return JOYSTICK_RADIUS * control_scale()


func joystick_home() -> Vector2:
	var offset: float = MARGIN + joystick_radius()
	return Vector2(offset, size.y - offset)


func button_center(name: String) -> Vector2:
	var corner: float = MARGIN + 70.0 * control_scale()
	if name == "pause":
		return Vector2(size.x - MARGIN - 36.0 * control_scale(), MARGIN + 36.0 * control_scale())
	if name == "close":
		return button_center("pause") + Vector2(0, 100) * control_scale()
	if name == "console":
		return button_center("pause") + Vector2(-100, 0) * control_scale()
	return size - Vector2(corner, corner) + (BUTTONS[name][0] as Vector2) * control_scale()


func button_radius(name: String) -> float:
	var base: float = BUTTONS[name][1] if BUTTONS.has(name) else 36.0
	return base * control_scale()


func button_names() -> Array[String]:
	var names: Array[String] = ["jump", "fire_a", "fire_b", "interact", "pause", "close"]
	if SaveManager.get_value("dev_mode"):
		names.append("console")
	return names


func set_prompt(text: String) -> void:
	if text != _prompt:
		_prompt = text
		queue_redraw()


func release_all() -> void:
	_move_finger = -1
	_look_finger = -1
	_held.clear()
	_knob = Vector2.ZERO
	move_changed.emit(Vector2.ZERO)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _move_finger:
			_move_to(drag.position)
		elif drag.index == _look_finger or _held.has(drag.index):
			looked.emit(drag.relative)


func _press(index: int, at: Vector2) -> void:
	for name: String in button_names():
		if at.distance_to(button_center(name)) <= button_radius(name) * 1.1:
			_held[index] = name
			queue_redraw()
			match name:
				"jump": jump_pressed.emit()
				"fire_a": fire_pressed.emit(0)
				"fire_b": fire_pressed.emit(1)
				"interact": interact_pressed.emit()
				"close": close_pressed.emit()
				"pause": pause_pressed.emit()
				"console": console_pressed.emit()
			return
	if _move_finger == -1 and at.x < size.x * 0.45:
		_move_finger = index
		_origin = at
		_move_to(at)
	elif _look_finger == -1 and at.x >= size.x * 0.45:
		_look_finger = index
	queue_redraw()


func _release(index: int) -> void:
	if index == _move_finger:
		_move_finger = -1
		_knob = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
	if index == _look_finger:
		_look_finger = -1
	_held.erase(index)
	queue_redraw()


func _move_to(at: Vector2) -> void:
	_knob = ((at - _origin) / joystick_radius()).limit_length(1.0)
	move_changed.emit(_knob if _knob.length() > DEAD_ZONE else Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = _origin if _move_finger != -1 else joystick_home()
	draw_circle(center, joystick_radius(), Color(1, 1, 1, 0.12))
	draw_arc(center, joystick_radius(), 0.0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
	draw_circle(center + _knob * joystick_radius(), joystick_radius() * 0.42, Color(1, 1, 1, 0.45))

	var font: Font = ThemeDB.fallback_font
	for name: String in button_names():
		var at: Vector2 = button_center(name)
		var radius: float = button_radius(name)
		var fill := Color(0, 0, 0, 0.4)
		if name == "fire_a" or name == "fire_b":
			fill = Color(Portal.COLORS[0 if name == "fire_a" else 1], 0.55)
		if name in _held.values():
			fill.a = 0.85
		draw_circle(at, radius, fill)
		draw_arc(at, radius, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
		var label: String = BUTTONS[name][2] if BUTTONS.has(name) else {"pause": "II", "close": "X", "console": ">_"}[name]
		if name == "interact" and not _prompt.is_empty():
			label = _prompt
		var font_size: int = int((34 if name.begins_with("fire") else 22) * control_scale())
		draw_string(font, at + Vector2(-radius, font_size * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size)
