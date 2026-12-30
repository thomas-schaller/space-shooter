extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const ENEMY: PackedScene = preload("res://scenes/enemy/enemy.tscn")
const PROJECTILE: PackedScene = preload("res://scenes/projectile/projectile.tscn")

var failures: int = 0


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


func run_tests() -> void:
	# A real player shot hits an enemy on its path.
	var game: Node2D = create_game()
	var player: CharacterBody2D = game.get_node("Player")
	var enemy: Area2D = spawn(ENEMY, game, player.position + Vector2(0, -100))
	var bystander: Area2D = spawn(ENEMY, game, player.position + Vector2(150, -100))
	Input.action_press("fire")
	await step(2)
	Input.action_release("fire")
	await step(9)
	check(not is_instance_valid(enemy), "A hit must destroy the enemy")
	check(get_nodes_in_group("player_projectiles").is_empty(), "A hit must consume the projectile")
	check(is_instance_valid(bystander), "An enemy outside the shot path must survive")
	check(is_instance_valid(player), "The player must survive its own shot")
	await clean_up(game)

	# Two simultaneous overlaps must consume only one enemy for a single shot.
	game = create_game()
	var first: Area2D = spawn(ENEMY, game, Vector2(320, 320))
	var second: Area2D = spawn(ENEMY, game, Vector2(320, 320))
	var shot: Area2D = spawn(PROJECTILE, game, Vector2(320, 320))
	await step(5)
	check(is_instance_valid(first) != is_instance_valid(second),
		"One projectile must destroy exactly one of two overlapping enemies")
	check(not is_instance_valid(shot), "The projectile must disappear after one hit")
	await clean_up(game)

	# Two simultaneous shots must not both be consumed by the same enemy.
	game = create_game()
	enemy = spawn(ENEMY, game, Vector2(320, 320))
	first = spawn(PROJECTILE, game, Vector2(320, 320))
	second = spawn(PROJECTILE, game, Vector2(320, 320))
	await step(5)
	check(not is_instance_valid(enemy), "Enemy must be destroyed")
	check(is_instance_valid(first) != is_instance_valid(second),
		"An already destroyed enemy must not consume a second projectile")
	await clean_up(game)

	# Overlaps outside the mask have no effect.
	game = create_game()
	player = game.get_node("Player")
	first = spawn(PROJECTILE, game, player.position)
	second = spawn(PROJECTILE, game, player.position)
	var pickup := Area2D.new()
	pickup.collision_layer = 8
	pickup.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(56, 56)
	shape.shape = rectangle
	pickup.add_child(shape)
	pickup.position = player.position
	game.add_child(pickup)
	await step(5)
	check(is_instance_valid(player) and is_instance_valid(first) and is_instance_valid(second),
		"Projectiles must ignore the player and each other")
	check(is_instance_valid(pickup), "Projectiles must ignore the pickup layer")
	await clean_up(game)

	# Enemies can cross one another without collision effects.
	game = create_game()
	player = game.get_node("Player")
	first = spawn(ENEMY, game, player.position + Vector2(150, 0))
	second = spawn(ENEMY, game, player.position + Vector2(150, 0))
	await step(5)
	check(is_instance_valid(first) and is_instance_valid(second) and is_instance_valid(player),
		"Enemy overlaps must not cause destruction at this stage")
	await clean_up(game)

	if failures == 0:
		print("PASS: projectile collisions, single-hit semantics and layer isolation")
	quit(0 if failures == 0 else 1)
