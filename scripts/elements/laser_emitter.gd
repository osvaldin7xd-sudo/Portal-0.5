class_name LaserEmitter
extends Node3D
## Feixe de energia: atravessa fendas, é redirecionado por prismas e refletido por espelhos.

var direction: Vector3 = Vector3.RIGHT
var on: bool = true
var portals: PortalManager
var segments: Array = []
var _pool: Array[MeshInstance3D] = []


func setup(dir: Vector3) -> void:
	direction = dir.normalized()
	var body: Node3D = AssetLibrary.model("laser_emitter")
	body.basis = Basis.looking_at(direction, Vector3.FORWARD if absf(direction.y) > 0.9 else Vector3.UP)
	add_child(body)


func _physics_process(_delta: float) -> void:
	var next: Array = []
	if on and portals != null:
		next = _follow()
	if next != segments:
		segments = next
		_draw_beam()


func _follow() -> Array:
	var result: Array = []
	var origin: Vector3 = global_position + direction * 0.16
	var dir: Vector3 = direction
	var mask: int = GameConfig.LAYER_WORLD | GameConfig.LAYER_CUBE | GameConfig.LAYER_INTERACT | GameConfig.LAYER_PROP
	var exclude: Array[RID] = []
	for bounce: int in 5:
		var traced: Dictionary = portals.trace(origin, dir, 50.0, mask, exclude)
		result.append_array(traced["segments"])
		var hit: Dictionary = traced["hit"]
		if hit.is_empty():
			break
		var collider: Object = hit["collider"]
		dir = traced["direction"]
		if collider is PhysicsCube and (collider as PhysicsCube).prism:
			var cube := collider as PhysicsCube
			if cube.get_rid() in exclude:
				break
			exclude.append(cube.get_rid())
			origin = cube.global_position
			dir = cube.beam_direction()
		elif collider is LaserMirror:
			var normal: Vector3 = (collider as LaserMirror).global_transform.basis.z
			dir = dir.bounce(normal).normalized()
			origin = (hit["position"] as Vector3) + dir * 0.05
		else:
			if collider is LaserReceiver:
				(collider as LaserReceiver).light(dir)
			break
	return result


func _draw_beam() -> void:
	while _pool.size() < segments.size():
		var part: MeshInstance3D = LabBuilder.mesh(Vector3(0.05, 0.05, 1.0), Color(1.0, 0.2, 0.2), 2.0)
		part.top_level = true
		add_child(part)
		_pool.append(part)
	for i: int in _pool.size():
		var part: MeshInstance3D = _pool[i]
		part.visible = i < segments.size()
		if not part.visible:
			continue
		var a: Vector3 = segments[i][0]
		var b: Vector3 = segments[i][1]
		var long: float = a.distance_to(b)
		if long < 0.02:
			part.visible = false
			continue
		var forward: Vector3 = (b - a) / long
		var up: Vector3 = Vector3.FORWARD if absf(forward.y) > 0.9 else Vector3.UP
		part.global_transform = Transform3D(Basis.looking_at(forward, up).scaled_local(Vector3(1, 1, long)), (a + b) * 0.5)
