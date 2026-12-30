extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
const PICKUP: PackedScene = preload("res://scenes/health_pickup/health_pickup.tscn")
const SHOT: PackedScene = preload("res://scenes/projectile/projectile.tscn")
const ENEMY: PackedScene = preload("res://scenes/enemy/enemy.tscn")
var failures: int = 0
var events: int = 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func step(frames: int) -> void:
	for index in range(frames):
		await physics_frame


func spawn(scene: PackedScene, game: Node2D, at: Vector2) -> Area2D:
	var area: Area2D = scene.instantiate()
	area.position = at
	game.add_child(area)
	return area


func run_tests() -> void:
	var game: Node2D = GAME.instantiate()
	root.add_child(game)
	game.get_node("EnemySpawnTimer").stop()
	var timer: Timer = game.get_node("HealthPickupSpawnTimer")
	check(timer.wait_time == 10.0 and not timer.is_stopped() and not timer.one_shot,
		"Pickup timer must repeat automatically every ten seconds")
	check(get_nodes_in_group("health_pickups").is_empty(), "No pickup at startup")
	timer.start(0.1)
	await step(5)
	check(get_nodes_in_group("health_pickups").is_empty(), "No early pickup")
	await step(5)
	check(get_nodes_in_group("health_pickups").size() == 1, "One pickup at first interval")
	await step(8)
	check(get_nodes_in_group("health_pickups").size() >= 2, "Pickup timer must repeat")
	timer.stop()
	for node in get_nodes_in_group("health_pickups"):
		node.queue_free()
	await process_frame

	var player = game.get_node("Player")
	player.health_changed.connect(func(_current: int, _maximum: int) -> void: events += 1)
	player.heal(25)
	player.heal(0)
	player.heal(-25)
	check(player.health == 100 and events == 0, "Full health and invalid heals emit nothing")
	player.take_damage(60)
	events = 0
	var pickup: Area2D = spawn(PICKUP, game, player.position)
	await step(5)
	check(not is_instance_valid(pickup) and player.health == 65 and events == 1,
		"Physical pickup must heal exactly once for 25 HP")
	check(game.get_node("HUD/HealthBar").value == 65, "Pickup must update HUD")
	var first: Area2D = spawn(PICKUP, game, player.position)
	var second: Area2D = spawn(PICKUP, game, player.position)
	await step(5)
	check(not is_instance_valid(first) and not is_instance_valid(second), "Both pickups consumed")
	check(player.health == 100 and events == 3, "Simultaneous pickups must clamp to maximum")
	pickup = spawn(PICKUP, game, player.position)
	await step(5)
	check(not is_instance_valid(pickup) and events == 3, "Full-health pickup consumed without signal")

	# Neither enemy nor projectile can collect or destroy a pickup.
	pickup = spawn(PICKUP, game, Vector2(100, 200))
	var shot: Area2D = spawn(SHOT, game, pickup.position)
	var enemy: Area2D = spawn(ENEMY, game, pickup.position)
	shot.set_physics_process(false)
	enemy.set_physics_process(false)
	await step(5)
	check(is_instance_valid(pickup), "Enemies and projectiles must ignore pickups")

	# Deferred deletion guard prevents duplicate collection of the same pickup.
	player.take_damage(60)
	events = 0
	pickup._on_body_entered(player)
	pickup._on_body_entered(player)
	check(player.health == 65 and events == 1, "Same pickup cannot heal twice")
	await process_frame

	# Spawn bounds, downward speed, cleanup and random positions.
	var positions: Array[float] = []
	for index in range(12):
		game._on_health_pickup_spawn_timer_timeout()
		var spawned: Area2D = get_nodes_in_group("health_pickups").back()
		var screen: Rect2 = spawned.get_viewport_rect()
		positions.append(spawned.position.x)
		check(spawned.position.x >= screen.position.x + 18.0
			and spawned.position.x <= screen.end.x - 18.0, "Spawn must fit horizontally")
		check(spawned.position.y == screen.position.y - 18.0, "Spawn above screen")
	check(positions.min() != positions.max(), "Spawn positions should vary")
	pickup = get_nodes_in_group("health_pickups").back()
	await step(2)
	var start: Vector2 = pickup.position
	await step(6)
	check(is_equal_approx(pickup.position.y - start.y, 120.0 * 6 / Engine.physics_ticks_per_second),
		"Pickup speed must be frame independent")
	pickup.position.y = pickup.get_viewport_rect().end.y + 10
	await step(2)
	check(is_instance_valid(pickup), "Partially visible pickup must remain")
	pickup.position.y = pickup.get_viewport_rect().end.y + 19
	await step(2)
	check(not is_instance_valid(pickup), "Offscreen pickup must be deleted")

	# A dead player can never be revived, including during deferred deletion.
	player.take_damage(1000)
	events = 0
	player.heal(25)
	pickup = spawn(PICKUP, game, player.position)
	pickup._on_body_entered(player)
	check(player.health == 0 and events == 0 and not pickup.is_queued_for_deletion(),
		"Dead player cannot heal or collect")
	await process_frame
	game.queue_free()
	await process_frame

	# Custom maximum and heal amount must be respected.
	game = GAME.instantiate()
	player = game.get_node("Player")
	player.max_health = 60
	root.add_child(game)
	game.get_node("EnemySpawnTimer").stop()
	game.get_node("HealthPickupSpawnTimer").stop()
	player.take_damage(30)
	pickup = spawn(PICKUP, game, player.position)
	pickup.heal_amount = 10
	await step(5)
	check(player.health == 40, "Configured pickup amount must be used")
	player.heal(1000)
	check(player.health == 60 and game.get_node("HUD/HealthBar").value == 60,
		"Healing must clamp to configured maximum and update HUD")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: pickup spawning, healing, HUD, collisions, bounds and cleanup")
	quit(0 if failures == 0 else 1)
