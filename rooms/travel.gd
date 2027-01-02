extends Room


func id() -> String:
	return "travessia"


func title() -> String:
	return "Teste de Travessia"


func zone_lengths() -> Array[float]:
	return [24.0]


func build(z: Zone) -> void:
	z.title = title()
	z.hint = "Uma fenda no fundo do fosso, outra no alto da parede atrás. Caia na primeira: a queda vira distância."
	z.start = Vector3(-3.0, 0.05, -2.0)
	z.floor_part(0.0, -6.0, 0.0, -7.0, 1.0)
	z.floor_part(0.0, -1.0, 0.0, 1.0, 7.0)
	z.floor_part(-5.0, -6.0, 0.0, 1.0, 7.0)
	z.floor_part(-1.0, -5.0, -7.0, 1.0, 7.0)
	z.floor_part(-11.0, -24.0)
	z.pit_marks(-6.0, -11.0)
	# Paredes do fosso.
	z.block(Vector3(0.75, -4.0, -3.0), Vector3(0.5, 6.0, 4.0), Zone.BLOCK)
	z.block(Vector3(4.0, -4.0, -0.75), Vector3(6.0, 6.0, 0.5), Zone.BLOCK)
	z.block(Vector3(4.0, -4.0, -5.25), Vector3(6.0, 6.0, 0.5), Zone.BLOCK)
	z.shell(0.0, false)
	z.block(Vector3(0, 2.0, -24.25), Vector3(16, 20, 0.5), Zone.WALL)
	z.panel(Vector3(3.0, -6.975, -3.0), Vector3(3.8, 0.05, 3.8))
	z.panel(Vector3(-3.5, 5.0, -0.05), Vector3(4.0, 4.5, 0.1))
	# Saída de emergência do fosso.
	z.impulse(Vector3(6.0, -7.0, -3.0), Vector3(-2.0, 0.0, -3.0), 1.6)
	z.exit_pad(Vector3(0, 0.02, -21.0))
	z.desk(Vector3(6.3, 0, -15.0), -PI / 2.0)
	z.prop("barrel", Vector3(6.3, 0, -19.0))
	z.prop("crate", Vector3(-6.3, 0, -22.0), 0.4)
	z.prop("cabinet", Vector3(6.6, 0, -22.0), PI / 2.0)
