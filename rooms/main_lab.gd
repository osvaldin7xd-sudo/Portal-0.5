extends Room
## Instalação principal "Main_Test_Lab": seis zonas conectadas.


func id() -> String:
	return "principal"


func title() -> String:
	return "Laboratório principal"


func zone_lengths() -> Array[float]:
	return [20.0, 28.0, 22.0, 34.0, 38.0, 31.0]


func build(zone: Zone) -> void:
	match zone.index:
		0: _intro(zone)
		1: _physics(zone)
		2: _energy(zone)
		3: _transport(zone)
		4: _surfaces(zone)
		5: _finale(zone)


func _intro(z: Zone) -> void:
	z.title = "Introdução"
	z.hint = "Abra a fenda A no painel claro da esquerda e a B no painel do outro lado. Entre na A."
	z.start = Vector3(0, -1.15, -2.0)
	z.floor_part(0.0, -7.0, -1.2)
	z.floor_part(-13.0, -20.0)
	z.pit_marks(-7.0, -13.0, -1.2, 0.0)
	z.shell(3.0)
	z.panel(Vector3(-6.95, 0.05, -4.5), Vector3(0.1, 2.5, 4.0))
	z.panel(Vector3(-3.5, 1.3, -19.45), Vector3(4.0, 2.6, 0.1))
	var exit_door: Door = z.door(3.0, -19.75)
	PuzzleManager.connect_circuit([z.sensor(Vector3(3.0, 1.0, -17.5), Vector3(5, 2, 4))], [exit_door])
	z.desk(Vector3(6.3, -1.2, -5.2), -PI / 2.0)
	z.prop("cabinet", Vector3(-6.6, -1.2, -1.0), -PI / 2.0)
	z.desk(Vector3(6.3, 0, -15.5), -PI / 2.0)
	z.prop("crate", Vector3(-6.4, 0, -14.0), 0.4)
	z.prop("barrel", Vector3(-6.4, 0, -15.0))


func _physics(z: Zone) -> void:
	z.title = "Física"
	z.hint = "Fenda no chão, fenda na parede atrás: suba no elevador e pule na do chão. Depois, o cubo no botão."
	z.floor_part(0.0, -4.5)
	z.floor_part(-9.5, -28.0)
	z.pit_marks(-4.5, -9.5)
	z.shell(0.0)
	z.mover(Vector3(5.5, -0.18, -1.2), Vector3(5.5, 6.8, -1.2), Vector3(3.0, 0.4, 2.0))
	z.panel(Vector3(1.7, 0.005, -1.9), Vector3(4.4, 0.05, 3.4))
	z.panel(Vector3(-3.5, 5.0, -0.05), Vector3(4.0, 4.5, 0.1))
	var cubes: Dispenser = z.dispenser(Vector3(-4.0, 3.0, -16.0), false, false)
	PuzzleManager.connect_circuit([z.lever(Vector3(-5.8, 0, -12.0))], [cubes])
	var exit_door: Door = z.door(0.0, -27.75)
	PuzzleManager.connect_circuit([z.button(Vector3(4.0, 0, -21.0))], [exit_door])
	z.desk(Vector3(6.3, 0, -13.5), -PI / 2.0)
	z.desk(Vector3(6.3, 0, -16.0), -PI / 2.0)
	z.prop("cabinet", Vector3(-6.6, 0, -24.0), -PI / 2.0)
	z.prop("cabinet", Vector3(-6.6, 0, -24.7), -PI / 2.0)
	z.prop("crate", Vector3(6.2, 0, -25.0), 0.3)
	z.prop("crate", Vector3(6.15, 0.5, -25.0), 0.9)
	z.prop("crate", Vector3(6.3, 0, -25.8), -0.2)


func _energy(z: Zone) -> void:
	z.title = "Energia"
	z.hint = "O cubo prisma desvia o feixe para onde você estiver olhando. Coloque-o na marca, voltado ao receptor."
	z.floor_part(0.0, -22.0)
	z.shell(-4.0)
	z.dispenser(Vector3(-3.0, 3.0, -4.0), true)
	z.laser(Vector3(-6.85, 0.32, -9.0), Vector3.RIGHT)
	z.strip(Vector3(3.0, 0.006, -9.0), Vector3(0.9, 0.012, 0.9), Zone.EDGE, 0.4)
	var target: LaserReceiver = z.receiver(Vector3(3.0, 0.4, -19.0), Vector3.BACK)
	PuzzleManager.connect_circuit([target], [z.door(-4.0, -21.75)])
	z.desk(Vector3(6.3, 0, -3.5), -PI / 2.0)
	z.desk(Vector3(6.3, 0, -14.0), -PI / 2.0)
	z.prop("barrel", Vector3(6.4, 0, -19.5))
	z.prop("barrel", Vector3(5.7, 0, -20.0))
	z.prop("chair", Vector3(-6.3, 0, -17.0), PI / 2.0)


func _transport(z: Zone) -> void:
	z.title = "Transporte"
	z.hint = "Leve a ponte de luz por cima do vão com as fendas. Depois use a corrente azul e a placa de impulso."
	z.floor_part(0.0, -4.0)
	z.floor_part(-12.0, -18.0)
	z.floor_part(-27.0, -34.0)
	z.pit_marks(-4.0, -12.0)
	z.shell(0.0)
	z.start = Vector3(0.0, 0.05, -1.2)
	z.field(false, Vector3(-6.85, 0.55, -3.0), Vector3.RIGHT, 30.0)
	z.panel(Vector3(6.95, 1.3, -3.0), Vector3(0.1, 2.6, 3.0))
	z.panel(Vector3(1.5, 1.3, -0.05), Vector3(4.0, 2.6, 0.1))
	var lift: FieldEmitter = z.field(true, Vector3(0.0, 0.0, -16.8), Vector3.UP, 7.5)
	PuzzleManager.connect_circuit([z.lever(Vector3(-3.0, 0, -13.5))], [lift])
	z.block(Vector3(0, 1.5, -20.5), Vector3(14, 5.0, 5.0))
	z.impulse(Vector3(0, 4.0, -22.0), Vector3(0, 0, -30.0), 1.1)
	PuzzleManager.connect_circuit([z.sensor(Vector3(0, 1.5, -30.5), Vector3(14, 3, 6))], [z.door(0.0, -33.75)])
	z.desk(Vector3(6.3, 0, -14.5), -PI / 2.0)
	z.prop("crate", Vector3(-6.3, 0, -16.5), 0.5)
	z.prop("barrel", Vector3(5.8, 4.0, -20.0))
	z.prop("crate", Vector3(-5.8, 4.0, -21.0), 0.2)
	z.desk(Vector3(-6.3, 0, -30.0), PI / 2.0)
	z.prop("cabinet", Vector3(6.6, 0, -32.0), PI / 2.0)


func _surfaces(z: Zone) -> void:
	z.title = "Superfícies experimentais"
	z.hint = "Laranja acelera, azul faz quicar, verde segura. Espere a plataforma."
	z.floor_part(0.0, -12.0)
	z.floor_part(-17.5, -23.0)
	z.floor_part(-32.0, -38.0)
	z.pit_marks(-12.0, -17.5)
	z.shell(0.0)
	z.gel("aceleracao", Vector3(0, 0, -7.0), Vector2(6, 10))
	z.gel("repulsao", Vector3(0, 0, -22.0), Vector2(4, 1.8))
	z.block(Vector3(0, 1.0, -24.5), Vector3(14, 4.0, 3.0))
	z.mover(Vector3(0, 2.8, -27.3), Vector3(0, 2.8, -30.7), Vector3(3.0, 0.4, 2.6))
	z.gel("aderencia", Vector3(0, 0, -33.5), Vector2(8, 3))
	z.panel(Vector3(-6.95, 1.3, -6.0), Vector3(0.1, 2.6, 4.0))
	z.panel(Vector3(-6.95, 1.3, -20.0), Vector3(0.1, 2.6, 4.0))
	PuzzleManager.connect_circuit([z.sensor(Vector3(0, 1.5, -34.5), Vector3(14, 3, 4))], [z.door(0.0, -37.75)])
	z.grill(Vector3(0, 1.5, -37.4), Vector3(2.4, 3.0, 0.2))
	z.desk(Vector3(6.3, 0, -3.0), -PI / 2.0)
	z.prop("barrel", Vector3(6.2, 0, -10.5))
	z.prop("chair", Vector3(5.6, 0, -20.5), -0.8)
	z.prop("crate", Vector3(6.3, 0, -19.5))
	z.desk(Vector3(-6.3, 0, -36.0), PI / 2.0)
	z.prop("cabinet", Vector3(6.6, 0, -36.0), PI / 2.0)


func _finale(z: Zone) -> void:
	z.title = "Desafio final"
	z.hint = "Fendas no laser, ponte sobre o vão, cubo no botão. Cuidado com o sentinela."
	z.floor_part(0.0, -14.0)
	z.floor_part(-20.0, -31.0)
	z.pit_marks(-14.0, -20.0)
	z.shell(0.0, false)
	z.door_wall(-28.0, 0.0)
	z.block(Vector3(0, 2.0, -31.25), Vector3(16, 20, 0.5), Zone.WALL)
	z.laser(Vector3(-6.85, 0.55, -4.0), Vector3.RIGHT)
	z.panel(Vector3(6.95, 1.3, -4.0), Vector3(0.1, 2.6, 3.0))
	z.panel(Vector3(-6.95, 1.3, -9.0), Vector3(0.1, 2.6, 3.0))
	var power: LaserReceiver = z.receiver(Vector3(6.85, 0.55, -9.0), Vector3.LEFT)
	var bridge: FieldEmitter = z.field(false, Vector3(0, -0.05, -13.7), Vector3.FORWARD, 6.6)
	var guard: Sentinel = z.sentinel(Vector3(4.5, 0, -12.5), Vector3(-0.3, 0, 1))
	PuzzleManager.connect_circuit([power], [bridge])
	PuzzleManager.connect_circuit([power], [guard], "todos", true)
	var cubes: Dispenser = z.dispenser(Vector3(-3.0, 3.0, -2.5), false, false)
	PuzzleManager.connect_circuit([z.lever(Vector3(-5.5, 0, -1.5))], [cubes])
	PuzzleManager.connect_circuit([z.button(Vector3(-3.0, 0, -23.0))], [z.door(0.0, -28.0)])
	z.exit_pad(Vector3(0, 0.02, -29.7))
	z.desk(Vector3(6.3, 0, -1.8), -PI / 2.0)
	z.prop("crate", Vector3(3.2, 0, -8.0), 0.3)
	z.prop("crate", Vector3(-6.3, 0, -12.5))
	z.prop("barrel", Vector3(6.3, 0, -24.0))
	z.desk(Vector3(-6.3, 0, -26.5), PI / 2.0)
	z.prop("cabinet", Vector3(6.6, 0, -28.5), PI / 2.0)
