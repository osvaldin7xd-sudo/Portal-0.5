class_name LabBuilder
extends RefCounted
## Cria peças modulares do laboratório (caixas com malha e colisão simples).

static var _materials: Dictionary = {}


static func material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key: String = "%s:%.2f" % [color.to_html(), glow]
	if not _materials.has(key):
		var result := StandardMaterial3D.new()
		result.albedo_color = color
		result.roughness = 0.85
		if glow > 0.0:
			result.emission_enabled = true
			result.emission = color
			result.emission_energy_multiplier = glow
		_materials[key] = result
	return _materials[key]


static func box(parent: Node3D, center: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0

	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = material(color, glow)
	body.add_child(mesh)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	parent.add_child(body)
	return body
