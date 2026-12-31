extends Area2D

signal destroyed
signal escaped

const EnemyProjectileScene = preload("res://scenes/enemy_projectile/enemy_projectile.tscn")

# The visual and collision rectangle both fit inside these bounds.
const ViewBounds = preload("res://scripts/view_bounds.gd")
var exit_y: float
var play_bounds: Rect2

const Player = preload("res://scenes/player/player.gd")
const HALF_SIZE: Vector2 = Vector2(28.0, 28.0)

@export_range(1.0, 2000.0) var speed: float = 150.0
@export_range(1, 1000) var contact_damage: int = 20


func _ready() -> void:
	exit_y = play_bounds.end.y if play_bounds.has_area() else ViewBounds.visible_world_rect(self).end.y


func spawn_at_top() -> void:
	var screen: Rect2 = ViewBounds.visible_world_rect(self)
	exit_y = play_bounds.end.y if play_bounds.has_area() else screen.end.y
	var min_x: float = screen.position.x + HALF_SIZE.x
	var max_x: float = screen.end.x - HALF_SIZE.x
	var spawn_x: float = screen.get_center().x
	if min_x <= max_x:
		spawn_x = randf_range(min_x, max_x)
	global_position = Vector2(spawn_x, screen.position.y - HALF_SIZE.y)


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	global_position += Vector2.DOWN * speed * delta
	if global_position.y - HALF_SIZE.y > exit_y:
		queue_free()
		escaped.emit()


func destroy() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	destroyed.emit()


func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or body.is_queued_for_deletion():
		return
	if body is Player and body.health > 0:
		queue_free()
		body.take_damage(contact_damage)


func _on_fire_timer_timeout() -> void:
	if is_queued_for_deletion():
		return
	var screen: Rect2 = ViewBounds.visible_world_rect(self)
	if not screen.has_point(global_position):
		return
	var projectile = EnemyProjectileScene.instantiate()
	get_parent().add_child(projectile)
	projectile.global_position = $Muzzle.global_position
