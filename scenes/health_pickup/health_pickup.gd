extends Area2D

const ViewBounds = preload("res://scripts/view_bounds.gd")
var exit_y: float

const Player = preload("res://scenes/player/player.gd")
const HALF_SIZE: Vector2 = Vector2(18.0, 18.0)

@export_range(1.0, 2000.0) var speed: float = 120.0
@export_range(1, 1000) var heal_amount: int = 25


func _ready() -> void:
	exit_y = ViewBounds.visible_world_rect(self).end.y


func spawn_at_top(view: Rect2 = Rect2()) -> void:
	var screen: Rect2 = view if view.has_area() else ViewBounds.visible_world_rect(self)
	exit_y = screen.end.y
	var min_x: float = screen.position.x + HALF_SIZE.x
	var max_x: float = screen.end.x - HALF_SIZE.x
	var spawn_x: float = screen.get_center().x
	if min_x <= max_x:
		spawn_x = randf_range(min_x, max_x)
	global_position = Vector2(spawn_x, screen.position.y - HALF_SIZE.y)


func _physics_process(delta: float) -> void:
	global_position += Vector2.DOWN * speed * delta
	if global_position.y - HALF_SIZE.y > exit_y:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or body.is_queued_for_deletion():
		return
	if body is Player and body.health > 0:
		queue_free()
		body.heal(heal_amount)
