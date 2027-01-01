class_name CommandRegistry
extends RefCounted
## Comandos do console. Cada um valida os parâmetros e age nos sistemas reais.

const HELP: Dictionary = {
	"help": "mostra esta lista",
	"noclip": "liga/desliga o voo sem colisão",
	"clip": "restaura as colisões",
	"god": "liga/desliga a invulnerabilidade",
	"give_portal_device": "equipa o dispositivo de fendas",
	"spawn_cube": "cria um cubo à frente (spawn_cube prisma)",
	"spawn_turret": "cria um sentinela à frente",
	"reset_room": "reinicia a sala atual",
	"reset_player": "volta ao ponto inicial",
	"tp": "tp x y z — teletransporta",
	"set_gravity": "set_gravity valor (1 a 60; padrão 18)",
	"set_timescale": "set_timescale valor (0.1 a 3)",
	"show_fps": "liga/desliga o FPS",
	"portal_debug": "liga/desliga os dados das fendas",
	"status": "coordenadas, velocidade e fendas",
	"clear": "limpa o console",
}
const MAX_SPAWNS: int = 12

var chamber: ChamberManager
var _spawned: Array[Node] = []


func suggestions(prefix: String) -> Array[String]:
	var result: Array[String] = []
	for name: String in HELP:
		if name.begins_with(prefix.strip_edges().to_lower()):
			result.append(name)
	return result


func execute(line: String) -> String:
	var words: PackedStringArray = line.strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var command: String = words[0].to_lower()
	var args: PackedStringArray = words.slice(1)
	var player: PlayerController = chamber.player
	match command:
		"help":
			var lines: Array[String] = []
			for name: String in HELP:
				lines.append("%s — %s" % [name, HELP[name]])
			return "\n".join(lines)
		"noclip":
			player.set_noclip(not player.noclip)
			return "noclip %s" % _state(player.noclip)
		"clip":
			player.set_noclip(false)
			return "colisões restauradas"
		"god":
			player.god = not player.god
			return "god %s" % _state(player.god)
		"give_portal_device":
			player.set_device(true)
			return "dispositivo equipado"
		"spawn_cube":
			return _spawn_cube(args.size() > 0 and args[0].to_lower() == "prisma")
		"spawn_turret":
			return _spawn_turret()
		"reset_room":
			chamber.reset_room()
			return "sala reiniciada"
		"reset_player":
			chamber.reset_player()
			return "jogador no ponto inicial"
		"tp":
			return _teleport(args)
		"set_gravity":
			var value: Variant = _number(args, 1.0, 60.0)
			if value == null:
				return "erro: use set_gravity com um número de 1 a 60"
			chamber.set_gravity(value)
			return "gravidade = %.2f" % value
		"set_timescale":
			var scale: Variant = _number(args, 0.1, 3.0)
			if scale == null:
				return "erro: use set_timescale com um número de 0.1 a 3"
			Engine.time_scale = scale
			return "escala de tempo = %.2f" % scale
		"show_fps":
			SaveManager.set_value("show_fps", not SaveManager.get_value("show_fps"))
			return "FPS %s" % _state(SaveManager.get_value("show_fps"))
		"portal_debug":
			chamber.portal_debug = not chamber.portal_debug
			return "portal_debug %s" % _state(chamber.portal_debug)
		"status":
			return chamber.overlay.describe()
		"clear":
			return "\f"
	return "comando desconhecido: %s (digite help)" % command


func _state(on: bool) -> String:
	return "ligado" if on else "desligado"


func _number(args: PackedStringArray, low: float, high: float) -> Variant:
	if args.size() != 1 or not args[0].is_valid_float():
		return null
	var value: float = args[0].to_float()
	return value if is_finite(value) and value >= low and value <= high else null


func _teleport(args: PackedStringArray) -> String:
	if args.size() != 3:
		return "erro: use tp x y z"
	var values: Array[float] = []
	for text: String in args:
		if not text.is_valid_float() or not is_finite(text.to_float()) or absf(text.to_float()) > 500.0:
			return "erro: coordenada inválida: %s" % text
		values.append(text.to_float())
	if values[1] <= GameConfig.KILL_HEIGHT:
		return "erro: y precisa ser maior que %d" % int(GameConfig.KILL_HEIGHT)
	chamber.player.drop()
	chamber.player.global_position = Vector3(values[0], values[1], values[2])
	chamber.player.velocity = Vector3.ZERO
	chamber.player.reset_physics_interpolation()
	return "teletransportado para %.1f %.1f %.1f" % [values[0], values[1], values[2]]


func _front() -> Vector3:
	var player: PlayerController = chamber.player
	var from: Vector3 = player.camera.global_position
	var forward: Vector3 = -player.global_transform.basis.z
	var hit: Dictionary = PortalSurface.cast(player.get_world_3d().direct_space_state, from, from + forward * 3.0, GameConfig.LAYER_WORLD)
	var distance: float = 2.5 if hit.is_empty() else maxf(from.distance_to(hit["position"]) - 0.5, 0.0)
	return player.global_position + forward * distance


func _can_spawn() -> bool:
	_spawned = _spawned.filter(func(node: Variant) -> bool: return is_instance_valid(node) and (node as Node).is_inside_tree())
	return _spawned.size() < MAX_SPAWNS


func _spawn_cube(prism: bool) -> String:
	if not _can_spawn():
		return "erro: limite de %d objetos criados" % MAX_SPAWNS
	var cube := PhysicsCube.new()
	cube.setup(prism)
	cube.portals = chamber.portals
	var zone: Zone = chamber.current_zone()
	zone.add_child(cube)
	cube.global_position = _front() + Vector3.UP
	cube.home = cube.global_transform
	_spawned.append(cube)
	return "cubo criado"


func _spawn_turret() -> String:
	if not _can_spawn():
		return "erro: limite de %d objetos criados" % MAX_SPAWNS
	var zone: Zone = chamber.current_zone()
	var at: Vector3 = _front()
	var turret: Sentinel = zone.sentinel(zone.to_local(at), chamber.player.global_position - at)
	_spawned.append(turret)
	return "sentinela criado"
