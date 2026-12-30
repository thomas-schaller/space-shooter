extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const ViewBounds = preload("res://scripts/view_bounds.gd")
var failures: int = 0
var record_path: String = "/tmp/space-shooter-wrap-%d.cfg" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func step(frames: int = 3) -> void:
	for index in range(frames):
		await physics_frame


func run_tests() -> void:
	var game: Node2D = GAME.instantiate()
	game.high_score_path = record_path
	root.add_child(game)
	game.get_node("EnemySpawnTimer").stop()
	game.get_node("HealthPickupSpawnTimer").stop()
	var player = game.get_node("Player")
	var camera: Camera2D = game.get_node("Camera")
	var sprite: Sprite2D = player.get_node("Sprite2D")
	var shape: Rect2 = sprite.transform * sprite.get_rect()
	var minimum: Vector2 = game.world_bounds.position - shape.position
	var maximum: Vector2 = game.world_bounds.end - shape.end
	var initial_y: float = player.position.y
	var hud: Label = game.get_node("HUD/HealthLabel")
	var hud_position: Vector2 = hud.get_global_transform_with_canvas().origin
	# Cross several former world widths, inspecting every physics frame for jumps.
	for direction in [-1, 1]:
		player.position.x = minimum.x - 3 * game.world_bounds.size.x if direction < 0 else maximum.x + 3 * game.world_bounds.size.x
		await step()
		var action: String = "move_left" if direction < 0 else "move_right"
		Input.action_press(action)
		for index in range(20):
			var old_player: float = player.position.x
			var old_camera: float = camera.position.x
			await step(1)
			var distance: float = (player.position.x - old_player) * direction
			check(distance > 0 and distance < 10, "Ship must advance without teleporting")
			check(absf(camera.position.x - old_camera) < 10, "Camera must never jump at a boundary")
		Input.action_release(action)
		await step()
		var view: Rect2 = ViewBounds.visible_world_rect(game)
		check(view.grow(0.1).encloses(sprite.global_transform * sprite.get_rect()), "Ship stays visible")
		check(is_equal_approx(player.position.y, initial_y), "Horizontal movement preserves height")
		check(hud.get_global_transform_with_canvas().origin == hud_position, "HUD stays fixed")
		var background = game.get_node("Background")
		background._update_tiles()
		check(background.last_tile - background.first_tile < 6, "Background tile count stays bounded")
		var covered_left: float = game.world_bounds.position.x + background.first_tile * game.world_bounds.size.x
		var covered_right: float = game.world_bounds.position.x + (background.last_tile + 1) * game.world_bounds.size.x
		check(covered_left <= view.position.x and covered_right >= view.end.x, "Background covers view on both sides")
	check(game.score == 0 and player.health == 100, "Movement cannot affect health or score")
	player.position.y = minimum.y - 100
	player.keep_inside_world()
	check(is_equal_approx(player.position.y, minimum.y), "Top remains bounded")
	player.position.y = maximum.y + 100
	player.keep_inside_world()
	check(is_equal_approx(player.position.y, maximum.y), "Bottom remains bounded")
	player.position = Vector2(640, 497)
	await step()

	# Establish points using a real enemy outcome before checking escape penalties.
	game._on_enemy_spawn_timer_timeout()
	get_nodes_in_group("enemies").back().destroy()
	await process_frame
	check(game.score == 100, "Prepare score for penalty checks")
	game._on_enemy_spawn_timer_timeout()
	var enemy: Area2D = get_nodes_in_group("enemies").back()
	enemy.speed = 1
	var view: Rect2 = ViewBounds.visible_world_rect(game)
	check(is_equal_approx(enemy.exit_y, game.world_bounds.end.y), "Exit line is playable world bottom")
	enemy.position = Vector2(game.world_bounds.position.x + 100, view.end.y + 29)
	await step()
	check(is_instance_valid(enemy) and game.score == 100,
		"An enemy outside camera view but within world must survive without penalty")
	player.position.y = maximum.y - 100
	await step()
	check(is_instance_valid(enemy) and game.score == 100, "Camera cannot change escape outcome")
	enemy.position.y = game.world_bounds.end.y + 27
	await step()
	check(is_instance_valid(enemy) and game.score == 100, "Partially inside world must survive")
	enemy.position.y = game.world_bounds.end.y + 29
	await step()
	check(not is_instance_valid(enemy) and game.score == 50, "Fully outside world loses 50 once")
	await step()
	check(game.score == 50, "Escape penalty cannot repeat")
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(record_path)
	if failures == 0:
		print("PASS: continuous horizontal movement, seamless camera, tiled background, vertical limits and world escape penalty")
	quit(0 if failures == 0 else 1)
