extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
var failures: int = 0
var test_record: bool = OS.get_environment("SPACE_SHOOTER_TEST_USERDATA") == "1"


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func settle() -> void:
	for index in range(5):
		await process_frame
		await physics_frame


func run_tests() -> void:
	var game: Node2D = GAME.instantiate()
	root.add_child(game)
	current_scene = game
	game._on_restart_requested()
	check(not game.restarting, "Restart during play must be ignored")

	for round_index in range(3):
		var player = game.get_node("Player")
		var hud = game.get_node("HUD")
		check(not game.game_over and not game.restarting, "New round state must reset")
		check(player.health == 100 and hud.get_node("HealthBar").value == 100,
			"New round must start with full health and HUD")
		check(not hud.get_node("GameOver").visible, "Game Over must initially be hidden")
		check(not game.get_node("EnemySpawnTimer").is_stopped()
			and not game.get_node("HealthPickupSpawnTimer").is_stopped(), "Both timers restart")
		check(game.get_node("EnemySpawnTimer").time_left > 1.0
			and game.get_node("HealthPickupSpawnTimer").time_left > 9.0, "Timers get full intervals")
		check(player.health_changed.get_connections().size() == 1
			and player.died.get_connections().size() == 1, "No duplicate player connections")
		if test_record:
			check(game.score == 0, "Reload must reset the current score")
			if round_index > 0:
				check(game.high_score >= 100, "Reload must preserve the saved record")
			game._on_enemy_spawn_timer_timeout()
			get_nodes_in_group("enemies").back().destroy()
			await process_frame
		game._on_enemy_spawn_timer_timeout()
		game._on_health_pickup_spawn_timer_timeout()
		player.fire()
		var old_entities: Array[Node] = []
		for group in ["enemies", "health_pickups", "player_projectiles"]:
			old_entities.append_array(get_nodes_in_group(group))
		check(old_entities.size() == 3, "Prepare all round entity types")
		# Kill through an actual physics collision, including deferred cleanup.
		var enemy: Area2D = get_nodes_in_group("enemies")[0]
		enemy.position = player.position
		player.take_damage(80)
		await settle()
		check(game.game_over and not is_instance_valid(player), "Contact death must end round")
		check(game.get_node("EnemySpawnTimer").is_stopped()
			and game.get_node("HealthPickupSpawnTimer").is_stopped(), "Both timers must stop")
		check(hud.get_node("GameOver").visible and hud.get_node("HealthBar").value == 0,
			"Game Over and zero health must be visible")
		var button: Button = hud.get_node("GameOver/Panel/Content/RestartButton")
		check(button.has_focus(), "Restart button needs keyboard/controller focus")
		for entity in old_entities:
			check(not is_instance_valid(entity), "Old entities must be freed")
		game._on_enemy_spawn_timer_timeout()
		game._on_health_pickup_spawn_timer_timeout()
		game._on_player_died()
		await settle()
		for group in ["enemies", "health_pickups", "player_projectiles"]:
			check(get_nodes_in_group(group).is_empty(), "No spawning after Game Over")

		var old_game: Node2D = game
		if round_index < 2:
			# Exercise the focused Button's real GUI event handling.
			var press: InputEvent = InputEventKey.new() if round_index == 0 else InputEventJoypadButton.new()
			if press is InputEventKey:
				press.physical_keycode = KEY_ENTER
			else:
				press.button_index = JOY_BUTTON_A
			press.pressed = true
			Input.parse_input_event(press)
			await settle()
			var release: InputEvent = press.duplicate()
			release.pressed = false
			Input.parse_input_event(release)
		else:
			button.pressed.emit()
			button.pressed.emit()
			check(game.restarting, "Repeated restart requests must be guarded")
		await settle()
		check(not is_instance_valid(old_game), "Restart must free the old scene")
		game = current_scene
		if is_instance_valid(old_game):
			quit(1)
			return
		check(is_instance_valid(game) and game != old_game, "Restart must replace the scene")

	check(game.get_node("Player").health == 100 and not game.game_over,
		"Final restarted round must be playable")
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: collision death, cleanup, stopped spawns, keyboard/controller restart and repeated rounds")
	quit(0 if failures == 0 else 1)
