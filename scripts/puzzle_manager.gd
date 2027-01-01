class_name PuzzleManager
extends RefCounted
## Circuitos lógicos: liga sensores (sinal state_changed e propriedade "on") a saídas
## com set_active(). Modo "todos" (E) ou "algum" (OU); "invert" nega o resultado.


static func connect_circuit(inputs: Array, outputs: Array, mode: String = "todos", invert: bool = false) -> void:
	var evaluate := func(_on: bool = false) -> void:
		var active: int = 0
		for input: Object in inputs:
			if input.get("on"):
				active += 1
		var result: bool = active == inputs.size() if mode == "todos" else active > 0
		for output: Object in outputs:
			output.call("set_active", result != invert)
	for input: Object in inputs:
		input.connect("state_changed", evaluate)
	evaluate.call()
