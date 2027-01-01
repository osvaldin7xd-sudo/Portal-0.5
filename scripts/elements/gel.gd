class_name Gel
extends Node3D
## Superfície experimental: "repulsao", "aceleracao" ou "aderencia". Uma barreira pode apagá-la.

const COLORS: Dictionary = {
	"repulsao": Color(0.2, 0.55, 1.0),
	"aceleracao": Color(1.0, 0.55, 0.1),
	"aderencia": Color(0.55, 0.85, 0.25),
}

var kind: String = "repulsao"
var size: Vector3 = Vector3.ONE


func setup(gel_kind: String, area: Vector2) -> void:
	kind = gel_kind
	size = Vector3(area.x, 0.4, area.y)
	var paint: MeshInstance3D = LabBuilder.mesh(Vector3(area.x, 0.015, area.y), COLORS[kind], 0.5)
	paint.position.y = 0.008
	add_child(paint)


func _ready() -> void:
	add_to_group("gels")


static func kind_at(tree: SceneTree, feet: Vector3) -> String:
	for node: Node in tree.get_nodes_in_group("gels"):
		var gel := node as Gel
		var local: Vector3 = gel.to_local(feet)
		if absf(local.x) <= gel.size.x * 0.5 and absf(local.z) <= gel.size.z * 0.5 and absf(local.y) <= 0.2:
			return gel.kind
	return ""
