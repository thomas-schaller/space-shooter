extends Node2D

const ENEMY_SCENE: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const HEALTH_PICKUP_SCENE: PackedScene = preload("res://scenes/health_pickup/health_pickup.tscn")
const HighScoreStore = preload("res://scripts/high_score_store.gd")

@export var world_size: Vector2 = Vector2(2560, 1440)
var world_bounds: Rect2
const Player = preload("res://scenes/player/player.gd")
const Controls = preload("res://scripts/player_controls.gd")
const Revival = preload("res://scripts/revival.gd")
const CoopCamera = preload("res://scenes/camera/coop_camera.gd")
const CoopHUD = preload("res://scenes/hud/coop_hud.gd")
const PLAYER_SCENE = preload("res://scenes/player/player.tscn")
@export var local_coop: bool = false
@export_range(1.0, 1000.0) var revive_radius: float = 75.0
@export_range(0.1, 60.0) var revive_duration: float = 5.0
@export_range(1, 1000) var revive_health: int = 20
@export_range(0.0, 60.0) var revive_immunity: float = 2.0
var controls: RefCounted
var players: Array[Player] = []
var coop_camera: CanvasLayer
var enemy_spawn_index: int = 0
var pickup_spawn_index: int = 0
@export_range(56.0, 100000.0) var enemy_spawn_width: float = 2560.0
@export_range(1.0, 2000.0) var enemy_min_speed: float = 75.0
@export_range(1.0, 2000.0) var enemy_max_speed: float = 250.0
@export_range(0.1, 60.0) var enemy_min_fire_interval: float = 1.0
@export_range(0.1, 60.0) var enemy_max_fire_interval: float = 4.0
var enemy_rng := RandomNumberGenerator.new()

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
	var view: Rect2 = get_viewport_rect()
	var size: Vector2 = world_size.max(view.size)
	world_bounds = Rect2(view.get_center() - size / 2.0, size)
	$Player.movement_bounds = world_bounds
	players.append($Player)
	$Camera.world_bounds = world_bounds
	$Camera.target = $Player
	$Camera.global_position = view.get_center()
	$Camera.force_update_scroll()
	$Background.configure(world_bounds)
	if local_coop:
		_setup_coop()
		if high_score_path == "user://high_score.cfg":
			high_score_path = "user://high_score_coop.cfg"
	elif controls != null:
		controls.install()
		$Player.input_prefix = "p1_"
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
	enemy.play_bounds = world_bounds
	enemy.speed = enemy_rng.randf_range(minf(enemy_min_speed, enemy_max_speed), maxf(enemy_min_speed, enemy_max_speed))
	enemy.fire_interval = enemy_rng.randf_range(minf(enemy_min_fire_interval, enemy_max_fire_interval), maxf(enemy_min_fire_interval, enemy_max_fire_interval))
	enemy.destroyed.connect(_on_enemy_destroyed)
	enemy.escaped.connect(_on_enemy_escaped)
	add_child(enemy)
	var pilot := _spawn_pilot(enemy_spawn_index)
	enemy_spawn_index += 1
	enemy.spawn_at_top(pilot.global_position.x, enemy_spawn_width, enemy_rng)


func _on_health_pickup_spawn_timer_timeout() -> void:
	if game_over:
		return
	var pickup: HealthPickup = HEALTH_PICKUP_SCENE.instantiate()
	add_child(pickup)
	if local_coop:
		var pilot := _spawn_pilot(pickup_spawn_index)
		pickup_spawn_index += 1
		var view_index := players.find(pilot) if coop_camera.split else 0
		pickup.spawn_at_top(coop_camera.views[view_index])
	else:
		pickup.spawn_at_top()


func _on_player_died() -> void:
	if game_over:
		return
	if local_coop:
		for pilot in players:
			if pilot.health > 0:
				return
		coop_camera.hide()
	game_over = true
	$EnemySpawnTimer.stop()
	$HealthPickupSpawnTimer.stop()
	# Only the entities owned by this round are removed; the HUD remains active.
	for child in get_children():
		if child is CharacterBody2D or child.is_in_group("enemies") \
			or child.is_in_group("health_pickups") or child.is_in_group("player_projectiles") \
			or child.is_in_group("enemy_projectiles"):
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
	var error: Error
	if local_coop or controls != null:
		var next = load("res://scenes/game/game.tscn").instantiate()
		next.local_coop = local_coop
		next.controls = controls
		next.high_score_path = high_score_path
		next.revive_radius = revive_radius
		next.revive_duration = revive_duration
		next.revive_health = revive_health
		next.revive_immunity = revive_immunity
		error = get_tree().change_scene_to_node(next)
	else:
		error = get_tree().reload_current_scene()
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

func _setup_coop() -> void:
	process_physics_priority = 100
	if controls == null:
		controls = Controls.new()
		controls.load_settings()
	controls.install()
	var first := players[0]
	first.cooperative = true
	first.input_prefix = "p1_"
	first.normal_color = Color(0.45, 0.82, 1.0)
	first.position.x -= 100
	var second: Player = PLAYER_SCENE.instantiate()
	second.name = "Player2"
	second.cooperative = true
	second.input_prefix = "p2_"
	second.normal_color = Color(0.55, 1.0, 0.55)
	second.movement_bounds = world_bounds
	second.position = first.position + Vector2(200, 0)
	add_child(second)
	players.append(second)
	second.died.connect(_on_player_died)
	$Camera.set_physics_process(false)
	coop_camera = CoopCamera.new()
	add_child(coop_camera)
	coop_camera.configure(players, $Camera, world_bounds)
	$HUD.layer = 2
	for child in $HUD.get_children():
		if child.name != "GameOver":
			child.hide()
	var overlay := CoopHUD.new()
	overlay.game = self
	$HUD.add_child(overlay)

func _physics_process(delta: float) -> void:
	if not local_coop or game_over:
		return
	for i in range(2):
		var pilot := players[i]
		var partner := players[1 - i]
		if pilot.health <= 0:
			pilot.revival_progress = Revival.advance(pilot.revival_progress,
				pilot.global_position.distance_to(partner.global_position), partner.health > 0,
				delta, revive_radius, revive_duration)
			if pilot.revival_progress >= revive_duration:
				pilot.revive(revive_health, revive_immunity)
	coop_camera.update_views()
	$Background.extra_views = coop_camera.views
	$Background._update_tiles()

func _spawn_pilot(index: int) -> Player:
	var living: Array[Player] = []
	for pilot in players:
		if pilot.health > 0:
			living.append(pilot)
	return living[index % living.size()]

func enemy_is_visible(point: Vector2) -> bool:
	if not local_coop:
		return ($Camera.get_canvas_transform().affine_inverse() * get_viewport_rect()).has_point(point)
	for view in coop_camera.views:
		if view.has_point(point):
			return true
	return false
