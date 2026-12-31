class_name MobileControls
extends Control
## Controles multitoque: joystick à esquerda, arraste da câmera à direita,
## botões de salto e pausa. Cada dedo é rastreado pelo seu índice.

signal move_changed(value: Vector2)
signal looked(pixels: Vector2)
signal jump_pressed
signal pause_pressed

const JOYSTICK_RADIUS: float = 95.0
const JUMP_RADIUS: float = 70.0
const PAUSE_RADIUS: float = 38.0
const MARGIN: float = 48.0
const DEAD_ZONE: float = 0.12

var _move_finger: int = -1
var _look_finger: int = -1
var _jump_finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO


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


func jump_center() -> Vector2:
	var offset: float = MARGIN + JUMP_RADIUS * control_scale()
	return Vector2(size.x - offset, size.y - offset)


func pause_center() -> Vector2:
	var offset: float = MARGIN + PAUSE_RADIUS * control_scale()
	return Vector2(size.x - offset, offset)


func release_all() -> void:
	_move_finger = -1
	_look_finger = -1
	_jump_finger = -1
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
		elif drag.index == _look_finger:
			looked.emit(drag.relative)


func _press(index: int, at: Vector2) -> void:
	if at.distance_to(pause_center()) <= PAUSE_RADIUS * control_scale() * 1.3:
		pause_pressed.emit()
		return
	if _jump_finger == -1 and at.distance_to(jump_center()) <= JUMP_RADIUS * control_scale() * 1.15:
		_jump_finger = index
		jump_pressed.emit()
	elif _move_finger == -1 and at.x < size.x * 0.45:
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
	if index == _jump_finger:
		_jump_finger = -1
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

	var jump_radius: float = JUMP_RADIUS * control_scale()
	draw_circle(jump_center(), jump_radius, Color(1, 1, 1, 0.4 if _jump_finger != -1 else 0.16))
	var font: Font = ThemeDB.fallback_font
	var font_size: int = int(24 * control_scale())
	draw_string(font, jump_center() + Vector2(-jump_radius, font_size * 0.35), "PULAR",
		HORIZONTAL_ALIGNMENT_CENTER, jump_radius * 2.0, font_size)

	var pause_radius: float = PAUSE_RADIUS * control_scale()
	draw_circle(pause_center(), pause_radius, Color(0, 0, 0, 0.55))
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(pause_center() + Vector2(side * pause_radius * 0.25 - 4.0, -pause_radius * 0.4),
			Vector2(8.0, pause_radius * 0.8)), Color.WHITE)
