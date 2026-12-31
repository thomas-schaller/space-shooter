extends Area2D

const Player = preload("res://scenes/player/player.gd")
@export var speed: float = 350.0
@export var damage: int = 10

func _physics_process(delta: float) -> void:
	global_position += Vector2.DOWN * speed * delta

func _on_body_entered(body: Node2D) -> void:
	if is_queued_for_deletion() or body.is_queued_for_deletion():
		return
	if body is Player and body.health > 0:
		queue_free()
		body.take_damage(damage)

func _on_lifetime_timeout() -> void:
	queue_free()
