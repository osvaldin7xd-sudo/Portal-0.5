class_name Portal
extends Node3D
## Uma fenda: disco com borda colorida e, se a qualidade permitir, a visão da outra ponta.

const COLORS: Array[Color] = [Color(0.18, 0.9, 0.78), Color(0.78, 0.4, 1.0)]
## Camada visual das fendas; as câmeras internas não a desenham (sem recursão).
const VISUAL_LAYER: int = 1 << 15
const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D view : source_color, filter_linear;
uniform vec3 rim : source_color;
uniform bool has_view = false;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) { discard; }
	float swirl = 0.5 + 0.5 * sin(r * 18.0 - TIME * 4.0 + atan(p.y, p.x) * 3.0);
	vec3 inside = has_view ? texture(view, SCREEN_UV).rgb : rim * (0.25 + 0.2 * swirl);
	ALBEDO = mix(inside, rim, smoothstep(0.84, 0.9, r));
}
"""

static var _shader: Shader

var index: int = 0
var placed: bool = false
var host: Node3D
var viewport: SubViewport
var camera: Camera3D
var _material: ShaderMaterial


func setup(portal_index: int) -> void:
	index = portal_index
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("rim", COLORS[index])
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(GameConfig.PORTAL_HALF_WIDTH, GameConfig.PORTAL_HALF_HEIGHT) * 2.0
	quad.mesh = mesh
	quad.material_override = _material
	quad.position.z = 0.02
	quad.layers = VISUAL_LAYER
	add_child(quad)

	viewport = SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.size = Vector2i(16, 16)
	add_child(viewport)
	camera = Camera3D.new()
	viewport.add_child(camera)
	_material.set_shader_parameter("view", viewport.get_texture())
	visible = false


func set_view(enabled: bool, resolution: Vector2i = Vector2i.ZERO) -> void:
	_material.set_shader_parameter("has_view", enabled)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
	if enabled and viewport.size != resolution:
		viewport.size = resolution
