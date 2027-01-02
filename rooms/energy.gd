extends Room


func id() -> String:
	return "energia"


func title() -> String:
	return "Teste de Energia"


func zone_lengths() -> Array[float]:
	return [25.0]


func build(z: Zone) -> void:
	z.title = title()
	z.hint = "Gire o espelho com USAR e posicione o prisma: os dois receptores precisam de luz."
	z.floor_part(0.0, -25.0)
	z.shell(0.0, false)
	z.door_wall(-20.0, 0.0)
	z.block(Vector3(0, 2.0, -25.25), Vector3(16, 20, 0.5), Zone.WALL)
	z.laser(Vector3(-6.85, 0.55, -6.0), Vector3.RIGHT)
	z.mirror(Vector3(3.0, 0.6, -6.0), 0.0)
	var right: LaserReceiver = z.receiver(Vector3(3.0, 0.55, -18.0), Vector3.BACK)
	z.laser(Vector3(-6.85, 0.32, -12.0), Vector3.RIGHT)
	z.dispenser(Vector3(0.0, 3.0, -3.0), true)
	z.strip(Vector3(-3.0, 0.006, -12.0), Vector3(0.9, 0.012, 0.9), Zone.EDGE, 0.4)
	var left: LaserReceiver = z.receiver(Vector3(-3.0, 0.4, -18.0), Vector3.BACK)
	PuzzleManager.connect_circuit([left, right], [z.door(0.0, -20.0)])
	z.exit_pad(Vector3(0, 0.02, -22.8))
	z.desk(Vector3(6.3, 0, -3.0), -PI / 2.0)
	z.prop("cabinet", Vector3(6.6, 0, -15.0), PI / 2.0)
	z.prop("barrel", Vector3(-6.3, 0, -16.5))
	z.prop("crate", Vector3(6.3, 0, -23.0), 0.6)
