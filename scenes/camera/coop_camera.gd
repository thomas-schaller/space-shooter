extends CanvasLayer

const Player = preload("res://scenes/player/player.gd")
var pilots: Array[Player] = []
var shared_camera: Camera2D
var world_bounds: Rect2
var split: bool = false
# All view/screen arrays are indexed by player identity, never by panel order.
# Remember the last horizontal order for exact X ties (vertical separation).
var left_player_index: int = 0
var views: Array[Rect2] = []
var screens: Array[Rect2] = []
var viewports: Array[SubViewport] = []
var cameras: Array[Camera2D] = []
var textures: Array[TextureRect] = []

func configure(players: Array[Player], camera: Camera2D, bounds: Rect2) -> void:
	pilots = players
	shared_camera = camera
	world_bounds = bounds
	layer = 1
	for i in range(2):
		var viewport := SubViewport.new()
		viewport.world_2d = shared_camera.get_world_2d()
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(viewport)
		var individual := Camera2D.new()
		viewport.add_child(individual)
		individual.make_current()
		var texture := TextureRect.new()
		texture.texture = viewport.get_texture()
		texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture.hide()
		add_child(texture)
		viewports.append(viewport)
		cameras.append(individual)
		textures.append(texture)
	update_views()

func bounded_center(point: Vector2, size: Vector2) -> Vector2:
	return Vector2(point.x, clampf(point.y, world_bounds.position.y + size.y / 2.0,
		world_bounds.end.y - size.y / 2.0))

func divider_x() -> float:
	return screens[left_player_index].end.x if split else 0.0

func update_views() -> void:
	var size: Vector2 = shared_camera.get_viewport_rect().size
	var separation: Vector2 = (pilots[0].global_position - pilots[1].global_position).abs()
	if pilots[0].global_position.x < pilots[1].global_position.x:
		left_player_index = 0
	elif pilots[1].global_position.x < pilots[0].global_position.x:
		left_player_index = 1
	var split_limit := Vector2(minf(900.0, size.x * 0.8), size.y * 0.8)
	var merge_limit := Vector2(minf(650.0, size.x * 0.6), size.y * 0.6)
	if split:
		split = separation.x > merge_limit.x or separation.y > merge_limit.y
	else:
		split = separation.x > split_limit.x or separation.y > split_limit.y
	var midpoint := (pilots[0].global_position + pilots[1].global_position) / 2.0
	shared_camera.global_position = bounded_center(midpoint, size)
	shared_camera.force_update_scroll()
	views.clear()
	screens.clear()
	for i in range(2):
		textures[i].visible = split
		viewports[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS if split else SubViewport.UPDATE_DISABLED
		if split:
			var is_left := i == left_player_index
			var width := floori(size.x / 2.0) if is_left else ceili(size.x / 2.0)
			var panel_size := Vector2(width, size.y)
			var origin := Vector2.ZERO if is_left else Vector2(floori(size.x / 2.0), 0)
			viewports[i].size = Vector2i(panel_size)
			textures[i].position = origin
			textures[i].size = panel_size
			var center := bounded_center(pilots[i].global_position, panel_size)
			cameras[i].position = center
			cameras[i].force_update_scroll()
			views.append(Rect2(center - panel_size / 2.0, panel_size))
			screens.append(Rect2(origin, panel_size))
	if not split:
		views.append(Rect2(shared_camera.global_position - size / 2.0, size))
		screens.append(Rect2(Vector2.ZERO, size))

func _exit_tree() -> void:
	# Release viewport textures before their owning viewports are destroyed.
	for texture in textures:
		texture.texture = null
