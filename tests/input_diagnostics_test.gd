extends SceneTree

const MENU = preload("res://scenes/menu/menu.tscn")

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var menu = MENU.instantiate()
	root.add_child(menu)
	menu.toggle_test()
	var actions := ["p1_move_up", "p1_move_right", "p1_fire", "p2_move_down", "p2_move_left", "p2_fire"]
	for action in actions:
		Input.action_press(action)
	menu.refresh_test()
	var passed: bool = menu.testing and menu.detected_actions(0).size() == 3 and menu.detected_actions(1).size() == 3
	passed = passed and menu.test_labels[0].text.contains("3/5") and menu.test_labels[1].text.contains("3/5")
	Input.action_release("p1_fire")
	menu.refresh_test()
	passed = passed and menu.detected_actions(0).size() == 2 and menu.detected_actions(1).size() == 3
	for action in actions:
		Input.action_release(action)
	menu.stop_test()
	passed = passed and not menu.testing and menu.test_labels[0].text == "J1 : —"
	menu.queue_free()
	await process_frame
	if not passed:
		push_error("Input diagnostics failed")
	quit(0 if passed else 1)
