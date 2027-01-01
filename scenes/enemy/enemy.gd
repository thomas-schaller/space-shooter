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
@export_range(0.1, 60.0) var fire_interval: float = 2.0
@export_range(1, 1000) var contact_damage: int = 20


func _ready() -> void:
	$FireTimer.start(fire_interval)
	exit_y = play_bounds.end.y if play_bounds.has_area() else ViewBounds.visible_world_rect(self).end.y


func spawn_at_top(center_x: float, spawn_width: float, rng: RandomNumberGenerator) -> void:
	var bounds: Rect2 = play_bounds if play_bounds.has_area() else ViewBounds.visible_world_rect(self)
	exit_y = bounds.end.y
	var half_width: float = maxf(0.0, spawn_width / 2.0 - HALF_SIZE.x)
	global_position = Vector2(rng.randf_range(center_x - half_width, center_x + half_width), bounds.position.y - HALF_SIZE.y)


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
	if not (get_parent().enemy_is_visible(global_position) if get_parent().has_method("enemy_is_visible") else screen.has_point(global_position)):
		return
	var projectile = EnemyProjectileScene.instantiate()
	get_parent().add_child(projectile)
	projectile.global_position = $Muzzle.global_position
