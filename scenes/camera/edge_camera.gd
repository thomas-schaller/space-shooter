extends Camera2D

# Fraction of the screen reserved near each edge before scrolling starts.
@export_range(0.05, 0.45) var edge_margin: float = 0.2
var world_bounds: Rect2
var target: Node2D


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return
	update_follow()


func update_follow() -> void:
	var half_view: Vector2 = get_viewport_rect().size / zoom / 2.0
	var dead_zone: Vector2 = half_view * (1.0 - 2.0 * edge_margin)
	var displacement: Vector2 = target.global_position - global_position
	global_position += displacement - displacement.clamp(-dead_zone, dead_zone)
	global_position.y = clampf(global_position.y,
		world_bounds.position.y + half_view.y, world_bounds.end.y - half_view.y)
	force_update_scroll()
