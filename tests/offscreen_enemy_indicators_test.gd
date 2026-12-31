extends SceneTree

const Indicators = preload("res://scenes/hud/offscreen_enemy_indicators.gd")
var failures: int = 0

func _initialize() -> void:
	call_deferred("run_tests")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func run_tests() -> void:
	var view := Rect2(0, 0, 100, 100)
	var cases := [
		[Vector2(40, -20), Vector2(40, 8), Vector2.UP],
		[Vector2(40, 120), Vector2(40, 92), Vector2.DOWN],
		[Vector2(-20, 40), Vector2(8, 40), Vector2.LEFT],
		[Vector2(120, 40), Vector2(92, 40), Vector2.RIGHT],
		[Vector2(-20, -20), Vector2(8, 8), Vector2(-1, -1).normalized()],
		[Vector2(120, -20), Vector2(92, 8), Vector2(1, -1).normalized()],
		[Vector2(-20, 120), Vector2(8, 92), Vector2(-1, 1).normalized()],
		[Vector2(120, 120), Vector2(92, 92), Vector2(1, 1).normalized()]
	]
	for item in cases:
		var marker: Dictionary = Indicators.project_marker(item[0], view)
		check(marker.get("position") == item[1], "Incorrect position: %s" % str(item))
		check(marker.get("direction") == item[2], "Incorrect direction: %s" % str(item))
	check(Indicators.project_marker(Vector2(50, 50), view).is_empty(), "Visible enemy")
	check(Indicators.project_marker(Vector2(150, 40), Rect2(0, 0, 200, 100)).is_empty(), "Resized view")
	quit(1 if failures else 0)
