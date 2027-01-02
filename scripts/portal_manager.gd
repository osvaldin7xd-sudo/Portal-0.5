class_name PortalManager
extends Node3D
## Abre as duas fendas, leva jogador e objetos de uma à outra preservando o momento,
## redireciona feixes e desenha a visão através delas.

signal changed
signal crossed(body: Node3D)

const CENTER: Vector3 = Vector3(0.0, 0.85, 0.0)
var portals: Array[Portal] = []
var player: PlayerController
var debug_text: String = "nenhuma travessia"
var _hidden_hosts: Array[Node3D] = []


func _ready() -> void:
	for i: int in 2:
		var portal := Portal.new()
		portal.setup(i)
		add_child(portal)
		portals.append(portal)


func both_placed() -> bool:
	return portals[0].placed and portals[1].placed


## Calcula onde a fenda ficaria para um disparo; vazio = superfície inválida.
func evaluate(index: int, from: Vector3, direction: Vector3) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var mask: int = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT | GameConfig.LAYER_GRILL
	var hit: Dictionary = PortalSurface.cast(space, from, from + direction.normalized() * GameConfig.PORTAL_RANGE, mask)
	if hit.is_empty():
		return {}
	return PortalSurface.fit(space, hit, direction, portals[1 - index])


func shoot(index: int, from: Vector3, direction: Vector3) -> bool:
	var result: Dictionary = evaluate(index, from, direction)
	if result.is_empty():
		return false
	place(index, result["transform"], result["host"])
	return true


func place(index: int, at: Transform3D, host: Node3D) -> void:
	var portal: Portal = portals[index]
	portal.global_transform = at
	portal.host = host
	portal.placed = true
	portal.visible = true
	portal.reset_physics_interpolation()
	_update_hosts()
	changed.emit()


func clear() -> void:
	for portal: Portal in portals:
		portal.placed = false
		portal.visible = false
		portal.host = null
		portal.set_view(false)
	_update_hosts()
	changed.emit()


## Transformação que leva um ponto da entrada para a saída (gira 180° no eixo vertical local).
func mapping(entry: int) -> Transform3D:
	var flip := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	return portals[1 - entry].global_transform * flip * portals[entry].global_transform.affine_inverse()


static func is_wall(portal: Portal) -> bool:
	return absf(portal.global_transform.basis.z.y) < 0.7


## Índice da fenda que o corpo está prestes a tocar, ou -1.
func find_entry(center: Vector3, velocity: Vector3, radius: float, half_height: float, delta: float) -> int:
	if not both_placed():
		return -1
	for i: int in 2:
		var portal: Portal = portals[i]
		var normal: Vector3 = portal.global_transform.basis.z
		var approach: float = velocity.dot(normal)
		var wall: bool = is_wall(portal)
		if approach > (-0.5 if wall else -0.1):
			continue
		var local: Vector3 = portal.global_transform.affine_inverse() * center
		var extent: float = radius + (half_height - radius) * absf(normal.y)
		if local.z < 0.0 or local.z > extent - approach * delta + 0.04:
			continue
		if wall and absf(local.x) <= 0.55 and absf(local.y) <= 0.92:
			return i
		if not wall and Vector2(local.x / 0.75, local.y / 1.2).length() <= 1.0:
			return i
	return -1


## Ponto de chegada (centro do corpo) e velocidade na saída.
func exit_state(entry: int, center: Vector3, velocity: Vector3, radius: float, half_height: float, min_speed: float) -> Dictionary:
	var source: Portal = portals[entry]
	var target: Portal = portals[1 - entry]
	var out: Transform3D = target.global_transform
	var normal: Vector3 = out.basis.z
	var local: Vector3 = source.global_transform.affine_inverse() * center
	var side: float
	var vertical: float
	var depth: float
	if is_wall(target):
		var room_x: float = maxf(GameConfig.PORTAL_HALF_WIDTH - radius - 0.1, 0.0)
		var room_y: float = maxf(GameConfig.PORTAL_HALF_HEIGHT - half_height - 0.02, 0.0)
		side = clampf(-local.x, -room_x, room_x)
		vertical = clampf(local.y, -room_y, room_y)
		depth = radius + 0.08
	else:
		side = clampf(-local.x, -0.2, 0.2)
		vertical = clampf(local.y, -0.3, 0.3)
		depth = half_height + 0.08
	var position_out: Vector3 = out.origin + out.basis.x * side + out.basis.y * vertical + normal * depth
	var velocity_out: Vector3 = mapping(entry).basis * velocity
	var along: float = velocity_out.dot(normal)
	var wanted: float = min_speed if normal.y > 0.7 else minf(min_speed, 2.0)
	if along < wanted:
		velocity_out += normal * (wanted - along)
	return {"position": position_out, "velocity": velocity_out.limit_length(GameConfig.MAX_FALL_SPEED)}


func is_free(center: Vector3, shape: Shape3D, mask: int, exclude: Array[RID]) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = mask
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func try_teleport_player(body: PlayerController, delta: float) -> bool:
	var center: Vector3 = body.global_position + CENTER
	var entry: int = find_entry(center, body.velocity, 0.35, 0.85, delta)
	if entry < 0:
		return false
	var state: Dictionary = exit_state(entry, center, body.velocity, 0.35, 0.85, 5.0)
	var probe := CapsuleShape3D.new()
	probe.radius = 0.32
	probe.height = 1.6
	if not is_free(state["position"], probe, GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE, [body.get_rid()]):
		debug_text = "saída da fenda %s bloqueada" % "AB"[1 - entry]
		return false

	# Como no motor Source, a visão gira junto com as fendas; a inclinação lateral
	# que sobrar é desfeita aos poucos pela câmera.
	var view: Basis = (mapping(entry).basis * body.camera.global_transform.basis).orthonormalized()
	var forward: Vector3 = -view.z
	var heading: Vector3 = forward
	if Vector2(forward.x, forward.z).length() < 0.2:
		heading = view.y * -signf(forward.y)
	var yaw: float = atan2(-heading.x, -heading.z)
	var pitch: float = clampf(asin(clampf(forward.y, -1.0, 1.0)), -GameConfig.PITCH_LIMIT, GameConfig.PITCH_LIMIT)
	var upright := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var roll: float = atan2(-view.y.dot(upright.x), view.y.dot(upright.y))
	body.global_position = (state["position"] as Vector3) - CENTER
	body.velocity = state["velocity"]
	body.rotation = Vector3(0.0, yaw, 0.0)
	body.head.rotation.x = pitch
	body.camera.rotation.z = roll
	body.reset_physics_interpolation()
	body.on_crossed(1 - entry)
	debug_text = "jogador %s→%s a %.1f m/s" % ["AB"[entry], "AB"[1 - entry], body.velocity.length()]
	crossed.emit(body)
	return true


## Traça um feixe que atravessa as fendas. Retorna trechos [início, fim] e o último impacto.
func trace(from: Vector3, direction: Vector3, length: float, mask: int, exclude: Array[RID] = []) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var segments: Array = []
	var origin: Vector3 = from
	var dir: Vector3 = direction.normalized()
	var left: float = length
	var last: Dictionary = {}
	for bounce: int in 4:
		var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * left, mask)
		query.exclude = exclude
		last = space.intersect_ray(query)
		var end: Vector3 = origin + dir * left if last.is_empty() else last["position"]
		segments.append([origin, end])
		left -= origin.distance_to(end)
		if last.is_empty() or left <= 0.1:
			break
		var entry: int = _portal_at(end, dir)
		if entry < 0:
			break
		var move: Transform3D = mapping(entry)
		dir = (move.basis * dir).normalized()
		origin = move * end + portals[1 - entry].global_transform.basis.z * 0.03
		last = {}
	return {"segments": segments, "hit": last, "direction": dir}


func _portal_at(point: Vector3, dir: Vector3) -> int:
	if not both_placed():
		return -1
	for i: int in 2:
		var local: Vector3 = portals[i].global_transform.affine_inverse() * point
		if absf(local.z) < 0.08 and absf(local.x) < GameConfig.PORTAL_HALF_WIDTH \
				and absf(local.y) < GameConfig.PORTAL_HALF_HEIGHT and dir.dot(portals[i].global_transform.basis.z) < 0.0:
			return i
	return -1


# --- Visão através das fendas ---

func _process(_delta: float) -> void:
	if player == null or not both_placed():
		return
	var main: Viewport = get_viewport()
	var scale_factor: float = GameConfig.QUALITY_PORTAL_SCALE[int(SaveManager.get_value("quality"))]
	var view: Camera3D = player.camera
	var resolution := Vector2i((main.get_visible_rect().size * scale_factor).max(Vector2(16, 16)))
	if main is Window:
		resolution = Vector2i((Vector2((main as Window).size) * scale_factor).max(Vector2(16, 16)))
	for i: int in 2:
		var portal: Portal = portals[i]
		if scale_factor <= 0.0 or not _seen(view, portal):
			portal.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			if scale_factor <= 0.0:
				portal.set_view(false)
			continue
		var camera: Camera3D = portal.camera
		camera.global_transform = mapping(i) * view.global_transform
		camera.fov = view.fov
		# Corta tudo que fica entre a câmera virtual e a fenda de saída.
		var target: Portal = portals[1 - i]
		var inverse: Transform3D = camera.global_transform.affine_inverse()
		var near: float = INF
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var point: Vector3 = target.global_transform * Vector3(corner.x * GameConfig.PORTAL_HALF_WIDTH,
				corner.y * GameConfig.PORTAL_HALF_HEIGHT, 0.0)
			near = minf(near, -(inverse * point).z)
		camera.near = clampf(near, 0.05, 80.0)
		camera.far = camera.near + 70.0
		camera.cull_mask = 0xFFFFF & ~Portal.VISUAL_LAYER & ~_host_bit(1 - i)
		portal.set_view(true, resolution)


func _seen(view: Camera3D, portal: Portal) -> bool:
	var to_eye: Vector3 = view.global_position - portal.global_position
	if to_eye.dot(portal.global_transform.basis.z) <= 0.0 or to_eye.length() > 45.0:
		return false
	if to_eye.length() < 3.0:
		return true
	for offset: Vector3 in [Vector3.ZERO, Vector3(0.6, 1.1, 0), Vector3(-0.6, 1.1, 0), Vector3(0.6, -1.1, 0), Vector3(-0.6, -1.1, 0)]:
		if view.is_position_in_frustum(portal.global_transform * offset):
			return true
	return false


# A parede que hospeda a saída fica em uma camada própria, que a câmera virtual ignora.
func _host_bit(index: int) -> int:
	if portals[0].host == portals[1].host:
		return 1 << 18
	return 1 << (16 + index)


func _update_hosts() -> void:
	for host: Node3D in _hidden_hosts:
		if is_instance_valid(host):
			_set_layers(host, 1)
	_hidden_hosts.clear()
	for i: int in 2:
		if portals[i].placed and is_instance_valid(portals[i].host):
			_set_layers(portals[i].host, _host_bit(i))
			_hidden_hosts.append(portals[i].host)


func _set_layers(host: Node3D, layers: int) -> void:
	for child: Node in host.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).layers = layers
