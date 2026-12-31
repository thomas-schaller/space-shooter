extends SceneTree

const EnemyScene = preload("res://scenes/enemy/enemy.tscn")
const ProjectileScene = preload("res://scenes/enemy_projectile/enemy_projectile.tscn")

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
	quit(0)
