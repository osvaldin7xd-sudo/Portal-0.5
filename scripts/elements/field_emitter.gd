class_name FieldEmitter
extends Node3D
## Emissor de ponte de luz ou de corrente de transporte. O campo atravessa as fendas.

var tunnel: bool = false
var direction: Vector3 = Vector3.FORWARD
var length: float = 16.0
var on: bool = true
var portals: PortalManager
var segments: Array = []
var _parts: Node3D


func setup(is_tunnel: bool, dir: Vector3, max_length: float) -> void:
	tunnel = is_tunnel
	direction = dir.normalized()
	length = max_length
	var body: Node3D = AssetLibrary.model("field_emitter")
	body.basis = Basis.looking_at(direction, Vector3.FORWARD if absf(direction.y) > 0.9 else Vector3.UP)
	add_child(body)
	_parts = Node3D.new()
	_parts.top_level = true
	add_child(_parts)


func _ready() -> void:
	if tunnel:
		add_to_group("tunnels")


func set_active(active: bool) -> void:
	on = active


func _physics_process(_delta: float) -> void:
	var next: Array = []
	if on and portals != null:
		var mask: int = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT
		next = portals.trace(global_position + direction * 0.17, direction, length, mask)["segments"]
	if next != segments:
		segments = next
		_rebuild()


func _rebuild() -> void:
	# Objetos dormindo precisam notar que a corrente mudou.
	get_tree().call_group("props", "set_sleeping", false)
	for child: Node in _parts.get_children():
		_parts.remove_child(child)
		child.queue_free()
	for segment: Array in segments:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		var long: float = a.distance_to(b)
		if long < 0.05:
			continue
		var holder: Node3D
		if tunnel:
			holder = Node3D.new()
			var tube := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = GameConfig.TUNNEL_RADIUS
			cylinder.bottom_radius = GameConfig.TUNNEL_RADIUS
			cylinder.height = long
			cylinder.radial_segments = 16
			cylinder.rings = 0
			cylinder.cap_top = false
			cylinder.cap_bottom = false
			tube.mesh = cylinder
			tube.material_override = LabBuilder.material(Color(0.3, 0.6, 1.0, 0.22), 0.6)
			tube.rotation.x = PI / 2.0
			holder.add_child(tube)
		else:
			holder = StaticBody3D.new()
			(holder as StaticBody3D).collision_layer = GameConfig.LAYER_FIELD
			(holder as StaticBody3D).collision_mask = 0
			var size := Vector3(1.4, 0.1, long)
			holder.add_child(LabBuilder.shape(size))
			holder.add_child(LabBuilder.mesh(size, Color(0.3, 0.95, 1.0, 0.55), 0.8))
		var forward: Vector3 = (b - a) / long
		var up: Vector3 = Vector3.FORWARD if absf(forward.y) > 0.9 else Vector3.UP
		holder.transform = Transform3D(Basis.looking_at(forward, up), (a + b) * 0.5)
		_parts.add_child(holder)


## Fluxo no ponto. Onde dois trechos se cruzam, segue o que mais concorda com o
## movimento atual. Retorna {} fora de qualquer corrente.
static func current_at(tree: SceneTree, point: Vector3, velocity: Vector3 = Vector3.ZERO) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = -INF
	for node: Node in tree.get_nodes_in_group("tunnels"):
		var emitter := node as FieldEmitter
		if not emitter.on:
			continue
		for segment: Array in emitter.segments:
			var a: Vector3 = segment[0]
			var b: Vector3 = segment[1]
			var axis: Vector3 = b - a
			if axis.length_squared() < 0.01:
				continue
			var t: float = (point - a).dot(axis) / axis.length_squared()
			var on_axis: Vector3 = a + axis * t
			if t < 0.0 or t > 1.0 or point.distance_to(on_axis) > GameConfig.TUNNEL_RADIUS:
				continue
			var dir: Vector3 = axis.normalized()
			var score: float = dir.dot(velocity)
			if score > best_score:
				best_score = score
				best = {"flow": dir * GameConfig.TUNNEL_SPEED + (on_axis - point) * 2.0}
	return best
