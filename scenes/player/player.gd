extends CharacterBody2D

signal health_changed(current_health: int, maximum_health: int)
signal died

@export var speed: float = 375.0
@export_range(1, 1000) var max_health: int = 100

var movement_bounds: Rect2
var health: int


const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile/projectile.tscn")
@export_range(0.01, 10.0) var fire_interval: float = 0.2
@onready var muzzle: Marker2D = $Muzzle
@onready var fire_timer: Timer = $FireTimer

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	health = max_health


func _physics_process(_delta: float) -> void:
	if health <= 0:
		return
	var direction: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_up", "move_down"
	)
	velocity = direction * speed
	move_and_slide()
	keep_inside_world()
	if Input.is_action_pressed("fire") and fire_timer.is_stopped():
		fire()


func keep_inside_world() -> void:
	var screen: Rect2 = movement_bounds if movement_bounds.has_area() else get_viewport_rect()
	var sprite_bounds: Rect2 = sprite.transform * sprite.get_rect()
	var minimum: Vector2 = screen.position - sprite_bounds.position
	var maximum: Vector2 = screen.end - sprite_bounds.end
	position.y = clampf(position.y, minimum.y, maximum.y)


func fire() -> void:
	if health <= 0:
		return
	var projectile: Node2D = PROJECTILE_SCENE.instantiate()
	projectile.play_bounds = movement_bounds
	get_parent().add_child(projectile)
	projectile.global_position = muzzle.global_position
	fire_timer.start(fire_interval)


func take_damage(amount: int) -> void:
	if amount <= 0 or health <= 0 or is_queued_for_deletion():
		return

	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()
		queue_free()


func heal(amount: int) -> void:
	if amount <= 0 or health <= 0 or is_queued_for_deletion():
		return
	var next_health: int = mini(max_health, health + amount)
	if next_health == health:
		return
	health = next_health
	health_changed.emit(health, max_health)
