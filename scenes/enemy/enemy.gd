extends Area2D

# The visual and collision rectangle both fit inside these bounds.
const HALF_SIZE: Vector2 = Vector2(28.0, 28.0)

@export_range(1.0, 2000.0) var speed: float = 150.0


func spawn_at_top() -> void:
	var screen: Rect2 = get_viewport_rect()
	var min_x: float = screen.position.x + HALF_SIZE.x
	var max_x: float = screen.end.x - HALF_SIZE.x
	var spawn_x: float = screen.get_center().x
	if min_x <= max_x:
		spawn_x = randf_range(min_x, max_x)
	global_position = Vector2(spawn_x, screen.position.y - HALF_SIZE.y)


func _physics_process(delta: float) -> void:
	global_position += Vector2.DOWN * speed * delta
	if global_position.y - HALF_SIZE.y > get_viewport_rect().end.y:
		queue_free()
