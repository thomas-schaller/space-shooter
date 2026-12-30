extends SceneTree

var failures: int = 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func step() -> void:
	await physics_frame
	await physics_frame


func run_tests() -> void:
	var game: Node2D = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	var player: CharacterBody2D = game.get_node("Player")
	var sprite: Sprite2D = player.get_node("Sprite2D")
	var actions: Array[String] = ["move_left", "move_right", "move_up", "move_down"]
	var arrows: Array[int] = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
	var letters: Array[int] = [KEY_A, KEY_D, KEY_W, KEY_S]
	var buttons: Array[int] = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]
	var axes: Array[int] = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_LEFT_Y]
	var directions: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

	for index: int in range(actions.size()):
		var action: String = actions[index]
		for code: int in [arrows[index], letters[index]]:
			var key := InputEventKey.new()
			key.physical_keycode = code
			key.pressed = true
			check(InputMap.event_is_action(key, action), "Missing keyboard binding: " + action)
		var button := InputEventJoypadButton.new()
		button.button_index = buttons[index]
		button.pressed = true
		check(InputMap.event_is_action(button, action), "Missing D-pad binding: " + action)
		var motion := InputEventJoypadMotion.new()
		motion.axis = axes[index]
		motion.axis_value = -1.0 if index % 2 == 0 else 1.0
		check(InputMap.event_is_action(motion, action), "Missing stick binding: " + action)

		player.position = Vector2(640, 360)
		var start: Vector2 = player.position
		Input.action_press(action)
		await step()
		check((player.position - start).dot(directions[index]) > 0.0, "Movement failed: " + action)
		Input.action_release(action)
		await step()
		check(player.velocity.is_zero_approx(), "Player did not stop")

	Input.action_press("move_up")
	Input.action_press("move_right")
	await step()
	check(is_equal_approx(player.velocity.length(), 375.0), "Diagonal speed differs")
	Input.action_release("move_up")
	Input.action_release("move_right")

	var screen: Rect2 = game.world_bounds
	for corner: Vector2 in [screen.position - Vector2(50, 50), Vector2(screen.end.x + 50, screen.position.y - 50),
			Vector2(screen.position.x - 50, screen.end.y + 50), screen.end + Vector2(50, 50)]:
		player.position = corner
		await step()
		var bounds: Rect2 = sprite.global_transform * sprite.get_rect()
		check(bounds.position.y >= screen.position.y - 0.01 and bounds.end.y <= screen.end.y + 0.01,
			"Sprite leaves vertical world limits: " + str(bounds))
		check(is_equal_approx(sprite.rotation, -1.5665196), "Ship orientation changed")

	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: player movement, input bindings, speed, world bounds, orientation")
	quit(0 if failures == 0 else 1)
