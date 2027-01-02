extends Room


func id() -> String:
	return "peso"


func title() -> String:
	return "Teste de Peso"


func zone_lengths() -> Array[float]:
	return [24.0]


func build(z: Zone) -> void:
	z.title = title()
	z.hint = "A porta precisa dos dois botões. O primeiro libera o segundo cubo."
	z.floor_part(0.0, -24.0)
	z.shell(0.0, false)
	z.door_wall(-19.0, 0.0)
	z.block(Vector3(0, 2.0, -24.25), Vector3(16, 20, 0.5), Zone.WALL)
	z.dispenser(Vector3(-4.0, 3.0, -4.0))
	var first: PressureButton = z.button(Vector3(-4.0, 0, -12.0))
	var second: Dispenser = z.dispenser(Vector3(4.0, 3.0, -4.0), false, false)
	PuzzleManager.connect_circuit([first], [second])
	z.block(Vector3(4.0, 0.4, -13.0), Vector3(3.0, 0.8, 3.0))
	var raised: PressureButton = z.button(Vector3(4.0, 0.8, -13.0))
	PuzzleManager.connect_circuit([first, raised], [z.door(0.0, -19.0)])
	z.grill(Vector3(0, 1.5, -19.0), Vector3(2.4, 3.0, 0.1))
	z.exit_pad(Vector3(0, 0.02, -21.5))
	z.desk(Vector3(6.3, 0, -3.0), -PI / 2.0)
	z.prop("crate", Vector3(-6.3, 0, -16.0), 0.3)
	z.prop("barrel", Vector3(6.3, 0, -17.0))
	z.desk(Vector3(-6.3, 0, -22.0), PI / 2.0)
