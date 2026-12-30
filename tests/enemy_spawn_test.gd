extends SceneTree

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


func run_tests() -> void:
	var game: Node2D = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	var timer: Timer = game.get_node("EnemySpawnTimer")
	check(is_equal_approx(timer.wait_time, 2.0), "Default spawn interval must be 2 seconds")
	check(not timer.is_stopped() and not timer.one_shot, "Spawn timer must automatically repeat")
	check(get_nodes_in_group("enemies").is_empty(), "No enemies expected at startup")

	# Accelerate the timer only for this test; the game keeps its 2 s default.
	timer.start(0.1)
	await step(5)
	check(get_nodes_in_group("enemies").is_empty(), "First enemy spawned too early")
	await step(5)
	var enemies := get_nodes_in_group("enemies")
	check(enemies.size() == 1, "Expected exactly one enemy after the first interval")
	if enemies.is_empty():
		quit(1)
		return

	var enemy: Area2D = enemies[0]
	var screen: Rect2 = enemy.get_viewport_rect()
	var start: Vector2 = enemy.global_position
	check(is_equal_approx(float(enemy.get("speed")), 150.0), "Default enemy speed must be 150 px/s")
	check(start.x >= screen.position.x + 28.0 and start.x <= screen.end.x - 28.0,
		"Enemy exceeds horizontal screen bounds")
	check(start.y >= screen.position.y - 28.01 and start.y < screen.position.y,
		"Enemy must spawn just above the viewport")

	await step(8)
	check(get_nodes_in_group("enemies").size() >= 2, "Timer did not repeat")
	check(is_equal_approx(enemy.global_position.x, start.x), "Enemy moved horizontally")
	check(enemy.global_position.y > start.y, "Enemy did not move downward")
	check(is_equal_approx(enemy.global_position.y - start.y, 150.0 * 8.0 / Engine.physics_ticks_per_second),
		"Enemy movement must respect configured speed")
	timer.stop()

	enemy.global_position.y = game.world_bounds.end.y + 10.0
	await step(2)
	check(is_instance_valid(enemy), "Enemy was removed while partially visible")
	enemy.global_position.y = game.world_bounds.end.y + 29.0
	await step(2)
	check(not is_instance_valid(enemy), "Enemy must be removed after leaving the playable world")

	# Check several independent random spawn positions.
	var positions: Array[float] = []
	for index in range(12):
		game.call("_on_enemy_spawn_timer_timeout")
		var spawned: Area2D = get_nodes_in_group("enemies").back()
		positions.append(spawned.global_position.x)
		check(spawned.global_position.x >= screen.position.x + 28.0
			and spawned.global_position.x <= screen.end.x - 28.0, "Spawn outside horizontal bounds")
		check(is_equal_approx(spawned.global_position.y, screen.position.y - 28.0),
			"Spawn must be above upper screen edge")
	check(positions.min() != positions.max(), "Spawn positions are not varied")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: enemy spawn interval, random positions, movement and cleanup")
	quit(0 if failures == 0 else 1)
