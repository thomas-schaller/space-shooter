extends SceneTree

const EnemyScene = preload("res://scenes/enemy/enemy.tscn")
const PlayerScene = preload("res://scenes/player/player.tscn")

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var enemy = EnemyScene.instantiate()
	root.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = Vector2(100, 100)
	enemy._on_fire_timer_timeout()
	var shots := get_nodes_in_group("enemy_projectiles")
	if shots.size() != 1:
		push_error("Visible enemy must shoot")
		quit(1)
		return
	var shot = shots[0]
	var start: Vector2 = shot.position
	shot._physics_process(0.1)
	if not shot.position.is_equal_approx(start + Vector2(0, 35)) or shot.damage != 10 or shot.collision_mask != 1:
		push_error("Incorrect projectile properties")
		quit(1)
		return
	enemy.global_position = Vector2(-10000, 100)
	enemy._on_fire_timer_timeout()
	if get_nodes_in_group("enemy_projectiles").size() != 1:
		push_error("Offscreen enemy fired")
		quit(1)
		return
	var player = PlayerScene.instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var initial_health: int = player.health
	shot._on_body_entered(player)
	shot._on_body_entered(player)
	if player.health != initial_health - 10 or not shot.is_queued_for_deletion():
		push_error("Projectile must damage once and disappear")
		quit(1)
		return
	quit(0)
