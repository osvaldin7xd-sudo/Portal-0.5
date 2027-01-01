class_name DebugOverlay
extends Label
## Dados de depuração, visíveis com o comando portal_debug.

var chamber: ChamberManager
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(24, 130)
	add_theme_font_size_override("font_size", 18)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 6)


func describe() -> String:
	var player: PlayerController = chamber.player
	var lines: Array[String] = [
		"pos %.2f %.2f %.2f" % [player.global_position.x, player.global_position.y, player.global_position.z],
		"vel %.2f %.2f %.2f (%.1f m/s)" % [player.velocity.x, player.velocity.y, player.velocity.z, player.velocity.length()],
		"zona %d · vida %d · no chão: %s" % [chamber.current + 1, int(player.health), "sim" if player.is_on_floor() else "não"],
	]
	for i: int in 2:
		var portal: Portal = chamber.portals.portals[i]
		if portal.placed:
			var at: Vector3 = portal.global_position
			var normal: Vector3 = portal.global_transform.basis.z
			lines.append("fenda %s: %.1f %.1f %.1f · normal %.0f %.0f %.0f" % ["AB"[i], at.x, at.y, at.z, normal.x, normal.y, normal.z])
		else:
			lines.append("fenda %s: fechada" % "AB"[i])
	lines.append("última travessia: " + chamber.portals.debug_text)
	return "\n".join(lines)


func _process(delta: float) -> void:
	visible = chamber != null and chamber.portal_debug
	_time -= delta
	if visible and _time <= 0.0:
		_time = 0.2
		text = describe()
