extends SceneTree

const GAME: PackedScene = preload("res://scenes/game/game.tscn")
var failures: int = 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run_tests() -> void:
	# Exercise the real composition, including the parent's initial synchronization.
	for maximum in [100, 60]:
		var game: Node2D = GAME.instantiate()
		var player = game.get_node("Player")
		player.max_health = maximum
		root.add_child(game)
		game.get_node("EnemySpawnTimer").stop()
		var bar: ProgressBar = game.get_node("HUD/HealthBar")
		var label: Label = game.get_node("HUD/HealthLabel")
		check(bar.max_value == maximum and bar.value == maximum,
			"HUD must initialize from configured player health")
		check(label.text == "PV : %d / %d" % [maximum, maximum], "Initial HP text")
		player.take_damage(20)
		check(bar.value == maximum - 20, "Damage must update the gauge through the signal")
		check(label.text == "PV : %d / %d" % [maximum - 20, maximum], "Damage HP text")
		player.take_damage(1000)
		await process_frame
		check(not is_instance_valid(player), "Player must be freed after death")
		check(bar.value == 0 and label.text == "PV : 0 / %d" % maximum,
			"HUD must retain zero HP after player deletion")
		game.queue_free()
		await process_frame
	if failures == 0:
		print("PASS: HUD initialization, configured maximum, damage and death")
	quit(0 if failures == 0 else 1)
