class_name LabBuilder
extends RefCounted
## Peças modulares. A geometria fixa é agrupada em uma malha por material
## (poucas chamadas de desenho) e em um único corpo de colisão por zona.

static var _materials: Dictionary = {}
static var _grid: ImageTexture

var _surfaces: Dictionary = {}
var _body: StaticBody3D


## Textura de painéis gerada em código, com mipmaps.
static func grid_texture() -> ImageTexture:
	if _grid == null:
		var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
		image.fill(Color.WHITE)
		for i: int in 64:
			for edge: int in [0, 1]:
				image.set_pixel(i, edge, Color(0.72, 0.72, 0.72))
				image.set_pixel(edge, i, Color(0.72, 0.72, 0.72))
		image.generate_mipmaps()
		_grid = ImageTexture.create_from_image(image)
	return _grid


static func material(color: Color, glow: float = 0.0, textured: bool = false) -> StandardMaterial3D:
	var key: String = "%s:%.2f:%s" % [color.to_html(), glow, textured]
	if not _materials.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = color
		result.roughness = 0.9
		result.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		if color.a < 1.0:
			result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			result.cull_mode = BaseMaterial3D.CULL_DISABLED
		if glow > 0.0:
			result.emission_enabled = true
			result.emission = color
			result.emission_energy_multiplier = glow
		if textured:
			result.albedo_texture = grid_texture()
		_materials[key] = result
	return _materials[key]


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


## Acrescenta uma caixa fixa à malha agrupada da zona.
func add(parent: Node3D, center: Vector3, size: Vector3, color: Color, glow: float = 0.0, solid: bool = true) -> void:
	var textured: bool = glow == 0.0
	var key: StandardMaterial3D = material(color, glow, textured)
	if not _surfaces.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[key] = tool
	_append_box(_surfaces[key], center, size)
	if solid:
		if _body == null:
			_body = StaticBody3D.new()
			_body.name = "Geometry"
			_body.collision_layer = GameConfig.LAYER_WORLD
			_body.collision_mask = 0
			parent.add_child(_body)
		var collision: CollisionShape3D = shape(size)
		collision.position = center
		_body.add_child(collision)


func commit(parent: Node3D) -> void:
	for key: StandardMaterial3D in _surfaces:
		var instance := MeshInstance3D.new()
		instance.mesh = (_surfaces[key] as SurfaceTool).commit()
		instance.material_override = key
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
				tool.set_uv(Vector2(point.dot(u), point.dot(v)) * 0.5)
				tool.add_vertex(point)
