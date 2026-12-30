extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const ENEMY: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const PROJECTILE: PackedScene = preload("res://scenes/projectile/projectile.tscn")
const Player = preload("res://scenes/player/player.gd")

var failures: int = 0
var health_events: Array[Vector2i] = []
var death_count: int = 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func step(frames: int) -> void:
	for index in range(frames):
		await physics_frame


func create_game() -> Node2D:
	var game: Node2D = GAME.instantiate()
	root.add_child(game)
	var timer: Timer = game.get_node("EnemySpawnTimer")
	timer.stop()
	return game


func spawn(scene: PackedScene, game: Node2D, at: Vector2) -> Area2D:
	var area: Area2D = scene.instantiate()
	area.position = at
	game.add_child(area)
	return area


func clean_up(game: Node2D) -> void:
	game.queue_free()
	await process_frame
	await physics_frame


func observe(player: Player) -> void:
	health_events.clear()
	death_count = 0
	player.health_changed.connect(func(current: int, maximum: int) -> void:
		health_events.append(Vector2i(current, maximum)))
	player.died.connect(func() -> void:
		death_count += 1)


func run_tests() -> void:
	var game: Node2D = create_game()
	var player: Player = game.get_node("Player")
	observe(player)
	check(player.health == 100 and player.max_health == 100, "Player must start at 100 HP")
	player.take_damage(0)
	player.take_damage(-20)
	check(player.health == 100 and health_events.is_empty(), "Invalid damage must be ignored")
	var shot: Area2D = spawn(PROJECTILE, game, player.position)
	await step(5)
	check(player.health == 100 and is_instance_valid(shot), "Own projectiles must not cause damage")
	var enemy: Area2D = spawn(ENEMY, game, player.position)
	await step(5)
	check(not is_instance_valid(enemy), "An enemy must disappear on contact")
	check(is_instance_valid(player) and player.health == 80, "Contact must remove 20 HP")
	check(health_events == [Vector2i(80, 100)], "Contact must emit exactly one health change")
	await step(5)
	check(player.health == 80, "An enemy must not damage the player repeatedly")

	# Two distinct enemies hitting simultaneously must both cause damage.
	var first: Area2D = spawn(ENEMY, game, player.position)
	var second: Area2D = spawn(ENEMY, game, player.position)
	await step(5)
	check(not is_instance_valid(first) and not is_instance_valid(second),
		"Both colliding enemies must disappear")
	check(player.health == 40 and health_events.size() == 3,
		"Distinct enemies must each cause damage, without invulnerability")

	# Fourth contact leaves 20 HP; fifth contact kills the player.
	enemy = spawn(ENEMY, game, player.position)
	await step(5)
	check(player.health == 20 and death_count == 0, "Fourth collision must leave 20 HP")
	enemy = spawn(ENEMY, game, player.position)
	await step(5)
	check(not is_instance_valid(enemy) and not is_instance_valid(player),
		"Fifth collision must destroy the player and enemy")
	check(health_events == [Vector2i(80, 100), Vector2i(60, 100), Vector2i(40, 100),
		Vector2i(20, 100), Vector2i(0, 100)], "Health events must report all five changes")
	check(death_count == 1, "Death signal must be emitted once")
	await clean_up(game)

	# A simultaneous projectile hit and contact consume the enemy only once.
	game = create_game()
	player = game.get_node("Player")
	observe(player)
	enemy = spawn(ENEMY, game, player.position)
	shot = spawn(PROJECTILE, game, player.position)
	await step(5)
	check(not is_instance_valid(enemy), "An overlapping enemy must be destroyed")
	check((player.health == 80 and is_instance_valid(shot))
		or (player.health == 100 and not is_instance_valid(shot)),
		"An enemy cannot both hit the player and consume a projectile")
	await clean_up(game)

	# Overkill clamps health at zero and repeated damage cannot emit death twice.
	game = create_game()
	player = game.get_node("Player")
	observe(player)
	player.take_damage(150)
	player.take_damage(20)
	player.fire()
	check(player.health == 0 and health_events == [Vector2i(0, 100)], "Overkill must clamp HP to zero")
	check(death_count == 1, "Repeated damage must not duplicate the death signal")
	check(get_nodes_in_group("player_projectiles").is_empty(), "Dead player cannot fire")
	await step(5)
	check(not is_instance_valid(player), "Dead player must be freed")
	await clean_up(game)

	# Configured max health is used when the scene enters the tree.
	var custom_player: Player = preload("res://scenes/player/player.tscn").instantiate()
	custom_player.max_health = 60
	root.add_child(custom_player)
	check(custom_player.health == 60, "Configured max health must set initial health")
	custom_player.queue_free()
	await process_frame

	if failures == 0:
		print("PASS: player health, contact damage, signals, death and overkill")
	quit(0 if failures == 0 else 1)
