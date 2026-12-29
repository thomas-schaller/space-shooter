extends Area2D

@export var speed: float = 700.0

func _physics_process(delta: float) -> void:
	position += Vector2.UP * speed * delta
	if global_position.y + 12.0 < get_viewport_rect().position.y:
		queue_free()
