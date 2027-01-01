extends Node2D

const Markers = preload("res://scenes/hud/offscreen_enemy_indicators.gd")
const PLAYER_COLORS := [Color(0.45, 0.82, 1.0), Color(0.55, 1.0, 0.55)]
const DOWN_COLOR := Color(1.0, 0.58, 0.2)
var game: Node2D

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(game) or game.game_over:
		return
	var camera = game.coop_camera
	if camera.views.is_empty():
		return
	var font := ThemeDB.fallback_font
	for i in range(camera.views.size()):
		var view: Rect2 = camera.views[i]
		var panel: Rect2 = camera.screens[i]
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not enemy.is_queued_for_deletion() and not view.intersects(Rect2(enemy.global_position - Vector2(28, 28), Vector2(56, 56))):
				draw_marker(enemy.global_position - view.position + panel.position, panel, Markers.COLOR)
		if camera.split:
			var partner := partner_marker(i, view, panel)
			if not partner.is_empty():
				draw_marker(partner["point"], panel, partner["color"], partner["label"])
		var display_players := [i] if camera.split else [0, 1]
		for j in display_players:
			var pilot: Node2D = game.players[j]
			var origin := panel.position + Vector2(24 + (j * 260 if not camera.split else 0), 28)
			var color: Color = DOWN_COLOR if pilot.health == 0 else PLAYER_COLORS[j]
			var caption := "J%d · %d / %d PV" % [j + 1, pilot.health, pilot.max_health]
			if pilot.health == 0:
				caption = "J%d · À secourir (%d%%)" % [j + 1, int(100 * pilot.revival_progress / game.revive_duration)]
			draw_string(font, origin, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)
			draw_rect(Rect2(origin + Vector2(0, 8), Vector2(200, 8)), Color(0.14, 0.19, 0.26))
			var fraction: float = pilot.revival_progress / game.revive_duration if pilot.health == 0 else float(pilot.health) / pilot.max_health
			draw_rect(Rect2(origin + Vector2(0, 8), Vector2(200 * fraction, 8)), color)
			if view.has_point(pilot.global_position):
				var pos: Vector2 = pilot.global_position - view.position + panel.position
				draw_string(font, pos + Vector2(-10, -38), "J%d" % (j + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
		draw_string(font, panel.position + Vector2(24, 76), "Score : %d  |  Record : %d" % [game.score, game.high_score], HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	if camera.split:
		var divider: float = camera.divider_x()
		draw_line(Vector2(divider, 0), Vector2(divider, camera.screens[0].size.y), Color(0.65, 0.75, 0.85), 3.0)

func draw_marker(point: Vector2, panel: Rect2, color: Color, caption: String = "") -> void:
	var marker := Markers.project_marker(point, panel)
	if marker.is_empty():
		return
	var center: Vector2 = marker["position"]
	var direction: Vector2 = marker["direction"]
	var side := direction.orthogonal()
	draw_colored_polygon(PackedVector2Array([center + direction * 7, center - direction * 7 + side * 7,
		center - direction * 7 - side * 7]), color)
	if not caption.is_empty():
		var label_center := (center - direction * 23).clamp(panel.position + Vector2(15, 15), panel.end - Vector2(15, 15))
		draw_string(ThemeDB.fallback_font, label_center + Vector2(-9, 5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)

func partner_marker(index: int, view: Rect2, panel: Rect2) -> Dictionary:
	var partner: Node2D = game.players[1 - index]
	if view.has_point(partner.global_position):
		return {}
	return {
		"point": partner.global_position - view.position + panel.position,
		"color": DOWN_COLOR if partner.health == 0 else PLAYER_COLORS[1 - index],
		"label": "J%d" % (2 - index)
	}
