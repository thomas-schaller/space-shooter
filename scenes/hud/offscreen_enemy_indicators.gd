extends Node2D

const SIZE: float = 16.0
const COLOR: Color = Color(0.94, 0.27, 0.27)

static func project_marker(point: Vector2, view: Rect2) -> Dictionary:
	if view.has_point(point):
		return {}
	var direction := Vector2(
		-1.0 if point.x < view.position.x else (1.0 if point.x >= view.end.x else 0.0),
		-1.0 if point.y < view.position.y else (1.0 if point.y >= view.end.y else 0.0)
	).normalized()
	var inset := Vector2(SIZE / 2.0, SIZE / 2.0).min(view.size / 2.0)
	return {
		"position": point.clamp(view.position + inset, view.end - inset),
		"direction": direction
	}

func _process(_delta: float) -> void:
	queue_redraw()

func collect_markers() -> Array[Dictionary]:
	var markers: Array[Dictionary] = []
	if not is_visible_in_tree():
		return markers
	var view: Rect2 = get_viewport_rect()
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy is Node2D or enemy.is_queued_for_deletion():
			continue
		var point: Vector2 = enemy.get_global_transform_with_canvas().origin
		var extent: Vector2 = Vector2(28, 28)
		var transform: Transform2D = enemy.get_global_transform_with_canvas()
		var bounds: Rect2 = transform * Rect2(-extent, extent * 2.0)
		if view.intersects(bounds):
			continue
		var marker := project_marker(point, view)
		if not marker.is_empty():
			markers.append(marker)
	return markers

func _draw() -> void:
	for marker in collect_markers():
		var center: Vector2 = marker["position"]
		var direction: Vector2 = marker["direction"]
		var side := direction.orthogonal()
		var half := SIZE / 2.0
		if direction.x != 0.0 and direction.y != 0.0:
			half /= sqrt(2.0)
		draw_colored_polygon(PackedVector2Array([
			center + direction * half,
			center - direction * half + side * half,
			center - direction * half - side * half
		]), COLOR)
