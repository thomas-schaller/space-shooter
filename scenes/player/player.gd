extends CharacterBody2D

@export var speed: float = 375.0

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile/projectile.tscn")
@export_range(0.01, 10.0) var fire_interval: float = 0.2
@onready var muzzle: Marker2D = $Muzzle
@onready var fire_timer: Timer = $FireTimer

@onready var sprite: Sprite2D = $Sprite2D


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_up", "move_down"
	)
	velocity = direction * speed
	move_and_slide()
	keep_inside_screen()
	if Input.is_action_pressed("fire") and fire_timer.is_stopped():
		fire()


func keep_inside_screen() -> void:
	var screen: Rect2 = get_viewport_rect()
	var sprite_bounds: Rect2 = sprite.transform * sprite.get_rect()
	# Keep the entire sprite visible, not just its origin.
	position = position.clamp(
		screen.position - sprite_bounds.position,
		screen.end - sprite_bounds.end
	)

func fire() -> void:
	var projectile: Node2D = PROJECTILE_SCENE.instantiate()
	get_parent().add_child(projectile)
	projectile.global_position = muzzle.global_position
	fire_timer.start(fire_interval)
