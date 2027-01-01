extends CharacterBody2D

signal health_changed(current_health: int, maximum_health: int)
signal died

@export var speed: float = 375.0
@export_range(1, 1000) var max_health: int = 100

var movement_bounds: Rect2
var health: int
var cooperative: bool = false
var input_prefix: String = ""
var invulnerability_remaining: float = 0.0
var revival_progress: float = 0.0
var normal_color: Color = Color.WHITE


const PROJECTILE_SCENE: PackedScene = preload("res://scenes/projectile/projectile.tscn")
@export_range(0.01, 10.0) var fire_interval: float = 0.2
@onready var muzzle: Marker2D = $Muzzle
@onready var fire_timer: Timer = $FireTimer

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	health = max_health
	sprite.modulate = normal_color


func _physics_process(delta: float) -> void:
	invulnerability_remaining = maxf(0.0, invulnerability_remaining - delta)
	if health > 0:
		sprite.modulate = normal_color.lerp(Color.WHITE, 0.65) if invulnerability_remaining > 0.0 else normal_color
	if health <= 0:
		return
	var direction: Vector2 = Input.get_vector(
		input_prefix + "move_left", input_prefix + "move_right", input_prefix + "move_up", input_prefix + "move_down"
	)
	velocity = direction * speed
	move_and_slide()
	keep_inside_world()
	if Input.is_action_pressed(input_prefix + "fire") and fire_timer.is_stopped():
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
	if amount <= 0 or health <= 0 or is_queued_for_deletion() or invulnerability_remaining > 0.0:
		return

	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	if health == 0:
		velocity = Vector2.ZERO
		if cooperative:
			sprite.modulate = Color(0.55, 0.35, 0.2)
			# Neutralized ships are ignored by enemy/pickup callbacks (health == 0).
			fire_timer.stop()
		died.emit()
		if not cooperative:
			queue_free()


func heal(amount: int) -> void:
	if amount <= 0 or health <= 0 or is_queued_for_deletion():
		return
	var next_health: int = mini(max_health, health + amount)
	if next_health == health:
		return
	health = next_health
	health_changed.emit(health, max_health)

func revive(amount: int, immunity: float) -> void:
	if not cooperative or health > 0 or is_queued_for_deletion():
		return
	health = clampi(amount, 1, max_health)
	invulnerability_remaining = immunity
	revival_progress = 0.0
	sprite.modulate = normal_color
	health_changed.emit(health, max_health)
