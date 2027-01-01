extends Area2D

const ViewBounds = preload("res://scripts/view_bounds.gd")
var exit_y: float
var play_bounds: Rect2

const Enemy = preload("res://scenes/enemy/enemy.gd")

@export var speed: float = 700.0

func _ready() -> void:
	exit_y = play_bounds.position.y if play_bounds.has_area() else ViewBounds.visible_world_rect(self).position.y


func _physics_process(delta: float) -> void:
	position += Vector2.UP * speed * delta
	if global_position.y + 12.0 < exit_y:
		queue_free()


# Physics may report several overlaps before queue_free() is processed.
func _on_area_entered(area: Area2D) -> void:
	if is_queued_for_deletion() or area.is_queued_for_deletion():
		return
	if not area is Enemy:
		return
	area.destroy()
	queue_free()
