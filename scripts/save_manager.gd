extends Node
## Carrega, valida e grava as opções do jogador em user://.

signal settings_changed

const LIMITS: Dictionary = {
	"sensitivity": Vector2(0.3, 3.0),
	"control_scale": Vector2(0.7, 1.4),
}
const DEFAULTS: Dictionary = {
	"sensitivity": 1.0,
	"control_scale": 1.0,
	"invert_y": false,
	"quality": 1,
	"show_fps": false,
}

var path: String = "user://settings.cfg"
var _values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	load_settings()


func get_value(key: String) -> Variant:
	return _values[key]


func set_value(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_warning("Opção desconhecida: %s" % key)
		return
	_values[key] = _validate(key, value)
	save_settings()
	settings_changed.emit()


func load_settings() -> void:
	_values = DEFAULTS.duplicate()
	var file := ConfigFile.new()
	if file.load(path) == OK:
		for key: String in DEFAULTS:
			_values[key] = _validate(key, file.get_value("options", key, DEFAULTS[key]))
	settings_changed.emit()


func save_settings() -> void:
	var file := ConfigFile.new()
	for key: String in _values:
		file.set_value("options", key, _values[key])
	var error: Error = file.save(path)
	if error != OK:
		push_warning("Não foi possível salvar as opções: %s" % error_string(error))


func _validate(key: String, value: Variant) -> Variant:
	var default: Variant = DEFAULTS[key]
	if default is bool:
		return value if value is bool else default
	if not (value is float or value is int):
		return default
	if key == "quality":
		return clampi(int(value), 0, GameConfig.QUALITY_NAMES.size() - 1)
	var limit: Vector2 = LIMITS[key]
	return clampf(float(value), limit.x, limit.y)
