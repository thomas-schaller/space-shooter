extends CanvasLayer

signal restart_requested

@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthLabel


func update_health(current_health: int, maximum_health: int) -> void:
	health_bar.max_value = maximum_health
	health_bar.value = current_health
	health_label.text = "PV : %d / %d" % [current_health, maximum_health]


func show_game_over() -> void:
	$OffscreenEnemyIndicators.hide()
	$GameOver.show()
	$GameOver/Panel/Content/RestartButton.grab_focus.call_deferred()


func _on_restart_button_pressed() -> void:
	restart_requested.emit()


func update_score(current_score: int, record: int) -> void:
	$ScoreLabel.text = "Score : %d   |   Record : %d" % [current_score, record]
	$GameOver/Panel/Content/ScoreSummary.text = "Score : %d   |   Record : %d" % [current_score, record]


func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/menu/menu.tscn")
