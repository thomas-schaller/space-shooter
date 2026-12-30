extends CharacterBody2D

@export var speed: float = 375.0

@onready var sprite: Sprite2D = $Sprite2D


func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_up", "move_down"
	)
	velocity = direction * speed
	move_and_slide()
	keep_inside_screen()


func keep_inside_screen() -> void:
	var screen: Rect2 = get_viewport_rect()
	var sprite_bounds: Rect2 = sprite.transform * sprite.get_rect()
	# Keep the entire sprite visible, not just its origin.
	position = position.clamp(
		screen.position - sprite_bounds.position,
		screen.end - sprite_bounds.end
	)
