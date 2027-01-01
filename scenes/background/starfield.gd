extends Node2D

const ViewBounds = preload("res://scripts/view_bounds.gd")
var world_bounds: Rect2
var first_tile: int = 0
var last_tile: int = 0
var extra_views: Array[Rect2] = []
var tiles: Array[int] = []


func configure(bounds: Rect2) -> void:
	world_bounds = bounds
	_update_tiles()
	queue_redraw()


func _process(_delta: float) -> void:
	if world_bounds.has_area():
		_update_tiles()


func _update_tiles() -> void:
	var views: Array[Rect2] = extra_views.duplicate()
	if views.is_empty():
		views.append(ViewBounds.visible_world_rect(self))
	var next: Array[int] = []
	for view in views:
		var first: int = floori((view.position.x - world_bounds.position.x) / world_bounds.size.x) - 1
		var last: int = floori((view.end.x - world_bounds.position.x) / world_bounds.size.x) + 1
		for tile in range(first, last + 1):
			if not next.has(tile):
				next.append(tile)
	next.sort()
	if next != tiles:
		tiles = next
		first_tile = tiles.front()
		last_tile = tiles.back()
		queue_redraw()


func _draw() -> void:
	if not world_bounds.has_area():
		return
	# Only the visible tiles and their neighbours exist; stars stay anchored in world space.
	for tile in tiles:
		var bounds: Rect2 = world_bounds
		bounds.position.x += tile * world_bounds.size.x
		draw_rect(bounds, Color(0.015, 0.025, 0.065))
		var random := RandomNumberGenerator.new()
		random.seed = 73421
		for index in range(650):
			var star := Vector2(random.randf_range(bounds.position.x, bounds.end.x),
				random.randf_range(bounds.position.y, bounds.end.y))
			var brightness: float = random.randf_range(0.3, 0.9)
			draw_circle(star, random.randf_range(0.8, 2.0), Color(0.6, 0.75, 1.0, brightness))
		var border: Color = Color(0.15, 0.3, 0.5)
		draw_line(bounds.position, Vector2(bounds.end.x, bounds.position.y), border, 3.0)
		draw_line(Vector2(bounds.position.x, bounds.end.y), bounds.end, border, 3.0)
