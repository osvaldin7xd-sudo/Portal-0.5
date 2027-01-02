extends Room


func id() -> String:
	return "combinado"


func title() -> String:
	return "Teste Combinado"


func zone_lengths() -> Array[float]:
	return [30.0]


func build(z: Zone) -> void:
	z.title = title()
	z.hint = "Desvie a corrente azul com as fendas, entre nela e solte o joystick. Depois, a placa de impulso leva à saída."
	z.floor_part(0.0, -6.0)
	z.floor_part(-16.0, -30.0)
	z.pit_marks(-6.0, -16.0)
	z.shell(0.0, false)
	z.block(Vector3(0, 2.0, -30.25), Vector3(16, 20, 0.5), Zone.WALL)
	z.field(true, Vector3(-6.85, 1.0, -3.0), Vector3.RIGHT, 34.0)
	z.panel(Vector3(6.95, 1.3, -3.0), Vector3(0.1, 2.6, 3.0))
	z.panel(Vector3(1.5, 1.3, -0.05), Vector3(4.0, 2.6, 0.1))
	z.gel("aceleracao", Vector3(1.5, 0, -19.0), Vector2(3, 4))
	z.impulse(Vector3(0.0, 0.0, -22.0), Vector3(0.0, 2.5, -27.0), 1.0)
	z.block(Vector3(0, 1.25, -27.5), Vector3(6.0, 2.5, 4.0))
	z.exit_pad(Vector3(0, 2.52, -27.5))
	z.desk(Vector3(6.3, 0, -18.0), -PI / 2.0)
	z.prop("barrel", Vector3(-6.3, 0, -18.0))
	z.prop("crate", Vector3(-6.3, 0, -25.0), 0.5)
	z.prop("cabinet", Vector3(6.6, 0, -25.0), PI / 2.0)
