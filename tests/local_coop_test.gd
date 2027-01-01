extends SceneTree

const GAME := preload("res://scenes/game/game.tscn")
const Controls := preload("res://scripts/player_controls.gd")
const Revival := preload("res://scripts/revival.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run_tests() -> void:
	var settings := Controls.new("user://test_controls.cfg")
	check(not settings.rebind(0, 0, KEY_RIGHT), "Reject shared keyboard conflict")
	check(settings.rebind(0, 0, KEY_F), "Accept free key")
	check(settings.save_settings() == OK, "Save settings")
	var restored := Controls.new(settings.path)
	restored.load_settings()
	check(restored.keys[0][0] == KEY_F, "Load persistent key")
	restored.reset_keys()
	restored.devices = [0, 1]
	restored.install()
	var pad := InputEventJoypadButton.new()
	pad.device = 0
	pad.button_index = JOY_BUTTON_A
	pad.pressed = true
	check(InputMap.event_is_action(pad, "p1_fire") and not InputMap.event_is_action(pad, "p2_fire"), "Devices isolated")
	restored.devices = [-1, -1]
	var game = GAME.instantiate()
	game.local_coop = true
	game.controls = restored
	root.add_child(game)
	current_scene = game
	game.get_node("EnemySpawnTimer").stop()
	game.get_node("HealthPickupSpawnTimer").stop()
	var first = game.players[0]
	var second = game.players[1]
	var camera = game.coop_camera
	var overlay = game.get_node("HUD").get_child(-1)
	check(first.health == 100 and second.health == 100 and not camera.split, "Two pilots with shared view")
	check(game.high_score_path == "user://high_score_coop.cfg", "Separate record")
	var origin: Vector2 = second.position
	Input.action_press("p1_move_left")
	for i in range(4):
		await physics_frame
	Input.action_release("p1_move_left")
	check(first.position.x < origin.x - 200 and second.position == origin, "J1 movement independent")
	first.set_physics_process(false)
	second.set_physics_process(false)
	game.set_physics_process(false)
	first.position = Vector2(0, 400)
	second.position = Vector2(1000, 400)
	camera.update_views()
	check(camera.split and camera.views.size() == 2, "Horizontal split")
	check(camera.viewports[0].world_2d == game.get_world_2d() and camera.viewports[1].world_2d == game.get_world_2d(), "One simulation world")
	check(camera.views[0].has_point(first.position) and camera.views[1].has_point(second.position), "Independent views")
	check(camera.screens[0].end.x == camera.screens[1].position.x, "Side-by-side panes")
	var marker: Dictionary = overlay.partner_marker(0, camera.views[0], camera.screens[0])
	check(marker["label"] == "J2" and marker["color"] == overlay.PLAYER_COLORS[1], "Offscreen partner identified")
	check(overlay.partner_marker(0, camera.views[1], camera.screens[1]).is_empty(), "Visible partner has no arrow")
	check(game.enemy_is_visible(second.position) and not game.enemy_is_visible(Vector2(10000, 400)), "Enemy visibility across both views")
	second.position.x = 800
	camera.update_views()
	check(camera.split, "Hysteresis preserves split")
	second.position.x = 100
	camera.update_views()
	check(not camera.split, "Merge after approaching")
	second.position.y = 1000
	camera.update_views()
	check(camera.split, "Vertical distance also splits")
	# A predominantly vertical separation lets the players cross X without merging.
	first.position.x = 200
	camera.update_views()
	check(camera.split and camera.screens[1].position.x == 0.0
		and camera.screens[1].end.x == camera.screens[0].position.x,
		"Crossing while split places J2 left and J1 right")
	check(camera.textures[1].position == camera.screens[1].position
		and camera.textures[0].position == camera.screens[0].position,
		"Rendered panels follow player order")
	check(camera.views[0].has_point(first.position) and camera.views[1].has_point(second.position),
		"Swapping panels preserves player camera ownership")
	check(camera.divider_x() == camera.screens[0].position.x, "Divider stays centered")
	# Equal X keeps the existing order instead of arbitrarily changing the two sides.
	first.position.x = second.position.x
	camera.update_views()
	check(camera.screens[1].position.x == 0.0, "Equal X preserves previous order")
	# Merge, cross, then separate again with J1 to the right.
	first.position = Vector2(100, 400)
	second.position = Vector2(0, 400)
	camera.update_views()
	check(not camera.split, "Close players merge after crossing")
	first.position.x = 1000
	camera.update_views()
	check(camera.split and camera.screens[1].position.x == 0.0,
		"New split uses actual horizontal order")
	var reversed_marker: Dictionary = overlay.partner_marker(0, camera.views[0], camera.screens[0])
	check(reversed_marker["label"] == "J2" and reversed_marker["point"].x < camera.screens[0].position.x,
		"J1 right panel points left toward J2")
	reversed_marker = overlay.partner_marker(1, camera.views[1], camera.screens[1])
	check(reversed_marker["label"] == "J1" and reversed_marker["point"].x >= camera.screens[1].end.x,
		"J2 left panel points right toward J1")
	game._on_health_pickup_spawn_timer_timeout()
	var pickup = get_nodes_in_group("health_pickups").back()
	check(camera.views[0].position.x <= pickup.position.x
		and pickup.position.x <= camera.views[0].end.x,
		"J1 pickup still spawns in J1 view after swapping panels")
	pickup.queue_free()
	first.position.x = -1000
	camera.update_views()
	check(camera.screens[0].position.x == 0.0, "Crossing back restores J1 on the left")
	second.position = first.position + Vector2(75, 0)
	first.take_damage(100)
	check(first.health == 0 and not game.game_over, "Single death leaves round active")
	var down_marker: Dictionary = overlay.partner_marker(1, Rect2(Vector2(1000, 0), Vector2(640, 720)), Rect2(0, 0, 640, 720))
	check(down_marker["color"] == overlay.DOWN_COLOR, "Disabled partner marker orange")
	game._on_enemy_spawn_timer_timeout()
	get_nodes_in_group("enemies").back().destroy()
	check(game.score == 100 and game.high_score >= 100, "Shared score")
	first.fire()
	check(get_nodes_in_group("player_projectiles").is_empty(), "Disabled pilot cannot fire")
	game._physics_process(4.0)
	check(first.health == 0 and first.revival_progress == 4.0, "Revival not yet complete")
	second.take_damage(10)
	second.fire()
	game._physics_process(0.5)
	check(first.revival_progress == 4.5, "Damage and fire do not interrupt rescue")
	second.position.x += 1
	game._physics_process(0.1)
	check(first.revival_progress == 0, "Leaving radius resets")
	second.position.x -= 1
	for tick in range(300):
		game._physics_process(1.0 / 60.0)
	check(first.health == 20 and first.invulnerability_remaining == 2.0, "75px, five seconds, 20 HP, two seconds immunity")
	first.take_damage(20)
	check(first.health == 20, "Invulnerable")
	first._physics_process(2.0)
	first.take_damage(20)
	check(first.health == 0 and not game.game_over, "Vulnerable again")
	second.position = first.position + Vector2(100, 0)
	game._physics_process(1000.0)
	check(first.health == 0 and not game.game_over, "No rescue deadline")
	second.position = first.position
	game._physics_process(5.0)
	check(first.health == 20, "Unlimited repeated revivals")
	first._physics_process(2.0)
	first.take_damage(100)
	second.take_damage(100)
	check(game.game_over and game.get_node("HUD/GameOver").visible, "Both disabled ends round")
	game._on_restart_requested()
	for i in range(5):
		await process_frame
		await physics_frame
	var next = current_scene
	check(is_instance_valid(next) and next.local_coop and next.players.size() == 2 and next.players[0].health == 100, "Restart preserves coop")
	next.queue_free()
	await process_frame
	DirAccess.remove_absolute(settings.path)
	if failures == 0:
		print("PASS: coop input, shared world, split/merge, revive and restart")
	quit(0 if failures == 0 else 1)
