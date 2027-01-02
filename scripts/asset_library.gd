class_name AssetLibrary
extends RefCounted
## Materiais PBR compartilhados e modelos .glb com dois níveis de detalhe.
## Os arquivos são gerados pelos scripts em tools/.

const LOD_DISTANCE: float = 14.0
## Objetos pequenos deixam de ser desenhados a partir desta distância.
const FAR_LIMIT: float = 34.0

## nome: [textura, cor, metálico, rugosidade, brilho]
const MATERIALS: Dictionary = {
	"wall": ["wall", Color(1.0, 1.0, 1.0), 0.1, 1.0, 0.0],
	"floor": ["floor", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"portal_panel": ["portal_panel", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"concrete": ["concrete", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"ceiling": ["ceiling", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"metal_light": ["metal", Color(1.0, 1.0, 1.0), 0.3, 1.0, 0.0],
	"metal_dark": ["metal", Color(0.36, 0.38, 0.43), 0.25, 1.0, 0.0],
	"paint_white": ["paint", Color(0.96, 0.97, 0.99), 0.0, 1.0, 0.0],
	"paint_orange": ["paint", Color(1.0, 0.68, 0.14), 0.0, 1.0, 0.0],
	"paint_teal": ["paint", Color(0.24, 0.62, 0.68), 0.0, 1.0, 0.0],
	"paint_red": ["paint", Color(0.85, 0.24, 0.2), 0.0, 1.0, 0.0],
	"wood": ["wood", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"wood_dark": ["wood", Color(0.62, 0.56, 0.5), 0.0, 1.0, 0.0],
	"fabric": ["fabric", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"plastic": ["plastic", Color(1.0, 1.0, 1.0), 0.0, 1.0, 0.0],
	"screen": ["screen", Color(1.0, 1.0, 1.0), 0.0, 1.0, 1.0],
	"shell": ["", Color(0.88, 0.9, 0.94), 0.15, 0.35, 0.0],
	"glass": ["", Color(0.7, 0.9, 1.0, 0.45), 0.1, 0.1, 0.25],
	"mirror": ["", Color(0.74, 0.86, 0.96), 0.4, 0.08, 0.2],
	"glow_red": ["", Color(1.0, 0.3, 0.22), 0.0, 0.5, 1.6],
	"glow_blue": ["", Color(0.2, 0.55, 1.0), 0.0, 0.5, 0.9],
	"glow_cyan": ["", Color(0.35, 0.9, 1.0), 0.0, 0.5, 1.4],
	"glow_lamp": ["", Color(0.95, 0.97, 1.0), 0.0, 0.5, 1.2],
}

static var quality: int = 1
static var _materials: Dictionary = {}
static var _all: Array[StandardMaterial3D] = []
static var _meshes: Dictionary = {}


static func material(name: String) -> StandardMaterial3D:
	if _materials.has(name):
		return _materials[name]
	var data: Array = MATERIALS[name]
	var result := StandardMaterial3D.new()
	result.resource_name = name
	var color: Color = data[1]
	result.albedo_color = color
	result.metallic = data[2]
	result.roughness = data[3]
	var texture: String = data[0]
	if not texture.is_empty():
		result.albedo_texture = load("res://assets/textures/%s_albedo.png" % texture)
		result.normal_texture = load("res://assets/textures/%s_normal.png" % texture)
		result.roughness_texture = load("res://assets/textures/%s_rough.png" % texture)
		result.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var glow: float = data[4]
	if glow > 0.0:
		result.emission_enabled = true
		if texture.is_empty():
			result.emission = color
		else:
			result.emission_texture = result.albedo_texture
			result.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			result.emission = Color.WHITE
		result.emission_energy_multiplier = glow
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if name == "screen":
		# A face do monitor mede 0,52 x 0,30 m e mostra a textura inteira.
		result.uv1_scale = Vector3(-1.0 / 0.52, 1.0 / 0.3, 1.0)
		result.uv1_offset = Vector3(0.5, 0.633, 0.0)
	register(result)
	_materials[name] = result
	return result


## Materiais registrados acompanham a opção de qualidade.
static func register(target: StandardMaterial3D) -> void:
	_all.append(target)
	_apply(target)


static func apply_quality(level: int) -> void:
	quality = level
	for target: StandardMaterial3D in _all:
		_apply(target)


static func _apply(target: StandardMaterial3D) -> void:
	# Baixa: luz por vértice e sem relevo. Média e Alta: por pixel, com mapa normal.
	target.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if quality == 0 \
		else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	target.normal_enabled = quality > 0 and target.normal_texture != null


## Nó com os filhos "LOD0" (perto) e "LOD1" (longe).
static func model(name: String, far_limit: float = 0.0, lod_distance: float = LOD_DISTANCE) -> Node3D:
	var root := Node3D.new()
	var meshes: Array = _load_meshes(name)
	for level: int in 2:
		var instance := MeshInstance3D.new()
		instance.name = "LOD%d" % level
		instance.mesh = meshes[level]
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if level == 0:
			instance.visibility_range_end = lod_distance
			instance.visibility_range_end_margin = 1.0
		else:
			instance.visibility_range_begin = lod_distance
			instance.visibility_range_begin_margin = 1.0
			instance.visibility_range_end = far_limit
		root.add_child(instance)
	return root


static func _load_meshes(name: String) -> Array:
	if not _meshes.has(name):
		var source: Node = (load("res://assets/models/%s.glb" % name) as PackedScene).instantiate()
		var result: Array = []
		for level: int in 2:
			var node := source.find_child("LOD%d" % level, true, false) as MeshInstance3D
			var mesh: ArrayMesh = node.mesh
			for surface: int in mesh.get_surface_count():
				mesh.surface_set_material(surface, material(mesh.surface_get_material(surface).resource_name))
			result.append(mesh)
		source.free()
		_meshes[name] = result
	return _meshes[name]
