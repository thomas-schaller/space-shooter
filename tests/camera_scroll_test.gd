extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const ViewBounds = preload("res://scripts/view_bounds.gd")
const SHOT: PackedScene = preload("res://scenes/projectile/projectile.tscn")
var failures: int = 0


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
	root.add_child(game)
	current_scene = game
	game.get_node("EnemySpawnTimer").stop()
	game.get_node("HealthPickupSpawnTimer").stop()
	var camera: Camera2D = game.get_node("Camera")
	var player = game.get_node("Player")
	var center: Vector2 = camera.position
	var hud: Label = game.get_node("HUD/HealthLabel")
	var hud_position: Vector2 = hud.get_global_transform_with_canvas().origin
	var original_view: Rect2 = ViewBounds.visible_world_rect(game)
	check(original_view.position.is_equal_approx(Vector2.ZERO), "Initial view must preserve layout")
	player.position = center + Vector2(30, 30)
	await step()
	check(camera.position.is_equal_approx(center), "No camera movement in central safe zone")
	# Real input reaches the scrolling region and carries the world opposite the ship.
	player.position = center + Vector2(original_view.size.x * 0.3 - 10, 0)
	var landmark_before: Vector2 = game.get_canvas_transform() * Vector2(200, 200)
	Input.action_press("move_right")
	await step(12)
	Input.action_release("move_right")
	await step()
	check(camera.position.x > center.x, "Camera follows when ship approaches right edge")
	var landmark_after: Vector2 = game.get_canvas_transform() * Vector2(200, 200)
	check(landmark_after.x < landmark_before.x, "World must move opposite player direction")
	var stopped: Vector2 = camera.position
	await step(5)
	check(camera.position.is_equal_approx(stopped), "Camera must stop with the ship")
	check(hud.get_global_transform_with_canvas().origin.is_equal_approx(hud_position), "HUD stays fixed")

	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		player.position = center + direction * 2000
		await step()
		var view: Rect2 = ViewBounds.visible_world_rect(game)
		var sprite: Sprite2D = player.get_node("Sprite2D")
		var bounds: Rect2 = sprite.global_transform * sprite.get_rect()
		check(view.position.y >= game.world_bounds.position.y - 0.1
			and view.end.y <= game.world_bounds.end.y + 0.1, "Camera respects vertical limits")
		check(bounds.position.y >= game.world_bounds.position.y - 0.1
			and bounds.end.y <= game.world_bounds.end.y + 0.1, "Player respects vertical limits")
		check(view.grow(0.1).encloses(bounds), "Player must remain visible at world limits")

	# Move far enough that spawning at screen coordinates would be incorrect.
	player.position = game.world_bounds.end - Vector2(100, 100)
	await step()
	var view: Rect2 = ViewBounds.visible_world_rect(game)
	check(view.position.x > 0 and view.position.y > 0, "Test view must have a world offset")
	game._on_enemy_spawn_timer_timeout()
	var enemy: Area2D = get_nodes_in_group("enemies").back()
	check(absf(enemy.position.x - player.global_position.x) <= 1280.0,
		"Enemy must spawn around player")
	check(is_equal_approx(enemy.position.y, game.world_bounds.position.y - 28), "Enemy above world top")
	game._on_health_pickup_spawn_timer_timeout()
	var pickup: Area2D = get_nodes_in_group("health_pickups").back()
	check(pickup.position.x >= view.position.x + 18 and pickup.position.x <= view.end.x - 18,
		"Pickup must spawn in visible horizontal range")
	check(is_equal_approx(pickup.position.y, view.position.y - 18), "Pickup above actual camera view")
	var exit_line: float = enemy.exit_y
	# Moving the camera must not itself count a lower enemy as escaped.
	enemy.position.y = view.position.y + 100
	player.position.y = game.world_bounds.position.y + 100
	await step()
	check(is_instance_valid(enemy) and enemy.exit_y == exit_line, "Camera cannot consume enemy")
	check(game.score == 0, "Scrolling cannot change score")

	# Projectiles use world positions for collisions even after camera movement.
	view = ViewBounds.visible_world_rect(game)
	enemy.position = view.get_center()
	enemy.speed = 1
	var shot: Area2D = SHOT.instantiate()
	shot.position = enemy.position
	game.add_child(shot)
	await step(5)
	check(not is_instance_valid(enemy) and game.score == 100, "Scrolled-world hit awards points")
	var projectile: Area2D = SHOT.instantiate()
	projectile.position = view.get_center()
	projectile.play_bounds = game.world_bounds
	game.add_child(projectile)
	player.position.y = game.world_bounds.end.y - 100
	await step()
	view = ViewBounds.visible_world_rect(game)
	projectile.position.y = view.position.y - 20
	await step()
	check(is_instance_valid(projectile), "Projectile survives outside camera")
	if is_instance_valid(projectile):
		projectile.position.y = game.world_bounds.position.y - 13
		await step()
		check(not is_instance_valid(projectile), "Projectile removed beyond world top")
	pickup.position.y = pickup.exit_y + 19
	await step()
	check(not is_instance_valid(pickup), "Scrolled pickup cleanup works")

	var frozen: Vector2 = camera.position
	player.take_damage(1000)
	await step()
	check(is_instance_valid(camera) and camera.position.is_equal_approx(frozen),
		"Game Over keeps camera and background stable")
	check(is_instance_valid(game.get_node("Background")), "Background survives Game Over")
	game._on_restart_requested()
	for index in range(5):
		await process_frame
		await physics_frame
	game = current_scene
	camera = game.get_node("Camera")
	check(camera.position.is_equal_approx(center), "Restart restores initial camera position")
	check(game.get_node("Player").health == 100, "Restart restores player")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: edge scrolling, world bounds, fixed HUD, shifted spawns, impacts and restart")
	quit(0 if failures == 0 else 1)
