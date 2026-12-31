extends SceneTree

func _initialize() -> void:
	call_deferred("run_test")

func run_test() -> void:
	var game: Node2D = load("res://scenes/game/game.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	Input.action_press("fire")
	await physics_frame
	await physics_frame
	Input.action_release("fire")
	var shots := get_nodes_in_group("player_projectiles")
	if shots.size() != 1:
		push_error("Expected one projectile")
		quit(1)
		return
	var shot: Node2D = shots[0]
	var start := shot.global_position
	await physics_frame
	await physics_frame
	if shot.global_position.y >= start.y:
		push_error("Projectile must move upward")
		quit(1)
		return
	shot.global_position.y = -30
	await physics_frame
	await physics_frame
	if not is_instance_valid(shot):
		push_error("Projectile must survive outside camera")
		quit(1)
		return
	shot.global_position.y = game.world_bounds.position.y - 13
	await physics_frame
	await physics_frame
	if is_instance_valid(shot):
		push_error("Projectile must be removed outside world")
		quit(1)
		return
	print("PASS: projectile spawn, movement and cleanup")
	quit(0)
