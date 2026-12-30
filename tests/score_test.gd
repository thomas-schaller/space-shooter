extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const SHOT: PackedScene = preload("res://scenes/projectile/projectile.tscn")
const Store = preload("res://scripts/high_score_store.gd")
var failures: int = 0
var save_path: String = "/tmp/space-shooter-score-test-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func step(frames: int = 5) -> void:
	for index in range(frames):
		await physics_frame


func spawn_enemy(game: Node2D, at: Vector2) -> Area2D:
	game._on_enemy_spawn_timer_timeout()
	var enemy: Area2D = get_nodes_in_group("enemies").back()
	enemy.position = at
	return enemy


func shoot(game: Node2D, at: Vector2) -> void:
	var shot: Area2D = SHOT.instantiate()
	shot.position = at
	game.add_child(shot)


func create_game() -> Node2D:
	var game: Node2D = GAME.instantiate()
	game.high_score_path = save_path
	root.add_child(game)
	game.get_node("EnemySpawnTimer").stop()
	game.get_node("HealthPickupSpawnTimer").stop()
	return game


func run_tests() -> void:
	var store = Store.new(save_path)
	check(store.load_score() == 0, "Missing record starts at zero")
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string("not a config file {{{")
	file.close()
	check(store.load_score() == 0, "Malformed record must be ignored")
	var config := ConfigFile.new()
	for invalid in [-20, "200", 3.5]:
		config.set_value("scores", "high_score", invalid)
		config.save(save_path)
		check(store.load_score() == 0, "Invalid record type or range must be ignored")
	DirAccess.remove_absolute(save_path)
	var unavailable = Store.new(save_path + "/missing/file.cfg")
	check(unavailable.save_score(100) != OK, "Write failure must be returned")

	var game: Node2D = create_game()
	check(game.score == 0 and game.high_score == 0, "Initial scores are zero")
	var enemy: Area2D = spawn_enemy(game, Vector2(150, 200))
	shoot(game, enemy.position)
	shoot(game, enemy.position)
	await step()
	check(game.score == 100 and game.high_score == 100, "Two shots count one enemy once")
	check(game.get_node("HUD/ScoreLabel").text == "Score : 100   |   Record : 100", "HUD score")
	check(store.load_score() == 100, "Record saved immediately")
	# One shot must not award points for two overlapping enemies.
	spawn_enemy(game, Vector2(400, 200))
	spawn_enemy(game, Vector2(400, 200))
	shoot(game, Vector2(400, 200))
	await step()
	check(game.score == 200 and game.high_score == 200, "Single shot counts a single enemy")
	for node in get_nodes_in_group("enemies"):
		node.queue_free()
	await process_frame

	enemy = spawn_enemy(game, Vector2(150, 0))
	var bottom: float = enemy.get_viewport_rect().end.y
	enemy.position.y = bottom + 10
	await step(2)
	check(game.score == 200, "Partially visible enemy has no penalty")
	enemy.position.y = bottom + 29
	await step()
	check(game.score == 150 and game.high_score == 200, "Escaped enemy loses 50, record remains")
	for index in range(4):
		spawn_enemy(game, Vector2(150, bottom + 29))
	await step()
	check(game.score == 0 and game.high_score == 200, "Score cannot fall below zero")
	var player = game.get_node("Player")
	spawn_enemy(game, player.position)
	await step()
	check(player.health == 80 and game.score == 0, "Contact gives no kill points")

	# Configurable points and cleanup must not create spurious score events.
	game.kill_points = 30
	game.escape_penalty = 10
	enemy = spawn_enemy(game, Vector2(150, 200))
	enemy.destroy()
	enemy.destroy()
	check(game.score == 30, "Configured kill value and duplicate destruction guard")
	spawn_enemy(game, Vector2(150, bottom + 29))
	await step()
	check(game.score == 20, "Configured escape penalty")
	spawn_enemy(game, Vector2(150, 200))
	player.take_damage(1000)
	game._on_enemy_destroyed()
	game._on_enemy_escaped()
	await step()
	check(game.score == 20 and game.high_score == 200, "Game Over ignores all score changes")
	check(game.get_node("HUD/GameOver/Panel/Content/ScoreSummary").text ==
		"Score : 20   |   Record : 200", "Final score summary")
	game.queue_free()
	await process_frame

	# A new scene/store reads the record from disk with no shared in-memory state.
	game = create_game()
	check(game.score == 0 and game.high_score == 200, "New round resets score and loads record")
	check(game.get_node("HUD/ScoreLabel").text == "Score : 0   |   Record : 200", "Restored record HUD")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	if failures == 0:
		print("PASS: score, penalties, simultaneous impacts, HUD, persistence and invalid files")
	quit(0 if failures == 0 else 1)
