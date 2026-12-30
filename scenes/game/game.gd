extends Node2D

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const Enemy = preload("res://scenes/enemy/enemy.gd")


func _on_enemy_spawn_timer_timeout() -> void:
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	add_child(enemy)
	enemy.spawn_at_top()
