extends Node2D

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup/health_pickup.tscn")
const HighScoreStore = preload("res://scripts/high_score_store.gd")

@export_range(1, 10000) var kill_points: int = 100
@export_range(1, 10000) var escape_penalty: int = 50
@export var high_score_path: String = "user://high_score.cfg"

var score: int = 0
var high_score: int = 0
var high_score_store: RefCounted

const HealthPickup = preload("res://scenes/health_pickup/health_pickup.gd")
var game_over: bool = false
var restarting: bool = false

const Enemy = preload("res://scenes/enemy/enemy.gd")


func _ready() -> void:
	high_score_store = HighScoreStore.new(high_score_path)
	high_score = high_score_store.load_score()
	$HUD.update_score(score, high_score)
	$Player.health_changed.connect($HUD.update_health)
	$HUD.update_health($Player.health, $Player.max_health)
	$Player.died.connect(_on_player_died)
	$HUD.restart_requested.connect(_on_restart_requested)


func _on_enemy_spawn_timer_timeout() -> void:
	if game_over:
		return
	var enemy: Enemy = ENEMY_SCENE.instantiate()
	enemy.destroyed.connect(_on_enemy_destroyed)
	enemy.escaped.connect(_on_enemy_escaped)
	add_child(enemy)
	enemy.spawn_at_top()


func _on_health_pickup_spawn_timer_timeout() -> void:
	if game_over:
		return
	var pickup: HealthPickup = HEALTH_PICKUP_SCENE.instantiate()
	add_child(pickup)
	pickup.spawn_at_top()


func _on_player_died() -> void:
	if game_over:
		return
	game_over = true
	$EnemySpawnTimer.stop()
	$HealthPickupSpawnTimer.stop()
	# Only the entities owned by this round are removed; the HUD remains active.
	for child in get_children():
		if child is Node2D:
			child.set_physics_process(false)
			child.queue_free()
	$HUD.show_game_over()


func _on_restart_requested() -> void:
	if not game_over or restarting:
		return
	restarting = true
	# Reload outside collision and GUI callbacks; a new scene owns all round state.
	call_deferred("_restart_game")


func _restart_game() -> void:
	var error: Error = get_tree().reload_current_scene()
	if error != OK:
		restarting = false
		push_error("Unable to restart game: %s" % error_string(error))


func _on_enemy_destroyed() -> void:
	_change_score(kill_points)


func _on_enemy_escaped() -> void:
	_change_score(-escape_penalty)


func _change_score(amount: int) -> void:
	if game_over:
		return
	score = maxi(0, score + amount)
	if score > high_score:
		high_score = score
		var error: Error = high_score_store.save_score(high_score)
		if error != OK:
			push_warning("Record non sauvegardé : %s" % error_string(error))
	$HUD.update_score(score, high_score)
