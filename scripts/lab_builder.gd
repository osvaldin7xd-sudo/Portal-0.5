class_name LabBuilder
extends RefCounted
## Peças modulares. A geometria fixa é agrupada em uma malha por material
## (poucas chamadas de desenho) e em um único corpo de colisão por zona.
## Peças grandes também viram oclusores: o que está atrás delas não é desenhado.

var _surfaces: Dictionary = {}
var _body: StaticBody3D


## Material de cor lisa, para faixas, luzes, campos e indicadores.
static func material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s:%.2f" % [color.to_html(), glow]
	if not _colors.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = color
		result.roughness = 0.7
		if color.a < 1.0:
			result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			result.cull_mode = BaseMaterial3D.CULL_DISABLED
		if glow > 0.0:
			result.emission_enabled = true
			result.emission = color
			result.emission_energy_multiplier = glow
		AssetLibrary.register(result)
		_colors[key] = result
	return _colors[key]


static var _colors: Dictionary = {}


static func mesh(size: Vector3, color: Color, glow: float = 0.0) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	instance.mesh = box_mesh
	instance.material_override = material(color, glow)
	return instance


static func shape(size: Vector3) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	collision.shape = box_shape
	return collision


static func occluder(size: Vector3) -> OccluderInstance3D:
	var instance := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	# Um pouco menor que a peça, para não esconder a própria superfície.
	box.size = (size - Vector3.ONE * 0.1).max(Vector3.ONE * 0.05)
	instance.occluder = box
	return instance


## Acrescenta uma caixa fixa à malha agrupada da zona.
func add(parent: Node3D, center: Vector3, size: Vector3, surface: StandardMaterial3D, solid: bool = true) -> void:
	if not _surfaces.has(surface):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[surface] = tool
	_append_box(_surfaces[surface], center, size)
	if not solid:
		return
	if _body == null:
		_body = StaticBody3D.new()
		_body.name = "Geometry"
		_body.collision_layer = GameConfig.LAYER_WORLD
		_body.collision_mask = 0
		parent.add_child(_body)
	var collision: CollisionShape3D = shape(size)
	collision.position = center
	_body.add_child(collision)
	# Só peças com pelo menos duas dimensões grandes escondem algo.
	if size.x + size.y + size.z - maxf(size.x, maxf(size.y, size.z)) - minf(size.x, minf(size.y, size.z)) >= 2.0:
		var blocker: OccluderInstance3D = occluder(size)
		blocker.position = center
		parent.add_child(blocker)


func commit(parent: Node3D) -> void:
	for surface: StandardMaterial3D in _surfaces:
		var tool: SurfaceTool = _surfaces[surface]
		tool.generate_tangents()
		var instance := MeshInstance3D.new()
		instance.mesh = tool.commit()
		instance.material_override = surface
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(instance)
	_surfaces.clear()


func _append_box(tool: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var half: Vector3 = size * 0.5
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			var middle: Vector3 = center + normal * half[axis]
			var du: Vector3 = u * half[(axis + 1) % 3]
			var dv: Vector3 = v * half[(axis + 2) % 3]
			var corners: Array[Vector3] = [middle - du - dv, middle + du - dv, middle + du + dv, middle - du + dv]
			# Ordem horária vista de fora (frente no Godot).
			var order: PackedInt32Array = PackedInt32Array([0, 2, 1, 0, 3, 2]) if side > 0.0 else PackedInt32Array([0, 1, 2, 0, 2, 3])
			for index: int in order:
				var point: Vector3 = corners[index]
				tool.set_normal(normal)
				# Textura em pé nas paredes; 2 m por repetição.
				var uv := Vector2(point.x, point.z)
				if axis == 0:
					uv = Vector2(point.z, -point.y)
				elif axis == 2:
					uv = Vector2(point.x, -point.y)
				tool.set_uv(uv * 0.5)
				tool.add_vertex(point)
