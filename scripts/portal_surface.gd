class_name PortalSurface
extends RefCounted
## Valida onde uma fenda pode ser aberta. Só corpos com o meta "portalable" aceitam,
## e o retângulo inteiro da fenda precisa caber na superfície, sem obstáculos à frente.

const NUDGES: Array[float] = [0.0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75]
const SAMPLES: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1),
	Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2.ZERO]


static func basis_for(normal: Vector3, forward: Vector3) -> Basis:
	var up: Vector3 = Vector3.UP
	if absf(normal.y) > 0.7:
		up = Vector3(forward.x, 0.0, forward.z)
		up = Vector3.FORWARD if up.length() < 0.01 else up.normalized()
		up = up.slide(normal).normalized()
	var x: Vector3 = up.cross(normal).normalized()
	return Basis(x, normal.cross(x).normalized(), normal)


static func cast(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, mask)
	query.collide_with_areas = (mask & GameConfig.LAYER_GRILL) != 0
	return space.intersect_ray(query)


## Retorna {"transform", "host"} ou um dicionário vazio se não couber.
static func fit(space: PhysicsDirectSpaceState3D, hit: Dictionary, forward: Vector3, other: Portal) -> Dictionary:
	var collider: Object = hit.get("collider")
	if collider == null or not collider.has_meta("portalable"):
		return {}
	var normal: Vector3 = (hit["normal"] as Vector3).normalized()
	var basis: Basis = basis_for(normal, forward)
	var center: Vector3 = hit["position"]
	var mask: int = GameConfig.LAYER_WORLD | GameConfig.LAYER_INTERACT

	# Em paredes, encosta a fenda no chão quando ele está logo abaixo.
	if absf(normal.y) < 0.3:
		var start: Vector3 = center + normal * 0.25
		var floor_hit: Dictionary = cast(space, start, start + Vector3.DOWN * 2.2, mask)
		if not floor_hit.is_empty():
			var wanted: float = (floor_hit["position"] as Vector3).y + GameConfig.PORTAL_HALF_HEIGHT + 0.03
			if center.y < wanted + 0.45:
				center.y = wanted

	var candidates: Array[Vector2] = []
	for dx: float in NUDGES:
		for dy: float in NUDGES:
			candidates.append(Vector2(dx, dy))
	candidates.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())

	for offset: Vector2 in candidates:
		var at: Vector3 = center + basis.x * offset.x + basis.y * offset.y
		if _fits(space, at, basis, mask) and not _overlaps(at, basis, other):
			return {"transform": Transform3D(basis, at), "host": collider}
	return {}


static func _fits(space: PhysicsDirectSpaceState3D, center: Vector3, basis: Basis, mask: int) -> bool:
	var normal: Vector3 = basis.z
	for sample: Vector2 in SAMPLES:
		var point: Vector3 = center \
			+ basis.x * sample.x * (GameConfig.PORTAL_HALF_WIDTH - 0.04) \
			+ basis.y * sample.y * (GameConfig.PORTAL_HALF_HEIGHT - 0.04)
		var hit: Dictionary = cast(space, point + normal * 0.2, point - normal * 0.1, mask)
		if hit.is_empty() or not (hit["collider"] as Object).has_meta("portalable"):
			return false
		if (hit["normal"] as Vector3).dot(normal) < 0.99 or absf(((hit["position"] as Vector3) - center).dot(normal)) > 0.03:
			return false
		if sample != Vector2.ZERO and not cast(space, center + normal * 0.08, point + normal * 0.08, mask).is_empty():
			return false
	return true


static func _overlaps(center: Vector3, basis: Basis, other: Portal) -> bool:
	if other == null or not other.placed or other.global_transform.basis.z.dot(basis.z) < 0.9:
		return false
	var local: Vector3 = basis.inverse() * (other.global_position - center)
	return absf(local.z) < 0.2 and absf(local.x) < GameConfig.PORTAL_HALF_WIDTH * 2.0 \
		and absf(local.y) < GameConfig.PORTAL_HALF_HEIGHT * 2.0
